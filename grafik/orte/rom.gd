extends Neubild
## Forum: römischer Marktplatz am späten Nachmittag. Rote Ladenmauern mit Marmor, zwei Markthallen aus Fachwerk, in der
## Mitte ein Stand mit gestreiftem Tuch. Dahinter Tempel, Triumphbögen und Pinien. Goldenes Licht, fliederfarbene Schatten.

const ROTPUTZ := Color("b8432f")
const ROTPUTZ_TIEF := Color("7f2c28")
const OCKER := Color("e2a347")
const OCKER_TIEF := Color("b87a3a")
const MARMOR := Color("e2d2c4")
const MARMOR_HELL := Color("fff3e2")
const HONIG: Array[Color] = [Color("d8a873"), Color("f0cf98"), Color("fff0cc")]  # Mauern aus Tuffstein
const WEISSER: Array[Color] = [Color("cdb9b0"), Color("ecdccb"), Color("fff4e4")]
const PLATTE := Color("c9a283")
const PLATTE_HELL := Color("e6c49e")
const PORPHYR := Color("b0665a")
const FUGE := Color("7d5f5a")
const PATINA := Color("3f8f86")
const TUCHROT := Color("c8322f")
const CREME := Color("fbe8c4")
const NUSS := Color("7a4a30")
const GOLD := Color("f2b63c")
const TON := Color("c9643a")

var _rauschen := FastNoiseLite.new()
var _mauern: Array[Transform3D] = []  # Innenseite je Außenmauer: x läuft an ihr entlang, +z zeigt auf den Platz
var _halbe: Array[float] = []  # und ihre halbe Länge


func _stimmung() -> Dictionary:
	return {"hoch": -37.0, "seite": 27.0, "sonne": "ffdca0", "kraft": 1.22, "schatten": "aea4ee", "umlicht": 0.6, "nebel": "f6dcc0", "nebel_ab": 40.0, "nebel_bis": 250.0}


func _licht(s: Dictionary) -> void:
	super(s)
	(_umwelt.sky.sky_material as ShaderMaterial).shader = load("res://grafik/orte/rom_himmel.gdshader")


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = _b.lage
	var g := b - a
	var lang := 0 if g.x > g.z else 2
	var e := (i * 3 % 11) * 0.003  # nie zwei Oberkanten genau aufeinander
	match art:
		"rmauer":
			var m := (a + b) * 0.5
			var n := Vector3.ZERO
			n[2 - lang] = 1.0
			if (_b.lage.basis * n).dot(_b.lage * m) > 0.0:
				n = -n
			_mauern.append(_b.lage * Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), Vector3(m.x, 0, m.z) + n * g[2 - lang] * 0.5))
			_halbe.append(g[lang] * 0.5)
		"wand":
			if g.x > 1.0 and g.z > 1.0:
				_pylon(a, b)
			elif a.y > 1.0 and lang == 0:
				_pfeilerfeld(a, b - Vector3(0, e, 0))
			else:
				_ton = HONIG
				_mauerwerk(a, b - Vector3(0, e, 0), lang, 0.42, 0.16, 0.72, 0.05)
		"crate":
			if g.z > 2.0:
				_stand(a, b)
			else:
				_obstkiste(a, b, i)
		"faesser":
			_vorratskruege(a, b)
		"trommel":
			_saeulenstumpf(a, b)
		"contside":
			if g.x > 3.0:
				_hallenwand(a, b)
			else:
				_torfluegel(a, b)
		"controof":
			_hallendach(a, b)


# --- Kleine Bausteine ---

## Runde Säule mit Fuß und Kapitell
func _saeule_rund(w: Form, o: Vector3, h: float, r: float, c: Color, seiten := 12) -> void:
	var alt := w.lage
	w.lage = alt * Transform3D(Basis.IDENTITY, o)
	w.dreh("matt", [Vector2(r * 1.35, 0), Vector2(r * 1.35, r * 0.3), Vector2(r * 1.12, r * 0.5), Vector2(r, r * 0.75), Vector2(r * 0.99, h * 0.4), Vector2(r * 0.85, h - r * 1.2), Vector2(r * 0.98, h - r * 1.1), Vector2(r * 0.9, h - r * 0.95), Vector2(r * 1.25, h - r * 0.4)], seiten, [c, c.lightened(0.12), c, c.darkened(0.08), c, c.lightened(0.1), c, c.lightened(0.1)])
	w.koerper("matt", Form._quader(Vector3(-r * 1.35, h - r * 0.42, -r * 1.35), Vector3(r * 1.35, h, r * 1.35)), 0.03, c, MARMOR_HELL, 0.02)
	w.koerper("matt", Form._quader(Vector3(-r * 1.45, -0.05, -r * 1.45), Vector3(r * 1.45, r * 0.12, r * 1.45)), 0.03, c, MARMOR_HELL, 0.02)
	w.lage = alt


## Reihe behauener Marmorstücke entlang x
func _gesims(w: Form, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, breit := 1.5, c := MARMOR) -> void:
	var n := maxi(1, roundi((x1 - x0) / breit))
	for k in n:
		w.quader("matt", Vector3(lerpf(x0, x1, float(k) / n) + 0.004, y0, z0), Vector3(lerpf(x0, x1, float(k + 1) / n) - 0.004, y1, z1), c.darkened(w.z(0, 0.06)), MARMOR_HELL, 0.012, 0.03)


## Blattgirlande, hängt zwischen zwei Punkten durch
func _girlande(a: Vector3, b: Vector3, tief: float) -> void:
	var p := []
	for k in 7:
		var u := k / 6.0
		p.append(a.lerp(b, u) - Vector3(0, tief * 4.0 * u * (1.0 - u), 0))
	_ranke(p, 0.07, EFEU, 6.5, false)
	for q: Vector3 in [a, b]:
		f.stein("matt", q + Vector3(-0.07, -0.07, 0.0), q + Vector3(0.07, 0.07, 0.09), GOLD.darkened(0.1), GOLD.lightened(0.3), 0.1, 2, 0.02)
		for s: float in [-0.035, 0.045]:
			f.balken("matt", q + Vector3(s, 0, 0.05), q + Vector3(s * 2.4, -0.42, 0.06), 0.07, 0.015, TUCHROT, Vector3.BACK, 0.004)


## Eine Frucht, etwas eckig
func _frucht(o: Vector3, r: float, c: Color) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), f.z(0, TAU)), o)
	f.dreh("matt", [Vector2(0.01, -r * 0.9), Vector2(r * 0.75, -r * 0.6), Vector2(r, 0.0), Vector2(r * 0.72, r * 0.68), Vector2(0.01, r * 0.92)], 7, [c.darkened(0.2), c, c.lightened(0.05), c.lightened(0.14)])
	f.lage = alt


# --- Was auf dem Platz steht ---

