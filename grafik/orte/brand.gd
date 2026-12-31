extends "res://grafik/orte/segelschiff.gd"
## Probe: brennende römische Stadt. Alles sind einzelne Formen, keine Bilder.

const KALKPUTZ := Color("f0e2cc")
const TERRA := Color("cf9a80")
const BLAUGRAU := Color("8fa3b4")
const KOHLE := Color("2e2226")
const KOHLE_HELL := Color("5a4244")
const PLATTE := Color("a89c9a")
const PLATTE_HELL := Color("d0c2b2")
const QUADERTON: Array[Color] = [Color("a3968f"), Color("cbb79c"), Color("eadcc4")]
const WEGHOCH := 0.4
const G := 4.4


func _stimmung() -> Dictionary:
	return {"hoch": -33.0, "seite": -62.0, "sonne": "ffc48c", "kraft": 1.0, "schatten": "9a8fe0", "umlicht": 0.62, "nebel": "c98274", "nebel_ab": 32.0, "nebel_bis": 190.0}


func _licht(s: Dictionary) -> void:
	super(s)
	var h := ShaderMaterial.new()
	h.shader = load("res://grafik/orte/brand_himmel.gdshader")
	h.set_shader_parameter("oben", Color("39406e"))
	h.set_shader_parameter("mitte", Color("a85f78"))
	h.set_shader_parameter("rand", Color("ff9a55"))
	_umwelt.sky.sky_material = h


func _feuerlicht(o: Vector3, weit := 8.0, kraft := 2.6) -> void:
	var l := OmniLight3D.new()
	l.position = o
	l.light_color = Color("ff8a3c")
	l.omni_range = weit
	l.light_energy = kraft
	add_child(l)


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = Transform3D.IDENTITY
	_ton = QUADERTON
	match art:
		"crate":
			_holzkiste(a, b)
		"verschlag":
			_frachtkasten(a, b, [Color("9a6844"), Color("7f5a48"), Color("a87650"), Color("8c6a52")][i % 4])
		"saecke":
			_saecke(a, b)
		"plane":
			_bohlen(a, Vector3(b.x, a.y + 0.16, b.z), 2, 0.3, BRETT)
			_glatt("matt", a + Vector3(0.3, 0.1, 0.3), b - Vector3(0.3, 0.45, 0.3), HOLZ, HOLZ)
			_plane(a + Vector3(0, 0.1, 0), b + Vector3(0, 0.1, 0), Color("6f92ac"))
		"amphorenstand":
			for x in 3:
				for z in 6:
					_krug(Vector3(lerpf(a.x, b.x, (x + 0.5) / 3.0), a.y + 0.12, lerpf(a.z, b.z, (z + 0.5) / 6.0)), f.z(0.98, 1.08), [Color("c8673a"), Color("b9552f"), Color("d98a4e")][wuerfel(3)])
			_bohlen(a, Vector3(b.x, a.y + 0.14, b.z), 2, 0.3, BRETT)
			for z: float in [a.z, b.z - 0.08]:
				_block(Vector3(a.x, a.y + 0.55, z), Vector3(b.x, a.y + 0.7, z + 0.08), HOLZ, HOLZ.lightened(0.1), 0.015)
			for x: float in [a.x, b.x - 0.08]:
				_block(Vector3(x, a.y + 0.55, a.z), Vector3(x + 0.08, a.y + 0.7, b.z), HOLZ, HOLZ.lightened(0.1), 0.015)
		"laden_dach":
			_laden_haus(a, b, KALKPUTZ, "dach")
		"gangwand", "dachlage":
			pass  # siehe gangdach und turmhaus
		"gangdach":
			_ladengang(Vector3(a.x, WEGHOCH, a.z), b)
		"laden_flach":
			_laden_haus(a, b, BLAUGRAU if a.x < -2.0 else TERRA, "flach")
		"laden_brand":
			_laden_haus(a, b, Color("e6b48c"), "brand")
		"turmhaus":
			_laden_haus(a, b, KALKPUTZ if a.z < 0.0 else Color("d98c6c"), "turm")
		"zisterne":
			_mauerkasten(a, b, 0.44)
			for s in 4:
				var q := _seite(a, b, s)
				f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
				for t: float in ([-1.1, 1.1] if q[1] > 2.0 else [0.0]):
					_steinbogen([t, 1.2, 0.0, 1.9, 0.6, "tor"], 0.0, 0.2, 0.26)
					f.platt("matt", _bogenflaeche(t, 0.6, 1.9, 0.108), Vector3.BACK, Color("4a3f56"))
			f.lage = Transform3D.IDENTITY
			for q: Array in [[a.x, b.x, a.z, a.z + 0.4], [a.x, b.x, b.z - 0.4, b.z], [a.x, a.x + 0.4, a.z + 0.4, b.z - 0.4], [b.x - 0.4, b.x, a.z + 0.4, b.z - 0.4]]:
				f.quader("matt", Vector3(q[0] - 0.03, b.y - 0.2, q[2] - 0.03), Vector3(q[1] + 0.03, b.y - 0.002, q[3] + 0.03), QUADERTON[1], QUADERTON[2], 0.01, 0.03)
		"brunnenpfeiler":
			_mauerkasten(a, b - Vector3(0, 0.25, 0), 0.46)
			f.quader("matt", Vector3(a.x - 0.05, b.y - 0.27, a.z - 0.05), Vector3(b.x + 0.05, b.y, b.z + 0.05), QUADERTON[1], QUADERTON[2], 0.02, 0.05)
		"feuerbecken":
			_feuerbecken(Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5))
		"trog":
			_mauerwerk(a, Vector3(a.x + 0.3, b.y, b.z), 2, 0.4, 0.16, 0.8, 0.02)
			_mauerwerk(Vector3(b.x - 0.3, a.y, a.z), b, 2, 0.4, 0.16, 0.8, 0.02)
			f.platt("matt", PackedVector3Array([Vector3(a.x + 0.2, 0.86, a.z), Vector3(b.x - 0.2, 0.86, a.z), Vector3(b.x - 0.2, 0.86, b.z), Vector3(a.x + 0.2, 0.86, b.z)]), Vector3.UP, Color("4f8fa8"))
		"planwagen":
			_planwagen(a, b)
		"schutt":
			_schutt(Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5), (b.x - a.x) * 0.5, b.y - a.y, 26)
		"aquaedukt":
			_aquaedukt(a, b)
		"laube":
			_laube(a, b)
		"stufe":
			f.quader("matt", Vector3(a.x, b.y - 0.42, a.z), b, QUADERTON[1], QUADERTON[2], 0.015, 0.04)
			_mauerwerk(Vector3(a.x if a.x > 0.0 else b.x - 0.35, a.y, a.z), Vector3(a.x + 0.35 if a.x > 0.0 else b.x, b.y - 0.4, b.z), 2, 0.4, 0.0, 0.5, 0.0) if b.y > 0.9 else null
		"gelaender_":
			_reling(a, b)


