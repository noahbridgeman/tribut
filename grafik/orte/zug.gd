extends Kartenbild
## Wagenzug: Frachtwagen rollen über eine hohe Brückenstraße, unter ihnen läuft das Pflaster weg

var _zieht: Array = []  # [Knoten, Abstand der Wiederholung, Tempo]
var _beine: Array[Node3D] = []
var _tiere: Array[Node3D] = []


func _stimmung() -> Dictionary:
	return {"himmel": "abend", "hoch": -34.0, "seite": -62.0, "sonne": "ffd49a", "kraft": 1.8, "oben": "5790c0", "mitte": "b6cfd2", "rand": "fadfae", "grund": "8f9a62", "nebel": "e8d3aa", "nebel_ab": 45.0, "nebel_bis": 300.0}


func _grund() -> Dictionary:
	return {"art": 5, "platte": "cdb996", "ritze": "867759", "feld": Vector2(300, 9), "lauf": karte.laufband, "flaeche": Vector2(560, 18)}


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	match art:
		"wache":
			_q("dunkels", a, b)
			var s := -signf(m.x)
			for k in 7:
				var z := lerpf(a.z + 0.6, b.z - 0.6, k / 6.0)
				_q("balken", Vector3(m.x - 0.29, 0, z - 0.12), Vector3(m.x + 0.29, b.y + 0.12, z + 0.12), 0.02)
				if k < 6:
					_rundschild(_ort(Vector3(m.x + s * 0.27, 1.75, z + 1.3), s * PI / 2), 0.52, [Color("a8302a"), Color("3f6f8c"), Color("d9a13e")][k % 3])
			_platte("balken", a, b, b.y - 0.16, b.y, 0.03, 0.02)
		"parapet":
			_q("travertin", a, b - Vector3(0, 0.14, 0))
			_platte("marmor", a, b, b.y - 0.14, b.y, 0.06, 0.03)
		"bett":
			_q("schwarz", Vector3(a.x + 0.25, 0.04, a.z + 0.32), Vector3(b.x - 0.25, 0.84, b.z - 0.32))
			_q("dunkel", Vector3(a.x + 0.02, 0.72, a.z + 0.02), Vector3(b.x - 0.02, b.y - 0.07, b.z - 0.02), 0.02)
			_q("holz", Vector3(a.x, b.y - 0.07, a.z), b, 0.015)
			for x: float in [0.14, 0.38, 0.62, 0.86]:
				for s: float in [-1.0, 1.0]:
					_radknoten(Vector3(lerpf(a.x, b.x, x), 0.36, m.z + s * (g.z * 0.5 - 0.14)), 0.36)
		"planke":
			_q("holz" if g.x > g.z else "holzs", a, b + Vector3(0, 0.004, 0), 0.015)
			for s: float in [-1.0, 1.0]:
				if g.x > g.z:
					_q("eisen", Vector3(a.x + 0.1, a.y - 0.05, m.z + s * 0.42 - 0.04), Vector3(b.x - 0.1, a.y, m.z + s * 0.42 + 0.04))
				else:
					_q("eisen", Vector3(m.x + s * 0.5 - 0.04, a.y - 0.05, a.z + 0.1), Vector3(m.x + s * 0.5 + 0.04, a.y, b.z - 0.1))
		"tritt":
			_q("holz", Vector3(a.x, b.y - 0.07, a.z), b, 0.012)
			_q("dunkel", Vector3(a.x + 0.04, 0.02, a.z + 0.03), Vector3(b.x - 0.04, b.y - 0.07, b.z - 0.03))
		"heuwagen":
			_karren(a, b, false, "heu")
		"marmorblock":
			_q("marmor", a, b, 0.05)
			for x: float in [0.25, 0.75]:
				var q := lerpf(a.x, b.x, x)
				_b.kasten("farbe", Vector3(q - 0.03, a.y, a.z - 0.012), Vector3(q + 0.03, b.y + 0.012, b.z + 0.012), Transform3D.IDENTITY, 0.0, Color("a5835a"))
		"plane":
			_q("dunkel", a, Vector3(b.x, a.y + 0.6, b.z), 0.01)
			var c := Color("e4d2ac")
			_b.kasten("stoff", Vector3(a.x + 0.01, a.y + 0.6, a.z + 0.02), Vector3(b.x - 0.01, b.y, b.z - 0.02), Transform3D.IDENTITY, 0.0, c)
			for x: float in [a.x + 0.04, b.x - 0.04]:
				_q("balken", Vector3(x - 0.05, a.y, a.z - 0.02), Vector3(x + 0.05, b.y, b.z + 0.02), 0.01)
		"planedach":
			var c := Color("ecdcb8")
			var w := g.z * 0.5 + 0.02
			var vor := Vector2(-w, a.y)
			for k in range(1, 11):
				var u := PI * k / 10.0
				var q := Vector2(-cos(u) * w, a.y + pow(sin(u), 0.7) * 0.75)
				var p := [Vector3(a.x, vor.y, m.z + vor.x), Vector3(b.x, vor.y, m.z + vor.x), Vector3(b.x, q.y, m.z + q.x), Vector3(a.x, q.y, m.z + q.x)]
				_b.viereck("stoff", p[0], p[1], p[2], p[3], c if k % 2 else c.darkened(0.05))
				for x: float in [a.x + 0.01, b.x - 0.01]:
					_b.dreieck("stoff", Vector3(x, a.y, m.z), Vector3(x, vor.y, m.z + vor.x), Vector3(x, q.y, m.z + q.x), c.darkened(0.12))
				vor = q
			_q("holz", a, Vector3(b.x, b.y - 0.02, b.z))
		"zugtier":
			for s: float in [-1.0, 1.0]:
				_ochse(Vector3(m.x, 0, m.z + s * 0.6), signf(m.x) if m.x > 0 else 1.0, g.x)
			_q("balken", Vector3(b.x - 1.0, 1.45, a.z + 0.15), Vector3(b.x - 0.84, 1.6, b.z - 0.15), 0.03)
			_q("balken", Vector3(a.x - 1.0, 0.72, m.z - 0.07), Vector3(b.x - 0.9, 0.86, m.z + 0.07), 0.02)
		_:
			super(art, a, b, i)


