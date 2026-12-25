class_name Zeichen
## Formen und Symbole für alles, was während des Spiels zu sehen ist. Leicht und klein, höchstens ein weicher Schatten, nie ein grauer Kasten.

const TINTE := Stil.TINTE
const AMPHORE := preload("res://symbole/amphore.svg")
const AMPHORE_INNEN := preload("res://symbole/amphore_innen.svg")
const SANDALE := preload("res://symbole/sandale.svg")
const GEWEHR := preload("res://symbole/gewehr.svg")
const GRANATE := preload("res://symbole/granate.svg")
const RAUCH := preload("res://symbole/rauch.svg")
const HAKEN := preload("res://symbole/haken.svg")
const MESSER := preload("res://symbole/messer.svg")
const PFANNE := preload("res://symbole/pfanne.svg")
const SCHILD := preload("res://symbole/schild.svg")
const SCHATTEN := 0.32





## Gefüllte Form mit glattem Rand. rand: Breite der Tuschlinie darum
static func flaeche(c: CanvasItem, punkte: PackedVector2Array, farbe: Color, rand := 0.0) -> void:
	var zu := punkte.duplicate()
	zu.append(punkte[0])
	zu.append(punkte[1])
	if rand > 0.0:
		c.draw_polyline(zu, Color(TINTE, farbe.a), rand * 2.0, true)
	c.draw_colored_polygon(punkte, farbe)
	c.draw_polyline(zu, farbe, 1.0, true)


## Schrift im Spiel mit weichem, schmalem Schatten. p = Grundlinie, seite wie bei draw_string. rand 0 = ohne Schatten
static func schrift(c: CanvasItem, p: Vector2, t: String, groesse: int, farbe := Stil.KNOCHEN, seite := HORIZONTAL_ALIGNMENT_CENTER, rand := -1) -> void:
	if t.is_empty() or farbe.a <= 0.0:
		return
	var b := 900.0
	var x := p.x - (b / 2.0 if seite == HORIZONTAL_ALIGNMENT_CENTER else (b if seite == HORIZONTAL_ALIGNMENT_RIGHT else 0.0))
	if rand != 0:
		for i in 2:
			c.draw_string_outline(Stil.spiel, Vector2(x, p.y + 1.0), t, seite, b, groesse, 2 + i * 3, Color(TINTE, farbe.a * SCHATTEN * (1.0 - i * 0.45)))
	c.draw_string(Stil.spiel, Vector2(x, p.y), t, seite, b, groesse, farbe)


static func breit(t: String, groesse: int) -> float:
	return Stil.spiel.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x


## Symbol, m = Mitte, g = Kantenlänge
static func bild(c: CanvasItem, was: Texture2D, m: Vector2, g: float, farbe: Color, schatten := true) -> void:
	var f := Rect2(m - Vector2(g, g) / 2.0, Vector2(g, g))
	if schatten:
		for d: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -0.5), Vector2(0, 1.8)]:
			c.draw_texture_rect(was, Rect2(f.position + d, f.size), false, Color(TINTE, farbe.a * SCHATTEN * 0.6))
	c.draw_texture_rect(was, f, false, farbe)


## Amphore, deren Bauch von unten bis voll (0 bis 1) gefüllt ist
static func amphore(c: CanvasItem, m: Vector2, g: float, voll: float, ton: Color, leer: Color, wein: Color, schatten := true) -> void:
	bild(c, AMPHORE, m, g, ton, schatten)
	bild(c, AMPHORE_INNEN, m, g, leer, false)
	voll = clampf(voll, 0.0, 1.0)
	if voll <= 0.0:
		return
	var ab := lerpf(93.0, 17.0, voll) / 112.0  # Boden und Hals des Hohlraums im Bild
	var tg := AMPHORE_INNEN.get_size()
	c.draw_texture_rect_region(AMPHORE_INNEN, Rect2(m.x - g / 2.0, m.y - g / 2.0 + g * ab, g, g * (1.0 - ab)), Rect2(0, tg.y * ab, tg.x, tg.y * (1.0 - ab)), wein)


## Umriss einer Waffe. Leicht verbreitert, damit dünne Läufe und Schäfte kräftig stehen.
static func umriss(c: CanvasItem, was: Texture2D, f: Rect2, farbe: Color) -> void:
	for d: Vector2 in [Vector2(-0.45, 0), Vector2(0.45, 0), Vector2(0, -0.45), Vector2(0, 0.45)] if farbe.a >= 1.0 else [Vector2.ZERO]:
		c.draw_texture_rect(was, Rect2(f.position + d, f.size), false, farbe)


