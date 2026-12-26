class_name Statue
extends RefCounted
## Die fünf Statuen aus dem alten Browserspiel, Maß für Maß übernommen: wenige Flächen, harte Kanten, ein Farbakzent.
## Jedes Teil ist ein Netz mit Eckpunktfarben. Deckkraft 0 heißt: hier gilt die Spielerfarbe.

const TEILE := ["rumpf", "kopf", "huefte", "schenkel", "wade", "oberarm", "unterarm", "lorbeer", "schild", "helm"]
const H := PI / 2.0

static var _lager := {}
static var meissel := 0.45

var _w := Weich.new()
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
			if s._w._p.size() > 0 and not t in ["lorbeer", "schild", "helm"]:
				s._w.meissel(meissel, 3 if t in ["rumpf", "huefte", "kopf"] else 2)
			r[t] = s._netz()
		_lager[gestalt] = r
	return _lager[gestalt]


static func breite(gestalt: String) -> float:
	return 0.86 if gestalt in ["athene", "medusa"] else (1.12 if gestalt == "minotaur" else 1.0)


func _netz() -> ArrayMesh:
	return _w.netz() if _w._p.size() > 0 else ArrayMesh.new()


# Grundformen. Ecken gegen den Uhrzeiger von außen gesehen, Godot will es andersherum

func _dreieck(t: Transform3D, ton: String, a: Vector3, b: Vector3, c: Vector3) -> void:
	a = t * a
	b = t * b
	c = t * c
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-16:
		return
	_w.flaeche(ton, PackedVector3Array([a, b, c]), n.normalized())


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


# Körperteile. Weich geformt, aber mit ruhigen großen Flächen: Marmor, kein Mensch.

const V := Vector3.FORWARD


## Senkrechter Körper aus Ringen [Höhe, halbe Breite, halbe Tiefe, nach hinten]
func _leib(ton: String, ringe: Array, seiten := 18, kantig := 2.5, rund0 := 0.0, rund1 := 0.0, quer := 1.0) -> void:
	_w.schlauch(ton, ringe.map(func(r: Array) -> Array:
		return [Vector3(0, r[0], r[3] if r.size() > 3 else 0.0), Vector3(r[1] * quer, 0, 0), Vector3(0, 0, r[2]), kantig]), seiten, rund0, rund1)


## Lage einer Schärpe: zur höheren Schulter hin versetzt, weil der Körper dort breiter ist
func _schraeg(x: float, y: float, winkel: float) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, winkel), Vector3(x, y, 0))


