extends Kartenbild
## Badehaus: rundes Becken unter offenem Ziegeldach, Dampfräume, Terrassen zum Meer


func _stimmung() -> Dictionary:
	return {"hoch": -48.0, "seite": -34.0, "sonne": "fff0cc", "kraft": 1.7, "oben": "4793cc", "mitte": "a4d6e0", "rand": "f2efd8", "grund": "4f9aa8", "nebel": "d5e6e2", "nebel_ab": 50.0}


func _grund() -> Dictionary:
	return {"art": 4, "platte": "eadfc8", "ritze": "a8987c", "fleck": "a9c4bc", "wiese": "b5bd78", "feld": Vector2(40, 40), "flaeche": Vector2(41.0, 27.8)}


func _stoffe() -> void:
	super()
	_b.stoff("kachel", stein("4f97a4", "dfe8dc", Vector2(0.24, 0.24), 0.16, 0.009, 0.2, "marmor", 1.5, 0.5))
	_b.stoff("wiese", stein("aab56a", "97a45c", Vector2(9, 9), 0.05, 0.001, 1.0, "sand", 1.2, 1.0))


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	match art:
		"bwand":
			_q("putz", a, b)
			if a.y < 0.1:
				_platte("kachel", a, b, 0.12, 1.25, 0.015)
				_platte("marmor", a, b, 1.25, 1.36, 0.03, 0.01)
				_platte("marmor", a, b, 0, 0.12, 0.03)
			else:
				_platte("marmor", a, b, a.y - 0.004, a.y + 0.2, 0.03, 0.015)
			if b.y > 3.9:
				_platte("dach", a, b, b.y - 0.06, b.y + 0.05, 0.1, 0.04)
		"balustrade":
			_q("marmor", Vector3(a.x, b.y - 0.14, a.z), b, 0.03)
			_q("marmor", a, Vector3(b.x, 0.14, b.z), 0.02)
			_q("putz", Vector3(a.x, 0.14, m.z - 0.07), Vector3(b.x, b.y - 0.14, m.z + 0.07))
			var n := int(g.x / 0.45)
			for k in n:
				var x := lerpf(a.x + 0.2, b.x - 0.2, float(k) / (n - 1))
				_b.dreh("glatt", [Vector2(0.09, 0.14), Vector2(0.11, 0.2), Vector2(0.17, 0.36), Vector2(0.08, 0.62), Vector2(0.12, 0.81)], 8, _ort(Vector3(x, 0, m.z)), true)
		"beckenrand":
			pass  # als runder Ring gezeichnet
		"brunnenfuss":
			var r := g.x * 0.5
			_b.dreh("marmor", [Vector2(r, 0), Vector2(r, 0.5), Vector2(r * 0.8, 0.6), Vector2(r * 0.72, b.y - 0.25), Vector2(r * 0.98, b.y - 0.1), Vector2(r * 0.98, b.y), Vector2(0, b.y)], 20, _ort(Vector3(m.x, 0, m.z)))
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.85, 0.96, 1.0, 0.6)
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			s.roughness = 0.1
			_b.stoff("strahl", s)
			for k in 8:  # Wasserstrahlen im Bogen
				var w := TAU * k / 8.0
				var d := Vector3(cos(w), 0, sin(w))
				var vor := d * r * 0.9 + Vector3(0, b.y - 0.15, 0)
				for e in range(1, 9):
					var u := e / 8.0
					var q := d * (r * 0.9 + u * 1.7) + Vector3(0, b.y - 0.15 + u * 0.9 - u * u * 1.72, 0)
					_b.stab("strahl", vor, q, 0.03 + u * 0.02, 0.032 + u * 0.02, 5)
					vor = q
		"brunnenfigur":
			_statue(Vector3(m.x, a.y, m.z), 0.0, "medusa", Color("dcd6c8"), 1.1)
		"decke":
			_q("putz", a, b)
			_dach("dach", a - Vector3(0.25, 0, 0.25), b + Vector3(0.25, 0, 0.25), b.y, b.y + 1.7, false, "putz")
		"ofen":
			var s := -signf(m.z) * -1.0 if m.z < 0 else -1.0
			_q("ziegel", a, b - Vector3(0, 0.1, 0))
			_platte("marmor", a, b, b.y - 0.1, b.y, 0.04, 0.02)
			var z := b.z if s > 0 else a.z
			_q("schwarz", Vector3(m.x - 0.34, 0.12, z - 0.015), Vector3(m.x + 0.34, 0.68, z + 0.015))
			_q("licht", Vector3(m.x - 0.28, 0.13, z - 0.02), Vector3(m.x + 0.28, 0.26, z + 0.02))
			_lampe(Vector3(m.x, 0.7, z + s * 0.5), "ff8a3c", 4.5, 1.6, true)
		"liege":
			var o := _lokal(a, b)
			var t: Transform3D = o["t"]
			_lq("marmor", t, -o["l"] * 0.5, o["l"] * 0.5, 0, o["h"] - 0.12, -o["w"] * 0.5 + 0.05, o["w"] * 0.5 - 0.05, 0.02)
			_b.kasten("farbe", Vector3(-o["l"] * 0.5, o["h"] - 0.12, -o["w"] * 0.5), Vector3(o["l"] * 0.5, o["h"], o["w"] * 0.5), t, 0.05, Color("3f8f9c") if i % 2 else Color("c9503a"))
			_b.kasten("farbe", Vector3(-o["l"] * 0.5 + 0.05, o["h"] - 0.02, -o["w"] * 0.42), Vector3(-o["l"] * 0.5 + 0.45, o["h"] + 0.1, o["w"] * 0.42), t, 0.06, Color("f3ead6"))
		"pflanztrog":
			_q("ton", a, Vector3(b.x, b.y - 0.2, b.z), 0.05)
			_q("ton", Vector3(a.x - 0.03, b.y - 0.2, a.z - 0.03), Vector3(b.x + 0.03, b.y, b.z + 0.03), 0.04)
			for k in 60:
				_blatt(Vector3(_z.randf_range(a.x, b.x), b.y + _z.randf_range(0.0, 0.16), _z.randf_range(a.z, b.z)), Vector3.UP, 0.11)
		"palmstamm":
			_palme(Vector3(m.x, a.y - 0.1, m.z), b.y - a.y + 0.1, g.x * 0.5)
		"trennwand":
			_q("kachel", a, b - Vector3(0, 0.1, 0))
			_platte("marmor", a, b, b.y - 0.1, b.y, 0.04, 0.02)
			_platte("marmor", a, b, 0, 0.14, 0.03, 0.01)
		"wanne":
			var o := _lokal(a, b)
			var t: Transform3D = o["t"]
			var l: float = o["l"] * 0.5
			var w: float = o["w"] * 0.5
			_lq("marmor", t, -l, l, 0, 0.62, -w, w, 0.05)
			for s: float in [-1.0, 1.0]:
				_lq("marmor", t, -l, l, 0.6, o["h"], s * (w - 0.06) - 0.06, s * (w - 0.06) + 0.06, 0.03)
				_lq("marmor", t, s * (l - 0.06) - 0.06, s * (l - 0.06) + 0.06, 0.6, o["h"], -w + 0.11, w - 0.11, 0.03)
				_b.brocken("bronze", t * Vector3(0, 0.45, s * (w + 0.01)), Vector3(0.11, 0.13, 0.05), Transform3D.IDENTITY, 1)
			var q := PlaneMesh.new()
			q.size = Vector2(l * 2.0 - 0.2, w * 2.0 - 0.2)
			var n := _wasser(q, m + Vector3(0, o["h"] * 0.5 - 0.09, 0), {"deckt": 0.8, "wellen": 0.6})
			n.rotation.y = PI / 2 if o["quer"] else 0.0
		"regal":
			for s: float in [-1.0, 1.0]:
				_q("holzs", Vector3(m.x + s * (g.x * 0.5 - 0.04) - 0.04, 0, a.z), Vector3(m.x + s * (g.x * 0.5 - 0.04) + 0.04, b.y, b.z), 0.01)
			_q("dunkels", Vector3(a.x + 0.08, 0.02, m.z - 0.04), Vector3(b.x - 0.08, b.y - 0.02, m.z + 0.04))
			for k in 5:
				var y := lerpf(0.05, b.y - 0.07, k / 4.0)
				_q("holz", Vector3(a.x + 0.08, y, a.z), Vector3(b.x - 0.08, y + 0.07, b.z), 0.01)
				if k < 4:
					for s: float in [-1.0, 1.0]:  # Tücher und Krüge füllen die Fächer
						for e in 3:
							var c: Color = [Color("f3ead6"), Color("c9503a"), Color("5f9fa4"), Color("e2b25a")][(k + e + i) % 4]
							var x := lerpf(a.x + 0.28, b.x - 0.28, e / 2.0)
							_b.kasten("farbe", Vector3(x - 0.17, y + 0.07, m.z + s * 0.27 - 0.2), Vector3(x + 0.17, y + 0.2 + 0.08 * ((k + e) % 3), m.z + s * 0.27 + 0.2), Transform3D.IDENTITY, 0.04, c)
		_:
			super(art, a, b, i)