## Schräger Stein einer Stufenreihe
static func stein(c: CanvasItem, p: Vector2, g: Vector2, farbe: Color, rand := 0.0) -> void:
	var s := g.x * 0.18
	var h := g / 2.0
	flaeche(c, PackedVector2Array([p + Vector2(-h.x + s, -h.y), p + Vector2(h.x + s, -h.y), p + Vector2(h.x - s, h.y), p + Vector2(-h.x - s, h.y)]), farbe, rand)


## Hängendes Feldzeichen mit Schwalbenschwanz
static func banner(c: CanvasItem, x: float, breite: float, tief: float, farbe: Color, saum: Color) -> void:
	var h := breite / 2.0
	flaeche(c, PackedVector2Array([Vector2(x - h, -8), Vector2(x + h, -8), Vector2(x + h, tief), Vector2(x, tief - 11), Vector2(x - h, tief)]), farbe)
	c.draw_polyline(PackedVector2Array([Vector2(x - h + 4, tief - 6), Vector2(x, tief - 15), Vector2(x + h - 4, tief - 6)]), saum, 1.5, true)


## Pinselstrich mit ausgefransten Enden, Grund für große Wörter
static func strich(c: CanvasItem, m: Vector2, breite: float, hoch: float, farbe: Color) -> void:
	var b := breite / 2.0
	var h := hoch / 2.0
	var k := hoch * 0.14
	var form_ := PackedVector2Array([Vector2(-b + k, -h), Vector2(b + k * 2.4, -h - k * 0.4), Vector2(b + k * 0.6, -h * 0.45), Vector2(b + k * 1.8, -h * 0.2), Vector2(b - k * 0.2, h * 0.3), Vector2(b + k * 0.5, h * 0.55),
		Vector2(b - k, h), Vector2(-b - k * 2.4, h + k * 0.4), Vector2(-b - k * 0.7, h * 0.5), Vector2(-b - k * 1.9, h * 0.2), Vector2(-b, -h * 0.25), Vector2(-b - k * 0.6, -h * 0.5)])
	for i in form_.size():
		form_[i] += m
	flaeche(c, form_, farbe)


## Karte aus Papier mit Tuschrand und feiner Innenlinie
static func karte(c: CanvasItem, f: Rect2, grund: Color, linie: Color) -> void:
	c.draw_rect(Rect2(f.position + Vector2(5, 8), f.size), Color(TINTE, 0.45 * grund.a))
	c.draw_rect(f.grow(3.5), Color(TINTE, grund.a))
	c.draw_rect(f, grund)
	c.draw_rect(f.grow(-6.0), linie, false, 1.6)


## Lorbeerkranz um m, unten offen gebunden und oben offen. wuchs von 0 bis 1: Die Blätter treiben von unten nach oben.
static func kranz(c: CanvasItem, m: Vector2, r: float, wuchs: float, farbe: Color) -> void:
	for form_: PackedVector2Array in kranz_formen(m + Vector2(0, 1), r, wuchs):
		c.draw_colored_polygon(form_, Color(TINTE, farbe.a * 0.3))
	for form_: PackedVector2Array in kranz_formen(m, r, wuchs):
		flaeche(c, form_, farbe)


static func kranz_formen(m: Vector2, r: float, wuchs: float) -> Array[PackedVector2Array]:
	const PAARE := 8
	var aus: Array[PackedVector2Array] = []
	for seite: float in [-1.0, 1.0]:
		for i in PAARE:
			var g := smoothstep(0.0, 1.0, clampf(wuchs * 2.0 - i / (PAARE - 1.0), 0.0, 1.0))
			if g < 0.15:
				continue
			var w := deg_to_rad(lerpf(12.0, 150.0, i / (PAARE - 1.0)))  # von unten aus gezählt
			var fuss := m + Vector2(sin(w) * seite, cos(w)) * r
			var hinauf := Vector2(cos(w) * seite, -sin(w))
			var hinaus := Vector2(sin(w) * seite, cos(w))
			var lang := r * lerpf(0.36, 0.27, i / (PAARE - 1.0)) * g
			for auswaerts: float in [0.62, -0.5]:
				aus.append(_blatt(fuss, (hinauf + hinaus * auswaerts).normalized(), lang * (1.0 if auswaerts > 0.0 else 0.8)))
	return aus


static func _blatt(fuss: Vector2, hin: Vector2, lang: float) -> PackedVector2Array:
	var quer := hin.orthogonal() * lang * 0.19
	var aus := PackedVector2Array()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.22, 0.75), Vector2(0.48, 1.0), Vector2(0.76, 0.62), Vector2(1, 0), Vector2(0.76, -0.62), Vector2(0.48, -1.0), Vector2(0.22, -0.75)]:
		aus.append(fuss + hin * lang * p.x + quer * p.y)
	return aus
