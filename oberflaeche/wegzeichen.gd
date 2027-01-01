class_name Wegzeichen
## Was ein Spieler mit „Markieren“ gezeigt hat: eine rote Raute über der Stelle, bei Gegnern größer und mit Ausrufezeichen.
## Anders als die Raute eines Georteten ist sie gefüllt und läuft nicht mit.
## Auch durch Wände zu sehen. Liegt die Stelle außerhalb des Bildes, sitzt das Zeichen am Rand und eine Spitze zeigt hin.

const ROT := Anzeige.ROT
const KOMMT := 0.18
const GEHT := 0.5


## seit: so lange steht es schon, rest: so lange noch
static func zeichne(c: CanvasItem, sicht: Camera3D, gross: Vector2, ort: Vector3, gegner: bool, wer: String, seit: float, rest: float) -> void:
	var r := sicht.global_transform.affine_inverse() * ort
	var mitte := gross * 0.5
	var halb := Vector2(gross.x * 0.44, gross.y * 0.34)
	var p := Vector2.INF
	if r.z < -0.1:
		p = sicht.unproject_position(ort) * gross / Vector2(sicht.get_viewport().get_visible_rect().size)
	var innen := p.is_finite() and absf(p.x - mitte.x) < halb.x and absf(p.y - mitte.y) < halb.y
	var a := minf(1.0, rest / GEHT)
	if innen and p.distance_to(mitte) < 70.0 and seit > 0.6:
		a *= 0.45  # beim Zielen nicht im Weg
	if not innen:
		var d := p - mitte if p.is_finite() else Vector2(r.x, -r.y)
		if d.length() < 0.001:
			d = Vector2.DOWN
		p = mitte + d * minf(halb.x / maxf(absf(d.x), 0.001), halb.y / maxf(absf(d.y), 0.001))
		d = d.normalized()
		var o := p + d * 32.0
		var q := d.orthogonal()
		Zeichen.flaeche(c, PackedVector2Array([o + d * 13.0, o + q * 9.0, o + d * 3.0, o - q * 9.0]), Color(ROT, a), 1.0)
	elif seit < 0.5:  # kurzer Ring, damit man die Stelle gleich findet
		c.draw_arc(p, 10.0 + seit * 70.0, 0.0, TAU, 40, Color(ROT, a * (1.0 - seit * 2.0)), 2.5, true)
	var g := (17.0 if gegner else 13.0) * (1.0 + 0.6 * (1.0 - smoothstep(0.0, KOMMT, seit)))
	if innen:
		p.y -= g + 4.0  # die untere Spitze zeigt auf die Stelle
	_raute(c, p, g + 3.5, Color(Stil.TINTE, 0.5 * a))
	_raute(c, p, g + 1.5, Color(Stil.KNOCHEN, a))
	_raute(c, p, g, Color(ROT, a))
	if gegner:
		c.draw_line(p + Vector2(0, -8), p + Vector2(0, 2), Color(Stil.KNOCHEN, a), 3.4, true)
		c.draw_circle(p + Vector2(0, 7), 2.0, Color(Stil.KNOCHEN, a), true, -1.0, true)
	var weit := "%d m" % roundi(sicht.global_position.distance_to(ort))
	Zeichen.schrift(c, p + Vector2(0, -g - 8.0), "%s · %s" % [wer, weit] if wer else weit, 17, Color(Stil.KNOCHEN, a))


static func _raute(c: CanvasItem, m: Vector2, r: float, f: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -r), m + Vector2(r * 0.8, 0), m + Vector2(0, r), m + Vector2(-r * 0.8, 0)]), f)
