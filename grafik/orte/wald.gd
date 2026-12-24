extends Kartenbild
## Römerlager im Wald: Felsentor in der Mitte, Wachtürme, Palisade, schräges Licht durch die Kronen


func _stimmung() -> Dictionary:
	return {"hoch": -42.0, "seite": 52.0, "sonne": "ffe0a4", "kraft": 2.1, "oben": "7fb3c4", "mitte": "b9d8cc", "rand": "e9ecc8", "grund": "6f8050",
		"nebel": "b9d3bd", "nebel_ab": 12.0, "nebel_bis": 120.0, "nebel_dicht": 0.7, "umlicht": 1.15, "belichtung": 1.1}


func _grund() -> Dictionary:
	return {"art": 2, "platte": "8f7552", "ritze": "c0803c", "fleck": "8da053", "wiese": "7f9450", "feld": Vector2(60, 60)}


func _stoffe() -> void:
	super()
	_b.stoff("blockholz", holz("9a7650", 1, 0.3, 40.0))


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	match art:
		"felswand":
			if g.x > g.z:
				var x := a.x
				while x < b.x - 0.2:
					var l := minf(_z.randf_range(1.4, 2.9), b.x - x)
					var c := Color.WHITE.lerp(Color(0.84, 0.86, 0.8), _z.randf())
					var hinten := _z.randf_range(0.3, 1.4) * signf(m.z)
					_q2("fels", Vector3(x, 0, minf(a.z, a.z + hinten)), Vector3(x + l, b.y + _z.randf_range(0.0, 0.9), maxf(b.z, b.z + hinten)), 0.2, c)
					x += l
			else:
				var s := signf(m.x)
				var z := a.z
				while z < b.z:
					var h := b.y + _z.randf_range(-0.05, 0.25)
					var p := Vector3(m.x - s * 0.05, 0, z + 0.2)
					_b.stab("stamm", p, p + Vector3(0, h, 0), 0.2, 0.19, 8, Transform3D.IDENTITY, false, Color.WHITE.lerp(Color(0.8, 0.8, 0.8), _z.randf()))
					_b.stab("stamm", p + Vector3(0, h, 0), p + Vector3(0, h + 0.35, 0), 0.19, 0.0, 8)
					z += 0.4
				for y: float in [0.9, 2.6]:
					_q("balken", Vector3(m.x - 0.27, y, a.z), Vector3(m.x + 0.27, y + 0.16, b.z))
		"fels":
			_fels(a, b, "fels", Color(1.02, 1.0, 0.95), 8)
			for k in 26:  # Moos obenauf
				_b.brocken("laub", Vector3(_z.randf_range(a.x + 0.3, b.x - 0.3), b.y - 0.03, _z.randf_range(a.z + 0.3, b.z - 0.3)), Vector3(0.34, 0.06, 0.3), Transform3D.IDENTITY, 0, Color("7f9c48").lerp(Color("5f7f3c"), _z.randf()))
		"zelt":
			var w := g.x * 0.5
			var c := Color("d8bd8c")
			for s: float in [-1.0, 1.0]:
				var u := [Vector3(m.x + s * w, 0, a.z), Vector3(m.x + s * w, 0, b.z), Vector3(m.x + s * w * 0.97, 1.15, b.z), Vector3(m.x + s * w * 0.97, 1.15, a.z), Vector3(m.x, 2.05, a.z), Vector3(m.x, 2.05, b.z)]
				_b.viereck("stoff", u[0], u[1], u[2], u[3], c)
				_b.viereck("stoff", u[3], u[2], u[5], u[4], c.lightened(0.08))
				var z := b.z if s > 0 else a.z  # Stirnseiten mit Eingang
				_b.viereck("stoff", Vector3(m.x - w, 0, z), Vector3(m.x - w * 0.97, 1.15, z), Vector3(m.x + w * 0.97, 1.15, z), Vector3(m.x + w, 0, z), c.darkened(0.08))
				_b.dreieck("stoff", Vector3(m.x - w * 0.97, 1.15, z), Vector3(m.x, 2.05, z), Vector3(m.x + w * 0.97, 1.15, z), c.darkened(0.08))
				_b.dreieck("schwarz", Vector3(m.x - s * 0.3, 0, z + s * 0.012), Vector3(m.x, 1.5, z + s * 0.012), Vector3(m.x + s * 0.3, 0, z + s * 0.012))
				_b.stab("balken", Vector3(m.x, 0, z + s * 0.05), Vector3(m.x, 2.2, z + s * 0.05), 0.04, 0.035, 6)
		"brett":
			_q("holz", a, b, 0.012)
			if g.y > 0.5:
				_platte("balken", a, b, b.y - 0.09, b.y + 0.01, 0.025, 0.01)
		"pfosten":
			_q("balken", a, b, 0.02)
		"strebe":  # Bretterwand mit gekreuzten Balken unter der Plattform
			_q("dunkel", a, b, 0.01)
			for s: float in [-1.0, 1.0]:
				for x: float in [a.x - 0.015, b.x + 0.015]:
					_b.stab("balken", Vector3(x, 0.08, m.z - s * g.z * 0.48), Vector3(x, b.y - 0.06, m.z + s * g.z * 0.48), 0.055, 0.055, 4)
		"schindel":
			_q("dunkel", a, b, 0.01)
			var o := Vector3(m.x, b.y + 1.15, m.z)
			var e := [Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z)]
			for k in 4:
				_b.dreieck("dach", e[k], o, e[(k + 1) % 4])
				_b.dreieck("dach", e[(k + 1) % 4], o, e[k])
			_b.lage = Transform3D.IDENTITY
			_banner(_ort(Vector3(m.x, a.y - 0.1, m.z - signf(m.z) * g.z * 0.5), 0.0 if m.z < 0 else PI), 0.8, 1.1)
		"stufe":
			_q("holzs", a, b, 0.02)
		"block":
			_q("blockholz", a, b, 0.02)
			if b.y < 1.5:
				_platte("balken", a, b, b.y - 0.07, b.y + 0.004, 0.04, 0.01)
		"huettendach":
			_q("dunkel", a, b, 0.01)
			_dach("dach", a, b, b.y, b.y + 1.15, false)
			for x: float in [a.x + 0.05, b.x - 0.05]:
				var u := 0.012 * signf(x - m.x)
				_b.dreieck("dunkels", Vector3(x + u * 6.0, b.y, a.z + 0.05), Vector3(x + u * 6.0, b.y + 1.1, m.z), Vector3(x + u * 6.0, b.y, b.z - 0.05))
				_b.dreieck("dunkels", Vector3(x + u * 6.0, b.y, b.z - 0.05), Vector3(x + u * 6.0, b.y + 1.1, m.z), Vector3(x + u * 6.0, b.y, a.z + 0.05))
		"first":
			pass
		"stein", "steinx":
			_fels(a, b - Vector3(0, 0.04 if art == "steinx" else 0.0, 0), "fels", Color.WHITE.lerp(Color(0.9, 0.93, 0.84), _z.randf()), 6)
		"mauerrest":
			var o := _lokal(a, b)
			var x: float = -o["l"] * 0.5
			while x < o["l"] * 0.5 - 0.15:
				var l := minf(_z.randf_range(0.45, 0.95), o["l"] * 0.5 - x)
				_lq("quader", o["t"], x, x + l - 0.006, 0, o["h"] - _z.randf_range(0.0, 0.05), -o["w"] * 0.5, o["w"] * 0.5, 0.05, Color.WHITE.lerp(Color(0.86, 0.9, 0.8), _z.randf()))
				x += l
		"meilenstein":
			_q("travertin", a, b, 0.09)
		"baum":
			if i % 3:
				_laubbaum(Vector3(m.x, 0, m.z), b.y * _z.randf_range(0.85, 1.05), g.x * 0.5, Color("86a24c"))
			else:
				_b.dreh("stamm", [Vector2(0.36, 0), Vector2(0.27, 0.5), Vector2(0.24, 3.0), Vector2(0.14, 13.0)], 9, _ort(Vector3(m.x, 0, m.z)), false, 0.07)
				_tanne(Vector3(m.x, 4.2, m.z), 11.0, Color("5b8053"))
		_:
			super(art, a, b, i)


