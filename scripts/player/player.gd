extends CharacterBody3D
## First-person player: movement, look (touch/mouse), health, weapon ownership.
signal health_changed(hp: int, max_hp: int)
signal died
signal hurt
signal footstep
signal ammo_changed(mag: int, reserve: int)
signal hit_confirmed

const MAX_HP := 100
const WALK_SPEED := 4.3
const SPRINT_SPEED := 6.4
const AIM_SPEED := 2.4
const JUMP_VELOCITY := 5.4
const GRAVITY := 14.0
const EYE_HEIGHT := 1.62
const PITCH_LIMIT := 1.45

var touch_move: Vector2 = Vector2.ZERO
var aiming: bool = false:
    set(v):
        aiming = v

var _hp: int = MAX_HP
var _alive: bool = true
var _pitch: float = 0.0
var _recoil_pitch: float = 0.0
var _jump_queued: bool = false
var _step_acc: float = 0.0
var _head: Node3D
var _camera: Camera3D
var _weapon: Node
var _rig: Node3D

func _ready() -> void:
    add_to_group("player")
    collision_layer = 2
    collision_mask = 5 # world + enemy
    floor_snap_length = 0.4
    _head = Node3D.new()
    _head.name = "Head"
    _head.position = Vector3(0, EYE_HEIGHT, 0)
    add_child(_head)
    _camera = Camera3D.new()
    _camera.name = "Camera3D"
    _camera.fov = 75.0
    _camera.current = true
    _camera.far = 220.0
    _head.add_child(_camera)
    var rig := Node3D.new()
    rig.name = "WeaponRig"
    rig.position = Vector3(0.26, -0.24, -0.58)
    rig.rotation_degrees = Vector3(0, 2.5, 0)
    _camera.add_child(rig)
    _rig = rig
    _weapon = Node3D.new()
    _weapon.name = "AssaultRifle"
    _weapon.set_script(load("res://scripts/weapons/assault_rifle.gd"))
    rig.add_child(_weapon)
    _weapon.ammo_changed.connect(func(mag: int, res: int) -> void: ammo_changed.emit(mag, res))
    _weapon.hit_confirmed.connect(func() -> void: hit_confirmed.emit())
    _weapon.call("broadcast_ammo")

func get_health() -> int:
    return _hp

func get_max_health() -> int:
    return MAX_HP

func is_alive() -> bool:
    return _alive

func get_camera() -> Camera3D:
    return _camera

func get_weapon() -> Node:
    return _weapon

func set_aiming(v: bool) -> void:
    aiming = v
    if _weapon != null:
        _weapon.set("aiming", v)

func queue_jump() -> void:
    _jump_queued = true

func add_recoil(amount: float) -> void:
    _recoil_pitch = clampf(_recoil_pitch + amount, 0.0, 0.06)

func add_look(delta_px: Vector2, from_mouse: bool = false) -> void:
    if not _alive:
        return
    var sens: float = 0.0021 if from_mouse else 0.0042
    if aiming:
        sens *= tan(deg_to_rad(25.0)) / tan(deg_to_rad(37.5))
    rotate_y(-delta_px.x * sens)
    _pitch = clampf(_pitch - delta_px.y * sens, -PITCH_LIMIT, PITCH_LIMIT)

func _unhandled_input(event: InputEvent) -> void:
    if not _alive:
        return
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        var mm := event as InputEventMouseMotion
        add_look(mm.screen_relative, true)
    elif event is InputEventScreenDrag:
        var drag := event as InputEventScreenDrag
        add_look(drag.relative, false)

func _physics_process(delta: float) -> void:
    if not _alive:
        return
    var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var combined := input_vec + touch_move
    if combined.length() > 1.0:
        combined = combined.normalized()
    var sprinting: bool = Input.is_action_pressed("sprint") or touch_move.length() > 0.92
    if aiming:
        sprinting = false
    var speed: float = AIM_SPEED if aiming else (SPRINT_SPEED if sprinting else WALK_SPEED)
    var wish: Vector3 = (transform.basis * Vector3(combined.x, 0, combined.y)) * speed
    var t: float = 1.0 - exp(-10.0 * delta)
    velocity.x = lerpf(velocity.x, wish.x, t)
    velocity.z = lerpf(velocity.z, wish.z, t)
    if is_on_floor():
        if velocity.y < 0.0:
            velocity.y = -0.5
        if Input.is_action_just_pressed("jump") or _jump_queued:
            velocity.y = JUMP_VELOCITY
    else:
        velocity.y -= GRAVITY * delta
    _jump_queued = false
    move_and_slide()
    var planar := Vector2(velocity.x, velocity.z).length()
    if is_on_floor() and planar > 1.2:
        _step_acc += planar * delta
        if _step_acc >= 2.3:
            _step_acc = 0.0
            footstep.emit()

func _process(delta: float) -> void:
    if _head == null:
        return
    _recoil_pitch = lerpf(_recoil_pitch, 0.0, 1.0 - exp(-9.0 * delta))
    _head.rotation.x = _pitch + _recoil_pitch
    var target_fov: float = 50.0 if aiming else 75.0
    _camera.fov = lerpf(_camera.fov, target_fov, 1.0 - exp(-12.0 * delta))
    var rig: Node3D = _rig
    var target_pos := Vector3(0.26, -0.24, -0.58) if not aiming else Vector3(0.13, -0.185, -0.58)
    rig.position = rig.position.lerp(target_pos, 1.0 - exp(-14.0 * delta))

func take_damage(amount: int, _from_pos: Vector3 = Vector3.ZERO) -> void:
    if not _alive:
        return
    _hp = maxi(0, _hp - amount)
    health_changed.emit(_hp, MAX_HP)
    hurt.emit()
    SoundBank.play("hurt", -4.0)
    if _hp <= 0:
        _die()

func heal(amount: int) -> void:
    if not _alive:
        return
    _hp = mini(MAX_HP, _hp + amount)
    health_changed.emit(_hp, MAX_HP)

func _die() -> void:
    _alive = false
    died.emit()
    if _weapon != null:
        _weapon.set("trigger_held", false)
    var tw := create_tween()
    tw.set_parallel(true)
    tw.tween_property(_head, "position:y", 0.55, 0.9)
    tw.tween_property(_head, "rotation:z", 0.55, 0.9)
