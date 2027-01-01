class_name Stele
extends Control
## Steinplatte, auf der alle Menüs stehen. Sie liegt flach vor dem Bild und reicht links, oben und unten bis an den Rand,
## zu sehen ist nur ihre rechte Kante. Sie wird so breit, wie die Seite es braucht.

const LINKS := 64.0  # vom Bildrand bis zur Schrift
const RECHTS := 52.0  # von der Schrift bis zur Kante
const OBEN := 44.0
const UNTEN := 16.0
const KANTE := 9.0  # so viel sieht man von der Seite der Platte
const STEIN: Texture2D = preload("res://oberflaeche/stein.webp")
## Der Stein nimmt ein wenig vom Licht der Karte an. In der Pause und auf allen anderen gilt „sonst“.
const LICHT := {
	"toskana": Color("fffaf0"),
	"segelschiff": Color("ffeedf"),
	"kolosseum": Color("dccbc0"),
	"sonst": Color("f6f1ea"),
}

var inhalt: Control  # die Seite
var _blatt := CanvasGroup.new()
var _breite := 0.0
var _rand := 0.0  # wo die Platte endet
var _gleiten: Tween


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_blatt.material = meissel()
	add_child(_blatt)
	licht("sonst")
	resized.connect(_passe)


## Der Meißel: für eine CanvasGroup, auf der Schrift liegt
static func meissel() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://oberflaeche/schrift.gdshader")
	return m


## Der Meißel rechnet in Bildpunkten, also muss er wissen, wie groß die Fläche gerade gezeigt wird
static func schaerfe(c: Control, gruppe: CanvasGroup) -> void:
	var k := c.get_global_transform_with_canvas().get_scale().x * c.get_viewport().get_final_transform().get_scale().x
	(gruppe.material as ShaderMaterial).set_shader_parameter("punkt", k)


func _ready() -> void:
	_passe()


func licht(karte: String) -> void:
	self_modulate = LICHT.get(karte, LICHT["sonst"])
	var c := Color(0.85, 0.82, 0.77) * self_modulate
	(_blatt.material as ShaderMaterial).set_shader_parameter("stein", Vector3(c.r, c.g, c.b))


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
	schaerfe(self, _blatt)


func _draw() -> void:
	var h := size.y
	platte(self, Rect2(0, 0, _rand, h), size)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(_rand, 0), Vector2(_rand, h), Vector2(0, h)]), PackedColorArray([Color(1, 0.98, 0.92, 0.2), Color(1, 0.98, 0.92, 0.05), Color(0.25, 0.2, 0.16, 0.16), Color(0.25, 0.2, 0.16, 0.08)]))  # Licht von links oben
	platte(self, Rect2(_rand, 0, KANTE, h), size, Color(0.66, 0.63, 0.61))
	draw_rect(Rect2(_rand - 2.0, 0, 2.0, h), Color(1, 0.98, 0.94, 0.6))  # die Kante fängt das Licht
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var y := 12.0
	while y < h:  # hier und da ist sie ein wenig ausgebrochen
		var lang := r.randf_range(4.0, 30.0)
		var tief := r.randf_range(1.2, 4.2)
		var p := PackedVector2Array([Vector2(_rand + 0.5, y), Vector2(_rand - tief * 0.7, y + lang * 0.2), Vector2(_rand - tief, y + lang * 0.55), Vector2(_rand - tief * 0.5, y + lang * 0.85), Vector2(_rand + 0.5, y + lang)])
		draw_colored_polygon(p, Color(0.56, 0.52, 0.48))
		draw_polyline(PackedVector2Array([p[2], p[3], p[4]]), Color(1, 0.98, 0.94, 0.7), 1.2, true)
		y += lang + r.randf_range(25.0, 210.0)


## Ausschnitt des Steins, der die ganze Fläche bild füllen würde
static func platte(c: CanvasItem, r: Rect2, bild: Vector2, farbe := Color.WHITE) -> void:
	var k := 1.0 / maxf(bild.x / STEIN.get_width(), bild.y / STEIN.get_height())
	c.draw_texture_rect_region(STEIN, r, Rect2(r.position * k, r.size * k), farbe)
