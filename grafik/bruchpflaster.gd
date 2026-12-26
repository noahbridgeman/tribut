extends RefCounted
## Altes Steinpflaster: grob rechteckige Platten, eng im wilden Verband, viele gesprungen, manchen fehlt eine Ecke, keine liegt
## ganz gerade. Fugen und Risse sind schmal und flach. Alles bleibt unter y = 0.03, gelaufen wird auf der glatten Ebene y = 0.

const TIEFE := -0.034
var f: Form
var zelle := 0.6
var farbe: Callable  # (Mitte: Vector2) -> Color
var waechst: Callable  # (Ort: Vector3) -> bool, darf hier Gras stehen?
var erde := Color("7f7550")
var gras: Array[Color] = [Color("6f8a44"), Color("c4cc74")]
var risse := 0.6  # Anteil der größeren Platten, die gesprungen sind
var luecken := 0.55  # Anteil der abgebrochenen Ecken, die ganz fehlen
var umriss := PackedVector2Array()  # wenn gesetzt, reicht der Grund nur bis hier
var grund := true  # Erde darunter mitzeichnen
var passt: Callable  # (Ecken: Array) -> bool, wenn gesetzt: liegt hier eine Platte?


func _init(form: Form) -> void:
	f = form


## Pflastert das Rechteck von a bis b (x, z)
func lege(a: Vector2, b: Vector2) -> void:
	if not grund:
		pass
	elif umriss:
		var dreiecke := Geometry2D.triangulate_polygon(umriss)
		for i in dreiecke.size() / 3:
			var d := dreiecke.slice(i * 3, i * 3 + 3)
			f.platt("matt", PackedVector3Array(Array(d).map(func(k: int) -> Vector3: return Vector3(umriss[k].x, TIEFE + 0.004, umriss[k].y))), Vector3.UP, erde)
	else:
		f.platt("matt", PackedVector3Array([Vector3(a.x, TIEFE + 0.004, a.y), Vector3(b.x, TIEFE + 0.004, a.y), Vector3(b.x, TIEFE + 0.004, b.y), Vector3(a.x, TIEFE + 0.004, b.y)]), Vector3.UP, erde)
	var nx := roundi((b.x - a.x) / zelle)
	var nz := roundi((b.y - a.y) / zelle)
	var pkt := {}  # verschobenes Raster: Nachbarn teilen sich die Ecken, so bleiben die Fugen überall gleich schmal
	for x in nx + 1:
		for z in nz + 1:
			var v := Vector2(f.z(-0.1, 0.1) if x > 0 and x < nx else 0.0, f.z(-0.1, 0.1) if z > 0 and z < nz else 0.0)
			pkt[Vector2i(x, z)] = a + (Vector2(x, z) + v) * (b - a) / Vector2(nx, nz)
	var belegt := {}
	var formen := [Vector2i(3, 2), Vector2i(2, 3), Vector2i(4, 2), Vector2i(3, 3), Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 4), Vector2i(3, 2)]
	var rest := [Vector2i(2, 2), Vector2i(3, 1), Vector2i(1, 3), Vector2i(2, 1), Vector2i(1, 2), Vector2i(1, 1)]
	for z in nz:
		for x in nx:
			if belegt.has(Vector2i(x, z)):
				continue
			var i := f.wuerfel.randi() % formen.size()
			for g: Vector2i in [formen[i], formen[(i + 3) % formen.size()], formen[(i + 5) % formen.size()]] + rest:
				if _platz(belegt, x, z, g, nx, nz):
					_platte(pkt, x, z, g)
					break


## Passt eine Platte der Größe g hierher? Wenn ja, ist der Platz danach belegt.
func _platz(belegt: Dictionary, x: int, z: int, g: Vector2i, nx: int, nz: int) -> bool:
	if x + g.x > nx or z + g.y > nz:
		return false
	for u in g.x:
		for v in g.y:
			if belegt.has(Vector2i(x + u, z + v)):
				return false
	for u in g.x:
		for v in g.y:
			belegt[Vector2i(x + u, z + v)] = true
	return true


func _platte(pkt: Dictionary, x: int, z: int, g: Vector2i) -> void:
	if passt.is_valid() and not passt.call([Vector2i.ZERO, Vector2i(g.x, 0), g, Vector2i(0, g.y)].map(func(e: Vector2i) -> Vector2: return pkt[Vector2i(x, z) + e])):
		return
	var q := PackedVector2Array()
	for u in g.x:
		q.append(pkt[Vector2i(x + u, z)])
	for v in g.y:
		q.append(pkt[Vector2i(x + g.x, z + v)])
	for u in g.x:
		q.append(pkt[Vector2i(x + g.x - u, z + g.y)])
	for v in g.y:
		q.append(pkt[Vector2i(x, z + g.y - v)])
	var ton: Color = farbe.call(mitte(q))
	var hoch := f.z(-0.01, 0.016)
	var teile := [q]
	if g.x * g.y >= 4 and f.wuerfel.randf() < risse:
		teile = _spalte(q, f.wuerfel.randi() % (3 if g.x * g.y > 5 else 2))
	for n in teile.size():
		if n > 0 and n == teile.size() - 1 and flaeche(teile[n]) < 0.3 and f.wuerfel.randf() < luecken:
			_loch(teile[n], ton)
			continue
		_stueck(teile[n], hoch + (f.z(-0.012, 0.008) if n else 0.0), ton.darkened(f.z(0.0, 0.1) if n else 0.0))


