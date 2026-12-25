extends Kartenbild
## Kerker: langer Waschsaal unter einem vergitterten Oberlicht, rote Fliesen, Fackeln


func _stimmung() -> Dictionary:
	return {"hoch": -68.0, "seite": 24.0, "sonne": "e4ecff", "kraft": 1.7, "innen": "a99c92", "umlicht": 0.62, "belichtung": 1.2, "schein": 0.5,
		"nebel": "6b655f", "nebel_ab": 10.0, "nebel_bis": 90.0, "nebel_dicht": 0.4, "satt": 1.15}


func _grund() -> Dictionary:
	return {"art": 4, "platte": "cfc3b0", "ritze": "7d7265", "fleck": "b5a48c", "feld": Vector2(40, 40)}


func _stoffe() -> void:
	super()
	_b.stoff("kachel", stein("a9412f", "d9b9a0", Vector2(0.3, 0.3), 0.12, 0.008, 0.32, "marmor", 1.5, 0.6))
	_b.stoff("kachelh", stein("e3d8c2", "a99a84", Vector2(0.3, 0.3), 0.06, 0.008, 0.32, "marmor", 1.5, 0.6))
	_b.stoff("fuge", Bau.matt(Color("e9ddc6"), 0.8))


## Wand mit Fliesensockel, Band und Putz darüber
func _wand(a: Vector3, b: Vector3) -> void:
	_q("putz", Vector3(a.x, 1.9, a.z), b)
	_q("kachel", a, Vector3(b.x, 1.75, b.z))
	_platte("fuge", a, b, 1.75, 1.9, 0.02)
	_platte("marmor", a, b, 0, 0.14, 0.025)


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	match art:
		"zwand", "zfront", "zstufe":
			_wand(a, b)
		"decke":
			_q("putz", a, b)
			if g.x > 20.0:
				for k in 12:
					var x := lerpf(a.x + 1.0, b.x - 1.0, k / 11.0)
					_q("dunkels", Vector3(x - 0.12, a.y - 0.24, a.z), Vector3(x + 0.12, a.y + 0.01, b.z), 0.02)
		"glas":
			for k in 21:  # Gitter wirft sein Muster auf den Boden
				var x := lerpf(a.x, b.x, k / 20.0)
				_q("eisen", Vector3(x - 0.045, a.y - 0.05, a.z), Vector3(x + 0.045, a.y + 0.04, b.z))
			for k in 4:
				var z := lerpf(a.z, b.z, k / 3.0)
				_q("eisen", Vector3(a.x, a.y - 0.08, z - 0.05), Vector3(b.x, a.y + 0.05, z + 0.05))
			var s := MeshInstance3D.new()
			var q := PlaneMesh.new()
			q.size = Vector2(g.x, g.z)
			q.flip_faces = true
			s.mesh = q
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.86, 0.94, 1.0, 0.32)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.emission_enabled = true
			mat.emission = Color(0.75, 0.86, 1.0)
			mat.emission_energy_multiplier = 0.35
			s.material_override = mat
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.position = Vector3(m.x, b.y, m.z)
			add_child(s)
		"pfeiler":
			_q("kachel", a, Vector3(b.x, 1.75, b.z))
			_q("putz", Vector3(a.x, 1.9, a.z), b)
			_platte("fuge", a, b, 1.75, 1.9, 0.03)
			_platte("marmor", a, b, 0, 0.22, 0.05, 0.02)
			_platte("marmor", a, b, b.y - 0.3, b.y - 0.01, 0.07, 0.03)
		"dusche", "nische":
			_q("kachelh", a, b - Vector3(0, 0.07, 0))
			_platte("marmor", a, b, b.y - 0.07, b.y, 0.025, 0.01)
			_platte("kachel", a, b, b.y - 0.42, b.y - 0.22, 0.008)
			_platte("marmor", a, b, 0, 0.1, 0.02)
		"waschtisch":
			_q("kachelh", Vector3(a.x + 0.08, 0, a.z + 0.08), Vector3(b.x - 0.08, b.y - 0.16, b.z - 0.08))
			_q("marmor", Vector3(a.x, b.y - 0.16, a.z), b, 0.03)
			_q("marmor", a, Vector3(b.x, 0.12, b.z), 0.02)
			for s: float in [-1.0, 1.0]:
				for k in 3:
					var p := Vector3(m.x + s * 0.52, b.y, lerpf(a.z + 0.5, b.z - 0.5, k / 2.0))
					_b.dreh("bronze", [Vector2(0, 0.012), Vector2(0.24, 0.012), Vector2(0.3, 0.035), Vector2(0.33, 0.035), Vector2(0.33, 0.0)], 14, _ort(p))
			_b.stab("bronze", Vector3(m.x, b.y + 0.02, a.z + 0.2), Vector3(m.x, b.y + 0.02, b.z - 0.2), 0.03, 0.03, 6)
		"spindblock":
			_q("dunkels", a, b - Vector3(0, 0.06, 0))
			_platte("holzs", a, b, b.y - 0.06, b.y, 0.03, 0.012)
			_platte("balken", a, b, 0, 0.1, 0.02)
			for s: float in [-1.0, 1.0]:
				for k in 5:
					var z := lerpf(a.z, b.z, (k + 0.5) / 5.0)
					var x := m.x + s * g.x * 0.5
					_q("holzs", Vector3(x - 0.02, 0.16, z - 0.25), Vector3(x + 0.02, b.y - 0.13, z + 0.25), 0.008)
					_q("eisen", Vector3(x - 0.035, 0.98, z + 0.14), Vector3(x + 0.035, 1.1, z + 0.18))
					for e in 3:
						_q("schwarz", Vector3(x - 0.024, 1.5 + e * 0.07, z - 0.14), Vector3(x + 0.024, 1.53 + e * 0.07, z + 0.14))
		_:
			super(art, a, b, i)


