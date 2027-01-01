class_name Mosaikwand
extends Control
## Die Wand, auf der die Menüs liegen. Im Hauptmenü und am Ende steht nur das Flechtband links am Bildrand, die Seite liegt frei auf dem Bild.
## Öffnet man eine Seite, fährt das Band nach rechts und zieht die Wand hinter sich her. Bei der Figurenwahl kommt es von unten.

enum Art { FREI, WAND, QUER }

const LINKS := 48.0  # vom Bildrand bis zur Schrift
const RECHTS := 14.0  # von der Schrift bis zum Band
const OBEN := 26.0
const UNTEN := 14.0
const BAND := 144.0  # Breite des Bands samt Schatten
const BAND_LANG := 1008.0 * 0.72
const FREI_LINKS := 144.0
const FREI_OBEN := 34.0
const QUER_HOCH := 106.0  # helle Wand unter dem liegenden Band
const WEG := -160.0  # dort ist das Band nicht mehr zu sehen
const DAUER := 0.5

var inhalt: Control  # die Seite
var art := Art.FREI
var _breite := 0.0
var _rand := 0.0  # wo das Band beginnt
var _quer := 0.0  # 1 = das liegende Band ist ganz da
var _unten := Control.new()  # freie Seiten: Das Band fährt über sie hinweg
var _bild := Control.new()
var _oben := Control.new()
var _alt: Control  # freie Seite, die gerade zugedeckt wird
var _fahrt: Tween


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Control in [_unten, _bild, _oben]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_bild.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	Mosaik.fein(_bild)
	_bild.draw.connect(_zeichne)
	resized.connect(_passe)


func _ready() -> void:
	_passe()


## Legt eine neue Seite hin, mindestens breite Einheiten breit
func zeige(neu: Control, breite: float, wie := Art.WAND) -> void:
	var war := is_visible_in_tree() and inhalt != null
	_wirf_alt_weg()
	if inhalt:
		if war and art == Art.FREI and wie != Art.FREI:
			_alt = inhalt
			_unten.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
			_unten.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		else:
			inhalt.hide()
			inhalt.queue_free()
	var vorher := art
	art = wie
	inhalt = neu
	_breite = breite
	(_unten if wie == Art.FREI else _oben).add_child(neu)
	neu.custom_minimum_size.x = breite
	neu.minimum_size_changed.connect(_passe)
	show()
	if _fahrt:
		_fahrt.kill()
	var stand := _rand
	_passe()
	_rand = stand  # dort geht die Fahrt los
	if war and (not is_equal_approx(_rand, _soll()) or not is_equal_approx(_quer, float(art == Art.QUER))):
		var weit := vorher != art
		_fahrt = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT if weit else Tween.EASE_OUT)
		_fahrt.tween_method(_schiebe, _rand, _soll(), DAUER if weit else 0.16)
		_fahrt.tween_method(_hebe, _quer, float(art == Art.QUER), DAUER if weit else 0.16)
		if weit and (art != Art.FREI or vorher == Art.QUER):
			neu.modulate.a = 0.0
			_fahrt.tween_property(neu, "modulate:a", 1.0, 0.18).set_delay(DAUER * 0.7)
		if _alt and art == Art.QUER:  # dieses Band fährt nicht über die alte Seite
			_fahrt.tween_property(_alt, "modulate:a", 0.0, 0.15)
		_fahrt.chain().tween_callback(func() -> void:
			_wirf_alt_weg()
			_fahrt = null
			_passe())
	else:
		_schiebe(_soll())
		_hebe(float(art == Art.QUER))
		_wirf_alt_weg()


func _wirf_alt_weg() -> void:
	if _alt:
		_alt.hide()
		_alt.queue_free()
		_alt = null
	_unten.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_unten.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED


## Wo das Band für diese Seite hingehört
func _soll() -> float:
	match art:
		Art.FREI: return 2.0
		Art.QUER: return WEG
	return roundf(inhalt.size.x * inhalt.scale.x + LINKS + RECHTS)


func _schiebe(x: float) -> void:
	_rand = x
	queue_redraw()
	_bild.queue_redraw()


func _hebe(x: float) -> void:
	_quer = x
	_bild.queue_redraw()


