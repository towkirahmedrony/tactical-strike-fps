extends CharacterBody3D
## Enemy soldier FSM: IDLE -> PATROL -> ALERT -> COMBAT -> DEAD. Perception on a staggered timer.
signal died

enum State { IDLE, PATROL, ALERT, COMBAT, DEAD }
const MAX_HP := 100
const VIEW_DISTANCE := 34.0
const VIEW_FOV_DEG := 115.0
const REACTION_TIME := 0.45
const DAMAGE_PER_HIT := 7
const FIRE_INTERVAL := 0.16
const GRAVITY := 14.0

var patrol_points: Array[Vector3] = []

var _state: int = State.IDLE
var _hp: int = MAX_HP
var _alive: bool = true
var _visual: Node3D
var _audio: AudioStreamPlayer3D
var _player: Node3D = null
var _waypoint_idx: int = 0
var _wait_t: float = 1.0
var _perceive_t: float = 0.0
var _can_see: bool = false
var _last_known: Vector3 = Vector3.ZERO
var _has_last_known: bool = false
var _last_seen_t: float = 99.0
var _reaction_t: float = 0.0
var _alert_t: float = 0.0
var _fire_t: float = 0.0
var _burst_left: int = 0
var _burst_pause_t: float = 0.0
var _burst_shots: int = 0
var _strafe_dir: float = 1.0
var _strafe_t: float = 2.0
var _hurt_t: float = 99.0
var _cover_point: Vector3 = Vector3.ZERO
var _has_cover: bool = false
var _stuck_t: float = 0.0
var _want_move: bool = false

func _ready() -> void:
    add_to_group("enemies")
    collision_layer = 4
    collision_mask = 3 # world + player
    floor_snap_length = 0.4
    # Collision shape (capsule) comes from enemy.tscn - do not duplicate it here.
    _visual = Node3D.new()
    _visual.name = "SoldierVisual"
    _visual.set_script(load("res://scripts/enemies/soldier_visual.gd"))
    add_child(_visual)
    _audio = AudioStreamPlayer3D.new()
    _audio.max_distance = 70.0
    _audio.unit_size = 4.0
    var s: AudioStream = SoundBank.get_stream("enemy_shot")
    if s != null:
        _audio.stream = s
    add_child(_audio)
    _perceive_t = randf_range(0.0, 0.15)
    _wait_t = randf_range(0.4, 1.6)

func set_patrol_points(points: Array) -> void:
    patrol_points.clear()
    for p in points:
        patrol_points.append(p as Vector3)
    if patrol_points.size() > 0:
        _state = State.PATROL

func is_alive() -> bool:
    return _alive

func get_ai_state() -> int:
    return _state

func can_see_player() -> bool:
    return _can_see

func get_health() -> int:
    return _hp

func _player_ref() -> Node3D:
    if _player == null or not is_instance_valid(_player):
        _player = get_tree().get_first_node_in_group("player") as Node3D
    return _player

func _physics_process(delta: float) -> void:
    if not _alive:
        return
    _perceive_t -= delta
    if _perceive_t <= 0.0:
        _perceive_t = 0.15
        _perceive()
    _last_seen_t += delta
    _hurt_t += delta
    _update_state(delta)
    _apply_gravity(delta)
    move_and_slide()
    var planar := Vector2(velocity.x, velocity.z).length()
    if _want_move and planar < 0.35:
        _stuck_t += delta
        if _stuck_t > 1.4:
            _stuck_t = 0.0
            _on_stuck()
    else:
        _stuck_t = 0.0
    _visual.call("set_locomotion", planar)

func _apply_gravity(delta: float) -> void:
    if is_on_floor():
        if velocity.y < 0.0:
            velocity.y = -0.5
    else:
        velocity.y -= GRAVITY * delta