## Holzkiste voller Obst. Alles bleibt unter der Oberkante des Kastens.
func _obstkiste(a: Vector3, b: Vector3, i: int) -> void:
	var c := Color("b9804c")
	_glatt("matt", a + Vector3(0.05, 0, 0.05), b - Vector3(0.05, 0.2, 0.05), c.darkened(0.45), c.darkened(0.3), a.y, b.y)
	for ax: int in [0, 2]:
		for s in 2:
			for r in 3:  # breite Bretter, schmale Fugen
				var p := a
				var q := b
				p[ax] = a[ax] + 0.02 if s == 0 else b[ax] - 0.07
				q[ax] = a[ax] + 0.07 if s == 0 else b[ax] - 0.02
				p[2 - ax] += 0.07
				q[2 - ax] -= 0.07
				p.y = a.y + 0.03 + r * 0.43
				q.y = p.y + 0.415
				f.quader("matt", p, q, c.darkened(f.z(0, 0.16)), c.lightened(0.15), 0.012, 0.018)
	for x: float in [a.x, b.x - 0.14]:
		for z: float in [a.z, b.z - 0.14]:
			_block(Vector3(x, a.y, z), Vector3(x + 0.14, b.y - 0.03, z + 0.14), NUSS, NUSS.lightened(0.2), 0.025)
	var obst: Array = [[Color("f08a24"), 0.115], [Color("d8352c"), 0.105], [Color("8fb53a"), 0.12], [Color("f3c63a"), 0.11]][i % 4]
	var n := 6
	for x in n:
		for z in n:
			var u := Vector3(lerpf(a.x + 0.19, b.x - 0.19, x / (n - 1.0)), 0, lerpf(a.z + 0.19, b.z - 0.19, z / (n - 1.0)))
			var hoch := sin(PI * (x + 0.5) / n) * sin(PI * (z + 0.5) / n)
			_frucht(u + Vector3(f.z(-0.03, 0.03), b.y - 0.22 + hoch * 0.1, f.z(-0.03, 0.03)), obst[1] * f.z(0.92, 1.08), (obst[0] as Color).darkened(f.z(0, 0.14)))


## Vier große Vorratskrüge dicht an dicht, in Stroh gebettet
func _vorratskruege(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var h := b.y
	_glatt("matt", Vector3(m.x - 0.42, 0, m.z - 0.42), Vector3(m.x + 0.42, h - 0.35, m.z + 0.42), NUSS.darkened(0.4), NUSS.darkened(0.2), 0.0, h)
	var alt := f.lage
	for k in 4:
		var c := TON.lerp([Color("b04f34"), Color("dd8a50"), Color("c06a48"), Color("a8483a")][k], 0.7)
		f.lage = alt * Transform3D(Basis(Vector3.UP, f.z(0, TAU)), Vector3(m.x + (0.5 if k % 2 else -0.5), 0, m.z + (0.5 if k / 2 else -0.5)))
		var r := 0.5
		f.dreh("matt", [Vector2(r * 0.5, 0), Vector2(r * 0.72, 0.12), Vector2(r * 0.95, 0.5), Vector2(r, 0.78), Vector2(r, 0.94), Vector2(r * 0.88, 1.18), Vector2(r * 0.62, 1.32), Vector2(r * 0.6, 1.38), Vector2(r * 0.74, 1.42), Vector2(r * 0.74, 1.48), Vector2(r * 0.6, 1.49)], 14, [c.darkened(0.12), c, c, CREME, c, c.lightened(0.05), c.darkened(0.1), c.lightened(0.1), c.lightened(0.15), c.lightened(0.2)])
		f.dreh("matt", [Vector2(r * 0.62, 1.47), Vector2(0.0, 1.45)], 14, [NUSS.lightened(0.18)])  # Holzdeckel
		f.balken("matt", Vector3(-0.2, 1.465, 0), Vector3(0.2, 1.465, 0), 0.07, 0.05, NUSS)
	f.lage = alt
	for k in 26:
		var w := f.z(0, TAU)
		var o := m + Vector3(cos(w), 0, sin(w)) * f.z(0.75, 1.05)
		o.y = 0.0
		f.blatt_klein("blatt", o, Vector3(cos(w), f.z(0.1, 0.5), sin(w)).rotated(Vector3.UP, f.z(-1, 1)), Vector3.UP, f.z(0.2, 0.34), 0.05, Color("c9963a"), Color("f0cf6a"))


## Geborstene Säule aus drei Trommeln mit Rillen
func _saeulenstumpf(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var r := (b.x - a.x) * 0.5
	var alt := f.lage
	var c := WEISSER[1]
	f.lage = alt * Transform3D(Basis(Vector3.UP, 0.2), Vector3(m.x, 0, m.z))
	f.stein("matt", Vector3(-r, -0.05, -r), Vector3(r, 0.2, r), WEISSER[0], WEISSER[2], 0.02, 3, 0.03)
	f.dreh("matt", [Vector2(r * 0.98, 0.19), Vector2(r, 0.26), Vector2(r * 0.98, 0.34), Vector2(r * 0.9, 0.38)], 16, [c, c.lightened(0.1), c])
	var y := 0.37
	for t in 3:
		var h: float = [0.6, 0.55, 0.0][t]
		f.lage = alt * Transform3D(Basis(Vector3.UP, 0.2 + t * 0.13), Vector3(m.x + f.z(-0.02, 0.02), 0, m.z + f.z(-0.02, 0.02)))
		var n := 28
		var oben := []
		for k in n:
			var bruch := 0.0 if t < 2 else 0.34 * (0.5 + 0.5 * sin(TAU * k / n * 1.0 + m.x)) + f.z(0, 0.09)
			oben.append((y + h - 0.012) if t < 2 else b.y - bruch)
		var mitte := Vector3(0.05, (y + h - 0.012) if t < 2 else b.y - 0.3, 0.02)
		for k in n:
			var l := (k + 1) % n
			var pkt := func(q: int, hoch: float) -> Vector3: return Vector3(cos(TAU * q / n), 0, sin(TAU * q / n)) * r * (0.9 if q % 2 else 0.8) + Vector3(0, hoch, 0)
			var p := [pkt.call(k, y), pkt.call(l, y), pkt.call(l, oben[l]), pkt.call(k, oben[k])]
			var nn: Vector3 = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
			if nn.dot(p[0]) < 0.0:
				nn = -nn
			f.platt("matt", PackedVector3Array(p), nn, c.darkened(0.03 * (t % 2) + (0.0 if k % 2 else 0.05)))
			var nk: Vector3 = (p[2] - mitte).cross(p[3] - mitte).normalized()
			if nk.y < 0.0:
				nk = -nk
			f.tri("matt", mitte, p[3], p[2], nk, nk, nk, WEISSER[2], WEISSER[2], WEISSER[2])
		y += h
	f.lage = alt * Transform3D(Basis(Vector3.UP, 0.6 if m.x < 0 else 2.6), Vector3(m.x, 0, m.z)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, r * 0.86))
	_ranke([Vector3(-0.1, 0, 0), Vector3(0.08, 0.7, 0), Vector3(-0.05, 1.35, 0)], 0.16, EFEU, 9.0)
	f.lage = alt


## Marmorpfeiler neben dem Marktstand, auf jeder Seite ein rotes Feld mit goldener Scheibe
func _pylon(a: Vector3, b: Vector3) -> void:
	_ton = WEISSER
	_mauerwerk(a, b, 0, 0.5, 0.2, 0.75, 0.06)
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	var alt := f.lage
	for q: Array in [[0.0, h.z, h.x], [PI, h.z, h.x], [PI * 0.5, h.x, h.z], [-PI * 0.5, h.x, h.z]]:
		f.lage = alt * Transform3D(Basis(Vector3.UP, q[0]), Vector3(m.x, 0, m.z)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, q[1]))
		var br: float = q[2] - 0.2
		_block(Vector3(-br, 0.62, -0.05), Vector3(br, 2.3, 0.03), GOLD.darkened(0.15), GOLD.lightened(0.2), 0.015)
		_block(Vector3(-br + 0.06, 0.68, -0.05), Vector3(br - 0.06, 2.24, 0.036), ROTPUTZ, ROTPUTZ, 0.01, 0.0)
		f.lage = f.lage * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.62, 0.03))
		f.dreh("matt", [Vector2(0.0, 0.05), Vector2(0.12, 0.045), Vector2(0.15, 0.02), Vector2(0.22, 0.02), Vector2(0.26, 0.04), Vector2(0.29, 0.0)], 16, [GOLD.lightened(0.25), GOLD, GOLD.darkened(0.2), GOLD.lightened(0.15), GOLD])
	f.lage = alt


