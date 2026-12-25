class_name Bau
extends RefCounted
## Sammelt Formen je Material und macht daraus wenige große Netze. So bleibt die Zahl der Zeichenaufrufe klein.
## Jede Fläche hat ihre eigene Normale, nur Fasen gehen weich ineinander über und fangen so das Licht.

var _st := {}
var stoffe := {}
## Gilt für alles, was danach gezeichnet wird
var lage := Transform3D.IDENTITY


func stoff(id: String, m: Material) -> void:
	stoffe[id] = m


## Zusatz für eigene Netze, die außerhalb des Blicks wegfallen: „@…“ ohne Schatten, „!…“ nur Schatten,
## „~…“ lassen sich im Spiel ausblenden
var fern := ""
## Bei Kästen: längste Achse in der Welt (0, 1, 2) und eine Zufallszahl, damit Holz der Länge nach gemasert ist
var _faser := Vector2.ZERO


func _werk(id: String) -> SurfaceTool:
	id += fern
	if not _st.has(id):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[id] = st
	return _st[id]


func dreieck(id: String, a: Vector3, b: Vector3, c: Vector3, ton := Color.WHITE, weich := []) -> void:
	var st := _werk(id)
	if lage != Transform3D.IDENTITY:
		a = lage * a
		b = lage * b
		c = lage * c
		if weich:
			weich = weich.map(func(v: Vector3) -> Vector3: return lage.basis * v)
	var n := (c - a).cross(b - a).normalized()
	var p := [a, b, c]
	for i in 3:
		st.set_color(ton)
		st.set_normal(weich[i] if weich else n)
		st.set_uv(_faser)
		st.add_vertex(p[i])


## Viereck, Ecken von außen gesehen im Uhrzeigersinn
func viereck(id: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ton := Color.WHITE) -> void:
	dreieck(id, a, b, c, ton)
	dreieck(id, a, c, d, ton)


## Kasten mit gefasten Kanten. Die Fase fängt Licht und nimmt dem Kasten die Härte.
func kasten(id: String, a: Vector3, b: Vector3, t := Transform3D.IDENTITY, fase := 0.0, ton := Color.WHITE) -> void:
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	var f := minf(fase, minf(h.x, minf(h.y, h.z)) * 0.5)
	_faser = Vector2(_achse(h, t), fposmod(a.x * 7.31 + a.y * 3.17 + a.z * 5.71 + b.x * 1.93, 1.0))
	var ecke := func(s: Vector3, achse: int) -> Vector3:
		var q := Vector3(s.x * (h.x - f), s.y * (h.y - f), s.z * (h.z - f))
		q[achse] = s[achse] * h[achse]
		return t * (m + q)
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for s: float in [-1.0, 1.0]:
			var p: Array[Vector3] = []
			for q: Array in [[-1, -1], [-1, 1], [1, 1], [1, -1]]:
				var e := Vector3.ZERO
				e[ax] = s
				e[u] = q[0]
				e[v] = q[1]
				p.append(ecke.call(e, ax))
			_nach_aussen(id, p, t * m, ton)
	if f <= 0.0:
		_faser = Vector2.ZERO
		return
	var rand := Color(ton, 0.0)  # Alpha 0 = Kante, dort sind Waffen blank und Steine ausgeblichen
	var nor := func(s: Vector3, achse: int) -> Vector3:
		var n := Vector3.ZERO
		n[achse] = s[achse]
		return (t.basis * n).normalized()
	for ax in 3:  # Kanten entlang ax
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for su: float in [-1.0, 1.0]:
			for sv: float in [-1.0, 1.0]:
				var e0 := Vector3.ZERO
				e0[ax] = -1
				e0[u] = su
				e0[v] = sv
				var e1 := e0
				e1[ax] = 1
				var p: Array[Vector3] = [ecke.call(e0, u), ecke.call(e1, u), ecke.call(e1, v), ecke.call(e0, v)]
				_nach_aussen(id, p, t * m, rand, [nor.call(e0, u), nor.call(e1, u), nor.call(e1, v), nor.call(e0, v)])
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var e := Vector3(x, y, z)
				var p: Array[Vector3] = [ecke.call(e, 0), ecke.call(e, 1), ecke.call(e, 2)]
				_nach_aussen(id, p, t * m, rand, [nor.call(e, 0), nor.call(e, 1), nor.call(e, 2)])
	_faser = Vector2.ZERO


func _achse(h: Vector3, t: Transform3D) -> int:
	var v := Vector3.ZERO
	v[h.max_axis_index()] = 1.0
	return (lage.basis * t.basis * v).abs().max_axis_index()


## Konvexe Fläche so drehen, dass sie vom Mittelpunkt weg zeigt
func _nach_aussen(id: String, p: Array[Vector3], mitte: Vector3, ton: Color, weich := []) -> void:
	var n := (p[2] - p[0]).cross(p[1] - p[0])
	if n.dot(p[0] - mitte) < 0.0:
		p.reverse()
		weich.reverse()
	for i in range(1, p.size() - 1):
		dreieck(id, p[0], p[i], p[i + 1], ton, [weich[0], weich[i], weich[i + 1]] if weich else [])