func _palme(p: Vector3, h: float, r: float) -> void:
	for k in 9:
		var y0 := h * k / 9.0
		_b.dreh("stamm", [Vector2(r * 0.95, y0), Vector2(r * 1.08, y0 + h / 9.0 - 0.02), Vector2(r * 0.8, y0 + h / 9.0)], 8, _ort(p, k * 0.3))
	var o := p + Vector3(0, h, 0)
	for k in 11:
		var w := TAU * k / 11.0 + _z.randf() * 0.3
		var d := Vector3(cos(w), 0, sin(w))
		var q := d.cross(Vector3.UP)
		var vor := o
		var br := 0.0
		var c := Color("6f9a4c").lerp(Color("54803f"), _z.randf())
		for e in range(1, 6):
			var u := e / 5.0
			var n := o + d * (1.75 * u) + Vector3(0, 0.62 * sin(u * 2.3) - u * u * 0.75, 0)
			var bn := 0.26 * sin(minf(1.0, u * 1.02) * PI) + 0.03
			_b.viereck("laub", vor - q * br - Vector3(0, br * 0.5, 0), vor, n, n - q * bn - Vector3(0, bn * 0.5, 0), c)
			_b.viereck("laub", vor, vor + q * br - Vector3(0, br * 0.5, 0), n + q * bn - Vector3(0, bn * 0.5, 0), n, c.lightened(0.05))
			vor = n
			br = bn


