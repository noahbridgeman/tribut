class_name Stele
extends Control
## Marmorplatte, auf der alle Menüs stehen. Sie liegt flach vor dem Bild und reicht links, oben und unten bis an den Rand,
## zu sehen ist nur ihre rechte Kante. Sie wird so breit, wie die Seite es braucht.

const LINKS := 64.0  # vom Bildrand bis zur Schrift
const RECHTS := 52.0  # von der Schrift bis zur Kante
const OBEN := 44.0
const UNTEN := 16.0
const KANTE := 13.0  # so viel sieht man von der Seite der Platte
const SCHATTEN := 54.0
const MARMOR: Texture2D = preload("res://oberflaeche/marmor.webp")
## Der Marmor nimmt ein wenig vom Licht der Karte an. In der Pause und auf allen anderen gilt „sonst“.
const LICHT := {
	"toskana": Color("fffdf7"),
	"segelschiff": Color("fff8f2"),
	"kolosseum": Color("e4e2e7"),
	"sonst": Color("f7f5f3"),
}

var inhalt: Control  # die Seite
var _blatt := CanvasGroup.new()
var _breite := 0.0
var _rand := 0.0  # wo die Platte endet
var _gleiten: Tween


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = preload("res://oberflaeche/schrift.gdshader")
	_blatt.material = m
	add_child(_blatt)
	licht("sonst")
	resized.connect(_passe)


func _ready() -> void:
	_passe()


func licht(karte: String) -> void:
	self_modulate = LICHT.get(karte, LICHT["sonst"])


## Legt eine neue Seite auf die Platte, mindestens breite Einheiten breit
func zeige(neu: Control, breite: float) -> void:
	var war := is_visible_in_tree() and inhalt != null
	if inhalt:
		inhalt.hide()
		inhalt.queue_free()
	inhalt = neu
	_breite = breite
	_blatt.add_child(neu)
	neu.custom_minimum_size.x = breite
	neu.minimum_size_changed.connect(_passe)
	var von := _rand
	show()
	_passe()
	if war and absf(von - _rand) > 1.0:
		var bis := _rand
		_gleiten = create_tween()
		_gleiten.tween_method(_schiebe, von, bis, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _schiebe(x: float) -> void:
	_rand = x
	queue_redraw()


func _passe() -> void:
	if inhalt == null or not is_inside_tree() or size.y < 10.0:
		return
	if _gleiten:
		_gleiten.kill()
	var g := inhalt.get_combined_minimum_size()
	g.x = maxf(g.x, _breite)
	inhalt.size = g
	# Seiten, die zu groß wären, werden etwas kleiner
	var f := minf(1.0, minf((size.y - OBEN - UNTEN) / g.y, (size.x - LINKS - RECHTS - KANTE) / g.x))
	inhalt.scale = Vector2(f, f)
	inhalt.position = Vector2(LINKS, OBEN + maxf(0.0, size.y - 720.0) * 0.3)
	_schiebe(roundf(g.x * f + LINKS + RECHTS))
	var k := get_global_transform_with_canvas().get_scale().x * get_viewport().get_final_transform().get_scale().x
	(_blatt.material as ShaderMaterial).set_shader_parameter("punkt", k)


func _draw() -> void:
	var h := size.y
	_verlauf(Rect2(_rand + KANTE, 0, SCHATTEN * 0.3, h), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.17))
	_verlauf(Rect2(_rand + KANTE + SCHATTEN * 0.3, 0, SCHATTEN * 0.7, h), Color(0, 0, 0, 0.17), Color(0, 0, 0, 0.0))
	marmor(self, Rect2(0, 0, _rand, h), size)
	_verlauf(Rect2(_rand - 240.0, 0, 240.0, h), Color(0.3, 0.26, 0.22, 0.0), Color(0.3, 0.26, 0.22, 0.07))
	marmor(self, Rect2(_rand, 0, KANTE, h), size, Color(0.66, 0.63, 0.61))
	_verlauf(Rect2(_rand, 0, KANTE, h), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.28))
	draw_rect(Rect2(_rand - 2.0, 0, 2.0, h), Color(1, 1, 1, 0.9))  # die geschliffene Kante fängt das Licht


func _verlauf(r: Rect2, a: Color, b: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([a, b, b, a]))


## Ausschnitt des Marmors, der die ganze Fläche bild füllen würde
static func marmor(c: CanvasItem, r: Rect2, bild: Vector2, farbe := Color.WHITE) -> void:
	var k := 1.0 / maxf(bild.x / MARMOR.get_width(), bild.y / MARMOR.get_height())
	c.draw_texture_rect_region(MARMOR, r, Rect2(r.position * k, r.size * k), farbe)
