class_name Statue
extends RefCounted
## Die fünf Statuen aus dem alten Browserspiel, Maß für Maß übernommen: wenige Flächen, harte Kanten, ein Farbakzent.
## Jedes Teil ist ein Netz mit Eckpunktfarben. Deckkraft 0 heißt: hier gilt die Spielerfarbe.

const TON := {
	"a": Color("fdf4e1"), "b": Color("e9dcc5"), "m": Color("dccbab"), "d": Color("2b2a28"),
	"x": Color(1, 1, 1, 0), "g": Color("6aa43f")}
const TEILE := ["rumpf", "kopf", "huefte", "schenkel", "wade", "oberarm", "unterarm", "armstumpf", "faust_rund", "faust_flach", "lorbeer", "schild", "helm"]
const H := PI / 2.0

static var _lager := {}

var _p := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var id: String
var breit: float
var frau: bool
var kleid: int  # 0 keins, 1 kurz, 2 lang


## Netze einer Gestalt, Schlüssel wie in TEILE
static func netze(gestalt: String) -> Dictionary:
	if not _lager.has(gestalt):
		var r := {}
		for t: String in TEILE:
			var s := Statue.new()
			s.id = gestalt
			s.breit = breite(gestalt)
			s.frau = s.breit < 1.0
			s.kleid = 2 if s.frau else (1 if gestalt == "caesar" else 0)
			s.call("_" + t)
			r[t] = s._netz()
		_lager[gestalt] = r
	return _lager[gestalt]


static func breite(gestalt: String) -> float:
	return 0.86 if gestalt in ["athene", "medusa"] else (1.12 if gestalt == "minotaur" else 1.0)


func _netz() -> ArrayMesh:
	var f := []
	f.resize(Mesh.ARRAY_MAX)
	f[Mesh.ARRAY_VERTEX] = _p
	f[Mesh.ARRAY_NORMAL] = _n
	f[Mesh.ARRAY_COLOR] = _c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f)
	return m


# Grundformen. Ecken gegen den Uhrzeiger von außen gesehen, Godot will es andersherum

func _dreieck(t: Transform3D, ton: String, a: Vector3, b: Vector3, c: Vector3) -> void:
	a = t * a
	b = t * b
	c = t * c
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-16:
		return
	n = n.normalized()
	for p: Vector3 in [a, c, b]:
		_p.append(p)
		_n.append(n)
		_c.append(TON[ton])


func _viereck(t: Transform3D, ton: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_dreieck(t, ton, a, b, c)
	_dreieck(t, ton, a, c, d)


static func _ort(x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0, s := Vector3.ONE) -> Transform3D:
	var b := Basis(Vector3.RIGHT, rx) * Basis(Vector3.UP, ry) * Basis(Vector3.BACK, rz)
	return Transform3D(b * Basis.from_scale(s), Vector3(x, y, z))


## r0 oben, r1 unten
func _zylinder(t: Transform3D, ton: String, r0: float, r1: float, h: float, n: int) -> void:
	var y := h * 0.5
	for i in n:
		var a := Vector3(sin(TAU * i / n), 0, cos(TAU * i / n))
		var b := Vector3(sin(TAU * (i + 1) / n), 0, cos(TAU * (i + 1) / n))
		var o := Vector3(0, y, 0)
		_viereck(t, ton, a * r1 - o, b * r1 - o, b * r0 + o, a * r0 + o)
		_dreieck(t, ton, o, a * r0 + o, b * r0 + o)
		_dreieck(t, ton, -o, b * r1 - o, a * r1 - o)


func _saeule(ton: String, r0: float, r1: float, h: float, n: int, x: float, y: float, z: float, sx := 1.0, sz := 1.0) -> void:
	_zylinder(_ort(x, y, z, 0, 0, 0, Vector3(sx, 1, sz)), ton, r0, r1, h, n)


func _stab(ton: String, a: Vector3, b: Vector3, r0: float, r1: float, n := 6) -> void:
	_zylinder(Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), a.lerp(b, 0.5)), ton, r1, r0, a.distance_to(b), n)


func _klotz(ton: String, w: float, h: float, l: float, x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0) -> void:
	_quader(_ort(x, y, z, rx, ry, rz), ton, w, h, l)


func _quader(t: Transform3D, ton: String, w: float, h: float, l: float) -> void:
	var g := Vector3(w, h, l) * 0.5
	for i in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[i] = s
			var u := Vector3.ZERO
			u[(i + 1) % 3] = 1.0
			var v := n.cross(u)
			_viereck(t, ton, (n - u - v) * g, (n + u - v) * g, (n + u + v) * g, (n - u + v) * g)