func _bogenflaeche(x: float, r: float, hoch: float, z: float) -> PackedVector3Array:
	var p := PackedVector3Array([Vector3(x - r, 0.0, z), Vector3(x + r, 0.0, z)])
	for k in 13:
		var w := PI * k / 12.0
		p.append(Vector3(x + cos(w) * r, hoch - r + sin(w) * r, z))
	return p


## Haus im Kasten. art: dach, flach, brand, turm
func _laden_haus(a: Vector3, b: Vector3, ton: Color, art: String) -> void:
	var h := b.y - a.y
	var hin := f.lage
	var wand := h - (0.1 if art == "turm" else 0.14)
	_glatt("matt", a + Vector3(0.22, 0, 0.22), Vector3(b.x - 0.22, a.y + wand - 0.02, b.z - 0.22), Color("3a2c3c"), Color("3a2c3c"))
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.14))
		_lochwand(-l + 0.03, l - 0.03, 0.0, wand, 0.2, [], ton.lerp(PUTZ_UNTEN, 0.5).darkened(0.12), ton, ton)
		_mauerwerk(Vector3(-l, 0, -0.1), Vector3(l, 0.52, 0.13), 0, 0.26, 0.0, 0.6)
		var x := -l + 0.9
		var tor := true
		while x < l - 0.6:
			if tor:
				f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
				var heiss := art == "brand" or (art == "turm" and s % 2 == 1)
				_blindtor(x, 1.1, 1.85, KOHLE_HELL if heiss else [Color("4f8a86"), Color("8a5636"), Color("5f7f9a")][wuerfel(3)])
				f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.14))
			else:
				_brandfenster(x, 1.0, 1.75, art == "brand" or wuerfel(3) == 0)
			tor = not tor
			x += 1.75
		if art == "turm":
			_block(Vector3(-l - 0.02, 2.55, -0.1), Vector3(l + 0.02, 2.75, 0.135), HOLZ, HOLZ.lightened(0.15), 0.03)
			x = -l + 0.75
			while x < l - 0.4:
				_brandfenster(x, 3.2, 4.15, wuerfel(5) < 3)
				x += 1.75
	f.lage = Transform3D.IDENTITY
	for e: Array in [[b.x, b.z, 1, 1], [b.x, a.z, 1, -1], [a.x, b.z, -1, 1], [a.x, a.z, -1, -1]]:
		_ecksteine(Vector3(e[0] - e[2] * 0.05, 0, e[1] - e[3] * 0.05), Vector2(e[2], e[3]), a.y, a.y + wand - 0.05)
	match art:
		"dach", "turm":
			f.lage = _ort(Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5))
			f.dach(b.x - a.x + 0.3, b.z - a.z + 0.3, a.y + wand, 0.5, ZIEGEL.lerp(ZIEGEL_TIEF, 0.25), ZIEGEL_TIEF, HOLZ)
			f.lage = Transform3D.IDENTITY
		"flach":
			_bohlen(Vector3(a.x - 0.08, b.y - 0.15, a.z - 0.05), Vector3(b.x + 0.08, b.y, b.z + 0.05), 0 if b.x - a.x < b.z - a.z else 2, 0.34, BRETT)
		"brand":
			_bohlen(Vector3(a.x - 0.05, b.y - 0.15, a.z), Vector3(b.x + 0.05, b.y - 0.003, b.z + 0.04), 2, 0.36, KOHLE_HELL.lerp(HOLZ, 0.35))
			_feuerlicht(Vector3((a.x + b.x) * 0.5, a.y + 1.4, b.z + 1.0), 6.0, 1.8)
	f.lage = hin