func _passe() -> void:
	if inhalt == null or not is_inside_tree() or size.y < 10.0:
		return
	if art == Art.QUER:
		inhalt.scale = Vector2.ONE
		inhalt.size = Vector2(size.x, QUER_HOCH)
		inhalt.position = Vector2(0, size.y - QUER_HOCH)
	else:
		var g := inhalt.get_combined_minimum_size()
		g.x = maxf(g.x, _breite)
		inhalt.size = g
		var ab := Vector2(FREI_LINKS, FREI_OBEN) if art == Art.FREI else Vector2(LINKS, OBEN)
		# Seiten, die zu groß wären, werden etwas kleiner
		var f := minf(1.0, minf((size.y - ab.y - UNTEN) / g.y, (size.x - LINKS - RECHTS - BAND) / g.x))
		inhalt.scale = Vector2(f, f)
		inhalt.position = ab + Vector2(0, maxf(0.0, size.y - 720.0) * 0.3)
	if _fahrt == null or not _fahrt.is_running():
		_schiebe(_soll())
	_bild.queue_redraw()


## Fläche mit Verlauf von links nach rechts
func _verlauf(r: Rect2, a: Color, b: Color, hochkant := false) -> void:
	_bild.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([a, a, b, b] if hochkant else [a, b, b, a]))


func _zeichne() -> void:
	var h := size.y
	if _rand > WEG:
		if _rand > 0.0:
			Mosaik.wand(_bild, Rect2(0, 0, _rand + 2.0, h))
			_verlauf(Rect2(0, 0, _rand, h * 0.35), Color(1, 0.99, 0.95, 0.13), Color(1, 0.99, 0.95, 0.0), true)
			_verlauf(Rect2(0, h * 0.45, _rand, h * 0.55), Color(Mosaik.SCHATTEN, 0.0), Color(Mosaik.SCHATTEN, 0.07), true)
			# Das Band liegt erhaben darauf und wirft Schatten
			var x := _rand
			for s: Array in [[6.0, 0.27, 0.17], [10.0, 0.17, 0.09], [22.0, 0.09, 0.0]]:
				_verlauf(Rect2(maxf(0.0, x - s[0]), 0, minf(s[0], x), h), Color(Mosaik.SCHATTEN, s[2]), Color(Mosaik.SCHATTEN, s[1]))
				x = maxf(0.0, x - s[0])
		var y := 0.0
		while y < h:
			_bild.draw_texture_rect(Mosaik.BAND, Rect2(_rand, y, BAND, BAND_LANG), false)
			y += BAND_LANG
	if _quer > 0.0:
		var y := h - (QUER_HOCH + BAND) * _quer
		Mosaik.wand(_bild, Rect2(0, y + BAND - 2.0, size.x, QUER_HOCH + 2.0))
		_verlauf(Rect2(0, y + BAND, size.x, 8), Color(Mosaik.SCHATTEN, 0.25), Color(Mosaik.SCHATTEN, 0.1), true)
		_verlauf(Rect2(0, y + BAND + 8, size.x, 16), Color(Mosaik.SCHATTEN, 0.1), Color(Mosaik.SCHATTEN, 0.0), true)
		var x := 0.0
		while x < size.x:
			_bild.draw_texture_rect(Mosaik.BAND_QUER, Rect2(x, y, BAND_LANG, BAND), false)
			x += BAND_LANG



## Dunkler Verlauf hinter freien Seiten. Er verschwindet, sobald das Band darüber fährt.
func _draw() -> void:
	var da := clampf(1.0 - _rand / 420.0, 0.0, 1.0) if _rand >= 0.0 else clampf(1.0 - _rand / WEG, 0.0, 1.0)
	if da <= 0.0:
		return
	var stufen := [[0.0, 0.74], [250.0, 0.68], [430.0, 0.56], [570.0, 0.3], [760.0, 0.0]]
	for i in stufen.size() - 1:
		var x0: float = stufen[i][0]
		var x1: float = stufen[i + 1][0]
		var a := Color(Mosaik.SCHATTEN, stufen[i][1] * da)
		var b := Color(Mosaik.SCHATTEN, stufen[i + 1][1] * da)
		draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, size.y), Vector2(x0, size.y)]), PackedColorArray([a, b, b, a]))
