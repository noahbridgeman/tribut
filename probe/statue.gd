extends RefCounted
## Stark vereinfachte Statuen. Jeder Körperteil ist eine durchgehende Form mit wenigen Ringen, Gelenke und Größe wie bei Figur.
## stufe 1: kantig behauen, 2: glatt, 3: Spielfigur. Deckkraft 0 in der Farbe heißt: hier gilt die Spielerfarbe.

const Form := preload("res://probe/form.gd")
const STEIN := Color("efe8dc")
const HELL := Color("fbf6ec")
const TIEF := Color("cfc3b8")
const GOLD := Color("e2a83e")
const DUNKEL := Color("3a3342")
const SPIELER := Color(0.95, 0.95, 0.95, 0.0)

static var _lager := {}

var f := Form.new()
var st: int
var n: int


## Netze einer Gestalt: rumpf, kopf, huefte, schenkel, wade, oberarm, unterarm
static func netze(gestalt: String, stufe: int) -> Dictionary:
	var k := "%s%d" % [gestalt, stufe]
	if not _lager.has(k):
		var r := {}
		for teil: String in ["rumpf", "kopf", "huefte", "schenkel", "wade", "oberarm", "unterarm"]:
			var s := new()
			s.st = stufe
			s.n = [0, 10, 8, 6][stufe]
			s.call("_" + teil, gestalt)
			r[teil] = s.f.netze()["x"]
		_lager[k] = r
	return _lager[k]


## Tauscht die Netze einer fertigen Figur (fein = false) aus
static func ersetze(figur: Node, gestalt: String, stufe: int, endung := "_klein") -> void:
	var alt: Resource = load("res://grafik/figuren/%s.res" % gestalt)
	var neu := netze(gestalt, stufe)
	for m: MeshInstance3D in figur.find_children("*", "MeshInstance3D", true, false):
		for teil: String in neu:
			if m.mesh == alt.get_meta(teil + endung):
				m.mesh = neu[teil]
				m.set_meta("statue", true)
				break


## Block mit n Seiten von Höhe a[0] bis b[0]. a und b: [Höhe, halbe Breite, halbe Tiefe, x, z]
func _block(a: Array, b: Array, farbe: Color, seiten := 0, fase := 0.012) -> void:
	seiten = seiten if seiten else n
	var ring := func(q: Array) -> PackedVector3Array:
		var r := PackedVector3Array()
		var g := 1.0 / cos(PI / seiten)
		for i in seiten:
			var w := TAU * (i + 0.5) / seiten - PI * 0.5
			r.append(Vector3(cos(w) * q[1] * g + (q[3] if q.size() > 3 else 0.0), q[0], sin(w) * q[2] * g + (q[4] if q.size() > 4 else 0.0)))
		return r
	var u: PackedVector3Array = ring.call(a)
	var o: PackedVector3Array = ring.call(b)
	var fl := [u, o]
	for i in seiten:
		var k := (i + 1) % seiten
		fl.append(PackedVector3Array([u[i], u[k], o[k], o[i]]))
	f.koerper("x", fl, fase, farbe, farbe, 0.015)


func _kasten(a: Vector3, b: Vector3, farbe: Color, fase := 0.008) -> void:
	f.koerper("x", Form._quader(a, b), fase, farbe, farbe, 0.0)


func _frau(g: String) -> bool:
	return g in ["medusa", "athene"]


# Ringe: [Höhe, halbe Breite, halbe Tiefe, Versatz nach hinten], von unten nach oben. Winkel 0 ist vorn (-z)

func _ring(r: Array, y: float) -> Array:
	y = clampf(y, r[0][0], r[-1][0])
	var i := 0
	while i < r.size() - 2 and y > r[i + 1][0]:
		i += 1
	var a: Array = r[i]
	var b: Array = r[i + 1]
	var u: float = (y - a[0]) / maxf(b[0] - a[0], 0.0001)
	if st == 1:
		return [lerpf(a[1], b[1], u), lerpf(a[2], b[2], u), lerpf(a[3], b[3], u)]
	var v: Array = r[maxi(i - 1, 0)]
	var n_: Array = r[mini(i + 2, r.size() - 1)]
	var w := []
	for k in [1, 2, 3]:
		w.append(cubic_interpolate_in_time(a[k], b[k], v[k], n_[k], u, b[0] - a[0], v[0] - a[0], n_[0] - a[0]))
	return w