## Drehkörper um y. profil: [Vector2(Radius, Höhe)] von unten nach oben. rillen > 0: kanneliert.
func dreh(id: String, profil: Array, seiten: int, t := Transform3D.IDENTITY, weich := false, rillen := 0.0, ton := Color.WHITE) -> void:
	for i in profil.size() - 1:
		var p: Vector2 = profil[i]
		var q: Vector2 = profil[i + 1]
		var neig := Vector2(q.y - p.y, p.x - q.x).normalized()
		for k in seiten:
			var w0 := TAU * k / seiten
			var w1 := TAU * (k + 1) / seiten
			var r0 := 1.0 - (rillen if k % 2 else 0.0)
			var r1 := 1.0 - (rillen if (k + 1) % 2 else 0.0)
			var a := Vector3(cos(w0) * p.x * r0, p.y, sin(w0) * p.x * r0)
			var b := Vector3(cos(w1) * p.x * r1, p.y, sin(w1) * p.x * r1)
			var c := Vector3(cos(w1) * q.x * r1, q.y, sin(w1) * q.x * r1)
			var d := Vector3(cos(w0) * q.x * r0, q.y, sin(w0) * q.x * r0)
			var n0 := []
			var n1 := []
			if weich:
				var na := t.basis * Vector3(cos(w0) * neig.x, neig.y, sin(w0) * neig.x)
				var nb := t.basis * Vector3(cos(w1) * neig.x, neig.y, sin(w1) * neig.x)
				n0 = [na.normalized(), nb.normalized(), nb.normalized()]
				n1 = [na.normalized(), nb.normalized(), na.normalized()]
			if p.x > 1e-5:
				dreieck(id, t * a, t * b, t * c, ton, n0)
			if q.x > 1e-5:
				dreieck(id, t * a, t * c, t * d, ton, n1)


## Säulenschaft mit runden Kehlen und scharfen Graten dazwischen
func kehlen(id: String, profil: Array, zahl: int, tief: float, t := Transform3D.IDENTITY, fein := 4) -> void:
	var n := zahl * fein
	for i in profil.size() - 1:
		var p: Vector2 = profil[i]
		var q: Vector2 = profil[i + 1]
		for k in n:
			var e := []
			var nor := []
			for s in 2:
				var u := float(k % fein + s) / fein
				var w := TAU * (k + s) / n
				var r := 1.0 - tief * sin(u * PI)
				var ab := tief * cos(u * PI) * PI * zahl / TAU  # wie schräg die Kehle hier steht
				var v := Vector3(cos(w), 0, sin(w))
				var y := Vector3(-sin(w), 0, cos(w))
				e.append([t * Vector3(v.x * p.x * r, p.y, v.z * p.x * r), t * Vector3(v.x * q.x * r, q.y, v.z * q.x * r)])
				nor.append((t.basis * (v + y * ab)).normalized())
			dreieck(id, e[0][0], e[1][0], e[1][1], Color.WHITE, [nor[0], nor[1], nor[1]])
			dreieck(id, e[0][0], e[1][1], e[0][1], Color.WHITE, [nor[0], nor[1], nor[0]])


## Seitenprofil [nach vorn, nach oben], zur Breite w aufgezogen, Kanten gefast. Vorn ist -z.
func profil(id: String, punkte: Array, w: float, t := Transform3D.IDENTITY, fase := 0.004, ton := Color.WHITE) -> void:
	var pts := PackedVector2Array()
	for p: Array in punkte:
		pts.append(Vector2(p[0], p[1]))
	if Geometry2D.is_polygon_clockwise(pts):
		pts.reverse()
	var f := minf(fase, w * 0.4)
	var innen := pts
	if f > 0.0:
		var alle := Geometry2D.offset_polygon(pts, -f, Geometry2D.JOIN_MITER)
		if alle.size() == 1 and alle[0].size() == pts.size():
			innen = _gleich(pts, alle[0])
		else:
			f = 0.0
	var tri := Geometry2D.triangulate_polygon(innen)
	for s: float in [-1.0, 1.0]:
		for i in range(0, tri.size(), 3):
			var a := _seite(innen[tri[i]], s * w * 0.5)
			var b := _seite(innen[tri[i + 1]], s * w * 0.5)
			var c := _seite(innen[tri[i + 2]], s * w * 0.5)
			if (c - a).cross(b - a).x * s < 0.0:
				var h := b
				b = c
				c = h
			dreieck(id, t * a, t * b, t * c, ton)
	var n := pts.size()
	var aussen: Array[Vector2] = []  # Normale jeder Seite des Umrisses, nach außen
	for i in n:
		var j := (i + 1) % n
		aussen.append(Vector2(pts[j].y - pts[i].y, pts[i].x - pts[j].x).normalized())
	for i in n:
		var j := (i + 1) % n
		var ni := aussen[i]
		var nj := aussen[i]
		if aussen[(i + n - 1) % n].dot(ni) > 0.7:  # flache Knicke rund
			ni = (ni + aussen[(i + n - 1) % n]).normalized()
		if aussen[j].dot(nj) > 0.7:
			nj = (nj + aussen[j]).normalized()
		var ringe := [[innen, -0.5 * w], [pts, -0.5 * w + f], [pts, 0.5 * w - f], [innen, 0.5 * w]] if f > 0.0 else [[pts, -0.5 * w], [pts, 0.5 * w]]
		for k in ringe.size() - 1:
			var a := _seite(ringe[k][0][i], ringe[k][1])
			var b := _seite(ringe[k][0][j], ringe[k][1])
			var c := _seite(ringe[k + 1][0][j], ringe[k + 1][1])
			var d := _seite(ringe[k + 1][0][i], ringe[k + 1][1])
			var na := Vector3(0, ni.y, -ni.x)
			var nb := Vector3(0, nj.y, -nj.x)
			var no := [na, nb, nb, na]
			if f > 0.0 and k == 0:
				no = [Vector3.LEFT, Vector3.LEFT, nb, na]
			elif f > 0.0 and k == 2:
				no = [na, nb, Vector3.RIGHT, Vector3.RIGHT]
			for e in 4:
				no[e] = (t.basis * (no[e] as Vector3)).normalized()
			var rand := Color(ton, 0.0) if f > 0.0 and k != 1 else ton
			if (c - a).cross(b - a).dot(Vector3(0, aussen[i].y, -aussen[i].x)) < 0.0:
				dreieck(id, t * a, t * d, t * c, rand, [no[0], no[3], no[2]])
				dreieck(id, t * a, t * c, t * b, rand, [no[0], no[2], no[1]])
			else:
				dreieck(id, t * a, t * b, t * c, rand, [no[0], no[1], no[2]])
				dreieck(id, t * a, t * c, t * d, rand, [no[0], no[2], no[3]])


