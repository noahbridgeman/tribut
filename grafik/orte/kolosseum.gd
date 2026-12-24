extends Kartenbild
## Kolosseum: ovale Sandarena, Ränge voller Zuschauer, Sonnensegel

var _ring: PackedVector2Array = []  # innere Kante der Mauer, von oben im Kreis


func _stimmung() -> Dictionary:
	return {"hoch": -56.0, "seite": -30.0, "sonne": "ffe9c0", "kraft": 1.75, "oben": "4f96cc", "mitte": "a9d3de", "rand": "f4e8c8", "grund": "c8a878", "nebel": "e8d6b0", "nebel_ab": 50.0}


func _grund() -> Dictionary:
	return {"art": 3, "platte": "e8c48c", "ritze": "cf9f66", "feld": Vector2(60, 60)}


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	match art:
		"amauer":
			pass  # als glatter Ring gezeichnet, siehe _raenge
		"altar":
			_q("travertin", Vector3(a.x + 0.1, a.y + 0.18, a.z + 0.1), Vector3(b.x - 0.1, b.y - 0.16, b.z - 0.1))
			_q("marmor", a, Vector3(b.x, a.y + 0.18, b.z), 0.02)
			_q("marmor", Vector3(a.x, b.y - 0.16, a.z), b, 0.02)
		"statue":
			_statue(Vector3(m.x, a.y, m.z), PI / 2, "minotaur", Color("c99a4a"), 1.1)
		"bruestung":
			_q("travertin", Vector3(a.x + 0.05, a.y, a.z + 0.08), Vector3(b.x - 0.05, b.y - 0.13, b.z - 0.08))
			_q("marmor", Vector3(a.x, b.y - 0.13, a.z), b, 0.025)
			_q("marmor", a, Vector3(b.x, a.y + 0.12, b.z), 0.02)
			var s := -signf(m.z)
			_banner(_ort(Vector3(m.x, b.y - 0.05, m.z + s * (g.z * 0.5 + 0.03)), 0.0 if s > 0 else PI), 1.0, 1.15)
		"thron":
			var s := -signf(m.z)
			_q("marmor", a, Vector3(b.x, a.y + 0.5, b.z), 0.03)
			_q("rot", Vector3(a.x + 0.12, a.y + 0.5, a.z + 0.12), Vector3(b.x - 0.12, a.y + 0.58, b.z - 0.12), 0.03)
			var z0 := m.z - s * g.z * 0.5
			_q("marmor", Vector3(a.x, a.y + 0.5, minf(z0, z0 + s * 0.35)), Vector3(b.x, b.y, maxf(z0, z0 + s * 0.35)), 0.04)
			_q("rot", Vector3(a.x + 0.12, a.y + 0.7, minf(z0 + s * 0.35, z0 + s * 0.38)), Vector3(b.x - 0.12, b.y - 0.2, maxf(z0 + s * 0.35, z0 + s * 0.38)))
			for x: float in [a.x + 0.06, b.x - 0.06]:
				_q("marmor", Vector3(x - 0.07, a.y + 0.5, a.z + 0.1), Vector3(x + 0.07, a.y + 0.9, b.z - 0.1), 0.02)
			_b.brocken("gold", Vector3(m.x, b.y + 0.12, z0 + s * 0.18), Vector3.ONE * 0.16, Transform3D.IDENTITY, 1)
		"palisade":
			var o := _lokal(a, b)
			var t: Transform3D = o["t"]
			var n := maxi(3, roundi(o["l"] / 0.27))
			for k in n:
				var x: float = -o["l"] * 0.5 + (k + 0.5) * o["l"] / n
				var h: float = o["h"] - _z.randf_range(0.0, 0.06)
				var r: float = o["l"] / n * 0.54
				_b.stab("stamm", Vector3(x, 0, 0), Vector3(x, h - 0.16, 0), r, r, 7, t, false, Color(1.15, 1.1, 1.0).lerp(Color(0.9, 0.88, 0.85), _z.randf()))
				_b.stab("stamm", Vector3(x, h - 0.16, 0), Vector3(x, h + 0.08, 0), r, 0.0, 7, t, false, Color(1.3, 1.22, 1.1))
			for y: float in [0.35, o["h"] - 0.5]:
				_lq("balken", t, -o["l"] * 0.5, o["l"] * 0.5, y, y + 0.12, -o["w"] * 0.5, o["w"] * 0.5, 0.01)
			if o["h"] > 1.8:
				for s: float in [-1.0, 1.0]:
					for x: float in [-1.25, 0.0, 1.25]:
						_scutum(t * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(x, 1.05, s * (o["w"] * 0.5 - 0.02))))
		"wagen":
			_karren(a, b, false, "heu")
		_:
			super(art, a, b, i)


