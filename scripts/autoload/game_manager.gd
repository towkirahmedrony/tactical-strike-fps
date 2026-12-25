extends Node
## Central game state: PLAYING / PAUSED / WON / LOST, enemy registry, input actions.
signal state_changed(state: int)
signal enemies_changed(alive: int, total: int)
signal player_health_changed(hp: int, max_hp: int)

enum GameState { PLAYING, PAUSED, WON, LOST }
const MAIN_SCENE := "res://scenes/main.tscn"

var state: int = GameState.PLAYING
var player: Node = null
var _enemies: Array = []
var _total_enemies: int = 0

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _setup_input_actions()

static func key(code: int) -> InputEventKey:
    var e := InputEventKey.new()
    e.physical_keycode = code
    return e

static func mouse_btn(idx: int) -> InputEventMouseButton:
    var e := InputEventMouseButton.new()
    e.button_index = idx as MouseButton
    return e

func _setup_input_actions() -> void:
    _bind("move_forward", [key(KEY_W), key(KEY_UP)])
    _bind("move_back", [key(KEY_S), key(KEY_DOWN)])
    _bind("move_left", [key(KEY_A), key(KEY_LEFT)])
    _bind("move_right", [key(KEY_D), key(KEY_RIGHT)])
    _bind("jump", [key(KEY_SPACE)])
    _bind("sprint", [key(KEY_SHIFT)])
    _bind("fire", [mouse_btn(MOUSE_BUTTON_LEFT)])
    _bind("aim", [mouse_btn(MOUSE_BUTTON_RIGHT)])
    _bind("reload", [key(KEY_R)])
    _bind("pause_game", [key(KEY_ESCAPE), key(KEY_P)])

func _bind(action: StringName, events: Array) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    for e in events:
        if not InputMap.action_has_event(action, e):
            InputMap.action_add_event(action, e)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("pause_game") and not event.is_echo():
        if state == GameState.PLAYING:
            pause_game()
        elif state == GameState.PAUSED:
            resume_game()

func register_player(p: Node) -> void:
    player = p
    if p.has_signal("health_changed"):
        p.health_changed.connect(func(hp: int, max_hp: int) -> void: player_health_changed.emit(hp, max_hp))
    if p.has_signal("died"):
        p.died.connect(_on_player_died)
    if p.has_method("get_health") and p.has_method("get_max_health"):
        player_health_changed.emit(int(p.call("get_health")), int(p.call("get_max_health")))

func register_enemy(e: Node) -> void:
    _enemies.append(e)
    _total_enemies += 1
    if e.has_signal("died"):
        e.died.connect(_on_enemy_died.bind(e))
    _emit_enemies_changed()

func alive_enemies() -> int:
    var n := 0
    for e in _enemies:
        if is_instance_valid(e) and e.has_method("is_alive") and bool(e.call("is_alive")):
            n += 1
    return n

func _emit_enemies_changed() -> void:
    enemies_changed.emit(alive_enemies(), _total_enemies)

func _on_enemy_died(_e: Node) -> void:
    _emit_enemies_changed()
    if state == GameState.PLAYING and alive_enemies() == 0:
        _set_state(GameState.WON)

func _on_player_died() -> void:
    if state == GameState.PLAYING:
        _set_state(GameState.LOST)

func _set_state(s: int) -> void:
    state = s
    state_changed.emit(s)
    if s == GameState.WON or s == GameState.LOST:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        get_tree().paused = true # freeze gameplay behind the end panel (overlay is PROCESS_MODE_ALWAYS)

func pause_game() -> void:
    if state != GameState.PLAYING:
        return
    _set_state(GameState.PAUSED)
    get_tree().paused = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func resume_game() -> void:
    if state != GameState.PAUSED:
        return
    get_tree().paused = false
    _set_state(GameState.PLAYING)
    _capture_mouse()

func restart_game() -> void:
    get_tree().paused = false
    state = GameState.PLAYING
    _enemies.clear()
    _total_enemies = 0
    get_tree().reload_current_scene()

func quit_to_menu() -> void:
    get_tree().paused = false
    state = GameState.PLAYING
    player = null
    _enemies.clear()
    _total_enemies = 0
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    get_tree().change_scene_to_file(MAIN_SCENE)

func _capture_mouse() -> void:
    if not OS.has_feature("mobile") and DisplayServer.get_name() != "headless":
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func capture_mouse() -> void:
    _capture_mouse()