## Marktstand zwischen den Pfeilern: Bretter, gestreiftes Tuch, versenkte Kästen mit Obst. Darüber das große Sonnensegel.
func _stand(a: Vector3, b: Vector3) -> void:
	_glatt("matt", Vector3(a.x + 0.06, 0, a.z), Vector3(b.x - 0.06, b.y - 0.12, b.z), NUSS.darkened(0.3), NUSS)
	var n := 8
	for s: float in [-1.0, 1.0]:  # Tuch vorn und hinten, in leichten Falten
		var x := b.x if s > 0 else a.x
		for k in n * 2:
			var z0 := lerpf(a.z, b.z, k / (n * 2.0))
			var z1 := lerpf(a.z, b.z, (k + 1) / (n * 2.0))
			var c := TUCHROT if k / 2 % 2 == 0 else CREME
			var i0 := 0.0 if k % 2 == 0 else 0.05
			var i1 := 0.05 - i0
			var p := [Vector3(x - s * i0, 0.12, z0), Vector3(x - s * i1, 0.12, z1), Vector3(x - s * 0.03, b.y - 0.07, z1), Vector3(x - s * 0.03, b.y - 0.07, z0)]
			var nn := Vector3(s, 0, (i1 - i0) * 2.2 * s).normalized()
			f.platt("matt", PackedVector3Array(p), nn, c)
	for k in 9:  # Rahmen und Stege der Auslage
		var z := lerpf(a.z, b.z - 0.08, k / 8.0)
		if k % 2 == 0:
			_block(Vector3(a.x, b.y - 0.1, z), Vector3(b.x, b.y, z + 0.08), NUSS.lightened(0.18), NUSS.lightened(0.35), 0.015)
	for s: float in [a.x, b.x - 0.09]:
		_block(Vector3(s, b.y - 0.11, a.z), Vector3(s + 0.09, b.y - 0.003, b.z), NUSS.lightened(0.12), NUSS.lightened(0.3), 0.015)
	var ware := [[Color("f3c63a"), 0.085], [Color("d8352c"), 0.08], [Color("7a3f86"), 0.075], [Color("8fb53a"), 0.085]]
	for k in 4:
		var z0 := lerpf(a.z, b.z - 0.08, k / 4.0) + 0.17
		var z1 := lerpf(a.z, b.z - 0.08, (k + 1) / 4.0) - 0.08
		for x in 6:
			for z in 5:
				_frucht(Vector3(lerpf(a.x + 0.18, b.x - 0.18, x / 5.0) + f.z(-0.015, 0.015), b.y - 0.085, lerpf(z0, z1, z / 4.0)), ware[k][1] * f.z(0.9, 1.05), (ware[k][0] as Color).darkened(f.z(0, 0.15)))


func _sonnensegel() -> void:
	f.lage = Transform3D.IDENTITY
	var first := 3.85
	var traufe := 3.2
	var weit := 1.75
	var z0 := -3.5
	var z1 := 2.8
	for z: float in [-2.75, 2.05]:  # kurze Pfosten auf den Pfeilern tragen das Gestell
		for x: float in [-0.5, 0.5]:
			f.balken("matt", Vector3(x, 2.75, z), Vector3(x, 3.6, z), 0.13, 0.13, NUSS, Vector3.BACK)
		f.balken("matt", Vector3(-weit + 0.05, traufe - 0.03, z), Vector3(weit - 0.05, traufe - 0.03, z), 0.12, 0.13, NUSS)
		for s: float in [-1.0, 1.0]:
			f.balken("matt", Vector3(s * 0.5, 2.86, z), Vector3(s * 1.2, traufe - 0.06, z), 0.09, 0.09, NUSS.darkened(0.1), Vector3.BACK)
	f.balken("matt", Vector3(0, first - 0.08, z0 + 0.06), Vector3(0, first - 0.08, z1 - 0.06), 0.11, 0.11, NUSS)
	var n := 11
	for k in n:
		var a := lerpf(z0, z1, float(k) / n)
		var b := lerpf(z0, z1, float(k + 1) / n)
		var c := TUCHROT if k % 2 == 0 else CREME
		for s: float in [-1.0, 1.0]:
			var profil := [Vector2(0, first), Vector2(weit * 0.36, first - 0.31), Vector2(weit * 0.7, first - 0.54), Vector2(weit, traufe)]
			for t in 3:
				var p: Vector2 = profil[t]
				var q: Vector2 = profil[t + 1]
				var nn := Vector3(s * (p.y - q.y), q.x - p.x, 0).normalized()
				var fl := [Vector3(s * p.x, p.y, a), Vector3(s * p.x, p.y, b), Vector3(s * q.x, q.y, b), Vector3(s * q.x, q.y, a)]
				f.platt("matt", PackedVector3Array(fl), nn, c)
				f.platt("matt", PackedVector3Array(fl.map(func(v: Vector3) -> Vector3: return v - nn * 0.025)), -nn, c.darkened(0.12))
			var m := (a + b) * 0.5  # Bogenkante
			var x := s * weit
			var rand := PackedVector3Array([Vector3(x, traufe, a), Vector3(x, traufe, b), Vector3(x, traufe - 0.17, b), Vector3(x, traufe - 0.27, lerpf(m, b, 0.5)), Vector3(x, traufe - 0.3, m), Vector3(x, traufe - 0.27, lerpf(m, a, 0.5)), Vector3(x, traufe - 0.17, a)])
			f.platt("matt", rand, Vector3(s, 0, 0), c)
			f.platt("matt", PackedVector3Array(Array(rand).map(func(v: Vector3) -> Vector3: return v - Vector3(s * 0.025, 0, 0))), Vector3(-s, 0, 0), c.darkened(0.1))


## Verputzter Pfeiler der langen Marktmauer: rotes Feld in Ocker, Marmor oben und unten
func _pfeilerfeld(a: Vector3, b: Vector3) -> void:
	_glatt("putz", a + Vector3(0.02, 0, 0.02), b - Vector3(0.02, 0.1, 0.02), OCKER_TIEF, OCKER, 1.0, 2.0)
	_block(Vector3(a.x - 0.04, a.y - 0.03, a.z - 0.05), Vector3(b.x + 0.04, a.y + 0.11, b.z + 0.05), MARMOR, MARMOR_HELL, 0.03)
	_block(Vector3(a.x - 0.03, b.y - 0.24, a.z - 0.04), Vector3(b.x + 0.03, b.y - 0.12, b.z + 0.04), MARMOR.darkened(0.06), MARMOR_HELL, 0.03)
	f.quader("matt", Vector3(a.x - 0.07, b.y - 0.14, a.z - 0.08), Vector3(b.x + 0.07, b.y, b.z + 0.08), MARMOR, MARMOR_HELL, 0.015, 0.035)
	for s: float in [-1.0, 1.0]:
		var z := b.z - 0.02 if s > 0 else a.z + 0.02
		var c := [Vector3(a.x + 0.14, a.y + 0.2, z), Vector3(b.x - 0.14, a.y + 0.2, z), Vector3(b.x - 0.14, b.y - 0.33, z), Vector3(a.x + 0.14, b.y - 0.33, z)]
		f.platt("putz", PackedVector3Array(c.map(func(v: Vector3) -> Vector3: return v + Vector3(0, 0, s * 0.006))), Vector3(0, 0, s), CREME)
		f.platt("putz", PackedVector3Array([c[0] + Vector3(0.05, 0.05, s * 0.012), c[1] + Vector3(-0.05, 0.05, s * 0.012), c[2] + Vector3(-0.05, -0.05, s * 0.012), c[3] + Vector3(0.05, -0.05, s * 0.012)]), Vector3(0, 0, s), ROTPUTZ)