func _brandfenster(x: float, u: float, o: float, gluht: bool) -> void:
	var l := [x, 0.72, u, o, 0.0, "blind"]
	if gluht:
		var p := PackedVector3Array([Vector3(x - 0.36, u, 0.104), Vector3(x + 0.36, u, 0.104), Vector3(x + 0.36, o, 0.104), Vector3(x - 0.36, o, 0.104)])
		f.tri("glut", p[0], p[1], p[2], Vector3.BACK, Vector3.BACK, Vector3.BACK, Color("ffd060", 0.0), Color("ffb848", 0.0), Color("d8501e", 0.0))
		f.tri("glut", p[0], p[2], p[3], Vector3.BACK, Vector3.BACK, Vector3.BACK, Color("ffd060", 0.0), Color("d8501e", 0.0), Color("b83c1c", 0.0))
		for k in 2:  # Ruß über der Öffnung
			f.platt("matt", PackedVector3Array([Vector3(x - 0.3 + k * 0.1, o, 0.107 + k * 0.004), Vector3(x + 0.32 - k * 0.1, o, 0.107 + k * 0.004), Vector3(x + 0.2, o + 0.5 - k * 0.15, 0.107 + k * 0.004), Vector3(x - 0.05, o + 0.8 - k * 0.3, 0.107 + k * 0.004), Vector3(x - 0.24, o + 0.45 - k * 0.15, 0.107 + k * 0.004)]), Vector3.BACK, Color("6a5058") if k == 0 else KOHLE)
	else:
		_dunkel(l)
	_fenster(l, 0.2, Color("4f8a86") if not gluht else KOHLE_HELL, 0 if not gluht else (1 if wuerfel(2) else -1), false)


func _kohlebalken(a: Vector3, b: Vector3, d: float) -> void:
	var m := a.lerp(b, f.z(0.4, 0.6)) + Vector3(f.z(-0.05, 0.05), f.z(-0.04, 0.04), 0)
	f.balken("matt", a, m, d, d * 1.15, KOHLE.lightened(f.z(0, 0.08)))
	f.balken("matt", m - (m - a).normalized() * 0.03, b, d * 0.9, d, KOHLE_HELL)
	var n := (b - m).normalized()
	f.rohr("glut", [b - n * 0.1, b + n * 0.03, b + n * 0.07], [d * 0.42, d * 0.36, 0.0], 5, Color("ffb040", 0.0), Color("e8481a", 0.0))


func _schutt(o: Vector3, r: float, h: float, n: int) -> void:
	for k in n:
		var w := f.z(0, TAU)
		var weit := sqrt(f.z(0, 1))
		var g := f.z(0.14, 0.42) * (1.25 - weit * 0.6)
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)) * Basis(Vector3.RIGHT, f.z(-0.35, 0.35)), o + Vector3(cos(w) * r * weit, (1.0 - weit) * h * 0.5, sin(w) * r * weit * 0.75))
		var c: Color = [STEIN.lerp(SAND, 0.4), ZIEGEL_TIEF, KALKPUTZ.darkened(0.2), STEIN, ZIEGEL][k % 5]
		f.stein("matt", Vector3(-g, -g * 0.4, -g * 0.7), Vector3(g, g * 0.55, g * 0.7), c, c.lightened(0.2), 0.16, 5, 0.03)
	f.lage = Transform3D.IDENTITY


func _planwagen(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var l := (b.z - a.z) * 0.5
	var w := (b.x - a.x) * 0.5
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(m.x, a.y, m.z))
	_glatt("matt", Vector3(-l + 0.3, 0.05, -w + 0.3), Vector3(l - 0.3, 0.8, w - 0.3), KOHLE, KOHLE)
	_bohlen(Vector3(-l, 0.72, -w + 0.1), Vector3(l, 0.86, w - 0.1), 0, 0.3, BRETT)
	for s: float in [-1.0, 1.0]:
		_bohlen(Vector3(-l + 0.04, 0.86, s * (w - 0.14) - 0.05), Vector3(l - 0.04, 1.5, s * (w - 0.14) + 0.05), 0, 0.21, BRETT.darkened(0.1))
		_bohlen(Vector3(s * (l - 0.06) - 0.05, 0.86, -w + 0.2), Vector3(s * (l - 0.06) + 0.05, 1.5, w - 0.2), 2, 0.21, BRETT.darkened(0.15))
		for k in 5:
			var x := lerpf(-l + 0.1, l - 0.1, k / 4.0)
			_block(Vector3(x - 0.06, 0.68, s * (w - 0.05) - 0.05), Vector3(x + 0.06, 1.56, s * (w - 0.05) + 0.05), HOLZ, HOLZ.lightened(0.1), 0.015)
		for x: float in [-l * 0.68, 0.0, l * 0.68]:
			_rolle(Vector3(x, 0.62, s * (w - 0.02)), 0.62, 0.13)
	# Verdeck aus Bahnen, eine Hälfte ist abgebrannt
	var ort := func(u: float, v: float) -> Vector3:
		var y := 1.45 + 1.15 * pow(maxf(cos(v * PI * 0.5), 0.0), 0.62) - 0.06 * absf(sin((u + 1.0) * PI * 2.5))
		return Vector3(lerpf(-l + 0.05, l * 0.45, (u + 1.0) * 0.5), y, v * (w - 0.08))
	_tuch(ort, 20, 12, Color("ecdcc0"), Color("b85a4a"), 4)
	for k in 4:  # nackte Spriegel
		var x := lerpf(l * 0.5, l - 0.1, k / 3.0)
		var p := range(9).map(func(i: int) -> Vector3:
			var v := i / 4.0 - 1.0
			return Vector3(x, 1.45 + 1.12 * pow(maxf(cos(v * PI * 0.5), 0.0), 0.62), v * (w - 0.1)))
		f.rohr("matt", p, p.map(func(_v: Vector3) -> float: return 0.045), 6, KOHLE, KOHLE_HELL)
	_flamme(Vector3(l * 0.72, 0.9, 0.1), 0.5, 5)
	_flamme(Vector3(l * 0.5, 0.9, -0.35), 0.36, 4)
	f.lage = Transform3D.IDENTITY
	_feuerlicht(Vector3(m.x, 2.6, m.z - l * 0.7), 7.0, 2.4)


