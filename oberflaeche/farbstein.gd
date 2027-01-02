class_name Farbstein
extends Button
## Farbe der Figur: Blüte aus Steinen in einem Ring. Gewählt ist der Ring terrakotta.

const GROSS := 58.0

var _platz: int  # auf dem Blatt mit den Blüten


func _init(farbe: String) -> void:
	_platz = Figur.FARBEN.keys().find(farbe)
	custom_minimum_size = Vector2(GROSS, GROSS)
	toggle_mode = true
	for z: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		add_theme_stylebox_override(z, StyleBoxEmpty.new())
	Mosaik.fein(self)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if is_hovered() or has_focus(true):
		r = r.grow(1.5)
	var g := Mosaik.FARBEN.get_height() / 2.0
	var stueck := Rect2(_platz * g, g if button_pressed else 0.0, g, g)
	for s: Array in [[Vector2(2.5, 5), 0.16], [Vector2(1.5, 3), 0.3]]:
		draw_texture_rect_region(Mosaik.FARBEN, Rect2(r.position + s[0], r.size), stueck, Color(0, 0, 0, s[1]))
	draw_texture_rect_region(Mosaik.FARBEN, r, stueck)