# --- Markthallen ---

## Lange Seite: Fachwerk auf Steinsockel, außen verputzt, innen Bretter
func _hallenwand(a: Vector3, b: Vector3) -> void:
	var halle := karte.kern_von.find(a)
	var dach := -1
	for k in range(halle, halle + 3):  # das Dach folgt in den Daten kurz nach den Wänden
		if karte.arten[k] == "controof":
			dach = k
			break
	var m := (a + b) * 0.5
	var ziel := f.lage.affine_inverse() * ((karte.von[dach] + karte.bis[dach]) * 0.5)
	var aus := 1.0 if ziel.z < m.z else -1.0
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, 0.0 if aus > 0 else PI), Vector3(m.x, 0, m.z))
	var l := (b.x - a.x) * 0.5
	var d := (b.z - a.z) * 0.5
	_glatt("putz", Vector3(-l, 0, -d + 0.02), Vector3(l, b.y, d), CREME.darkened(0.22), CREME, 0.2, 1.4)
	_bohlen(Vector3(-l + 0.01, 0.0, -d - 0.004), Vector3(l - 0.01, b.y - 0.02, -d + 0.024), 1, 0.36, Color("a06a42"), true)
	var x := -l
	while x < l - 0.05:  # Sockel
		var w := minf(f.z(0.5, 0.95), l - x)
		if l - x - w < 0.25:
			w = l - x
		f.stein("matt", Vector3(x + 0.006, -0.05, -d), Vector3(x + w - 0.006, 0.44 + f.z(-0.03, 0.03), d + 0.05), HONIG[0].lerp(HONIG[1], f.z(0.2, 0.8)), HONIG[2], 0.02, 2, 0.03)
		x += w
	var n := 4
	for k in n + 1:
		if k in [0, n]:  # Eckpfosten, auch die Stirn ist Holz
			var ex := -l if k == 0 else l
			_block(Vector3(ex - 0.03, 0.0, -d - 0.03), Vector3(ex + 0.03, b.y - 0.01, d + 0.03), NUSS, NUSS.lightened(0.2), 0.015)
		var u := lerpf(-l + 0.08, l - 0.08, float(k) / n)
		f.balken("matt", Vector3(u, 0.42, d + 0.012), Vector3(u, b.y, d + 0.012), 0.16, 0.07, NUSS, Vector3.BACK, 0.02)
		f.balken("matt", Vector3(u, 0.0, -d - 0.01), Vector3(u, b.y, -d - 0.01), 0.14, 0.07, NUSS.darkened(0.1), Vector3.BACK, 0.02)
	for y: float in [0.5, 1.52, b.y - 0.09]:
		f.balken("matt", Vector3(-l, y, d + 0.008), Vector3(l, y, d + 0.008), 0.15, 0.06, NUSS.darkened(0.08), Vector3.BACK, 0.02)
	for q: Array in [[0, 1.0], [n - 1, -1.0]]:  # Streben in den äußeren Feldern
		var u0 := lerpf(-l + 0.08, l - 0.08, float(q[0]) / n)
		var u1 := lerpf(-l + 0.08, l - 0.08, float(q[0] + 1) / n)
		f.balken("matt", Vector3(u0 if q[1] > 0 else u1, 0.55, d + 0.004), Vector3(u1 if q[1] > 0 else u0, 1.46, d + 0.004), 0.13, 0.05, NUSS.darkened(0.04), Vector3.BACK, 0.02)
	for k in [1, 2]:
		var u := lerpf(-l + 0.08, l - 0.08, (k + 0.5) / n)
		_fenster([u, 0.72, 1.7, 2.34, 0.0, "blind"], d * 2.0, PATINA, 0, true)
	f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, 0, d + 0.03))
	_ranke([Vector3(l - 0.35, 0, 0), Vector3(l - 0.2, 1.1, 0), Vector3(l - 0.5, 2.1, 0), Vector3(l - 1.5, 2.55, 0), Vector3(l - 2.5, 2.5, 0)], 0.2, EFEU, 9.0)
	f.lage = alt


## Offener Torflügel aus gestrichenen Brettern
func _torfluegel(a: Vector3, b: Vector3) -> void:
	_glatt("matt", a + Vector3(0.006, 0.055, 0.025), b - Vector3(0.006, 0.05, 0.025), PATINA.darkened(0.5), PATINA.darkened(0.4))  # dicht: niemand schaut durch die Fugen
	var n := 5
	for k in n:
		var x0 := lerpf(a.x, b.x, float(k) / n)
		var x1 := lerpf(a.x, b.x, float(k + 1) / n)
		_block(Vector3(x0 + 0.004, 0.05, a.z + 0.015), Vector3(x1 - 0.004, b.y - (0.0 if k % 2 else 0.03), b.z - 0.015), PATINA.darkened(f.z(0, 0.16)), PATINA.lightened(0.25), 0.012)
	for s: float in [a.z, b.z]:
		for y: float in [0.45, 1.25, 2.1]:
			f.balken("matt", Vector3(a.x + 0.02, y, s), Vector3(b.x - 0.02, y, s), 0.13, 0.04, PATINA.darkened(0.3), Vector3.BACK, 0.012)


