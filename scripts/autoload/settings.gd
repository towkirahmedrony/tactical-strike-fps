extends Node
## Graphics quality presets + persistence. Default: Medium (1).
signal quality_changed(quality: int)

enum Quality { LOW, MEDIUM, HIGH }
const SAVE_PATH := "user://settings.cfg"
const SCALES := [0.7, 0.85, 1.0]
const SHADOW_ATLAS := [1024, 2048, 4096]
const MSAA := [0, 1, 2] # Viewport MSAA enum: disabled, 2x, 4x

var quality: int = Quality.MEDIUM

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _load()
    apply()

func quality_name(q: int = -1) -> String:
    var idx: int = quality if q < 0 else q
    return ["Low", "Medium", "High"][idx]

func set_quality(q: int) -> void:
    quality = clampi(q, 0, 2)
    apply()
    _save()
    quality_changed.emit(quality)

func cycle_quality() -> void:
    set_quality((quality + 1) % 3)

func apply() -> void:
    var vp := get_viewport()
    if vp != null:
        vp.scaling_3d_scale = SCALES[quality]
        vp.msaa_3d = MSAA[quality] as Viewport.MSAA
    RenderingServer.directional_shadow_atlas_set_size(SHADOW_ATLAS[quality], true)
    for node in get_tree().get_nodes_in_group("world_env"):
        var env: Environment = node.get("environment")
        if env != null:
            env.glow_enabled = quality == Quality.HIGH

func _load() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) == OK:
        quality = clampi(int(cfg.get_value("graphics", "quality", Quality.MEDIUM)), 0, 2)

func _save() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("graphics", "quality", quality)
    cfg.save(SAVE_PATH)