## Gewölbter Legionärsschild
func _scutum(t: Transform3D) -> void:
	var c := Color("a8302a")
	for k in 4:
		var w0 := (k / 4.0 - 0.5) * 1.3
		var w1 := ((k + 1) / 4.0 - 0.5) * 1.3
		var p := func(w: float, y: float) -> Vector3: return t * Vector3(sin(w) * 0.55, y, cos(w) * 0.55 - 0.42)
		_b.viereck("farbe", p.call(w0, -0.6), p.call(w0, 0.6), p.call(w1, 0.6), p.call(w1, -0.6), c)
	_lq("gold", t, -0.04, 0.04, -0.58, 0.58, 0.12, 0.142)
	_lq("gold", t, -0.3, 0.3, -0.04, 0.04, 0.08, 0.138)
	_b.brocken("gold", t * Vector3(0, 0, 0.14), Vector3(0.13, 0.13, 0.06), Transform3D.IDENTITY, 1)


func _p(k: int, aus: float, y: float) -> Vector3:
	var n := _ring.size()
	var q := _ring[posmod(k, n)]
	var d := _ring[posmod(k + 1, n)] - _ring[posmod(k - 1, n)]
	var r := Vector2(d.y, -d.x).normalized()
	if r.dot(q) < 0.0:
		r = -r
	return Vector3(q.x + r.x * aus, y, q.y + r.y * aus)


func _band(id: String, d0: float, y0: float, d1: float, y1: float, ton := Color.WHITE) -> void:
	for k in _ring.size():
		_b.viereck(id, _p(k, d0, y0), _p(k, d1, y1), _p(k + 1, d1, y1), _p(k + 1, d0, y0), ton)


func _raenge() -> void:
	# Innere Ecken der gestuften Mauer im ersten Viertel, dann vierfach gespiegelt
	var viertel: Array[Vector2] = []
	for i in karte.fest:
		if karte.arten[i] == "amauer" and karte.von[i].x > 1.0 and karte.von[i].z > 0.5:
			viertel.append(Vector2(karte.von[i].x, karte.von[i].z))
	viertel.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x > q.x)
	var voll: Array[Vector2] = [Vector2(karte.halb_x, viertel[0].y)]
	voll.append_array(viertel)
	var rest := voll[-1].x
	for k in range(1, 5):  # gerade Strecke entlang der Loge
		if rest > 0.8:
			voll.append(Vector2(rest * (1.0 - k / 5.0), karte.halb_z))
	for q in voll:
		_ring.append(q)
	for k in range(voll.size() - 1, -1, -1):
		_ring.append(Vector2(-voll[k].x, voll[k].y))
	for k in voll.size():
		_ring.append(Vector2(-voll[k].x, -voll[k].y))
	for k in range(voll.size() - 1, -1, -1):
		_ring.append(Vector2(voll[k].x, -voll[k].y))
	_band("travertin", 0.0, 0.0, 0.0, 3.0)
	_band("rot", -0.02, 0.0, -0.02, 0.7)
	_band("marmor", -0.035, 0.7, -0.035, 0.84)
	_band("marmor", -0.035, 0.84, 0.0, 0.84)
	_band("marmor", 0.0, 2.98, -0.08, 2.98)
	_band("marmor", -0.08, 2.98, -0.08, 3.2)
	_band("marmor", -0.08, 3.2, 0.5, 3.2)
	_band("quader", 0.5, 3.2, 0.5, 2.7)
	var sitze: Array[Transform3D] = []
	var d := 0.5
	var y := 2.7
	for rang in 2:
		for r in (6 if rang == 0 else 7):
			_band("travertin", d, y, d, y + 0.46)
			_band("marmor", d, y + 0.46, d + 0.85, y + 0.46, Color(0.94, 0.91, 0.86))
			for k in _ring.size():
				var a := _p(k, d + 0.45, y + 0.46)
				var b := _p(k + 1, d + 0.45, y + 0.46)
				var l := a.distance_to(b)
				var u := _z.randf_range(0.2, 0.8)
				while u < l:
					var q := a.lerp(b, u / l)
					sitze.append(Transform3D(Basis(Vector3.UP, atan2(-q.x, -q.z)).scaled(Vector3.ONE * _z.randf_range(0.9, 1.15)), q))
					u += _z.randf_range(0.62, 1.5)
			d += 0.85
			y += 0.46
		_band("travertin", d, y, d + 1.1, y)
		d += 1.1
		if rang == 0:
			_band("travertin", d, y, d, y + 1.5)
			_band("marmor", d - 0.06, y + 1.5, d - 0.06, y + 1.7)
			_band("marmor", d - 0.06, y + 1.7, d + 0.02, y + 1.7)
			y += 1.7
	# Säulengang oben und Sonnensegel
	_band("ziegel", d, y, d, y + 5.0)
	_band("marmor", d - 0.3, y + 5.0, d - 0.3, y + 5.4)
	_band("marmor", d - 0.3, y + 5.4, d + 0.9, y + 5.4)
	_band("marmor", d, y + 5.0, d - 0.3, y + 5.0)
	for k in _ring.size():
		var a := _p(k, d - 0.3, y)
		if k % 2 == 0:
			_b.stab("glatt", a, a + Vector3(0, 5.0, 0), 0.24, 0.2, 8)
			_b.stab("balken", _p(k, d + 0.5, y + 5.0), _p(k, d + 0.5, y + 9.5), 0.1, 0.07, 5)
		var o := _p(k, d - 0.2, y + 5.3)
		var o1 := _p(k + 1, d - 0.2, y + 5.3)
		var i0 := _p(k, d - 6.0, y + 4.2)
		var i1 := _p(k + 1, d - 6.0, y + 4.2)
		var c := Color("b8493a") if k % 2 else Color("f0e2c4")
		_b.viereck("stoff", o, o1, i1, i0, c)
		_b.viereck("stoff", i0, i1, o1, o, c)
	_publikum(sitze)