func _rumpf() -> void:
	if frau:
		_leib("a", [[-0.04, 0.165, 0.112], [0.05, 0.14, 0.094], [0.13, 0.133, 0.09], [0.24, 0.165, 0.104], [0.34, 0.193, 0.114], [0.42, 0.194, 0.102], [0.47, 0.168, 0.085], [0.505, 0.09, 0.064], [0.53, 0.055, 0.053]], 20, 2.5, 0.0, 0.0, breit)
	else:
		_leib("a", [[-0.04, 0.148, 0.104], [0.05, 0.14, 0.097], [0.13, 0.143, 0.098], [0.23, 0.168, 0.11], [0.33, 0.193, 0.12], [0.41, 0.2, 0.116], [0.465, 0.175, 0.096], [0.505, 0.1, 0.072], [0.53, 0.062, 0.058]], 20, 2.7, 0.0, 0.0, breit)
	if frau:  # Oberteil aus Stoff
		_leib("b", [[-0.03, 0.172, 0.119], [0.05, 0.147, 0.101], [0.13, 0.14, 0.097], [0.23, 0.17, 0.112], [0.32, 0.199, 0.123], [0.4, 0.2, 0.112], [0.432, 0.186, 0.1]], 20, 2.5, 0.0, 0.0, breit)
		_w.kugel("b", Vector3(0, 0.345, -0.082), Vector3(0.122, 0.064, 0.058), 16, 2.7)
	_w.strang("a", Vector3(0, 0.48, 0.004), Vector3(0, 0.64, -0.004), [[0, 0.064, 0.062], [0.4, 0.054, 0.055], [1, 0.052, 0.055]], V, 12, 2.2)
	for s: float in [-1.0, 1.0]:
		if id == "medusa":  # Träger des Gewands mit Fibel
			_band("b", [Vector3(s * 0.1, 0.4, -0.108), Vector3(s * 0.112, 0.455, -0.086), Vector3(s * 0.12, 0.49, -0.03), Vector3(s * 0.118, 0.485, 0.035), Vector3(s * 0.105, 0.42, 0.102)], Vector3.RIGHT, 0.026, 0.007)
			_w.kugel("m", Vector3(s * 0.119, 0.492, -0.022), Vector3(0.014, 0.012, 0.014), 10)
		elif not frau and id != "hoplit":
			_w.kugel("a", Vector3(s * 0.078 * breit, 0.375, -0.064), Vector3(0.094 * breit, 0.066, 0.06), 16, 3.2)
		# Schulter: geht weich in den Oberarm über
		var k := 0.86 if frau else (1.08 if id == "minotaur" else 1.0)
		_w.kugel("a", Vector3(s * 0.206 * breit, 0.438, 0), Vector3(0.063, 0.068, 0.068) * k, 14, 2.4, -1.0, Basis(Vector3.BACK, s * 0.5))
		_w.strang("a", Vector3(0, 0.515, 0.012), Vector3(s * 0.2 * breit, 0.452, 0.004), [[0, 0.03, 0.05], [0.5, 0.036, 0.056], [1, 0.05 * k, 0.056 * k]], V, 12, 2.3)
	match id:
		"hoplit":  # Muskelpanzer mit farbigen Schulterklappen, Rundschild auf dem Rücken
			_leib("b", [[0.035, 0.16, 0.114], [0.06, 0.153, 0.108], [0.13, 0.152, 0.106], [0.23, 0.177, 0.118], [0.33, 0.2, 0.128], [0.41, 0.203, 0.123], [0.46, 0.176, 0.103], [0.485, 0.13, 0.086]], 20, 2.7)
			for s: float in [-1.0, 1.0]:
				_w.kugel("b", Vector3(s * 0.08, 0.37, -0.09), Vector3(0.086, 0.064, 0.052), 14, 3.0)
				_w.kugel("b", Vector3(s * 0.215, 0.446, 0), Vector3(0.078, 0.058, 0.082), 14, 2.5, -0.35, Basis(Vector3.BACK, s * -0.35))
				var klappe := []
				for q: Array in [[0.36, -0.137], [0.43, -0.13], [0.478, -0.095], [0.503, -0.04], [0.503, 0.03], [0.475, 0.09], [0.42, 0.122]]:
					klappe.append(Vector3(s * 0.115, q[0], q[1]))
				_band("x", klappe, Vector3.RIGHT, 0.03, 0.009)
			_w.kugel("m", Vector3(0, 0.44, -0.122), Vector3(0.03, 0.03, 0.013), 12)
			_w.reif("m", _ort(0, 0.044, 0), 0.163, 0.117, 0.013, 0.007)
			_scheibe("b", 0.232, 0.142, 0.024)
			_scheibe("x", 0.196, 0.156, 0.02)
			_scheibe("m", 0.075, 0.172, 0.022)
		"athene":  # Ägis über den Schultern, Gürtel
			_leib("x", [[0.395, 0.232, 0.155], [0.405, 0.236, 0.158], [0.45, 0.205, 0.128], [0.492, 0.125, 0.09], [0.515, 0.075, 0.068]], 20, 2.4, 0.0, 0.0, breit)
			_w.kugel("m", Vector3(0, 0.425, -0.147), Vector3(0.036, 0.036, 0.016))
			_w.reif("x", _ort(0, 0.1, 0), 0.146 * breit, 0.102, 0.016, 0.007)
		"caesar":  # Schärpe über der Schulter, ein Zipfel fällt über den Rücken
			_w.reif("x", _schraeg(-0.02, 0.29, -0.8), 0.242, 0.15, 0.062, 0.016, 26)
			var tuch := []
			for q: Array in [[0.485, 0.05, 0.05], [0.44, 0.115, 0.056], [0.3, 0.152, 0.066], [0.12, 0.158, 0.08], [-0.06, 0.182, 0.095]]:
				tuch.append([Vector3(-0.118, q[0], q[1]), Vector3(q[2], 0, 0), Vector3(0, 0, 0.017), 2.4, 9, 0.12])
			_w.schlauch("x", tuch, 36)
		"medusa":
			_w.reif("x", _schraeg(0.02, 0.28, 0.78), 0.208, 0.143, 0.034, 0.011, 26)
			_w.reif("x", _ort(0, 0.1, 0), 0.146 * breit, 0.102, 0.016, 0.007)
		"minotaur":  # Nackenfell, Gurt
			_w.kugel("b", Vector3(0, 0.5, 0.05), Vector3(0.165, 0.105, 0.115), 14, 2.3)
			_w.reif("x", _schraeg(-0.022, 0.29, -0.78), 0.25, 0.142, 0.036, 0.012, 26)