func _brocken(ton: String, r: float, x: float, y: float, z: float, sx := 1.0, sy := 1.0, sz := 1.0, fein := 0) -> void:
	var t := _ort(x, y, z, 0, 0, 0, Vector3(sx, sy, sz) * r)
	var g := (1.0 + sqrt(5.0)) / 2.0
	var e := [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g),
		Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	for f: Array in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
			[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		var a: Vector3 = e[f[0]].normalized()
		var b: Vector3 = e[f[1]].normalized()
		var c: Vector3 = e[f[2]].normalized()
		if not fein:
			_dreieck(t, ton, a, b, c)
			continue
		var ab := (a + b).normalized()
		var bc := (b + c).normalized()
		var ca := (c + a).normalized()
		_dreieck(t, ton, a, ab, ca)
		_dreieck(t, ton, ab, b, bc)
		_dreieck(t, ton, ca, bc, c)
		_dreieck(t, ton, ab, bc, ca)


func _raute(t: Transform3D, ton: String, r: float) -> void:
	for i in 4:
		var a := Vector3(sin(H * i), 0, cos(H * i)) * r
		var b := Vector3(sin(H * (i + 1)), 0, cos(H * (i + 1))) * r
		_dreieck(t, ton, a, b, Vector3(0, r, 0))
		_dreieck(t, ton, b, a, Vector3(0, -r, 0))


## Seitenprofil mit Dicke w. Punkte: [nach vorn (-z), hoch], beliebig gebogen
func _flach(ton: String, pts: PackedVector2Array, w: float, x: float, y: float, z: float) -> void:
	if Geometry2D.is_polygon_clockwise(pts):
		pts.reverse()
	var t := _ort(x, y, z)
	var v := func(q: Vector2, s: float) -> Vector3: return Vector3(s * w * 0.5, q.y, -q.x)
	var d := Geometry2D.triangulate_polygon(pts)
	for i in range(0, d.size(), 3):
		var q := [pts[d[i]], pts[d[i + 1]], pts[d[i + 2]]]
		if (q[1] - q[0]).cross(q[2] - q[0]) < 0.0:
			q.reverse()
		_dreieck(t, ton, v.call(q[0], 1.0), v.call(q[1], 1.0), v.call(q[2], 1.0))
		_dreieck(t, ton, v.call(q[2], -1.0), v.call(q[1], -1.0), v.call(q[0], -1.0))
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		_viereck(t, ton, v.call(a, 1.0), v.call(a, -1.0), v.call(b, -1.0), v.call(b, 1.0))


## Rohr um einen Linienzug. zu: Ring
func _rohr(t: Transform3D, ton: String, weg: PackedVector3Array, r: float, n: int, zu := false) -> void:
	var ringe := []
	var m := weg.size()
	var x := Vector3.ZERO
	for i in m:
		var d := (weg[(i + 1) % m] - weg[(i - 1 + m) % m]) if zu else weg[mini(i + 1, m - 1)] - weg[maxi(i - 1, 0)]
		d = d.normalized()
		if i == 0:
			x = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		else:
			x = (x - d * x.dot(d)).normalized()
		var y := d.cross(x)
		var ring := PackedVector3Array()
		for k in n:
			ring.append(weg[i] + (x * cos(TAU * k / n) + y * sin(TAU * k / n)) * r)
		ringe.append(ring)
	for i in (m if zu else m - 1):
		var a: PackedVector3Array = ringe[i]
		var b: PackedVector3Array = ringe[(i + 1) % m]
		for k in n:
			_viereck(t, ton, a[k], a[(k + 1) % n], b[(k + 1) % n], b[k])


func _ring(t: Transform3D, ton: String, r: float, dick: float, n: int, m: int) -> void:
	var weg := PackedVector3Array()
	for i in m:
		weg.append(Vector3(cos(TAU * i / m), sin(TAU * i / m), 0) * r)
	_rohr(t, ton, weg, dick, n, true)


# Körperteile

func _rumpf() -> void:
	_saeule("a", 0.2, 0.135, 0.4, 8, 0, 0.31, 0, breit, 0.68)
	_saeule("a", 0.135, 0.16, 0.16, 8, 0, 0.05, 0, breit, 0.72)
	for s: float in [-1.0, 1.0]:
		_brocken("a", 0.075 if frau else 0.1, s * 0.085 * breit, 0.37 if frau else 0.4, -0.1, 1.05, 0.72, 0.5)
		if not frau:
			for i in 3:
				_klotz("a", 0.05, 0.05, 0.02, s * 0.031, 0.27 - i * 0.06, -0.104 + i * 0.004, 0.05)
		_brocken("b" if id in ["hoplit", "caesar"] else "a", 0.088 * (0.85 if frau else 1.0), s * 0.22 * breit, 0.455, 0, 1, 0.95, 1)
	_stab("a", Vector3(0, 0.48, 0), Vector3(0, 0.62, 0), 0.066, 0.055)
	match id:
		"hoplit":  # Muskelpanzer, Rundschild auf dem Rücken
			_saeule("b", 0.206, 0.19, 0.1, 8, 0, 0.45, 0, 1, 0.72)
			_klotz("x", 0.1, 0.1, 0.02, 0, 0.455, -0.148, 0.1)
			_zylinder(_ort(0, 0.3, 0.165, H), "b", 0.215, 0.235, 0.035, 10)
			_zylinder(_ort(0, 0.3, 0.19, H), "x", 0.12, 0.12, 0.02, 10)
			_zylinder(_ort(0, 0.3, 0.2, H), "m", 0.05, 0.06, 0.03, 8)
		"athene":  # Ägis, Gewand
			_saeule("x", 0.11, 0.232, 0.1, 9, 0, 0.47, 0, breit, 0.8)
			_zylinder(_ort(0, 0.42, -0.15, H), "m", 0.045, 0.05, 0.025, 8)
			_saeule("b", 0.15, 0.2, 0.15, 9, 0, 0, 0, breit, 0.82)
			_klotz("x", 0.055, 0.34, 0.02, 0, 0.2, 0.115, 0.12)
		"caesar":  # Schärpe über der Schulter
			var t := _ort(0, 0.29, 0, 0, 0, -0.78) * _ort(0, 0, 0, H, 0, 0, Vector3(1.12, 0.78, 1.5))
			_ring(t, "x", 0.2, 0.05, 4, 9)
			_klotz("x", 0.16, 0.3, 0.05, 0.13, 0.2, 0.145, 0.08, 0, 0.12)
		"medusa":
			_saeule("b", 0.15, 0.19, 0.14, 9, 0, 0, 0, breit, 0.82)
			_klotz("x", 0.07, 0.47, 0.02, -0.015, 0.26, -0.132, 0, 0, 0.62)
			_klotz("x", 0.07, 0.47, 0.02, 0.015, 0.26, 0.135, 0, 0, 0.62)
			_saeule("b", 0.13, 0.2, 0.06, 8, 0, 0.485, 0, breit, 0.7)
		"minotaur":
			_brocken("b", 0.14, 0, 0.5, 0.07, 1.25, 0.9, 0.8)
			_klotz("x", 0.075, 0.52, 0.02, 0, 0.3, -0.152, 0, 0, -0.72)
			_klotz("x", 0.075, 0.52, 0.02, 0, 0.3, 0.15, 0, 0, -0.72)


## Leere Augen, wie aus dem Block gehauen
func _gesicht() -> void:
	_brocken("a", 0.112, 0, 0.015, 0.01, 0.9, 1.12, 1, 1)
	_saeule("a", 0.078, 0.044, 0.1, 6, 0, -0.075, -0.022, 1, 1.05)
	_zylinder(_ort(0, -0.008, -0.112, -0.22, PI / 4), "a", 0.0, 0.02, 0.075, 4)
	_klotz("a", 0.13, 0.02, 0.04, 0, 0.036, -0.093)
	_klotz("b", 0.042, 0.008, 0.02, 0, -0.062, -0.094)
	for s: float in [-1.0, 1.0]:
		_klotz("b", 0.032, 0.014, 0.012, s * 0.036, 0.014, -0.1)


func _busch(r0: float, r1: float, a0: float, a1: float, w: float, y: float, z: float) -> void:
	var p := PackedVector2Array()
	for i in 10:
		p.append(Vector2.from_angle(lerpf(a0, a1, i / 9.0)) * r1 * (0.95 if i % 2 else 1.0))
	for i in range(9, -1, -1):
		p.append(Vector2.from_angle(lerpf(a0, a1, i / 9.0)) * r0)
	_flach("x", p, w, 0, y, z)


func _kopf() -> void:
	match id:
		"hoplit":  # Korinthischer Helm mit Busch
			_saeule("b", 0.122, 0.116, 0.13, 8, 0, 0.02, 0.005, 0.96, 1.06)
			_saeule("b", 0.116, 0.13, 0.07, 8, 0, -0.075, 0.008, 0.94, 1.06)
			_brocken("b", 0.125, 0, 0.075, 0.005, 0.96, 0.85, 1.06, 1)
			_klotz("d", 0.15, 0.026, 0.03, 0, 0.022, -0.112)
			_klotz("d", 0.026, 0.12, 0.03, 0, -0.05, -0.116)
			_klotz("b", 0.016, 0.07, 0.03, 0, 0, -0.13)
			_busch(0.128, 0.215, -0.85, 2.75, 0.034, 0.06, 0)
		"athene":  # Helm in den Nacken geschoben
			_gesicht()
			_brocken("b", 0.125, 0, 0.07, 0.022, 0.98, 0.85, 1.05, 1)
			_flach("b", PackedVector2Array([Vector2(0.06, 0), Vector2(0.15, 0.035), Vector2(0.05, 0.06)]), 0.15, 0, 0.085, 0)
			_busch(0.125, 0.2, -0.3, 2.7, 0.03, 0.075, 0.02)
			_saeule("b", 0.06, 0.04, 0.2, 6, 0, -0.1, 0.1, 1.3, 0.7)
		"caesar":  # Lorbeerkranz
			_gesicht()
			_brocken("b", 0.117, 0, 0.045, 0.02, 0.94, 1, 1, 1)
			for i in 11:
				var a := TAU * i / 11.0
				if cos(a) >= -0.82:
					_raute(_ort(sin(a) * 0.115, 0.062, cos(a) * 0.125, 0.5, a, 0, Vector3(0.75, 1.25, 0.35)), "m", 0.03)
			for s: float in [-1.0, 1.0]:
				_raute(_ort(s * 0.05, 0.075, -0.115, -0.3, 0, s * -0.7, Vector3(0.6, 1.3, 0.4)), "m", 0.03)
		"medusa":  # Schlangenhaar
			_gesicht()
			_brocken("b", 0.112, 0, 0.04, 0.02, 0.95, 1.05, 1.02, 1)
			for i in 15:
				var a := (i / 14.0 - 0.5) * 4.5
				var y: float = [0.09, -0.02, -0.12][i % 3]
				var r: float = [0.15, 0.185, 0.165][i % 3]
				var z := 0.3 if i % 2 else -0.3
				var q := [Vector3(sin(a) * 0.07, 0.09, cos(a) * 0.06 + 0.01), Vector3(sin(a) * 0.135, 0.1 + maxf(0, y) * 0.6, cos(a) * 0.12),
					Vector3(sin(a + z * 0.6) * r, 0.03 + y * 0.7, cos(a + z * 0.6) * r * 0.9), Vector3(sin(a - z * 0.3) * (r + 0.01), y, cos(a - z * 0.3) * r),
					Vector3(sin(a + z * 0.4) * (r + 0.035), y + 0.035, cos(a + z * 0.4) * (r + 0.03))]
				var weg := PackedVector3Array()
				for k in 10:
					var u := k / 9.0 * 4.0
					var j := mini(int(u), 3)
					weg.append((q[j] as Vector3).cubic_interpolate(q[j + 1], q[j - 1] if j else q[0] * 2.0 - q[1], q[j + 2] if j < 3 else q[4] * 2.0 - q[3], u - j))
				_rohr(Transform3D.IDENTITY, "b", weg, 0.0165, 5)
				_raute(_ort(q[4].x, q[4].y, q[4].z, 0, a, 0, Vector3(0.8, 0.7, 1.4)), "x", 0.024)
		"minotaur":
			_brocken("a", 0.115, 0, 0.02, 0.01, 0.98, 1.05, 1.05, 1)
			_zylinder(_ort(0, -0.045, -0.12, -H - 0.15, 0, 0, Vector3(1.05, 1, 0.85)), "a", 0.052, 0.078, 0.13, 6)
			_klotz("b", 0.085, 0.05, 0.03, 0, -0.055, -0.182, 0.1)
			_ring(_ort(0, -0.083, -0.193), "m", 0.022, 0.0055, 4, 8)
			_klotz("a", 0.16, 0.03, 0.05, 0, 0.05, -0.085)
			for s: float in [-1.0, 1.0]:
				_klotz("d", 0.03, 0.016, 0.012, s * 0.05, 0.026, -0.108)
				_stab("b", Vector3(s * 0.07, 0.08, 0), Vector3(s * 0.165, 0.115, -0.01), 0.034, 0.027)
				_stab("b", Vector3(s * 0.16, 0.112, -0.01), Vector3(s * 0.215, 0.19, -0.03), 0.027, 0.018)
				_stab("x", Vector3(s * 0.214, 0.188, -0.03), Vector3(s * 0.212, 0.27, -0.06), 0.018, 0.002)
				_zylinder(_ort(s * 0.13, 0.03, 0.02, 0, 0, s * -1.75, Vector3(1, 1, 0.5)), "a", 0.0, 0.028, 0.09, 4)


func _lappen(n: int, ton: String, l: float, w: float, y: float) -> void:
	for i in n:
		var a := TAU * i / n
		_quader(_ort(sin(a) * 0.18 * breit, y - l / 2.0, cos(a) * 0.128) * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.14), Vector3.ZERO), ton if i % 2 else "x", w, l, 0.018)


