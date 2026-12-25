extends Node3D
## Procedural articulated soldier: proportioned body, uniform/helmet/vest, rifle, coded animation clips.
## Swap point: replace this builder with a rigged GLB under assets/characters/ later.

var _anim: AnimationPlayer
var _current_clip: String = ""
var _last_speed: float = 0.0
var _hit_t: float = 0.0
var _dead: bool = false
var _flash_t: float = 0.0
var _kick: float = 0.0
var _aim_pitch: float = 0.0
var _rifle: Node3D
var _rifle_base: Vector3
var _muzzle: Marker3D
var _flash: MeshInstance3D
var _flash_light: OmniLight3D

func _mat(color: Color, rough: float = 0.85) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    return m

func _pivot(parent: Node, pname: String, pos: Vector3) -> Node3D:
    var n := Node3D.new()
    n.name = pname
    n.position = pos
    parent.add_child(n)
    return n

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

func _sphere(parent: Node, radius: float, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var sm := SphereMesh.new()
    sm.radius = radius
    sm.height = radius * 2.0
    sm.radial_segments = 16
    sm.rings = 12
    mi.mesh = sm
    mi.material_override = mat
    mi.position = pos
    mi.scale = scl
    parent.add_child(mi)
    return mi

func _cyl(parent: Node, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = radius
    cm.bottom_radius = radius
    cm.height = height
    cm.radial_segments = 14
    mi.mesh = cm
    mi.material_override = mat
    mi.position = pos
    mi.rotation_degrees = rot_deg
    parent.add_child(mi)
    return mi

func _ready() -> void:
    var skin := _mat(Color(0.76, 0.57, 0.43), 0.7)
    var uniform := _mat(Color(0.32, 0.34, 0.22), 0.92)
    var vest := _mat(Color(0.21, 0.22, 0.15), 0.9)
    var helmet_mat := _mat(Color(0.24, 0.26, 0.17), 0.75)
    var boots := _mat(Color(0.15, 0.11, 0.08), 0.95)
    var gun := _mat(Color(0.12, 0.12, 0.13), 0.5)
    var dark := _mat(Color(0.08, 0.08, 0.09), 0.6)
    var body := _pivot(self, "BodyPivot", Vector3.ZERO)
    var hips := _pivot(body, "Hips", Vector3(0, 0.98, 0))
    _box(hips, Vector3(0.36, 0.24, 0.22), Vector3.ZERO, uniform)
    var torso := _pivot(hips, "TorsoPivot", Vector3(0, 0.08, 0))
    _box(torso, Vector3(0.46, 0.56, 0.27), Vector3(0, 0.30, 0), uniform)
    _box(torso, Vector3(0.50, 0.38, 0.33), Vector3(0, 0.32, 0.01), vest)
    for px in [-0.14, 0.0, 0.14]:
        _box(torso, Vector3(0.11, 0.15, 0.07), Vector3(px, 0.14, -0.19), vest)
    _box(torso, Vector3(0.30, 0.36, 0.13), Vector3(0, 0.34, 0.20), uniform)
    var head_p := _pivot(torso, "HeadPivot", Vector3(0, 0.60, 0))
    _cyl(head_p, 0.07, 0.09, Vector3(0, 0.03, 0), skin)
    _sphere(head_p, 0.125, Vector3(0, 0.18, 0), skin, Vector3(0.92, 1.12, 0.98))
    _sphere(head_p, 0.145, Vector3(0, 0.235, 0), helmet_mat, Vector3(1.08, 0.95, 1.14))
    _cyl(head_p, 0.15, 0.022, Vector3(0, 0.205, 0), helmet_mat)
    _box(head_p, Vector3(0.17, 0.05, 0.04), Vector3(0, 0.185, -0.105), dark)
    _make_arm(torso, "L", -1.0, uniform, skin, boots)
    _make_arm(torso, "R", 1.0, uniform, skin, boots)
    _make_leg(hips, "L", -0.12, uniform, boots)
    _make_leg(hips, "R", 0.12, uniform, boots)
    _rifle = _pivot(torso, "Rifle", Vector3(0.20, 0.36, -0.30))
    _rifle_base = _rifle.position
    _box(_rifle, Vector3(0.07, 0.11, 0.42), Vector3(0, 0, -0.08), gun)
    _box(_rifle, Vector3(0.06, 0.08, 0.26), Vector3(0, 0.01, -0.36), gun)
    _cyl(_rifle, 0.015, 0.22, Vector3(0, 0.03, -0.58), gun, Vector3(90, 0, 0))
    _box(_rifle, Vector3(0.055, 0.20, 0.09), Vector3(0, -0.14, -0.10), dark, Vector3(18, 0, 0))
    _box(_rifle, Vector3(0.06, 0.10, 0.20), Vector3(0, -0.01, 0.18), dark)
    _box(_rifle, Vector3(0.04, 0.06, 0.10), Vector3(0, 0.09, -0.02), gun)
    _muzzle = Marker3D.new()
    _muzzle.name = "Muzzle"
    _muzzle.position = Vector3(0, 0.03, -0.70)
    _rifle.add_child(_muzzle)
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
    var shoulder_l: Node3D = torso.get_node("ShoulderL")
    var elbow_l: Node3D = torso.get_node("ShoulderL/ElbowL")
    var shoulder_r: Node3D = torso.get_node("ShoulderR")
    var elbow_r: Node3D = torso.get_node("ShoulderR/ElbowR")
    shoulder_l.rotation.x = 0.9
    elbow_l.rotation = Vector3(0.4, -0.45, 0)
    shoulder_r.rotation.x = 1.25
    elbow_r.rotation.x = 0.25
    _anim = AnimationPlayer.new()
    _anim.name = "AnimationPlayer"
    add_child(_anim)
    _build_clips()
    _anim.play("idle")
    _current_clip = "idle"

func _make_arm(torso: Node3D, side: String, sgn: float, uniform: Material, skin: Material, glove_mat: Material) -> void:
    var shoulder := _pivot(torso, "Shoulder" + side, Vector3(0.30 * sgn, 0.50, 0))
    _sphere(shoulder, 0.085, Vector3.ZERO, uniform)
    _box(shoulder, Vector3(0.12, 0.34, 0.12), Vector3(0, -0.15, 0), uniform)
    var elbow := _pivot(shoulder, "Elbow" + side, Vector3(0, -0.31, 0))
    _box(elbow, Vector3(0.105, 0.30, 0.105), Vector3(0, -0.13, 0), uniform)
    _box(elbow, Vector3(0.09, 0.13, 0.09), Vector3(0, -0.33, 0), glove_mat)

func _make_leg(hips: Node3D, side: String, x: float, uniform: Material, boots: Material) -> void:
    var hip := _pivot(hips, "Hip" + side, Vector3(x, -0.06, 0))
    _box(hip, Vector3(0.15, 0.46, 0.16), Vector3(0, -0.21, 0), uniform)
    var knee := _pivot(hip, "Knee" + side, Vector3(0, -0.44, 0))
    _box(knee, Vector3(0.13, 0.42, 0.14), Vector3(0, -0.19, 0), uniform)
    _box(knee, Vector3(0.13, 0.10, 0.28), Vector3(0, -0.41, -0.05), boots)

func _track(anim: Animation, path: String, keys: Array) -> void:
    var idx: int = anim.add_track(Animation.TYPE_VALUE)
    anim.track_set_path(idx, NodePath(path))
    anim.value_track_set_update_mode(idx, Animation.UPDATE_CONTINUOUS)
    for k in keys:
        anim.track_insert_key(idx, float(k[0]), k[1])

func _v(x: float, y: float, z: float) -> Vector3:
    return Vector3(x, y, z)

func _build_clips() -> void:
    var lib := AnimationLibrary.new()
    var B := "BodyPivot/Hips"
    var T := B + "/TorsoPivot"
    var idle := Animation.new()
    idle.length = 1.4
    idle.loop_mode = Animation.LOOP_LINEAR
    _track(idle, T + ":rotation", [[0.0, _v(0.02,0,0)], [0.7, _v(-0.01,0,0)], [1.4, _v(0.02,0,0)]])
    _track(idle, T + "/HeadPivot:rotation", [[0.0, _v(0,0.25,0)], [0.6, _v(0,-0.15,0)], [1.1, _v(0,0.3,0)], [1.4, _v(0,0.25,0)]])
    _track(idle, T + "/ShoulderL:rotation", [[0.0, _v(0.9,0,0)], [1.4, _v(0.9,0,0)]])
    _track(idle, T + "/ShoulderR:rotation", [[0.0, _v(1.25,0,0)], [1.4, _v(1.25,0,0)]])
    _track(idle, ":rotation", [[0.0, _v(0,0,0)], [1.4, _v(0,0,0)]])
    lib.add_animation("idle", idle)
    var walk := _locomotion_clip(false)
    lib.add_animation("walk", walk)
    var run := _locomotion_clip(true)
    lib.add_animation("run", run)
    var hit := Animation.new()
    hit.length = 0.3
    _track(hit, T + ":rotation", [[0.0, _v(0,0,0)], [0.08, _v(-0.30,0,0)], [0.3, _v(0,0,0)]])
    _track(hit, T + "/HeadPivot:rotation", [[0.0, _v(0,0,0)], [0.08, _v(-0.22,0.15,0)], [0.3, _v(0,0,0)]])
    _track(hit, T + "/ShoulderR:rotation", [[0.0, _v(1.25,0,0)], [0.08, _v(1.05,0,0)], [0.3, _v(1.25,0,0)]])
    lib.add_animation("hit", hit)
    var death := Animation.new()
    death.length = 0.9
    _track(death, "BodyPivot:rotation", [[0.0, _v(0,0,0)], [0.55, _v(-1.52,0,0.06)], [0.9, _v(-1.52,0,0.06)]])
    _track(death, T + ":rotation", [[0.0, _v(0,0,0)], [0.9, _v(-0.08,0.2,0)]])
    _track(death, T + "/ShoulderL:rotation", [[0.0, _v(0.9,0,0)], [0.9, _v(0.25,0,0.7)]])
    _track(death, T + "/ShoulderR:rotation", [[0.0, _v(1.25,0,0)], [0.9, _v(0.35,0,-0.6)]])
    lib.add_animation("death", death)
    _anim.add_animation_library("", lib)

func _locomotion_clip(is_run: bool) -> Animation:
    var B := "BodyPivot/Hips"
    var T := B + "/TorsoPivot"
    var a := Animation.new()
    var len_s := 0.65 if is_run else 0.9
    var amp := 0.85 if is_run else 0.5
    var knee := -1.15 if is_run else -0.65
    var lean := 0.20 if is_run else 0.05
    a.length = len_s
    a.loop_mode = Animation.LOOP_LINEAR
    var q1: float = len_s * 0.25
    var q2: float = len_s * 0.5
    var q3: float = len_s * 0.75
    _track(a, B + "/HipL:rotation", [[0.0,_v(amp,0,0)],[q1,_v(0,0,0)],[q2,_v(-amp,0,0)],[q3,_v(0,0,0)],[len_s,_v(amp,0,0)]])
    _track(a, B + "/HipR:rotation", [[0.0,_v(-amp,0,0)],[q1,_v(0,0,0)],[q2,_v(amp,0,0)],[q3,_v(0,0,0)],[len_s,_v(-amp,0,0)]])
    _track(a, B + "/HipL/KneeL:rotation", [[0.0,_v(knee*0.25,0,0)],[q1,_v(knee,0,0)],[q2,_v(-0.08,0,0)],[q3,_v(-0.08,0,0)],[len_s,_v(knee*0.25,0,0)]])
    _track(a, B + "/HipR/KneeR:rotation", [[0.0,_v(-0.08,0,0)],[q1,_v(-0.08,0,0)],[q2,_v(knee,0,0)],[q3,_v(knee*0.25,0,0)],[len_s,_v(-0.08,0,0)]])
    _track(a, T + "/ShoulderL:rotation", [[0.0,_v(0.9-amp*0.7,0,0)],[q1,_v(0.9,0,0)],[q2,_v(0.9+amp*0.7,0,0)],[q3,_v(0.9,0,0)],[len_s,_v(0.9-amp*0.7,0,0)]])
    _track(a, T + "/ShoulderR:rotation", [[0.0,_v(1.25,0,0)],[len_s,_v(1.25,0,0)]])
    _track(a, T + ":rotation", [[0.0,_v(lean,0,0)],[q2,_v(lean+0.03,0,0)],[len_s,_v(lean,0,0)]])
    var bob := 0.05 if is_run else 0.025
    _track(a, B + ":position", [[0.0,_v(0,0.98+bob,0)],[q2,_v(0,0.98-bob,0)],[len_s,_v(0,0.98+bob,0)]])
    return a

func set_locomotion(speed: float) -> void:
    _last_speed = speed
    if _dead or _hit_t > 0.0:
        return
    var clip: String = "idle"
    var scale_s: float = 1.0
    if speed > 3.0:
        clip = "run"
        scale_s = clampf(speed / 3.4, 0.8, 1.35)
    elif speed > 0.25:
        clip = "walk"
        scale_s = clampf(speed / 2.0, 0.65, 1.25)
    if clip != _current_clip:
        _anim.play(clip)
        _current_clip = clip
    _anim.speed_scale = scale_s

func play_shoot() -> void:
    if _dead:
        return
    _flash.visible = true
    _flash_light.visible = true
    _flash_t = 0.055
    var s: float = randf_range(0.8, 1.2)
    _flash.scale = Vector3(s, s, s)
    _kick = 0.045

func play_hit() -> void:
    if _dead:
        return
    _hit_t = 0.28
    _anim.play("hit")
    _current_clip = "hit"

func play_death() -> void:
    _dead = true
    _flash.visible = false
    _flash_light.visible = false
    _anim.play("death")
    _current_clip = "death"

func set_aim_pitch(p: float) -> void:
    _aim_pitch = clampf(p, -0.4, 0.4)

func get_muzzle_global() -> Vector3:
    return _muzzle.global_position if _muzzle != null else global_position

func _process(delta: float) -> void:
    if _flash_t > 0.0:
        _flash_t -= delta
        if _flash_t <= 0.0 and _flash != null:
            _flash.visible = false
            _flash_light.visible = false
    if _hit_t > 0.0:
        _hit_t -= delta
        if _hit_t <= 0.0 and not _dead:
            _current_clip = ""
            set_locomotion(_last_speed)
    if _rifle != null:
        _kick = lerpf(_kick, 0.0, 1.0 - exp(-14.0 * delta))
        _rifle.position = _rifle_base + Vector3(0, 0, _kick)
        _rifle.rotation.x = _aim_pitch