## Zwei Geschosse Bögen, oben die Wasserrinne
func _aquaedukt(a: Vector3, b: Vector3) -> void:
	_mauerkasten(a, b - Vector3(0, 0.22, 0), 0.52)
	_glatt("matt", Vector3(a.x + 0.4, b.y - 0.3, a.z + 0.4), Vector3(b.x - 0.4, b.y - 0.012, b.z - 0.4), QUADERTON[0], QUADERTON[0])
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
		var n := maxi(1, roundi(l * 2.0 / 2.45))
		for i in n:
			var x := lerpf(-l, l, (i + 0.5) / n)
			for y: Array in [[0.0, 2.35, 0.78], [2.75, 1.85, 0.72]]:
				f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, y[0], -0.1))
				_steinbogen([x, y[2] * 2.0, 0.0, y[1], y[2], "tor"], 0.0, 0.2, 0.28)
				f.platt("matt", _bogenflaeche(x, y[2], y[1], 0.11), Vector3.BACK, Color("51425a"))
		f.lage = q[0]
		var x := -l - 0.03
		while x < l:
			var g := f.z(0.8, 1.3)
			if l - x - g < 0.5:
				g = l + 0.03 - x
			f.quader("matt", Vector3(x + 0.005, 2.5, -0.3), Vector3(x + g - 0.005, 2.74, 0.05), QUADERTON[1], QUADERTON[2], 0.01, 0.03)
			f.quader("matt", Vector3(x + 0.005, b.y - a.y - 0.24, -0.5), Vector3(x + g - 0.005, b.y - a.y - s * 0.002, 0.05), QUADERTON[1], QUADERTON[2], 0.01, 0.03)
			x += g
	f.lage = _seite(a, b, 2)[0]
	_ranke([Vector3(-4.6, 0, 0), Vector3(-4.4, 1.7, 0), Vector3(-4.7, 3.4, 0), Vector3(-4.0, 4.7, 0)], 0.34, EFEU, 9.0)
	_ranke([Vector3(1.4, 5.0, 0), Vector3(1.5, 3.8, 0), Vector3(1.3, 2.7, 0)], 0.3, EFEU, 9.0, false)
	f.lage = Transform3D.IDENTITY


func _feuerbecken(o: Vector3) -> void:
	f.lage = _ort(o)
	f.dreh("matt", [Vector2(0.24, 0), Vector2(0.24, 0.1), Vector2(0.09, 0.18), Vector2(0.09, 0.34), Vector2(0.42, 0.56), Vector2(0.46, 0.68), Vector2(0.36, 0.68), Vector2(0.02, 0.56)], 12, [EISEN, EISEN.lightened(0.1), EISEN, EISEN.lightened(0.15), EISEN.lightened(0.25), EISEN.lightened(0.3), Color("6a2e1c")])
	_flamme(Vector3(0, 0.6, 0), 0.4)
	f.lage = Transform3D.IDENTITY
	_feuerlicht(o + Vector3(0, 1.3, 0), 6.5, 1.8)


## Untergeschoss mit Blendbögen, darauf der Umgang aus Bohlen
func _laube(a: Vector3, b: Vector3) -> void:
	var s := 0 if a.z < 0.0 else 2
	var q := _seite(a, b, s)
	var l: float = q[1]
	f.lage = q[0]
	_mauerwerk(Vector3(-l, 0, -0.4), Vector3(l, G - 0.3, 0), 0, 0.5, 0.0, 1.05)
	for i in 13:
		var x := lerpf(-l, l, (i + 0.5) / 13.0)
		if absf(x) > l - 2.4:
			continue
		f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, WEGHOCH, -0.1))
		if i % 2 == 0:
			_blindtor(x, 1.5, 2.4, [Color("7a4c36"), Color("4f8a86"), Color("6a5a58")][i / 2 % 3])
		else:
			f.lage = q[0] as Transform3D
			_block(Vector3(x - 0.3, WEGHOCH, -0.1), Vector3(x + 0.3, G - 0.7, 0.13), QUADERTON[1], QUADERTON[2], 0.04)
			_block(Vector3(x - 0.42, G - 0.72, -0.1), Vector3(x + 0.42, G - 0.42, 0.2), QUADERTON[1], QUADERTON[2], 0.04)
		f.lage = q[0]
		_balken_grob(Vector3(x, G - 0.3, -1.9), Vector3(x, G - 0.3, 0.32), 0.2, 0.22)
	_bohlen(Vector3(-l, G - 0.17, -1.99), Vector3(l, G, 0.02), 2, 0.34, BRETT)
	f.lage = Transform3D.IDENTITY


func _reling(a: Vector3, b: Vector3) -> void:
	var z := (a.z + b.z) * 0.5
	var n := maxi(2, roundi((b.x - a.x) / 1.55))
	for i in n + 1:
		var x := lerpf(a.x + 0.1, b.x - 0.1, float(i) / n)
		if i % 9 == 5 and i < n:  # hier und da ausgebrochen
			continue
		f.balken("matt", Vector3(x, a.y, z), Vector3(x + f.z(-0.04, 0.04), b.y + 0.04, z), 0.11, 0.11, HOLZ.darkened(0.1), Vector3.RIGHT)
	for y: float in [0.5, 0.95]:
		var p := []
		for i in n * 2 + 1:
			p.append(Vector3(lerpf(a.x, b.x, i / (n * 2.0)), a.y + y + f.z(-0.03, 0.02), z + f.z(-0.012, 0.012)))
		f.rohr("matt", p, p.map(func(_v: Vector3) -> float: return 0.055 if y > 0.6 else 0.04), 6, HOLZ.lightened(0.1), HOLZ.lightened(0.05))


