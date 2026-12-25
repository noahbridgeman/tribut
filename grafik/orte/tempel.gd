extends Kartenbild
## Tempel: Säulengang im Sonnenlicht, dunkler Saal mit goldenem Kultbild, dazwischen Standbilder, die wie Spieler aussehen


func _stimmung() -> Dictionary:
	return {"himmel": "abend", "hoch": -33.0, "seite": -34.0, "sonne": "ffdca6", "kraft": 2.0, "oben": "4f8fc6", "mitte": "aad0da", "rand": "fae6bc", "grund": "a8a066", "umlicht": 0.6, "belichtung": 1.12, "schein": 0.5}


func _grund() -> Dictionary:
	return {"art": 0, "platte": "dcc6a2", "ritze": "a09066", "wiese": "a9b45e", "feld": Vector2(23.2, 15.8)}


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	match art:
		"stele":
			_q("travertin", Vector3(a.x + 0.07, 0.2, a.z + 0.07), Vector3(b.x - 0.07, b.y - 0.16, b.z - 0.07))
			_q("marmor", a, Vector3(b.x, 0.2, b.z), 0.03)
			_q("marmor", Vector3(a.x, b.y - 0.16, a.z), b, 0.03)
			for s: float in [-1.0, 1.0]:
				_schrift("VOTVM", _ort(Vector3(m.x, b.y * 0.6, m.z + s * (g.z * 0.5 - 0.07)), 0.0 if s > 0 else PI), 0.2, Color("9c5a3a"))
		"cwand":
			_q("travertin", a, b)
			if a.y < 0.1:
				_platte("rot", a, b, 0.16, 1.5, 0.012)
				_platte("gold", a, b, 1.5, 1.56, 0.022)
				_platte("marmor", a, b, 0, 0.16, 0.03, 0.01)
			else:
				_platte("marmor", a, b, a.y - 0.004, a.y + 0.26, 0.03, 0.02)
			_platte("gold", a, b, b.y - 0.9, b.y - 0.84, 0.012)
			_platte("rot", a, b, b.y - 0.84, b.y - 0.4, 0.008)
			_platte("gold", a, b, b.y - 0.4, b.y - 0.34, 0.012)
		"kultbild":
			var f := _statue(Vector3(m.x, a.y, m.z), PI / 2, "athene", Color("e0ac44"), 2.08)
			for n: MeshInstance3D in f.get_children():
				n.material_override = _b.stoffe["gold"]
		"weihwand":
			_q("travertin", a, b - Vector3(0, 0.14, 0))
			_platte("marmor", a, b, b.y - 0.14, b.y, 0.04, 0.02)
			_platte("marmor", a, b, 0, 0.2, 0.04, 0.02)
			for s: float in [-1.0, 1.0]:
				_banner(_ort(Vector3(m.x + s * (g.x * 0.5 + 0.02), b.y - 0.2, m.z), s * PI / 2), 1.3, 1.35)
		"opfertisch":
			_tisch(a, b, "marmor")
			_b.dreh("gold", [Vector2(0, 0), Vector2(0.09, 0), Vector2(0.04, 0.06), Vector2(0.17, 0.14), Vector2(0.15, 0.14), Vector2(0, 0.08)], 12, _ort(Vector3(m.x - 0.35, b.y, m.z)))
			for k in 5:
				_b.brocken("farbe", Vector3(m.x + 0.2 + k % 3 * 0.12, b.y + 0.05, m.z - 0.08 + k / 3 * 0.13), Vector3.ONE * 0.06, Transform3D.IDENTITY, 0, Color("b7402f"))
		"kohlebecken":
			var r := g.x * 0.5
			_b.dreh("bronze", [Vector2(0, 0), Vector2(r * 0.8, 0), Vector2(r * 0.7, 0.12), Vector2(r * 0.4, 0.3), Vector2(r * 0.42, 0.6), Vector2(r * 0.95, 0.95), Vector2(r, b.y), Vector2(r * 0.88, b.y), Vector2(r * 0.7, b.y - 0.1), Vector2(0, b.y - 0.1)], 18, _ort(Vector3(m.x, 0, m.z)))
			_schale(Vector3(m.x, b.y - 0.2, m.z), 11.0)
			_lampe(Vector3(m.x, 2.6, m.z), "ff9c4c", 10.0, 1.6, true)
		"decke":
			_q("marmor", a, b)
			var nx := int(g.x / 1.5)  # Kassetten
			for k in nx + 1:
				var x := lerpf(a.x + 0.1, b.x - 0.1, float(k) / nx)
				_q("dunkels", Vector3(x - 0.09, a.y - 0.16, a.z + 0.02), Vector3(x + 0.09, a.y + 0.01, b.z - 0.02))
		"attrappe":
			var k := _attrappen.size()
			var wer: String = Figur.GESTALTEN.keys()[(k * 3 + 1) % 5]
			var waffen: Array = Werte.WAFFEN.keys()
			var f := Figur.new(Figur.FARBEN.values()[(k * 5 + 2) % 8], true, false, wer, waffen[(k * 4) % waffen.size()], false)
			add_child(f)
			var s := Spieler.new(0)
			s.ruesten(waffen[(k * 4) % waffen.size()])
			s.neu(Vector3(m.x, 0, m.z), k * 2.4)
			f.zeige(s, 0.016)
			_attrappen.append(_backe(f))
		_:
			super(art, a, b, i)