func _huefte() -> void:
	_saeule("a", 0.155, 0.15, 0.16, 8, 0, 0, 0, breit, 0.74)
	if not frau:  # beim langen Kleid läge der Gürtel darunter
		_saeule("x", 0.162, 0.165, 0.045, 8, 0, 0.085, 0, breit, 0.76)
	if id == "hoplit":
		_lappen(12, "b", 0.2, 0.078, 0.07)
	elif id == "caesar":
		_lappen(10, "a", 0.1, 0.09, 0.07)
	elif id == "minotaur":
		for z: float in [-1.0, 1.0]:
			_klotz("x", 0.19, 0.3, 0.022, 0, -0.08, z * 0.125, z * 0.1)
	if kleid:
		_klotz("a", 0.13, 0.62 if kleid > 1 else 0.32, 0.2, 0, -0.36 if kleid > 1 else -0.2, 0)


func _schenkel() -> void:
	_stab("a", Vector3(0, 0.02, 0), Vector3(0, -0.42, 0), 0.092 * (0.9 if frau else (1.2 if id == "minotaur" else 1.0)), 0.062)
	if kleid:
		_saeule("a", 0.115, 0.15, 0.46 if kleid > 1 else 0.36, 7, 0, -0.22 if kleid > 1 else -0.17, 0, 0.95, 1.05)
	if kleid == 1:
		_saeule("x", 0.152, 0.155, 0.035, 7, 0, -0.345, 0, 0.95, 1.05)


