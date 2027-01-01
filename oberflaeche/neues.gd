class_name Neues
extends Tafel
## Neuigkeiten im Titelbild: je Version ein Bild und höchstens drei kurze Zeilen, mit den Pfeilen blättert man zu älteren.
## Die Texte stehen in daten/neues.json, neueste zuerst, die Bilder (16:10) in oberflaeche/neues/<Version>.webp.

const BREIT := 380.0
const ZEILEN := 3
const ZEILE := 23.0

static var _liste: Array
static var _stelle := 0  # bleibt, wenn sich das Menü neu aufbaut

var _kopf := Label.new()
var _bild := TextureRect.new()
var _punkte: Array[Label] = []
var _vor: Button
var _zurueck: Button


static func liste() -> Array:
	if _liste.is_empty():
		_liste = JSON.parse_string(FileAccess.get_file_as_string("res://daten/neues.json"))
	return _liste


static func pfad(version: String) -> String:
	return "res://oberflaeche/neues/%s.webp" % version


func _init() -> void:
	super(BREIT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	v.add_child(h)
	_kopf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kopf.add_theme_font_size_override("font_size", 24)
	h.add_child(_kopf)
	_vor = _pfeil(h, -1)
	_zurueck = _pfeil(h, 1)
	_bild.custom_minimum_size = Vector2(0, (BREIT - 60.0) / 1.6)
	_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	v.add_child(_bild)
	var zeilen := VBoxContainer.new()
	zeilen.add_theme_constant_override("separation", 0)
	v.add_child(zeilen)
	for i in ZEILEN:
		var l := Label.new()
		l.custom_minimum_size.y = ZEILE  # leere Zeilen halten den Platz, sonst springen die Pfeile
		l.add_theme_font_override("font", Stil.text)
		l.add_theme_font_size_override("font_size", 18)
		zeilen.add_child(l)
		_punkte.append(l)
	zeige(_stelle)


func zeige(i: int) -> void:
	_stelle = clampi(i, 0, liste().size() - 1)
	var n: Dictionary = liste()[_stelle]
	_kopf.text = "NEU IN %s" % n.version
	_bild.texture = load(pfad(n.version))
	for z in ZEILEN:
		_punkte[z].text = "•  " + n.punkte[z] if z < n.punkte.size() else ""
	_vor.disabled = _stelle == 0
	_zurueck.disabled = _stelle == liste().size() - 1


## Pfeil nach links (neuer) oder rechts (älter)
func _pfeil(h: Container, seite: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(40, 34)
	Stil.knopf(b, false)
	b.pressed.connect(func() -> void:
		Ton.spiele("klick", 0.7)
		zeige(_stelle + seite))
	b.draw.connect(func() -> void:
		var m := b.size / 2.0
		b.draw_polyline(PackedVector2Array([m + Vector2(-3.5 * seite, -7), m + Vector2(3.5 * seite, 0), m + Vector2(-3.5 * seite, 7)]), Color(Stil.KNOCHEN, 0.35 if b.disabled else 1.0), 3.0, true))
	h.add_child(b)
	return b