## Satteldach mit Ziegeln, Giebel aus Fachwerk, innen sichtbare Balken
func _hallendach(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
	var hin := f.lage
	var l := (b.x - a.x) * 0.5
	var t := (b.z - a.z) * 0.5
	var y := b.y - 0.06
	var hoch := 0.95
	_glatt("matt", Vector3(-l, a.y, -t), Vector3(l, y - 0.01, t), Color("9a6238"), Color("9a6238"))
	var altb := _b.lage
	_b.lage = hin
	_decke(Vector3(-l, a.y, -t), Vector3(l, a.y + 0.1, t))
	_b.lage = altb
	for k in 6:
		var x := lerpf(-l + 0.1, l - 0.1, k / 5.0)
		f.balken("matt", Vector3(x, a.y - 0.05, -t + 0.02), Vector3(x, a.y - 0.05, t - 0.02), 0.17, 0.13, NUSS)
	for s in 2:
		f.lage = hin * Transform3D(Basis(Vector3.UP, PI * s), Vector3.ZERO)
		_pultdach(-l - 0.35, l + 0.35, 0.0, t + 0.42, y, hoch, 4)
		# Giebel
		var x := l - 0.02
		var h := hoch * t / (t + 0.42)
		f.platt("putz", PackedVector3Array([Vector3(x, y - 0.02, -t), Vector3(x, y - 0.02, t), Vector3(x, y + hoch - h, t), Vector3(x, y + hoch, 0), Vector3(x, y + hoch - h, -t)]), Vector3.RIGHT, OCKER)
		f.balken("matt", Vector3(x + 0.03, y - 0.03, -t - 0.02), Vector3(x + 0.03, y - 0.03, t + 0.02), 0.16, 0.2, NUSS, Vector3.UP, 0.02)
		f.balken("matt", Vector3(x + 0.02, y, 0), Vector3(x + 0.02, y + hoch - 0.05, 0), 0.15, 0.07, NUSS, Vector3.RIGHT, 0.02)
		for q: float in [-1.0, 1.0]:
			f.balken("matt", Vector3(x + 0.015, y + 0.03, q * 0.12), Vector3(x + 0.015, y + hoch * 0.52, q * t * 0.52), 0.11, 0.06, NUSS.darkened(0.08), Vector3.RIGHT, 0.02)
	f.lage = hin
	f.balken("matt", Vector3(-l - 0.4, y + hoch + 0.1, 0), Vector3(l + 0.4, y + hoch + 0.1, 0), 0.3, 0.18, ZIEGEL.darkened(0.08), Vector3.UP, 0.05)
	f.lage = alt


# --- Rand des Platzes ---

## Ladenmauer: roter Putz über Marmorsockel, Pilaster, dazwischen runde Holztore, Girlanden und Ranken
func _ladenmauer(nr: int) -> void:
	var t := _mauern[nr]
	var l := _halbe[nr]
	f.lage = t
	_glatt("putz", Vector3(-l, -0.1, -0.5), Vector3(l, 3.0, 0), ROTPUTZ_TIEF, ROTPUTZ, 0.0, 2.6)
	_glatt("putz", Vector3(-l, 2.95, -0.5), Vector3(l, 3.35, 0.015), OCKER, OCKER)
	_gesims(f, -l, l, 3.3, 3.62, -0.5, 0.15, 1.6)
	_gesims(f, -l, l, 2.86, 2.98, -0.1, 0.05, 1.9)
	for k in int(l * 2.0 / 0.42):  # Zahnschnitt
		var x := -l + 0.21 + k * 0.42
		_glatt("matt", Vector3(x - 0.08, 3.18, 0.0), Vector3(x + 0.08, 3.31, 0.09), MARMOR.darkened(0.05), MARMOR)
	var n := maxi(2, roundi(l * 2.0 / 4.3))
	if n % 2 == 0 and l > 10.0:
		n += 1
	var w := l * 2.0 / n
	for k in n + 1:
		var x := clampf(-l + k * w, -l + 0.3, l - 0.3)
		f.quader("matt", Vector3(x - 0.34, -0.05, -0.05), Vector3(x + 0.34, 0.5, 0.15), MARMOR.darkened(0.04), MARMOR_HELL, 0.012, 0.035)
		_block(Vector3(x - 0.25, 0.48, -0.05), Vector3(x + 0.25, 2.7, 0.09), MARMOR.lerp(CREME, 0.4), MARMOR_HELL, 0.03)
		for s: float in [-0.12, 0.0, 0.12]:  # Rillen
			_glatt("matt", Vector3(x + s - 0.022, 0.66, 0.05), Vector3(x + s + 0.022, 2.55, 0.093), MARMOR.darkened(0.2), MARMOR.darkened(0.14))
		f.quader("matt", Vector3(x - 0.32, 2.66, -0.05), Vector3(x + 0.32, 2.9, 0.14), MARMOR, MARMOR_HELL, 0.012, 0.035)
	for k in n:
		var m := -l + (k + 0.5) * w
		var hb := w * 0.5 - 0.36
		var art := absi(k * 2 - (n - 1)) / 2 % 3  # von der Mitte aus gleich
		if art == 0:
			_gesims(f, m - hb, m - 1.32, -0.05, 0.42, -0.05, 0.07, 0.8)
			_gesims(f, m + 1.32, m + hb, -0.05, 0.42, -0.05, 0.07, 0.8)
			var loch := [m, 1.9, 0.0, 2.45, 0.95, "tor"]
			for q in 7:
				var x: float = m - 0.95 + (q + 0.5) * 1.9 / 7.0
				f.balken("matt", Vector3(x, 0.01, 0.012), Vector3(x, _bogen(loch, minf(absf(x - m) + 0.06, 0.94)) + 0.03, 0.012), 1.9 / 7.0 - 0.01, 0.05, NUSS.lightened(f.z(0.0, 0.14)), Vector3.BACK)
			for y: float in [0.45, 1.45]:
				f.balken("matt", Vector3(m - 0.92, y, 0.045), Vector3(m + 0.92, y, 0.045), 0.12, 0.03, Color("4a4356"), Vector3.BACK, 0.008)
			f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.03))
			_ton = WEISSER
			_steinbogen(loch, 0.0, 0.1, 0.32)
			f.lage = t
		else:
			_gesims(f, m - hb, m + hb, -0.05, 0.42, -0.05, 0.07, 0.9)
			var c := [Vector3(m - hb + 0.22, 0.68, 0.004), Vector3(m + hb - 0.22, 0.68, 0.004), Vector3(m + hb - 0.22, 2.62, 0.004), Vector3(m - hb + 0.22, 2.62, 0.004)]
			f.platt("putz", PackedVector3Array(c), Vector3.BACK, OCKER)
			var e := 0.07
			f.platt("putz", PackedVector3Array([c[0] + Vector3(e, e, 0.005), c[1] + Vector3(-e, e, 0.005), c[2] + Vector3(-e, -e, 0.005), c[3] + Vector3(e, -e, 0.005)]), Vector3.BACK, ROTPUTZ_TIEF.lerp(ROTPUTZ, 0.45))
			if art == 1:
				_girlande(Vector3(m - hb + 0.35, 2.5, 0.02), Vector3(m, 2.5, 0.02), 0.45)
				_girlande(Vector3(m, 2.5, 0.02), Vector3(m + hb - 0.35, 2.5, 0.02), 0.45)
			else:
				_ranke([Vector3(m - 0.9, 0, 0.02), Vector3(m - 0.7, 1.2, 0.02), Vector3(m - 0.9, 2.4, 0.02), Vector3(m, 3.1, 0.12), Vector3(m + 1.0, 3.2, 0.14)], 0.3, WEISS if (k + nr) % 2 else EFEU, 8.5)
	f.lage = Transform3D.IDENTITY


## Schräges Ziegeldach, das hinter der Mauer ansteigt
func _ladendach(nr: int, x0: float, x1: float) -> void:
	f.lage = _mauern[nr]
	_pultdach(x0, x1, -3.6, 0.42, 3.74, 1.35, 5)
	for q: Array in [[x0 + 0.15, -1.0], [x1 - 0.15, 1.0]]:
		f.platt("putz", PackedVector3Array([Vector3(q[0], 0, -0.4), Vector3(q[0], 3.95, -0.4), Vector3(q[0], 5.0, -3.6), Vector3(q[0], 0, -3.6)]), Vector3(q[1], 0, 0), OCKER)
	f.platt("putz", PackedVector3Array([Vector3(x0, 0, -3.6), Vector3(x1, 0, -3.6), Vector3(x1, 5.05, -3.6), Vector3(x0, 5.05, -3.6)]), Vector3.FORWARD, OCKER_TIEF)
	f.lage = Transform3D.IDENTITY


## Wohnhaus über den Läden
func _oberhaus(o: Vector3, b: float, t: float, h: float, putz: Color) -> void:
	f.lage = Transform3D(Basis.IDENTITY, o)
	_glatt("putz", Vector3(-b * 0.5, 0, -t * 0.5), Vector3(b * 0.5, h, t * 0.5), putz.darkened(0.12), putz, 3.0, h)
	f.dach(b + 0.9, t + 0.9, h, 1.5, ZIEGEL, ZIEGEL_TIEF, HOLZ)
	f.lage = Transform3D(Basis.IDENTITY, o + Vector3(0, 0, t * 0.5 - 0.1))
	var n := roundi(b / 2.3)
	for k in n:
		var x := (k + 0.5) * b / n - b * 0.5
		_fenster([x, 0.85, h - 1.75, h - 0.55, 0.0, "blind"], 0.2, PATINA, 0, true)
	f.lage = Transform3D.IDENTITY