func _ring(id: String, r0: float, r1: float, y0: float, y1: float, n := 40, ton := Color.WHITE) -> void:
	_b.dreh(id, [Vector2(r1, y0), Vector2(r1, y1), Vector2(r0, y1), Vector2(r0, y0), Vector2(r1, y0)], n, Transform3D.IDENTITY, false, 0.0, ton)


func _umgebung() -> void:
	# Becken: Rand, Wasser, darüber Ziegeldach mit offener Mitte und Weinranken
	_ring("marmor", 4.4, 5.1, 0.0, 0.42, 48)
	_ring("kachel", 4.38, 4.42, 0.0, 0.36, 48)
	var c := CylinderMesh.new()
	c.top_radius = 4.4
	c.bottom_radius = 4.4
	c.height = 0.02
	c.radial_segments = 48
	_wasser(c, Vector3(0, 0.3, 0), {"deckt": 0.55, "wellen": 1.2, "flach": "6fc4c4", "fern": "2f8f9c"})
	_ring("marmor", 6.55, 7.25, 4.4, 4.8, 40)
	_b.dreh("dach", [Vector2(8.0, 4.78), Vector2(5.9, 5.7)], 40)
	_b.dreh("dunkel", [Vector2(5.9, 5.66), Vector2(8.0, 4.74)], 40)
	for k in 10:  # Balken der Pergola
		var w := TAU * k / 10.0
		var d := Vector3(cos(w), 0, sin(w))
		_b.stab("balken", d * 6.2 + Vector3(0, 5.4, 0), d * 2.2 + Vector3(0, 5.75, 0), 0.07, 0.06, 6)
		var e := Vector3(cos(w + TAU / 10.0), 0, sin(w + TAU / 10.0))
		for r: float in [2.4, 4.2]:
			_b.stab("balken", d * r + Vector3(0, 5.74, 0), e * r + Vector3(0, 5.74, 0), 0.045, 0.045, 5)
			for n in 14:
				_blatt(d.lerp(e, _z.randf()) * r + Vector3(_z.randf_range(-0.3, 0.3), 5.75 - _z.randf() * 0.35, _z.randf_range(-0.3, 0.3)), Vector3.UP, 0.15)
	_beidseitig(func() -> void:
		var becken := PlaneMesh.new()  # Becken im Dampfraum
		becken.size = Vector2(3.6, 2.8)
		_wasser(becken, _b.lage * Vector3(-14.8, 0.28, -9.7), {"deckt": 0.6, "wellen": 0.8, "flach": "7fd0c8", "fern": "3f9f9c"})
		for q: Array in [[-16.72, -16.6, -11.22, -8.18], [-13.0, -12.88, -11.22, -8.18], [-16.6, -13.0, -11.22, -11.1], [-16.6, -13.0, -8.3, -8.18]]:
			_q("marmor", Vector3(q[0], 0, q[2]), Vector3(q[1], 0.32, q[3]), 0.02)
		_lampe(Vector3(-14.8, 2.4, -9.6), "ffc890", 7.5, 1.2)
		# Land hinter den Wänden, zur Terrasse hin fällt es ins Meer ab
		_q("wiese", Vector3(-280, -6, -280), Vector3(0.6, -0.01, -13.9))
		_q("wiese", Vector3(-280, -6, -13.9), Vector3(-20.5, -0.012, 13.9))
		_q("fels", Vector3(-1, -6, -13.88), Vector3(20.6, -0.02, -13.3))
		# Klippen, Pinien und Küste vor der Terrasse
		for k in 16:
			var x := -8.0 + k * 3.4
			var h := _z.randf_range(1.6, 3.0)
			_b.brocken("fels", Vector3(x, -2.6, -17.4 - _z.randf() * 1.6), Vector3(2.4, h, 1.9), Transform3D.IDENTITY, 1, Color("d8c8a8"), 0.2)
		for q: Array in [[-6.0, -20.0], [-12.0, -24.0], [-20.0, -19.5], [-27.0, -26.0], [-26.0, -8.0], [-30.0, 4.0]]:
			_pinie(Vector3(q[0], 0, q[1]), _z.randf_range(8, 11))
		for k in 7:
			_zypresse(Vector3(-23.0 - _z.randf() * 2.0, 0, -12.0 + k * 3.9), _z.randf_range(8, 11))
		_b.brocken("fern", Vector3(95, -4, -120), Vector3(34, 17, 20), Transform3D.IDENTITY, 2, Color("a5b88f"), 0.22)
		_b.brocken("fern", Vector3(170, -4, -60), Vector3(28, 12, 20), Transform3D.IDENTITY, 2, Color("b6bf9c"), 0.22)
		for y: float in [0.0, 0.14, 0.28]:  # Treppchen auf die Terrasse
			_q("marmor", Vector3(9.4, 0, -9.0), Vector3(11.6, 0.42 - y, -8.72 + y * 1.4), 0.015))
	var meer := PlaneMesh.new()
	meer.size = Vector2(700, 700)
	_wasser(meer, Vector3(0, -3.0, 0), {"flach": "46aab0", "fern": "17667f", "himmel": "bfe0e6"})
	_huegel([[200.0, 14.0, "b0c092"], [260.0, 30.0, "a9c8c8"]])
