class_name Waffenwahl
extends Control
## Arena: Vor jeder Runde wählen beide gleichzeitig eine Waffe. Was der andere nimmt, sieht man erst im Kampf.

signal gewaehlt(waffe: int)

const FELD := Vector2(196, 122)
const SPERRE := 0.3

var duell: Duell
var ich := 0
var gegner := ""
var bilder := {}
var fertig := -1
var _t := 0.0
var _fett := Stil.fett


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func zeige(d: Duell, wer: int, name_: String) -> void:
	duell = d
	ich = wer
	gegner = name_
	fertig = -1
	_t = 0.0
	show()


func _process(dt: float) -> void:
	if visible:
		_t += dt
		queue_redraw()


func _feld(i: int) -> Rect2:
	var reihe := 0 if i < 5 else (1 if i < 9 else 2)
	var spalte: int = i - [0, 5, 9][reihe]
	var n: int = [5, 4, 4][reihe]
	var x := size.x / 2.0 + (spalte - (n - 1) / 2.0) * (FELD.x + 14.0) - FELD.x / 2.0
	return Rect2(Vector2(x, size.y / 2.0 - 170.0 + reihe * (FELD.y + 14.0)), FELD)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and fertig < 0 and _t > SPERRE:
		for i in Werte.WAFFEN.size():
			if _feld(i).has_point(e.position) and duell.waffe_frei(ich, i):
				fertig = i
				gewaehlt.emit(i)
				return


func _mitte(t: String, x: float, y: float, g: int, f: Color) -> void:
	draw_string(_fett, Vector2(x - 320, y), t, HORIZONTAL_ALIGNMENT_CENTER, 640, g, f)


func _draw() -> void:
	if duell == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.05, 0.04, 0.6))
	var x := size.x / 2.0
	_mitte("Waffe wählen" if fertig < 0 else "%s wählt noch …" % gegner, x, size.y / 2.0 - 198, 54, Anzeige.HELL)
	_mitte("%d" % ceili(maxf(0.0, duell.uhr)), x, size.y / 2.0 + 272, 38, Anzeige.HELL)
	var alle: Array = Werte.WAFFEN.keys()
	for i in alle.size():
		var frei := duell.waffe_frei(ich, i)
		var f := _feld(i)
		var drauf := frei and fertig < 0 and f.has_point(get_local_mouse_position())
		if drauf or i == fertig:
			f = f.grow(5.0)
		var a := 1.0 if (frei and fertig < 0) or i == fertig else 0.35
		var an := i == fertig
		draw_rect(f, Color(Stil.WAND if an else Stil.KNOCHEN, a))
		draw_rect(Rect2(f.position, Vector2(f.size.x, 6)), Color(Stil.TIEF if an else (Stil.TON if drauf else Stil.WAND), a))
		if bilder.has(alle[i]):
			var b := f.size.x - 22.0
			draw_texture_rect(bilder[alle[i]], Rect2(f.position + Vector2(11, 10), Vector2(b, b * 0.5)), false, Color(1, 1, 1, a))
		_mitte(Werte.WAFFEN[alle[i]]["name"] if frei else "Verbraucht", f.get_center().x, f.end.y - 12, 27, Color(Stil.KNOCHEN if an else Stil.TINTE, a))