## Runde Scheibe am Rücken, etwa der Schild: Halbmesser, Mitte hinten, halbe Dicke
func _scheibe(ton: String, r: float, z: float, dick: float) -> void:
	_w.schlauch(ton, [[Vector3(0, 0.29, z - dick), Vector3(r * 0.97, 0, 0), Vector3(0, r * 0.97, 0), 2.0], [Vector3(0, 0.29, z), Vector3(r, 0, 0), Vector3(0, r, 0), 2.0],
		[Vector3(0, 0.29, z + dick * 0.6), Vector3(r * 0.93, 0, 0), Vector3(0, r * 0.93, 0), 2.0], [Vector3(0, 0.29, z + dick), Vector3(r * 0.6, 0, 0), Vector3(0, r * 0.6, 0), 2.0]], 24)


## Stoffbahn entlang der Punkte
func _band(ton: String, punkte: Array, quer: Vector3, halb: float, dick: float) -> void:
	var ringe := []
	for i in punkte.size():
		var t: Vector3 = (punkte[mini(i + 1, punkte.size() - 1)] - punkte[maxi(i - 1, 0)]).normalized()
		ringe.append([punkte[i], quer * halb, t.cross(quer) * dick, 3.5])
	_w.schlauch(ton, ringe, 8)


## Leere Augen und ruhige Züge
func _gesicht() -> void:
	_leib("a", [[-0.112, 0.028, 0.03, -0.05], [-0.092, 0.048, 0.056, -0.03], [-0.055, 0.066, 0.083, -0.012], [-0.01, 0.077, 0.098, -0.003], [0.04, 0.082, 0.104, 0.002], [0.085, 0.074, 0.095, 0.008], [0.118, 0.046, 0.062, 0.012]], 18, 2.3, 0.006, 0.014)
	_w.glied("a", [Vector3(0, 0.04, -0.094), Vector3(0, 0.0, -0.108), Vector3(0, -0.024, -0.112)], [0.009, 0.0105, 0.0135], Vector3.RIGHT, 10, 1.1)
	_w.glied("a", [Vector3(-0.058, 0.026, -0.076), Vector3(0, 0.038, -0.1), Vector3(0.058, 0.026, -0.076)], [0.008, 0.0115, 0.008], Vector3.UP, 8, 1.1)
	_w.kugel("s", Vector3(0, -0.055, -0.0895), Vector3(0.021, 0.0052, 0.008), 10)
	for s: float in [-1.0, 1.0]:
		var dreh := Basis(Vector3.UP, s * -0.38)
		_w.kugel("s", Vector3(s * 0.034, 0.012, -0.0925), Vector3(0.0195, 0.0095, 0.008), 10, 2.0, -1.0, dreh)
		_w.kugel("a", Vector3(s * 0.034, 0.0115, -0.0955), Vector3(0.0135, 0.0065, 0.007), 10, 2.0, -1.0, dreh)
		_w.kugel("a", Vector3(s * 0.081, -0.002, 0.008), Vector3(0.008, 0.022, 0.014), 8)


