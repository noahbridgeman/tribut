class_name Regler
extends HSlider
## Schieberegler: eine Reihe Steine in der Wand, links terrakotta, rechts Schiefer. Gezogen wird ein Gesicht aus Stein.

const GRIFF := 56.0

static var _leer: ImageTexture


func _init() -> void:
	if _leer == null:
		_leer = ImageTexture.create_from_image(Image.create_empty(int(GRIFF), 34, false, Image.FORMAT_RGBA8))
	for z: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		add_theme_icon_override(z, _leer)  # so breit wie das Gesicht, damit Maus und Bild zusammenpassen
	for z: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		add_theme_stylebox_override(z, StyleBoxEmpty.new())
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Mosaik.fein(self)
	value_changed.connect(func(_x: float) -> void: queue_redraw())


func _draw() -> void:
	var y := roundf((size.y - Mosaik.STEIN) / 2.0)
	var rand := GRIFF / 2.0 - 8.0
	var lang := size.x - 2.0 * rand
	var m := Vector2(GRIFF / 2.0 + (size.x - GRIFF) * ratio, size.y / 2.0)
	draw_rect(Rect2(rand - 1.0, y - 1.5, lang + 1.0, 1.5), Color(Mosaik.SCHATTEN, 0.4))
	draw_rect(Rect2(rand, y + Mosaik.STEIN, lang, 1.0), Color(1, 0.97, 0.91, 0.6))
	Mosaik.reihe(self, Vector2(rand, y), lang, Mosaik.SCHIEFER)
	var n := roundi((m.x - rand) / Mosaik.STEIN)
	if n > 0:
		Mosaik.reihe(self, Vector2(rand, y), n * Mosaik.STEIN, Mosaik.TERRAKOTTA)
	var g := GRIFF + (3.0 if has_focus(true) else 0.0)
	for s: Array in [[Vector2(3.5, 6), 0.16, 1.03], [Vector2(2.2, 4), 0.2, 1.0], [Vector2(0.8, 1.6), 0.5, 1.0]]:
		_gesicht(m + s[0], g * s[2], Color(Mosaik.SCHATTEN, s[1]))
	_gesicht(m, g, Color.WHITE)


func _gesicht(m: Vector2, g: float, farbe: Color) -> void:
	draw_texture_rect(Mosaik.GESICHT, Rect2(m - Vector2(g, g) / 2.0, Vector2(g, g)), false, farbe)
