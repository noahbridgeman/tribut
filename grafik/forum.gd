class_name Forum
extends Node3D
## Zeichnet die Karte Forum aus den Kästen von Karte. Verzierungen ragen höchstens wenige Zentimeter
## über die Kästen hinaus, damit Optik und Treffer zusammenpassen.

var karte: Karte
var _b := Bau.new()
var _z := RandomNumberGenerator.new()
var _feuer: Array[OmniLight3D] = []
var _t := 0.0


func _init(k: Karte) -> void:
	karte = k
	_z.seed = 11
	_stoffe()
	for i in k.fest:
		_kasten(k.arten[i], k.von[i], k.bis[i], i)
	_umgebung()
	_b.fertig(self)
	_boden()


static func stein(farbe: String, fuge: String, groesse: Vector2, wechsel := 0.07, breite := 0.012, rau := 0.85) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://grafik/stein.gdshader")
	m.set_shader_parameter("farbe", Color(farbe))
	m.set_shader_parameter("fuge", Color(fuge))
	m.set_shader_parameter("stein", groesse)
	m.set_shader_parameter("wechsel", wechsel)
	m.set_shader_parameter("fugenbreite", breite)
	m.set_shader_parameter("rau", rau)
	return m


static func laub() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://grafik/laub.gdshader")
	return m


func _stoffe() -> void:
	_b.stoff("travertin", stein("dfcba6", "a08a66", Vector2(1.15, 0.5)))
	_b.stoff("marmor", stein("f0e7d8", "b9ab95", Vector2(1.7, 1.7), 0.03, 0.006, 0.55))
	_b.stoff("ziegel", stein("cd9069", "e0c8a6", Vector2(0.42, 0.125), 0.13, 0.011, 0.92))
	_b.stoff("dach", stein("c97650", "8d4a30", Vector2(0.32, 0.45), 0.12, 0.018, 0.9))
	_b.stoff("glatt", Bau.matt(Color("f0e7d8"), 0.55))
	_b.stoff("rot", Bau.matt(Color("a8402c"), 0.95))
	_b.stoff("bronze", Bau.matt(Color("8a6a3c"), 0.4, 0.7))
	_b.stoff("ton", Bau.matt(Color("c67a50"), 0.8))
	_b.stoff("laub", laub())
	_b.stoff("stamm", Bau.matt(Color("7a5b42"), 0.95))
	_b.stoff("fern", Bau.matt(Color.WHITE, 1.0))


func _q(id: String, a: Vector3, b: Vector3, fase := 0.0) -> void:
	_b.kasten(id, a, b, Transform3D.IDENTITY, fase)


func _platte(id: String, a: Vector3, b: Vector3, y0: float, y1: float, ueber: float, fase := 0.02) -> void:
	_q(id, Vector3(a.x - ueber, y0, a.z - ueber), Vector3(b.x + ueber, y1, b.z + ueber), fase)


func _saeule(x: float, z: float, y: float, h: float, r: float, seiten := 28) -> void:
	var t := Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	var s := r * 1.32
	_b.kasten("glatt", Vector3(-s, 0, -s), Vector3(s, r * 0.3, s), t, 0.012)
	_b.dreh("glatt", [Vector2(r * 1.25, r * 0.3), Vector2(r * 1.3, r * 0.45), Vector2(r * 1.12, r * 0.62), Vector2(r * 1.02, r * 0.7)], 24, t, true)
	var oben := h - r * 1.0
	var p := []
	for i in 7:
		var u := i / 6.0
		p.append(Vector2(r * (1.0 - 0.15 * pow(u, 1.7)), lerpf(r * 0.7, oben, u)))
	_b.dreh("glatt", p, seiten, t, false, 0.075)
	_b.dreh("glatt", [Vector2(r * 0.86, oben), Vector2(r * 0.95, oben + r * 0.12), Vector2(r * 0.9, oben + r * 0.2), Vector2(r * 1.22, oben + r * 0.62)], 24, t, true)
	_b.kasten("glatt", Vector3(-s, oben + r * 0.62, -s), Vector3(s, h, s), t, 0.012)