func _auf(r: Array, w: float, y: float, weg := 0.0) -> Vector3:
	var q := _ring(r, y)
	var b: Vector3 = Vector3(sin(w) * (q[0] + weg), y, -cos(w) * (q[1] + weg) + q[2])
	return beule.call(b) if beule.is_valid() else b


var beule := Callable()


func _normale(r: Array, w: float, y: float) -> Vector3:
	var a := _auf(r, w + 0.05, y) - _auf(r, w - 0.05, y)
	var y0 := maxf(y - 0.008, r[0][0])
	var y1 := minf(y + 0.008, r[-1][0])
	var b := _auf(r, w, y1) - _auf(r, w, y0)
	var m := a.cross(b).normalized()
	return m if m.dot(Vector3(sin(w), 0, -cos(w))) > -0.3 else -m


## farbe: Color oder func(Seite) -> Color
func _mantel(r: Array, farbe: Variant, seiten := 0, weg := 0.0, glatt := true) -> void:
	glatt = glatt and st > 1
	seiten = seiten if seiten else (9 if st == 1 else 18)
	var ys := []
	for i in r.size() - 1:
		var teile := 1 if st == 1 else 3
		for k in teile:
			ys.append(lerpf(r[i][0], r[i + 1][0], float(k) / teile))
	ys.append(r[-1][0])
	for i in ys.size() - 1:
		for k in seiten:
			var w0 := TAU * (k - 0.5) / seiten
			var w1 := TAU * (k + 0.5) / seiten
			var c: Color = farbe if farbe is Color else farbe.call(k)
			var p := [_auf(r, w0, ys[i], weg), _auf(r, w1, ys[i], weg), _auf(r, w1, ys[i + 1], weg), _auf(r, w0, ys[i + 1], weg)]
			if glatt:
				var m := [_normale(r, w0, ys[i]), _normale(r, w1, ys[i]), _normale(r, w1, ys[i + 1]), _normale(r, w0, ys[i + 1])]
				f.tri("x", p[0], p[1], p[2], m[0], m[1], m[2], c, c, c)
				f.tri("x", p[0], p[2], p[3], m[0], m[2], m[3], c, c, c)
			else:
				var aussen := Vector3(sin((w0 + w1) * 0.5), 0, -cos((w0 + w1) * 0.5))
				for e: Array in [[0, 1, 2], [0, 2, 3]]:
					var m: Vector3 = (p[e[1]] - p[e[0]]).cross(p[e[2]] - p[e[0]]).normalized()
					if m.dot(aussen) < 0:
						m = -m
					if m.length() > 0.5:
						f.tri("x", p[e[0]], p[e[1]], p[e[2]], m, m, m, c, c, c)
	for ende in 2:
		var y: float = ys[-1] if ende else ys[0]
		var p := PackedVector3Array()
		for k in seiten:
			p.append(_auf(r, TAU * (k - 0.5) / seiten, y, weg))
		var c: Color = farbe if farbe is Color else farbe.call(0)
		f.platt("x", p, Vector3.UP if ende else Vector3.DOWN, c if ende else c.darkened(0.15))


## Fläche, die auf einem Mantel liegt. ecken: vier Punkte (Winkel, Höhe) reihum
func _auflage(r: Array, ecken: Array, farbe: Color, weg := 0.004, teile := 5) -> void:
	var p := func(u: float, v: float) -> Vector2: return (ecken[0] as Vector2).lerp(ecken[1], u).lerp((ecken[3] as Vector2).lerp(ecken[2], u), v)
	for i in teile:
		for k in teile:
			var q := []
			var m := []
			for e: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var x: Vector2 = p.call(float(e[0]) / teile, float(e[1]) / teile)
				q.append(_auf(r, x.x, x.y, weg))
				m.append(_normale(r, x.x, x.y))
			f.tri("x", q[0], q[1], q[2], m[0], m[1], m[2], farbe, farbe, farbe)
			f.tri("x", q[0], q[2], q[3], m[0], m[2], m[3], farbe, farbe, farbe)


