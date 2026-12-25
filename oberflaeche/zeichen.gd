class_name Zeichen
## Gezeichnete Formen für alles, was während des Spiels zu sehen ist: Sinnbilder, Banner, Klinge, Rundschilde. Immer mit Tuschrand, nie mit grauem Kasten.

const TINTE := Stil.TINTE
const AMPHORE := [[-52, 17], [-46, 17], [-42, 11], [-26, 11], [-16, 24], [-2, 33], [12, 31], [28, 20], [40, 9], [44, 9], [47, 17], [52, 17]]
const GEWEHR := [[-46, -7], [-20, -9], [-15, -15], [8, -15], [11, -10], [30, -10], [30, -15], [35, -15], [35, -10], [48, -10], [48, -3], [14, -3], [12, 3], [5, 4], [11, 22], [0, 25], [-6, 5], [-12, 5], [-18, 19], [-28, 17], [-23, 3], [-32, 3], [-46, 13]]


static func form(m: Vector2, punkte: Array, g := 1.0) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for p: Array in punkte:
		aus.append(m + Vector2(p[0], p[1]) * g)
	return aus


## Gefüllte Form mit glattem Rand. rand: Breite der Tuschlinie darum
static func flaeche(c: CanvasItem, punkte: PackedVector2Array, farbe: Color, rand := 0.0) -> void:
	var zu := punkte.duplicate()
	zu.append(punkte[0])
	zu.append(punkte[1])
	if rand > 0.0:
		c.draw_polyline(zu, Color(TINTE, farbe.a), rand * 2.0, true)
	c.draw_colored_polygon(punkte, farbe)
	c.draw_polyline(zu, farbe, 1.0, true)


## Schrift im Spiel, dick in Tusche gerandet. p = Grundlinie, seite wie bei draw_string
static func schrift(c: CanvasItem, p: Vector2, t: String, groesse: int, farbe := Stil.KNOCHEN, seite := HORIZONTAL_ALIGNMENT_CENTER, rand := -1) -> void:
	if t.is_empty() or farbe.a <= 0.0:
		return
	var b := 900.0
	var x := p.x - (b / 2.0 if seite == HORIZONTAL_ALIGNMENT_CENTER else (b if seite == HORIZONTAL_ALIGNMENT_RIGHT else 0.0))
	if rand < 0:
		rand = clampi(roundi(groesse / 4.2), 5, 14)
	if rand > 0:
		c.draw_string_outline(Stil.spiel, Vector2(x, p.y + groesse * 0.035), t, seite, b, groesse, rand, Color(TINTE, farbe.a))
	c.draw_string(Stil.spiel, Vector2(x, p.y), t, seite, b, groesse, farbe)


static func breit(t: String, groesse: int) -> float:
	return Stil.spiel.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x


## Geflügelte Sandale des Hermes: Tempo
static func sandale(c: CanvasItem, m: Vector2, tinte: Color, rot: Color, g := 1.0, rand := 0.0) -> void:
	m += Vector2(6, 4) * g
	var teile := [
		[form(m, [[-40, 24], [-30, 17], [-6, 19], [24, 30], [58, 33], [64, 38], [60, 43], [-38, 43], [-42, 36]], g), tinte],
		[form(m, [[-34, 18], [-36, -30], [-12, -30], [-8, 4], [10, 18], [34, 24], [44, 30], [22, 30], [-6, 20]], g), tinte]]
	for i in 4 if g > 0.6 else 3:  # Schwingen, klein nur drei breite
		var l := (62.0 - i * 11.0) * (1.0 if g > 0.6 else 1.25) * g
		var d := Vector2.from_angle(-2.55 + i * 0.2 if g > 0.6 else -2.3 - i * 0.3)
		var q := Vector2(-d.y, d.x) * (6.5 if g > 0.6 else 11.0) * g
		var s := m + Vector2(-30, -8 + i * (8.0 if g > 0.6 else 14.0)) * g
		teile.append([PackedVector2Array([s - q * 0.6, s + d * l * 0.6 - q, s + d * l, s + d * l * 0.7 + q, s + q * 0.6]), rot])
	if rand > 0.0:
		for t: Array in teile:
			flaeche(c, t[0], Color(TINTE, tinte.a), rand)
	for t: Array in teile:
		flaeche(c, t[0], t[1])
	if g > 0.6:
		for i in 3:
			var y := -20.0 + i * 14.0
			c.draw_line(m + Vector2(-35, y) * g, m + Vector2(-11 + i * 3, y + 5) * g, rot, 4.0 * g, true)
		c.draw_line(m + Vector2(12, 32) * g, m + Vector2(24, 21) * g, rot, 4.0 * g, true)