static func _seite(p: Vector2, x: float) -> Vector3:
	return Vector3(x, p.y, -p.x)


## Versetzte Ecken wieder den Originalecken zuordnen
static func _gleich(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var n := a.size()
	var bester := 0
	var klein := INF
	for v in n:
		var s := 0.0
		for i in n:
			s += a[i].distance_squared_to(b[(i + v) % n])
		if s < klein:
			klein = s
			bester = v
	var aus := PackedVector2Array()
	for i in n:
		aus.append(b[(i + bester) % n])
	return aus


## Rohr zwischen zwei Punkten
func stab(id: String, a: Vector3, b: Vector3, r0: float, r1: float, seiten := 6, t := Transform3D.IDENTITY, weich := false, ton := Color.WHITE) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var basis := Basis(x, y, x.cross(y))
	var l := a.distance_to(b)
	dreh(id, [Vector2(0, 0), Vector2(r0, 0), Vector2(r1, l), Vector2(0, l)], seiten, t * Transform3D(basis, a), weich, 0.0, ton)


## Grob behauener Brocken (Ikosaeder)
func brocken(id: String, mitte: Vector3, r: Vector3, t := Transform3D.IDENTITY, fein := 0, ton := Color.WHITE, unruhe := 0.0) -> void:
	var g := (1.0 + sqrt(5.0)) / 2.0
	var v: Array[Vector3] = []
	for p: Vector3 in [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g),
			Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]:
		v.append(p.normalized())
	var f := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var tri: Array = []
	for q: Array in f:
		tri.append([v[q[0]], v[q[1]], v[q[2]]])
	for i in fein:
		var neu: Array = []
		for q: Array in tri:
			var ab: Vector3 = ((q[0] + q[1]) * 0.5).normalized()
			var bc: Vector3 = ((q[1] + q[2]) * 0.5).normalized()
			var ca: Vector3 = ((q[2] + q[0]) * 0.5).normalized()
			neu.append_array([[q[0], ab, ca], [q[1], bc, ab], [q[2], ca, bc], [ab, bc, ca]])
		tri = neu
	for q: Array in tri:
		var p: Array[Vector3] = []
		for e: Vector3 in q:
			var w := 1.0 + unruhe * sin(e.x * 7.1 + mitte.x * 3.0) * cos(e.y * 5.3 + e.z * 6.7 + mitte.z)
			p.append(t * (mitte + e * r * w))
		_nach_aussen(id, p, t * mitte, ton)


## Die Netze ohne Knoten: [[Netz, Material], ...], zum mehrfachen Verwenden
func netze() -> Array:
	var aus := []
	for id: String in _st:
		aus.append([(_st[id] as SurfaceTool).commit(), stoffe[id]])
	_st.clear()
	return aus


func fertig(eltern: Node3D, schatten := true, ebene := 1) -> void:
	for id: String in _st:
		var m := MeshInstance3D.new()
		m.name = id
		m.mesh = (_st[id] as SurfaceTool).commit()
		m.material_override = stoffe[id.get_slice("@", 0).get_slice("!", 0).get_slice("~", 0)]
		m.layers = ebene
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if schatten and not "@" in id else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if "!" in id:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		eltern.add_child(m)
	_st.clear()


static func matt(c: Color, rau := 0.85, metall := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true
	m.roughness = rau
	m.metallic = metall
	return m