func _rumpf(g: String) -> void:
	var r := [[-0.09, 0.142, 0.1, 0.0], [0.03, 0.136, 0.098, 0.0], [0.15, 0.15, 0.108, 0.0], [0.28, 0.196, 0.13, -0.006], [0.39, 0.218, 0.134, -0.002], [0.48, 0.2, 0.114, 0.006], [0.545, 0.108, 0.082, 0.008], [0.6, 0.06, 0.058, 0.004], [0.68, 0.052, 0.052, 0.0]]
	if _frau(g):
		r = [[-0.09, 0.14, 0.1, 0.0], [0.03, 0.115, 0.088, 0.0], [0.15, 0.125, 0.095, 0.0], [0.29, 0.165, 0.125, -0.012], [0.39, 0.178, 0.118, 0.0], [0.48, 0.158, 0.095, 0.006], [0.545, 0.085, 0.068, 0.006], [0.6, 0.047, 0.047, 0.004], [0.68, 0.043, 0.043, 0.0]]
	if st == 3:  # ein einziger Klotz ohne Muskeln, breiter Gurt in Spielerfarbe
		r = [[-0.09, 0.15, 0.115, 0.0], [0.15, 0.17, 0.125, 0.0], [0.4, 0.2, 0.135, 0.0], [0.5, 0.18, 0.12, 0.0], [0.555, 0.1, 0.08, 0.0], [0.6, 0.06, 0.06, 0.0], [0.68, 0.055, 0.055, 0.0]]
		_mantel(r, STEIN, 24)
		return
	if st < 3:  # Brust als zwei ruhige Wölbungen
		var y0 := 0.3 if _frau(g) else 0.35
		var tief := 0.03 if _frau(g) else 0.02
		beule = func(p: Vector3) -> Vector3:
			var a := exp(-pow((absf(p.x) - 0.08) / 0.055, 2.0) - pow((p.y - y0) / 0.07, 2.0))
			return p - Vector3(0, 0, tief * a * smoothstep(0.0, -0.06, p.z))
	_mantel(r, STEIN, 12 if st == 1 else 24)
	if _frau(g):  # Schärpe als schräger Ring über eine Schulter
		var teile := 14 if st == 1 else 32
		for i in teile:
			var w := [TAU * i / teile, TAU * (i + 1) / teile]
			var y := w.map(func(x: float) -> float: return 0.255 + 0.215 * sin(x))
			_auflage(r, [Vector2(w[0], y[0] - 0.034), Vector2(w[1], y[1] - 0.034), Vector2(w[1], y[1] + 0.034), Vector2(w[0], y[0] + 0.034)], SPIELER, 0.008, 1)
	var g_ := [[-0.115, 0.186, 0.136, 0.0], [-0.07, 0.172, 0.126, 0.0], [-0.02, 0.152, 0.112, 0.0]]
	beule = Callable()
	_mantel(g_, SPIELER, 24 if _frau(g) and st > 1 else (10 if _frau(g) else 14), 0.004)
	if st < 3:
		_block([-0.1, 0.03, 0.012, 0, -0.134], [-0.035, 0.03, 0.012, 0, -0.118], GOLD, 6, 0.008)
	if not _frau(g):
		_umhang()


## Umhang als eine Fläche mit drei großen Falten
func _umhang() -> void:
	var nu := 6 if st == 1 else 14
	var nv := 3 if st == 1 else 7
	var p := func(i: int, k: int, d: float) -> Vector3:
		var u := float(i) / nu * 2.0 - 1.0
		var v := float(k) / nv
		var falte := 0.0 if st == 3 else cos(u * PI * 3.0) * 0.016 * smoothstep(0.1, 0.7, v)
		return Vector3(u * lerpf(0.185, 0.25, v), lerpf(0.525, -0.33, v) - 0.05 * u * u * (1.0 - v), 0.135 + 0.11 * v - 0.075 * u * u * (1.0 - v * 0.6) + falte + d)
	for seite in 2:
		var d := 0.012 * seite
		for i in nu:
			for k in nv:
				var q := [p.call(i, k, d), p.call(i + 1, k, d), p.call(i + 1, k + 1, d), p.call(i, k + 1, d)]
				for e: Array in [[0, 1, 2], [0, 2, 3]]:
					var m := []
					for x: int in e:
						var ii: int = i + [0, 1, 1, 0][x]
						var kk: int = k + [0, 0, 1, 1][x]
						if st == 1:
							m.append((q[e[1]] - q[e[0]]).cross(q[e[2]] - q[e[0]]))
						else:
							m.append((p.call(ii + 1, kk, d) - p.call(ii - 1, kk, d)).cross(p.call(ii, kk + 1, d) - p.call(ii, kk - 1, d)))
						m[-1] = (m[-1] as Vector3).normalized()
						if m[-1].z * (1 if seite else -1) < 0:
							m[-1] = -m[-1]
					var c := SPIELER if seite else SPIELER.darkened(0.2)
					f.tri("x", q[e[0]], q[e[1]], q[e[2]], m[0], m[1], m[2], c, c, c)


