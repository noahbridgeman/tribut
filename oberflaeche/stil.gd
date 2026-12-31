class_name Stil
## Das Aussehen aller Menüs und Anzeigen an einer Stelle: rote Wand mit Kanneluren, Knochenweiß, dazu eine Zierschrift für Titel und Hauptknöpfe und eine schlichte für alles andere.

const KNOCHEN := Color("f6efe1")
const TINTE := Color("1c1411")
const WAND := Color("a63a28")  # Pompejanisch Rot
const TIEF := Color("74241a")
const TON := Color("e07d4a")  # Terrakotta
const GEGNER := Color("ff6b3d")
const MULDE := Color(0.125, 0.03, 0.012, 0.52)  # Knöpfe in der Wand
const DUNKEL := Color(0.08, 0.05, 0.04, 0.62)  # hinter Zahlen im Kampf

static var fett: Font = _schrift(preload("res://schriften/almendra_700.ttf"))
static var halb: Font = _schrift(preload("res://schriften/alegreya_sans_800.ttf"))
static var spiel: Font = _schrift(preload("res://schriften/tribut_spiel.ttf"))  # im Kampf: wie die Titel, Ziffern alle gleich hoch
static var text: Font = _schrift(preload("res://schriften/alegreya_sans_700.ttf"))
const MASS := 0.95  # Größe der Zierschrift im Verhältnis zu den Angaben in den Menüs
static var _thema: Theme


static func _schrift(f: FontFile) -> Font:
	var v := FontVariation.new()
	v.base_font = f
	v.fallbacks = [ThemeDB.fallback_font]
	v.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}  # Ziffern alle gleich hoch
	return v


## Rote Wand mit Kanneluren wie an einer Säule
static func wand(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(r, WAND)
	var x := r.position.x
	while x < r.end.x:
		for s: Array in [[0.0, 4.0, Color(0, 0, 0, 0.2)], [4.0, 9.0, Color(1, 1, 1, 0.07)], [17.0, 11.0, Color(0, 0, 0, 0.13)]]:
			var b := minf(s[1], r.end.x - x - s[0])
			if b > 0.0:
				c.draw_rect(Rect2(x + s[0], r.position.y, b, r.size.y), s[2])
		x += 28.0
	c.draw_rect(r.grow(-3.0), TIEF, false, 6.0)


## Lorbeerzweig von p aus nach rechts (oder links bei negativer Länge)
static func zweig(c: CanvasItem, p: Vector2, laenge: float, farbe: Color) -> void:
	var n := maxi(3, roundi(absf(laenge) / 19.0))
	var stiel := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		stiel.append(p + Vector2(laenge * t, -10.0 * sin(t * PI * 0.5)))
	c.draw_polyline(stiel, farbe, 2.0, true)
	for i in n:
		var ri := (stiel[i + 1] - stiel[i]).normalized()
		for s: float in [-1.0, 1.0]:
			var d := ri.rotated(s * 0.62)
			var g := 21.0 * (1.0 - 0.4 * i / n)
			var q := Vector2(-d.y, d.x) * g * 0.2
			c.draw_colored_polygon(PackedVector2Array([stiel[i], stiel[i] + d * g * 0.35 + q, stiel[i] + d * g * 0.7 + q * 0.8, stiel[i] + d * g, stiel[i] + d * g * 0.7 - q * 0.8, stiel[i] + d * g * 0.35 - q]), farbe)


## Die Zierschrift bleibt großen Wörtern vorbehalten, sonst wirkt alles überladen. Ziffern stehen immer schlicht: Almendras 0 und 1 liest man zu schlecht
static func fuer(groesse: int, t: String) -> Font:
	if groesse < 36:
		return halb
	for i in t.length():
		if t.unicode_at(i) >= 48 and t.unicode_at(i) <= 57:
			return halb
	return fett


## Überschriften und Knöpfe stehen in Großbuchstaben, nur der Name des Spiels bleibt, wie er ist
static func gross(t: String) -> String:
	return t if t == "Tribun" else t.to_upper()


static func kasten(f: Color, seite := 16.0, hoch := 7.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = f
	s.content_margin_left = seite
	s.content_margin_right = seite
	s.content_margin_top = hoch
	s.content_margin_bottom = hoch
	return s


static func rahmen() -> StyleBoxFlat:
	var s := kasten(Color(0, 0, 0, 0))
	s.draw_center = false
	s.set_border_width_all(2)
	s.border_color = KNOCHEN
	return s


## Knopf in der Wand, gewählt oder wichtig = knochenweiß mit dunkler Schrift
static func knopf(b: Button, hell: bool, hoch := 7.0, seite := 16.0) -> void:
	var an := kasten(KNOCHEN, seite, hoch)
	b.add_theme_stylebox_override("normal", an if hell else kasten(MULDE, seite, hoch))
	b.add_theme_stylebox_override("hover", kasten(Color.WHITE, seite, hoch) if hell else kasten(Color(MULDE, 0.8), seite, hoch))
	b.add_theme_stylebox_override("pressed", an if b.toggle_mode else kasten(Color(TIEF, 1.0) if not hell else TON, seite, hoch))
	b.add_theme_stylebox_override("hover_pressed", an)
	for z: String in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(z, TINTE if hell else KNOCHEN)
	b.add_theme_color_override("font_pressed_color", TINTE if hell or b.toggle_mode else KNOCHEN)
	b.add_theme_color_override("font_hover_pressed_color", TINTE)


## Griff der Schieberegler: ein Rundschild von vorn
static func _schild() -> ImageTexture:
	var n := 26
	var b := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(n, n) / 2.0)
			var f := TON if d < 3.0 else (KNOCHEN if d < 6.0 else (WAND if d < 8.0 else (KNOCHEN if d < 11.0 else TINTE)))
			b.set_pixel(x, y, Color(f, clampf(12.8 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(b)


static func thema() -> Theme:
	if _thema:
		return _thema
	var t := Theme.new()
	t.default_font = halb
	t.default_font_size = 19
	for z: Array in [["normal", MULDE], ["hover", Color(MULDE, 0.8)], ["pressed", TIEF], ["disabled", Color(MULDE, 0.3)]]:
		t.set_stylebox(z[0], "Button", kasten(z[1]))
	t.set_stylebox("focus", "Button", rahmen())
	for z: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(z, "Button", KNOCHEN)
	t.set_color("font_disabled_color", "Button", Color(KNOCHEN, 0.5))
	t.set_color("font_color", "Label", KNOCHEN)
	t.set_stylebox("normal", "LineEdit", kasten(MULDE))
	t.set_stylebox("focus", "LineEdit", rahmen())
	t.set_color("font_color", "LineEdit", KNOCHEN)
	t.set_color("caret_color", "LineEdit", KNOCHEN)
	t.set_color("selection_color", "LineEdit", TON)
	t.set_color("font_placeholder_color", "LineEdit", Color(KNOCHEN, 0.5))
	var griff := _schild()
	for z: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(z, "HSlider", griff)
	t.set_stylebox("slider", "HSlider", kasten(Color(MULDE, 0.75), 0.0, 3.5))
	t.set_stylebox("grabber_area", "HSlider", kasten(KNOCHEN, 0.0, 3.5))
	t.set_stylebox("grabber_area_highlight", "HSlider", kasten(Color.WHITE, 0.0, 3.5))
	t.set_stylebox("scroll", "VScrollBar", kasten(MULDE, 4.0, 0.0))
	for z: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(z, "VScrollBar", kasten(KNOCHEN, 4.0, 0.0))
	_thema = t
	return t
