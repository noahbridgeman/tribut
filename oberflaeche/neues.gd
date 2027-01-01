class_name Neues
extends Control
## Neuigkeiten im Titelbild, rechts unten. Zugeklappt ist nur die Zeile „Neu in …“ zu sehen, ein Klick klappt sie auf:
## je Version ein Bild und höchstens drei kurze Zeilen, darunter blättert man zu älteren.
## Die Texte stehen in daten/neues.json, neueste zuerst, die Bilder (16:10) in oberflaeche/neues/<Version>.webp.

const BREIT := 372.0
const INNEN := 16.0
const RAND := 34.0  # zum Bildrand
const DICK := 6.0  # untere Kante der Platte
const AUSSCHNITT := Vector2(700, 300)  # welches Stück Marmor
const ZEILEN := 3

static var _liste: Array
static var _offen := false  # bleibt, wenn sich das Menü neu aufbaut
static var _stelle := 0

var _blatt := CanvasGroup.new()
var _inhalt: VBoxContainer
var _kopf := Button.new()
var _mehr := VBoxContainer.new()
var _bild := TextureRect.new()
var _punkte: Array[Label] = []
var _neuer: Button
var _aelter: Button


static func liste() -> Array:
	if _liste.is_empty():
		_liste = JSON.parse_string(FileAccess.get_file_as_string("res://daten/neues.json"))
	return _liste


static func pfad(version: String) -> String:
	return "res://oberflaeche/neues/%s.webp" % version


func _init() -> void:
	custom_minimum_size.x = BREIT
	theme = Stil.steinthema()
	add_child(_blatt)
	_blatt.material = Stele.meissel()
	_inhalt = VBoxContainer.new()
	var v := _inhalt
	v.theme = theme
	v.position = Vector2(INNEN, INNEN)
	v.custom_minimum_size.x = BREIT - 2.0 * INNEN
	v.add_theme_constant_override("separation", 10)
	_blatt.add_child(v)
	item_rect_changed.connect(func() -> void:
		if is_inside_tree():
			Stele.lege_an(self, _blatt, global_position - AUSSCHNITT, Vector2(1280, 720)))
	_kopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_kopf.add_theme_font_override("font", Stil.stein)
	_kopf.add_theme_font_size_override("font_size", 20)
	_leicht(_kopf)
	_kopf.pressed.connect(func() -> void:
		Ton.spiele("klick", 0.7)
		klappe(not _offen))
	_kopf.draw.connect(func() -> void:
		var r := 4.0 if _offen else -4.0
		_winkel(_kopf, [Vector2(-8, -r), Vector2(0, r), Vector2(8, -r)], _kopf.size.x - 10.0))
	v.add_child(_kopf)
	v.add_child(_mehr)
	_mehr.add_theme_constant_override("separation", 2)
	_bild.custom_minimum_size = Vector2(0, (BREIT - 2.0 * INNEN) / 1.6)
	_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mehr.add_child(_bild)
	for i in ZEILEN:
		var l := Label.new()
		l.add_theme_font_override("font", Stil.text)
		l.add_theme_font_size_override("font_size", 18)
		_mehr.add_child(l)
		_punkte.append(l)
	var h := HBoxContainer.new()
	_mehr.add_child(h)
	_aelter = _blaettern(h, "Ältere Updates", 1)
	var luft := Control.new()
	luft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(luft)
	_neuer = _blaettern(h, "Neuere", -1)
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = -RAND
	offset_right = -RAND
	offset_top = -RAND
	offset_bottom = -RAND
	zeige(_stelle)
	klappe(_offen)


## Eine kleine Platte aus demselben Stein wie das Menü
func _draw() -> void:
	Stele.platte(self, Rect2(0, size.y, size.x, DICK), Vector2(1280, 720), Color(0.6, 0.57, 0.55))
	draw_set_transform(-AUSSCHNITT)
	Stele.platte(self, Rect2(AUSSCHNITT, size), Vector2(1280, 720))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, size.y - 1.5, size.x, 1.5), Color(1, 0.98, 0.94, 0.75))


func klappe(auf: bool) -> void:
	_offen = auf
	_mehr.visible = auf
	_kopf.queue_redraw()
	if not auf:
		zeige(0)
	_setze.call_deferred()


func zeige(i: int) -> void:
	_stelle = clampi(i, 0, liste().size() - 1)
	var n: Dictionary = liste()[_stelle]
	_kopf.text = "NEU IN %s" % n.version
	_bild.texture = load(pfad(n.version))
	for z in ZEILEN:
		_punkte[z].visible = z < n.punkte.size()
		_punkte[z].text = n.punkte[z] if z < n.punkte.size() else ""
	_neuer.visible = _stelle > 0
	_aelter.visible = _stelle < liste().size() - 1
	_setze.call_deferred()


## Nur so hoch wie nötig, unten bleibt fest
func _setze() -> void:
	_inhalt.reset_size()
	offset_left = -RAND - BREIT
	offset_top = -RAND - _inhalt.size.y - 2.0 * INNEN


func _blaettern(h: Container, t: String, seite: int) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", 17)
	_leicht(b)
	b.add_theme_color_override("font_color", Color(Stil.KERBE, 0.75))
	b.pressed.connect(func() -> void:
		Ton.spiele("klick", 0.7)
		zeige(_stelle + seite))
	h.add_child(b)
	return b


static func _leicht(b: Button) -> void:
	for z: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(z, Stil.kasten(Color(0, 0, 0, 0), 0.0, 2.0))
	b.add_theme_color_override("font_hover_color", Stil.ROT)
	b.focus_mode = Control.FOCUS_NONE


static func _winkel(b: Button, punkte: Array, x: float) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in punkte:
		p.append(q + Vector2(x, b.size.y / 2.0))
	b.draw_polyline(p, Stil.KERBE, 2.5, true)
