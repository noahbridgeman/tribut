extends Kartenbild
## Toskana: zwei Landhäuser an einer Piazza, Reben, Oliven und Heu in warmer Nachmittagssonne


func _stimmung() -> Dictionary:
	return {"himmel": "abend", "hoch": -36.0, "seite": -28.0, "sonne": "ffdda6", "kraft": 1.75, "oben": "5a9cc8", "mitte": "b4d6d8", "rand": "f8e4ba", "grund": "9a9a58", "nebel": "ead9b4", "nebel_ab": 40.0, "nebel_bis": 280.0}


func _grund() -> Dictionary:
	return {"art": 0, "platte": "dcbf98", "ritze": "9a8a5c", "wiese": "9fb053", "fleck": "c9b268", "feld": Vector2(22.4, 11.4), "platz": 7.2}


func _stoffe() -> void:
	super()
	_b.stoff("wand", stein("eec58c", "e0b478", Vector2(3.3, 2.1), 0.02, 0.001, 0.92, "putz", 2.8, 1.2))
	_b.stoff("feld", stein("cbb48c", "94815e", Vector2(0.55, 0.24), 0.0, 0.0, 0.92, "bruchstein", 1.7, 1.0))
	_b.stoff("fliese", stein("c98a5c", "a46a42", Vector2(0.4, 0.4), 0.14, 0.008, 0.7, "ton", 1.2, 0.7))


