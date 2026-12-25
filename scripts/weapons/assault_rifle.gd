extends Node3D
## Assault rifle viewmodel + hitscan shooting. Fire rate scheduled on a clock (fps-shooter pattern).
signal ammo_changed(mag: int, reserve: int)
signal hit_confirmed
signal reload_started

@export var damage: int = 34
@export var fire_rate: float = 10.0
@export var mag_size: int = 30
@export var start_reserve: int = 120
@export var reload_time: float = 1.5

var ammo_mag: int = 30
var ammo_reserve: int = 120
var trigger_held: bool = false
var aiming: bool = false
var reloading: bool = false

var _clock: float = 0.0
var _next_shot: float = 0.0
var _heat: float = 0.0
var _reload_t: float = 0.0
var _flash_t: float = 0.0
var _kick: float = 0.0
var _empty_clicked: bool = false
var _muzzle: Node3D
var _flash: MeshInstance3D
var _flash_light: OmniLight3D
var _base_pos: Vector3

func _ready() -> void:
    ammo_mag = mag_size
    ammo_reserve = start_reserve
    _build_viewmodel()
    _base_pos = position

func broadcast_ammo() -> void:
    ammo_changed.emit(ammo_mag, ammo_reserve)

func set_trigger(held: bool) -> void:
    trigger_held = held
    if not held:
        _empty_clicked = false

func start_reload() -> void:
    if reloading or ammo_mag >= mag_size or ammo_reserve <= 0:
        return
    reloading = true
    _reload_t = reload_time
    SoundBank.play("reload", -3.0)
    reload_started.emit()