func _umgebung() -> void:
	f.lage = Transform3D.IDENTITY
	_boden_platten()
	_obergeschoss()
	_stirnseiten()
	_dachstuehle()
	_haengender_block()
	_feuerstellen()
	_brandstadt()


func _boden_platten() -> void:
	var lagen := [[-0.03, Vector2(-15.7, -3.35), Vector2(15.3, 3.42)], [WEGHOCH - 0.03, Vector2(-19.24, -11.15), Vector2(19.24, -3.42)], [WEGHOCH - 0.03, Vector2(-19.24, 3.48), Vector2(19.24, 11.15)], [WEGHOCH - 0.035, Vector2(-19.24, -3.4), Vector2(-15.7, 3.46)], [WEGHOCH - 0.035, Vector2(15.3, -3.4), Vector2(19.24, 3.46)]]
	for nr in lagen.size():
		var q: Array = lagen[nr]
		f.lage = _ort(Vector3(0, q[0], 0))
		var p := Bruchpflaster.new(f)
		var strasse := nr == 0
		p.erde = Color("5c4c52")
		p.luecken = 0.8
		p.zelle = 0.42 if strasse else 0.6
		p.gras = [Color("6f7a44"), Color("b8a860")]
		p.waechst = func(_o: Vector3) -> bool: return wuerfel(3) == 0
		p.farbe = func(_o: Vector2) -> Color:
			var ton := (Color("857b88") if strasse else PLATTE).lerp(PLATTE_HELL, f.z(0.0, 0.35 if strasse else 0.95))
			return ton.darkened(f.z(0, 0.1))
		p.lege(q[1], q[2])
	f.lage = Transform3D.IDENTITY
	for s: Array in [[-3.41, 1.0], [3.48, -1.0]]:  # hoher Randstein
		var x := -15.7
		while x < 15.3:
			var g := minf(f.z(0.7, 1.3), 15.3 - x)
			f.stein("matt", Vector3(x + 0.008, -0.05, s[0] - 0.16), Vector3(x + g - 0.008, WEGHOCH + 0.012, s[0] + 0.16), STEIN.lerp(SAND, 0.35), STEIN_OBEN.darkened(0.06), 0.03, 3, 0.04)
			x += g
	for x: float in [-15.7, 15.3]:
		for k in 7:
			f.stein("matt", Vector3(x - 0.16, -0.05, -3.4 + k * 0.98), Vector3(x + 0.16, WEGHOCH + 0.01, -3.4 + (k + 1) * 0.98 - 0.01), STEIN.lerp(SAND, 0.35), STEIN_OBEN.darkened(0.06), 0.03, 3, 0.04)


## Rückwand des Umgangs mit Rundbogennischen und krummen Bogenstreben wie die Spanten auf den Bildern
func _obergeschoss() -> void:
	for s: float in [-1.0, 1.0]:
		var hin := Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(0, G, s * 13.14))
		f.lage = hin
		_lochwand(-19.24, 19.24, 0.0, 3.6, 0.2, [], Color("a86a58"), Color("d8a486"), KALKPUTZ)
		for i in 14:
			var x := lerpf(-18.6, 18.6, i / 13.0)
			f.lage = hin
			var p := []
			for k in 8:
				var w := PI * 0.5 * k / 7.0
				p.append(Vector3(x + 0.03 * sin(k * 2.0 + i), 1.5 + sin(w) * 1.95, 0.2 + (1.0 - cos(w)) * 1.75))
			p.push_front(Vector3(x, 0, 0.2))
			for k in p.size() - 1:
				f.balken("matt", p[k], p[k + 1] + (p[k + 1] - p[k]).normalized() * 0.03, 0.3, 0.26, HOLZ if i % 4 != 2 else KOHLE_HELL, Vector3.RIGHT)
			if i < 13:
				var mx := x + 1.43
				if i % 3 == 1:
					f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0))
					_blindtor(mx, 1.2, 2.1, Color("6a4636"))
				else:
					_brandfenster(mx, 1.1, 2.0, i % 3 == 0)
				if i % 4 == 1:  # Fackel
					f.lage = hin
					f.rohr("matt", [Vector3(x + 0.5, 1.3, 0.12), Vector3(x + 0.5, 1.75, 0.34)], [0.035, 0.06], 6, HOLZ, KOHLE)
					_flamme(Vector3(x + 0.5, 1.74, 0.34), 0.17, 3)
					_feuerlicht(hin * Vector3(x + 0.5, 2.0, 0.8), 5.5, 1.6)
		f.lage = hin  # Dach über dem Umgang, in der Mitte ist es verbrannt
		for q: Array in [[-19.4, -11.4, 0], [11.4, 19.4, 0]]:
			f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0))
			_pultdach(q[0], q[1], -0.15, 2.35, 3.35, 0.65, 4)
	f.lage = Transform3D.IDENTITY


