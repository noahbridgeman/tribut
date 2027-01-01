class_name Kartenfeld
extends Button
## Karte in der Auswahl: Bild aus der Karte, unten ein Band mit dem Namen. Gewählt = Rahmen und Band rot.
## Die Bilder rechnet werkzeuge/kartenbilder.sh. Ohne Bild (Zufall) steht nur der Name in der Mitte.

const GROESSE := Vector2(216, 135)  # 16:10 wie die Bilder
const BAND := 29.0

var _name: String
var _an: bool
var _bild: Texture2D


static func pfad(id: String) -> String:
	return "res://oberflaeche/karten/%s.webp" % id


func _init(id: String, name_: String, an: bool) -> void:
	_name = name_
	_an = an
	custom_minimum_size = GROESSE
	if ResourceLoader.exists(pfad(id)):
		_bild = load(pfad(id))
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Stil.steinknopf(self, an)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var schrift := get_theme_font("font")
	var gross := get_theme_font_size("font_size")
	var breit := schrift.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x
	var farbe := Stil.KNOCHEN if _bild else Stil.ROT if _an or is_hovered() else Stil.TINTE
	var hoch := schrift.get_ascent(gross) - schrift.get_descent(gross)
	if _bild == null:
		var m := size / 2.0
		draw_string(schrift, Vector2(m.x - breit / 2.0, m.y + hoch / 2.0), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, gross, farbe)
		for s: float in [-1.0, 1.0]:
			Stil.zweig(self, m + Vector2(s * (breit / 2.0 + 18.0), 4.0), s * minf(76.0, m.x - breit / 2.0 - 30.0), farbe)
	else:
		draw_texture_rect(_bild, r, false)
		var band := Rect2(0, size.y - BAND, size.x, BAND)
		draw_rect(band, Stil.ROT if _an else Color(Stil.DUNKEL, 0.74))
		draw_string(schrift, Vector2((size.x - breit) / 2.0, band.get_center().y + hoch / 2.0), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, gross, farbe)
	if _an:
		draw_rect(r.grow(-2.0), Stil.ROT, false, 4.0)
	elif is_hovered() or has_focus():
		draw_rect(r.grow(-1.0), Stil.ROT, false, 2.0)
	elif _bild == null:
		draw_rect(r.grow(-1.0), Stil.RITZE, false, 1.5)
