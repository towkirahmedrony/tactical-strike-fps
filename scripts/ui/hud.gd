extends CanvasLayer
## In-game HUD + touch controls. Event-driven from player/manager signals (no per-frame polling).

var _player: Node = null
var _health_bar: ProgressBar
var _health_fill: StyleBoxFlat
var _health_label: Label
var _ammo_label: Label
var _enemies_label: Label
var _hitmarker: Control
var _hit_alpha: float = 0.0
var _flash_rect: ColorRect
var _flash_alpha: float = 0.0
var _low_hp: bool = false
var _mag: int = 30
var _reserve: int = 120

func _ready() -> void:
    layer = 5
    var root := Control.new()
    root.name = "Root"
    root.set_anchors_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)
    _flash_rect = ColorRect.new()
    _flash_rect.color = Color(0.75, 0.08, 0.04, 0.0)
    _flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
    _flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(_flash_rect)
    _build_top(root)
    _build_center(root)
    _build_touch(root)
    GameManager.enemies_changed.connect(_on_enemies_changed)
    _on_enemies_changed(GameManager.alive_enemies(), 0)

func _label(parent: Control, text: String, font_size: int, color: Color = Color(0.95, 0.94, 0.88)) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
    l.add_theme_constant_override("shadow_offset_x", 2)
    l.add_theme_constant_override("shadow_offset_y", 2)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(l)
    return l

func _style(bg: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.corner_radius_top_left = 10
    s.corner_radius_top_right = 10
    s.corner_radius_bottom_left = 10
    s.corner_radius_bottom_right = 10
    s.border_color = Color(1, 1, 1, 0.4)
    s.set_border_width_all(2)
    return s

func _build_top(root: Control) -> void:
    _health_bar = ProgressBar.new()
    _health_bar.min_value = 0.0
    _health_bar.max_value = 100.0
    _health_bar.value = 100.0
    _health_bar.show_percentage = false
    _health_bar.custom_minimum_size = Vector2(240, 24)
    _health_bar.add_theme_stylebox_override("background", _style(Color(0.05, 0.05, 0.05, 0.55)))
    _health_fill = _style(Color(0.72, 0.74, 0.58, 0.9))
    _health_bar.add_theme_stylebox_override("fill", _health_fill)
    _health_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
    _health_bar.offset_left = 24
    _health_bar.offset_top = 20
    _health_bar.offset_right = 264
    _health_bar.offset_bottom = 44
    _health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(_health_bar)
    _health_label = _label(root, "HP 100", 22)
    _health_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
    _health_label.offset_left = 24
    _health_label.offset_top = 48
    _health_label.offset_right = 264
    _health_label.offset_bottom = 78
    _enemies_label = _label(root, "HOSTILES 6", 26)
    _enemies_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _enemies_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
    _enemies_label.offset_left = -140
    _enemies_label.offset_top = 16
    _enemies_label.offset_right = 140
    _enemies_label.offset_bottom = 52
    var pause_btn := _make_button(root, "II", 30)
    pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    pause_btn.offset_left = -92
    pause_btn.offset_top = 18
    pause_btn.offset_right = -24
    pause_btn.offset_bottom = 82
    pause_btn.pressed.connect(func() -> void: SoundBank.play_ui(); GameManager.pause_game())

func _make_button(parent: Control, text: String, font_size: int) -> Button:
    var b := Button.new()
    b.text = text
    b.toggle_mode = false
    b.add_theme_font_size_override("font_size", font_size)
    b.add_theme_color_override("font_color", Color(0.96, 0.95, 0.90))
    b.add_theme_stylebox_override("normal", _style(Color(0.08, 0.09, 0.07, 0.55)))
    b.add_theme_stylebox_override("hover", _style(Color(0.16, 0.17, 0.13, 0.65)))
    var pressed_style := _style(Color(0.55, 0.45, 0.16, 0.80))
    b.add_theme_stylebox_override("pressed", pressed_style)
    b.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0)))
    parent.add_child(b)
    return b

func _build_center(root: Control) -> void:
    var cross := Control.new()
    cross.set_anchors_preset(Control.PRESET_CENTER)
    cross.offset_left = -16
    cross.offset_top = -16
    cross.offset_right = 16
    cross.offset_bottom = 16
    cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(cross)
    var cc := Color(0.95, 0.95, 0.9, 0.9)
    _cross_bar(cross, Rect2(15, 3, 2, 6), cc)
    _cross_bar(cross, Rect2(15, 23, 2, 6), cc)
    _cross_bar(cross, Rect2(3, 15, 6, 2), cc)
    _cross_bar(cross, Rect2(23, 15, 6, 2), cc)
    _hitmarker = Control.new()
    _hitmarker.set_anchors_preset(Control.PRESET_CENTER)
    _hitmarker.offset_left = -22
    _hitmarker.offset_top = -22
    _hitmarker.offset_right = 22
    _hitmarker.offset_bottom = 22
    _hitmarker.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _hitmarker.modulate.a = 0.0
    root.add_child(_hitmarker)
    var hc := Color(1.0, 0.85, 0.4, 1.0)
    _cross_bar(_hitmarker, Rect2(4, 4, 9, 3), hc, 0.7)
    _cross_bar(_hitmarker, Rect2(31, 4, 9, 3), hc, -0.7)
    _cross_bar(_hitmarker, Rect2(4, 37, 9, 3), hc, -0.7)
    _cross_bar(_hitmarker, Rect2(31, 37, 9, 3), hc, 0.7)

