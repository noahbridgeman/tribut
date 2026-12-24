extends Kartenbild
## Hafen: Frachtkisten am Kai, ein hölzerner Portalkran über dem Platz, das Schiff FORTVNA am Nordkai


func _stimmung() -> Dictionary:
	return {"hoch": -46.0, "seite": -52.0, "sonne": "fff0d2", "kraft": 1.7, "oben": "4c94c8", "mitte": "a5d4e2", "rand": "eef0dc", "grund": "5c98a8", "nebel": "cfe2e2", "nebel_ab": 50.0}


func _grund() -> Dictionary:
	return {"art": 5, "platte": "d6c6a8", "ritze": "8f8268", "wiese": "d8c79c", "fleck": "b7ae7c", "feld": Vector2(15.4, 15.4)}


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	match art:
		"bound":  # Speicherhäuser, ihre Front ist die Grenze
			var s := signf(m.x)
			var z := a.z
			var toene := [Color("e6cfa6"), Color("d59a78"), Color("efe2c4")]
			for k in 3:
				var h := 10.4 - (k + i) % 2 * 0.9
				_haus(Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(m.x - s * 0.25 + s * 3.0, 0, z + 5.17)), 10.3, 6.0, h, "putz", toene[(k + i) % 3])
				_banner(Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(m.x - s * 0.36, 8.6, z + 5.17)), 1.1, 2.4, [Color("a8402c"), Color("3f7f8c"), Color("d9a13e")][k])
				z += 10.33
		"kai":
			_q("quader", a, b - Vector3(0, 0.16, 0))
			_platte("marmor", a, b, b.y - 0.16, b.y, 0.05, 0.03)
			_platte("travertin", a, b, 0, 0.2, 0.05, 0.02)
		"kranbein":
			_q("balken", a, b, 0.05)
			for y: float in [0.25, 3.5, 7.0, 10.5]:
				_platte("eisen", a, b, y, y + 0.16, 0.02)
			_platte("quader", a, b, 0, 0.24, 0.12, 0.04)
		_:
			super(art, a, b, i)


func _poller(p: Vector3) -> void:
	_b.dreh("travertin", [Vector2(0, 0), Vector2(0.24, 0), Vector2(0.17, 0.12), Vector2(0.17, 0.36), Vector2(0.25, 0.44), Vector2(0.2, 0.55), Vector2(0, 0.58)], 12, _ort(p))
	_b.dreh("farbe", [Vector2(0.17, 0.16), Vector2(0.22, 0.2), Vector2(0.17, 0.26), Vector2(0.21, 0.3), Vector2(0.17, 0.34)], 12, _ort(p), true, 0.0, Color("cdb283"))