## Helmbusch als Bogen über dem Kopf, a: Winkel von vorn nach hinten
func _busch(r: float, a0: float, a1: float, hoch: float, halb: float, y: float, z: float) -> void:
	for lage: Array in [["m", r - hoch * 0.2, 0.012, halb * 0.62], ["x", r + hoch, hoch, halb]]:
		var ringe := []
		var n := 15
		for i in n:
			var u := i / float(n - 1)
			var w := lerpf(a0, a1, u)
			var d := Vector3(0, sin(w), -cos(w))
			var h: float = lage[2] * (1.0 - 0.45 * pow(absf(u * 2.0 - 1.0), 3.0)) * (1.0 if i % 2 else 0.95)
			ringe.append([Vector3(0, y, z) + d * (lage[1] - lage[2] + h), d * h, Vector3(lage[3], 0, 0), 2.8])
		_w.schlauch(lage[0], ringe, 10, 0.004, 0.012)


func _kopf() -> void:
	match id:
		"hoplit":  # Korinthischer Helm mit Busch
			_leib("b", [[-0.134, 0.09, 0.106, 0.002], [-0.118, 0.081, 0.102, 0.0], [-0.075, 0.083, 0.108, 0.0], [-0.02, 0.09, 0.114, 0.002], [0.035, 0.099, 0.12, 0.006], [0.08, 0.094, 0.115, 0.01], [0.12, 0.071, 0.09, 0.012], [0.142, 0.04, 0.054, 0.012]], 22, 2.35, 0.0, 0.01)
			for s: float in [-1.0, 1.0]:
				_w.kugel("d", Vector3(s * 0.042, 0.002, -0.1015), Vector3(0.03, 0.0155, 0.012), 12, 2.4, -1.0, Basis(Vector3.UP, s * -0.42) * Basis(Vector3.BACK, s * 0.12))
			_w.kugel("d", Vector3(0, -0.082, -0.0985), Vector3(0.012, 0.058, 0.0115), 10, 5.0)
			_w.glied("b", [Vector3(0, 0.06, -0.112), Vector3(0, 0.0, -0.119), Vector3(0, -0.044, -0.121)], [0.012, 0.0095, 0.007], Vector3.RIGHT, 8, 0.9, 3.2)
			_busch(0.128, 0.22, 3.2, 0.058, 0.025, 0.03, 0.006)
		"athene":  # Helm in den Nacken geschoben
			_gesicht()
			_w.kugel("b", Vector3(0, 0.055, 0.022), Vector3(0.095, 0.1, 0.118), 18, 2.2, -0.25)
			_w.schlauch("b", [[Vector3(0, 0.082, -0.07), Vector3(0.074, 0, 0), Vector3(0, 0.026, 0), 2.6], [Vector3(0, 0.1, -0.115), Vector3(0.056, 0, 0), Vector3(0, 0.016, 0), 2.6], [Vector3(0, 0.114, -0.15), Vector3(0.026, 0, 0), Vector3(0, 0.008, 0), 2.6]], 14, 0.0, 0.008)
			_w.strang("s", Vector3(0, 0.02, 0.085), Vector3(0, -0.16, 0.085), [[0, 0.07, 0.04], [0.4, 0.064, 0.038], [0.8, 0.045, 0.028], [1, 0.03, 0.02]], V, 14, 2.4, 0.01, 0.015)
			_busch(0.11, 0.55, 3.25, 0.054, 0.023, 0.052, 0.022)
		"caesar":  # Lorbeerkranz über kurzem Haar
			_gesicht()
			_w.kugel("s", Vector3(0, 0.046, 0.018), Vector3(0.093, 0.099, 0.112), 18, 2.3, -0.35)
			for i in 7:  # Stirnlocken
				var a := (i - 3) * 0.27
				_w.kugel("s", Vector3(sin(a) * 0.082, 0.073, -cos(a) * 0.091 + 0.004), Vector3(0.016, 0.018, 0.014), 8)
			for s: float in [-1.0, 1.0]:
				for i in 7:
					var a := 0.2 + i * 0.36
					var o := Vector3(s * sin(a) * 0.098, 0.072 - i * 0.003, -cos(a) * 0.112 + 0.012)
					var hin := Vector3(s * -cos(a), 0.42, -sin(a)).normalized()
					var raus := Vector3(s * sin(a), 0.25, -cos(a)).normalized()
					_blatt("m", o + raus * 0.008, hin, raus, 0.056, 0.0155)
		"medusa":  # Schlangenhaar
			_gesicht()
			_w.kugel("s", Vector3(0, 0.05, 0.012), Vector3(0.092, 0.092, 0.112), 18, 2.2, -0.1)
			_w.kugel("s", Vector3(0, 0.0, 0.04), Vector3(0.089, 0.12, 0.084), 14, 2.2)
			for i in 15:
				var a := (i / 14.0 - 0.5) * 4.5
				var y: float = [0.09, -0.02, -0.12][i % 3]
				var r: float = [0.15, 0.185, 0.165][i % 3]
				var z := 0.3 if i % 2 else -0.3
				var q := [Vector3(sin(a) * 0.06, 0.09, cos(a) * 0.06 + 0.01), Vector3(sin(a) * 0.125, 0.105 + maxf(0, y) * 0.6, cos(a) * 0.115),
					Vector3(sin(a + z * 0.6) * r, 0.03 + y * 0.7, cos(a + z * 0.6) * r * 0.9), Vector3(sin(a - z * 0.3) * (r + 0.01), y, cos(a - z * 0.3) * r),
					Vector3(sin(a + z * 0.4) * (r + 0.035), y + 0.035, cos(a + z * 0.4) * (r + 0.03))]
				var quer := Vector3(cos(a), 0.2, -sin(a)).normalized()
				_w.glied("b", q, [0.019, 0.0185, 0.017, 0.015, 0.012], quer, 7, 1.0, 2.0)
				var hin: Vector3 = (q[4] - q[3]).normalized()
				_w.glied("x", [q[4] - hin * 0.006, q[4] + hin * 0.013, q[4] + hin * 0.028], [0.0155, 0.021, 0.011], quer, 7, 0.75, 2.2)
		"minotaur":
			_w.kugel("a", Vector3(0, 0.02, 0.012), Vector3(0.108, 0.112, 0.112), 16, 2.3)
			_w.schlauch("a", [[Vector3(0, 0.005, -0.05), Vector3(0.082, 0, 0), Vector3(0, 0.078, 0.01), 2.5], [Vector3(0, -0.018, -0.105), Vector3(0.064, 0, 0), Vector3(0, 0.058, 0.012), 2.6], [Vector3(0, -0.042, -0.15), Vector3(0.05, 0, 0), Vector3(0, 0.043, 0.012), 2.6]], 16)
			_w.schlauch("b", [[Vector3(0, -0.04, -0.145), Vector3(0.052, 0, 0), Vector3(0, 0.044, 0.012), 2.7], [Vector3(0, -0.05, -0.178), Vector3(0.053, 0, 0), Vector3(0, 0.041, 0.01), 2.7]], 16, 0.0, 0.018)
			_ring(_ort(0, -0.083, -0.193), "m", 0.022, 0.0055, 6, 14)
			_w.kugel("b", Vector3(0, 0.115, -0.03), Vector3(0.05, 0.035, 0.055), 12)  # Schopf
			for s: float in [-1.0, 1.0]:
				_w.kugel("d", Vector3(s * 0.021, -0.043, -0.192), Vector3(0.0085, 0.0075, 0.006), 8)
				_w.glied("a", [Vector3(s * 0.018, 0.05, -0.096), Vector3(s * 0.055, 0.064, -0.09), Vector3(s * 0.093, 0.062, -0.055)], [0.012, 0.0165, 0.011], Vector3.UP, 8)
				_w.kugel("d", Vector3(s * 0.058, 0.036, -0.092), Vector3(0.0165, 0.0085, 0.01), 10, 2.2, -1.0, Basis(Vector3.UP, s * -0.7) * Basis(Vector3.BACK, s * 0.25))
				_w.glied("b", [Vector3(s * 0.065, 0.085, 0.0), Vector3(s * 0.15, 0.108, -0.005), Vector3(s * 0.208, 0.155, -0.024), Vector3(s * 0.216, 0.2, -0.038)], [0.034, 0.0315, 0.0235, 0.0185], V, 12, 1.0, 2.0)
				_w.strang("x", Vector3(s * 0.2155, 0.194, -0.036), Vector3(s * 0.205, 0.278, -0.064), [[0, 0.0195, 0.0195], [0.5, 0.0125, 0.0125], [1, 0.003, 0.003]], V, 12, 2.0, 0.0, 0.002)
				_w.schlauch("a", [[Vector3(s * 0.09, 0.035, 0.02), Vector3(0, 0.02, 0), Vector3(0, 0, 0.011), 2.2], [Vector3(s * 0.135, 0.028, 0.024), Vector3(0, 0.027, 0), Vector3(0, 0, 0.011), 2.2], [Vector3(s * 0.18, 0.01, 0.03), Vector3(0, 0.008, 0), Vector3(0, 0, 0.005), 2.2]], 10, 0.0, 0.005)