func _wade() -> void:
	_brocken("a", 0.062, 0, 0, -0.008)
	_stab("a", Vector3.ZERO, Vector3(0, -0.38, 0), 0.06, 0.04)
	if kleid > 1:
		_saeule("a", 0.135, 0.15, 0.3, 7, 0, -0.15, 0, 0.95, 1.05)
		_saeule("x", 0.153, 0.156, 0.035, 7, 0, -0.29, 0, 0.95, 1.05)
	elif id == "minotaur":
		_saeule("b", 0.055, 0.075, 0.16, 6, 0, -0.3, 0)
	else:
		_stab("b", Vector3(0, -0.06, -0.008), Vector3(0, -0.33, -0.008), 0.066, 0.05)
		_klotz("b", 0.06, 0.07, 0.03, 0, 0, -0.058, -0.12)
	if id == "minotaur":
		_saeule("d", 0.062, 0.085, 0.09, 6, 0, -0.425, -0.02, 1, 1.25)
	else:
		_klotz("a", 0.09, 0.05, 0.22, 0, -0.43, -0.045)
		_klotz("b", 0.1, 0.022, 0.25, 0, -0.463, -0.045)
		_klotz("x", 0.094, 0.03, 0.05, 0, -0.415, -0.04)


# Arme laufen entlang +y: Oberarm 0,265, Unterarm 0,27 bis zur Handmitte, der Daumen liegt bei -z

