extends Control
## Left-thumb virtual joystick. Claims touches in _input so look drags elsewhere stay free.
signal vector_changed(v: Vector2)

const RADIUS := 78.0
const DEADZONE := 0.12

var _touch_id: int = -1
var _knob: Vector2 = Vector2.ZERO
var _value: Vector2 = Vector2.ZERO

func _ready() -> void:
    custom_minimum_size = Vector2(180, 180)
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func _center_global() -> Vector2:
    return global_position + size * 0.5

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var st := event as InputEventScreenTouch
        if st.pressed and _touch_id == -1:
            if st.position.distance_to(_center_global()) <= RADIUS * 1.5:
                _touch_id = st.index
                _update_from(st.position)
                get_viewport().set_input_as_handled()
        elif not st.pressed and st.index == _touch_id:
            _touch_id = -1
            _knob = Vector2.ZERO
            _set_value(Vector2.ZERO)
            get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag:
        var sd := event as InputEventScreenDrag
        if sd.index == _touch_id:
            _update_from(sd.position)
            get_viewport().set_input_as_handled()

func _update_from(screen_pos: Vector2) -> void:
    var off: Vector2 = screen_pos - _center_global()
    if off.length() > RADIUS:
        off = off.normalized() * RADIUS
    _knob = off
    var v: Vector2 = off / RADIUS
    var mag: float = v.length()
    if mag < DEADZONE:
        v = Vector2.ZERO
    elif mag > 0.001:
        v = v.normalized() * ((mag - DEADZONE) / (1.0 - DEADZONE))
    _set_value(v)
    queue_redraw()

func _set_value(v: Vector2) -> void:
    if v != _value:
        _value = v
        vector_changed.emit(v)
    queue_redraw()

func _draw() -> void:
    var c: Vector2 = size * 0.5
    draw_circle(c, RADIUS, Color(1, 1, 1, 0.10))
    draw_arc(c, RADIUS, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 3.0)
    draw_circle(c + _knob, 34.0, Color(1, 1, 1, 0.32))
    draw_arc(c + _knob, 34.0, 0.0, TAU, 32, Color(1, 1, 1, 0.55), 2.5)