## Zerbricht eine Platte: Risse quer hindurch, am Ende bricht oft eine Ecke ab
func _spalte(q: PackedVector2Array, anzahl: int) -> Array:
	var teile := [q]
	var groesse := func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return flaeche(a) > flaeche(b)
	for k in anzahl:
		teile.sort_custom(groesse)
		var t: PackedVector2Array = teile.pop_front()
		var m := mitte(t) + Vector2(f.z(-0.2, 0.2), f.z(-0.2, 0.2))
		var lang := Vector2.ZERO  # quer zur längsten Ausdehnung
		for p in t:
			if (p - m).length() > lang.length():
				lang = p - m
		var n := lang.normalized().rotated(f.z(-0.5, 0.5))
		teile.append_array([_halb(t, m, n), _halb(t, m, -n)])
	if anzahl == 0 or f.wuerfel.randf() < 0.7:
		teile.sort_custom(groesse)
		var t: PackedVector2Array = teile.pop_front()
		var o := mitte(t)
		var ecke := t[0]
		for p in t:
			if (p - o).length() * f.z(0.8, 1.0) > (ecke - o).length():
				ecke = p
		var n := (ecke - o).normalized().rotated(f.z(-0.35, 0.35))
		var m := ecke.lerp(o, f.z(0.28, 0.55))
		teile.append_array([_halb(t, m, -n), _halb(t, m, n)])
	return teile


## Der Teil des Vielecks auf der Seite von m, in die n zeigt
func _halb(q: PackedVector2Array, m: Vector2, n: Vector2) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var da := (a - m).dot(n)
		var db := (b - m).dot(n)
		if da >= 0.0:
			r.append(a)
		if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
			r.append(a.lerp(b, da / (da - db)))
	return r


## Fehlende Ecke: ein paar Splitter und Gras
func _loch(q: PackedVector2Array, ton: Color) -> void:
	var m := mitte(q)
	for k in 3:
		var p := m.lerp(q[f.wuerfel.randi() % q.size()], f.z(0.1, 0.6))
		var r := f.z(0.05, 0.1)
		var w := f.z(0, TAU)
		var stein := PackedVector2Array()
		for e in 5:
			stein.append(p + Vector2.from_angle(w + TAU * e / 5.0) * r * f.z(0.7, 1.2))
		_stueck(stein, f.z(-0.016, 0.0), ton.darkened(f.z(0.0, 0.15)), 0.004)
	for k in 3:
		var p := m.lerp(q[f.wuerfel.randi() % q.size()], f.z(0.0, 0.7))
		if waechst.call(Vector3(p.x, 0, p.y)):
			f.grasbueschel("blatt", Vector3(p.x, 0, p.y), 5, f.z(0.08, 0.15), 0.07, gras[0], gras[1])


## Ein Stück Platte: Kanten ausgebrochen, Oberfläche leicht gekippt und in flachen Facetten
func _stueck(q: PackedVector2Array, hoch: float, ton: Color, klein := 0.03) -> void:
	if q.size() < 3 or flaeche(q) < klein:
		return
	var m := mitte(q)
	var rand := PackedVector2Array()
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var n := maxi(1, roundi(a.distance_to(b) / 0.45))
		for k in n:
			var p := a.lerp(b, (k + (f.z(-0.25, 0.25) if k else 0.0)) / n)
			var tief := f.z(0.05, 0.09) if klein > 0.01 and f.wuerfel.randf() < 0.06 else f.z(0.006, 0.02 if k == 0 else 0.014)  # hier und da ausgeschlagen
			rand.append(p + (m - p).normalized() * tief)
	var kipp := Vector2(f.z(-0.015, 0.015), f.z(-0.015, 0.015))
	var oben := PackedVector3Array()
	var unten := PackedVector3Array()
	for p in rand:
		var i := p + (m - p).normalized() * f.z(0.012, 0.026)
		oben.append(Vector3(i.x, clampf(hoch + kipp.dot(i - m) + f.z(-0.008, 0.005), -0.018, 0.028), i.y))
		unten.append(Vector3(p.x, TIEFE, p.y))
	var g := Vector3(m.x + f.z(-0.1, 0.1) * minf(1.0, flaeche(q)), minf(hoch + f.z(-0.005, 0.006), 0.03), m.y)
	for i in rand.size():
		var j := (i + 1) % rand.size()
		var n := (oben[i] - g).cross(oben[j] - g).normalized()
		if n.y < 0.0:
			n = -n
		var c := ton.darkened(f.z(0.0, 0.04))
		f.tri("matt", g, oben[i], oben[j], n, n, n, c, c, c)
		var aus := Vector3(rand[i].x + rand[j].x - 2.0 * m.x, 0, rand[i].y + rand[j].y - 2.0 * m.y).normalized()
		f.platt("matt", PackedVector3Array([unten[i], unten[j], oben[j], oben[i]]), (aus + Vector3.UP * 0.8).normalized(), ton.lightened(0.1))


static func mitte(q: PackedVector2Array) -> Vector2:
	var m := Vector2.ZERO
	for p in q:
		m += p / q.size()
	return m


static func flaeche(q: PackedVector2Array) -> float:
	var fl := 0.0
	for i in q.size():
		fl += q[i].cross(q[(i + 1) % q.size()]) * 0.5
	return absf(fl)