## Schmales Blatt mit Knick in der Mitte, liegt flach an
func _blatt(ton: String, o: Vector3, hin: Vector3, raus: Vector3, lang: float, halb: float) -> void:
	var quer := hin.cross(raus).normalized()
	_w.schlauch(ton, [[o, quer * halb * 0.3, raus * 0.002, 2.0], [o + hin * lang * 0.4 + raus * 0.003, quer * halb, raus * 0.0042, 2.0], [o + hin * lang * 0.75 + raus * 0.003, quer * halb * 0.62, raus * 0.003, 2.0], [o + hin * lang, quer * halb * 0.06, raus * 0.001, 2.0]], 6)


## Lederstreifen rund um die Hüfte, unten leicht nach außen
func _lappen(n: int, ton: String, l: float, w: float, y: float) -> void:
	for i in n:
		var a := TAU * i / n
		var raus := Vector3(sin(a), 0, cos(a))
		var quer := Vector3(cos(a), 0, -sin(a))
		var o := Vector3(raus.x * 0.168 * breit, y, raus.z * 0.124)
		_w.schlauch(ton if i % 2 else "x", [[o, quer * w * 0.44, raus * 0.009, 4.0], [o + raus * 0.02 - Vector3(0, l * 0.5, 0), quer * w * 0.5, raus * 0.009, 4.0], [o + raus * 0.034 - Vector3(0, l, 0), quer * w * 0.5, raus * 0.008, 4.0]], 8, 0.0, 0.01)


