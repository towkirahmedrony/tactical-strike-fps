extends Node
## SoundBank: preloaded SFX streams + a small player pool (no per-shot allocation).

const STREAMS := {
    "shot": "res://assets/audio/shot.wav",
    "enemy_shot": "res://assets/audio/enemy_shot.wav",
    "reload": "res://assets/audio/reload.wav",
    "empty": "res://assets/audio/empty_click.wav",
    "hit": "res://assets/audio/hit.wav",
    "hurt": "res://assets/audio/hurt.wav",
    "death": "res://assets/audio/death.wav",
    "ui": "res://assets/audio/ui_click.wav",
    "step": "res://assets/audio/footstep.wav",
}

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    for key_name in STREAMS:
        var s: Resource = load(STREAMS[key_name])
        if s != null:
            _streams[key_name] = s
    for i in 10:
        var p := AudioStreamPlayer.new()
        p.bus = "Master"
        add_child(p)
        _pool.append(p)

func get_stream(stream_name: String) -> AudioStream:
    return _streams.get(stream_name) as AudioStream

func play(stream_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
    var s := get_stream(stream_name)
    if s == null:
        return
    for p in _pool:
        if not p.playing:
            p.stream = s
            p.volume_db = volume_db
            p.pitch_scale = pitch
            p.play()
            return

func play_shot() -> void:
    play("shot", -2.0, randf_range(0.96, 1.05))

func play_ui() -> void:
    play("ui", -6.0, 1.0)
