class_name Wegzeichen
## Was ein Spieler mit „Markieren“ gezeigt hat: eine kleine rote Raute aus vier geschwungenen Linien, deren Enden sich nach außen einrollen. Ohne Rand und Text.
## Auch durch Wände zu sehen. Liegt die Stelle außerhalb des Bildes, sitzt sie am Rand in ihrer Richtung.

const GROSS := 0.62  # verkleinert LINIEN und DICK
const DICK := 1.75
const KOMMT := 0.18
const GEHT := 0.5
## Die vier Linien, absichtlich ungleich wie schnell hingekritzelt: je eine Schnecke an der Spitze und eine an der Seite [Mitte, Größe, Umdrehungen].
const LINIEN := [
	[[Vector2(-6.2, -22.0), 5.2, 1.9], [Vector2(-12.6, -4.0), 4.5, 1.5]],
	[[Vector2(5.2, -24.0), 3.8, 1.2], [Vector2(12.2, -5.4), 5.1, 1.7]],
	[[Vector2(5.2, 21.6), 4.2, 1.5], [Vector2(12.8, 5.6), 3.7, 1.2]],
	[[Vector2(-4.8, 23.4), 3.8, 1.3], [Vector2(-13.2, 7.8), 4.7, 1.6]]]

static var _linien: Array[PackedVector2Array] = []


## seit: so lange steht es schon, rest: so lange noch
static func zeichne(c: CanvasItem, sicht: Camera3D, gross: Vector2, ort: Vector3, seit: float, rest: float) -> void:
	var r := sicht.global_transform.affine_inverse() * ort
	var mitte := gross * 0.5
	var halb := Vector2(gross.x * 0.46, gross.y * 0.38)
	var p := Vector2.INF
	if r.z < -0.1:
		p = sicht.unproject_position(ort) * gross / Vector2(sicht.get_viewport().get_visible_rect().size)
	if not p.is_finite() or absf(p.x - mitte.x) > halb.x or absf(p.y - mitte.y) > halb.y:
		var d := p - mitte if p.is_finite() else Vector2(r.x, -r.y)
		if d.length() < 0.001:
			d = Vector2.DOWN
		p = mitte + d * minf(halb.x / maxf(absf(d.x), 0.001), halb.y / maxf(absf(d.y), 0.001))
	var a := minf(1.0, rest / GEHT)
	var g := 1.0 + 0.8 * (1.0 - smoothstep(0.0, KOMMT, seit))  # springt kurz auf
	if _linien.is_empty():
		for l: Array in LINIEN:
			_linien.append(_linie(l[0], l[1]))
	c.draw_set_transform(p, 0.0, Vector2(g, g) * GROSS)
	for l in _linien:
		c.draw_polyline(l, Color(Anzeige.ROT, a), DICK, true)
	c.draw_set_transform(Vector2.ZERO)


## Eine Viertelraute in einem Zug: aus der Schnecke an der Spitze heraus, an der Achse entlang, im Bogen nach außen und in die Schnecke an der Seite
static func _linie(spitze: Array, neben: Array) -> PackedVector2Array:
	var seite := Vector2(signf(spitze[0].x), signf(spitze[0].y))
	var p := _schnecke(spitze, PI, -1.0, seite)
	p.reverse()
	var a := p[-1]
	var ende := _schnecke(neben, -PI / 2.0, 1.0, seite)
	var b := ende[0]
	for i in range(1, 16):
		p.append(a.bezier_interpolate(a + Vector2(seite.x * 1.5, (b.y - a.y) * 0.6), b - Vector2((b.x - a.x) * 0.5, 0), b, i / 16.0))
	p.append_array(ende)
	return p


## Von außen nach innen, etwas eirig. Gerechnet für rechts unten, seite spiegelt.
static func _schnecke(wie: Array, von: float, sinn: float, seite: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	var n := ceili(wie[2] * 28.0)
	for i in n + 1:
		var w: float = i / 28.0 * TAU
		var r: float = wie[1] * (1.0 - 0.86 * i / n) * (1.0 + 0.1 * sin(w * 1.7 + wie[1] * 3.0) * minf(1.0, i / 5.0))
		p.append(wie[0] + Vector2.from_angle(von + sinn * w) * r * seite)
	return p
