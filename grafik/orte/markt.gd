extends Kartenbild
## Saturnalien: Festmarkt in einer Winternacht, warme Lichter zwischen Hütten im Schnee

const BAND := [Color("b5382c"), Color("e2a63f"), Color("3f7a6a"), Color("6a4a8a")]
var _schilder := 0


func _stimmung() -> Dictionary:
	return {"hoch": -52.0, "seite": 35.0, "sonne": "a9c0ff", "kraft": 0.62, "oben": "14203f", "mitte": "2c3c66", "rand": "5a5f86", "grund": "2c3450", "wolke": "4a567d", "nacht": 1.0, "wolken": 0.4,
		"umlicht": 1.25, "belichtung": 1.35, "schein": 0.7, "nebel": "36426a", "nebel_ab": 22.0, "nebel_bis": 170.0, "satt": 1.18}


func _grund() -> Dictionary:
	return {"art": 1, "platte": "dfe6ee", "ritze": "a59a90", "fleck": "b9a893", "wiese": "cfd8e4", "feld": Vector2(23.4, 15.9)}


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	var g := b - a
	match art:
		"bound":
			_fassaden(a, b, i)
		"hutwall":
			_q("dunkels", a, b)
		"budenwand":
			_budenwand(a, b, i)
		"counter":
			_q("holzs", a, b - Vector3(0, 0.06, 0))
			_platte("marmor", a, b, b.y - 0.06, b.y, 0.05, 0.015)
			_schild(m)
		"hutroof":
			_q("dunkel", a, b, 0.01)
			for q: Array in [["schnee", 0.09], ["dunkel", 0.0]]:
				var h := 0.86 + float(q[1])
				_dach(q[0], a + Vector3(0.04, 0, 0.04), b - Vector3(0.04, 0, 0.04), b.y + float(q[1]) * 0.6, b.y + h, false, "dunkels")
			for x: float in [a.x + 0.02, b.x - 0.02]:  # Giebelbretter
				_b.viereck("dunkels", Vector3(x, b.y, a.z + 0.06), Vector3(x, b.y + 0.84, m.z), Vector3(x, b.y, b.z - 0.06), Vector3(x, b.y, m.z))
			_kette(Vector3(a.x, a.y - 0.02, b.z if m.z < 0 else a.z), Vector3(b.x, a.y - 0.02, b.z if m.z < 0 else a.z), 0.16, 14, true)
			_lampe(Vector3(m.x, 2.05, m.z + (0.6 if m.z < 0 else -0.6)), "ffb765", 6.5, 1.5)
		"gable":
			pass  # steckt im Dach
		"hutsolid":
			_q("dunkels", a, b)
			for x: float in [a.x, b.x]:
				for z: float in [a.z, b.z]:
					_q("balken", Vector3(x - 0.07, 0, z - 0.07), Vector3(x + 0.07, b.y - 0.005, z + 0.07), 0.015)
			for s: float in [-1.0, 1.0]:  # geschlossene Läden mit Kranz
				var z := m.z + s * g.z * 0.5
				_q("holz", Vector3(m.x - 1.0, 0.95, z - 0.03), Vector3(m.x + 1.0, 1.95, z + 0.03), 0.01)
				_q("balken", Vector3(m.x - 0.03, 0.93, z - 0.045), Vector3(m.x + 0.03, 1.97, z + 0.045))
				_kranz(Vector3(m.x, 1.5, z + s * 0.07), 0.24)
		"planter":
			_q("quader", a, b)
			_platte("marmor", a, b, b.y - 0.14, b.y, 0.05, 0.03)
			_q("schnee", Vector3(a.x + 0.15, b.y - 0.02, a.z + 0.15), Vector3(b.x - 0.15, b.y + 0.05, b.z - 0.15), 0.05)
		"tree":
			if g.x > 2.0:
				_festbaum(Vector3(0, 0.85, 0))
		"deck":
			_q("dunkels", a, b - Vector3(0, 0.07, 0))
			_platte("holz", a, b, b.y - 0.07, b.y, 0.03, 0.015)
			if g.x > 3.0:
				for k in 6:
					var x := lerpf(a.x + 0.7, b.x - 0.7, k / 5.0)
					var vorn := b.z if m.z < 0 else a.z
					_b.lage = Transform3D.IDENTITY
					_lq("rot", _ort(Vector3(x, 0, vorn), 0.0 if m.z < 0 else PI), -0.42, 0.42, 0.16, b.y - 0.1, 0.0, 0.025)
		"speaker":
			_q("travertin", Vector3(a.x + 0.08, a.y, a.z + 0.08), Vector3(b.x - 0.08, b.y - 0.15, b.z - 0.08))
			_q("marmor", a, Vector3(b.x, a.y + 0.18, b.z), 0.03)
			_q("marmor", Vector3(a.x, b.y - 0.16, a.z), b, 0.03)
			_schale(Vector3(m.x, b.y, m.z), 7.5)
		"gift":
			_kiste(a, b, Color.WHITE, BAND[i % 4])
			_schnee(a, b, 0.03)
		"sand":
			_saecke(a, b)
			_schnee(a + Vector3(0.1, 0, 0.1), b - Vector3(0.1, 0.02, 0.1), 0.06)
		"van":
			_karren(a, b, true, "", Color("d9c39c"))
		"table":
			var r := g.x * 0.5
			_b.dreh("holz", [Vector2(0, 0), Vector2(r * 0.9, 0), Vector2(r * 0.85, 0.06), Vector2(r * 0.55, 0.1), Vector2(r * 0.5, b.y - 0.12), Vector2(r * 0.8, b.y - 0.07)], 12, _ort(Vector3(m.x, 0, m.z)))
			_b.dreh("dunkel", [Vector2(0, b.y - 0.07), Vector2(r * 1.05, b.y - 0.07), Vector2(r * 1.05, b.y), Vector2(0, b.y)], 16, _ort(Vector3(m.x, 0, m.z)))
			_b.dreh("ton", [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.06, 0.1), Vector2(0, 0.1)], 8, _ort(Vector3(m.x + 0.1, b.y, m.z)))
		"cane":
			for k in 8:
				var y0 := lerpf(0.0, b.y - 0.1, k / 8.0)
				_b.dreh("farbe", [Vector2(0.1, 0), Vector2(0.1, (b.y - 0.1) / 8.0)], 10, _ort(Vector3(m.x, y0, m.z)), true, 0.0, Color("b5382c") if k % 2 else Color("f3e8d4"))
			_b.dreh("gold", [Vector2(0.1, 0), Vector2(0.14, 0.03), Vector2(0.14, 0.09), Vector2(0, 0.1)], 10, _ort(Vector3(m.x, b.y - 0.1, m.z)))
			_schale(Vector3(m.x, b.y - 0.02, m.z), 8.0)
		"barrier":
			super(art, a, b, i)
			_schnee(a, b)
		"crate", "barrel":
			super(art, a, b, i)
			_schnee(a + Vector3(0.08, 0, 0.08), b - Vector3(0.08, 0.0, 0.08), 0.05)
		_:
			super(art, a, b, i)