## Tempel auf hohem Sockel mit Stufen, sechs Säulen vorn, Giebel mit goldener Scheibe. Vorn ist +z.
func _tempel(o: Vector3, dreh: float, g := 1.0) -> void:
	var hin := Transform3D(Basis(Vector3.UP, dreh).scaled(Vector3.ONE * g), o)
	f.lage = hin
	_glatt("matt", Vector3(-7.6, 0, -11), Vector3(7.6, 5.0, 0), MARMOR.darkened(0.15), MARMOR, 0.0, 5.0)
	_gesims(f, -7.8, 7.8, 4.7, 5.06, -11.2, 0.2, 1.7)
	for k in 9:
		_block(Vector3(-5.6, 0, 0.2 + k * 0.4), Vector3(5.6, 4.7 - k * 0.5, 0.6 + k * 0.4), MARMOR, MARMOR_HELL, 0.03)
	_glatt("putz", Vector3(-6.0, 5, -10.4), Vector3(6.0, 11.6, -3.6), ROTPUTZ_TIEF, ROTPUTZ, 5.0, 9.0)
	_glatt("matt", Vector3(-1.4, 5, -3.7), Vector3(1.4, 9.6, -3.55), Color("5a3424"), Color("7a4a30"), 5.0, 9.6)
	for q: Array in [[-1.75, -1.4], [1.4, 1.75]]:
		_block(Vector3(q[0], 5, -3.7), Vector3(q[1], 9.6, -3.45), MARMOR, MARMOR_HELL)
	_block(Vector3(-2.0, 9.6, -3.7), Vector3(2.0, 10.05, -3.4), MARMOR, MARMOR_HELL)
	for k in 6:
		_saeule_rund(f, Vector3(-6.6 + k * 2.64, 5.05, -0.7), 6.55, 0.48, MARMOR_HELL.darkened(0.04), 14)
	for k in 4:
		for s: float in [-1.0, 1.0]:
			_saeule_rund(f, Vector3(s * 6.75, 5.05, -3.3 - k * 2.4), 6.55, 0.46, MARMOR_HELL.darkened(0.04), 10)
	_glatt("matt", Vector3(-7.3, 11.55, -11), Vector3(7.3, 12.1, -0.1), MARMOR.darkened(0.05), MARMOR)
	_glatt("putz", Vector3(-7.32, 12.05, -11.02), Vector3(7.32, 12.55, -0.08), PATINA, PATINA)
	_gesims(f, -7.7, 7.7, 12.5, 12.85, -11.3, 0.25, 1.8)
	f.platt("putz", PackedVector3Array([Vector3(-7.3, 12.8, -0.25), Vector3(7.3, 12.8, -0.25), Vector3(0, 15.4, -0.25)]), Vector3.BACK, ROTPUTZ)
	f.lage = hin * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 13.75, -0.25))
	f.dreh("matt", [Vector2(0.0, 0.18), Vector2(0.5, 0.16), Vector2(0.6, 0.06), Vector2(0.78, 0.06), Vector2(0.92, 0.16), Vector2(1.02, 0.0)], 18, [GOLD.lightened(0.3), GOLD, GOLD.darkened(0.2), GOLD.lightened(0.2), GOLD])
	f.lage = hin
	for s: float in [-1.0, 1.0]:
		f.balken("matt", Vector3(s * 7.9, 12.85, 0.0), Vector3(0, 15.6, 0.0), 0.6, 0.42, MARMOR, Vector3.BACK, 0.05)
		f.lage = hin * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(0, 0, -5.5))
		_pultdach(-5.6, 5.6, 0.0, 7.9, 12.85, 2.75, 7)
		f.lage = hin
		f.stein("matt", Vector3(s * 7.55 - 0.2, 12.9, -0.25), Vector3(s * 7.55 + 0.2, 13.55, 0.15), GOLD.darkened(0.1), GOLD.lightened(0.3), 0.15, 4, 0.05)
	f.stein("matt", Vector3(-0.24, 15.5, -0.25), Vector3(0.24, 16.4, 0.15), GOLD.darkened(0.1), GOLD.lightened(0.3), 0.15, 4, 0.05)
	f.lage = Transform3D.IDENTITY


## Triumphbogen hinter den Startplätzen
func _triumphbogen(nr: int, x: float) -> void:
	var hin := _mauern[nr] * Transform3D(Basis.IDENTITY, Vector3(x, 0, -4.2))
	f.lage = hin
	var loch := [0.0, 3.9, 0.0, 7.0, 1.95, "tor"]
	_lochwand(-5.2, 5.2, 0, 9.2, 3.0, [loch], MARMOR.darkened(0.1), MARMOR.lightened(0.15), MARMOR.darkened(0.12))
	_ton = WEISSER
	_steinbogen(loch, 0.0, 3.0, 0.5)
	for s: float in [-1.0, 1.0]:
		for q: float in [2.95, 4.75]:
			_block(Vector3(s * q - 0.5, 0, 1.4), Vector3(s * q + 0.5, 3.0, 2.3), MARMOR, MARMOR_HELL, 0.04)
			_saeule_rund(f, Vector3(s * q, 3.0, 1.95), 5.4, 0.32, MARMOR_HELL.darkened(0.03), 12)
		_glatt("putz", Vector3(s * 3.85 - 0.45, 4.4, 1.4), Vector3(s * 3.85 + 0.45, 6.8, 1.52), ROTPUTZ, ROTPUTZ)
	_gesims(f, -5.6, 5.6, 8.4, 9.0, -1.8, 2.5, 1.6)
	_glatt("matt", Vector3(-5.1, 9.0, -1.4), Vector3(5.1, 11.2, 1.75), MARMOR.darkened(0.04), MARMOR.lightened(0.15), 9.0, 11.2)
	_block(Vector3(-3.1, 9.35, 1.6), Vector3(3.1, 10.85, 1.85), GOLD.darkened(0.1), GOLD.lightened(0.2), 0.04)
	_block(Vector3(-2.9, 9.55, 1.6), Vector3(2.9, 10.65, 1.88), ROTPUTZ, ROTPUTZ, 0.02)
	_gesims(f, -5.4, 5.4, 11.1, 11.5, -1.7, 2.05, 1.8)
	f.lage = Transform3D.IDENTITY


func _umgebung() -> void:
	_rauschen.seed = 5
	_rauschen.frequency = 0.11
	f.biegen = Callable()
	f.lage = Transform3D.IDENTITY
	_sonnensegel()
	for i in _mauern.size():
		_ladenmauer(i)
	# Reihenfolge der Mauern in den Daten: Nord, Ost, Südost, Süd, Südwest, West
	_ladendach(0, -24.2, -9.5)
	_ladendach(0, 9.5, 24.2)
	_ladendach(3, -17.6, -6.0)
	_ladendach(3, 6.0, 17.6)
	for i: int in [1, 5]:
		_ladendach(i, -_halbe[i] + 0.2, -5.7)
		_ladendach(i, 5.7, _halbe[i] - 0.2)
		_triumphbogen(i, 0.0)
	for i: int in [2, 4]:
		_ladendach(i, -_halbe[i] + 0.3, _halbe[i] - 0.3)
	_oberhaus(Vector3(-19.2, 0, -23.0), 8.6, 5.6, 8.0, CREME)
	_oberhaus(Vector3(19.0, 0, -23.2), 9.2, 5.6, 7.4, Color("eeb98a"))
	_tempel(Vector3(0, 0, -27.0), 0.0)
	for q: Array in [[-11.2, -20.2, 1.05], [11.4, -20.4, 1.0], [-5.4, 28.0, 1.1], [4.6, 29.0, 1.0], [-27.5, -20.0, 1.1], [28.0, -20.5, 1.1], [23.0, 21.5, 1.15], [-23.5, 21.0, 1.1], [30.5, 7.0, 1.0], [-30.5, 7.5, 1.0]]:
		_pinie_rund(f, Vector3(q[0], 0, q[1]), q[2])
	for q: Array in [[-8.4, -19.6, 6.8], [8.5, -19.7, 7.2], [-13.6, -20.6, 7.6], [13.9, -20.4, 7.0], [-2.0, 20.4, 5.6], [2.2, 20.6, 6.0]]:
		_baum_spitz(f, Vector3(q[0], 0, q[1]), q[2])
	_pflaster()
	_beete()
	_saum(["wand", "rmauer", "contside", "trommel", "crate"], [Color("7d8a3c"), Color("d3c866"), Color("5f9440")], WEISS[1], 0.55)
	_stadt()