func _q2(id: String, a: Vector3, b: Vector3, fase: float, c: Color) -> void:
	_b.kasten(id, a, b, Transform3D.IDENTITY, fase, c)


func _frei_am_boden(p: Vector3, r := 0.4) -> bool:
	return karte.hoechste(p.x, 0.02, p.z, 1.0, r) < 0.0


func _farn(p: Vector3, r: float) -> void:
	for k in 7:
		var w := TAU * k / 7.0 + _z.randf()
		var d := Vector3(cos(w), 0, sin(w))
		var q := d.cross(Vector3.UP) * r * 0.16
		var m := p + d * r * 0.55 + Vector3(0, r * 0.5, 0)
		var e := p + d * r + Vector3(0, r * 0.28, 0)
		var c := Color("6f9a45").lerp(Color("4f7d3c"), _z.randf())
		_b.dreieck("laub", p, m - q, m + q, c)
		_b.dreieck("laub", m + q, m - q, e, c.lightened(0.06))


func _umgebung() -> void:
	for k in 620:
		var p := Vector3(_z.randf_range(-22.6, 22.6), 0, _z.randf_range(-15.1, 15.1))
		if not _frei_am_boden(p, 0.1):
			continue
		if k % 11 == 0 and _frei_am_boden(p):
			_farn(p, _z.randf_range(0.3, 0.5))
		elif k % 37 == 0:
			for e in 3:
				var q := p + Vector3(_z.randf_range(-0.15, 0.15), 0, _z.randf_range(-0.15, 0.15))
				_b.stab("glatt", q, q + Vector3(0, 0.09, 0), 0.02, 0.016, 5)
				_b.brocken("rot", q + Vector3(0, 0.1, 0), Vector3(0.06, 0.035, 0.06))
		else:
			_gras(p, _z.randf_range(0.18, 0.34))
	_beidseitig(func() -> void:
		var t := _ort(Vector3(-23, 0, 0), PI / 2)  # Tor in der Palisade
		_lq("holzs", t, -1.6, 1.6, 0, 3.1, 0.0, 0.07, 0.01)
		for y: float in [0.5, 1.5, 2.5]:
			_lq("eisen", t, -1.6, 1.6, y, y + 0.1, 0.07, 0.095)
		for s: float in [-1.0, 1.0]:  # Türme neben dem Tor, hinter der Palisade
			var o := t * Vector3(s * 3.6, 0, -2.2)
			_q("blockholz", o - Vector3(1.4, 0, 1.4), o + Vector3(1.4, 5.8, 1.4), 0.03)
			_q("dunkel", o + Vector3(-1.7, 5.8, -1.7), o + Vector3(1.7, 6.0, 1.7))
			_q("dunkel", o + Vector3(-1.7, 6.0, -1.7), o + Vector3(1.7, 6.8, 1.7))
			for x: float in [-1.5, 1.5]:
				for z: float in [-1.5, 1.5]:
					_b.stab("balken", o + Vector3(x, 6.8, z), o + Vector3(x, 8.4, z), 0.08, 0.08, 5)
			var g := [o + Vector3(-2, 8.4, -2), o + Vector3(2, 8.4, -2), o + Vector3(2, 8.4, 2), o + Vector3(-2, 8.4, 2)]
			for k in 4:
				_b.dreieck("dach", g[k], o + Vector3(0, 10, 0), g[(k + 1) % 4])
				_b.dreieck("dach", g[(k + 1) % 4], o + Vector3(0, 10, 0), g[k])
			_banner(_ort(t * Vector3(s * 3.6, 5.6, -0.75), PI / 2), 1.0, 1.9)
		for k in 75:  # Wald dahinter
			var w := _z.randf_range(PI, TAU)
			var r := _z.randf_range(1.0, 1.8)
			var p := Vector3(cos(w) * 30.0 * r, 0, sin(w) * 21.0 * r)
			if absf(p.x) < 28.0 and absf(p.z) < 18.0:
				continue
			if _z.randf() < 0.5:
				_tanne(p, _z.randf_range(11, 18), Color("55794f").lerp(Color("48694f"), _z.randf()))
			else:
				_laubbaum(p, _z.randf_range(8, 12), 0.28, Color("7c9a4c").lerp(Color("a3a34a"), _z.randf())))
	_huegel([[85.0, 13.0, "8fae83"], [130.0, 26.0, "a3c0a0"]])
	_flocken("d39a45", 0.07, 160, 0.5)
