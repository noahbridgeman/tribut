class_name Kartenfeld
extends Button
## Karte in der Auswahl: Bild aus der Karte, unten ein Band mit dem Namen, rundherum ein Rahmen aus Steinen. Gewählt = Rahmen und Band terrakotta.
## Die Bilder rechnet werkzeuge/kartenbilder.sh. Für Zufall steht eine Rosette da.

const GROESSE := Vector2(173, 111)
const BAND := 24.0

var _name: String
var _an: bool
var _paar: bool
var _bild: Texture2D


static func pfad(id: String) -> String:
	return "res://oberflaeche/karten/%s.webp" % id


func _init(id: String, name_: String, an: bool) -> void:
	_name = name_
	_an = an
	_paar = id == "wahl"
	custom_minimum_size = GROESSE
	if ResourceLoader.exists(pfad(id)):
		_bild = load(pfad(id))
	Mosaik.fein(self)
	add_theme_font_size_override("font_size", 17)
	for z: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(z, StyleBoxEmpty.new())


## Nur das gerahmte Bild, für die Zeile auf der Seite „Spielen“
static func klein(id: String) -> Kartenfeld:
	var f := Kartenfeld.new(id, "", false)
	f.custom_minimum_size = Vector2(90, 58)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.focus_mode = Control.FOCUS_NONE
	return f


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var innen := r.grow(-Mosaik.STEIN)
	var schrift := get_theme_font("font")
	var gross := get_theme_font_size("font_size")
	Mosaik.schatten(self, r, 0.4)
	if _bild:
		draw_texture_rect(_bild, innen, false)
	else:  # Zufall: eine Rosette, für beide Spieler zwei
		draw_rect(innen, Color("33363a"))
		var n := 2 if _paar else 1
		var d := minf(60.0 if _paar else 68.0, innen.size.x / n - 6.0 if _name == "" else 99.0)
		for i in n:
			draw_texture_rect(Mosaik.ROSETTE, Rect2(Vector2(size.x / 2.0 + (i - (n - 1) / 2.0) * (d + 8.0) - d / 2.0, (size.y - (BAND if _name else 0.0) - d) / 2.0 + (2.0 if _name else 0.0)), Vector2(d, d)), false)
	var band := Rect2(innen.position.x, innen.end.y - BAND, innen.size.x, BAND)
	if _name:
		draw_rect(band, Stil.ROT if _an else Color(Stil.TINTE, 0.76))
		var hoch := schrift.get_ascent(gross) - schrift.get_descent(gross)
		draw_string(schrift, Vector2(band.position.x, band.get_center().y + hoch / 2.0), _name, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, gross, Stil.KNOCHEN)
	Mosaik.rahmen(self, r, Mosaik.TERRAKOTTA if _an else Mosaik.SCHIEFER)
	if not _an and (is_hovered() or has_focus()):
		Mosaik.rahmen(self, r, Mosaik.WEISS, false)
