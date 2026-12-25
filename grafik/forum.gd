class_name Forum
extends Kartenbild
## Zeichnet die Karte Forum aus den Kästen von Karte. Verzierungen ragen höchstens wenige Zentimeter
## über die Kästen hinaus, damit Optik und Treffer zusammenpassen.


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	var h := b.y
	match art:
		"rmauer":
			_q("travertin", a, b)
			_platte("marmor", a, b, h - 0.17, h + 0.02, 0.06)
			_platte("ziegel", a, b, 0, 0.46, 0.03)
			_platte("travertin", a, b, 0.46, 0.52, 0.045)
		"podest":
			_q("travertin", a, b - Vector3(0, 0.02, 0))
			_platte("marmor", a, b, h - 0.1, h, 0.025)
		"cella":
			_q("travertin", a, b)
			_platte("rot", a, b, a.y + 0.1, a.y + 0.92, 0.01, 0)
			_platte("marmor", a, b, a.y + 0.92, a.y + 1.02, 0.028)
			_platte("marmor", a, b, a.y + 0.002, a.y + 0.1, 0.028)
		"saeule":
			_saeule(m.x, m.z, a.y, g.y, g.x * 0.42)
		"tempeldach":
			_q("marmor", a, b, 0.02)
			for s: float in [-1.0, 1.0]:  # Zahnschnitt an den Langseiten
				for k in 22:
					var z := lerpf(a.z + 0.15, b.z - 0.15, k / 21.0)
					var x := m.x + s * g.x * 0.5
					_q("glatt", Vector3(x - 0.03, a.y + 0.14, z - 0.06), Vector3(x + 0.03, a.y + 0.24, z + 0.06))
			for k in 28:
				var x := lerpf(a.x + 0.15, b.x - 0.15, k / 27.0)
				_q("glatt", Vector3(x - 0.06, a.y + 0.14, b.z - 0.03), Vector3(x + 0.06, a.y + 0.24, b.z + 0.03))
			_dach("dach", Vector3(a.x + 0.06, 0, a.z + 0.06), Vector3(b.x - 0.06, 0, b.z - 0.06), b.y, b.y + 0.76)
		"first":
			pass  # Das Dach ist über die ganze Breite gezeichnet
		"liegend":
			var r := g.x * 0.5
			var t := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(m.x, r, a.z))
			var u := 0.0
			for l: float in [0.36, 0.31, 0.33]:  # drei Trommeln mit schmalen Fugen
				var e := u + l * g.z
				_b.dreh("glatt", [Vector2(0, u + 0.012), Vector2(r * 0.95, u + 0.012), Vector2(r, u + 0.05), Vector2(r, e - 0.05), Vector2(r * 0.95, e - 0.012), Vector2(0, e - 0.012)], 28, t, false, 0.06)
				u = e
		"sockel", "sockelS":
			_q("marmor", a, Vector3(b.x, 0.28, b.z), 0.03)
			_q("travertin", Vector3(a.x + 0.06, 0.28, a.z + 0.06), Vector3(b.x - 0.06, h - 0.2, b.z - 0.06))
			_q("marmor", Vector3(a.x, h - 0.2, a.z), b, 0.03)
			if art == "sockel":
				_schale(Vector3(m.x, h, m.z))
			else:
				var f := Figur.new(Color("d2cab8"), false, false, "hoplit", "", false)
				f.position = Vector3(m.x, h, m.z)
				f.rotation.y = atan2(m.x, m.z + 3.0)
				f.scale = Vector3.ONE * 1.08
				add_child(f)
		"trommel":
			var r := g.x * 0.5
			var t := Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
			_b.kehlen("glatt", [Vector2(r, 0), Vector2(r, h - 0.05)], 20, 0.06, t)
			_b.dreh("glatt", [Vector2(0, h - 0.05), Vector2(r * 0.99, h - 0.05), Vector2(r, h - 0.035), Vector2(r * 0.985, h - 0.008), Vector2(r * 0.95, h), Vector2(0, h)], 48, t, true)
		"topf":
			var r := g.x * 0.5
			_b.dreh("ton", [Vector2(0, 0), Vector2(r * 0.55, 0), Vector2(r * 0.95, h * 0.45), Vector2(r, h * 0.62), Vector2(r * 0.72, h * 0.86), Vector2(r * 0.86, h * 0.93), Vector2(r * 0.86, h), Vector2(r * 0.6, h - 0.05), Vector2(0, h - 0.08)], 14, Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z)))
		"ruine":
			_ruine(a, b, i)
		"pfeilerR":
			_q("travertin", a, b)
			_platte("marmor", a, b, 0, 0.3, 0.05)
			_platte("marmor", a, b, h - 0.2, h - 0.005, 0.05)
		"bogen":
			_q("travertin", a, b)
			_platte("marmor", a, b, h - 0.18, h + 0.02, 0.06)
			_platte("marmor", a, b, a.y - 0.002, a.y + 0.14, 0.035)
			for s: float in [-1.0, 1.0]:
				var z := m.z + s * g.z * 0.5
				_q("glatt", Vector3(m.x - 0.17, a.y + 0.05, z - 0.07), Vector3(m.x + 0.17, a.y + 0.62, z + 0.07), 0.02)
		_:
			super(art, a, b, i)