func _fackel(p: Vector3, n: Vector3) -> void:
	_b.stab("eisen", p, p + n * 0.2 + Vector3(0, 0.12, 0), 0.025, 0.025, 5)
	_b.dreh("eisen", [Vector2(0, -0.05), Vector2(0.05, -0.05), Vector2(0.09, 0.08), Vector2(0.0, 0.08)], 8, _ort(p + n * 0.22 + Vector3(0, 0.15, 0)))
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.26, 0.42)
	q.center_offset = Vector3(0, 0.19, 0)
	m.mesh = q
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://grafik/flamme.gdshader")
	m.material_override = sm
	m.position = _b.lage * (p + n * 0.22 + Vector3(0, 0.2, 0))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_lampe(p + n * 0.5 + Vector3(0, 0.4, 0), "ffa04c", 6.5, 1.5, true)


func _umgebung() -> void:
	_beidseitig(func() -> void:
		# Holztor an der Stirnseite, darüber die Aufschrift
		var t := _ort(Vector3(-17, 0, 0), PI / 2)
		_lq("dunkels", t, -1.15, 1.15, 0, 2.7, 0.0, 0.07)
		for y: float in [0.45, 1.35, 2.25]:
			_lq("eisen", t, -1.15, 1.15, y, y + 0.1, 0.07, 0.095)
		_lq("marmor", t, -1.4, 1.4, 2.7, 2.95, 0.0, 0.1, 0.015)
		for s: float in [-1.0, 1.0]:
			_lq("marmor", t, s * 1.28 - 0.12, s * 1.28 + 0.12, 0, 2.7, 0.0, 0.1, 0.015)
		_schrift("CARCER", t * Transform3D(Basis.IDENTITY, Vector3(0, 3.5, 0.01)), 0.62, Color("8c2f20"))
		_fackel(Vector3(-17, 2.0, 1.75), Vector3.RIGHT)
		_fackel(Vector3(-17, 2.0, -1.75), Vector3.RIGHT)
		_fackel(Vector3(-9.0, 2.3, -6.75), Vector3.BACK)
		_fackel(Vector3(-3.2, 2.3, -6.75), Vector3.BACK)
		_fackel(Vector3(3.2, 2.3, -6.75), Vector3.BACK)
		_fackel(Vector3(9.0, 2.3, -6.75), Vector3.BACK)
		# Mäanderband entlang der Längswand, zwischen den Vorsprüngen
		var x := -12.0
		while x < 12.0:
			if karte.hoechste(x + 0.2, 2.3, -6.6, 0.4, 0.3) < 0.0:
				for q: Array in [[0, 0.34, 0.3, 0.34], [0, 0.04, 0.0, 0.34], [0, 0.24, 0.0, 0.04], [0.2, 0.24, 0.0, 0.2], [0.11, 0.24, 0.17, 0.21], [0.3, 0.34, 0.0, 0.34], [0.3, 0.4, 0.0, 0.04]]:
					_q("rot", Vector3(x + q[0], 3.3 + q[2], -6.75), Vector3(x + q[1], 3.3 + q[3], -6.738))
			x += 0.4)
	_flocken("e8eef8", 0.018, 220, 0.08, 4.0)
