extends Node3D
## Realistic soldier character: Mixamo Vanguard GLB (three.js example asset, MIT repo) with
## Idle/Walk/Run clips, a rifle attached to the right-hand bone, hit flinch and fall death.
## Model: res://assets/characters/Soldier.glb (see ATTRIBUTION.md).

const MODEL_PATH := "res://assets/characters/Soldier.glb"

var _anim: AnimationPlayer
var _fall_pivot: Node3D
var _current_clip: String = ""
var _clips: Dictionary = {}
var _last_speed: float = 0.0
var _hit_t: float = 0.0
var _dead: bool = false
var _flash_t: float = 0.0
var _kick: float = 0.0
var _rifle_root: Node3D
var _rifle_base_pos: Vector3 = Vector3.ZERO
var _muzzle: Marker3D
var _flash: MeshInstance3D
var _flash_light: OmniLight3D
var _flinch_tween: Tween
var _rifle_scaled: bool = false

func _ready() -> void:
    _fall_pivot = Node3D.new()
    _fall_pivot.name = "FallPivot"
    add_child(_fall_pivot)
    var packed: PackedScene = load(MODEL_PATH) as PackedScene
    if packed == null:
        push_error("Soldier.glb failed to load: " + MODEL_PATH)
        return
    var model: Node = packed.instantiate()
    _fall_pivot.add_child(model)
    _anim = _find_anim(model)
    if _anim != null:
        _resolve_clips()
    _attach_rifle(model)
    if _anim != null and _clips.has("idle"):
        _play_clip(_clips["idle"])

func _find_anim(n: Node) -> AnimationPlayer:
    if n is AnimationPlayer:
        return n as AnimationPlayer
    for c in n.get_children():
        var r := _find_anim(c)
        if r != null:
            return r
    return null

func _find_skeleton(n: Node) -> Skeleton3D:
    if n is Skeleton3D:
        return n as Skeleton3D
    for c in n.get_children():
        var r := _find_skeleton(c)
        if r != null:
            return r
    return null

func _resolve_clips() -> void:
    var names := _anim.get_animation_list()
    for key_name in ["idle", "walk", "run"]:
        for clip_name in names:
            if clip_name.to_lower().begins_with(key_name):
                _clips[key_name] = clip_name
                break

func _play_clip(clip_name: String) -> void:
    if _anim == null or clip_name == "":
        return
    if _current_clip != clip_name:
        _anim.play(clip_name)
        _current_clip = clip_name

func _mat(color: Color, rough: float = 0.55, metallic: float = 0.3) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metallic
    return m