func _publikum(sitze: Array[Transform3D]) -> void:
	var b := Bau.new()
	b.stoff("p", null)
	b.dreh("p", [Vector2(0, 0), Vector2(0.25, 0), Vector2(0.15, 0.55), Vector2(0, 0.6)], 5)
	b.kasten("p", Vector3(-0.21, 0.36, -0.08), Vector3(0.21, 0.5, 0.08))
	b.brocken("p", Vector3(0, 0.76, 0), Vector3.ONE * 0.12)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = b.netze()[0][0]
	sitze.shuffle()
	var n := mini(1900, sitze.size())
	mm.instance_count = n
	var toene := ["efe2c8", "e0cba4", "b5402e", "c9793a", "7d93a6", "f3ecdd", "8c9a62", "d9a94a", "a86b52", "f1e6cf"]
	for k in n:
		mm.set_instance_transform(k, sitze[k])
		mm.set_instance_color(k, Color(toene[k % 10]))
		mm.set_instance_custom_data(k, Color(_z.randf(), _z.randf(), _z.randf()))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://grafik/publikum.gdshader")
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _umgebung() -> void:
	_raenge()
	_q("rot", Vector3(-2.4, 1.26, -1.75), Vector3(2.4, 1.268, 1.75))
	_beidseitig(func() -> void:
		var t := _ort(Vector3(-18.98, 0, 0), PI / 2)  # Fallgitter an der Stirnseite
		_lq("schwarz", t, -1.35, 1.35, 0, 2.5, 0.0, 0.03)
		for k in 8:
			_lq("eisen", t, lerpf(-1.2, 1.2, k / 7.0) - 0.035, lerpf(-1.2, 1.2, k / 7.0) + 0.035, 0, 2.5, 0.035, 0.08)
		for y: float in [0.5, 1.1, 1.7, 2.3]:
			_lq("eisen", t, -1.35, 1.35, y - 0.035, y + 0.035, 0.03, 0.06)
		for s: float in [-1.0, 1.0]:
			_lq("marmor", t, s * 1.55 - 0.2, s * 1.55 + 0.2, 0, 2.6, 0.0, 0.14, 0.02)
			_banner(t * Transform3D(Basis.IDENTITY, Vector3(s * 2.6, 2.85, 0.06)), 0.8, 1.6)
		_lq("marmor", t, -1.95, 1.95, 2.5, 2.9, 0.0, 0.17, 0.02)
		for x: float in [-7.4, 7.4]:
			_schale(Vector3(x, 3.2, -12.2), 7.5)
		_banner(_ort(Vector3(-9.5, 3.0, -11.0), 0.35), 0.9, 1.7, Color("d9a13e")))
	_flocken("e8d0a0", 0.02, 200, 0.12, 5.0)
