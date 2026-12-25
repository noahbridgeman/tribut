extends Kartenbild
## Enterschlacht: zwei Galeeren Bord an Bord auf offener See, dahinter Flotte und Inseln

const SEE := 0.5  # Höhe der Wasserlinie


func _stimmung() -> Dictionary:
	return {"hoch": -40.0, "seite": -64.0, "sonne": "fff0d0", "kraft": 1.75, "oben": "3f86c0", "mitte": "9fd0dc", "rand": "eef0dc", "grund": "2f7f94", "nebel": "cfe4e4", "nebel_ab": 60.0, "nebel_bis": 330.0}


func _grund() -> Dictionary:
	return {"ohne": true}


func _stoffe() -> void:
	super()
	_b.stoff("deckholz", holz("c59a6a", 1, 0.2, 3.2))
	_b.stoff("planke", holz("8c5f3e", 1, 0.3, 4.0))


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	match art:
		"kiel":
			_q("schwarz", a, b - Vector3(0, 0.02, 0))
		"rumpf":
			_q("planke", a, b)
			var o := _lokal(a, b)
			if b.y > 3.0:
				_lq("rot", o["t"], -o["l"] * 0.5 - 0.01, o["l"] * 0.5 + 0.01, b.y - a.y - 0.62, b.y - a.y - 0.42, -o["w"] * 0.5 - 0.02, o["w"] * 0.5 + 0.02)
				_platte("balken", a, b, b.y - 0.12, b.y, 0.04, 0.02)
			elif b.y > 2.0:  # Lücke am Leck: gesplitterte Bordkante
				for k in 9:
					var x: float = lerpf(-o["l"] * 0.5, o["l"] * 0.5, (k + 0.5) / 9.0)
					_lq("planke", o["t"], x - 0.1, x + 0.1, o["h"] - 0.1, o["h"] + _z.randf_range(0.012, 0.03), -o["w"] * 0.5 - 0.03, o["w"] * 0.5 + 0.03)
			else:
				_platte("balken", a, b, b.y - 0.1, b.y + 0.06, 0.07, 0.03)
		"ramme":
			var s := signf(m.x)
			_b.stab("bronze", Vector3(m.x - s * g.x * 0.5, 0.5, m.z), Vector3(m.x + s * g.x * 0.28, 0.5, m.z), 0.45, 0.32, 8)
			for y: float in [0.24, 0.5, 0.76]:
				_b.stab("bronze", Vector3(m.x + s * g.x * 0.2, 0.5, m.z), Vector3(m.x + s * g.x * 0.5, y, m.z), 0.16, 0.04, 6)
		"deck", "heck":
			_q("deckholz", a, b)
			if art == "heck":
				_platte("balken", a, b, b.y - 0.1, b.y - 0.004, 0.02, 0.01)
		"reling":
			_q("planke", a, b, 0.015)
			_platte("gold", a, b, b.y - 0.1, b.y, 0.03, 0.015)
		"mast":
			_b.stab("balken", Vector3(m.x, a.y, m.z), Vector3(m.x, b.y + 1.0, m.z), g.x * 0.5, g.x * 0.36, 10)
			for y: float in [0.0, 1.1, 2.2]:
				_b.dreh("eisen", [Vector2(g.x * 0.5, 0), Vector2(g.x * 0.54, 0.01), Vector2(g.x * 0.54, 0.09), Vector2(g.x * 0.5, 0.1)], 10, _ort(Vector3(m.x, a.y + y, m.z)))
			_banner(_ort(Vector3(m.x, b.y + 0.9, m.z + 0.12)), 0.8, 1.2, Color("a8302a") if m.x < 0 else Color("2f6f8c"))
			for q: Array in [[9.0, 0.0], [-9.5, 0.0], [0.0, 3.1], [0.0, -3.1]]:  # Taue
				_b.stab("eisen", Vector3(m.x, b.y + 0.6, m.z), Vector3(clampf(m.x + q[0], -19, 19), 3.9, m.z + q[1]), 0.02, 0.02, 4)
		"segel":
			_b.stab("balken", Vector3(m.x, b.y, a.z - 0.4), Vector3(m.x, b.y, b.z + 0.4), 0.11, 0.11, 7)
			var c := [Color("f0e0bf"), Color("a8302a")] if m.x < 0 else [Color("f0e0bf"), Color("2f6f8c")]
			var s := 1.0 if m.x < 0 else -1.0
			for k in 12:
				var z0 := lerpf(a.z, b.z, k / 12.0)
				var z1 := lerpf(a.z, b.z, (k + 1) / 12.0)
				for e in 6:
					var x := func(u: float) -> float: return m.x + s * (sin(u * PI) * 0.36 - 0.17)
					var y0 := lerpf(b.y, a.y, e / 6.0)
					var y1 := lerpf(b.y, a.y, (e + 1) / 6.0)
					_b.viereck("stoff", Vector3(x.call(e / 6.0), y0, z0), Vector3(x.call(e / 6.0), y0, z1), Vector3(x.call((e + 1) / 6.0), y1, z1), Vector3(x.call((e + 1) / 6.0), y1, z0), c[1 if k % 4 == 1 else 0])
		"aufbau":
			_q("planke", a, b - Vector3(0, 0.12, 0), 0.02)
			_platte("dach", a, b, b.y - 0.12, b.y, 0.05, 0.03)
			for x: float in [a.x, b.x]:
				for z: float in [a.z, b.z]:
					_q("balken", Vector3(x - 0.06, a.y, z - 0.06), Vector3(x + 0.06, b.y - 0.13, z + 0.06), 0.01)
			for s: float in [-1.0, 1.0]:
				var x := m.x + s * g.x * 0.5
				_q("dunkels", Vector3(x - 0.03, a.y, m.z - 0.42), Vector3(x + 0.03, a.y + 1.75, m.z + 0.42), 0.01)
				var z := m.z + s * g.z * 0.5
				_q("gold", Vector3(m.x - 0.26, a.y + 1.05, z - 0.03), Vector3(m.x + 0.26, a.y + 1.55, z + 0.03), 0.01)
				_q("schwarz", Vector3(m.x - 0.2, a.y + 1.11, z - 0.034), Vector3(m.x + 0.2, a.y + 1.49, z + 0.034))
		"balliste":
			var s := 1.0 if m.x < 0 else -1.0
			_q("dunkel", a, Vector3(b.x, a.y + 0.55, b.z), 0.02)
			_q("balken", Vector3(a.x + 0.1, a.y + 0.55, m.z - 0.2), Vector3(b.x - 0.1, b.y - 0.25, m.z + 0.2), 0.03)
			_q("holz", Vector3(a.x, b.y - 0.25, m.z - 0.13), Vector3(b.x, b.y - 0.06, m.z + 0.13), 0.02)
			var v := m.x + s * g.x * 0.3
			for e: float in [-1.0, 1.0]:
				_q("eisen", Vector3(v - 0.12, b.y - 0.55, m.z + e * 0.28 - 0.09), Vector3(v + 0.12, b.y, m.z + e * 0.28 + 0.09), 0.02)
				_b.stab("balken", Vector3(v, b.y - 0.18, m.z + e * 0.3), Vector3(v - s * 0.35, b.y - 0.18, m.z + e * g.z * 0.5), 0.05, 0.035, 6)
				_b.stab("farbe", Vector3(v - s * 0.35, b.y - 0.18, m.z + e * g.z * 0.5), Vector3(v - s * 1.0, b.y - 0.05, m.z), 0.012, 0.012, 4, Transform3D.IDENTITY, false, Color("d8c496"))
			_b.stab("holz", Vector3(m.x - s * 0.6, b.y - 0.02, m.z), Vector3(m.x + s * 0.85, b.y - 0.02, m.z), 0.03, 0.03, 6)
		"schildwand":
			var o := _lokal(a, b)
			_lq("dunkels", o["t"], -o["l"] * 0.5, o["l"] * 0.5, 0, o["h"] - 0.05, -0.08, 0.08)
			var n := maxi(3, roundi(o["l"] / 1.1))
			for k in n:
				for s: float in [-1.0, 1.0]:
					var x: float = lerpf(-o["l"] * 0.5, o["l"] * 0.5, (k + 0.5) / n)
					var t: Transform3D = o["t"] * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(x, o["h"] * 0.5, s * 0.1))
					var q := t * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
					var c: Color = [Color("a8302a"), Color("d9a13e"), Color("2f6f8c")][k % 3]
					_b.dreh("farbe", [Vector2(0.52, 0), Vector2(0.47, 0.06), Vector2(0, 0.14)], 16, q, false, 0.0, c)
					_b.dreh("gold", [Vector2(0.54, -0.01), Vector2(0.54, 0.05), Vector2(0.47, 0.07)], 16, q)
					_b.brocken("gold", t * Vector3(0, 0, 0.13), Vector3(0.11, 0.11, 0.05), Transform3D.IDENTITY, 1)
		"taue":
			var r := g.x * 0.5
			var c := Color("cdb283")
			for k in 4:
				var h := g.y / 4.0
				var q := r * (0.98 if k % 2 == 0 else 0.93)
				_b.dreh("farbe", [Vector2(q - 0.22, k * h), Vector2(q, k * h + h * 0.2), Vector2(q, k * h + h * 0.8), Vector2(q - 0.22, (k + 1) * h)], 18, _ort(Vector3(m.x, a.y, m.z)), true, 0.0, c.darkened(0.08 * (k % 2)))
			_b.dreh("farbe", [Vector2(0, g.y * 0.62), Vector2(r * 0.8, g.y * 0.62)], 18, _ort(Vector3(m.x, a.y, m.z)), false, 0.0, c.darkened(0.3))
		"bruecke":
			_q("holzs", a, b + Vector3(0, 0.004, 0), 0.02)
			for x: float in [a.x + 0.06, b.x - 0.06]:
				_q("balken", Vector3(x - 0.07, a.y - 0.06, a.z), Vector3(x + 0.07, b.y + 0.05, b.z), 0.02)
			for s: float in [-1.0, 1.0]:  # Enterhaken
				_b.stab("eisen", Vector3(m.x + s * 0.5, b.y, s * 2.5), Vector3(m.x + s * 0.5, b.y - 0.5, s * 2.95), 0.04, 0.0, 6)
		_:
			super(art, a, b, i)