func _kopf(g: String) -> void:
	if g == "hoplit":
		var r := [[-0.145, 0.066, 0.085, -0.012], [-0.1, 0.08, 0.104, -0.01], [-0.02, 0.097, 0.118, -0.002], [0.04, 0.104, 0.123, 0.0], [0.09, 0.098, 0.116, 0.0], [0.128, 0.076, 0.092, 0.0], [0.15, 0.048, 0.058, 0.0], [0.16, 0.022, 0.027, 0.0], [0.163, 0.004, 0.005, 0.0]]
		_mantel(r, HELL, 10 if st == 1 else 24)
		if st == 3:  # nur ein breiter Sehschlitz
			_auflage(r, [Vector2(-0.75, -0.005), Vector2(0.75, -0.005), Vector2(0.75, 0.035), Vector2(-0.75, 0.035)], DUNKEL, 0.003, 8)
			_busch()
			return
		# Augen und Mundspalt sind eine zusammenhängende dunkle Form
		for s: float in [-1.0, 1.0]:
			_auflage(r, [Vector2(s * 0.1, -0.012), Vector2(s * 0.62, 0.012), Vector2(s * 0.68, 0.042), Vector2(s * 0.1, 0.03)], DUNKEL, 0.003, 4)
		_auflage(r, [Vector2(-0.16, -0.142), Vector2(0.16, -0.142), Vector2(0.1, 0.03), Vector2(-0.1, 0.03)], DUNKEL, 0.0025, 5)
		if st < 3:  # Nasenschutz
			_block([-0.05, 0.007, 0.006, 0, -0.124], [0.055, 0.017, 0.008, 0, -0.124], HELL, 4, 0.004)
		if st == 1:
			_auflage(r, [Vector2(-1.2, 0.05), Vector2(1.2, 0.05), Vector2(1.2, 0.068), Vector2(-1.2, 0.068)], GOLD, 0.004, 8)
		_busch()
		return
	var r := [[-0.128, 0.026, 0.03, -0.045], [-0.105, 0.05, 0.062, -0.03], [-0.05, 0.074, 0.09, -0.012], [0.02, 0.086, 0.103, 0.0], [0.08, 0.083, 0.1, 0.004], [0.12, 0.06, 0.074, 0.006], [0.142, 0.008, 0.01, 0.006]]
	_mantel(r, STEIN, 10 if st == 1 else 24)
	for s: float in [-1.0, 1.0]:  # geschlossene Lider und Brauen in einem Strich
		_auflage(r, [Vector2(s * 0.2, -0.004), Vector2(s * 0.62, 0.0), Vector2(s * 0.6, 0.018), Vector2(s * 0.24, 0.016)], DUNKEL, 0.003, 4)
	if st < 3:
		_block([-0.045, 0.015, 0.016, 0, -0.1], [0.035, 0.006, 0.006, 0, -0.1], HELL, 4, 0.005)
		_auflage(r, [Vector2(-0.22, -0.078), Vector2(0.22, -0.078), Vector2(0.17, -0.068), Vector2(-0.17, -0.068)], TIEF.darkened(0.2), 0.002, 3)
	# Schlangen als dicke Locken, die eng am Kopf nach unten fallen
	var zahl: int = [0, 9, 9, 7][st]
	for i in zahl:
		var w := lerpf(0.85, TAU - 0.85, float(i) / (zahl - 1))
		var d := Vector3(sin(w), 0, -cos(w))
		var lang := 0.0 if i in [0, zahl - 1] else -0.05
		var p := []
		for q: Array in [[0.02, 0.135], [0.07, 0.142], [0.112, 0.1], [0.12, 0.035], [0.135, -0.03], [0.128, -0.085 + lang], [0.155, -0.12 + lang]]:
			p.append(Vector3(d.x * q[0] * 0.95, q[1], d.z * q[0] * 1.05 + 0.006))
		var fein := []
		var dicken := []
		var schritte := 6 if st == 1 else 18
		for k in schritte + 1:
			var u := float(k) / schritte * (p.size() - 1)
			var j := mini(int(u), p.size() - 2)
			fein.append((p[j] as Vector3).cubic_interpolate(p[j + 1], p[maxi(j - 1, 0)], p[mini(j + 2, p.size() - 1)], u - j))
			dicken.append(lerpf(0.032, 0.02, float(k) / schritte))
		var c := SPIELER if i % 2 == 1 else HELL
		f.rohr("x", fein, dicken, 6 if st == 1 else 10, c, c)
		var alt := f.lage
		f.lage = Transform3D(Basis(Vector3.UP, PI - w), p[-1])
		_block([-0.022, 0.02, 0.026, 0, -0.012], [0.02, 0.022, 0.022, 0, 0.0], c, 6, 0.008)
		f.lage = alt