func _huefte() -> void:
	_leib("a", [[-0.09, 0.13, 0.1], [-0.05, 0.158, 0.116], [0.02, 0.16, 0.116], [0.085, 0.146, 0.102]], 18, 2.5, 0.02, 0.0, breit)
	if not frau:
		_w.reif("x", _ort(0, 0.082, 0), 0.153 * breit, 0.109, 0.022, 0.012)
		_w.kugel("m", Vector3(0, 0.082, -0.119), Vector3(0.022, 0.022, 0.01), 12)
	match id:
		"hoplit":
			_lappen(12, "b", 0.21, 0.088, 0.07)
		"caesar":
			_rock(0.075, -0.19, 0.142, 0.205)
		"minotaur":  # Lendenschurz
			for z: float in [-1.0, 1.0]:
				_band("x", [Vector3(0, 0.08, z * 0.113), Vector3(0, -0.02, z * 0.134), Vector3(0, -0.13, z * 0.146), Vector3(0, -0.24, z * 0.148)], Vector3.RIGHT, 0.09, 0.01)
		_:
			_rock(0.085, -0.22, 0.146, 0.24)
	if kleid:  # füllt die Mitte zwischen den Beinen
		var tief := -0.6 if kleid > 1 else -0.3
		_leib("a", [[-0.04, 0.09, 0.1], [tief * 0.6, 0.075, 0.095], [tief, 0.06, 0.09]], 12, 3.0)


## Oberer Teil des Gewands mit Falten
func _rock(y0: float, y1: float, r0: float, r1: float) -> void:
	var ringe := []
	for i in 5:
		var u := i / 4.0
		var r := lerpf(r0, r1, sin(u * PI / 2.0))
		ringe.append([Vector3(0, lerpf(y0, y1, u), 0), Vector3(r * breit, 0, 0), Vector3(0, 0, r * 0.77), 2.3, 13, 0.055 * u])
	_w.schlauch("a", ringe, 44)