## Pinie: hoher Stamm, flacher Schirm
func _pinie_rund(w: Form, o: Vector3, g: float, weit := false) -> void:
	var s := Color("7a4a3c")
	var h := Color("b57a55")
	w.rohr("matt", [o - Vector3(0, 0.1, 0), o + Vector3(0.1, 2.6, 0) * g, o + Vector3(-0.1, 5.4, 0.1) * g, o + Vector3(0.1, 7.6, 0) * g], [0.36 * g, 0.26 * g, 0.21 * g, 0.12 * g], 5 if weit else 8, s, h)
	for q: Vector3 in [Vector3(1.7, 7.7, 0.4), Vector3(-1.6, 7.9, -0.5), Vector3(0.1, 7.8, 1.5)]:
		w.rohr("matt", [o + Vector3(-0.05, 5.6, 0.05) * g, o + q * g], [0.13 * g, 0.05 * g], 5, s, h)
	for q: Array in [[Vector3(0, 8.8, 0), Vector3(2.7, 0.85, 2.6), 130], [Vector3(1.9, 8.1, 0.5), Vector3(1.5, 0.6, 1.4), 54], [Vector3(-1.8, 8.3, -0.5), Vector3(1.6, 0.6, 1.5), 54]]:
		w.krone("blatt", o + q[0] * g, q[1] * g, q[2] / 4 if weit else q[2], (1.5 if weit else 0.85) * g, Color("2f6b48"), Color("8fb84a"), 0.5, weit)


# --- Boden ---

## Abstand zur nächsten Außenmauer
func _zum_rand(o: Vector3) -> float:
	var d := INF
	for t in _mauern:
		d = minf(d, (t.affine_inverse() * o).z)
	return d


## Große Marmor- und Tuffplatten in Reihen, in der Mitte ein Rund aus rotem Porphyr. Schmale, flache Fugen, leicht uneben.
## Zum Rand hin bricht das Pflaster auf, dort wächst Gras. Gelaufen wird auf der glatten Ebene y = 0.
func _pflaster() -> void:
	var linien := []  # Fugen zwischen den Reihen, leicht krumm
	var z := -16.4
	while z < 16.4:
		linien.append([z, f.z(0, TAU)])
		z += f.z(0.85, 1.2)
	var hoehe_bei := func(r: int, x: float) -> float: return linien[r][0] + 0.035 * sin(x * 0.45 + linien[r][1])
	for r in linien.size() - 1:
		var x := -24.4 - f.z(0, 1.2)
		while x < 24.4:
			var x1 := x + f.z(1.2, 2.1)
			var o := Vector2((x + x1) * 0.5, (linien[r][0] + linien[r + 1][0]) * 0.5)
			var a := x
			x = x1
			var rand := _zum_rand(Vector3(o.x, 0, o.y))
			var g := _rauschen.get_noise_2d(o.x * 1.4, o.y * 1.4)
			if rand < 0.9 + g * 1.5 or (rand < 3.5 and f.wuerfel.randf() < 0.3 - rand * 0.08):
				continue
			var weg := Vector2(o.x, o.y + 0.35).length()
			var ton := PLATTE.lerp(PLATTE_HELL, f.z(0, 1.0)).darkened(f.z(0, 0.07))
			if f.wuerfel.randf() < 0.1:
				ton = ton.lerp(Color("c98f80"), 0.6)
			if weg < 4.6:
				ton = PORPHYR.lerp(PLATTE, f.z(0.0, 0.35))
			elif weg < 5.9 or absf(absf(o.x) - 14.8) < 0.85:
				ton = Color("f6e2c6").darkened(f.z(0, 0.07))
			ton = ton.lerp(Color("b5aa68"), clampf(0.45 - (rand - 1.0) * 0.2, 0.0, 0.4) * f.z(0.2, 1.0))  # zum Rand hin bemoost
			var s0 := f.z(-0.04, 0.04)
			var q := PackedVector2Array([Vector2(a, hoehe_bei.call(r, a)), Vector2(x1, hoehe_bei.call(r, x1)), Vector2(x1, hoehe_bei.call(r + 1, x1)), Vector2(a, hoehe_bei.call(r + 1, a))])
			var hoehe_ := f.z(-0.007, 0.012)
			if f.wuerfel.randf() < 0.22:  # gesprungen
				var ri := Vector2.from_angle(f.z(-0.7, 0.7) + s0)
				var m := o + Vector2(f.z(-0.3, 0.3), 0)
				for s: float in [-1.0, 1.0]:
					_bruchstueck(_halb(q, m, ri * s), hoehe_ + f.z(-0.005, 0.005), ton)
			else:
				_bruchstueck(q, hoehe_, ton)


## Der Teil des Vielecks auf der Seite von m, in die n zeigt
func _halb(q: PackedVector2Array, m: Vector2, n: Vector2) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var da := (a - m).dot(n)
		var db := (b - m).dot(n)
		if da >= 0.0:
			r.append(a)
		if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
			r.append(a.lerp(b, da / (da - db)))
	return r


func _bruchstueck(q: PackedVector2Array, hoch: float, ton: Color) -> void:
	var m := Vector2.ZERO
	var fl := 0.0
	for i in q.size():
		m += q[i] / q.size()
		fl += q[i].cross(q[(i + 1) % q.size()]) * 0.5
	if q.size() < 3 or absf(fl) < 0.03:
		return
	var kipp := Vector2(f.z(-0.008, 0.008), f.z(-0.008, 0.008))
	var oben := PackedVector3Array()
	var unten := PackedVector3Array()
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var n := maxi(1, roundi(a.distance_to(b) / 0.7))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			p += (m - p).normalized() * f.z(0.004, 0.02 if k == 0 else 0.009)
			var v := p + (m - p).normalized() * 0.022
			oben.append(Vector3(v.x, clampf(hoch + kipp.dot(v - m), -0.015, 0.026), v.y))
			unten.append(Vector3(p.x, -0.05, p.y))
	var g := Vector3(m.x, hoch, m.y)
	for i in oben.size():
		var j := (i + 1) % oben.size()
		var n := (oben[i] - g).cross(oben[j] - g).normalized()
		if n.y < 0.0:
			n = -n
		f.tri("matt", g, oben[i], oben[j], n, n, n, ton, ton, ton)
		var aus := Vector3(unten[i].x + unten[j].x - 2.0 * m.x, 0, unten[i].z + unten[j].z - 2.0 * m.y).normalized()
		f.platt("matt", PackedVector3Array([unten[i], unten[j], oben[j], oben[i]]), (aus + Vector3.UP * 0.9).normalized(), ton.lightened(0.12))