## Bauchiges Handelsschiff. t: Mitte auf der Wasserlinie, Bug nach +x
func _schiff(t: Transform3D, l: float, w: float, name_ := "") -> void:
	var spanten := []
	for k in 13:
		var u := k / 12.0 * 2.0 - 1.0
		var br := w * 0.5 * pow(maxf(0.0, 1.0 - pow(absf(u), 2.6)), 0.6)
		var oben := 1.7 + pow(absf(u), 3.0) * (1.9 if u < 0.0 else 1.3)
		spanten.append([Vector3(u * l * 0.5, -0.8, br * 0.45), Vector3(u * l * 0.5 * 1.03, oben * 0.45, br * 0.95), Vector3(u * l * 0.5 * 1.07, oben, br)])
	for k in 12:
		for s: float in [-1.0, 1.0]:
			for e in 2:
				var p := [spanten[k][e], spanten[k + 1][e], spanten[k + 1][e + 1], spanten[k][e + 1]]
				for n in 4:
					p[n] = t * Vector3(p[n].x, p[n].y, p[n].z * s)
				if s > 0:
					p.reverse()
				_b.viereck("dunkel" if e == 0 else "holz", p[0], p[1], p[2], p[3])
			var c: Vector3 = spanten[k][2]
			var d: Vector3 = spanten[k + 1][2]
			_b.stab("rot", Vector3(c.x, c.y, c.z * s), Vector3(d.x, d.y, d.z * s), 0.09, 0.09, 5, t)
		var g := [t * Vector3(spanten[k][2].x, 1.35, -spanten[k][1].z), t * Vector3(spanten[k + 1][2].x, 1.35, -spanten[k + 1][1].z), t * Vector3(spanten[k + 1][2].x, 1.35, spanten[k + 1][1].z), t * Vector3(spanten[k][2].x, 1.35, spanten[k][1].z)]
		_b.viereck("holz", g[3], g[0], g[1], g[2])
	# Achterkastell mit Schwanenhals
	_lq("holzs", t, -l * 0.46, -l * 0.26, 1.35, 3.5, -w * 0.3, w * 0.3, 0.03)
	_lq("dach", t, -l * 0.48, -l * 0.24, 3.5, 3.7, -w * 0.36, w * 0.36, 0.05)
	var vor := Vector3(-l * 0.52, 3.2, 0)
	for k in range(1, 8):
		var u := k / 7.0
		var q := Vector3(-l * 0.52 - sin(u * 2.4) * 1.1 + u * 1.5 * u, 3.2 + u * 2.6 - maxf(0.0, u - 0.75) * 3.4, 0)
		_b.stab("gold", vor, q, 0.2 - u * 0.09, 0.19 - u * 0.09, 7, t)
		vor = q
	_b.brocken("gold", t * vor, Vector3(0.22, 0.15, 0.13))
	# Mast, Rah und gerefftes Segel
	_b.stab("balken", Vector3(l * 0.04, 1.0, 0), Vector3(l * 0.04, 12.5, 0), 0.2, 0.12, 8, t)
	_b.stab("balken", Vector3(l * 0.04, 10.8, -w * 0.95), Vector3(l * 0.04, 10.8, w * 0.95), 0.1, 0.1, 6, t)
	for k in 10:
		var z0 := lerpf(-w * 0.9, w * 0.9, k / 10.0)
		var z1 := lerpf(-w * 0.9, w * 0.9, (k + 1) / 10.0)
		for e in 5:
			var u0 := e / 5.0
			var u1 := (e + 1) / 5.0
			var x := func(u: float) -> float: return l * 0.04 + 0.2 + sin(u * PI) * 1.1
			var c := Color("f0e0bf") if k % 3 else Color("b8493a")
			var p := [t * Vector3(x.call(u0), 10.7 - u0 * 5.2, z0), t * Vector3(x.call(u0), 10.7 - u0 * 5.2, z1), t * Vector3(x.call(u1), 10.7 - u1 * 5.2, z1), t * Vector3(x.call(u1), 10.7 - u1 * 5.2, z0)]
			_b.viereck("stoff", p[0], p[1], p[2], p[3], c)
			_b.viereck("stoff", p[3], p[2], p[1], p[0], c)
	for x: float in [-0.5, 0.52]:
		_b.stab("eisen", Vector3(l * 0.04, 12.3, 0), Vector3(l * x, 3.0, 0), 0.025, 0.025, 4, t)
	if name_:
		_lq("dunkel", t, -2.0, 2.0, 1.0, 1.7, w * 0.5 - 0.02, w * 0.5 + 0.05, 0.02)
		_schrift(name_, t * Transform3D(Basis.IDENTITY, Vector3(0, 1.35, w * 0.5 + 0.055)), 0.46, Color("f0dcae"))


