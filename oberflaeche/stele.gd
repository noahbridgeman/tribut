class_name Stele
extends Control
## Steinplatte, auf der alle Menüs stehen. Sie liegt flach vor dem Bild und reicht links, oben und unten bis an den Rand,
## zu sehen ist nur ihre rechte Kante. Sie wird so breit, wie die Seite es braucht.

const LINKS := 64.0  # vom Bildrand bis zur Schrift
const RECHTS := 52.0  # von der Schrift bis zur Kante
const OBEN := 44.0
const UNTEN := 16.0
const KANTE := 15.0  # so viel sieht man von der Seite der Platte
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
	m.set_shader_parameter("stein", STEIN)
	return m


## Sagt dem Meißel, welches Stück Stein unter der Schrift liegt. ab: wo auf dem Bildschirm der Stein beginnt, bild: wie in platte()
static func lege_an(c: Control, gruppe: CanvasGroup, ab: Vector2, bild: Vector2) -> void:
	var m := gruppe.material as ShaderMaterial
	var je := Vector2.ONE * ausschnitt(bild) / STEIN.get_size()
	m.set_shader_parameter("flaeche", c.get_viewport_rect().size)
	m.set_shader_parameter("stein_je", je)
	m.set_shader_parameter("stein_ab", -ab * je)


func _ready() -> void:
	_passe()


func licht(karte: String) -> void:
	self_modulate = LICHT.get(karte, LICHT["sonst"])
	(_blatt.material as ShaderMaterial).set_shader_parameter("licht_farbe", Vector3(self_modulate.r, self_modulate.g, self_modulate.b))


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
	lege_an(self, _blatt, global_position, size)


func _draw() -> void:
	var h := size.y
	platte(self, Rect2(0, 0, _rand, h), size)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(_rand, 0), Vector2(_rand, h), Vector2(0, h)]), PackedColorArray([Color(1, 0.98, 0.92, 0.2), Color(1, 0.98, 0.92, 0.05), Color(0.25, 0.2, 0.16, 0.16), Color(0.25, 0.2, 0.16, 0.08)]))  # Licht von links oben
	# Rechts ist die Platte gebrochen: Der Umriss läuft unruhig, hier und da fehlt ein Stück. Dahinter sieht man ihre Seite.
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var bruch := PackedVector2Array()
	var y := -4.0
	var fehlt := 0.0  # Länge, die vom laufenden Ausbruch noch übrig ist
	var tief := 0.0
	while y < h + 12.0:
		if fehlt <= 0.0 and r.randf() < 0.09:
			fehlt = r.randf_range(14.0, 60.0)
			tief = r.randf_range(4.0, 13.0)
		bruch.append(Vector2(_rand - (tief * r.randf_range(0.65, 1.0) if fehlt > 0.0 else r.randf_range(0.0, 1.8)), y))
		var weiter := r.randf_range(4.0, 11.0)
		fehlt -= weiter
		y += weiter
	var hell := PackedFloat32Array()  # jede Bruchfläche steht ein wenig anders zum Licht
	for i in bruch.size():
		var fall := bruch[mini(i + 1, bruch.size() - 1)].x - bruch[maxi(i - 1, 0)].x
		hell.append(0.6 + clampf(fall * 0.02, -0.13, 0.13) + r.randf_range(-0.03, 0.03))
	for i in bruch.size() - 1:
		var p := PackedVector2Array([bruch[i], Vector2(_rand + KANTE, bruch[i].y), Vector2(_rand + KANTE, bruch[i + 1].y), bruch[i + 1]])
		var uv := PackedVector2Array()
		for q in p:
			uv.append(q * ausschnitt(size) / STEIN.get_size())
		var farben := PackedColorArray()
		for t: float in [hell[i], hell[i] * 0.84, hell[i + 1] * 0.84, hell[i + 1]]:
			farben.append(Color(t, t * 0.96, t * 0.92))
		draw_polygon(p, farben, uv, STEIN)
	draw_polyline(bruch, Color(1, 0.98, 0.94, 0.75), 1.6, true)  # die Kante fängt das Licht


static func ausschnitt(bild: Vector2) -> float:
	return 1.0 / maxf(bild.x / STEIN.get_width(), bild.y / STEIN.get_height())


## Ausschnitt des Steins, der die ganze Fläche bild füllen würde
static func platte(c: CanvasItem, r: Rect2, bild: Vector2, farbe := Color.WHITE) -> void:
	var k := ausschnitt(bild)
	c.draw_texture_rect_region(STEIN, r, Rect2(r.position * k, r.size * k), farbe)