func _perceive() -> void:
    var p := _player_ref()
    _can_see = false
    if p == null:
        return
    if p.has_method("is_alive") and not bool(p.call("is_alive")):
        return
    var eye: Vector3 = global_position + Vector3(0, 1.55, 0)
    var chest: Vector3 = p.global_position + Vector3(0, 1.35, 0)
    var dist: float = eye.distance_to(chest)
    if dist > VIEW_DISTANCE:
        return
    var to_p: Vector3 = (chest - eye).normalized()
    var fwd: Vector3 = -global_transform.basis.z
    var in_cone: bool = fwd.dot(to_p) > cos(deg_to_rad(VIEW_FOV_DEG * 0.5)) or dist < 5.0
    if not in_cone:
        return
    var query := PhysicsRayQueryParameters3D.create(eye, chest)
    query.collision_mask = 7 # world + player + enemies (no seeing through teammates)
    query.exclude = [get_rid()]
    var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return
    var collider: Object = hit.get("collider")
    if collider == p:
        _can_see = true
        _last_known = p.global_position
        _has_last_known = true
        _last_seen_t = 0.0
        if _state == State.IDLE or _state == State.PATROL:
            _state = State.ALERT
            _reaction_t = REACTION_TIME
            _alert_t = 0.0

func _update_state(delta: float) -> void:
    _want_move = false
    var p := _player_ref()
    match _state:
        State.IDLE:
            velocity.x = 0.0
            velocity.z = 0.0
            _wait_t -= delta
            if _wait_t <= 0.0 and patrol_points.size() > 0:
                _state = State.PATROL
        State.PATROL:
            if patrol_points.is_empty():
                _state = State.IDLE
                return
            var target: Vector3 = patrol_points[_waypoint_idx % patrol_points.size()]
            if _move_toward(target, 1.7, delta):
                _waypoint_idx += 1
                _wait_t = randf_range(1.0, 2.5)
                _state = State.IDLE
        State.ALERT:
            _alert_t += delta
            if _can_see:
                _reaction_t -= delta
                if p != null:
                    _face_toward(p.global_position, delta, 6.0)
                if _reaction_t <= 0.0:
                    _enter_combat()
            elif _has_last_known:
                if _move_toward(_last_known, 2.3, delta):
                    _go_patrol()
                elif _alert_t > 7.0:
                    _go_patrol()
            else:
                _go_patrol()
        State.COMBAT:
            _update_combat(delta, p)

func _enter_combat() -> void:
    _state = State.COMBAT
    _burst_left = 0
    _burst_pause_t = 0.15
    _burst_shots = 0
    _fire_t = 0.0

func _go_patrol() -> void:
    _state = State.PATROL if patrol_points.size() > 0 else State.IDLE
    _wait_t = 0.5

func _update_combat(delta: float, p: Node3D) -> void:
    if p == null:
        _go_patrol()
        return
    if _last_seen_t > 4.0 and not _can_see:
        _state = State.ALERT
        _alert_t = 0.0
        _reaction_t = 0.25
        return
    var to_me: Vector3 = global_position - p.global_position
    var dist: float = Vector2(to_me.x, to_me.z).length()
    if _can_see:
        _face_toward(p.global_position, delta, 7.0)
        var dy: float = (p.global_position.y + 1.35) - (global_position.y + 1.45)
        _visual.call("set_aim_pitch", -atan2(dy, maxf(dist, 0.1)))
    elif _has_last_known:
        _face_toward(_last_known, delta, 5.0)
    if _has_cover and _hurt_t < 1.2 and global_position.distance_to(_cover_point) > 1.2:
        _move_toward(_cover_point, 3.1, delta, false)
        return
    _strafe_t -= delta
    if _strafe_t <= 0.0:
        _strafe_t = randf_range(1.8, 3.5)
        _strafe_dir = -_strafe_dir
    if dist > 16.0:
        _move_toward(p.global_position if _can_see else _last_known, 2.5, delta, false)
    elif dist < 6.0:
        _move_toward(global_position - (p.global_position - global_position), 1.4, delta, false)
    elif _can_see:
        var fwd: Vector3 = -global_transform.basis.z
        var side: Vector3 = fwd.cross(Vector3.UP).normalized() * _strafe_dir
        if side.length() > 0.01:
            velocity.x = side.x * 0.95
            velocity.z = side.z * 0.95
            _want_move = true
        else:
            velocity.x = 0.0
            velocity.z = 0.0
    else:
        velocity.x = 0.0
        velocity.z = 0.0
    if _can_see:
        _combat_fire(delta, p, dist)