func _dick() -> float:
	return 0.85 if frau else (1.15 if id == "minotaur" else 1.0)


func _oberarm() -> void:
	_stab("a", Vector3.ZERO, Vector3(0, 0.265, 0), 0.062 * _dick(), 0.05 * _dick())


func _unterarm() -> void:
	_armstumpf()
	_klotz("a", 0.062, 0.085, 0.075, 0, 0.27, 0)


## Unterarm ohne Hand, für die Faust am Griff
func _armstumpf() -> void:
	var k := _dick()
	_brocken("a", 0.054 * k, 0, 0, 0)
	_stab("a", Vector3.ZERO, Vector3(0, 0.27, 0), 0.05 * k, 0.036 * k)
	_stab("m" if id in ["medusa", "caesar"] else "b", Vector3(0, 0.108, 0), Vector3(0, 0.232, 0), 0.053 * k, 0.046 * k)


func _faust_rund() -> void:
	_faust(0.0425, 0.0165)


func _faust_flach() -> void:
	_faust(0.029, 0.024)


## Rechte Hand um einen Pistolengriff, in den Maßen der Waffe (Lauf nach -z, Ursprung oben am Griff).
## z = Mitte des Griffs in Handhöhe, tief = halbe Tiefe des Griffs. Der Zeigefinger liegt am Abzug.
func _faust(z: float, tief: float) -> void:
	var t := Transform3D(Basis(Vector3.RIGHT, -0.23), Vector3(0, -0.03, z))  # geneigt wie der Griff
	var teil := func(w: float, h: float, l: float, x: float, y: float, vor: float) -> void:
		_quader(t * Transform3D(Basis.IDENTITY, Vector3(x, y, -vor)), "a", w, h, l)
	teil.call(0.021, 0.07, tief * 2.0 + 0.012, 0.0255, 0.001, -0.002)  # Handfläche rechts
	teil.call(0.056, 0.062, 0.018, 0.008, 0.004, -tief - 0.006)  # Ballen hinten
	for i in 3:  # Finger vorn herum, die Spitzen liegen links
		var y := 0.0135 - i * 0.0215
		var kurz := i * 0.002
		teil.call(0.064 - kurz, 0.0195, 0.019, 0.003, y, tief + 0.0075 - kurz)
		teil.call(0.016, 0.019, tief + 0.012, -0.0235 + kurz * 0.5, y, tief * 0.5 + 0.004 - kurz)
	var ballen := Vector3(-0.016, 0.006, z + tief - 0.004)
	_stab("a", ballen, Vector3(-0.024, 0.007, z - tief * 0.5), 0.0125, 0.0105)  # Daumen
	_stab("a", Vector3(-0.024, 0.007, z - tief * 0.5), Vector3(-0.0225, 0.003, z - tief - 0.016), 0.0105, 0.008)
	var knoechel := Vector3(0.0275, -0.004, z - tief)
	var gelenk := Vector3(0.0215, -0.004, -0.032)
	_stab("a", knoechel + Vector3(0, -0.004, 0.012), knoechel, 0.0115, 0.0105)  # Zeigefinger
	_stab("a", knoechel, gelenk, 0.0105, 0.009)
	_stab("a", gelenk, Vector3(-0.006, -0.004, -0.0475), 0.0085, 0.007)