func _ruine(a: Vector3, b: Vector3, i: int) -> void:
	var g := b - a
	_q("ziegel", a, b - Vector3(0, 0.03, 0))
	_platte("travertin", a, b, 0, 0.36, 0.03)
	_platte("marmor", a, b, b.y - 0.11, b.y, 0.04, 0.025)
	if g.y < 1.4:
		return
	# Efeu: kleine Blätter dicht an der Wand, von oben herab
	var laengs_x := g.x > g.z
	var l := g.x if laengs_x else g.z
	for s: float in [-1.0, 1.0]:
		var u := _z.randf_range(0.3, 0.8)
		while u < l - 0.2:
			var tief := _z.randf_range(0.5, 1.5)
			for k in int(tief * 34.0):
				var y := b.y + 0.04 - tief * pow(_z.randf(), 1.4)
				var q := u + _z.randfn(0.0, 0.2) * (0.5 + (b.y - y))
				if q < 0.02 or q > l - 0.02 or y < 0.08:
					continue
				var raus := _z.randf_range(0.03, 0.075)
				var p := Vector3(a.x + q, y, (b.z + raus) if s > 0 else (a.z - raus)) if laengs_x else Vector3((b.x + raus) if s > 0 else (a.x - raus), y, a.z + q)
				var n := Vector3(0, 0.35, s) if laengs_x else Vector3(s, 0.35, 0)
				_blatt(p, n, _z.randf_range(0.055, 0.1))
			u += _z.randf_range(1.1, 2.6)


func _umgebung() -> void:
	# Säulenhallen hinter Nord- und Südmauer
	for s: float in [-1.0, 1.0]:
		var x := -21.6
		while x <= 21.7:
			_saeule(x, s * 15.4, 0, 5.4, 0.3, 20)
			x += 2.7
		_q("marmor", Vector3(-22.3, 5.4, minf(s * 14.8, s * 16.0)), Vector3(22.3, 6.05, maxf(s * 14.8, s * 16.0)), 0.04)
		_q("ziegel", Vector3(-22.3, 0, minf(s * 18.4, s * 18.9)), Vector3(22.3, 6.05, maxf(s * 18.4, s * 18.9)))
		var za := minf(s * 14.6, s * 19.1)
		var zb := maxf(s * 14.6, s * 19.1)
		_dach("dach", Vector3(-22.6, 0, za), Vector3(22.6, 0, zb), 6.05, 7.3, false)
	_tempel_fern(0, -42, 1.0)
	_tempel_fern(-14, 47, 0.75)
	# Aquädukt im Westen und Osten
	for q: Array in [[-60.0, 0.0], [64.0, 0.0]]:
		for k in range(-9, 9):
			var z := k * 7.0
			_q("travertin", Vector3(q[0] - 1.1, 0, z - 0.9), Vector3(q[0] + 1.1, 9.5, z + 0.9))
			var w := 5.2
			for e in 8:  # Bogen aus acht Keilsteinen
				var w0 := PI * e / 8.0
				var w1 := PI * (e + 1) / 8.0
				var m := z + 3.5
				var p0 := Vector3(q[0], 9.5 + sin(w0) * w * 0.5, m + cos(w0) * w * 0.5)
				var p1 := Vector3(q[0], 9.5 + sin(w1) * w * 0.5, m + cos(w1) * w * 0.5)
				for f: float in [-1.0, 1.0]:
					var d := Vector3(f * 1.1, 0, 0)
					var o0 := Vector3(q[0], 13.0, p0.z) + d
					var o1 := Vector3(q[0], 13.0, p1.z) + d
					if f < 0:
						_b.viereck("travertin", p0 + d, o0, o1, p1 + d)
					else:
						_b.viereck("travertin", p0 + d, p1 + d, o1, o0)
				_b.viereck("travertin", p0 + Vector3(-1.1, 0, 0), p1 + Vector3(-1.1, 0, 0), p1 + Vector3(1.1, 0, 0), p0 + Vector3(1.1, 0, 0))
		_q("travertin", Vector3(q[0] - 1.25, 13, -64), Vector3(q[0] + 1.25, 14.6, 62), 0.05)
	# Bäume, jenseits der Mauern
	for k in 46:
		var w := _z.randf() * TAU
		var r := _z.randf_range(1.0, 1.75)
		var p := Vector3(cos(w) * 31.0 * r, 0, sin(w) * 25.0 * r)
		if absf(p.x) < 24.5 and absf(p.z) < 21.0 or absf(p.x) < 13 and absf(p.z) > 33:
			continue
		if _z.randf() < 0.6:
			_zypresse(p, _z.randf_range(7.0, 11.5))
		else:
			_pinie(p, _z.randf_range(7.5, 11.0))
	for z: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		for s: float in [-1.0, 1.0]:
			_zypresse(Vector3(s * 23.2, 0, z), _z.randf_range(7.5, 9.5))
	_huegel([[120.0, 13.0, "a5bd76"], [175.0, 25.0, "a3c0a0"], [250.0, 44.0, "abcacb"]])
	for k in 150:  # Grasbüschel am Mauerfuß innen, zu klein für Deckung
		var rand := _z.randi() % 4
		var p := Vector3(_z.randf_range(-15, 15), 0, 12.9 if rand < 2 else -12.9)
		if rand == 2:
			p = Vector3(-19.9, 0, _z.randf_range(-8, 12.5))
		elif rand == 3:
			p = Vector3(19.9, 0, _z.randf_range(-8, 12.5))
		_gras(p + Vector3(_z.randf_range(-0.12, 0.12), 0, _z.randf_range(-0.12, 0.12)))


## Vor dem linken Tempel steht der Sieger
func _im_weg(a: Vector3, c: Vector3) -> bool:
	return a.x < -4.0 and c.x > -8.7 and a.z < 1.5 and c.z > -5.0