func _dach(id: String, a: Vector3, b: Vector3, y0: float, y1: float, laengs_z := true) -> void:
	var m := (a + b) * 0.5
	if laengs_z:
		var p := [Vector3(a.x, y0, b.z), Vector3(m.x, y1, b.z), Vector3(b.x, y0, b.z), Vector3(a.x, y0, a.z), Vector3(m.x, y1, a.z), Vector3(b.x, y0, a.z)]
		_b.viereck(id, p[0], p[3], p[4], p[1])
		_b.viereck(id, p[1], p[4], p[5], p[2])
		_b.dreieck("marmor", p[0], p[1], p[2])
		_b.dreieck("marmor", p[3], p[5], p[4])
	else:
		var p := [Vector3(a.x, y0, a.z), Vector3(a.x, y1, m.z), Vector3(a.x, y0, b.z), Vector3(b.x, y0, a.z), Vector3(b.x, y1, m.z), Vector3(b.x, y0, b.z)]
		_b.viereck(id, p[0], p[3], p[4], p[1])
		_b.viereck(id, p[1], p[4], p[5], p[2])
		_b.dreieck("marmor", p[0], p[1], p[2])
		_b.dreieck("marmor", p[3], p[5], p[4])


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	var h := b.y
	match art:
		"luft":
			pass
		"rmauer":
			_q("travertin", a, b)
			_platte("marmor", a, b, h - 0.17, h + 0.02, 0.06)
			_platte("ziegel", a, b, 0, 0.46, 0.03)
			_platte("travertin", a, b, 0.46, 0.52, 0.045)
		"podest":
			_q("travertin", a, b - Vector3(0, 0.02, 0))
			_platte("marmor", a, b, h - 0.1, h, 0.025)
		"cella":
			_q("travertin", a, b)
			_platte("rot", a, b, a.y + 0.1, a.y + 0.92, 0.01, 0)
			_platte("marmor", a, b, a.y + 0.92, a.y + 1.02, 0.028)
			_platte("marmor", a, b, a.y + 0.002, a.y + 0.1, 0.028)
		"saeule":
			_saeule(m.x, m.z, a.y, g.y, g.x * 0.42)
		"tempeldach":
			_q("marmor", a, b, 0.02)
			for s: float in [-1.0, 1.0]:  # Zahnschnitt an den Langseiten
				for k in 22:
					var z := lerpf(a.z + 0.15, b.z - 0.15, k / 21.0)
					var x := m.x + s * g.x * 0.5
					_q("glatt", Vector3(x - 0.03, a.y + 0.14, z - 0.06), Vector3(x + 0.03, a.y + 0.24, z + 0.06))
			for k in 28:
				var x := lerpf(a.x + 0.15, b.x - 0.15, k / 27.0)
				_q("glatt", Vector3(x - 0.06, a.y + 0.14, b.z - 0.03), Vector3(x + 0.06, a.y + 0.24, b.z + 0.03))
			_dach("dach", Vector3(a.x + 0.06, 0, a.z + 0.06), Vector3(b.x - 0.06, 0, b.z - 0.06), b.y, b.y + 0.76)
		"first":
			pass  # Das Dach ist über die ganze Breite gezeichnet
		"liegend":
			var r := g.x * 0.5
			var t := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(m.x, r, a.z))
			var u := 0.0
			for l: float in [0.36, 0.31, 0.33]:  # drei Trommeln mit schmalen Fugen
				var e := u + l * g.z
				_b.dreh("glatt", [Vector2(0, u + 0.012), Vector2(r * 0.95, u + 0.012), Vector2(r, u + 0.05), Vector2(r, e - 0.05), Vector2(r * 0.95, e - 0.012), Vector2(0, e - 0.012)], 28, t, false, 0.06)
				u = e
		"sockel", "sockelS":
			_q("marmor", a, Vector3(b.x, 0.28, b.z), 0.03)
			_q("travertin", Vector3(a.x + 0.06, 0.28, a.z + 0.06), Vector3(b.x - 0.06, h - 0.2, b.z - 0.06))
			_q("marmor", Vector3(a.x, h - 0.2, a.z), b, 0.03)
			if art == "sockel":
				_schale(Vector3(m.x, h, m.z))
			else:
				var f := Figur.new(Color("d2cab8"), false, false)
				f.position = Vector3(m.x, h, m.z)
				f.rotation.y = atan2(m.x, m.z + 3.0)
				f.scale = Vector3.ONE * 1.08
				add_child(f)
		"trommel":
			var r := g.x * 0.5
			_b.dreh("glatt", [Vector2(0, 0), Vector2(r, 0), Vector2(r, h - 0.05), Vector2(r * 0.95, h), Vector2(0, h)], 32, Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z)), false, 0.05)
		"topf":
			var r := g.x * 0.5
			_b.dreh("ton", [Vector2(0, 0), Vector2(r * 0.55, 0), Vector2(r * 0.95, h * 0.45), Vector2(r, h * 0.62), Vector2(r * 0.72, h * 0.86), Vector2(r * 0.86, h * 0.93), Vector2(r * 0.86, h), Vector2(r * 0.6, h - 0.05), Vector2(0, h - 0.08)], 14, Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z)))
		"ruine":
			_ruine(a, b, i)
		"pfeilerR":
			_q("travertin", a, b)
			_platte("marmor", a, b, 0, 0.3, 0.05)
			_platte("marmor", a, b, h - 0.2, h - 0.005, 0.05)
		"bogen":
			_q("travertin", a, b)
			_platte("marmor", a, b, h - 0.18, h + 0.02, 0.06)
			_platte("marmor", a, b, a.y - 0.002, a.y + 0.14, 0.035)
			for s: float in [-1.0, 1.0]:
				var z := m.z + s * g.z * 0.5
				_q("glatt", Vector3(m.x - 0.17, a.y + 0.05, z - 0.07), Vector3(m.x + 0.17, a.y + 0.62, z + 0.07), 0.02)
		_:
			_q("travertin", a, b)