func _rundschild(t: Transform3D, r: float, c: Color) -> void:
	var q := t * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
	_b.dreh("farbe", [Vector2(r, 0), Vector2(r * 0.92, 0.05), Vector2(r * 0.4, 0.1), Vector2(0, 0.11)], 16, q, false, 0.0, c)
	_b.dreh("gold", [Vector2(r * 1.04, -0.01), Vector2(r * 1.04, 0.04), Vector2(r * 0.92, 0.06)], 16, q)
	_b.brocken("gold", t * Vector3(0, 0, 0.11), Vector3(r * 0.2, r * 0.2, 0.06), Transform3D.IDENTITY, 1)


static var _radnetz: Array = []


func _radknoten(p: Vector3, r: float) -> void:
	if _radnetz.is_empty():
		var alt := _b
		_b = Bau.new()
		_b.stoffe = alt.stoffe
		_rad(Transform3D.IDENTITY, 1.0, 0.26)
		_radnetz = _b.netze()
		_b = alt
	var k := Node3D.new()
	k.position = p
	k.scale = Vector3.ONE * r
	var alt_balken: Material = _b.stoffe["balken"]
	for q: Array in _radnetz:
		var m := MeshInstance3D.new()
		m.mesh = q[0]
		m.material_override = _b.stoffe["balken" if q[1] == alt_balken else "eisen"]
		k.add_child(m)
	add_child(k)
	_dreht.append([k, -karte.laufband / r])


## Zugochse, vorn ist +x. Die Beine sind eigene Knoten und traben.
func _ochse(p: Vector3, _s: float, l: float) -> void:
	var c := Color("c9a47c") if p.z < -4.0 or p.z > 3.0 and p.z < 4.2 else Color("a87f5a")
	var k := Node3D.new()
	k.position = p
	add_child(k)
	var alt := _b
	_b = Bau.new()
	_b.stoffe = alt.stoffe
	var h := l * 0.5
	_b.brocken("farbe", Vector3(-h * 0.12, 1.08, 0), Vector3(h * 0.72, 0.46, 0.43), Transform3D.IDENTITY, 2, c)
	_b.brocken("farbe", Vector3(h * 0.38, 1.26, 0), Vector3(0.5, 0.42, 0.36), Transform3D.IDENTITY, 1, c.darkened(0.06))
	_b.brocken("farbe", Vector3(h * 0.8, 1.22, 0), Vector3(0.36, 0.22, 0.2), Transform3D(Basis(Vector3.BACK, -0.35), Vector3(-0.38, 0.55, 0)), 1, c)
	_b.brocken("farbe", Vector3(h * 0.93, 1.05, 0), Vector3(0.15, 0.13, 0.15), Transform3D.IDENTITY, 1, Color("5c4436"))
	for s: float in [-1.0, 1.0]:
		_b.stab("glatt", Vector3(h * 0.68, 1.42, s * 0.12), Vector3(h * 0.72, 1.55, s * 0.36), 0.05, 0.035, 6)
		_b.stab("glatt", Vector3(h * 0.72, 1.55, s * 0.36), Vector3(h * 0.8, 1.78, s * 0.4), 0.035, 0.0, 6)
		_b.brocken("schwarz", Vector3(h * 0.83, 1.32, s * 0.17), Vector3.ONE * 0.035)
	_b.stab("farbe", Vector3(-h * 0.8, 1.3, 0), Vector3(-h * 0.86, 0.6, 0), 0.04, 0.03, 5, Transform3D.IDENTITY, false, c.darkened(0.2))
	_b.fertig(k)
	for x: float in [-0.52, 0.36]:
		for s: float in [-1.0, 1.0]:
			var n := Node3D.new()
			n.position = Vector3(h * x, 0.92, s * 0.24)
			k.add_child(n)
			_b = Bau.new()
			_b.stoffe = alt.stoffe
			_b.stab("farbe", Vector3(0, 0, 0), Vector3(0, -0.45, 0), 0.15, 0.09, 7, Transform3D.IDENTITY, false, c)
			_b.stab("farbe", Vector3(0, -0.45, 0), Vector3(0, -0.84, 0), 0.085, 0.07, 7, Transform3D.IDENTITY, false, c.darkened(0.1))
			_b.stab("schwarz", Vector3(0, -0.84, 0), Vector3(0, -0.92, 0), 0.09, 0.1, 7)
			_b.fertig(n)
			_beine.append(n)
	_b = alt
	_tiere.append(k)