func _box(parent: Node, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    mi.material_override = mat
    mi.position = pos
    mi.rotation_degrees = rot_deg
    parent.add_child(mi)
    return mi

func _cyl(parent: Node, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = radius
    cm.bottom_radius = radius
    cm.height = height
    cm.radial_segments = 10
    mi.mesh = cm
    mi.material_override = mat
    mi.position = pos
    mi.rotation_degrees = Vector3(90, 0, 0)
    parent.add_child(mi)
    return mi

func _attach_rifle(model: Node) -> void:
    var skeleton := _find_skeleton(model)
    _rifle_root = Node3D.new()
    _rifle_root.name = "Rifle"
    var attached: bool = false
    if skeleton != null:
        var hand_idx: int = -1
        for i in skeleton.get_bone_count():
            var bname: String = skeleton.get_bone_name(i)
            if bname.ends_with("RightHand"):
                hand_idx = i
                break
        if hand_idx >= 0:
            var ba := BoneAttachment3D.new()
            ba.name = "RightHandAttachment"
            ba.bone_idx = hand_idx
            skeleton.add_child(ba)
            ba.add_child(_rifle_root)
            _rifle_root.basis = Basis(Vector3(0.948, 0.252, 0.194), Vector3(0.078, -0.779, 0.636), Vector3(0.31, -0.58, -0.76)) # barrel forward-down in bone space (measured)
            _rifle_root.position = Vector3(0, -0.06, 0.02)
            attached = true
    if not attached:
        _fall_pivot.add_child(_rifle_root)
        _rifle_root.position = Vector3(0.22, 1.25, -0.32)
    _rifle_base_pos = _rifle_root.position
    var gun := _mat(Color(0.11, 0.11, 0.12), 0.45, 0.6)
    var polymer := _mat(Color(0.07, 0.07, 0.08), 0.85, 0.0)
    _box(_rifle_root, Vector3(0.055, 0.10, 0.40), Vector3(0, 0, -0.04), gun)
    _box(_rifle_root, Vector3(0.05, 0.08, 0.28), Vector3(0, 0.01, -0.34), polymer)
    _cyl(_rifle_root, 0.014, 0.22, Vector3(0, 0.03, -0.56), gun)
    _box(_rifle_root, Vector3(0.045, 0.045, 0.08), Vector3(0, 0.03, -0.66), gun)
    _box(_rifle_root, Vector3(0.05, 0.20, 0.09), Vector3(0, -0.14, -0.08), polymer, Vector3(18, 0, 0))
    _box(_rifle_root, Vector3(0.05, 0.13, 0.08), Vector3(0, -0.11, 0.12), polymer, Vector3(-24, 0, 0))
    _box(_rifle_root, Vector3(0.06, 0.10, 0.22), Vector3(0, -0.01, 0.26), polymer)
    _box(_rifle_root, Vector3(0.04, 0.06, 0.12), Vector3(0, 0.09, -0.02), gun)
    _muzzle = Marker3D.new()
    _muzzle.name = "Muzzle"
    _muzzle.position = Vector3(0, 0.03, -0.72)
    _rifle_root.add_child(_muzzle)
    var fm := StandardMaterial3D.new()
    fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    fm.albedo_color = Color(1.0, 0.68, 0.22, 0.95)
    fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    _flash = MeshInstance3D.new()
    var qm := QuadMesh.new()
    qm.size = Vector2(0.30, 0.30)
    _flash.mesh = qm
    _flash.material_override = fm
    _flash.visible = false
    _muzzle.add_child(_flash)
    _flash_light = OmniLight3D.new()
    _flash_light.light_color = Color(1.0, 0.75, 0.4)
    _flash_light.light_energy = 2.0
    _flash_light.omni_range = 6.0
    _flash_light.visible = false
    _muzzle.add_child(_flash_light)

func set_locomotion(speed: float) -> void:
    _last_speed = speed
    if _dead or _hit_t > 0.0:
        return
    if speed > 3.0 and _clips.has("run"):
        _play_clip(_clips["run"])
        if _anim != null:
            _anim.speed_scale = clampf(speed / 3.4, 0.8, 1.3)
    elif speed > 0.25 and _clips.has("walk"):
        _play_clip(_clips["walk"])
        if _anim != null:
            _anim.speed_scale = clampf(speed / 1.9, 0.65, 1.25)
    elif _clips.has("idle"):
        _play_clip(_clips["idle"])
        if _anim != null:
            _anim.speed_scale = 1.0

func play_shoot() -> void:
    if _dead:
        return
    _flash.visible = true
    _flash_light.visible = true
    _flash_t = 0.055
    var s: float = randf_range(0.8, 1.2)
    _flash.scale = Vector3(s, s, s)
    _kick = 0.03

func play_hit() -> void:
    if _dead:
        return
    _hit_t = 0.28
    if _flinch_tween != null and _flinch_tween.is_valid():
        _flinch_tween.kill()
    _flinch_tween = create_tween()
    _flinch_tween.tween_property(_fall_pivot, "rotation:x", -0.20, 0.07)
    _flinch_tween.tween_property(_fall_pivot, "rotation:x", 0.0, 0.18)

func play_death() -> void:
    _dead = true
    _flash.visible = false
    _flash_light.visible = false
    if _anim != null:
        _anim.stop()
    if _flinch_tween != null and _flinch_tween.is_valid():
        _flinch_tween.kill()
    var tw := create_tween()
    tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tw.tween_property(_fall_pivot, "rotation:x", -1.52, 0.55)
    tw.parallel().tween_property(_fall_pivot, "rotation:z", 0.07, 0.55)

func set_aim_pitch(_p: float) -> void:
    pass # pose comes from the model clips; rifle is hand-attached

func get_muzzle_global() -> Vector3:
    return _muzzle.global_position if _muzzle != null else global_position

func _process(delta: float) -> void:
    if not _rifle_scaled and _rifle_root != null:
        var gs: float = _rifle_root.global_transform.basis.x.length()
        if gs > 0.0001 and gs < 0.9:
            _rifle_root.scale = Vector3.ONE / gs # counter the skeleton cm->m scale
            _rifle_scaled = true
        elif gs >= 0.9:
            _rifle_scaled = true
    if _flash_t > 0.0:
        _flash_t -= delta
        if _flash_t <= 0.0 and _flash != null:
            _flash.visible = false
            _flash_light.visible = false
    if _rifle_root != null:
        _kick = lerpf(_kick, 0.0, 1.0 - exp(-14.0 * delta))
        _rifle_root.position = _rifle_base_pos + Vector3(0, 0, _kick)
    if _hit_t > 0.0:
        _hit_t -= delta
        if _hit_t <= 0.0 and not _dead:
            _current_clip = ""
            set_locomotion(_last_speed)