func _ruine(a: Vector3, b: Vector3, i: int) -> void:
	var g := b - a
	_q("ziegel", a, b - Vector3(0, 0.03, 0))
	_platte("travertin", a, b, 0, 0.36, 0.03)
	_platte("marmor", a, b, b.y - 0.11, b.y, 0.04, 0.025)
	if g.y < 1.4:
		return
	# Efeu: kleine Blätter dicht an der Wand, von oben herab
	var laengs_x := g.x > g.z
	var l := g.x if laengs_x else g.z
	for s: float in [-1.0, 1.0]:
		var u := _z.randf_range(0.3, 0.8)
		while u < l - 0.2:
			var tief := _z.randf_range(0.5, 1.5)
			for k in int(tief * 34.0):
				var y := b.y + 0.04 - tief * pow(_z.randf(), 1.4)
				var q := u + _z.randfn(0.0, 0.2) * (0.5 + (b.y - y))
				if q < 0.02 or q > l - 0.02 or y < 0.08:
					continue
				var raus := _z.randf_range(0.03, 0.075)
				var p := Vector3(a.x + q, y, (b.z + raus) if s > 0 else (a.z - raus)) if laengs_x else Vector3((b.x + raus) if s > 0 else (a.x - raus), y, a.z + q)
				var n := Vector3(0, 0.35, s) if laengs_x else Vector3(s, 0.35, 0)
				_blatt(p, n, _z.randf_range(0.055, 0.1))
			u += _z.randf_range(1.1, 2.6)