func _insel(p: Vector3, r: float, h: float) -> void:
	_b.brocken("fern", p, Vector3(r, h, r * 0.7), Transform3D(Basis(Vector3.UP, _z.randf() * 3.0), Vector3.ZERO) if p.length() < 1.0 else Transform3D.IDENTITY, 2, Color("9fb58c").lerp(Color("b9b796"), _z.randf()), 0.24)
	_b.brocken("fern", p + Vector3(r * 0.5, 0, r * 0.2), Vector3(r * 0.6, h * 0.6, r * 0.5), Transform3D.IDENTITY, 1, Color("c8bd9a"), 0.2)


func _fernschiff(p: Vector3, yaw: float, c: Color) -> void:
	var t := _ort(p, yaw)
	_b.dreh("dunkel", [Vector2(0.15, -0.6), Vector2(0.8, 0.2), Vector2(1.0, 1.4), Vector2(0.9, 1.4), Vector2(0, 1.2)], 12, t * Transform3D(Basis.from_scale(Vector3(8.5, 1.4, 2.2)), Vector3.ZERO))
	_b.stab("balken", Vector3(0.5, 1, 0), Vector3(0.5, 11, 0), 0.2, 0.12, 6, t)
	for k in 5:
		var z0 := lerpf(-4.0, 4.0, k / 5.0)
		var z1 := lerpf(-4.0, 4.0, (k + 1) / 5.0)
		_b.viereck("stoff", t * Vector3(0.7, 10.2, z0), t * Vector3(0.7, 10.2, z1), t * Vector3(1.5, 4.0, z1), t * Vector3(1.5, 4.0, z0), Color("f0e2c6") if k % 2 else c)