func _busch() -> void:
	# Helmbusch: ein Bogen aus einem Stück
	var teile := 8 if st == 1 else 20
	var bis := 2.2 if st < 3 else 1.7
	var dick := 0.017 if st < 3 else 0.022
	for i in teile:
		var q := []
		var m := []
		for e: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 1]]:
			var u := float(e[0]) / teile
			var w := lerpf(-0.8, bis, u)
			var h: float = 0.08 if e[1] == 0 else 0.215 - 0.03 * u
			q.append(Vector3(0, 0.035 + cos(w) * h, sin(w) * h * 1.1))
			m.append(Vector3(0, cos(w), sin(w)))
		for s: float in [-1.0, 1.0]:
			var d := Vector3(s * dick, 0, 0)
			f.platt("x", PackedVector3Array([q[0] + d, q[1] + d, q[2] + d * 0.7, q[3] + d * 0.7]), Vector3(s, 0, 0), SPIELER)
		var o := Vector3(dick * 0.7, 0, 0)
		f.tri("x", q[3] - o, q[2] - o, q[2] + o, m[3], m[2], m[2], SPIELER, SPIELER, SPIELER)
		f.tri("x", q[3] - o, q[2] + o, q[3] + o, m[3], m[2], m[3], SPIELER, SPIELER, SPIELER)
		if i == 0 or i == teile - 1:
			var x: Array = [q[0], q[3]] if i == 0 else [q[1], q[2]]
			var d := Vector3(dick, 0, 0)
			f.platt("x", PackedVector3Array([x[0] - d, x[0] + d, x[1] + d * 0.7, x[1] - d * 0.7]), Vector3(0, -0.3, -1) if i == 0 else Vector3(0, -1, 0.3), SPIELER)


func _huefte(g: String) -> void:
	if _frau(g):  # knielanges Kleid
		var r := [[-0.43, 0.235, 0.195, 0.0], [-0.3, 0.21, 0.17, 0.0], [-0.15, 0.195, 0.148, 0.0], [-0.03, 0.178, 0.128, 0.0], [0.04, 0.142, 0.102, 0.0]]
		_mantel(r, STEIN, 10 if st == 1 else 24)
		_mantel([[-0.445, 0.241, 0.201, 0.0], [-0.42, 0.24, 0.2, 0.0], [-0.39, 0.233, 0.193, 0.0]], SPIELER, 10 if st == 1 else 24)
		return
	var r := [[-0.22, 0.226, 0.182, 0.0], [-0.12, 0.208, 0.16, 0.0], [-0.03, 0.182, 0.132, 0.0], [0.03, 0.15, 0.108, 0.0]]
	if st == 3:
		_mantel(r, SPIELER, 24)
	else:
		_mantel(r, func(k: int) -> Color: return SPIELER if k % 2 == 0 else HELL, 14, 0.0, false)


func _schenkel(g: String) -> void:
	if st == 3:
		_mantel([[-0.46, 0.06, 0.062, 0.0], [-0.1, 0.075, 0.078, 0.0], [0.02, 0.05, 0.05, 0.0]], STEIN)
		return
	var b := 0.88 if _frau(g) else (1.1 if st == 3 else 1.0)
	_mantel([[-0.46, 0.05, 0.054, 0.0], [-0.38, 0.055 * b, 0.058 * b, 0.0], [-0.22, 0.074 * b, 0.078 * b, 0.0], [-0.12, 0.078 * b, 0.082 * b, 0.0], [-0.02, 0.06 * b, 0.064 * b, 0.0], [0.02, 0.04, 0.045, 0.0]], STEIN)