func _blatt(p: Vector3, n: Vector3, r: float) -> void:
	n = (n + Vector3(_z.randf_range(-0.5, 0.5), _z.randf_range(-0.3, 0.5), _z.randf_range(-0.5, 0.5))).normalized()
	var x := n.cross(Vector3.UP).normalized().rotated(n, _z.randf_range(-0.7, 0.7)) * r
	var y := x.cross(n).normalized() * r
	if y.y > 0.0:
		y = -y
	var ton := Color("7fae4a").lerp(Color("4f7f3a"), _z.randf())
	_b.dreieck("laub", p - y, p + x * 0.75, p + y * 1.2, ton)
	_b.dreieck("laub", p - y, p + y * 1.2, p - x * 0.75, ton)
	_b.dreieck("laub", p - y, p + y * 1.2, p + x * 0.75, ton)
	_b.dreieck("laub", p - y, p - x * 0.75, p + y * 1.2, ton)


func _schale(p: Vector3) -> void:
	_b.dreh("bronze", [Vector2(0, 0), Vector2(0.2, 0), Vector2(0.09, 0.07), Vector2(0.36, 0.24), Vector2(0.4, 0.26), Vector2(0.33, 0.24), Vector2(0, 0.17)], 16, Transform3D(Basis.IDENTITY, p))
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.95)
	q.center_offset = Vector3(0, 0.44, 0)
	m.mesh = q
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://grafik/flamme.gdshader")
	m.material_override = sm
	m.position = p + Vector3(0, 0.17, 0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var l := OmniLight3D.new()
	l.position = p + Vector3(0, 0.75, 0)
	l.light_color = Color("ffb060")
	l.omni_range = 5.5
	l.light_energy = 1.1
	add_child(l)
	_feuer.append(l)


func _zypresse(p: Vector3, h: float) -> void:
	var ton := Color("5d7d4a").lerp(Color("47683f"), _z.randf())
	_b.stab("stamm", p, p + Vector3(0, h * 0.14, 0), 0.13, 0.1, 6)
	var r := h * 0.115
	_b.dreh("laub", [Vector2(0, h * 0.08), Vector2(r * 0.8, h * 0.14), Vector2(r, h * 0.33), Vector2(r * 0.82, h * 0.6), Vector2(r * 0.42, h * 0.85), Vector2(0, h)], 7, Transform3D(Basis(Vector3.UP, _z.randf() * 3.0), p), false, 0.12, ton)


func _pinie(p: Vector3, h: float) -> void:
	var oben := p + Vector3(_z.randf_range(-0.6, 0.6), h * 0.8, _z.randf_range(-0.6, 0.6))
	_b.stab("stamm", p, oben, 0.2, 0.13, 7)
	for k in 5:
		var w := TAU * k / 5.0 + _z.randf()
		var r := h * (0.0 if k == 0 else 0.17)
		var m := oben + Vector3(cos(w) * r, _z.randf_range(0.0, 0.5) + (0.45 if k == 0 else 0.0), sin(w) * r)
		_b.stab("stamm", oben - Vector3(0, h * 0.12, 0), m, 0.08, 0.05, 5)
		_b.brocken("laub", m, Vector3(h * 0.2, h * 0.075, h * 0.2), Transform3D.IDENTITY, 1, Color("86a657").lerp(Color("6b8f4b"), _z.randf()), 0.12)


func _tempel_fern(x: float, z: float, s: float) -> void:
	for k in 4:
		var u := k * 0.5
		_q("marmor", Vector3(x - (10.5 - u) * s, k * s, z - (7.5 - u) * s), Vector3(x + (10.5 - u) * s, (k + 1) * s, z + (7.5 - u) * s))
	for k in 8:
		for e: float in [-5.2, 5.2]:
			_saeule(x + (k - 3.5) * 2.4 * s, z + e * s, 4 * s, 7.4 * s, 0.5 * s, 16)
	_q("travertin", Vector3(x - 7 * s, 4 * s, z - 3.6 * s), Vector3(x + 7 * s, 11.4 * s, z + 3.6 * s))
	_q("marmor", Vector3(x - 9.4 * s, 11.4 * s, z - 6.2 * s), Vector3(x + 9.4 * s, 12.7 * s, z + 6.2 * s), 0.06)
	_dach("dach", Vector3(x - 9.6 * s, 0, z - 6.4 * s), Vector3(x + 9.6 * s, 0, z + 6.4 * s), 12.7 * s, 15.9 * s, false)


func _umgebung() -> void:
	# Säulenhallen hinter Nord- und Südmauer
	for s: float in [-1.0, 1.0]:
		var x := -21.6
		while x <= 21.7:
			_saeule(x, s * 15.4, 0, 5.4, 0.3, 20)
			x += 2.7
		_q("marmor", Vector3(-22.3, 5.4, minf(s * 14.8, s * 16.0)), Vector3(22.3, 6.05, maxf(s * 14.8, s * 16.0)), 0.04)
		_q("ziegel", Vector3(-22.3, 0, minf(s * 18.4, s * 18.9)), Vector3(22.3, 6.05, maxf(s * 18.4, s * 18.9)))
		var za := minf(s * 14.6, s * 19.1)
		var zb := maxf(s * 14.6, s * 19.1)
		_dach("dach", Vector3(-22.6, 0, za), Vector3(22.6, 0, zb), 6.05, 7.3, false)
	_tempel_fern(0, -42, 1.0)
	_tempel_fern(-14, 47, 0.75)
	# Aquädukt im Westen und Osten
	for q: Array in [[-60.0, 0.0], [64.0, 0.0]]:
		for k in range(-9, 9):
			var z := k * 7.0
			_q("travertin", Vector3(q[0] - 1.1, 0, z - 0.9), Vector3(q[0] + 1.1, 9.5, z + 0.9))
			var w := 5.2
			for e in 8:  # Bogen aus acht Keilsteinen
				var w0 := PI * e / 8.0
				var w1 := PI * (e + 1) / 8.0
				var m := z + 3.5
				var p0 := Vector3(q[0], 9.5 + sin(w0) * w * 0.5, m + cos(w0) * w * 0.5)
				var p1 := Vector3(q[0], 9.5 + sin(w1) * w * 0.5, m + cos(w1) * w * 0.5)
				for f: float in [-1.0, 1.0]:
					var d := Vector3(f * 1.1, 0, 0)
					var o0 := Vector3(q[0], 13.0, p0.z) + d
					var o1 := Vector3(q[0], 13.0, p1.z) + d
					if f < 0:
						_b.viereck("travertin", p0 + d, o0, o1, p1 + d)
					else:
						_b.viereck("travertin", p0 + d, p1 + d, o1, o0)
				_b.viereck("travertin", p0 + Vector3(-1.1, 0, 0), p1 + Vector3(-1.1, 0, 0), p1 + Vector3(1.1, 0, 0), p0 + Vector3(1.1, 0, 0))
		_q("travertin", Vector3(q[0] - 1.25, 13, -64), Vector3(q[0] + 1.25, 14.6, 62), 0.05)
	# Bäume, jenseits der Mauern
	for k in 46:
		var w := _z.randf() * TAU
		var r := _z.randf_range(1.0, 1.75)
		var p := Vector3(cos(w) * 31.0 * r, 0, sin(w) * 25.0 * r)
		if absf(p.x) < 24.5 and absf(p.z) < 21.0 or absf(p.x) < 13 and absf(p.z) > 33:
			continue
		if _z.randf() < 0.6:
			_zypresse(p, _z.randf_range(7.0, 11.5))
		else:
			_pinie(p, _z.randf_range(7.5, 11.0))
	for z: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		for s: float in [-1.0, 1.0]:
			_zypresse(Vector3(s * 23.2, 0, z), _z.randf_range(7.5, 9.5))
	# Hügel rundum, je weiter, desto blasser
	for ring: Array in [[120.0, 13.0, "a5bd76"], [175.0, 25.0, "a3c0a0"], [250.0, 44.0, "abcacb"]]:
		var n := 72
		for k in n:
			var w0 := TAU * k / n
			var w1 := TAU * (k + 1) / n
			var h := func(w: float) -> float: return ring[1] * (0.55 + 0.28 * sin(w * 5.0 + ring[0]) + 0.17 * sin(w * 13.0 + ring[0] * 2.0))
			var a := Vector3(cos(w0), 0, sin(w0)) * float(ring[0])
			var b := Vector3(cos(w1), 0, sin(w1)) * float(ring[0])
			_b.viereck("fern", a + Vector3(0, -1, 0), a * 1.12 + Vector3(0, h.call(w0), 0), b * 1.12 + Vector3(0, h.call(w1), 0), b + Vector3(0, -1, 0), Color(ring[2]))
	# Grasbüschel am Mauerfuß innen, zu klein für Deckung
	for k in 150:
		var rand := _z.randi() % 4
		var p := Vector3(_z.randf_range(-15, 15), 0, 12.9 if rand < 2 else -12.9)
		if rand == 2:
			p = Vector3(-19.9, 0, _z.randf_range(-8, 12.5))
		elif rand == 3:
			p = Vector3(19.9, 0, _z.randf_range(-8, 12.5))
		p += Vector3(_z.randf_range(-0.12, 0.12), 0, _z.randf_range(-0.12, 0.12))
		for e in 5:
			var w := _z.randf() * TAU
			var l := _z.randf_range(0.12, 0.26)
			var r := Vector3(cos(w), 0, sin(w))
			var q := r.cross(Vector3.UP) * 0.018
			var ton := Color("9dbb58").lerp(Color("6f9445"), _z.randf())
			_b.dreieck("laub", p - q, p + r * l * 0.45 + Vector3(0, l, 0), p + q, ton)
			_b.dreieck("laub", p + q, p + r * l * 0.45 + Vector3(0, l, 0), p - q, ton)


func _boden() -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(560, 560)
	m.mesh = p
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://grafik/boden.gdshader")
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _process(dt: float) -> void:
	_t += dt
	for i in _feuer.size():
		_feuer[i].light_energy = 1.1 + sin(_t * 13.0 + i * 2.0) * 0.12 + sin(_t * 7.3 + i) * 0.14


## Sonne, Himmel und Farbstimmung
static func licht(eltern: Node3D) -> void:
	var sonne := DirectionalLight3D.new()
	sonne.rotation = Vector3(deg_to_rad(-44), deg_to_rad(-38), 0)
	sonne.light_color = Color("ffe6bd")
	sonne.light_energy = 1.55
	sonne.light_angular_distance = 0.6
	sonne.shadow_enabled = true
	sonne.shadow_bias = 0.04
	sonne.shadow_normal_bias = 2.0
	sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sonne.directional_shadow_max_distance = 75.0
	sonne.directional_shadow_split_1 = 0.09
	sonne.directional_shadow_split_2 = 0.24
	sonne.directional_shadow_split_3 = 0.52
	sonne.directional_shadow_blend_splits = true
	eltern.add_child(sonne)
	var w := WorldEnvironment.new()
	var e := Environment.new()
	var himmel := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://grafik/himmel.gdshader")
	var n := FastNoiseLite.new()
	n.seed = 4
	n.frequency = 0.008
	n.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = n
	tex.seamless = true
	tex.width = 512
	tex.height = 512
	sm.set_shader_parameter("wolken", tex)
	himmel.sky_material = sm
	himmel.radiance_size = Sky.RADIANCE_SIZE_128
	himmel.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY
	e.sky = himmel
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.0
	e.ambient_light_sky_contribution = 0.85
	e.ambient_light_color = Color("e8d8c8")
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.02
	e.ssao_enabled = true
	e.ssao_radius = 0.9
	e.ssao_intensity = 1.6
	e.ssao_power = 1.4
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.15
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("dfd9c2")
	e.fog_depth_begin = 45.0
	e.fog_depth_end = 330.0
	e.fog_depth_curve = 1.0
	e.fog_density = 0.55
	e.fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.22
	e.adjustment_contrast = 1.12
	w.environment = e
	eltern.add_child(w)