## Stoff um ein Bein, unten mit farbigem Saum
func _hosenrock(y0: float, y1: float, r0: float, r1: float, saum: bool) -> void:
	var ringe := []
	for i in 5:
		var u := i / 4.0
		var r := lerpf(r0, r1, u)
		ringe.append([Vector3(0, lerpf(y0, y1, u), 0), Vector3(r * 0.95, 0, 0), Vector3(0, 0, r * 1.05), 2.3, 8, lerpf(0.02, 0.085, u)])
	_w.schlauch("a", ringe, 32, 0.02)
	if saum:
		var s := []
		for q: Array in [[-0.004, 0.97], [0.0, 1.025], [0.034, 1.02], [0.038, 0.97]]:
			s.append([Vector3(0, y1 + q[0], 0), Vector3(r1 * 0.95 * q[1], 0, 0), Vector3(0, 0, r1 * 1.05 * q[1]), 2.3, 8, 0.085])
		_w.schlauch("x", s, 32)


func _schenkel() -> void:
	var k := 0.9 if frau else (1.16 if id == "minotaur" else 1.0)
	_w.strang("a", Vector3(0, 0.03, 0), Vector3(0, -0.44, 0), [[0, 0.08 * k, 0.088 * k], [0.18, 0.09 * k, 0.098 * k], [0.45, 0.082 * k, 0.09 * k], [0.75, 0.064 * k, 0.071 * k], [0.93, 0.055, 0.06], [1, 0.054, 0.057]], V, 14, 2.4, 0.03, 0.02)
	if kleid > 1:
		_hosenrock(-0.03, -0.47, 0.098, 0.15, false)
	elif kleid:
		_hosenrock(-0.03, -0.345, 0.1, 0.146, true)


func _wade() -> void:
	_w.kugel("a", Vector3(0, 0, -0.006), Vector3(0.056, 0.058, 0.06), 12, 2.3)
	_w.strang("a", Vector3.ZERO, Vector3(0, -0.41, 0), [[0, 0.05, 0.053], [0.14, 0.052, 0.056, -0.006], [0.32, 0.056, 0.061, -0.013], [0.6, 0.044, 0.048, -0.007], [0.86, 0.031, 0.035], [1, 0.032, 0.037]], V, 14, 2.3, 0.0, 0.01)
	if kleid > 1:
		_hosenrock(0.02, -0.3, 0.118, 0.142, true)
	elif id == "minotaur":  # Fell über den Hufen
		_leib("b", [[-0.2, 0.05, 0.055], [-0.29, 0.066, 0.07], [-0.36, 0.08, 0.084], [-0.385, 0.076, 0.08]], 14, 2.3)
		_leib("d", [[-0.375, 0.06, 0.068, -0.004], [-0.42, 0.07, 0.085, -0.014], [-0.472, 0.078, 0.1, -0.024]], 14, 2.5)
		return
	elif id == "hoplit":  # Beinschiene mit Knieplatte
		_w.strang("b", Vector3(0, 0.035, -0.004), Vector3(0, -0.36, -0.004), [[0, 0.04, 0.05, 0.012], [0.09, 0.062, 0.069, 0.004], [0.2, 0.06, 0.066, -0.004], [0.42, 0.064, 0.07, -0.013], [0.68, 0.052, 0.057, -0.009], [1, 0.039, 0.044]], V, 14, 2.5)
		_w.reif("x", _ort(0, -0.045, 0.002), 0.063, 0.069, 0.009, 0.005, 14)
		_w.reif("m", _ort(0, -0.352, -0.003), 0.041, 0.045, 0.009, 0.005, 14)
	else:
		for y: float in [-0.2, -0.28]:  # Sandalenriemen
			_w.reif("x", _ort(0, y, 0.006), 0.053 + (y + 0.2) * 0.12, 0.057 + (y + 0.2) * 0.12, 0.008, 0.004, 14)
	_fuss()