## Rückwand einer Marktbude: Bretter zwischen Pfosten, darüber ein gestreifter Behang
func _budenwand(a: Vector3, b: Vector3, i: int) -> void:
	var o := _lokal(a, b)
	var t: Transform3D = o["t"]
	var l: float = o["l"] * 0.5
	var w: float = o["w"] * 0.5
	var h: float = o["h"]
	_lq("dunkels", t, -l + 0.06, l - 0.06, 0, h - 0.08, -w + 0.07, w - 0.07)
	for y: float in [0.3, 1.25]:
		_lq("balken", t, -l + 0.05, l - 0.05, y, y + 0.12, -w + 0.03, w - 0.03, 0.01)
	var n := maxi(2, roundi(o["l"] / 1.5))
	for k in n + 1:
		var x := lerpf(-l + 0.08, l - 0.08, float(k) / n)
		_lq("balken", t, x - 0.08, x + 0.08, 0, h - 0.06, -w, w, 0.015)
	_lq("holz", t, -l - 0.04, l + 0.04, h - 0.09, h, -w - 0.03, w + 0.03, 0.015)
	var bunt := Color("a8322a") if i % 2 else Color("2f6a58")
	var m := roundi(o["l"] / 0.4)
	for s: float in [-1.0, 1.0]:
		for k in m:
			var x0 := lerpf(-l, l, float(k) / m)
			var x1 := lerpf(-l, l, float(k + 1) / m)
			_lq("farbe", t, x0, x1, h - 0.52 - 0.06 * (k % 2), h - 0.092, minf(s * w, s * (w + 0.03)), maxf(s * w, s * (w + 0.03)), 0.0, bunt if k % 2 else Color("f0e2c6"))
	_schnee(a, b, 0.07)


