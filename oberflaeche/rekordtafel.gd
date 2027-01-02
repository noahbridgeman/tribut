class_name Rekordtafel
extends Control
## Die besten zehn einer Bestenliste. Steht der eigene beste Lauf weiter hinten, kommt er als letzte Zeile dazu.

const ZEILE := 30.0
const KOPF := 26.0
const BREITE := 700.0
const ZEILEN := 10

var _liste: Array
var _ich: String
var _bilder: Dictionary
var _belagerung: bool


func _init(liste: Array, ich: String, belagerung: bool, bilder: Dictionary) -> void:
	_liste = liste
	_ich = ich
	_belagerung = belagerung
	_bilder = bilder
	custom_minimum_size = Vector2(BREITE, KOPF + ZEILE * ZEILEN)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Mosaik.fein(self)


## Welche Plätze zu sehen sind, ab 0
func plaetze() -> Array:
	var aus := range(mini(ZEILEN, _liste.size()))
	for i in range(ZEILEN, _liste.size()):
		if _meiner(_liste[i]):
			aus[-1] = i
			break
	return aus


func _meiner(e: Dictionary) -> bool:
	return _ich in e["namen"]


func _draw() -> void:
	_rechts(BREITE, 20, "Zeit", 15, Stil.NEBEN)
	if _belagerung:
		_rechts(BREITE - 92, 20, "Welle", 15, Stil.NEBEN)
		_links(282, 20, "Waffen", 15, Stil.NEBEN)
		_links(454, 20, "Karte", 15, Stil.NEBEN)
	_links(44, 20, "Name", 15, Stil.NEBEN)
	if _liste.is_empty():
		draw_string(Stil.text, Vector2(0, KOPF + 120), "Noch kein Lauf", HORIZONTAL_ALIGNMENT_CENTER, BREITE, 20, Stil.NEBEN)
	var y := KOPF
	for i: int in plaetze():
		var e: Dictionary = _liste[i]
		var farbe := Stil.ROT if _meiner(e) else Stil.KERBE
		draw_rect(Rect2(0, y - 1.5, BREITE, 1.5), Stil.RITZE)
		_rechts(28, y + 21, str(i + 1), 19, Stil.ROT if i < 3 else Stil.NEBEN)
		_links(44, y + 21, " + ".join(PackedStringArray(e["namen"])), 19, farbe, 232)
		_rechts(BREITE, y + 21, Rekorde.zeit_text(e["zeit"]), 19, farbe)
		if _belagerung:
			_rechts(BREITE - 92, y + 21, str(e["welle"]), 19, farbe)
			_waffen(e["waffen"], Vector2(282, y))
			if Karte.alle().has(e["karte"]):
				_links(454, y + 20, Karte.name_von(e["karte"]), 16, Stil.NEBEN, 100)
		y += ZEILE


## Umrisse nebeneinander, bei vielen kleiner
func _waffen(l: Array, p: Vector2) -> void:
	var breit := minf(78.0, 164.0 / maxi(1, l.size()))
	for w: String in l:
		if _bilder.has(w):
			var t: Texture2D = _bilder[w]
			var mass := minf((ZEILE - 2.0) / t.get_height(), breit / t.get_width())
			var g := t.get_size() * mass
			Zeichen.umriss(self, t, Rect2(p + Vector2((breit - g.x) / 2.0, (ZEILE - g.y) / 2.0), g), Stil.KERBE)
		else:
			_links(p.x, p.y + 20, Werte.WAFFEN[w]["name"], 16, Stil.KERBE, breit)
		p.x += breit


func _links(x: float, y: float, t: String, g: int, farbe: Color, breit := -1.0) -> void:
	draw_string(Stil.halb, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, breit, g, farbe)


func _rechts(x: float, y: float, t: String, g: int, farbe: Color) -> void:
	draw_string(Stil.halb, Vector2(x - 200.0, y), t, HORIZONTAL_ALIGNMENT_RIGHT, 200, g, farbe)