func _fuss() -> void:
	var ringe := []
	for q: Array in [[0.058, 0.026, 0.024, -0.432], [0.03, 0.035, 0.036, -0.422], [-0.02, 0.039, 0.04, -0.42], [-0.07, 0.044, 0.027, -0.432], [-0.115, 0.046, 0.019, -0.44], [-0.145, 0.039, 0.0135, -0.444]]:
		ringe.append([Vector3(0, q[3], q[0]), Vector3(q[1], 0, 0), Vector3(0, q[2], 0), 2.5])
	_w.schlauch("a", ringe, 14, 0.012, 0.012)
	var sohle := []
	for q: Array in [[-0.45, 0.94], [-0.455, 1.0], [-0.468, 1.0], [-0.474, 0.95]]:
		sohle.append([Vector3(0, q[0], -0.046), Vector3(0.052 * q[1], 0, 0), Vector3(0, 0, 0.126 * q[1]), 2.8])
	_w.schlauch("b", sohle, 16)
	_w.reif("x", _ort(0, -0.436, -0.07, H), 0.047, 0.031, 0.012, 0.005, 14)
	_w.reif("x", _ort(0, -0.392, 0.002), 0.036, 0.041, 0.009, 0.005, 14)


# Arme laufen entlang +y: Oberarm 0,265, Unterarm 0,27 bis zum Handgelenk, der Daumen liegt bei -z. Die Hände baut haende.gd

func _dick() -> float:
	return 0.87 if frau else (1.12 if id == "minotaur" else 1.0)


func _oberarm() -> void:
	var k := _dick()
	if Haende.art == "ohne":  # wie bei der Venus von Milo
		_w.strang("a", Vector3.ZERO, Vector3(0, 0.12, 0), [[0.0, 0.056 * k, 0.06 * k], [0.5, 0.057 * k, 0.062 * k], [1.0, 0.053 * k, 0.059 * k]], Vector3.FORWARD, 12, 2.4, 0.04, -1.0)
		_w.bruch(0.12, 0.053 * k, 0.059 * k, 0.035)
		return
	_w.strang("a", Vector3.ZERO, Vector3(0, 0.265, 0), [[0.0, 0.056 * k, 0.06 * k], [0.25, 0.057 * k, 0.062 * k], [0.55, 0.05 * k, 0.057 * k], [0.85, 0.043 * k, 0.047 * k], [1.0, 0.043 * k, 0.045 * k]], Vector3.FORWARD, 12, 2.4, 0.04, 0.03)


## Unterarm mit Armschiene in der Spielerfarbe
func _unterarm() -> void:
	var k := _dick()
	if Haende.art == "ohne":
		return
	var ab := Haende.art == "bruch"
	_w.strang("a", Vector3.ZERO, Vector3(0, 0.27, 0), [[0.0, 0.043 * k, 0.045 * k], [0.2, 0.046 * k, 0.05 * k], [0.45, 0.042 * k, 0.046 * k], [0.8, 0.028 * k, 0.034 * k], [0.94, 0.0245 if ab else 0.0225, 0.031 if ab else 0.029], [1.0, 0.0245 if ab else 0.021, 0.031 if ab else 0.0275]], Vector3.FORWARD, 14, 2.3, 0.03, -1.0 if ab else 0.014)
	if ab:
		_w.bruch(0.27, 0.0245, 0.031, 0.022)
	var schiene := [[0.0, 0.0455 * k, 0.0505 * k], [0.45, 0.0415 * k, 0.0465 * k], [1.0, 0.0315 * k, 0.037 * k]]
	_w.strang("x", Vector3(0, 0.1, 0), Vector3(0, 0.222, 0), schiene, Vector3.FORWARD, 14, 2.6)
	for q: Array in [[0.094, 0.109, 0.0485], [0.214, 0.228, 0.0345]]:  # heller Rand oben und unten
		_w.strang("m", Vector3(0, q[0], 0), Vector3(0, q[1], 0), [[0.0, q[2] * k - 0.002, q[2] * k + 0.003], [0.3, q[2] * k, q[2] * k + 0.005], [0.7, q[2] * k, q[2] * k + 0.005], [1.0, q[2] * k - 0.002, q[2] * k + 0.003]], Vector3.FORWARD, 14, 2.6)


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
