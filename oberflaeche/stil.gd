class_name Stil
## Das Aussehen aller Menüs und Anzeigen an einer Stelle. Menüs liegen auf einer hellen Mosaikwand: dunkle Schrift, Gewähltes terrakotta mit einer Reihe Steine darunter.
## Titel und wichtige Knöpfe sind selbst aus Steinen gelegt (oberflaeche/steinwort.gd). Frei über dem Bild (Hauptmenü, Endstand) ist die Schrift knochenweiß.

const KNOCHEN := Color("f6efe1")
const TINTE := Color("1c1411")
const WAND := Color("a63a28")  # Pompejanisch Rot
const TIEF := Color("74241a")
const ROT := Color("a13f25")  # Gewähltes auf der Wand
const KERBE := Color("332c27")  # Schrift auf der Wand
const NEBEN := Color("625749")  # Beschriftungen und Hinweise auf der Wand
const RITZE := Color(0.5, 0.42, 0.34, 0.42)  # feine Linien auf der Wand
const TON := Color("e07d4a")  # Terrakotta
const GEGNER := Color("ff6b3d")
const MULDE := Color(0.125, 0.03, 0.012, 0.52)  # Knöpfe in der Wand
const DUNKEL := Color(0.08, 0.05, 0.04, 0.62)  # hinter Zahlen im Kampf

static var halb: Font = _schrift(preload("res://schriften/alegreya_sans_800.ttf"))
static var spiel: Font = _schrift(preload("res://schriften/tribut_spiel.ttf"))  # im Kampf: wie die Titel, Ziffern alle gleich hoch
static var text: Font = _schrift(preload("res://schriften/alegreya_sans_700.ttf"))
static var _thema: Theme
static var _wandthema: Theme
static var _freithema: Theme


static func _schrift(f: FontFile) -> Font:
	var v := FontVariation.new()
	v.base_font = f
	v.fallbacks = [ThemeDB.fallback_font]
	v.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}  # Ziffern alle gleich hoch
	return v


static func gross(t: String) -> String:
	return t.to_upper()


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
	t.set_stylebox("scroll", "VScrollBar", kasten(MULDE, 4.0, 0.0))
	for z: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(z, "VScrollBar", kasten(KNOCHEN, 4.0, 0.0))
	_thema = t
	return t


## Knopf nur aus Schrift. Terrakotta = wichtig, unter Gewähltem liegt eine Reihe Steine.
static func steinknopf(b: Button, wichtig: bool, hoch := 5.0) -> void:
	var leer := kasten(Color(0, 0, 0, 0), 0.0, hoch)
	leer.draw_center = false
	for z: String in ["normal", "hover", "disabled", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(z, leer)
	for z: String in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(z, ROT if wichtig else KERBE)
	b.add_theme_color_override("font_hover_color", ROT.lightened(0.14) if wichtig else ROT)
	b.add_theme_color_override("font_pressed_color", ROT)
	b.add_theme_color_override("font_hover_pressed_color", ROT)
	b.add_theme_color_override("font_disabled_color", Color(KERBE, 0.5))
	Mosaik.fein(b)
	b.draw.connect(func() -> void:
		if b.toggle_mode and b.button_pressed:
			var r := Rect2(0, b.size.y - Mosaik.STEIN, b.size.x, Mosaik.STEIN)
			b.draw_rect(Rect2(r.position + Vector2(1, 1.5), r.size), Color(Mosaik.SCHATTEN, 0.3))
			Mosaik.reihe(b, r.position, r.size.x, Mosaik.TERRAKOTTA))


## Schrift frei auf dem Bild
static func freithema() -> Theme:
	if _freithema:
		return _freithema
	var t := thema().duplicate() as Theme
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.35))
	t.set_constant("outline_size", "Label", 5)
	t.set_constant("shadow_offset_x", "Label", 0)
	t.set_constant("shadow_offset_y", "Label", 2)
	_freithema = t
	return t


## Alles, was auf der Wand steht
static func wandthema() -> Theme:
	if _wandthema:
		return _wandthema
	var t := thema().duplicate() as Theme
	t.default_font = text
	t.default_font_size = 20
	t.set_color("font_color", "Label", KERBE)
	t.set_color("font_shadow_color", "Label", Color(1, 0.97, 0.91, 0.6))
	t.set_constant("shadow_offset_x", "Label", 0)
	t.set_constant("shadow_offset_y", "Label", 1)
	t.set_color("font_color", "Button", KERBE)
	var feld := kasten(Color(KERBE, 0.1), 10.0, 3.0)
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
	t.set_stylebox("scroll", "VScrollBar", kasten(Color(KERBE, 0.15), 4.0, 0.0))
	for z: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(z, "VScrollBar", kasten(Color(KERBE, 0.7), 4.0, 0.0))
	_wandthema = t
	return t
