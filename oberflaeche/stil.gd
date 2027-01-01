class_name Stil
## Das Aussehen aller Menüs und Anzeigen an einer Stelle. Menüs stehen auf einer Steinplatte: dunkel ausgemalte Schrift, Gewähltes rot wie auf römischen Inschriften.
## Über dem laufenden Bild (Endstand, Figurenwahl) liegt dieselbe Schrift knochenweiß auf einer dunklen Fläche.

const KNOCHEN := Color("f6efe1")
const TINTE := Color("1c1411")
const WAND := Color("a63a28")  # Pompejanisch Rot
const TIEF := Color("74241a")
const ROT := Color("a01506")  # ausgemalte Schrift auf Stein
const KERBE := Color("4a3c32")  # dunkel ausgemalte Schrift auf Stein, hell genug für die Schatten der Kerbe
const RITZE := Color(0.25, 0.2, 0.16, 0.7)  # feine Linien im Stein
const TON := Color("e07d4a")  # Terrakotta
const GEGNER := Color("ff6b3d")
const MULDE := Color(0.125, 0.03, 0.012, 0.52)  # Knöpfe in der Wand
const DUNKEL := Color(0.08, 0.05, 0.04, 0.62)  # hinter Zahlen im Kampf

static var stein: Font = _schrift(preload("res://schriften/cinzel_800.ttf"))  # wie auf Inschriften: Titel und Knöpfe der Menüs
static var halb: Font = _schrift(preload("res://schriften/alegreya_sans_800.ttf"))
static var spiel: Font = _schrift(preload("res://schriften/tribut_spiel.ttf"))  # im Kampf: wie die Titel, Ziffern alle gleich hoch
static var text: Font = _schrift(preload("res://schriften/alegreya_sans_700.ttf"))
const MASS := 0.95  # Größe der Zierschrift im Verhältnis zu den Angaben in den Menüs
static var _thema: Theme
static var _steinthema: Theme


static func _schrift(f: FontFile) -> Font:
	var v := FontVariation.new()
	v.base_font = f
	v.fallbacks = [ThemeDB.fallback_font]
	v.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}  # Ziffern alle gleich hoch
	return v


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


## Knopf aus eingemeißelter Schrift ohne Kasten. Rot = wichtig oder gewählt, Gewähltes ist dazu unterstrichen.
static func steinknopf(b: Button, wichtig: bool, hoch := 5.0) -> void:
	var leer := kasten(Color(0, 0, 0, 0), 0.0, hoch)
	leer.draw_center = false
	var strich := leer.duplicate() as StyleBoxFlat
	strich.border_width_bottom = 3
	strich.border_color = ROT
	strich.expand_margin_bottom = -2.0
	for z: String in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(z, leer)
	for z: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(z, strich if b.toggle_mode else leer)
	for z: String in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(z, ROT if wichtig else KERBE)
	b.add_theme_color_override("font_hover_color", ROT.lightened(0.14) if wichtig else ROT)
	b.add_theme_color_override("font_pressed_color", ROT)
	b.add_theme_color_override("font_hover_pressed_color", ROT)
	b.add_theme_color_override("font_disabled_color", Color(KERBE, 0.5))


## Alles, was auf der Steinplatte steht
static func steinthema() -> Theme:
	if _steinthema:
		return _steinthema
	var t := thema().duplicate() as Theme
	t.set_color("font_color", "Label", KERBE)
	t.set_color("font_color", "Button", KERBE)
	var feld := kasten(Color(KERBE, 0.13), 10.0, 4.0)
	feld.border_width_bottom = 2
	feld.border_color = RITZE
	t.set_stylebox("normal", "LineEdit", feld)
	var offen := feld.duplicate() as StyleBoxFlat
	offen.border_color = ROT
	t.set_stylebox("focus", "LineEdit", offen)
	t.set_color("font_color", "LineEdit", KERBE)
	t.set_color("caret_color", "LineEdit", ROT)
	t.set_color("font_selected_color", "LineEdit", KNOCHEN)
	t.set_color("selection_color", "LineEdit", ROT)
	t.set_color("font_placeholder_color", "LineEdit", Color(KERBE, 0.5))
	var rahmen_ := rahmen()
	rahmen_.border_color = Color(ROT, 0.6)
	t.set_stylebox("focus", "Button", rahmen_)
	t.set_stylebox("slider", "HSlider", kasten(Color(KERBE, 0.3), 0.0, 2.5))
	t.set_stylebox("grabber_area", "HSlider", kasten(ROT, 0.0, 2.5))
	t.set_stylebox("grabber_area_highlight", "HSlider", kasten(ROT, 0.0, 2.5))
	t.set_stylebox("scroll", "VScrollBar", kasten(Color(KERBE, 0.15), 4.0, 0.0))
	for z: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(z, "VScrollBar", kasten(Color(KERBE, 0.7), 4.0, 0.0))
	_steinthema = t
	return t