func _stirnseiten() -> void:
	for s: float in [-1.0, 1.0]:
		var hin := Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * 19.3, 0, 0))
		f.lage = hin
		_mauerwerk(Vector3(-13.3, 0, -0.45), Vector3(13.3, 7.0, 0.0), 0, 0.6, 0.0, 1.3)
		for i in 10:  # Halbsäulen wie die Felder der Stirnwand auf den Bildern
			var x := -8.1 + i * 1.8
			if absf(x) < 1.6:
				continue
			f.lage = hin * _ort(Vector3(x, WEGHOCH, 0.05))
			f.dreh("matt", [Vector2(0.42, 0), Vector2(0.42, 0.2), Vector2(0.33, 0.3), Vector2(0.3, 3.2), Vector2(0.27, 5.6), Vector2(0.42, 5.9), Vector2(0.42, 6.1)], 12, [QUADERTON[1], QUADERTON[2], KALKPUTZ, KALKPUTZ, QUADERTON[2], QUADERTON[1]])
		f.lage = hin * _ort(Vector3(0, WEGHOCH, 0.0))
		_blindtor(0.0, 2.3, 3.6, Color("7a4636"))
		f.lage = hin
		var x := -13.4
		while x < 13.3:
			var g := minf(f.z(1.1, 1.9), 13.4 - x)
			f.quader("matt", Vector3(x + 0.006, 6.5, -0.7), Vector3(x + g - 0.006, 7.05, 0.5), QUADERTON[1], QUADERTON[2], 0.02, 0.05)
			f.quader("matt", Vector3(x + 0.006, 7.04, -0.7), Vector3(x + g - 0.006, 7.4 + (f.z(0.0, 1.1) if absf(x) > 4.0 else 0.0), 0.25), QUADERTON[0], QUADERTON[2], 0.06, 0.06)
			x += g
		for k: float in [-1.9, 1.9]:
			f.lage = Transform3D.IDENTITY
			_feuerbecken(hin * Vector3(k, WEGHOCH, 0.7))
	f.lage = Transform3D.IDENTITY


## Ausgebrannte Dachstühle über beiden Langseiten, an derselben Stelle wie die schrägen Klappen auf den Bildern
func _dachstuehle() -> void:
	for s: float in [-1.0, 1.0]:
		var hin := Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(0, G + 3.7, s * 13.3))
		f.lage = hin
		var o := func(u: float, v: float) -> Vector3: return Vector3(lerpf(-11.2, 11.2, u), v * 5.2, 0.2 - v * 4.6)
		for i in 15:
			var u := i / 14.0
			var v := f.z(0.55, 1.05) if i % 4 else 1.05
			_kohlebalken(o.call(u, 0.0), o.call(u + f.z(-0.006, 0.006), v), 0.26)
		for k in 6:
			var v := k / 5.0
			var u := 0.0
			while u < 0.97:
				var u1 := minf(u + f.z(0.16, 0.34), 1.0)
				if f.wuerfel.randf() < 0.88 - v * 0.42:
					f.balken("matt", o.call(u, v) + Vector3(0, 0.16, 0.1), o.call(u1, v + f.z(-0.012, 0.012)) + Vector3(0, 0.16, 0.1), 0.17, 0.15, KOHLE_HELL)
				u = u1
		for k in 26:  # Reste der Ziegel
			var u := f.z(0.02, 0.98)
			var v := f.z(0.02, 0.4)
			var m: Vector3 = o.call(u, v)
			f.lage = hin * Transform3D(Basis(Vector3.RIGHT, 0.846), m + Vector3(0, 0.27, 0.2))
			f.quader("matt", Vector3(-0.6, -0.05, -0.36), Vector3(0.6, 0.05, 0.36), ZIEGEL.lerp(ZIEGEL_TIEF, f.z(0, 0.9)), ZIEGEL, 0.02, 0.03)
			f.lage = hin
		for k in 6:
			var u := (k + f.z(0.2, 0.8)) / 6.0
			_flamme(o.call(u, f.z(0.05, 0.5)) + Vector3(0, 0.15, 0), f.z(0.6, 1.15), 5)
	f.lage = Transform3D.IDENTITY


## Marmorblock am Baukran, dort wo auf den Bildern der Container hängt
func _haengender_block() -> void:
	_ton = QUADERTON
	f.lage = _ort(Vector3(19.9, 6.2, -2.6))
	for s: float in [-1.0, 1.0]:
		_balken_grob(Vector3(1.4, 0, s * 1.5), Vector3(-6.6, 9.0, s * 0.18), 0.42, 0.42)
	for k in 5:
		var t := 0.12 + k * 0.17
		f.balken("matt", Vector3(1.4, 0, -1.5).lerp(Vector3(-6.6, 9.0, -0.18), t), Vector3(1.4, 0, 1.5).lerp(Vector3(-6.6, 9.0, 0.18), t), 0.2, 0.2, HOLZ)
	_balken_grob(Vector3(4.2, 0, 0), Vector3(-1.0, 3.4, 0), 0.3, 0.3)
	_rolle(Vector3(1.6, 2.3, 1.9), 2.2, 0.7)
	var haken := Vector3(-6.6, 8.8, 0)
	var last := Vector3(-6.7, 3.9, 0)
	f.rohr("matt", [haken, last + Vector3(0, 1.4, 0)], [0.05, 0.05], 6, SEIL, SEIL)
	f.rohr("matt", [haken, Vector3(1.0, 2.6, 1.4)], [0.04, 0.04], 6, SEIL, SEIL)
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 0.07), last)
	f.stein("matt", Vector3(-1.1, -2.2, -1.9), Vector3(1.1, 0, 1.9), Color("d8ccc6"), Color("f4ece2"), 0.02, 5, 0.07)
	for x: float in [-0.7, 0.7]:
		for z: float in [-1.2, 1.2]:
			f.rohr("matt", [Vector3(x, 0.02, z), Vector3(0, 1.4, 0)], [0.035, 0.035], 5, SEIL, SEIL)
	for z: float in [-1.2, 1.2]:
		_block(Vector3(-1.14, -2.24, z - 0.07), Vector3(1.14, 0.04, z + 0.07), SEIL.darkened(0.2), SEIL, 0.02)
	f.lage = Transform3D.IDENTITY


