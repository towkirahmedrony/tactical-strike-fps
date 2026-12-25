extends Node3D
## Game scene root: spawns player + enemies from level data, wires signals, handles flow.

var _player: Node3D
var _started: bool = false

func _ready() -> void:
    var level: Node3D = $Level
    var spawn: Dictionary = level.call("get_player_spawn")
    var player_scene: PackedScene = load("res://scenes/player.tscn")
    _player = player_scene.instantiate() as Node3D
    _player.position = spawn["pos"]
    _player.rotation.y = float(spawn["yaw"])
    add_child(_player)
    var enemy_scene: PackedScene = load("res://scenes/enemy.tscn")
    var spawns: Array = level.call("get_enemy_spawns")
    for entry in spawns:
        var e: Node3D = enemy_scene.instantiate() as Node3D
        e.position = entry["pos"]
        add_child(e)
        e.call("set_patrol_points", entry["patrol"])
        GameManager.register_enemy(e)
    GameManager.register_player(_player)
    _player.footstep.connect(func() -> void: SoundBank.play("step", -12.0, randf_range(0.92, 1.08)))
    var hud: Node = $HUD
    hud.call("bind_player", _player)
    _started = true
    GameManager.capture_mouse()

func is_started() -> bool:
    return _started

func get_player_node() -> Node3D:
    return _player
