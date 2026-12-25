extends Node3D
## QA preview for Soldier.glb. Usage: godot ... res://tools/preview_glb.tscn -- --clip=Walk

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
    floor_mi.material_override = _ground_mat()
    add_child(floor_mi)
    var packed: PackedScene = load("res://assets/characters/Soldier.glb")
    var model: Node3D = packed.instantiate() as Node3D
    model.name = "SoldierModel"
    add_child(model)
    var anim := _find_anim(model)
    print("GLB preview anims: ", anim.get_animation_list() if anim != null else "NONE")
    var clip: String = "Idle"
    for a in OS.get_cmdline_user_args():
        if String(a).begins_with("--clip="):
            clip = String(a).trim_prefix("--clip=")
    if anim != null and anim.has_animation(clip):
        anim.play(clip)
    var cam := Camera3D.new()
    cam.position = Vector3(0.9, 1.45, -2.5)
    cam.current = true
    add_child(cam)
    cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
    set_process(true)

func _ground_mat() -> Material:
    var mat := StandardMaterial3D.new()
    var tex: Texture2D = load("res://assets/textures/ground.png")
    mat.albedo_texture = tex
    mat.albedo_color = Color(0.84, 0.79, 0.70)
    mat.uv1_scale = Vector3(10, 10, 10)
    return mat

func _find_anim(n: Node) -> AnimationPlayer:
    if n is AnimationPlayer:
        return n as AnimationPlayer
    for c in n.get_children():
        var r := _find_anim(c)
        if r != null:
            return r
    return null

var _model: Node3D

func _process(_delta: float) -> void:
    if _model == null:
        _model = get_node_or_null("SoldierModel") as Node3D
    if _model != null:
        _model.position.x = 0.0
        _model.position.z = 0.0