func _combat_fire(delta: float, p: Node3D, dist: float) -> void:
    if _burst_pause_t > 0.0:
        _burst_pause_t -= delta
        return
    if _burst_left <= 0:
        _burst_pause_t = randf_range(0.9, 1.7)
        _burst_left = randi_range(4, 6)
        _burst_shots = 0
        _fire_t = 0.0
        return
    _fire_t -= delta
    if _fire_t > 0.0:
        return
    _fire_t = FIRE_INTERVAL
    _burst_left -= 1
    _burst_shots += 1
    _visual.call("play_shoot")
    _audio.pitch_scale = randf_range(0.94, 1.06)
    _audio.play()
    var muzzle: Vector3 = _visual.call("get_muzzle_global")
    var target_pos: Vector3 = p.global_position + Vector3(0, 1.25, 0)
    get_tree().call_group("fx", "spawn_tracer", muzzle, target_pos)
    if _burst_shots <= 2:
        return # deliberate early misses: no aimbot feel
    var chance: float = clampf(1.12 - dist / 42.0, 0.12, 0.72)
    var p_body := p as CharacterBody3D
    if p_body != null and Vector2(p_body.velocity.x, p_body.velocity.z).length() > 3.5:
        chance *= 0.65
    if randf() < chance:
        p.call("take_damage", DAMAGE_PER_HIT, global_position)

func _move_toward(target: Vector3, speed: float, delta: float, face: bool = true) -> bool:
    var to: Vector3 = target - global_position
    to.y = 0.0
    var dist: float = to.length()
    if dist < maxf(0.7, speed * delta):
        velocity.x = 0.0
        velocity.z = 0.0
        _want_move = false
        return true
    var dir: Vector3 = to / dist
    velocity.x = dir.x * speed
    velocity.z = dir.z * speed
    _want_move = true
    if face:
        _face_toward(target, delta, 6.0)
    return false

func _face_toward(target: Vector3, delta: float, rate: float) -> void:
    var to: Vector3 = target - global_position
    to.y = 0.0
    if to.length() < 0.05:
        return
    var dir: Vector3 = to.normalized()
    var target_yaw: float = atan2(-dir.x, -dir.z)
    rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-rate * delta))

func _on_stuck() -> void:
    if _state == State.PATROL and patrol_points.size() > 0:
        _waypoint_idx += 1
        _wait_t = 1.0
        _state = State.IDLE
    elif _state == State.COMBAT:
        _has_cover = false
        _strafe_dir = -_strafe_dir
    elif _state == State.ALERT:
        _go_patrol()

func _find_cover() -> void:
    var best: float = 12.0
    var found: bool = false
    for c in get_tree().get_nodes_in_group("cover_points"):
        var cn := c as Node3D
        if cn == null:
            continue
        var d: float = cn.global_position.distance_to(global_position)
        if d < best:
            best = d
            _cover_point = cn.global_position
            found = true
    _has_cover = found

func take_damage(amount: int, _hit_pos: Vector3 = Vector3.ZERO) -> void:
    if not _alive:
        return
    _hp -= amount
    _hurt_t = 0.0
    var p := _player_ref()
    if p != null:
        _last_known = p.global_position
        _has_last_known = true
        _last_seen_t = 0.0
    if _state == State.IDLE or _state == State.PATROL or _state == State.ALERT:
        _state = State.ALERT
        _alert_t = 0.0
        _reaction_t = 0.18
    if not _has_cover:
        _find_cover()
    _visual.call("play_hit")
    if _hp <= 0:
        _die()

func _die() -> void:
    _alive = false
    _state = State.DEAD
    _hp = 0
    _visual.call("play_death")
    velocity = Vector3.ZERO
    set_physics_process(false)
    set_process(false)
    var shape := get_node_or_null("Collision") as CollisionShape3D
    if shape != null:
        shape.set_deferred("disabled", true)
    died.emit()
