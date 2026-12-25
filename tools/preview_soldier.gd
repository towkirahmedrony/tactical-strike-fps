extends Node3D
## QA preview: one patrolling soldier in front of a static camera.
## Run: godot --rendering-driver opengl3 --write-movie shots/p.png --quit-after 150 res://tools/preview_soldier.tscn

func _ready() -> void:
    var we := WorldEnvironment.new()
    var env := Environment.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.30, 0.46, 0.64)
    sky_mat.sky_horizon_color = Color(0.78, 0.74, 0.64)
    sky_mat.ground_bottom_color = Color(0.30, 0.27, 0.21)
    sky_mat.ground_horizon_color = Color(0.72, 0.69, 0.60)
    var sky := Sky.new()
    sky.sky_material = sky_mat
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.7
    env.tonemap_mode = Environment.TONE_MAPPER_AGX
    we.environment = env
    add_child(we)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52, -38, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)
    var floor_mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(40, 1, 40)
    floor_mi.mesh = bm
    floor_mi.position = Vector3(0, -0.5, 0)
    var tex: Texture2D = load("res://assets/textures/ground.png")
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = tex
    mat.uv1_scale = Vector3(10, 10, 10)
    floor_mi.material_override = mat
    add_child(floor_mi)
    var body := StaticBody3D.new()
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = Vector3(40, 1, 40)
    cs.shape = bs
    cs.position = Vector3(0, -0.5, 0)
    body.add_child(cs)
    add_child(body)
    var enemy_scene: PackedScene = load("res://scenes/enemy.tscn")
    var enemy: Node3D = enemy_scene.instantiate() as Node3D
    enemy.position = Vector3(-1.6, 0.1, 0)
    add_child(enemy)
    enemy.call("set_patrol_points", [Vector3(-1.6, 0.1, 0), Vector3(1.6, 0.1, 0)])
    var cam := Camera3D.new()
    cam.position = Vector3(2.6, 1.5, 2.8)
    cam.current = true
    add_child(cam)
    cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