func _schild(m: Vector3) -> void:
	var namen := ["CONDITVM", "CASTANEAE", "MVLSVM", "LIBVM"]
	var vorn := -signf(m.z)  # die Theken schauen zur Mitte
	var t := _ort(Vector3(m.x, 2.18, m.z + vorn * 0.42), 0.0 if vorn > 0 else PI)
	_lq("holz", t, -0.95, 0.95, -0.17, 0.17, -0.03, 0.0, 0.01)
	_schrift(namen[_schilder % 4], t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.004)), 0.22, Color("7a2a1c"))
	_schilder += 1


func _kranz(p: Vector3, r: float) -> void:
	for k in 12:
		var w := TAU * k / 12.0
		_b.brocken("laub", p + Vector3(cos(w) * r, sin(w) * r, 0), Vector3(0.09, 0.09, 0.05), Transform3D.IDENTITY, 0, Color("3f6b46").lerp(Color("5c8a52"), _z.randf()))
	_b.brocken("rot", p - Vector3(0, r, 0), Vector3(0.1, 0.07, 0.07))


func _saecke(a: Vector3, b: Vector3) -> void:
	var o := _lokal(a, b)
	var t: Transform3D = o["t"]
	var lagen := 4
	var h: float = o["h"] / lagen
	for y in lagen:
		var n := roundi(o["l"] / 0.62)
		var v := 0.5 if y % 2 else 0.0
		for k in (n if v == 0.0 else n - 1):
			for s: float in [-0.25, 0.25]:
				var l: float = o["l"] / n
				_b.kasten("farbe", Vector3(-o["l"] * 0.5 + (k + v) * l + 0.01, y * h, s * o["w"] - o["w"] * 0.25), Vector3(-o["l"] * 0.5 + (k + v + 1) * l - 0.01, (y + 1) * h + 0.015, s * o["w"] + o["w"] * 0.25), t, 0.09, Color("c9b48c").lerp(Color("a8936c"), _z.randf()))


func _festbaum(p: Vector3) -> void:
	var t := _ort(p)
	for k in 7:
		var u := k / 7.0
		var r := 1.5 * (1.0 - u * 0.82)
		var c := Color("2f5a3c").lerp(Color("44734c"), u).srgb_to_linear() * 1.7
		c.a = 1.0
		_b.dreh("laub", [Vector2(r * 0.3, u * 4.6 + 0.1), Vector2(r, u * 4.6), Vector2(0, u * 4.6 + 1.5)], 12, t * Transform3D(Basis(Vector3.UP, k * 0.4), Vector3.ZERO), false, 0.14, c)
		_b.dreh("schnee", [Vector2(r * 0.62, u * 4.6 + 0.62), Vector2(r * 0.4, u * 4.6 + 0.98), Vector2(0, u * 4.6 + 1.54)], 12, t * Transform3D(Basis(Vector3.UP, k * 0.4), Vector3.ZERO), false, 0.14)
		for e in 12:
			var w := TAU * e / 12.0 + k * 0.5
			var q := p + Vector3(cos(w) * r * 0.97, u * 4.6 + 0.03, sin(w) * r * 0.97)
			if e % 3 == 0:
				_b.brocken("gold" if e % 2 else "rot", q, Vector3.ONE * 0.1, Transform3D.IDENTITY, 1)
			else:
				_b.brocken("licht", q, Vector3.ONE * 0.05)
	# Sol Invictus statt Stern
	var o := p + Vector3(0, 5.7, 0)
	_b.brocken("licht", o, Vector3(0.24, 0.24, 0.12), Transform3D.IDENTITY, 1)
	for k in 12:
		var w := TAU * k / 12.0
		var r := Vector3(cos(w), sin(w), 0)
		_b.stab("gold", o + r * 0.24, o + r * (0.62 if k % 2 else 0.5), 0.045, 0.0, 4)
	_lampe(p + Vector3(0, 2.2, 0) + Vector3(2.0, 0, 0), "ffc27a", 9.0, 1.3)
	_lampe(p + Vector3(0, 2.2, 0) - Vector3(2.0, 0, 0), "ffc27a", 9.0, 1.3)


