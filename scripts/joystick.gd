extends Control
class_name VirtualJoystick

signal value_changed(value: Vector2)

@export var radius := 82.0
var finger_id := -1
var value := Vector2.ZERO
var knob := Vector2.ZERO

func _ready() -> void:
    custom_minimum_size = Vector2(radius * 2.3, radius * 2.3)
    size = custom_minimum_size
    mouse_filter = Control.MOUSE_FILTER_STOP
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    var center := size * 0.5
    if event is InputEventScreenTouch:
        if event.pressed and finger_id == -1:
            finger_id = event.index
            _update_value(event.position - center)
        elif not event.pressed and event.index == finger_id:
            finger_id = -1
            value = Vector2.ZERO
            knob = Vector2.ZERO
            value_changed.emit(value)
            queue_redraw()
    elif event is InputEventScreenDrag and event.index == finger_id:
        _update_value(event.position - center)
    elif event is InputEventMouseButton:
        if event.pressed:
            _update_value(event.position - center)
        else:
            value = Vector2.ZERO
            knob = Vector2.ZERO
            value_changed.emit(value)
            queue_redraw()
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        _update_value(event.position - center)

func _update_value(offset: Vector2) -> void:
    knob = offset.limit_length(radius)
    value = Vector2(knob.x / radius, knob.y / radius)
    value_changed.emit(value)
    queue_redraw()

func _draw() -> void:
    var center := size * 0.5
    draw_circle(center, radius, Color(0.03, 0.06, 0.08, 0.48))
    draw_arc(center, radius, 0, TAU, 64, Color(0.25, 0.75, 0.85, 0.9), 3.0)
    draw_circle(center + knob, radius * 0.38, Color(0.15, 0.65, 0.78, 0.78))