func _blueten(p: Vector3, r: Vector3, n: int, farben: Array) -> void:
	for k in n:
		var q := p + Vector3(_z.randf_range(-r.x, r.x), _z.randf_range(-r.y, r.y), _z.randf_range(-r.z, r.z))
		_blatt(q, Vector3(0, 0.6, 0) + (q - p), _z.randf_range(0.06, 0.1))
		if k % 3 == 0:
			_b.brocken("farbe", q + Vector3(_z.randf_range(-0.05, 0.05), 0.04, _z.randf_range(-0.05, 0.05)), Vector3.ONE * 0.05, Transform3D.IDENTITY, 0, farben[k % farben.size()])


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	match art:
		"mauer":
			_q("feld", a, b)
			_platte("dach", a, b, b.y - 0.07, b.y + 0.03, 0.09, 0.03)
		"haus":
			_q("wand", a, b)
			if a.y < 0.1 and b.y > 1.5:
				_platte("feld", a, b, 0, 0.42, 0.022)
			if b.y < 1.5 or absf(b.y - 3.86) < 0.01:  # Fensterbank
				_platte("travertin", a, b, b.y - 0.07, b.y + 0.004, 0.045, 0.012)
			elif a.y > 2.0 and a.y < 2.3 or a.y > 4.8:  # Sturz
				_platte("balken", a, b, a.y - 0.004, a.y + 0.13, 0.02)
		"boden":
			_q("dunkel", a, b - Vector3(0, 0.03, 0))
			_q("fliese", Vector3(a.x + 0.26, b.y - 0.03, a.z + 0.26), Vector3(b.x - 0.26, b.y, b.z - 0.26))
			for k in 8:
				var x := lerpf(a.x + 0.6, b.x - 0.6, k / 7.0)
				_q("balken", Vector3(x - 0.07, a.y - 0.15, a.z + 0.25), Vector3(x + 0.07, a.y + 0.004, b.z - 0.25))
		"balkon":
			_q("travertin", a, b, 0.02)
			var s := signf(m.x) * -1.0
			for k in 2:
				var z := lerpf(a.z + 0.3, b.z - 0.3, float(k))
				_b.stab("travertin", Vector3(m.x - s * 0.4, a.y - 0.45, z), Vector3(m.x + s * 0.35, a.y, z), 0.07, 0.09, 6)
			for k in 11:  # niedrige Blumenkästen statt hoher Brüstung
				var z := lerpf(a.z + 0.05, b.z - 0.05, k / 10.0)
				_blueten(Vector3(m.x + s * 0.4, b.y + 0.05, z), Vector3(0.05, 0.05, 0.1), 5, [Color("d8567c"), Color("e8734a")])
		"aussentreppe":
			_q("feld", a + Vector3(0.006, 0, 0), b - Vector3(0.006, 0.06, 0))
			_platte("travertin", a, b, b.y - 0.06, b.y, 0.025, 0.012)
		"hausdach":
			_q("dunkel", a, b, 0.01)
			_dach("dach", a - Vector3(0.1, 0, 0.1), b + Vector3(0.1, 0, 0.1), b.y, b.y + 1.25, false, "wand")
			for x: float in [a.x + 0.1, b.x - 0.1]:
				var u := x + signf(x - m.x) * 0.03
				_b.dreieck("wand", Vector3(u, b.y, a.z), Vector3(u, b.y + 1.2, m.z), Vector3(u, b.y, b.z))
				_b.dreieck("wand", Vector3(u, b.y, b.z), Vector3(u, b.y + 1.2, m.z), Vector3(u, b.y, a.z))
			_q("wand", Vector3(m.x - 1.9, b.y, m.z + 0.9), Vector3(m.x - 1.2, b.y + 1.7, m.z + 1.6), 0.02)
			_q("dach", Vector3(m.x - 2.0, b.y + 1.7, m.z + 0.8), Vector3(m.x - 1.1, b.y + 1.85, m.z + 1.7), 0.03)
		"first":
			pass
		"brunnen":
			var r := g.x * 0.5
			_b.dreh("travertin", [Vector2(r * 0.98, 0), Vector2(r * 0.94, 0.1), Vector2(r * 0.94, b.y - 0.14), Vector2(r, b.y - 0.1), Vector2(r, b.y), Vector2(r * 0.8, b.y), Vector2(r * 0.8, 0.3)], 20, _ort(Vector3(m.x, 0, m.z)))
			var p := CylinderMesh.new()
			p.top_radius = r * 0.81
			p.bottom_radius = r * 0.81
			p.height = 0.02
			_wasser(p, Vector3(m.x, b.y - 0.12, m.z), {"deckt": 0.85, "wellen": 1.6})
		"brunnensaeule":
			_saeule(m.x, m.z, a.y - 0.4, g.y - 0.05, 0.24, 16)
			_b.dreh("marmor", [Vector2(0.12, 0), Vector2(0.44, 0.22), Vector2(0.45, 0.28), Vector2(0, 0.24)], 16, _ort(Vector3(m.x, b.y - 0.45, m.z)))
			_b.brocken("glatt", Vector3(m.x, b.y - 0.08, m.z), Vector3(0.16, 0.2, 0.16), Transform3D.IDENTITY, 1)
		"karren":
			_karren(a, b, false, "obst")
		"reben":
			var o := _lokal(a, b)
			var t: Transform3D = o["t"]
			_lq("dunkel", t, -o["l"] * 0.5, o["l"] * 0.5, 0, 0.3, -0.12, 0.12)
			for k in 4:
				var x: float = lerpf(-o["l"] * 0.5 + 0.06, o["l"] * 0.5 - 0.06, k / 3.0)
				_b.stab("balken", Vector3(x, 0, 0), Vector3(x, o["h"] + 0.08, 0), 0.045, 0.04, 6, t)
			_lq("laub", t, -o["l"] * 0.5 + 0.05, o["l"] * 0.5 - 0.05, 0.3, o["h"] - 0.06, -0.15, 0.15, 0.08, Color("24401a"))
			for k in int(o["l"] * 85.0):
				var s := 1.0 if k % 2 else -1.0
				var p := t * Vector3(_z.randf_range(-0.5, 0.5) * o["l"], _z.randf_range(0.2, o["h"]), s * _z.randf_range(0.14, 0.27))
				_blatt(p, t.basis * Vector3(0, 0.4, s), _z.randf_range(0.1, 0.16))
				if k % 17 == 0:
					for e in 6:
						_b.brocken("farbe", p + Vector3(_z.randf_range(-0.05, 0.05), -0.05 - e * 0.028, _z.randf_range(-0.05, 0.05)), Vector3.ONE * 0.035, Transform3D.IDENTITY, 0, Color("6a3a72"))
		"feldstein":
			_q("feld", a, b, 0.05)
			_platte("travertin", a, b, b.y - 0.06, b.y, 0.03, 0.02)
		"heu":
			if g.x > 2.0:
				var h := g.x * 0.5
				_heu(_ort(Vector3(a.x + h * 0.5, 0, m.z)), h * 0.5 - 0.01, g.z * 0.5, g.y)
				_heu(_ort(Vector3(b.x - h * 0.5, 0, m.z)), h * 0.5 - 0.01, g.z * 0.5, g.y)
			else:
				_heu(_ort(Vector3(m.x, 0, m.z)), g.x * 0.5, g.z * 0.5, g.y)
		"olive":
			var p := Vector3(m.x, 0, m.z)
			_b.dreh("stamm", [Vector2(g.x * 0.6, 0), Vector2(g.x * 0.44, 0.3), Vector2(g.x * 0.34, 1.1), Vector2(g.x * 0.42, b.y)], 7, _ort(p, _z.randf()), false, 0.16)
			for k in 5:
				var w := TAU * k / 5.0 + _z.randf()
				var q := p + Vector3(cos(w) * 0.75, b.y + 0.75 + _z.randf() * 0.4, sin(w) * 0.75)
				_b.stab("stamm", p + Vector3(0, b.y - 0.15, 0), q, 0.09, 0.05, 5)
				Gruen.wolke(_b, Gruen.LAUB, q, Vector3(0.95, 0.62, 0.95), 30, 0.36, Color("a3b088").lerp(Color("8a9a74"), _z.randf()).srgb_to_linear(), _z, 0.35)
		_:
			super(art, a, b, i)


