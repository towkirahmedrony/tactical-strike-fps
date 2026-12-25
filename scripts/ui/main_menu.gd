extends Node
## Main menu: title, deploy, graphics quality, help. Builds UI in code over a dark backdrop.

const GAME_SCENE := "res://scenes/game.tscn"
var _quality_btn: Button
var _play_btn: Button

func _ready() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var bg := ColorRect.new()
    bg.color = Color(0.13, 0.14, 0.10)
    bg.set_anchors_preset(Control.PRESET_FULL_RECT)
    layer.add_child(bg)
    var stripe := ColorRect.new()
    stripe.color = Color(0.55, 0.45, 0.16)
    stripe.set_anchors_preset(Control.PRESET_CENTER_TOP)
    stripe.offset_left = -320
    stripe.offset_top = 150
    stripe.offset_right = 320
    stripe.offset_bottom = 156
    layer.add_child(stripe)
    var center := CenterContainer.new()
    center.set_anchors_preset(Control.PRESET_FULL_RECT)
    layer.add_child(center)
    var vbox := VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 18)
    vbox.custom_minimum_size = Vector2(560, 0)
    center.add_child(vbox)
    var title := _label("TACTICAL STRIKE", 68)
    vbox.add_child(title)
    var subtitle := _label("TRAINING FACILITY · MOBILE FPS", 22, Color(0.78, 0.78, 0.68))
    vbox.add_child(subtitle)
    var spacer := Control.new()
    spacer.custom_minimum_size = Vector2(1, 22)
    vbox.add_child(spacer)
    _play_btn = _button("DEPLOY — START MISSION")
    _play_btn.pressed.connect(_on_play)
    vbox.add_child(_play_btn)
    _quality_btn = _button("Graphics: Medium")
    _quality_btn.pressed.connect(func() -> void: SoundBank.play_ui(); Settings.cycle_quality())
    vbox.add_child(_quality_btn)
    Settings.quality_changed.connect(func(q: int) -> void: _quality_btn.text = "Graphics: " + Settings.quality_name(q))
    _quality_btn.text = "Graphics: " + Settings.quality_name()
    if not OS.has_feature("mobile"):
        var quit_btn := _button("QUIT")
        quit_btn.pressed.connect(func() -> void: get_tree().quit())
        vbox.add_child(quit_btn)
    var help := _label("Eliminate all hostiles and survive.
Left stick move · drag right side to look · FIRE / AIM / RLD / JUMP buttons.
Desktop: WASD + mouse, LMB fire, RMB aim, R reload, Esc pause.", 17, Color(0.82, 0.82, 0.74))
    help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    vbox.add_child(help)
    var foot := _label("Godot 4 · Mobile renderer · Offline single-player", 14, Color(0.6, 0.6, 0.54))
    vbox.add_child(foot)
    _play_btn.grab_focus.call_deferred()

func _label(text: String, size_px: int, color: Color = Color(0.95, 0.94, 0.88)) -> Label:
    var l := Label.new()
    l.text = text
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", size_px)
    l.add_theme_color_override("font_color", color)
    return l

func _button(text: String) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(560, 64)
    b.add_theme_font_size_override("font_size", 28)
    b.add_theme_color_override("font_color", Color(0.96, 0.95, 0.90))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.20, 0.21, 0.14, 0.95)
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
    return b

func _on_play() -> void:
    SoundBank.play_ui()
    get_tree().change_scene_to_file(GAME_SCENE)