## Büsche, Gräser und Blumen am Fuß der Mauern
func _beete() -> void:
	for nr in _mauern.size():
		var t := _mauern[nr]
		var l := _halbe[nr]
		var x := -l + 0.8
		var k := nr
		while x < l - 0.6:
			var o := t * Vector3(x, 0, 0.42)
			if _platz(o, 0.55) and not (nr in [1, 5] and absf(o.z) < 2.6):
				match k % 5:
					0, 3:
						_busch(o, f.z(0.42, 0.58), [WEISS[1], Color("f58aa0"), Color.TRANSPARENT][k / 2 % 3])
					1:
						_busch(o, f.z(0.36, 0.48))
				for q in 2:
					f.grasbueschel("blatt", t * Vector3(x + f.z(-0.8, 0.8), 0, f.z(0.25, 0.7)), 22, f.z(0.28, 0.5), 0.2, Color("7f9238"), Color("dccb5c"))
				_blume(t * Vector3(x + f.z(-0.7, 0.7), 0, f.z(0.5, 1.0)), f.z(0.16, 0.28), [Color("e8452f"), Color("fff4da"), Color("f2a53a")][wuerfel(3)])
			k += 1
			x += f.z(0.9, 1.5)
	for i in 320:  # Gras, wo zum Rand hin Platten fehlen
		var o := Vector3(f.z(-23, 23), 0, f.z(-15.5, 15.5))
		var rand := _zum_rand(o)
		if rand > 0.5 and rand < 1.1 + _rauschen.get_noise_2d(o.x * 1.4, o.z * 1.4) * 1.5 and _platz(o, 0.3):
			f.grasbueschel("blatt", o, 14, f.z(0.14, 0.26), 0.2, Color("8f9a3a"), Color("e6d264"))


## Kein Kasten steht näher als r, und der Ort liegt auf dem Platz
func _platz(o: Vector3, r: float) -> bool:
	for i in karte.fest:
		if karte.kern_von[i].y > 1.0 or karte.arten[i] in ["luft", "rmauer"]:
			continue
		var m := (karte.kern_von[i] + karte.kern_bis[i]) * 0.5
		var q := _ort(m, karte.winkel[i]).affine_inverse() * Vector3(o.x, m.y, o.z)
		var h := (karte.kern_bis[i] - karte.kern_von[i]) * 0.5
		if absf(q.x) < h.x + r and absf(q.z) < h.z + r:
			return false
	return _zum_rand(o) > 0.1


func _waechst(o: Vector3) -> bool:
	return _platz(o, 0.0)


static func hoehe(x: float, w: float) -> float:
	var d := Vector2(maxf(absf(x) - 30.0, 0.0), maxf(absf(w) - 24.0, 0.0)).length()
	return smoothstep(0.0, 100.0, d) * (15.0 + 6.0 * sin(x * 0.05 + 2.0) + 5.0 * cos(w * 0.06 + x * 0.03)) - 0.035


## Die Stadt auf den Hügeln, dazu ein Aquädukt
func _stadt() -> void:
	var toene := [Color("f6dcb4"), Color("e9a777"), Color("fbe8cf"), Color("d98a62"), Color("f0c890")]
	var i := 0
	for ring: Array in [[46.0, 18, 5.0], [62.0, 22, 6.0], [82.0, 26, 7.5]]:
		for k in ring[1]:
			var w: float = TAU * (k + 0.5 * (i % 2)) / ring[1] + f.z(-0.08, 0.08)
			var x: float = cos(w) * ring[0] * 1.15
			var z: float = sin(w) * ring[0]
			if absf(x) < 13.0 and z < 0.0 and ring[0] < 60.0:
				continue
			_haus_fern(Vector3(x, hoehe(x, z) - 0.6, z), PI * 0.5 - w + PI + f.z(-0.3, 0.3), f.z(5.5, 9.0), f.z(5.0, 6.5), ring[2] + f.z(-0.8, 1.6), toene[i % 5])
			i += 1
	for k in 60:
		var w := f.z(0, TAU)
		var r := f.z(40, 120)
		var o := Vector3(cos(w) * r * 1.15, 0, sin(w) * r)
		if absf(o.x) < 13.0 and o.z < 0.0 and r < 60.0:
			continue
		o.y = hoehe(o.x, o.z)
		if k % 3:
			_baum_spitz(fern, o, f.z(8, 12), true)
		else:
			_pinie_rund(fern, o, f.z(1.1, 1.5), true)
	fern.lage = Transform3D(Basis(Vector3.UP, 0.5), Vector3(-62, 6.0, -92))
	for k in 16:  # Aquädukt
		var x := k * 8.0 - 20.0
		_lochwand_fern(x, 8.0, 15.0, 5.4, 11.5)
	fern.lage = Transform3D.IDENTITY


## Ein Bogen des Aquädukts, nur die Seite zum Platz
func _lochwand_fern(x: float, b: float, h: float, weit: float, bogen: float) -> void:
	var c := Color("e3b98c")
	var p := func(u: float, y: float, z: float) -> Vector3: return Vector3(x + u, y, z)
	var s := (b - weit) * 0.5
	for z: float in [1.0, -1.0]:
		var n := Vector3(0, 0, z)
		for u: float in [0.0, b - s]:
			fern.platt("matt", PackedVector3Array([p.call(u, -12, z), p.call(u + s, -12, z), p.call(u + s, h, z), p.call(u, h, z)]), n, c)
		for k in 8:
			var u0 := s + weit * 0.5 - weit * 0.5 * cos(PI * k / 8.0)
			var u1 := s + weit * 0.5 - weit * 0.5 * cos(PI * (k + 1) / 8.0)
			var y0 := bogen - weit * 0.5 + weit * 0.5 * sin(PI * k / 8.0)
			var y1 := bogen - weit * 0.5 + weit * 0.5 * sin(PI * (k + 1) / 8.0)
			fern.platt("matt", PackedVector3Array([p.call(u0, y0, z), p.call(u1, y1, z), p.call(u1, h, z), p.call(u0, h, z)]), n, c)
			if z > 0.0:
				fern.platt("matt", PackedVector3Array([p.call(u0, y0, 1), p.call(u1, y1, 1), p.call(u1, y1, -1), p.call(u0, y0, -1)]), Vector3(0.0, -1, 0), c.darkened(0.25))
	for u: Array in [[s, 1.0], [b - s, -1.0]]:
		fern.platt("matt", PackedVector3Array([p.call(u[0], -12, 1), p.call(u[0], -12, -1), p.call(u[0], bogen - weit * 0.5, -1), p.call(u[0], bogen - weit * 0.5, 1)]), Vector3(u[1], 0, 0), c.darkened(0.2))
	fern.koerper("matt", Form._quader(p.call(0, h, -1.3), p.call(b, h + 0.8, 1.3)), 0.05, c, c.lightened(0.2), 0.0)


func _gelaende() -> void:
	var farbe := func(p: Vector3) -> Color:
		var g := _rauschen.get_noise_2d(p.x, p.z) + 0.35 * _rauschen.get_noise_2d(p.x * 3.1, p.z * 3.1)
		var innen := absf(p.x) < 25.0 and absf(p.z) < 17.0
		var c := Color("e2b98a").lerp(Color("c99a70"), clampf(0.5 + g, 0.0, 1.0))
		var rand := _zum_rand(p) if innen else 0.0
		c.a = clampf((0.34 + g * 0.55 + smoothstep(2.6, 0.2, rand) * 0.3) if innen else 0.75 + g * 0.8, 0.0, 1.0)
		return c
	for fein in 2:
		var ziel := fern if fein else f
		var s := 6.0 if fein else 1.0
		var ex := 174.0 if fein else 30.0
		var ez := 150.0 if fein else 24.0
		var x := -ex
		while x < ex - 0.01:
			var w := -ez
			while w < ez - 0.01:
				if fein == 0 or absf(x + 3.0) > 30.0 or absf(w + 3.0) > 24.0:
					var q := []
					for e: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
						var a: float = x + e[0] * s
						var b: float = w + e[1] * s
						q.append([Vector3(a, hoehe(a, b), b), Vector3(hoehe(a - 0.5, b) - hoehe(a + 0.5, b), 1.0, hoehe(a, b - 0.5) - hoehe(a, b + 0.5)).normalized()])
					var c := q.map(func(v: Array) -> Color: return farbe.call(v[0]))
					ziel.tri("boden", q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], c[0], c[1], c[2])
					ziel.tri("boden", q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], c[0], c[2], c[3])
				w += s
			x += s
