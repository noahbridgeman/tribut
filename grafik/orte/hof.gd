extends Kartenbild
## Verladehof: Frachthof an einem klaren Wintermorgen, hohe Mauern, Nadelwald dahinter


func _stimmung() -> Dictionary:
	return {"himmel": "klar", "hoch": -30.0, "seite": -128.0, "sonne": "ffdcb0", "kraft": 1.65, "oben": "6f9cc4", "mitte": "bcd4de", "rand": "f4e6d2", "grund": "cfd9de", "wolken": 0.5,
		"nebel": "dbe4e6", "nebel_ab": 30.0, "nebel_bis": 230.0, "umlicht": 1.05, "satt": 1.15}


func _grund() -> Dictionary:
	return {"art": 5, "platte": "c4bcb0", "ritze": "eef2f6", "wiese": "e6edf2", "fleck": "d4dfe8", "feld": Vector2(23.4, 15.9)}


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	match art:
		"wall":
			_q("quader", a, b)
			_platte("travertin", a, b, b.y - 0.22, b.y + 0.03, 0.07, 0.03)
			_platte("travertin", a, b, 0, 0.5, 0.04)
			_platte("schnee", a, b, b.y + 0.03, b.y + 0.14, 0.03, 0.05)
		"carfloor":
			_q("dunkel", a, b - Vector3(0, 0.12, 0))
			_platte("holzs", a, b, b.y - 0.12, b.y, 0.02, 0.015)
			for s: float in [-1.0, 1.0]:
				for z: float in [-3.4, -2.2, 2.2, 3.4]:
					_rad(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(s * 1.53, 0.4, z)), 0.4, 0.08)
		"carwall":
			_q("holz" if g.x > g.z else "holz", a, b, 0.008)
			var o := _lokal(a, b)
			for k in 4:
				var x: float = lerpf(-o["l"] * 0.5 + 0.06, o["l"] * 0.5 - 0.06, k / 3.0)
				_lq("balken", o["t"], x - 0.05, x + 0.05, 0.004, o["h"] - 0.004, -o["w"] * 0.5 - 0.025, o["w"] * 0.5 + 0.025)
		"carroof":
			_q("dunkels", a, b, 0.02)
			_schnee(a, b, 0.12)
		"woodstep":
			_q("holzs", a, b, 0.02)
		"ramp":
			_q("quader", a, b - Vector3(0, 0.1, 0))
			_platte("holzs" if g.x < 1.0 else "holz", a, b, b.y - 0.1, b.y, 0.02, 0.015)
		"post":
			_q("balken", a, b, 0.02)
			for s: float in [-1.0, 1.0]:
				_b.stab("balken", Vector3(m.x, b.y - 0.75, m.z), Vector3(m.x + s * 0.7, b.y - 0.02, m.z), 0.05, 0.05, 5)
		"roof":
			_q("dunkels", a, b, 0.01)
			var o := _lokal(a, b)
			for k in 9:
				var x: float = lerpf(-o["l"] * 0.5 + 0.1, o["l"] * 0.5 - 0.1, k / 8.0)
				_lq("balken", o["t"], x - 0.06, x + 0.06, -0.12, 0.004, -o["w"] * 0.5 + 0.06, o["w"] * 0.5 - 0.06)
			_schnee(a, b, 0.13)
		"brick":
			_q("ziegel", a, b)
			if b.y < 1.5:  # Fensterbank
				_platte("travertin", a, b, b.y - 0.08, b.y + 0.004, 0.04, 0.015)
			elif a.y > 1.0:  # Sturz
				_platte("balken", a, b, a.y - 0.004, a.y + 0.16, 0.025)
			elif _offen(a, b):
				_platte("travertin", a, b, b.y - 0.12, b.y, 0.045, 0.02)
				_schnee(a, b)
		"cont", "crate", "barrier", "pallet", "barrel", "controof":
			super(art, a, b, i)
			var r := 0.08 if art == "barrel" else 0.0
			_schnee(a + Vector3(r, 0, r), b - Vector3(r, 0, r), 0.06 if art != "cont" else 0.11)
		"mast":
			_b.stab("balken", Vector3(m.x, 0, m.z), Vector3(m.x, b.y, m.z), 0.15, 0.11, 9)
			_b.stab("balken", Vector3(m.x - 0.7, b.y - 0.5, m.z), Vector3(m.x + 0.7, b.y - 0.5, m.z), 0.06, 0.06, 6)
			_schale(Vector3(m.x, b.y, m.z), 9.0)
		_:
			super(art, a, b, i)


func _umgebung() -> void:
	_beidseitig(func() -> void:
		for k in 26:  # Schneewehen am Mauerfuß, flach genug zum Durchlaufen
			var lang := _z.randf() < 0.65
			var p := Vector3(_z.randf_range(-21, 21), -0.05, -15.5) if lang else Vector3(-23, -0.05, _z.randf_range(-14, 14))
			_b.brocken("schnee", p, Vector3(1, 0.17, 0.36) * _z.randf_range(0.7, 1.3) if lang else Vector3(0.36, 0.17, 1) * _z.randf_range(0.7, 1.3), Transform3D.IDENTITY, 1)
		for q: Array in [["HORREA", 9.5], ["OSTIA", -9.5]]:
			var t := _ort(Vector3(q[1], 2.9, -15.5))
			_lq("dunkel", t, -1.7, 1.7, -0.36, 0.36, 0.0, 0.05, 0.015)
			_schrift(q[0], t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.055)), 0.44, Color("f0dcae"))
		# Eisentor in der Stirnseite
		var t2 := _ort(Vector3(-23, 0, 5.0), PI / 2)
		_lq("dunkels", t2, -2.0, 2.0, 0, 3.3, 0.0, 0.06)
		for y: float in [0.5, 2.7]:
			_lq("eisen", t2, -2.0, 2.0, y, y + 0.14, 0.06, 0.09)
		_lq("travertin", t2, -2.4, 2.4, 3.3, 3.75, 0.0, 0.12, 0.03)
		for s: float in [-1.0, 1.0]:
			_lq("travertin", t2, s * 2.2 - 0.2, s * 2.2 + 0.2, 0, 3.3, 0.0, 0.1, 0.03)
		for k in 70:
			var w := _z.randf_range(PI, TAU)
			var r := _z.randf_range(1.0, 1.9)
			var p := Vector3(cos(w) * 32.0 * r, 0, sin(w) * 24.0 * r)
			if absf(p.x) > 26.0 or absf(p.z) > 19.0:
				_tanne(p, _z.randf_range(8.0, 15.0), Color("4d7060").lerp(Color("3f5f58"), _z.randf()), _z.randf_range(0.5, 1.0)))
	_haus(_ort(Vector3(-6, 0, -27)), 22, 9, 6.5, "ziegel")
	_haus(_ort(Vector3(7, 0, 28), PI), 18, 9, 7.5, "quader")
	_huegel([[110.0, 16.0, "c3d2d6"], [165.0, 34.0, "b9ccd8"], [240.0, 70.0, "cfdde6"]])
	_flocken("ffffff", 0.045, 500, 0.6)
