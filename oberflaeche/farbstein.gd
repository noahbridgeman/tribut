class_name Farbstein
extends Button
## Farbe der Figur: rundes Mosaik in einem Ring aus Steinen. Gewählt ist der Ring weiß.

const GROSS := 58.0

var _farbe: Color


func _init(farbe: Color) -> void:
	_farbe = farbe
	custom_minimum_size = Vector2(GROSS, GROSS)
	toggle_mode = true
	for z: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		add_theme_stylebox_override(z, StyleBoxEmpty.new())
	Mosaik.fein(self)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if is_hovered() or has_focus(true):
		r = r.grow(1.5)
	draw_texture_rect(Mosaik.RING, Rect2(r.position + Vector2(1.5, 3), r.size), false, Color(0, 0, 0, 0.35))
	draw_texture_rect(Mosaik.SCHEIBE, r, false, _farbe.lightened(0.04))
	draw_texture_rect(Mosaik.RING_HELL if button_pressed else Mosaik.RING, r, false)