## Wo der Unterarm in die Faust übergeht, in den Maßen der Waffe
static func handgelenk(_faust_art: String) -> Vector3:
	return Vector3(0.016, -0.034, 0.066)


# Für die Siegerehrung

func _lorbeer() -> void:
	var r := 0.138 if id == "hoplit" else 0.126
	for i in 18:
		var a := TAU * i / 18.0
		_raute(_ort(sin(a) * r, 0.07 + (i % 2) * 0.012 + (0.03 if id == "hoplit" else 0.0), cos(a) * r * 1.05, 0.5, a + 0.5, 0, Vector3(0.62, 1.35, 0.32)), "g", 0.034)


## Hoher Schild, steht auf dem Boden
func _schild() -> void:
	_klotz("b", 0.26, 0.92, 0.04, 0, 0.48, 0)
	for s: float in [-1.0, 1.0]:
		_klotz("b", 0.14, 0.92, 0.04, s * 0.19, 0.48, 0.034, 0, -s * 0.5, 0)
	_klotz("x", 0.05, 0.88, 0.012, 0, 0.48, -0.025)
	_klotz("x", 0.26, 0.05, 0.012, 0, 0.48, -0.025)
	_brocken("m", 0.075, 0, 0.48, -0.035, 1, 1, 0.55)
	for y: float in [0.945, 0.02]:
		_klotz("m", 0.27, 0.03, 0.055, 0, y, 0)


func _helm() -> void:
	for i in 3:  # Halbkugel aus sieben Seiten
		var a := H * i / 3.0
		var b := H * (i + 1) / 3.0
		_saeule("m", 0.1 * cos(b), 0.1 * cos(a), 0.1 * (sin(b) - sin(a)), 7, 0, 0.05 * (sin(a) + sin(b)), 0)
	_klotz("d", 0.03, 0.06, 0.17, 0, 0.095, 0)