## Amphore, bis voll (0 bis 1) gefüllt: Leben
static func amphore(c: CanvasItem, m: Vector2, voll: float, tinte: Color, rot: Color, g := 1.0, rand := 0.0) -> void:
	var umriss := PackedVector2Array()
	for p: Array in AMPHORE:
		umriss.append(m + Vector2(p[1], p[0]) * g)
	for i in range(AMPHORE.size() - 1, -1, -1):
		umriss.append(m + Vector2(-AMPHORE[i][1], AMPHORE[i][0]) * g)
	var henkel := []
	for s: float in [-1.0, 1.0]:
		henkel.append(form(m, [[s * 11, -37], [s * 27, -38], [s * 33, -28], [s * 25, -14]], g))
	if rand > 0.0:
		for h: PackedVector2Array in henkel:
			c.draw_polyline(h, Color(TINTE, tinte.a), 7.0 * g + rand * 2.0, true)
		flaeche(c, umriss, Color(TINTE, tinte.a), rand)
	for h: PackedVector2Array in henkel:
		c.draw_polyline(h, tinte, (5.0 if rand <= 0.0 else 7.0) * g, true)
	flaeche(c, umriss, tinte)
	if voll <= 0.0:
		return
	var oben := lerpf(34.0, -19.0, clampf(voll, 0.0, 1.0))
	var innen := PackedVector2Array()
	for i in 13:
		var y := lerpf(oben, 36.0, i / 12.0)
		innen.append(m + Vector2(_rand(y), y) * g)
	for i in range(12, -1, -1):
		var y := lerpf(oben, 36.0, i / 12.0)
		innen.append(m + Vector2(-_rand(y), y) * g)
	flaeche(c, innen, rot)


static func _rand(y: float) -> float:
	for i in range(3, AMPHORE.size() - 3):
		if y <= AMPHORE[i + 1][0]:
			return maxf(1.0, lerpf(AMPHORE[i][1], AMPHORE[i + 1][1], inverse_lerp(AMPHORE[i][0], AMPHORE[i + 1][0], y)) - 5.0)
	return 4.0


static func gewehr(c: CanvasItem, m: Vector2, tinte: Color, g := 1.0, rand := 0.0) -> void:
	flaeche(c, form(m, GEWEHR, g), tinte, rand)


## Schräger Stein einer Stufenreihe
static func stein(c: CanvasItem, p: Vector2, g: Vector2, farbe: Color, rand := 2.0) -> void:
	var s := g.x * 0.18
	var h := g / 2.0
	flaeche(c, PackedVector2Array([p + Vector2(-h.x + s, -h.y), p + Vector2(h.x + s, -h.y), p + Vector2(h.x - s, h.y), p + Vector2(-h.x - s, h.y)]), farbe, rand)


## Hängendes Feldzeichen mit Schwalbenschwanz
static func banner(c: CanvasItem, x: float, breite: float, tief: float, farbe: Color, saum: Color) -> void:
	var h := breite / 2.0
	flaeche(c, PackedVector2Array([Vector2(x - h, -8), Vector2(x + h, -8), Vector2(x + h, tief), Vector2(x, tief - 11), Vector2(x - h, tief)]), farbe, 4.0)
	c.draw_polyline(PackedVector2Array([Vector2(x - h + 4, tief - 9), Vector2(x, tief - 18), Vector2(x + h - 4, tief - 9)]), saum, 3.0, true)


## Pinselstrich mit ausgefransten Enden, Grund für große Wörter
static func strich(c: CanvasItem, m: Vector2, breite: float, hoch: float, farbe: Color) -> void:
	var b := breite / 2.0
	var h := hoch / 2.0
	var k := hoch * 0.14
	var form_ := PackedVector2Array([Vector2(-b + k, -h), Vector2(b + k * 2.4, -h - k * 0.4), Vector2(b + k * 0.6, -h * 0.45), Vector2(b + k * 1.8, -h * 0.2), Vector2(b - k * 0.2, h * 0.3), Vector2(b + k * 0.5, h * 0.55),
		Vector2(b - k, h), Vector2(-b - k * 2.4, h + k * 0.4), Vector2(-b - k * 0.7, h * 0.5), Vector2(-b - k * 1.9, h * 0.2), Vector2(-b, -h * 0.25), Vector2(-b - k * 0.6, -h * 0.5)])
	for i in form_.size():
		form_[i] += m
	flaeche(c, form_, farbe, clampf(hoch * 0.06, 2.5, 5.0))


## Karte aus Papier mit Tuschrand und feiner Innenlinie
static func karte(c: CanvasItem, f: Rect2, grund: Color, linie: Color) -> void:
	c.draw_rect(Rect2(f.position + Vector2(5, 8), f.size), Color(TINTE, 0.45 * grund.a))
	c.draw_rect(f.grow(3.5), Color(TINTE, grund.a))
	c.draw_rect(f, grund)
	c.draw_rect(f.grow(-6.0), linie, false, 1.6)
