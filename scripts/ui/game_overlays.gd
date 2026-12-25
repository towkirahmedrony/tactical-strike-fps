extends CanvasLayer
## Pause / Victory / Game Over panels. PROCESS_MODE_ALWAYS so pause menu works while tree is paused.

var _dim: ColorRect
var _pause_panel: Control
var _victory_panel: Control
var _gameover_panel: Control
var _quality_btn: Button
var _victory_stats: Label

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 10
    _dim = ColorRect.new()
    _dim.color = Color(0.02, 0.02, 0.02, 0.62)
    _dim.set_anchors_preset(Control.PRESET_FULL_RECT)
    _dim.mouse_filter = Control.MOUSE_FILTER_STOP
    _dim.visible = false
    add_child(_dim)
    _pause_panel = _make_panel("PAUSED", "Mission paused")
    var resume_btn: Button = _pause_panel.get_meta("buttons")["resume"]
    resume_btn.pressed.connect(func() -> void: SoundBank.play_ui(); GameManager.resume_game())
    var restart_btn: Button = _pause_panel.get_meta("buttons")["restart"]
    restart_btn.pressed.connect(func() -> void: SoundBank.play_ui(); GameManager.restart_game())
    _quality_btn = _pause_panel.get_meta("buttons")["quality"]
    _quality_btn.pressed.connect(func() -> void: SoundBank.play_ui(); Settings.cycle_quality())
    var menu_btn: Button = _pause_panel.get_meta("buttons")["menu"]
    menu_btn.pressed.connect(func() -> void: SoundBank.play_ui(); GameManager.quit_to_menu())
    _victory_panel = _make_panel("MISSION ACCOMPLISHED", "All hostiles eliminated.")
    _victory_stats = _victory_panel.get_meta("subtitle")
    var v_restart: Button = _victory_panel.get_meta("buttons")["restart"]
    v_restart.pressed.connect(func() -> void: SoundBank.play_ui(); GameManager.restart_game())
    var v_menu: Button = _victory_panel.get_meta("buttons")["menu"]
    v_menu.pressed.connect(func() -> void: SoundBank.play_ui(); GameManager.quit_to_menu())
    _gameover_panel = _make_panel("KILLED IN ACTION", "You have been eliminated.")
    var g_restart: Button = _gameover_panel.get_meta("buttons")["restart"]
    g_restart.pressed.connect(func() -> void: SoundBank.play_ui(); GameManager.restart_game())
    var g_menu: Button = _gameover_panel.get_meta("buttons")["menu"]
    g_menu.pressed.connect(func() -> void: SoundBank.play_ui(); GameManager.quit_to_menu())
    _refresh_quality(Settings.quality)
    Settings.quality_changed.connect(_refresh_quality)
    GameManager.state_changed.connect(_on_state_changed)
    _show_none()

func _refresh_quality(q: int) -> void:
    if _quality_btn != null:
        _quality_btn.text = "Graphics: " + Settings.quality_name(q)

func _panel_style() -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = Color(0.07, 0.08, 0.06, 0.92)
    s.corner_radius_top_left = 14
    s.corner_radius_top_right = 14
    s.corner_radius_bottom_left = 14
    s.corner_radius_bottom_right = 14
    s.border_color = Color(1, 1, 1, 0.25)
    s.set_border_width_all(2)
    s.content_margin_left = 36.0
    s.content_margin_right = 36.0
    s.content_margin_top = 28.0
    s.content_margin_bottom = 28.0
    return s

func _big_button(text: String) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(360, 60)
    b.add_theme_font_size_override("font_size", 26)
    b.add_theme_color_override("font_color", Color(0.96, 0.95, 0.90))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.16, 0.17, 0.12, 0.95)
    normal.corner_radius_top_left = 10
    normal.corner_radius_top_right = 10
    normal.corner_radius_bottom_left = 10
    normal.corner_radius_bottom_right = 10
    normal.border_color = Color(1, 1, 1, 0.3)
    normal.set_border_width_all(2)
    b.add_theme_stylebox_override("normal", normal)
    var pressed := StyleBoxFlat.new()
    pressed.bg_color = Color(0.55, 0.45, 0.16, 0.95)
    pressed.corner_radius_top_left = 10
    pressed.corner_radius_top_right = 10
    pressed.corner_radius_bottom_left = 10
    pressed.corner_radius_bottom_right = 10
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_stylebox_override("focus", _panel_style())
    return b

func _make_panel(title: String, subtitle: String) -> Control:
    var center := CenterContainer.new()
    center.set_anchors_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(center)
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", _panel_style())
    center.add_child(panel)
    var vbox := VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 16)
    panel.add_child(vbox)
    var title_lbl := Label.new()
    title_lbl.text = title
    title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_lbl.add_theme_font_size_override("font_size", 44)
    title_lbl.add_theme_color_override("font_color", Color(0.95, 0.93, 0.84))
    vbox.add_child(title_lbl)
    var sub := Label.new()
    sub.text = subtitle
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub.add_theme_font_size_override("font_size", 20)
    sub.add_theme_color_override("font_color", Color(0.8, 0.8, 0.72))
    vbox.add_child(sub)
    var spacer := Control.new()
    spacer.custom_minimum_size = Vector2(1, 8)
    vbox.add_child(spacer)
    var buttons: Dictionary = {}
    if title == "PAUSED":
        buttons["resume"] = _add_btn(vbox, "RESUME")
        buttons["restart"] = _add_btn(vbox, "RESTART MISSION")
        buttons["quality"] = _add_btn(vbox, "Graphics: Medium")
        buttons["menu"] = _add_btn(vbox, "ABORT TO MENU")
    else:
        buttons["restart"] = _add_btn(vbox, "PLAY AGAIN")
        buttons["menu"] = _add_btn(vbox, "MAIN MENU")
    center.set_meta("buttons", buttons)
    center.set_meta("subtitle", sub)
    center.visible = false
    return center

func _add_btn(vbox: VBoxContainer, text: String) -> Button:
    var b := _big_button(text)
    vbox.add_child(b)
    return b

func _focus_first(panel: Control) -> void:
    var buttons: Dictionary = panel.get_meta("buttons")
    for key_name in buttons:
        (buttons[key_name] as Button).grab_focus()
        return

func _show_none() -> void:
    _dim.visible = false
    _pause_panel.visible = false
    _victory_panel.visible = false
    _gameover_panel.visible = false

func _on_state_changed(state: int) -> void:
    _show_none()
    match state:
        GameManager.GameState.PAUSED:
            _dim.visible = true
            _pause_panel.visible = true
            _focus_first(_pause_panel)
        GameManager.GameState.WON:
            _dim.visible = true
            _victory_panel.visible = true
            _victory_stats.text = "Facility cleared. Outstanding work, soldier."
            _focus_first(_victory_panel)
        GameManager.GameState.LOST:
            _dim.visible = true
            _gameover_panel.visible = true
            _focus_first(_gameover_panel)
