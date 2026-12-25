extends Node3D
## Pooled impact shards + bullet tracers. No per-shot allocation after warmup.

var _dust: Array = []
var _blood: Array = []
var _tracers: Array = []

func _make_shard(mat: Material) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(0.055, 0.055, 0.055)
    mi.mesh = bm
    mi.material_override = mat
    mi.visible = false
    add_child(mi)
    return mi

func _make_pool(color: Color, count: int) -> Array:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 1.0
    var pool: Array = []
    for i in count:
        pool.append({"node": _make_shard(mat), "vel": Vector3.ZERO, "life": 0.0, "max": 0.4, "active": false})
    return pool

func _ready() -> void:
    add_to_group("fx")
    _dust = _make_pool(Color(0.72, 0.64, 0.48), 32)
    _blood = _make_pool(Color(0.45, 0.08, 0.06), 32)
    var tmat := StandardMaterial3D.new()
    tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    tmat.albedo_color = Color(1.0, 0.8, 0.35)
    for i in 10:
        var mi := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(0.018, 0.018, 1.0)
        mi.mesh = bm
        mi.material_override = tmat
        mi.visible = false
        add_child(mi)
        _tracers.append({"node": mi, "life": 0.0})

func _spawn_from_pool(pool: Array, pos: Vector3, base_vel: Vector3, spread: float, count: int) -> void:
    var spawned: int = 0
    for item in pool:
        if spawned >= count:
            break
        if bool(item["active"]):
            continue
        spawned += 1
        var mi: MeshInstance3D = item["node"]
        mi.global_position = pos
        mi.visible = true
        var s: float = randf_range(0.6, 1.8)
        mi.scale = Vector3(s, s, s)
        mi.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
        var vel: Vector3 = base_vel * randf_range(0.4, 1.1)
        vel += Vector3(randf_range(-spread, spread), randf_range(0.2, spread), randf_range(-spread, spread))
        item["vel"] = vel
        item["life"] = 0.0
        item["max"] = randf_range(0.3, 0.55)
        item["active"] = true
        item["s0"] = s

func spawn_dust(pos: Vector3, normal: Vector3 = Vector3.UP) -> void:
    var n: Vector3 = normal if normal.length() > 0.1 else Vector3.UP
    _spawn_from_pool(_dust, pos, n * 2.2 + Vector3(0, 0.8, 0), 1.4, 7)

func spawn_blood(pos: Vector3) -> void:
    _spawn_from_pool(_blood, pos, Vector3(0, 0.6, 0), 1.8, 8)

func spawn_tracer(from_pos: Vector3, to_pos: Vector3) -> void:
    for item in _tracers:
        if float(item["life"]) > 0.0:
            continue
        var mi: MeshInstance3D = item["node"]
        var mid: Vector3 = (from_pos + to_pos) * 0.5
        var length: float = from_pos.distance_to(to_pos)
        if length < 0.2:
            return
        mi.visible = true
        mi.look_at_from_position(mid, to_pos, Vector3.UP)
        mi.scale = Vector3(1, 1, length)
        item["life"] = 0.08
        return

func _process(delta: float) -> void:
    for pool in [_dust, _blood]:
        for item in pool:
            if not bool(item["active"]):
                continue
            item["life"] = float(item["life"]) + delta
            var mi: MeshInstance3D = item["node"]
            var vel: Vector3 = item["vel"]
            vel.y -= 6.0 * delta
            item["vel"] = vel
            mi.global_position += vel * delta
            var frac: float = 1.0 - float(item["life"]) / float(item["max"])
            if frac <= 0.0:
                item["active"] = false
                mi.visible = false
            else:
                var s: float = maxf(0.15, frac) * float(item.get("s0", 1.0))
                mi.scale = Vector3(s, s, s)
    for item in _tracers:
        if float(item["life"]) > 0.0:
            item["life"] = float(item["life"]) - delta
            if float(item["life"]) <= 0.0:
                (item["node"] as MeshInstance3D).visible = false