func _umgebung() -> void:
	# Tal unter der Brücke
	var tal := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(620, 620)
	tal.mesh = p
	tal.position.y = -17.0
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://grafik/boden.gdshader")
	sm.set_shader_parameter("feld", Vector2.ZERO)
	sm.set_shader_parameter("wiese", Color("a9b45e"))
	tal.material_override = sm
	tal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tal)
	for s: float in [-1.0, 1.0]:
		_q("quader", Vector3(-280, -3.0, minf(s * 8.9, s * 9.4)), Vector3(280, -0.02, maxf(s * 8.9, s * 9.4)))
		_q("travertin", Vector3(-280, 0, minf(s * 8.9, s * 9.3)), Vector3(-22.6, 1.0, maxf(s * 8.9, s * 9.3)))
		_q("travertin", Vector3(22.6, 0, minf(s * 8.9, s * 9.3)), Vector3(280, 1.0, maxf(s * 8.9, s * 9.3)))
	_huegel([[120.0, 12.0, "b4b668"], [170.0, 30.0, "a9ba86"], [240.0, 56.0, "abc4b8"]])
	# Was vorbeizieht: erst in einen eigenen Knoten zeichnen, der dann wandert
	var alt := _b
	for q: Array in [[9.0, 1.0, 20, "pfeiler"], [72.0, 1.0, 4, "bogen"], [120.0, 0.45, 4, "tal"]]:
		var k := Node3D.new()
		add_child(k)
		_b = Bau.new()
		_b.stoffe = alt.stoffe
		for e in range(-int(q[2]) / 2, int(q[2]) / 2 + 1):
			var x := float(q[0]) * e
			for s: float in [-1.0, 1.0]:
				match q[3]:
					"pfeiler":
						_q("travertin", Vector3(x - 0.45, -1.0, s * 9.75 - 0.42), Vector3(x + 0.45, 1.55, s * 9.75 + 0.42), 0.04)
						_q("marmor", Vector3(x - 0.55, 1.55, s * 9.75 - 0.52), Vector3(x + 0.55, 1.75, s * 9.75 + 0.52), 0.04)
						_b.brocken("marmor", Vector3(x, 2.02, s * 9.75), Vector3.ONE * 0.3, Transform3D.IDENTITY, 1)
					"bogen":
						if s > 0:
							for z: float in [-10.6, 10.6]:
								_q("travertin", Vector3(x - 1.2, -17, z - 1.1), Vector3(x + 1.2, 9.5, z + 1.1), 0.05)
							_q("travertin", Vector3(x - 1.2, 9.5, -11.7), Vector3(x + 1.2, 12.2, 11.7), 0.05)
							_q("marmor", Vector3(x - 1.45, 12.2, -12), Vector3(x + 1.45, 12.7, 12), 0.05)
							_banner(_ort(Vector3(x - 1.25, 9.4, 0), -PI / 2), 2.2, 2.0)
							_banner(_ort(Vector3(x + 1.25, 9.4, 0), PI / 2), 2.2, 2.0)
					"tal":
						for n in 13:
							var o := Vector3(x + _z.randf_range(0, 120), -17, s * _z.randf_range(24, 105))
							if n % 4 == 0:
								_haus(_ort(o, _z.randf() * TAU), 9, 7, 6, "putz", Color("efdcb8"))
							elif n % 4 == 1:
								_zypresse(o, _z.randf_range(9, 14))
							else:
								_pinie(o, _z.randf_range(9, 14))
		_b.fertig(k, q[3] != "tal")
		_zieht.append([k, q[0], karte.laufband * float(q[1])])
	_b = alt
	_flocken("e6d2a6", 0.02, 260, 0.2, 4.0)


func _process(dt: float) -> void:
	super(dt)
	for q: Array in _zieht:
		(q[0] as Node3D).position.x = -fmod(_t * float(q[2]), float(q[1]))
	for i in _beine.size():
		_beine[i].rotation.z = sin(_t * 5.6 + (PI if (i % 4) in [1, 2] else 0.0) + (i / 4) * 0.9) * 0.42
	for i in _tiere.size():
		_tiere[i].position.y = absf(sin(_t * 5.6 + i * 0.9)) * 0.035
