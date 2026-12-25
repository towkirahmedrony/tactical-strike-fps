extends Node3D
## Builds the training compound in code: ground, walls, buildings, sandbags, crates, lighting.
## Enemy spawns/patrols and the player spawn are exposed for game.gd.

var _ground_mat: StandardMaterial3D
var _concrete_mat: StandardMaterial3D
var _concrete_dark: StandardMaterial3D
var _metal_mat: StandardMaterial3D
var _wood_mat: StandardMaterial3D
var _sand_mat: StandardMaterial3D
var _rock_mat: StandardMaterial3D
var _dark_mat: StandardMaterial3D

func _tex_mat(path: String, tint: Color, uv: float, rough: float = 0.92) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    var tex: Texture2D = load(path) as Texture2D
    if tex != null:
        m.albedo_texture = tex
    m.albedo_color = tint
    m.roughness = rough
    if uv != 1.0:
        m.uv1_scale = Vector3(uv, uv, uv)
    return m

func _plain(color: Color, rough: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metallic
    return m

func _ready() -> void:
    _ground_mat = _tex_mat("res://assets/textures/ground.png", Color(0.84, 0.79, 0.70), 26.0)
    _concrete_mat = _tex_mat("res://assets/textures/concrete.png", Color(0.88, 0.88, 0.85), 2.0)
    _concrete_dark = _tex_mat("res://assets/textures/concrete.png", Color(0.62, 0.62, 0.60), 2.0)
    _metal_mat = _tex_mat("res://assets/textures/metal.png", Color(1, 1, 1), 1.5, 0.65)
    _wood_mat = _tex_mat("res://assets/textures/crate.png", Color(1, 1, 1), 1.0)
    _sand_mat = _tex_mat("res://assets/textures/sandbag.png", Color(1, 1, 1), 2.0)
    _rock_mat = _plain(Color(0.42, 0.40, 0.36), 1.0)
    _dark_mat = _plain(Color(0.10, 0.10, 0.11), 0.85)
    _build_environment()
    _build_sky_and_lights()
    _build_ground_and_walls()
    _build_compound()
    _build_props()
    _build_distant()

func _build_environment() -> void:
    pass

func _build_sky_and_lights() -> void:
    var we := WorldEnvironment.new()
    we.name = "WorldEnvironment"
    we.add_to_group("world_env")
    var env := Environment.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.32, 0.47, 0.63)
    sky_mat.sky_horizon_color = Color(0.78, 0.74, 0.64)
    sky_mat.ground_bottom_color = Color(0.30, 0.27, 0.21)
    sky_mat.ground_horizon_color = Color(0.72, 0.69, 0.60)
    sky_mat.sun_angle_max = 25.0
    var sky := Sky.new()
    sky.sky_material = sky_mat
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.65
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_AGX
    env.fog_enabled = true
    env.fog_light_color = Color(0.76, 0.73, 0.64)
    env.fog_density = 0.0035
    env.fog_sky_affect = 0.25
    env.glow_enabled = Settings.quality == 2 # HIGH preset, applied at build time
    we.environment = env
    add_child(we)
    var sun := DirectionalLight3D.new()
    sun.name = "Sun"
    sun.rotation_degrees = Vector3(-52, -38, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    sun.directional_shadow_max_distance = 90.0
    add_child(sun)

func _box_body(parent: Node, size: Vector3, pos: Vector3, mat: Material, yaw_deg: float = 0.0, collide: bool = true) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.position = pos
    body.rotation_degrees.y = yaw_deg
    parent.add_child(body)
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    mi.material_override = mat
    body.add_child(mi)
    if collide:
        var cs := CollisionShape3D.new()
        var bs := BoxShape3D.new()
        bs.size = size
        cs.shape = bs
        body.add_child(cs)
    return body

func _visual_box(parent: Node, size: Vector3, pos: Vector3, mat: Material, yaw_deg: float = 0.0) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    mi.material_override = mat
    mi.position = pos
    mi.rotation_degrees.y = yaw_deg
    parent.add_child(mi)
    return mi

func _cover_marker(pos: Vector3) -> void:
    var n := Node3D.new()
    n.position = pos + Vector3(0, 0.2, 0)
    n.add_to_group("cover_points")
    add_child(n)

func _build_ground_and_walls() -> void:
    _box_body(self, Vector3(100, 1, 100), Vector3(0, -0.5, 0), _ground_mat)
    var h: float = 3.2
    var t: float = 0.6
    _box_body(self, Vector3(t, h, 51), Vector3(-25, h * 0.5, 0), _concrete_mat)
    _box_body(self, Vector3(t, h, 51), Vector3(25, h * 0.5, 0), _concrete_mat)
    _box_body(self, Vector3(51, h, t), Vector3(0, h * 0.5, -25), _concrete_mat)
    _box_body(self, Vector3(21, h, t), Vector3(-15, h * 0.5, 25), _concrete_mat)
    _box_body(self, Vector3(21, h, t), Vector3(15, h * 0.5, 25), _concrete_mat)
    for corner in [Vector3(-25, 0, -25), Vector3(25, 0, -25), Vector3(-25, 0, 25), Vector3(25, 0, 25)]:
        _box_body(self, Vector3(1.6, 4.4, 1.6), corner + Vector3(0, 2.2, 0), _concrete_dark)

func _building(pos: Vector3, size: Vector3, roof_mat: Material) -> void:
    _box_body(self, size, pos + Vector3(0, size.y * 0.5, 0), _concrete_mat)
    _box_body(self, Vector3(size.x + 0.7, 0.3, size.z + 0.7), pos + Vector3(0, size.y + 0.15, 0), roof_mat)
    var door_z: float = pos.z + size.z * 0.5 + 0.03
    _visual_box(self, Vector3(1.4, 2.4, 0.08), Vector3(pos.x, 1.2, door_z), _dark_mat)
    var win_y: float = size.y * 0.62
    for wx in [-size.x * 0.28, size.x * 0.28]:
        _visual_box(self, Vector3(1.6, 1.0, 0.08), Vector3(pos.x + wx, win_y, door_z), _dark_mat)

func _watchtower(pos: Vector3) -> void:
    for sx in [-1.3, 1.3]:
        for sz in [-1.3, 1.3]:
            _box_body(self, Vector3(0.35, 6.4, 0.35), pos + Vector3(sx, 3.2, sz), _metal_mat)
    _box_body(self, Vector3(3.8, 0.35, 3.8), pos + Vector3(0, 4.6, 0), _wood_mat)
    _box_body(self, Vector3(3.6, 2.2, 3.4), pos + Vector3(0, 6.0, 0), _concrete_dark)
    _box_body(self, Vector3(4.4, 0.3, 4.2), pos + Vector3(0, 7.3, 0), _metal_mat)
    _visual_box(self, Vector3(3.0, 0.8, 0.08), pos + Vector3(0, 6.3, -1.74), _dark_mat)
    _cover_marker(pos + Vector3(0, 0, 3.2))

func _sandbag_wall(pos: Vector3, yaw_deg: float, segments: int = 3) -> void:
    var root := Node3D.new()
    root.position = pos
    root.rotation_degrees.y = yaw_deg
    add_child(root)
    var seg_len: float = 2.2
    for s in segments:
        var x0: float = (float(s) - float(segments - 1) * 0.5) * seg_len
        _box_body(root, Vector3(seg_len, 1.15, 0.75), Vector3(x0, 0.57, 0), _sand_mat)
        for row in 3:
            for i in 3:
                var bag := MeshInstance3D.new()
                var sm := SphereMesh.new()
                sm.radius = 0.5
                sm.height = 1.0
                sm.radial_segments = 10
                sm.rings = 6
                bag.mesh = sm
                bag.material_override = _sand_mat
                bag.scale = Vector3(1.15, 0.42, 0.62)
                bag.position = Vector3(x0 - seg_len * 0.33 + float(i) * seg_len * 0.33, 0.22 + float(row) * 0.34, 0.12 if row % 2 == 0 else -0.10)
                bag.rotation_degrees.y = randf_range(-14.0, 14.0)
                root.add_child(bag)
    _cover_marker(pos)

func _crate(pos: Vector3, size: float, yaw_deg: float, y: float = 0.0) -> void:
    var s := Vector3(size, size, size)
    _box_body(self, s, pos + Vector3(0, y + size * 0.5, 0), _wood_mat, yaw_deg)

func _crate_stack(pos: Vector3, yaw_deg: float) -> void:
    _crate(pos, 1.15, yaw_deg)
    _crate(pos + Vector3(1.2, 0, 0.2), 1.15, yaw_deg + 8.0)
    _crate(pos + Vector3(0.4, 0, -0.4), 1.15, yaw_deg, 1.15)
    _cover_marker(pos + Vector3(0.5, 0, 0))

func _barrier(pos: Vector3, yaw_deg: float) -> void:
    var root := Node3D.new()
    root.position = pos
    root.rotation_degrees.y = yaw_deg
    add_child(root)
    _box_body(root, Vector3(2.6, 0.65, 0.55), Vector3(0, 0.32, 0), _concrete_mat)
    _box_body(root, Vector3(2.6, 0.45, 0.30), Vector3(0, 0.85, 0), _concrete_mat)
    _cover_marker(pos)

func _barrels(pos: Vector3) -> void:
    for off in [Vector3.ZERO, Vector3(0.75, 0, 0.25), Vector3(0.3, 0, -0.65)]:
        var body := StaticBody3D.new()
        body.position = pos + off + Vector3(0, 0.45, 0)
        add_child(body)
        var mi := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = 0.34
        cm.bottom_radius = 0.34
        cm.height = 0.9
        cm.radial_segments = 14
        mi.mesh = cm
        mi.material_override = _metal_mat
        body.add_child(mi)
        var cs := CollisionShape3D.new()
        var sh := CylinderShape3D.new()
        sh.radius = 0.34
        sh.height = 0.9
        cs.shape = sh
        body.add_child(cs)

func _build_compound() -> void:
    _building(Vector3(-13, 0, -5), Vector3(9, 4.2, 15), _concrete_dark)
    _building(Vector3(14, 0, -3), Vector3(11, 5.0, 10), _metal_mat)
    _building(Vector3(0, 0, -16), Vector3(9, 3.6, 7), _concrete_dark)
    _building(Vector3(-16, 0, 10), Vector3(6, 3.0, 6), _metal_mat)
    _watchtower(Vector3(18, 0, -18))
    _sandbag_wall(Vector3(-4, 0, 5), 0.0)
    _sandbag_wall(Vector3(7, 0, -7), 90.0)
    _sandbag_wall(Vector3(-9, 0, -11), 20.0)
    _sandbag_wall(Vector3(1, 0, -19), 0.0, 4)
    _sandbag_wall(Vector3(12, 0, 6), -30.0)
    _sandbag_wall(Vector3(-15, 0, -1), 80.0)
    _crate_stack(Vector3(-7, 0, 12), 12.0)
    _crate_stack(Vector3(9, 0, -12), -20.0)
    _crate_stack(Vector3(3, 0, 2), 40.0)
    _crate_stack(Vector3(-19, 0, -14), 5.0)
    _barrier(Vector3(0, 0, 10), 8.0)
    _barrier(Vector3(-11, 0, -16), -70.0)
    _barrier(Vector3(16, 0, 10), 15.0)
    _barrels(Vector3(6, 0, 13))
    _barrels(Vector3(-10, 0, -19))
    _barrels(Vector3(17, 0, -9))
    for i in 3:
        var tx: float = 6.0 + float(i) * 1.8
        _box_body(self, Vector3(0.12, 1.5, 0.12), Vector3(tx, 0.75, 16), _wood_mat)
        _visual_box(self, Vector3(0.9, 0.9, 0.06), Vector3(tx, 1.45, 16), _sand_mat)

func _build_props() -> void:
    for i in 10:
        var rock := MeshInstance3D.new()
        var sm := SphereMesh.new()
        sm.radius = randf_range(0.3, 0.9)
        sm.height = sm.radius * 2.0
        sm.radial_segments = 8
        sm.rings = 6
        rock.mesh = sm
        rock.material_override = _rock_mat
        rock.scale = Vector3(1.0, 0.55, 0.8)
        rock.position = Vector3(randf_range(-23.0, 23.0), 0.15, randf_range(-23.0, 23.0))
        add_child(rock)
    for px in [-8.0, 8.0]:
        var pole := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = 0.07
        cm.bottom_radius = 0.09
        cm.height = 4.6
        pole.mesh = cm
        pole.material_override = _metal_mat
        pole.position = Vector3(px, 2.3, -10)
        add_child(pole)
        var lamp_mat := _plain(Color(1.0, 0.92, 0.7), 0.4)
        _visual_box(self, Vector3(0.5, 0.14, 0.25), Vector3(px, 4.65, -10), lamp_mat)

func _build_distant() -> void:
    var hill_mat := _plain(Color(0.36, 0.38, 0.30), 1.0)
    for spec in [[-45.0, -70.0, 26.0], [5.0, -85.0, 34.0], [55.0, -65.0, 24.0], [-70.0, -20.0, 22.0], [72.0, -15.0, 20.0]]:
        var hill := MeshInstance3D.new()
        var sm := SphereMesh.new()
        var r: float = float(spec[2])
        sm.radius = r
        sm.height = r * 2.0
        sm.radial_segments = 12
        sm.rings = 8
        hill.mesh = sm
        hill.material_override = hill_mat
        hill.scale = Vector3(1.0, 0.32, 1.0)
        hill.position = Vector3(float(spec[0]), -r * 0.10, float(spec[1]))
        add_child(hill)

func get_player_spawn() -> Dictionary:
    return {"pos": Vector3(0, 0.1, 19), "yaw": 0.0}

func get_enemy_spawns() -> Array:
    var raw := [
        [Vector3(-15, 0, 7), [Vector3(-15, 0, 7), Vector3(-8, 0, 9), Vector3(-6, 0, 2)]],
        [Vector3(10, 0, 4), [Vector3(10, 0, 4), Vector3(6, 0, -2), Vector3(12, 0, -8)]],
        [Vector3(-8, 0, -13), [Vector3(-8, 0, -13), Vector3(-3, 0, -10), Vector3(1, 0, -13)]],
        [Vector3(15, 0, -14), [Vector3(15, 0, -14), Vector3(8, 0, -15), Vector3(13, 0, -20)]],
        [Vector3(0, 0, -21), [Vector3(0, 0, -21), Vector3(-5, 0, -18), Vector3(5, 0, -18)]],
        [Vector3(-17, 0, -2), [Vector3(-17, 0, -2), Vector3(-10, 0, -1), Vector3(-14, 0, 4)]],
    ]
    var out: Array = []
    for entry in raw:
        var patrol: Array = []
        for p in entry[1]:
            patrol.append((p as Vector3) + Vector3(0, 0.1, 0))
        out.append({"pos": (entry[0] as Vector3) + Vector3(0, 0.1, 0), "patrol": patrol})
    return out