func _feuerstellen() -> void:
	for q: Array in [[-13.2, 8.0, 0.42, 0.5], [6.6, -8.6, 0.42, 0.45], [2.9, 9.6, 0.42, 0.55], [-8.3, -9.6, 0.5, 0.6]]:
		_schutt(Vector3(q[0], WEGHOCH, q[1]), 0.65, 0.2, 9)
		for k in 4:
			var w := f.z(0, TAU)
			_kohlebalken(Vector3(q[0] + cos(w) * 0.7, WEGHOCH + 0.05, q[1] + sin(w) * 0.7), Vector3(q[0] - cos(w) * 0.3, WEGHOCH + 0.5, q[1] - sin(w) * 0.3), 0.12)
		_flamme(Vector3(q[0], q[2] + 0.1, q[1]), q[3], 5)
		_feuerlicht(Vector3(q[0], 1.7, q[1]), 6.5, 2.2)
	for k in 46:  # flache Splitter und Glut am Boden, keine Deckung
		var o := Vector3(f.z(-15, 15), 0.0, f.z(-10.6, 10.6))
		o.y = WEGHOCH if absf(o.z) > 3.7 else 0.0
		if absf(absf(o.z) - 3.45) < 0.35 or not _frei_oben(o):
			continue
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), o)
		var g := f.z(0.06, 0.17)
		var c: Color = [ZIEGEL, ZIEGEL_TIEF, KALKPUTZ.darkened(0.15), KOHLE][k % 4]
		f.stein("matt", Vector3(-g, -0.02, -g * 0.7), Vector3(g, g * 0.6, g * 0.7), c, c.lightened(0.12), 0.15, 3, 0.02)
	f.lage = Transform3D.IDENTITY


func _frei_oben(o: Vector3) -> bool:
	for i in karte.fest:
		if karte.bis[i].y > 0.5 and o.x > karte.von[i].x - 0.2 and o.x < karte.bis[i].x + 0.2 and o.z > karte.von[i].z - 0.2 and o.z < karte.bis[i].z + 0.2:
			return false
	return true


## Rauch aus einzelnen Ballen, unten vom Feuer beleuchtet
func _rauchsaeule(o: Vector3, g: float, hoch: float) -> void:
	var n := 34
	for k in n:
		var t := float(k) / n
		var r := g * lerpf(0.5, 1.9, t) * f.z(0.5, 1.2)
		var weit := g * lerpf(0.4, 1.9, t)
		var m := o + Vector3(t * t * hoch * 0.7 + f.z(-1.0, 1.0) * weit, t * hoch, f.z(-1.0, 1.0) * weit)
		var dunkel := Color("4a3a50").lerp(Color("85688a"), t)
		var glueht := Color("e8703c").lerp(dunkel, smoothstep(0.0, 0.38, t))
		_wolke(m, Vector3(r, r * 0.8, r), glueht, dunkel.lightened(0.1))


func _wolke(m: Vector3, r: Vector3, unten: Color, oben: Color, wo: Form = null) -> void:
	if wo == null:
		wo = fern
	var ph := f.z(0, 9)
	var p := func(i: int, k: int) -> Array:
		var h := PI * i / 9.0
		var w := TAU * k / 14.0
		var n := Vector3(sin(h) * cos(w), cos(h), sin(h) * sin(w))
		return [m + n * r * (1.0 + 0.13 * sin(n.x * 5.0 + ph) * cos(n.z * 4.0 - ph) + 0.08 * sin(n.y * 7.0 + ph)), n, unten.lerp(oben, smoothstep(-0.7, 0.5, n.y))]
	for i in 9:
		for k in 14:
			var q := [p.call(i, k), p.call(i, k + 1), p.call(i + 1, k + 1), p.call(i + 1, k)]
			wo.tri("matt", q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], q[0][2], q[1][2], q[2][2])
			wo.tri("matt", q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], q[0][2], q[2][2], q[3][2])


func _brandstadt() -> void:
	var nr := 0
	for r in 4:
		var n := 14 + r * 7
		for k in n:
			var w := TAU * (k + 0.5 * (r % 2)) / n + f.z(-0.04, 0.04)
			var weit := 36.0 + r * 15.0
			var o := Vector3(cos(w) * (weit + 9.0), -0.5 + r * 2.4, sin(w) * weit)
			_haus_fern(o, f.z(-0.4, 0.4) + (PI * 0.5 if k % 2 else 0.0), f.z(7, 11), f.z(6, 8), f.z(6.0, 10.5), [KALKPUTZ, Color("d9a184"), Color("c9b6a4"), Color("b98a7c")][nr % 4])
			if nr % 3 == 0:
				var alt := f
				f = fern  # dieselbe Flamme, nur im Umland
				for e in 3:
					_flamme(o + Vector3(f.z(-3, 3), f.z(8.5, 10.5), f.z(-2, 2)), f.z(1.4, 2.7), 4)
				f = alt
			nr += 1
	for q: Array in [[44, -20, 3.2, 44], [58, 16, 4.0, 52], [30, 48, 3.0, 40], [-52, 28, 3.6, 46], [-40, -44, 3.4, 44], [6, -56, 3.2, 42], [72, -6, 4.4, 58]]:
		_rauchsaeule(Vector3(q[0], 9, q[1]), q[2], q[3])
	_tempel(Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.35), Vector3(84, 9, -26)), 2.0, 8.0)