func _umgebung() -> void:
	var see := PlaneMesh.new()
	see.size = Vector2(700, 700)
	_wasser(see, Vector3(0, SEE, 0), {"flach": "3fa7ae", "fern": "15607c", "himmel": "bfe0e6", "wellen": 1.5})
	_beidseitig(func() -> void:
		# Bug: der Rumpf läuft vor dem Kasten spitz zu
		for s: float in [-1.0, 1.0]:
			var p := [Vector3(13, 0, -6.2 + s * 3.6), Vector3(13, 3.85, -6.2 + s * 3.6), Vector3(14.9, 0.7, -6.2), Vector3(16.0, 4.5, -6.2)]
			if s > 0:
				_b.viereck("planke", p[0], p[2], p[3], p[1])
				_b.dreieck("deckholz", p[1], p[3], Vector3(13, 3.85, -6.2))
			else:
				_b.viereck("planke", p[0], p[1], p[3], p[2])
				_b.dreieck("deckholz", p[1], Vector3(13, 3.85, -6.2), p[3])
			_b.stab("gold", p[1] + Vector3(0, 0.04, 0), p[3] + Vector3(0, 0.04, 0), 0.09, 0.08, 6)
			# Auge am Bug
			var n := Vector3(3.6, 0, s * 3.0).normalized()
			var o := Vector3(14.0, 2.6, -6.2 + s * 2.3) + n * 0.04
			_b.brocken("glatt", o, Vector3(0.36, 0.24, 0.12), Transform3D.IDENTITY, 1)
			_b.brocken("schwarz", o + n * 0.08, Vector3(0.14, 0.14, 0.12), Transform3D.IDENTITY, 1)
		_b.stab("gold", Vector3(16.0, 4.4, -6.2), Vector3(16.5, 5.6, -6.2), 0.13, 0.08, 7)
		_b.brocken("gold", Vector3(16.6, 5.7, -6.2), Vector3(0.26, 0.2, 0.16), Transform3D.IDENTITY, 1)
		# Heck: geschwungener Schwanenhals hinter dem Achterdeck
		var vor := Vector3(-20.0, 3.6, -6.2)
		for k in range(1, 10):
			var u := k / 9.0
			var q := Vector3(-20.0 - sin(u * 2.2) * 1.5 + u * u * 2.6, 3.6 + u * 3.6 - maxf(0.0, u - 0.7) * 3.0, -6.2)
			_b.stab("planke" if k < 5 else "gold", vor, q, 0.62 * (1.0 - u) + 0.14, 0.62 * (0.9 - u) + 0.16, 7)
			vor = q
		_b.brocken("rot", Vector3(-20.3, 2.2, -6.2), Vector3(0.6, 1.9, 3.1), Transform3D.IDENTITY, 1)
		# Riemen an der Außenseite
		for k in 15:
			var x := -16.0 + k * 1.75
			_b.stab("balken", Vector3(x, 1.75, -9.8), Vector3(x - 1.0, 0.25, -13.2), 0.05, 0.05, 5)
			_b.kasten("holz", Vector3(-0.13, 0, -0.03), Vector3(0.13, 1.0, 0.03), Transform3D(Basis(Vector3(1, 0, 0), Vector3(0.28, 0.42, 0.95).normalized(), Vector3(0, -0.9, 0.4).normalized()).orthonormalized(), Vector3(x - 1.15, 0.02, -13.75)))
		# Schaum am Rumpf
		for k in 60:
			var x := _z.randf_range(-20, 15)
			_b.brocken("schnee", Vector3(x, SEE - 0.01, -9.86 - _z.randf() * 0.25 if k % 2 else -2.5 + _z.randf() * 0.2), Vector3(_z.randf_range(0.2, 0.7), 0.035, 0.14), Transform3D.IDENTITY, 0)
		# treibendes Holz
		for k in 5:
			var q := Vector3(_z.randf_range(-17, 17), SEE, _z.randf_range(-1.6, 1.6) if k < 2 else _z.randf_range(-19, -14.5))
			_b.kasten("holz", Vector3(-0.9, -0.06, -0.14), Vector3(0.9, 0.07, 0.14), _ort(q, _z.randf() * 3.0))
		for q: Array in [[-70.0, -58.0, 0.5], [-28.0, -92.0, -0.3], [34.0, -76.0, 0.2], [82.0, -40.0, 0.8]]:
			_fernschiff(Vector3(q[0], SEE, q[1]), q[2], Color("a8302a") if q[0] < 0 else Color("2f6f8c"))
		for q: Array in [[-150.0, -120.0, 38.0, 20.0], [30.0, -210.0, 60.0, 28.0], [170.0, -70.0, 30.0, 15.0]]:
			_insel(Vector3(q[0], -1, q[1]), q[2], q[3]))