func _umgebung() -> void:
	_beidseitig(func() -> void:
		# Fensterläden und Blumen an der Piazza
		for q: Array in [[1.05, 2.1, 0.7, 2.4]]:
			for z: float in [q[2] - 0.32, q[3] + 0.32]:
				_q("farbe", Vector3(-7.0, q[0], z - 0.3), Vector3(-6.95, q[1], z + 0.3), 0.008)
				_b.kasten("farbe", Vector3(-7.0, q[0] + 0.05, z - 0.25), Vector3(-6.935, q[1] - 0.05, z + 0.25), Transform3D.IDENTITY, 0.008, Color("5f8f86"))
		for z: float in [-2.15, 2.15]:
			_b.kasten("farbe", Vector3(-7.0, 2.95, z - 0.24), Vector3(-6.94, 4.8, z + 0.24), Transform3D.IDENTITY, 0.008, Color("5f8f86"))
		_blueten(Vector3(-6.93, 1.1, 1.55), Vector3(0.05, 0.08, 0.8), 34, [Color("e0709a"), Color("f0c04a"), Color("d8463c")])
		for k in 90:  # Bougainvillea rankt an der Ecke hoch
			var y := _z.randf_range(0.2, 5.0)
			var p := Vector3(-6.95, y, -2.95 + _z.randf_range(-0.2, 0.34) + sin(y * 2.0) * 0.1)
			_blatt(p, Vector3(1, 0.3, 0), 0.09)
			if k % 2:
				_blatt_farbe(p + Vector3(0.03, 0, 0.06), Vector3(1, 0.3, 0), 0.08, Color("d8567c").lerp(Color("b83f78"), _z.randf()))
		_q("rot", Vector3(-12.4, 2.861, -1.2), Vector3(-9.6, 2.872, 1.2))  # Teppich im Obergeschoss
		_q("farbe", Vector3(-12.1, 2.872, -0.9), Vector3(-9.9, 2.878, 0.9))
		_q("fliese", Vector3(-13.74, 0.004, -2.94), Vector3(-7.26, 0.012, 2.94))
		for k in 110:
			var p := Vector3(_z.randf_range(-21.5, -8), 0, _z.randf_range(-10.6, 10.6))
			if (p.x < -14.5 or absf(p.z) > 3.6) and karte.hoechste(p.x, 0.02, p.z, 1.0, 0.15) < 0.0:
				if k % 5 == 0:
					_blueten(p + Vector3(0, 0.1, 0), Vector3(0.12, 0.05, 0.12), 6, [Color("e8d04a"), Color("d8463c"), Color("f2ede0")])
				else:
					_gras(p, 0.24, Color("b9c062"), Color("8ba04a"))
		_kette(Vector3(-6.6, 5.0, -2.8), Vector3(6.6, 5.0, 2.8), 0.9, 26)
		_kette(Vector3(-6.6, 5.0, 2.8), Vector3(0.0, 4.4, 10.9), 0.8, 18)
		for k in 9:
			_zypresse(Vector3(-20.0 + k * 5.0 + _z.randf(), 0, -13.6 - _z.randf() * 2.0), _z.randf_range(8, 12))
		for q: Array in [[-30.0, 6.0, 0.4], [-32.0, -9.0, 0.9], [-16.0, -23.0, 0.1], [9.0, -26.0, -0.2]]:
			_haus(_ort(Vector3(q[0], 0, q[1]), q[2] + (PI / 2 if q[0] < -25 else 0.0)), 9, 6.5, 6.2, "wand", Color(1.0, 0.94, 0.88))
		for k in 16:
			var w := _z.randf_range(PI, TAU)
			var p := Vector3(cos(w) * 44.0, 0, sin(w) * 34.0) * _z.randf_range(0.9, 1.5)
			_pinie(p, _z.randf_range(8, 11)))
	# Campanile
	_q("ziegel", Vector3(26, 0, -30), Vector3(30.5, 21, -25.5), 0.04)
	_q("travertin", Vector3(25.7, 21, -30.3), Vector3(30.8, 21.6, -25.2), 0.06)
	for x: float in [26.3, 30.2]:
		for z: float in [-29.7, -25.8]:
			_q("ziegel", Vector3(x - 0.4, 21.6, z - 0.4), Vector3(x + 0.4, 25, z + 0.4))
	_b.dreh("bronze", [Vector2(0.9, 22.4), Vector2(0.6, 23.0), Vector2(0.45, 23.9), Vector2(0, 24.1)], 12, _ort(Vector3(28.25, 0, -27.75)))
	_q("travertin", Vector3(25.7, 25, -30.3), Vector3(30.8, 25.5, -25.2), 0.05)
	_b.dreh("dach", [Vector2(3.6, 25.5), Vector2(0, 28.6)], 4, _ort(Vector3(28.25, 0, -27.75), PI / 4))
	_huegel([[90.0, 13.0, "b3ba66"], [135.0, 24.0, "a5b878"], [200.0, 42.0, "a6c2ae"]])


func _blatt_farbe(p: Vector3, n: Vector3, r: float, c: Color) -> void:
	n = (n + Vector3(_z.randf_range(-0.5, 0.5), _z.randf_range(-0.3, 0.5), _z.randf_range(-0.5, 0.5))).normalized()
	var x := n.cross(Vector3.UP).normalized() * r
	var y := x.cross(n)
	_b.dreieck("laub", p - y, p + x, p + y, c)
	_b.dreieck("laub", p - y, p + y, p - x, c)
	_b.dreieck("laub", p - y, p + y, p + x, c)
	_b.dreieck("laub", p - y, p - x, p + y, c)