func _umgebung() -> void:
	# Kranbrücke über den vier Beinen mit Laufkatze, weit über allen Köpfen
	for z: float in [-13.9, 13.9]:
		_q("balken", Vector3(-15, 12, z - 0.3), Vector3(15, 12.6, z + 0.3), 0.04)
	for x: float in [-14.2, 14.2]:
		_q("balken", Vector3(x - 0.3, 12.6, -15), Vector3(x + 0.3, 13.2, 15), 0.04)
		for s: float in [-1.0, 1.0]:
			_b.stab("balken", Vector3(x, 9.0, s * 13.6), Vector3(x, 12.6, s * 10.4), 0.13, 0.13, 6)
	for z: float in [-1.0, 1.0]:
		_q("balken", Vector3(-15, 13.2, z - 0.2), Vector3(15, 13.7, z + 0.2), 0.04)
	_q("dunkel", Vector3(-3.4, 13.7, -1.5), Vector3(-0.8, 15.2, 1.5), 0.05)
	_dach("dach", Vector3(-3.7, 0, -1.8), Vector3(-0.5, 0, 1.8), 15.2, 16.3)
	_rad(_ort(Vector3(-2.1, 14.4, 1.75)), 1.1, 0.2)
	_b.stab("farbe", Vector3(-2.1, 13.6, 0), Vector3(-2.1, 9.7, 0), 0.035, 0.035, 5, Transform3D.IDENTITY, false, Color("cdb283"))
	_kiste(Vector3(-2.8, 8.4, -0.7), Vector3(-1.4, 9.6, 0.7))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_b.stab("eisen", Vector3(-2.1, 10.3, 0), Vector3(-2.1 + x * 0.65, 9.6, z * 0.65), 0.02, 0.02, 4)
	_beidseitig(func() -> void:
		for x: float in [-11.0, -5.5, 0.0, 5.5, 11.0]:
			_poller(Vector3(x, 1.1, -15.25))
		for x: float in [-8.2, 8.2]:
			_schale(Vector3(x, 1.1, -15.25), 6.0))
	for s: float in [-1.0, 1.0]:
		var p := PlaneMesh.new()
		p.size = Vector2(520, 250)
		_wasser(p, Vector3(0, 0.06, s * (15.52 + 125.0)))
	_schiff(_ort(Vector3(1.5, 0.3, -21.0)), 21.0, 6.4, "FORTVNA")
	_schiff(_ort(Vector3(-34, 0.3, 48), 0.6), 17.0, 5.4)
	_schiff(_ort(Vector3(40, 0.3, 66), 2.4), 17.0, 5.4)
	# Mole mit Leuchtturm
	_q("quader", Vector3(-80, 0, -62), Vector3(-44, 2.2, -54), 0.2)
	_q("travertin", Vector3(-54, 2.2, -62), Vector3(-46, 14, -54), 0.1)
	_q("travertin", Vector3(-52.8, 14, -60.8), Vector3(-47.2, 22, -55.2), 0.1)
	_b.dreh("marmor", [Vector2(1.9, 22), Vector2(1.9, 27), Vector2(2.4, 27.2), Vector2(0, 29)], 14, _ort(Vector3(-50, 0, -58)))
	_b.brocken("licht", Vector3(-50, 29.3, -58), Vector3(0.9, 1.3, 0.9), Transform3D.IDENTITY, 1)
	# Stadt mit Tempel an der Bucht
	for k in 44:
		var w := _z.randf_range(-0.5, 0.5) + (0.0 if k % 2 else PI)
		var r := _z.randf_range(32.0, 78.0)
		var p := Vector3(cos(w) * r, 0, sin(w) * r * 0.9)
		if absf(p.x) < 27.0 or absf(p.z) > 15.0 and absf(p.x) < 30.0:
			continue
		_q("putz", Vector3(p.x - 5.5, 0, p.z - 5), Vector3(p.x + 5.5, (r - 28.0) * 0.16, p.z + 5))
		_haus(_ort(p + Vector3(0, (r - 28.0) * 0.16, 0), PI / 2 if p.x < 0 else -PI / 2), _z.randf_range(6, 9), 6, _z.randf_range(5.5, 9.5), "putz", [Color("efe0c0"), Color("dba583"), Color("e8c795")][k % 3])
	_tempel_fern(82, 6, 1.1)
	_huegel([[165.0, 22.0, "a9bf92"], [235.0, 44.0, "a9c8c6"]])
