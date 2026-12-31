class_name Flaggenzeichen
## Weist den Weg zur Flagge, auch durch Wände. Liegt sie außerhalb des Bildes, sitzt das Zeichen am Rand und eine Spitze zeigt die Richtung.
## Farbe und Füllung sagen, wem sie gehört und wie weit sie erobert ist, die Zahl darunter die Entfernung.

const HOCH := 4.6  # knapp über der Mastspitze
const NAH := 6.0  # näher braucht es kein Zeichen, dann steht man davor
const FARBE: Array[Color] = [Stil.KNOCHEN, Color("4fb0c0"), Stil.GEGNER]


## fuss: wo die Flagge steht. wem und anteil wie in grafik/flagge.gd
static func zeichne(c: CanvasItem, sicht: Camera3D, gross: Vector2, fuss: Vector3, wem: int, anteil := 1.0) -> void:
	var weit := sicht.global_position.distance_to(fuss)
	var a := smoothstep(NAH - 1.0, NAH + 1.5, weit)
	if a <= 0.0:
		return
	var ziel := fuss + Vector3(0, HOCH, 0)
	var r := sicht.global_transform.affine_inverse() * ziel
	var mitte := gross * 0.5
	var halb := Vector2(gross.x * 0.43, gross.y * 0.34)
	var m := Vector2.INF
	if r.z < -0.1:
		m = sicht.unproject_position(ziel) * gross / Vector2(sicht.get_viewport().get_visible_rect().size) - Vector2(0, 46)  # Zahl und Mastspitze überdecken sich nicht
	var innen := m.is_finite() and absf(m.x - mitte.x) < halb.x and absf(m.y - mitte.y) < halb.y
	if not innen:
		var d := (m - mitte) if m.is_finite() else Vector2(r.x, -r.y)
		if d.length() < 0.001:
			d = Vector2.DOWN
		m = mitte + d * minf(halb.x / maxf(absf(d.x), 0.001), halb.y / maxf(absf(d.y), 0.001))
		_spitze(c, m + Vector2(0, 2), d.normalized(), Color(FARBE[wem], a))
	_fahne(c, m, wem, anteil, a)
	Zeichen.schrift(c, m + Vector2(0, 39), "%d m" % roundi(weit), 17, Color(Stil.KNOCHEN, a))


## Kleine Flagge wie die auf der Karte: Querholz, Tuch mit Zungen, leere Tücher nur als Umriss
static func _fahne(c: CanvasItem, m: Vector2, wem: int, anteil: float, a: float) -> void:
	var f := Color(FARBE[wem], a)
	var tuch := PackedVector2Array([Vector2(-11, -13), Vector2(11, -14), Vector2(11.5, 15), Vector2(5.5, 10), Vector2(0.5, 17), Vector2(-5.5, 10), Vector2(-11.5, 14)])
	for i in tuch.size():
		tuch[i] += m
	Zeichen.flaeche(c, tuch, Color(Stil.TINTE, 0.5 * a), 1.0)
	if wem != 0 and anteil > 0.0:
		var bis := m.y + lerpf(-13.0, 18.0, clampf(anteil, 0.0, 1.0))
		for teil in Geometry2D.intersect_polygons(tuch, PackedVector2Array([Vector2(m.x - 20, m.y - 20), Vector2(m.x + 20, m.y - 20), Vector2(m.x + 20, bis), Vector2(m.x - 20, bis)])):
			c.draw_colored_polygon(teil, f)
	var um := tuch.duplicate()
	um.append(tuch[0])
	c.draw_polyline(um, f, 1.8, true)
	c.draw_line(m + Vector2(-15, -14), m + Vector2(15, -15.5), Color(Stil.TINTE, 0.5 * a), 5.0, true)
	c.draw_line(m + Vector2(-15, -14), m + Vector2(15, -15.5), Color(Stil.KNOCHEN, a), 3.0, true)
	c.draw_line(m + Vector2(0, -15), m + Vector2(0, -21), Color(Stil.KNOCHEN, a), 2.6, true)


static func _spitze(c: CanvasItem, m: Vector2, d: Vector2, f: Color) -> void:
	var q := d.orthogonal()
	var o := m + d * 33.0
	Zeichen.flaeche(c, PackedVector2Array([o + d * 13.0, o + q * 9.0, o + d * 3.0, o - q * 9.0]), f, 1.0)