func _mat(color: Color, rough: float = 0.6, metal: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metal
    return m

func _box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    mi.material_override = mat
    mi.position = pos
    mi.rotation_degrees = rot_deg
    add_child(mi)
    return mi

func _cyl(radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = radius
    cm.bottom_radius = radius
    cm.height = height
    cm.radial_segments = 12
    mi.mesh = cm
    mi.material_override = mat
    mi.position = pos
    mi.rotation_degrees = Vector3(90, 0, 0)
    add_child(mi)
    return mi

func _build_viewmodel() -> void:
    var metal := _mat(Color(0.13, 0.13, 0.14), 0.45, 0.6)
    var polymer := _mat(Color(0.07, 0.07, 0.08), 0.85)
    var tan := _mat(Color(0.45, 0.38, 0.26), 0.8)
    _box(Vector3(0.09, 0.13, 0.42), Vector3.ZERO, metal)
    _box(Vector3(0.08, 0.10, 0.32), Vector3(0, 0.01, -0.34), polymer)
    _cyl(0.018, 0.26, Vector3(0, 0.03, -0.58), metal)
    _box(Vector3(0.05, 0.05, 0.09), Vector3(0, 0.03, -0.70), metal)
    _box(Vector3(0.06, 0.24, 0.10), Vector3(0, -0.17, -0.06), polymer, Vector3(18, 0, 0))
    _box(Vector3(0.06, 0.16, 0.09), Vector3(0, -0.13, 0.15), polymer, Vector3(-24, 0, 0))
    _box(Vector3(0.07, 0.12, 0.24), Vector3(0, -0.02, 0.30), tan)
    _box(Vector3(0.05, 0.07, 0.14), Vector3(0, 0.10, -0.02), metal)
    _cyl(0.022, 0.07, Vector3(0, 0.16, -0.02), polymer)
    _box(Vector3(0.05, 0.12, 0.06), Vector3(0, -0.11, -0.32), polymer)
    _box(Vector3(0.095, 0.03, 0.20), Vector3(0, 0.075, -0.05), tan)
    _muzzle = Node3D.new()
    _muzzle.name = "Muzzle"
    _muzzle.position = Vector3(0, 0.03, -0.74)
    add_child(_muzzle)
    var fm := StandardMaterial3D.new()
    fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    fm.albedo_color = Color(1.0, 0.68, 0.22, 0.95)
    fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    _flash = MeshInstance3D.new()
    var qm := QuadMesh.new()
    qm.size = Vector2(0.34, 0.34)
    _flash.mesh = qm
    _flash.material_override = fm
    _flash.visible = false
    _muzzle.add_child(_flash)
    _flash_light = OmniLight3D.new()
    _flash_light.light_color = Color(1.0, 0.75, 0.4)
    _flash_light.light_energy = 2.5
    _flash_light.omni_range = 7.0
    _flash_light.visible = false
    _muzzle.add_child(_flash_light)

func _physics_process(delta: float) -> void:
    _clock += delta
    if reloading:
        _reload_t -= delta
        if _reload_t <= 0.0:
            _finish_reload()
        return
    if not trigger_held:
        _heat = maxf(0.0, _heat - delta * 2.2)
        return
    var interval: float = 1.0 / fire_rate
    if _next_shot < _clock - interval:
        _next_shot = _clock
    while _next_shot <= _clock:
        if ammo_mag <= 0:
            if ammo_reserve > 0:
                start_reload()
            elif not _empty_clicked:
                _empty_clicked = true
                SoundBank.play("empty", -4.0)
            break
        _fire_one()
        ammo_mag -= 1
        ammo_changed.emit(ammo_mag, ammo_reserve)
        _next_shot += interval

func _finish_reload() -> void:
    reloading = false
    var take: int = mini(mag_size - ammo_mag, ammo_reserve)
    ammo_mag += take
    ammo_reserve -= take
    ammo_changed.emit(ammo_mag, ammo_reserve)

func _player() -> Node:
    return get_tree().get_first_node_in_group("player")

func _fire_one() -> void:
    var player := _player()
    var cam := get_viewport().get_camera_3d()
    if cam == null or player == null:
        return
    _heat = minf(_heat + 0.22, 1.6)
    var move_spread: float = 0.0
    var body := player as CharacterBody3D
    if body != null:
        move_spread = clampf(Vector2(body.velocity.x, body.velocity.z).length() / 6.0, 0.0, 1.0) * 0.9
    var spread_deg: float = (0.22 if aiming else 1.1) + _heat * 0.45 + move_spread
    var spread_rad: float = deg_to_rad(minf(spread_deg, 3.5))
    var basis_t := cam.global_transform.basis
    var dir: Vector3 = -basis_t.z
    var a: float = randf() * TAU
    var r: float = sqrt(randf()) * tan(spread_rad)
    var shot_dir: Vector3 = (dir + (basis_t.x * cos(a) + basis_t.y * sin(a)) * r).normalized()
    var origin: Vector3 = cam.global_position
    var query := PhysicsRayQueryParameters3D.create(origin, origin + shot_dir * 140.0)
    query.collision_mask = 5
    query.exclude = [body.get_rid()] if body != null else []
    var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        var collider: Object = hit.get("collider")
        var pos: Vector3 = hit.get("position")
        var normal: Vector3 = hit.get("normal")
        if collider != null and collider.has_method("take_damage") and collider.is_in_group("enemies"):
            var dist: float = origin.distance_to(pos)
            var dmg: int = damage if dist < 40.0 else int(damage * 0.7)
            collider.call("take_damage", dmg, pos)
            hit_confirmed.emit()
            SoundBank.play("hit", -6.0, randf_range(0.95, 1.08))
            get_tree().call_group("fx", "spawn_blood", pos)
        else:
            get_tree().call_group("fx", "spawn_dust", pos, normal)
    SoundBank.play_shot()
    _flash.visible = true
    _flash_light.visible = true
    _flash_t = 0.05
    var s: float = randf_range(0.8, 1.25)
    _flash.scale = Vector3(s, s, s)
    _kick = 0.055
    if player.has_method("add_recoil"):
        player.call("add_recoil", 0.0055 + _heat * 0.0012)

func _process(delta: float) -> void:
    if _flash_t > 0.0:
        _flash_t -= delta
        if _flash_t <= 0.0:
            _flash.visible = false
            _flash_light.visible = false
    _kick = lerpf(_kick, 0.0, 1.0 - exp(-16.0 * delta))
    var dip: float = 0.45 if reloading else 0.0
    rotation.x = lerpf(rotation.x, dip, 1.0 - exp(-10.0 * delta))
    position = _base_pos + Vector3(0, -0.05 if reloading else 0.0, _kick)