func _umgebung() -> void:
	# Gebälk und Giebeldach über dem Säulengang
	_q("marmor", Vector3(-18.1, 6.5, -11.0), Vector3(18.1, 7.3, 11.0), 0.05)
	_dach("dach", Vector3(-18.5, 0, -11.4), Vector3(18.5, 0, 11.4), 7.3, 11.4, false)
	for s: float in [-1.0, 1.0]:
		for k in 46:
			var x := lerpf(-17.8, 17.8, k / 45.0)
			_q("glatt", Vector3(x - 0.13, 6.62, minf(s * 11.0, s * 11.06)), Vector3(x + 0.13, 7.16, maxf(s * 11.0, s * 11.06)))
		_rundgiebel(Vector3(s * 18.54, 8.7, 0), s)
	_beidseitig(func() -> void:
		for x: float in [-17.0, -9.0, -1.0, 7.0, 15.0]:  # Brüstung am Rand des Vorplatzes, jenseits der Grenze
			_q("travertin", Vector3(x, 0, -17.2), Vector3(x + 6.5, 0.9, -16.7))
			_q("marmor", Vector3(x - 0.1, 0.9, -17.3), Vector3(x + 6.6, 1.05, -16.6), 0.03)
			_schale(Vector3(x - 0.75, 1.3, -16.95), 6.0)
			_q("marmor", Vector3(x - 1.15, 0, -17.35), Vector3(x - 0.35, 1.3, -16.55), 0.04)
		for z: float in [-11.0, -3.6, 3.8]:
			_q("travertin", Vector3(-24.6, 0, z), Vector3(-24.1, 0.9, z + 6.0))
			_q("marmor", Vector3(-24.7, 0.9, z - 0.1), Vector3(-24.0, 1.05, z + 6.1), 0.03)
		for k in 34:
			var w := _z.randf_range(PI, TAU)
			var p := Vector3(cos(w) * 34.0, 0, sin(w) * 26.0) * _z.randf_range(1.0, 1.8)
			if absf(p.x) > 27.0 or absf(p.z) > 20.0:
				if _z.randf() < 0.6:
					_zypresse(p, _z.randf_range(8, 13))
				else:
					_pinie(p, _z.randf_range(8, 12)))
	_tempel_fern(-52, -44, 0.8)
	_tempel_fern(50, 52, 0.7)
	_huegel([[115.0, 14.0, "adb868"], [165.0, 28.0, "a3bd8c"], [235.0, 52.0, "a7c6c0"]])
	_flocken("ffe6b0", 0.016, 240, 0.08, 5.0)


func _rundgiebel(p: Vector3, s: float) -> void:
	var t := _ort(p, s * PI / 2) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
	_b.dreh("gold", [Vector2(1.1, 0), Vector2(1.1, 0.06), Vector2(0.95, 0.09), Vector2(0, 0.05)], 24, t)
	_b.brocken("gold", p + Vector3(s * 0.08, 0, 0), Vector3(0.14, 0.42, 0.42), Transform3D.IDENTITY, 1)