## Mietshäuser rund um den Markt. Ihre Front ist genau die Außenwand.
func _fassaden(a: Vector3, b: Vector3, i: int) -> void:
	var o := _lokal(a, b)
	var m := (a + b) * 0.5
	var quer: bool = o["quer"]
	var innen := Vector3(-signf(m.x), 0, 0) if quer else Vector3(0, 0, -signf(m.z))
	var laengs := innen.cross(Vector3.UP)
	var yaw := atan2(innen.x, innen.z)
	var x: float = -o["l"] * 0.5 - 2.0
	var toene := [Color("d8b89a"), Color("c98f74"), Color("cfc0a6"), Color("b9a38c"), Color("d9a77c")]
	var k := i
	while x < o["l"] * 0.5 + 1.0:
		var l := _z.randf_range(7.5, 11.0)
		var h := _z.randf_range(8.9, 10.6)
		var p := m + laengs * (x + l * 0.5) + innen * (0.25 - 2.5)
		_haus(_ort(Vector3(p.x, 0, p.z), yaw), l, 5.0, h, "putz", toene[k % 5], 0.5)
		x += l
		k += 1


func _umgebung() -> void:
	_beidseitig(func() -> void:
		# Lichterketten quer über die Gassen
		for q: Array in [[Vector3(0, 6.0, 0), Vector3(-15.9, 3.4, -4.1)], [Vector3(0, 6.0, 0), Vector3(-9.4, 3.2, 7.4)], [Vector3(-15.9, 3.4, -4.1), Vector3(-22.9, 5.5, 3)], [Vector3(-6.8, 3.2, -6.1), Vector3(3.0, 5.0, -15.4)]]:
			_kette(q[0], q[1], 1.1, 22, true)
		# Tor mit Aufschrift an der Stirnseite
		var t := _ort(Vector3(-22.98, 0, 5.5), PI / 2)
		_lq("dunkels", t, -1.7, 1.7, 0, 3.4, 0.0, 0.05)
		for s: float in [-1.0, 1.0]:
			_lq("travertin", t, s * 2.0 - 0.3, s * 2.0 + 0.3, 0, 3.9, 0.0, 0.1, 0.02)
		_lq("marmor", t, -2.5, 2.5, 3.9, 4.7, 0.0, 0.12, 0.02)
		_schrift("SATVRNALIA", t * Transform3D(Basis.IDENTITY, Vector3(0, 4.3, 0.13)), 0.48, Color("9c3224"))
		_kranz(Vector3(-22.88, 2.3, 5.5), 0.3))
	# Siegessäule hinter den Dächern
	_saeule(16, -27, 0, 24, 1.3, 20)
	_statue(Vector3(16, 24, -27), 0.0, "caesar", Color("c9a45a"), 2.2)
	for k in 9:  # Schneewehen am Rand
		for s: float in [-1.0, 1.0]:
			_b.brocken("schnee", Vector3(_z.randf_range(-20, 20), -0.05, s * 15.5), Vector3(_z.randf_range(0.8, 1.9), 0.2, 0.34), Transform3D.IDENTITY, 1)
	_flocken("eef4ff", 0.05, 900, 0.75)