func _gelaende() -> void:
	for x in 24:
		for z in 24:
			var a := Vector3(-168 + x * 14.0, 0, -168 + z * 14.0)
			var y := func(v: Vector3) -> float: return -0.6 + smoothstep(30.0, 110.0, Vector2(v.x * 0.85, v.z).length()) * 13.0
			var q := [a, a + Vector3(14, 0, 0), a + Vector3(14, 0, 14), a + Vector3(0, 0, 14)]
			for i in 4:
				q[i].y = y.call(q[i])
			fern.platt("matt", PackedVector3Array(q), Vector3.UP, Color("7a5c58"))


func _waechst(_o: Vector3) -> bool:
	return false


## Weiche Säcke, jeder ein eigener Körper, versetzt gestapelt. Der Stapel füllt seinen Kasten.
func _saecke(a: Vector3, b: Vector3) -> void:
	f.lage = Transform3D.IDENTITY
	var g := b - a
	_glatt("matt", a + Vector3(0.2, 0, 0.2), b - Vector3(0.2, 0.2, 0.2), Color("8a6a50"), Color("8a6a50"))
	var lagen := maxi(2, roundi(g.y / 0.36))
	var nx := maxi(2, roundi(g.x / 0.85))
	var nz := maxi(2, roundi(g.z / 0.62))
	var h := g.y / lagen
	for r in lagen:
		for x in nx:
			for z in nz:
				if x > 0 and x < nx - 1 and z > 0 and z < nz - 1 and r < lagen - 1:
					continue
				var m := Vector3(lerpf(a.x, b.x, (x + 0.5) / nx), a.y + (r + 0.5) * h, lerpf(a.z, b.z, (z + 0.5) / nz))
				m += Vector3(f.z(-0.04, 0.04), 0, f.z(-0.04, 0.04) + (0.05 if r % 2 else -0.05))
				var c := Color("d8bd92").lerp(Color("b08c68"), f.z(0, 1))
				_wolke(m, Vector3(g.x / nx * 0.56, h * 0.74, g.z / nz * 0.6), c.darkened(0.18), c.lightened(0.08), f)


## Ladenhaus, durch das man der Länge nach hindurchläuft. Innen 2,2 m hoch, an beiden Enden ein Steinbogen.
func _ladengang(a: Vector3, b: Vector3) -> void:
	var hoch := 2.2
	var l := (b.x - a.x) * 0.5
	var w := (b.z - a.z) * 0.5
	var m := Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5)
	var ton := KALKPUTZ
	for s: float in [-1.0, 1.0]:
		var hin := Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), m)
		f.lage = hin * _ort(Vector3(0, 0, w - 0.1))  # Längswand, innen gleich weit wie der Kasten
		_lochwand(-l + 0.05, l - 0.05, 0.0, hoch, 0.19, [], ton.lerp(PUTZ_UNTEN, 0.5).darkened(0.12), ton, ton.darkened(0.06))
		for k in 4:  # Holzpfosten bündig an der Innenseite
			var x := lerpf(-l + 0.9, l - 0.9, k / 3.0)
			_block(Vector3(x - 0.08, 0, -0.125), Vector3(x + 0.08, hoch, -0.08), HOLZ, HOLZ.lightened(0.12), 0.015)
		f.lage = Transform3D(Basis(Vector3.UP, s * PI * 0.5), m + Vector3(s * (l - 0.12), 0, 0))
		var loch := [0.0, (w - 0.2) * 2.0, 0.0, hoch, 0.3, "tor"]
		_lochwand(-w + 0.02, w - 0.02, 0.0, hoch + 0.02, 0.2, [loch], ton, ton, ton)
		_steinbogen(loch, 0.0, 0.2, 0.2)
	f.lage = Transform3D.IDENTITY
	_bohlen(Vector3(a.x + 0.05, a.y + hoch, a.z + 0.05), Vector3(b.x - 0.05, a.y + hoch + 0.06, b.z - 0.05), 2, 0.3, BRETT)
	for k in 6:
		var x := lerpf(a.x + 0.5, b.x - 0.5, k / 5.0)
		_block(Vector3(x - 0.07, a.y + hoch - 0.09, a.z + 0.15), Vector3(x + 0.07, a.y + hoch + 0.02, b.z - 0.15), HOLZ.darkened(0.15), HOLZ, 0.015)
	f.lage = _ort(Vector3(m.x, 0, m.z))
	f.dach(b.x - a.x + 0.3, b.z - a.z + 0.3, a.y + hoch + 0.07, 0.45, ZIEGEL.lerp(ZIEGEL_TIEF, 0.25), ZIEGEL_TIEF, HOLZ)
	f.lage = _ort(m + Vector3(0.3, 0, -w + 0.2))  # Fackel an der Wand
	f.rohr("matt", [Vector3(0, 1.45, 0), Vector3(0, 1.72, 0.12)], [0.03, 0.05], 6, HOLZ, KOHLE)
	_flamme(Vector3(0, 1.7, 0.12), 0.11, 3)
	f.lage = Transform3D.IDENTITY
	_feuerlicht(m + Vector3(0.3, 1.5, 0.2), 5.5, 1.5)