func _cross_bar(parent: Control, rect: Rect2, color: Color, rot: float = 0.0) -> void:
    var r := ColorRect.new()
    r.color = color
    r.position = rect.position
    r.size = rect.size
    r.pivot_offset = rect.size * 0.5
    r.rotation = rot
    r.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(r)

func _build_touch(root: Control) -> void:
    var joy := Control.new()
    joy.name = "Joystick"
    joy.set_script(load("res://scripts/ui/virtual_joystick.gd"))
    joy.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    joy.offset_left = 36
    joy.offset_top = -216
    joy.offset_right = 216
    joy.offset_bottom = -36
    root.add_child(joy)
    joy.vector_changed.connect(func(v: Vector2) -> void: if _player != null: _player.set("touch_move", v))
    _ammo_label = _label(root, "30 / 120", 44)
    _ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _ammo_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    _ammo_label.offset_left = -320
    _ammo_label.offset_top = -366
    _ammo_label.offset_right = -36
    _ammo_label.offset_bottom = -310
    var fire_btn := _make_button(root, "FIRE", 30)
    fire_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    fire_btn.offset_left = -188
    fire_btn.offset_top = -182
    fire_btn.offset_right = -36
    fire_btn.offset_bottom = -42
    fire_btn.button_down.connect(func() -> void: _set_trigger(true))
    fire_btn.button_up.connect(func() -> void: _set_trigger(false))
    var aim_btn := _make_button(root, "AIM", 26)
    aim_btn.toggle_mode = true
    aim_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    aim_btn.offset_left = -196
    aim_btn.offset_top = -322
    aim_btn.offset_right = -56
    aim_btn.offset_bottom = -226
    aim_btn.toggled.connect(func(on: bool) -> void: if _player != null: _player.call("set_aiming", on))
    var reload_btn := _make_button(root, "RLD", 26)
    reload_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    reload_btn.offset_left = -332
    reload_btn.offset_top = -182
    reload_btn.offset_right = -212
    reload_btn.offset_bottom = -102
    reload_btn.pressed.connect(func() -> void: _weapon_call("start_reload"))
    var jump_btn := _make_button(root, "JUMP", 26)
    jump_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    jump_btn.offset_left = -332
    jump_btn.offset_top = -322
    jump_btn.offset_right = -222
    jump_btn.offset_bottom = -226
    jump_btn.pressed.connect(func() -> void: if _player != null: _player.call("queue_jump"))
    if not OS.has_feature("mobile"):
        var hint := _label(root, "WASD move · Shift sprint · Space jump · LMB fire · RMB aim · R reload", 16, Color(1, 1, 1, 0.55))
        hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
        hint.offset_left = -420
        hint.offset_top = -42
        hint.offset_right = 420
        hint.offset_bottom = -14

func _weapon_call(method: StringName) -> void:
    if _player != null:
        var w: Node = _player.call("get_weapon")
        if w != null:
            w.call(method)

func _set_trigger(held: bool) -> void:
    if _player != null:
        var w: Node = _player.call("get_weapon")
        if w != null:
            w.call("set_trigger", held)

func bind_player(p: Node) -> void:
    _player = p
    p.health_changed.connect(_on_health_changed)
    p.ammo_changed.connect(_on_ammo_changed)
    p.hit_confirmed.connect(_on_hit_confirmed)
    p.hurt.connect(func() -> void: _flash_alpha = 0.34)
    _on_health_changed(int(p.call("get_health")), int(p.call("get_max_health")))
    var w: Node = p.call("get_weapon")
    if w != null:
        _on_ammo_changed(int(w.get("ammo_mag")), int(w.get("ammo_reserve")))

func _on_health_changed(hp: int, max_hp: int) -> void:
    if _health_bar != null:
        _health_bar.max_value = float(max_hp)
        _health_bar.value = float(hp)
    if _health_label != null:
        _health_label.text = "HP %d" % hp
    _low_hp = hp <= 30 and hp > 0
    if _health_fill != null:
        _health_fill.bg_color = Color(0.85, 0.25, 0.18, 0.9) if _low_hp else Color(0.72, 0.74, 0.58, 0.9)

func _on_ammo_changed(mag: int, reserve: int) -> void:
    _mag = mag
    _reserve = reserve
    if _ammo_label != null:
        _ammo_label.text = "%d / %d" % [mag, reserve]
        _ammo_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if mag == 0 else Color(0.95, 0.94, 0.88))

func _on_enemies_changed(alive: int, total: int) -> void:
    if _enemies_label != null and total > 0:
        _enemies_label.text = "HOSTILES %d" % alive

func _on_hit_confirmed() -> void:
    _hit_alpha = 1.0

func _process(delta: float) -> void:
    if _hitmarker != null and _hit_alpha > 0.0:
        _hit_alpha = maxf(0.0, _hit_alpha - delta * 3.5)
        _hitmarker.modulate.a = _hit_alpha
    var a: float = _flash_alpha
    if _low_hp:
        a = maxf(a, 0.10 + 0.07 * sin(Time.get_ticks_msec() * 0.006))
    if _flash_alpha > 0.0:
        _flash_alpha = maxf(0.0, _flash_alpha - delta * 1.6)
    if _flash_rect != null:
        _flash_rect.color.a = a

func _unhandled_input(event: InputEvent) -> void:
    if _player == null:
        return
    if event.is_action_pressed("fire") and not event.is_echo():
        _set_trigger(true)
    elif event.is_action_released("fire"):
        _set_trigger(false)
    if event.is_action_pressed("aim") and not event.is_echo():
        _player.call("set_aiming", true)
    elif event.is_action_released("aim"):
        _player.call("set_aiming", false)
    if event.is_action_pressed("reload") and not event.is_echo():
        _weapon_call("start_reload")
