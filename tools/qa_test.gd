extends SceneTree
## Headless gameplay smoke test: godot --headless --path . --script res://tools/qa_test.gd
## Exits 0 when all checks pass, 1 otherwise.

var _failures: int = 0

func _check(cond: bool, label: String) -> void:
    if cond:
        print("PASS: ", label)
    else:
        _failures += 1
        printerr("FAIL: ", label)

func _wait_physics(frames: int) -> void:
    for i in frames:
        await physics_frame

func _initialize() -> void:
    var scene: PackedScene = load("res://scenes/game.tscn")
    _check(scene != null, "game scene loads")
    if scene == null:
        quit(1)
        return
    var game: Node = scene.instantiate()
    root.add_child(game)
    await _wait_physics(10)
    var manager: Node = root.get_node("GameManager")
    var player: Node3D = game.get_node_or_null("Player")
    _check(player != null, "player spawned")
    var enemies: Array = game.get_tree().get_nodes_in_group("enemies")
    _check(enemies.size() == 6, "6 enemies spawned (got %d)" % enemies.size())
    _check(int(manager.call("alive_enemies")) == 6, "manager tracks 6 alive")
    if player == null:
        print("QA abort: no player")
        quit(1)
        return
    var weapon: Node = player.call("get_weapon")
    _check(weapon != null, "weapon exists")
    _check(int(weapon.get("ammo_mag")) == 30, "magazine starts at 30")
    player.set_global_position(Vector3(0, 0.1, 12))
    player.rotation.y = 0.0
    await _wait_physics(20)
    weapon.call("set_trigger", true)
    await _wait_physics(40)
    weapon.call("set_trigger", false)
    var after: int = int(weapon.get("ammo_mag"))
    _check(after < 30, "firing consumes ammo (%d left)" % after)
    weapon.call("start_reload")
    await _wait_physics(150)
    _check(int(weapon.get("ammo_mag")) == 30, "reload refills magazine")
    var hp_before: int = int(player.call("get_health"))
    player.call("take_damage", 10, Vector3.ZERO)
    _check(int(player.call("get_health")) == hp_before - 10, "player takes damage")
    player.call("heal", 100)
    var enemy0: Node = enemies[0]
    var epos: Vector3 = (enemy0 as Node3D).global_position
    player.set_global_position(epos + Vector3(3.0, 0.1, 2.0))
    (enemy0 as Node3D).rotation.y = atan2(-(player.global_position - epos).normalized().x, -(player.global_position - epos).normalized().z)
    await _wait_physics(120)
    _check(int(enemy0.call("get_ai_state")) == 2 or int(enemy0.call("get_ai_state")) == 3, "enemy detects player and alerts/combats (state %d)" % int(enemy0.call("get_ai_state")))
    for e in enemies:
        e.call("take_damage", 1000, Vector3.ZERO)
    await _wait_physics(5)
    _check(int(manager.call("alive_enemies")) == 0, "all enemies eliminated")
    _check(int(manager.get("state")) == 2, "victory state reached (state=%d)" % int(manager.get("state")))
    print("QA done, failures=", _failures)
    quit(1 if _failures > 0 else 0)
