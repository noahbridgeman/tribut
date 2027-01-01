class_name Wegzeichen
## Was ein Spieler mit „Markieren“ gezeigt hat: eine kleine, hohle Raute, nur rot, ohne Rand und Text, für Stellen und Gegner gleich.
## Auch durch Wände zu sehen. Liegt die Stelle außerhalb des Bildes, sitzt sie am Rand in ihrer Richtung.

const HALB := Vector2(8.3, 10.0)  # halbe Breite und Höhe
const DICK := 3.8
const KOMMT := 0.18
const GEHT := 0.5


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
	_raute(c, p, HALB * g, DICK, Color(Anzeige.ROT, a))


## Rahmen mit spitzen Ecken: vier Seiten zwischen einer äußeren und einer inneren Raute
static func _raute(c: CanvasItem, m: Vector2, halb: Vector2, dick: float, f: Color) -> void:
	var t := dick * 0.5 * halb.length() / (halb.x * halb.y)
	var ecken: Array[Vector2] = [Vector2(0, -halb.y), Vector2(halb.x, 0), Vector2(0, halb.y), Vector2(-halb.x, 0)]
	for i in 4:
		var a := ecken[i]
		var b := ecken[(i + 1) % 4]
		c.draw_colored_polygon(PackedVector2Array([m + a * (1.0 + t), m + b * (1.0 + t), m + b * (1.0 - t), m + a * (1.0 - t)]), f)