func _wade(g: String) -> void:
	if st == 3:
		_mantel([[-0.43, 0.056, 0.06, 0.0], [-0.2, 0.058, 0.061, 0.0], [0.04, 0.06, 0.062, 0.0]], STEIN)
		_block([-0.474, 0.062, 0.115, 0, -0.04], [-0.38, 0.055, 0.085, 0, -0.02], SPIELER, 4, 0.03)
		return
	var b := 0.9 if _frau(g) else (1.12 if st == 3 else 1.0)
	var r := [[-0.43, 0.036 * b, 0.04 * b, 0.0], [-0.37, 0.035 * b, 0.04 * b, 0.002], [-0.24, 0.05 * b, 0.056 * b, 0.012], [-0.13, 0.058 * b, 0.064 * b, 0.013], [-0.02, 0.05 * b, 0.055 * b, 0.0], [0.05, 0.046 * b, 0.05 * b, 0.0]]
	_mantel(r, STEIN)
	if st < 3 and not _frau(g):  # Beinschiene liegt vorn an
		_auflage(r, [Vector2(-0.95, -0.36), Vector2(0.95, -0.36), Vector2(1.15, 0.03), Vector2(-1.15, 0.03)], GOLD, 0.007, 8)
	var h := 0.02 if st == 1 else 0.026
	_block([-0.474, 0.047 * b, 0.112, 0, -0.045], [-0.395, 0.037 * b, 0.05, 0, 0.004], HELL, 4, h)


func _oberarm(g: String) -> void:
	if st == 3:
		_mantel([[-0.075, 0.02, 0.02, 0.0], [-0.055, 0.052, 0.052, 0.0], [-0.01, 0.068, 0.068, 0.0], [0.08, 0.065, 0.065, 0.0], [0.3, 0.052, 0.052, 0.0]], STEIN)
		return
	var b := 0.8 if _frau(g) else (1.08 if st == 3 else 1.0)
	_mantel([[-0.07, 0.02 * b, 0.022 * b, 0.0], [-0.055, 0.05 * b, 0.052 * b, 0.0], [-0.02, 0.07 * b, 0.072 * b, 0.0], [0.05, 0.073 * b, 0.075 * b, 0.0], [0.13, 0.06 * b, 0.063 * b, 0.0], [0.22, 0.05 * b, 0.052 * b, 0.0], [0.29, 0.044 * b, 0.046 * b, 0.0]], STEIN)


## Der Daumen liegt bei -z, die Faust um 0,27
func _unterarm(g: String) -> void:
	if st == 3:
		_mantel([[-0.04, 0.03, 0.03, 0.0], [-0.01, 0.05, 0.05, 0.0], [0.12, 0.05, 0.05, 0.0], [0.24, 0.044, 0.044, 0.0]], STEIN)
		_block([0.215, 0.044, 0.05], [0.322, 0.042, 0.048], SPIELER, 8, 0.024)
		return
	var b := 0.88 if _frau(g) else (1.08 if st == 3 else 1.0)
	var r := [[-0.035, 0.035 * b, 0.037 * b, 0.0], [-0.01, 0.045 * b, 0.047 * b, 0.0], [0.06, 0.05 * b, 0.052 * b, 0.0], [0.13, 0.043 * b, 0.046 * b, 0.0], [0.2, 0.031 * b, 0.036 * b, 0.0], [0.25, 0.031, 0.038, 0.0]]
	_mantel(r, STEIN)
	# eine breite Armschiene statt vieler Reifen
	var s := []
	for y: float in [0.055, 0.07, 0.12, 0.175, 0.19]:
		var q := _ring(r, y)
		var d := 0.001 if y in [0.055, 0.19] else 0.006
		s.append([y, q[0] + d, q[1] + d, q[2]])
	_mantel(s, SPIELER)
	var gross := 1.1 if st == 3 else 1.0
	if st == 1:
		for i in 2:
			_kasten(Vector3(-0.04, 0.232, -0.043 + i * 0.044), Vector3(0.036, 0.318 - i * 0.006, 0.0 + i * 0.044), STEIN, 0.014)
	else:
		_block([0.228, 0.036 * gross, 0.042 * gross], [0.318, 0.034 * gross, 0.04 * gross], STEIN, 8, 0.02)
	f.balken("x", Vector3(0.014, 0.222, -0.043), Vector3(-0.024, 0.3, -0.05), 0.028, 0.028, STEIN, Vector3.BACK, 0.011)
