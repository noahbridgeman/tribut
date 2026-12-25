extends "res://grafik/orte/hafen.gd"
## Segelschiff: ein riesiger antiker Lastensegler auf offener See. Links das überdachte Heck mit Kajüte, rechts der
## Bug, dazwischen das Hauptdeck. In der Mitte stehen auf dem erhöhten Deck Mast, Segel und das schräge Haus.
## Heck und alles auf seiner Seite ist blau, der Bug rot, damit man immer weiß, wo man ist.

const DIELE := Color("cf9a5e")
const DIELE_TIEF := Color("a96f40")
const RUMPF := Color("7a4630")
const RUMPF_TIEF := Color("57301f")
const BLAU_S := Color("2c6c9c")
const ROT_S := Color("b63a2b")
const GOLD := Color("e2a83e")
const CREME := Color("f3e2bd")
const SEGEL := Color("c9502f")
const SEE := -2.6
const HECK := 1.3
const MITTE := 2.2
const MAST := Vector3(-0.581, 0, -1.437)
## Umriss des Schiffs auf Höhe der Bordwand: [x, halbe Breite]
const UMRISS := [[-33.0, 0.0], [-32.0, 4.2], [-29.4, 9.0], [-24.7, 13.3], [-11.6, 13.3], [-6.35, 15.3], [6.35, 15.3], [11.6, 13.3], [24.7, 13.3], [29.6, 9.6], [34.0, 4.9], [37.5, 0.0]]


func _stimmung() -> Dictionary:
	return {"hoch": -41.0, "seite": 28.0, "sonne": "ffe0ae", "kraft": 1.12, "schatten": "a7a6f0", "umlicht": 0.56, "nebel": "f0d9c0", "nebel_ab": 80.0, "nebel_bis": 420.0}


## Höhe der Bordwand: in der Mitte niedrig, zu den Enden steigt sie an
static func rand(x: float) -> float:
	var a := absf(x)
	var h := lerpf(1.5, 2.55, clampf((a - 12.6) / 6.5, 0.0, 1.0))
	if a > 24.7:
		h += (a - 24.7) * (0.2 if x > 0.0 else 0.25)
	return h


## So weit wölbt sich das Segel nach vorn. t: 0 oben, 1 unten, u: -1 bis 1 quer
static func bauch(t: float, u: float) -> float:
	return sin(clampf(t, 0.0, 1.0) * PI * 0.86) * 1.5 * (1.0 - 0.55 * u * u)


static func _seitenfarbe(x: float) -> Color:
	return BLAU_S if x < 0.0 else ROT_S


func _kasten(art: String, a: Vector3, b: Vector3, _i: int) -> void:
	f.lage = _b.lage
	var m := (a + b) * 0.5
	match art:
		"heck":
			_podest(a, b, [3 if m.x > 0.0 else 1], 2, _seitenfarbe(m.x))
		"deck":
			_podest(a, b, [0, 1, 2, 3], 0, GOLD)
		"planke":
			if _b.lage != Transform3D.IDENTITY:
				_hauswand(a, b)
			else:
				_block(Vector3(a.x + 0.006, maxf(b.y - 0.16, -0.05), a.z + 0.02), Vector3(b.x - 0.006, b.y, b.z - 0.02), DIELE_TIEF.darkened(f.z(0, 0.14)), DIELE.darkened(f.z(0, 0.1)), 0.02)
		"tritt":
			_block(Vector3(a.x + 0.004, b.y - 0.07, a.z + 0.12), Vector3(b.x - 0.004, b.y, b.z - 0.12), DIELE_TIEF, DIELE.darkened(f.z(0, 0.1)), 0.015)
			_glatt("matt", Vector3(a.x + (0.03 if m.x < 0.0 else 0.0), maxf(b.y - 0.21, -0.02), a.z + 0.14), Vector3(b.x - (0.0 if m.x < 0.0 else 0.03), b.y - 0.06, b.z - 0.14), RUMPF_TIEF, RUMPF_TIEF)
		"pfosten":
			_pfosten(a, b, _seitenfarbe(m.x))
		"reling":
			_gelaender(a, b)
		"aufbau":
			if a.y > 1.0:
				_kajuete(a, b)
			else:
				_deckshaus(a, b, _seitenfarbe(m.x))
		"ballen":
			_ballen(a, b)
		"faesser":
			var y := (a.y + b.y) * 0.5
			_fassgruppe(a, Vector3(b.x, y, b.z))
			_fassgruppe(Vector3(a.x, y, a.z), b)
			_glatt("matt", Vector3(m.x - 0.55, 0.0, m.z - 0.55), Vector3(m.x + 0.55, b.y - 0.1, m.z + 0.55), RUMPF_TIEF.darkened(0.3), RUMPF_TIEF.darkened(0.3))
		"roof":
			if _b.lage != Transform3D.IDENTITY:
				_hausdach(a, b)
			else:
				_heckdach(a, b)
		"mast":
			_mast(a, b)


# --- Holz ---

## Dielen als flache Bretter: nur Oberseite und schmale Fasen. Oben liegt höchstens auf y.
func _dielen_auf(x0: float, x1: float, z0: float, z1: float, y: float, lang: int, frei := Callable(), weit := Callable()) -> void:
	var l0 := x0 if lang == 0 else z0
	var l1 := x1 if lang == 0 else z1
	var q0 := z0 if lang == 0 else x0
	var q1 := z1 if lang == 0 else x1
	var n := maxi(1, roundi((q1 - q0) / 0.36))
	for i in n:
		var u0 := lerpf(q0, q1, float(i) / n) + 0.008
		var u1 := lerpf(q0, q1, float(i + 1) / n) - 0.008
		if weit.is_valid():  # so weit reicht diese Reihe zu beiden Seiten
			l1 = weit.call(minf(absf(u0), absf(u1)))
			l0 = -l1
		var s := l0 - f.z(0.0, 1.6)
		while s < l1 - 0.05:
			var e := s + f.z(2.2, 3.8)
			if l1 - e < 0.9:
				e = l1
			var p0 := maxf(s, l0) + 0.006
			var p1 := e - 0.006
			s = e
			var m := Vector2((p0 + p1) * 0.5, (u0 + u1) * 0.5)
			if lang == 2:
				m = Vector2(m.y, m.x)
			if p1 - p0 < 0.05 or (frei.is_valid() and not frei.call(m, (p1 - p0) * 0.5)):
				continue
			var h := y - f.z(0.0, 0.008)
			var ton := DIELE.lerp(DIELE_TIEF, f.z(0.0, 0.42))
			if wuerfel(9) == 0:
				ton = ton.lerp(CREME, 0.25)
			var k := [[p0, u0, 0.014], [p1, u0, -0.014], [p1, u1, -0.014], [p0, u1, 0.014]]
			if weit.is_valid() and minf(absf(u0), absf(u1)) > 13.1:  # an der Schräge schräg abgeschnitten
				for v: Array in k:
					var ende: float = weit.call(absf(v[1]))
					v[0] = clampf(v[0], -ende, ende)
			var o := k.map(func(v: Array) -> Vector3:
				var pl: float = v[0] + v[2]
				var pq: float = v[1] + (0.014 if v[1] == u0 else -0.014)
				return Vector3(pl, h, pq) if lang == 0 else Vector3(pq, h, pl))
			var t := k.map(func(v: Array) -> Vector3: return Vector3(v[0], h - 0.024, v[1]) if lang == 0 else Vector3(v[1], h - 0.024, v[0]))
			f.platt("matt", PackedVector3Array(o), Vector3.UP, ton)
			for c in 4:
				var d := (c + 1) % 4
				var nn: Vector3 = ((o[c] + o[d]) * 0.5 - (o[0] + o[2]) * 0.5) * Vector3(1, 0, 1)
				f.platt("matt", PackedVector3Array([t[c], t[d], o[d], o[c]]), (nn.normalized() + Vector3.UP).normalized(), ton.lightened(0.14))


## Senkrechte Bretter vor einer Wand, auf der Seite s des Kastens. Nichts ragt hinaus.
func _brettwand(a: Vector3, b: Vector3, s: int, farbe: Color, breit := 0.32, tief := 0.05) -> void:
	var hin := f.lage
	var q := _seite(a, b, s)
	f.lage = hin * q[0]
	var l: float = q[1]
	var n := maxi(1, roundi(l * 2.0 / breit))
	for i in n:
		var ton := farbe.darkened(f.z(0.0, 0.16)).lightened(f.z(0.0, 0.06))
		_block(Vector3(lerpf(-l, l, float(i) / n) + 0.006, 0.0, -tief - 0.03), Vector3(lerpf(-l, l, float(i + 1) / n) - 0.006, b.y - a.y, -f.z(0.028, 0.042)), ton, ton.lightened(0.1), 0.012)
	f.lage = hin


## Erhöhtes Deck: Dielen oben, an den sichtbaren Seiten Bretter mit Balken davor
func _podest(a: Vector3, b: Vector3, seiten: Array, lang: int, farbe: Color) -> void:
	var rein := func(s: int, weg: float) -> float: return weg if s in seiten else -0.05  # ohne Balken bis unter die Bordwand
	_glatt("matt", a + Vector3(rein.call(3, 0.09), 0.0, rein.call(2, 0.09)), b - Vector3(rein.call(1, 0.09), 0.03, rein.call(0, 0.09)), RUMPF_TIEF, RUMPF_TIEF)
	_dielen_auf(a.x + rein.call(3, 0.13), b.x - rein.call(1, 0.13), a.z + rein.call(2, 0.13), b.z - rein.call(0, 0.13), b.y, lang)
	var hin := f.lage
	for s: int in seiten:
		f.lage = hin
		_brettwand(a, b - Vector3(0, 0.12, 0), s, DIELE_TIEF.lerp(RUMPF, 0.25), 0.36)
		var q := _seite(a, b, s)
		var l: float = q[1]
		var h := b.y - a.y
		f.lage = hin * q[0]
		var v := 0.012 * (s % 2) if seiten.size() > 1 else 0.0  # an den Ecken liegt nichts genau aufeinander
		var lb := l - 0.03 if v > 0.0 else l
		_block(Vector3(-lb, h - 0.2, -0.12), Vector3(lb, h - 0.004 - v, -0.002 - v), farbe, farbe.lightened(0.12), 0.02)
		_block(Vector3(-lb, 0.0, -0.1), Vector3(lb, 0.16 - v, -0.004 - v), RUMPF, RUMPF.lightened(0.12), 0.02)
		var n := roundi(l * 2.0 / 1.75)
		for i in n + 1:
			var x := lerpf(-l + 0.12, l - 0.12, float(i) / n)
			_block(Vector3(x - 0.07, 0.14, -0.1), Vector3(x + 0.07, h - 0.19, -0.018 - v), RUMPF.lightened(0.06), RUMPF.lightened(0.15), 0.016)
	f.lage = hin


## Mächtiger Pfosten aus Bohlen mit bemalten Bändern, daran sind die Taue des Mastes fest
func _pfosten(a: Vector3, b: Vector3, farbe: Color) -> void:
	var hin := f.lage
	var h := b.y - a.y
	_glatt("matt", a + Vector3(0.06, 0, 0.06), b - Vector3(0.06, 0.06, 0.06), RUMPF_TIEF, RUMPF_TIEF)
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * q[0]
		for i in 3:
			var x0 := lerpf(-l + 0.1, l - 0.1, i / 3.0) + 0.006
			var x1 := lerpf(-l + 0.1, l - 0.1, (i + 1) / 3.0) - 0.006
			var ton := RUMPF.lightened(0.1).lerp(DIELE_TIEF, f.z(0.0, 0.5))
			for y: Array in [[0.0, 0.42, farbe], [0.42, 3.35, ton], [3.35, 4.25, farbe], [4.25, 4.8, ton], [4.8, 5.04, GOLD]]:
				var c: Color = y[2]
				c = c.darkened(f.z(0.0, 0.1))
				_block(Vector3(x0, y[0], -0.1), Vector3(x1, y[1] - 0.006, -0.035 + f.z(-0.008, 0.004)), c, c.lightened(0.12), 0.014)
		for x: float in [-1.0, 1.0]:  # Kantenbalken
			_block(Vector3(minf(x * l, x * (l - 0.13)), 0.0, -0.13), Vector3(maxf(x * l, x * (l - 0.13)), 5.05, -0.002 - 0.002 * (s % 2)), RUMPF, RUMPF.lightened(0.18), 0.025)
		for y: float in [1.35, 2.75]:  # Eisenbänder
			_block(Vector3(-l - 0.012, y, -0.08), Vector3(l + 0.012, y + 0.12 - (s % 2) * 0.004, 0.014 - (s % 2) * 0.003), EISEN, EISEN.lightened(0.25), 0.012)
	f.lage = hin
	_block(Vector3(a.x - 0.04, b.y - 0.16, a.z - 0.04), Vector3(b.x + 0.04, b.y, b.z + 0.04), GOLD.darkened(0.12), GOLD.lightened(0.1), 0.04)
	var m := (a + b) * 0.5
	if absf(m.x) > 10.0:  # Rundschild zum Deck hin, wie die Tafel in der Vorlage
		f.lage = hin * Transform3D(Basis(Vector3.BACK, -signf(m.x) * PI * 0.5), Vector3(b.x if m.x > 0.0 else a.x, 2.75, m.z))
		f.dreh("matt", [Vector2(0.56, -0.02), Vector2(0.58, 0.03), Vector2(0.5, 0.055), Vector2(0.17, 0.09), Vector2(0.15, 0.13), Vector2(0.0, 0.16)], 18, [GOLD, GOLD, farbe, GOLD, GOLD])
		for k in 6:
			var w := TAU * k / 6.0
			var r := Vector3(cos(w), 0, sin(w))
			var t := Vector3(-r.z, 0, r.x)
			f.platt("matt", PackedVector3Array([r * 0.2 + Vector3.UP * 0.094 - t * 0.05, r * 0.2 + Vector3.UP * 0.094 + t * 0.05, r * 0.46 + Vector3.UP * 0.066]), Vector3.UP, CREME)
	f.lage = hin


## Geschlossene Brüstung oder Handlauf, je nach Höhe des Kastens
func _gelaender(a: Vector3, b: Vector3) -> void:
	if b.y - a.y > 0.3:
		_bohlen(a + Vector3(0, 0, 0), b - Vector3(0, 0.05, 0), 0 if b.x - a.x > b.z - a.z else 2, 0.28, DIELE_TIEF)
		var lang := 0 if b.x - a.x > b.z - a.z else 2
		var g: float = b[lang] - a[lang]
		var n := roundi(g / 1.7)
		for i in n + 1:  # Pfosten bis zum Handlauf
			var p := Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5)
			p[lang] = lerpf(a[lang] + 0.06, b[lang] - 0.06, float(i) / n)
			_block(p - Vector3(0.05, 0, 0.05), p + Vector3(0.05, 0.98, 0.05), RUMPF, RUMPF.lightened(0.15), 0.014)
	elif absf(b.x - a.x) > 0.7 or b.z - a.z > 0.7:
		_block(a - Vector3(0.02, 0, 0.02), b + Vector3(0.02, 0, 0.02), DIELE.darkened(0.12), DIELE.lightened(0.12), 0.025)


## Ladung in Sackleinen, mit Tauen verschnürt
func _ballen(a: Vector3, b: Vector3) -> void:
	var c := Color("dcb274").lerp(Color("c99557"), f.z(0, 1))
	if wuerfel(4) == 0:
		c = Color("c7b48a")
	var o := Vector3(0.015, 0, 0.015)
	f.stein("matt", a + o, b - o - Vector3(0, 0.02, 0), c, c.lightened(0.22), 0.03, 5, 0.06)
	for u: float in [0.3, 0.7]:
		var x := lerpf(a.x, b.x, u)
		_block(Vector3(x - 0.03, 0.0, a.z), Vector3(x + 0.03, b.y, b.z), SEIL.darkened(0.25), SEIL, 0.02)
	_block(Vector3(a.x, b.y * 0.52, a.z + 0.004), Vector3(b.x, b.y * 0.52 + 0.06, b.z - 0.004), SEIL.darkened(0.25), SEIL, 0.02)


# --- Häuser ---

## Zweistöckiges Deckshaus: unten Bretter mit Türen, oben bemalt mit Fenstern, Goldleiste und großem Zeichen
func _deckshaus(a: Vector3, b: Vector3, farbe: Color) -> void:
	var hin := f.lage
	var stock := 2.59
	var h := b.y
	_glatt("matt", a + Vector3(0.12, 0, 0.12), b - Vector3(0.12, 0.12, 0.12), RUMPF_TIEF.darkened(0.3), RUMPF_TIEF.darkened(0.3))
	_dielen_auf(a.x + 0.16, b.x - 0.16, a.z + 0.16, b.z - 0.16, h - 0.05, 0)
	_glatt("matt", a + Vector3(0.14, h - 0.2, 0.14), b - Vector3(0.14, 0.09, 0.14), RUMPF_TIEF, RUMPF_TIEF)
	for s in 4:
		f.lage = hin
		_brettwand(a, Vector3(b.x, stock, b.z), s, CREME.lerp(DIELE_TIEF, 0.3), 0.34)
		_brettwand(Vector3(a.x, stock, a.z), Vector3(b.x, h - 0.02, b.z), s, farbe, 0.34)
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * q[0]
		for y: Array in [[0.0, 0.2, RUMPF], [stock - 0.16, stock + 0.1, RUMPF], [h - 0.5, h - 0.3, GOLD], [h - 0.2, h, RUMPF]]:
			_block(Vector3(-l + 0.08, y[0], -0.13), Vector3(l - 0.08, y[1] - 0.012 * (s % 2), -0.014 - 0.012 * (s % 2)), y[2], (y[2] as Color).lightened(0.15), 0.022)
		var lk := l - 0.012 * (s % 2)
		for x: float in [-1.0, 1.0]:
			_block(Vector3(minf(x * lk, x * (l - 0.2)), 0.0, -0.16), Vector3(maxf(x * lk, x * (l - 0.2)), h - 0.006 - 0.012 * (s % 2), -0.012 * (s % 2)), RUMPF, RUMPF.lightened(0.18), 0.03)
		f.lage = hin * (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.03))
		if s % 2 == 0:
			_sonne_zeichen(Vector3(0, 3.85, 0.0), 0.62, CREME)
			for x: float in [-1.0, 1.0]:
				_maeander(x * 1.05, x * (l - 0.32), 3.85, CREME)
				_tuer(x * 1.9, 1.05, 2.05, farbe)
			_luke(0.0, 1.45)
		else:
			for x: float in [-1.25, 1.25]:
				_luke(x, 3.85)
			_tuer(0.0, 1.15, 2.1, farbe)
	f.lage = hin


## Aufgemalte Sonne
func _sonne_zeichen(o: Vector3, r: float, c: Color) -> void:
	for k in 16:
		var w0 := TAU * k / 16.0
		var w1 := TAU * (k + 1) / 16.0
		f.platt("matt", PackedVector3Array([o + Vector3(0, 0, 0.006), o + Vector3(cos(w0), sin(w0), 0.006 / r) * r * 0.55, o + Vector3(cos(w1), sin(w1), 0.006 / r) * r * 0.55]), Vector3.BACK, c)
	for k in 12:
		var w := TAU * k / 12.0
		var d := Vector3(cos(w), sin(w), 0)
		var t := Vector3(-d.y, d.x, 0)
		var z := Vector3(0, 0, 0.006)
		f.platt("matt", PackedVector3Array([o + d * r * 0.64 - t * r * 0.13 + z, o + d * r * 0.64 + t * r * 0.13 + z, o + d * r * (1.12 if k % 2 == 0 else 0.92) + z]), Vector3.BACK, c)


## Aufgemalter Mäander von x0 nach x1
func _maeander(x0: float, x1: float, y: float, c: Color) -> void:
	var n := maxi(1, roundi(absf(x1 - x0) / 0.62))
	var weit := (x1 - x0) / n
	var g := 0.4
	for i in n:
		var p := [Vector2(0, 0), Vector2(0, 1), Vector2(0.76, 1), Vector2(0.76, 0.3), Vector2(0.38, 0.3), Vector2(0.38, 0.64)]
		if i < n - 1:
			p.push_front(Vector2(1, 0))
		for k in p.size() - 1:
			var u := Vector3(x0 + weit * (i + 0.1 + p[k].x), y + (p[k].y - 0.5) * g, 0.004)
			var o := Vector3(x0 + weit * (i + 0.1 + p[k + 1].x), y + (p[k + 1].y - 0.5) * g, 0.004)
			var d := (o - u).normalized() * 0.034
			f.balken("matt", u - d, o + d, 0.068, 0.012 + 0.002 * (k % 2), c, Vector3.BACK, 0.003)


## Geschlossene Tür aus Bohlen mit Rahmen, flach an der Wand
func _tuer(x: float, breit: float, hoch: float, farbe: Color) -> void:
	for i in 4:
		var c := farbe.darkened(f.z(0.05, 0.2))
		_block(Vector3(x - breit * 0.5 + breit * i / 4.0 + 0.004, 0.18, -0.03), Vector3(x - breit * 0.5 + breit * (i + 1) / 4.0 - 0.004, hoch, 0.022), c, c.lightened(0.1), 0.01)
	for s: float in [-1.0, 1.0]:
		_block(Vector3(x + s * (breit * 0.5 + 0.06) - 0.06, 0.19, -0.03), Vector3(x + s * (breit * 0.5 + 0.06) + 0.06, hoch + 0.12, 0.028), RUMPF, RUMPF.lightened(0.15), 0.014)
	_block(Vector3(x - breit * 0.5, hoch, -0.03), Vector3(x + breit * 0.5, hoch + 0.115, 0.026), RUMPF, RUMPF.lightened(0.15), 0.014)
	for y: float in [0.5, hoch - 0.4]:
		_block(Vector3(x - breit * 0.46, y, 0.0), Vector3(x + breit * 0.46, y + 0.08, 0.03), EISEN, EISEN.lightened(0.25), 0.008)


## Runde Luke mit goldenem Ring
func _luke(x: float, y: float) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, 0))
	f.dreh("matt", [Vector2(0.4, -0.03), Vector2(0.4, 0.022), Vector2(0.29, 0.028), Vector2(0.27, 0.0)], 18, [GOLD, GOLD, GOLD.darkened(0.3)])
	f.dreh("matt", [Vector2(0.28, 0.006), Vector2(0.0, 0.006)], 18, [Color("2c3658")])
	f.lage = alt


## Dünne Wand des schrägen Hauses, von beiden Seiten zu sehen
func _hauswand(a: Vector3, b: Vector3) -> void:
	var fluegel := b.x - a.x < 2.0
	_bohlen(a + Vector3(0.0, 0.002, 0.015), b - Vector3(0.0, 0.0, 0.015), 1, 0.3, ROT_S.lerp(DIELE_TIEF, 0.25) if fluegel else CREME)
	for y: float in ([0.25, 1.75] if fluegel else [0.0, 0.95, 2.36]):
		var c := RUMPF if y != 0.95 else GOLD
		_block(Vector3(a.x + 0.01, a.y + y, a.z - 0.02), Vector3(b.x - 0.01, a.y + y + 0.15, b.z + 0.02), c, c.lightened(0.15), 0.015)
	if not fluegel:
		for x: float in [a.x, -0.07, b.x - 0.14]:
			_block(Vector3(x, a.y + 0.004, a.z - 0.03), Vector3(x + 0.14, b.y, b.z + 0.03), RUMPF, RUMPF.lightened(0.15), 0.016)


func _hausdach(a: Vector3, b: Vector3) -> void:
	_decke(a, b)
	_bohlen(a + Vector3(0, 0.03, 0), b, 2, 0.34, CREME.lerp(DIELE, 0.4))
	for k in 5:
		var x := lerpf(a.x + 0.1, b.x - 0.1, k / 4.0)
		_block(Vector3(x - 0.06, a.y - 0.05, a.z + 0.05), Vector3(x + 0.06, a.y + 0.035, b.z - 0.05), RUMPF, RUMPF.lightened(0.1), 0.015)


## Dach über dem Heck: Balken unten, Dielen oben, vorn eine bemalte Blende
func _heckdach(a: Vector3, b: Vector3) -> void:
	_decke(a, b)
	_glatt("matt", a + Vector3(0, 0.04, 0), b - Vector3(0.05, 0.04, 0), RUMPF, RUMPF)
	_dielen_auf(a.x, b.x - 0.115, a.z, b.z, b.y, 2)
	for k in 14:
		var z := lerpf(a.z + 0.3, b.z - 0.3, k / 13.0)
		_block(Vector3(a.x, a.y - 0.08, z - 0.09), Vector3(b.x - 0.04, a.y + 0.05, z + 0.09), RUMPF, RUMPF.lightened(0.1), 0.02)
	var hin := f.lage
	f.lage = hin * _seite(a, b, 1)[0]
	_block(Vector3(-12.98, -0.06, -0.1), Vector3(12.98, 0.262, 0.03), BLAU_S, BLAU_S.lightened(0.12), 0.025)
	_block(Vector3(-12.96, 0.05, -0.05), Vector3(12.96, 0.12, 0.044), GOLD, GOLD.lightened(0.15), 0.01)
	f.lage = hin


## Kajüte auf dem Heckdach, blau gedeckt
func _kajuete(a: Vector3, b: Vector3) -> void:
	var hin := f.lage
	var wand := 1.65
	var h := Vector3(b.x, a.y + wand, b.z)
	_glatt("matt", a + Vector3(0.1, 0, 0.1), h - Vector3(0.1, 0, 0.1), RUMPF_TIEF, RUMPF_TIEF)
	for s in 3:
		_brettwand(a, h, s, CREME, 0.32)
		f.lage = hin * (_seite(a, b, s)[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.03))
		if s == 1:
			_tuer(0.0, 0.95, 1.5, BLAU_S)
			for x: float in [-2.1, 2.1]:
				_luke(x, 0.95)
		f.lage = hin
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, 0, 0))
	f.dach(b.x - a.x + 0.5, b.z - a.z + 0.5, h.y, 0.95, DACH, DACH_TIEF, RUMPF)
	f.lage = hin


# --- Mast und Segel ---

func _mast(a: Vector3, b: Vector3) -> void:
	var m := Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5)
	var hell := DIELE_TIEF.lerp(RUMPF, 0.3)
	f.rohr("matt", [m + Vector3(0, a.y - 0.1, 0), m + Vector3(0, 8, 0), m + Vector3(0, b.y, 0)], [0.36, 0.32, 0.2], 14, hell, hell.lightened(0.1))
	for y: float in [2.3, 3.6, 4.95, 6.6, 8.4]:
		f.lage = Transform3D(Basis.IDENTITY, m + Vector3(0, y, 0))
		f.dreh("matt", [Vector2(0.3, 0), Vector2(0.385, 0), Vector2(0.385, 0.14), Vector2(0.3, 0.14)], 14, [EISEN.lightened(0.05)])
	f.lage = Transform3D(Basis.IDENTITY, m + Vector3(0, b.y, 0))
	f.dreh("matt", [Vector2(0.2, -0.2), Vector2(0.34, -0.1), Vector2(0.34, 0.06), Vector2(0.12, 0.14), Vector2(0.24, 0.34), Vector2(0.0, 0.75)], 12, [GOLD, GOLD, GOLD, GOLD.lightened(0.1), GOLD])
	f.lage = Transform3D.IDENTITY
	var rah := m + Vector3(0.5, 14.75, 0)
	f.rohr("matt", [rah + Vector3(0, 0.3, -10.2), rah + Vector3(0, 0, -5), rah, rah + Vector3(0, 0, 5), rah + Vector3(0, 0.3, 10.2)], [0.08, 0.16, 0.2, 0.16, 0.08], 8, hell, hell)
	_segel(rah)
	# Taue: von der Mastspitze zu den Pfosten, von der Rah nach hinten
	var spitze := m + Vector3(0, b.y - 0.35, 0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for q: Array in [[7.1, 6.2, 0.4], [7.1, 6.2, -0.4], [18.6, 8.6, 0.0]]:
				f.rohr("matt", [spitze, Vector3(sx * q[0] + q[2], 5.2, sz * q[1])], [0.035, 0.035], 4, SEIL.darkened(0.2), SEIL)
	for k in range(1, 8):  # Strickleiter zwischen den doppelten Tauen
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var t := k / 9.0
				var u := Vector3(sx * 7.1, 5.2, sz * 6.2).lerp(spitze, t)
				f.rohr("matt", [u - Vector3(0.4 * (1.0 - t), 0, 0), u + Vector3(0.4 * (1.0 - t), 0, 0)], [0.022, 0.022], 3, SEIL.darkened(0.2), SEIL)
	var w := m + Vector3(0, b.y + 0.55, 0)  # Wimpel weht nach vorn
	for s: float in [-1.0, 1.0]:
		var alt := [w, w - Vector3(0, 0.8, 0)]
		for k in 6:
			var t := (k + 1) / 6.0
			var o := w + Vector3(3.4 * t, -0.35 * t + 0.12 * sin(t * 7.0), 0.3 * sin(t * 6.0))
			var neu := [o, o - Vector3(0, 0.8 * (1.0 - t * 0.85), 0)]
			f.platt("matt", PackedVector3Array([alt[0], alt[1], neu[1], neu[0]]), Vector3(0, 0, s), GOLD if k % 2 else CREME)
			alt = neu


## Großes Rahsegel mit aufgemalter Sonne, die der Wölbung folgt
func _segel(rah: Vector3) -> void:
	var nu := 48
	var nv := 16
	var ort := func(u: float, t: float, vor := 0.0) -> Vector3:
		return rah + Vector3(0.1 + vor + bauch(t, u) + 0.05 * sin(u * 26.0) * t, -0.12 - 6.2 * t + 0.45 * t * (1.0 - u * u), u * 9.0 * (1.0 - 0.07 * sin(t * PI)))
	for seite: float in [0.0, -0.03]:
		for i in nu:
			for k in nv:
				var c := SEGEL if (i / 6) % 2 == 0 else SEGEL.darkened(0.1)
				if k == 0 or k == nv - 1 or i < 2 or i >= nu - 2:
					c = CREME
				var u0 := 2.0 * i / nu - 1.0
				var u1 := 2.0 * (i + 1) / nu - 1.0
				var t0 := float(k) / nv
				var t1 := float(k + 1) / nv
				var q := [ort.call(u0, t0, seite), ort.call(u1, t0, seite), ort.call(u1, t1, seite), ort.call(u0, t1, seite)]
				var n: Vector3 = ((q[2] - q[0]) as Vector3).cross(q[3] - q[1]).normalized() * (1.0 if seite == 0.0 else -1.0)
				if n.x * (1.0 if seite == 0.0 else -1.0) < 0.0:
					n = -n
				f.platt("matt", PackedVector3Array(q), n, c if seite == 0.0 else c.lightened(0.06))
		var vor := 0.035 if seite == 0.0 else -0.065
		var pol := func(r: float, w: float) -> Vector3: return ort.call(cos(w) * r / 9.0, 0.5 - sin(w) * r / 6.2, vor)
		var nn := Vector3.RIGHT if seite == 0.0 else Vector3.LEFT
		var gold := GOLD.lightened(0.12)
		for k in 48:
			var w0 := TAU * k / 48.0
			var w1 := TAU * (k + 1) / 48.0
			for r: Array in [[0.0, 0.45], [0.45, 0.9], [0.9, 1.3], [1.45, 1.6]]:
				f.platt("matt", PackedVector3Array([pol.call(r[0], w0), pol.call(r[1], w0), pol.call(r[1], w1), pol.call(r[0], w1)]), nn, gold)
		for k in 16:
			var w := TAU * k / 16.0
			var lang := 2.75 if k % 2 == 0 else 2.3
			for j in 4:
				var r0 := lerpf(1.75, lang, j / 4.0)
				var r1 := lerpf(1.75, lang, (j + 1) / 4.0)
				var b0 := 0.24 * (1.0 - j / 4.0) / r0
				var b1 := 0.24 * (1.0 - (j + 1) / 4.0) / r1
				f.platt("matt", PackedVector3Array([pol.call(r0, w - b0), pol.call(r0, w + b0), pol.call(r1, w + b1), pol.call(r1, w - b1)]), nn, gold)
	for s: float in [-1.0, 1.0]:  # Schoten
		f.rohr("matt", [rah + Vector3(0.3, -6.3, s * 8.9), Vector3(-10.0, 1.5, s * 13.72)], [0.035, 0.035], 4, SEIL.darkened(0.2), SEIL)


# --- Rumpf und Umgebung ---

func _umgebung() -> void:
	f.lage = Transform3D.IDENTITY
	_hauptdeck()
	_treppenwangen()
	_bordwand()
	_heckwand()
	_rumpf()
	_vorschiff()
	_heckzier()
	_deko()
	_ferne()


func _hauptdeck() -> void:
	for q: Array in [[-19.2, -13.1, 13.1, -11.6, -13.1, 13.1], [-11.6, -13.1, 13.1, -6.35, -15.1, 15.1], [-6.35, -15.1, 15.1, 6.35, -15.1, 15.1], [6.35, -15.1, 15.1, 11.6, -13.1, 13.1], [11.6, -13.1, 13.1, 19.2, -13.1, 13.1]]:
		f.platt("matt", PackedVector3Array([Vector3(q[0], -0.03, q[1]), Vector3(q[3], -0.03, q[4]), Vector3(q[3], -0.03, q[5]), Vector3(q[0], -0.03, q[2])]), Vector3.UP, RUMPF_TIEF)
	_dielen_auf(-19.0, 19.0, -15.05, 15.05, 0.0, 0, func(m: Vector2, l: float) -> bool:
		return not ((absf(m.x) + l < 8.7 and absf(m.y) < 5.4) or (absf(m.y) < 2.1 and absf(m.x) - l > 8.8 and absf(m.x) + l < 15.2)),
		func(z: float) -> float: return 19.0 if z < 13.1 else 6.35 + maxf(0.0, 15.08 - z) * 2.625)


## Seiten der Treppen und der Laufplanken
func _treppenwangen() -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for z: float in [2.36, 5.49]:
				var u := Vector3(sx * 12.0, 0.1, sz * z)
				var o := Vector3(sx * 8.8, MITTE - 0.0, sz * z)
				f.balken("matt", u - Vector3(0, 0.12, 0), o - Vector3(0, 0.1, 0), 0.09, 0.3, RUMPF, Vector3.UP, 0.02)
				for k in 4:  # Pfosten und Handlauf
					var p := u.lerp(o, (k + 0.06) / 3.12)
					_block(p - Vector3(0.05, 0.1, 0.04), p + Vector3(0.05, 0.98, 0.04), RUMPF, RUMPF.lightened(0.15), 0.014)
				f.balken("matt", u + Vector3(sx * 0.1, 0.94, 0), o + Vector3(0, 1.0, 0), 0.11, 0.09, DIELE.darkened(0.12), Vector3.UP, 0.025)
			var aussen := PackedVector3Array([Vector3(sx * 11.95, 0, sz * 5.46), Vector3(sx * 8.74, 0, sz * 5.46), Vector3(sx * 8.74, 2.0, sz * 5.46)])
			f.platt("matt", aussen, Vector3(0, 0, sz), DIELE_TIEF.darkened(0.25))
			for k in 8:  # Bretter unter der Treppe
				var x := lerpf(11.7, 8.95, k / 7.0)
				var h := 2.0 * (12.0 - x) / 3.26 - 0.1
				if h > 0.12:
					_block(Vector3(sx * x - 0.16, 0.0, minf(sz * 5.44, sz * 5.48)), Vector3(sx * x + 0.16, h, maxf(sz * 5.44, sz * 5.48)), DIELE_TIEF.darkened(f.z(0, 0.15)), DIELE_TIEF, 0.01)
			# Laufplanke: Wange zur Mitte hin
			var a := Vector3(sx * 12.85, 0.0, sz * 9.24)
			var b := Vector3(sx * 19.1, HECK, sz * 9.24)
			f.balken("matt", a - Vector3(0, 0.08, 0), b - Vector3(0, 0.14, 0), 0.06, 0.26, _seitenfarbe(sx).darkened(0.1), Vector3.UP, 0.015)
			f.platt("matt", PackedVector3Array([a, Vector3(b.x, 0, b.z), b]), Vector3(0, 0, -sz), DIELE_TIEF.darkened(0.2))


## Innenseite der Bordwand: stehende Bretter, Spanten, breite Kappe. Folgt derselben Linie wie die Grenze der Karte.
func _bordwand() -> void:
	for sz: float in [-1.0, 1.0]:
		var linie := [Vector2(-24.4, 13.0), Vector2(-19.1, 13.0), Vector2(-11.6, 13.0), Vector2(-6.35, 15.0), Vector2(6.35, 15.0), Vector2(11.6, 13.0), Vector2(24.4, 13.0)]
		for i in linie.size() - 1:
			_wandstueck(Vector3(linie[i].x, 0, sz * linie[i].y), Vector3(linie[i + 1].x, 0, sz * linie[i + 1].y), Vector3(0, 0, -sz), i == 0)
	_wandstueck(Vector3(24.4, 0, 13.0), Vector3(24.4, 0, -13.0), Vector3.LEFT, false)


func _wandstueck(a: Vector3, b: Vector3, innen: Vector3, hoch: bool) -> void:
	var d := (b - a).normalized()
	var n := Vector3.UP.cross(d).normalized()
	if n.dot(innen) < 0.0:
		n = -n
	f.lage = Transform3D(Basis(d, Vector3.UP, n) if d.cross(Vector3.UP).dot(n) > 0.0 else Basis(-d, Vector3.UP, n), a)
	var vor := 1.0 if d.cross(Vector3.UP).dot(n) > 0.0 else -1.0
	var l := a.distance_to(b)
	var oben := func(x: float) -> float: return 4.4 if hoch else rand((a + d * x).x) - 0.12
	var zahl := roundi(l / 0.4)
	for i in zahl:
		var x0 := l * i / zahl
		var x1 := l * (i + 1) / zahl
		var p := a + d * (x0 + x1) * 0.5
		var fuss := HECK - 0.1 if absf(p.x) > 19.1 else -0.1
		var h: float = minf(oben.call(x0), oben.call(x1))
		var ton := DIELE_TIEF.lerp(RUMPF, 0.35).darkened(f.z(0.0, 0.14))
		_block(Vector3(minf(vor * x0, vor * x1) + 0.006, fuss, -0.12), Vector3(maxf(vor * x0, vor * x1) - 0.006, h + 0.03, -f.z(0.004, 0.02)), ton, ton.lightened(0.1), 0.014)
		var dunkel := PackedVector3Array([Vector3(vor * x0, fuss, -0.1), Vector3(vor * x1, fuss, -0.1), Vector3(vor * x1, h, -0.1), Vector3(vor * x0, h, -0.1)])
		f.platt("matt", dunkel, Vector3.BACK, RUMPF_TIEF.darkened(0.3))
		if i % 5 == 0:  # Spant
			_block(Vector3(vor * x0 - 0.08, fuss, -0.08), Vector3(vor * x0 + 0.08, h + 0.02, 0.03), RUMPF, RUMPF.lightened(0.15), 0.02)
	if hoch:
		f.lage = Transform3D.IDENTITY
		return
	var farbe := GOLD if absf((a.x + b.x) * 0.5) < 13.0 else _seitenfarbe(a.x + b.x)
	var teile := maxi(1, roundi(l / 1.6))
	for i in teile:
		var x0 := l * i / teile
		var x1 := l * (i + 1) / teile
		var u := Vector3(vor * x0, oben.call(x0) + 0.06, -0.15)
		var o := Vector3(vor * x1, oben.call(x1) + 0.06, -0.15)
		f.balken("matt", u - (o - u).normalized() * 0.01, o + (o - u).normalized() * 0.01, 0.42, 0.13, RUMPF.lightened(0.08), Vector3.UP, 0.03)
		f.balken("matt", u + Vector3(0, -0.28, 0.17), o + Vector3(0, -0.28, 0.17), 0.05, 0.2, farbe.darkened(f.z(0, 0.05)), Vector3.UP, 0.012)
	f.lage = Transform3D.IDENTITY


## Rückwand unter dem Heckdach, Farbe und Türen wie bei einem Haus
func _heckwand() -> void:
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-24.4, HECK, 0))
	_glatt("matt", Vector3(-13.0, -0.05, -0.2), Vector3(13.0, 3.1, -0.08), RUMPF_TIEF.darkened(0.3), RUMPF_TIEF.darkened(0.3))
	var n := 74
	for i in n:
		var ton := CREME.lerp(DIELE_TIEF, 0.35).darkened(f.z(0.0, 0.12))
		_block(Vector3(lerpf(-13, 13, float(i) / n) + 0.006, -0.05, -0.1), Vector3(lerpf(-13, 13, float(i + 1) / n) - 0.006, 3.1, -f.z(0.0, 0.015)), ton, ton.lightened(0.1), 0.014)
	for y: Array in [[-0.02, 0.22, RUMPF], [0.98, 1.14, BLAU_S], [2.78, 3.0, BLAU_S]]:
		_block(Vector3(-13, y[0], -0.05), Vector3(13, y[1], 0.025), y[2], (y[2] as Color).lightened(0.14), 0.016)
	for k in 7:
		var x := -12.0 + k * 4.0
		_block(Vector3(x - 0.11, 0, -0.05), Vector3(x + 0.11, 3.05, 0.04), RUMPF, RUMPF.lightened(0.15), 0.02)
	for k in 6:
		var x := -10.0 + k * 4.0
		if k in [1, 4]:
			_tuer(x, 1.2, 2.15, BLAU_S)
		else:
			f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-24.4, HECK, 0)) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 1.95, 0))
			var c: Color = [ROT_S, BLAU_S, GOLD, ROT_S, GOLD, BLAU_S][k]
			f.dreh("matt", [Vector2(0.58, 0.0), Vector2(0.6, 0.04), Vector2(0.52, 0.06), Vector2(0.18, 0.09), Vector2(0.16, 0.13), Vector2(0.0, 0.15)], 18, [CREME, CREME, c, CREME, CREME])
			f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-24.4, HECK, 0))
	f.lage = Transform3D.IDENTITY


## Außenseite: Plankengänge vom Rand bis unter die Wasserlinie
func _rumpf() -> void:
	var reihen := 8
	var pkt := func(i: int, k: int, s: float) -> Vector3:
		var q: Array = UMRISS[i]
		var v := float(k) / reihen  # 0 oben, 1 unten
		var eng := 1.0 - 0.2 * v * v
		var h: float = rand(q[0]) if q[0] > -24.6 or q[0] < -24.8 else 2.55
		return Vector3(q[0] * (1.0 - 0.13 * v * v), lerpf(h, SEE - 0.8, v), s * q[1] * eng)
	var toene := [_seitenfarbe(-1.0), CREME, RUMPF.lightened(0.12), RUMPF, RUMPF, RUMPF_TIEF.lightened(0.05), RUMPF_TIEF, RUMPF_TIEF]
	for s: float in [-1.0, 1.0]:
		for i in UMRISS.size() - 1:
			for k in reihen:
				var q := [pkt.call(i, k, s), pkt.call(i + 1, k, s), pkt.call(i + 1, k + 1, s), pkt.call(i, k + 1, s)]
				var nn: Vector3 = ((q[2] - q[0]) as Vector3).cross(q[3] - q[1]).normalized()
				if nn.dot(((q[0] + q[2]) * 0.5) * Vector3(0.2, 0, 1)) < 0.0:
					nn = -nn
				var c: Color = toene[k]
				if k == 0:
					c = _seitenfarbe(q[0].x + q[1].x) if absf(q[0].x + q[1].x) > 14.0 else GOLD
				f.platt("matt", PackedVector3Array(q), nn, c.darkened(f.z(0.0, 0.05)))
				if k < 4 and maxf(absf(q[0].x), absf(q[1].x)) > 25.0:  # hinter den Enden sieht man auch die Innenseite
					f.platt("matt", PackedVector3Array(q.map(func(p: Vector3) -> Vector3: return p - nn * 0.12)), -nn, DIELE_TIEF)
				if k in [1, 2, 5]:
					f.balken("matt", q[0], q[1], 0.16, 0.18, RUMPF_TIEF.lightened(0.1))
			var q0: Vector3 = pkt.call(i, 0, s)
			var q1: Vector3 = pkt.call(i + 1, 0, s)
			if maxf(absf(q0.x), absf(q1.x)) > 25.0:
				f.balken("matt", q0, q1, 0.34, 0.16, RUMPF.lightened(0.1), Vector3.UP, 0.03)
	for s: float in [-1.0, 1.0]:  # Auge am Bug
		var o: Vector3 = pkt.call(9, 2, s).lerp(pkt.call(10, 2, s), 0.45)
		var n := Vector3(4.7, 1.2, s * 4.4).normalized()
		f.lage = Transform3D(Basis(Quaternion(Vector3.UP, n)), o + n * 0.12)
		f.dreh("matt", [Vector2(0.85, 0.0), Vector2(0.85, 0.05), Vector2(0.0, 0.08)], 18, [CREME, CREME])
		f.dreh("matt", [Vector2(0.48, 0.05), Vector2(0.45, 0.1), Vector2(0.0, 0.12)], 16, [BLAU_S, BLAU_S])
		f.dreh("matt", [Vector2(0.22, 0.1), Vector2(0.2, 0.14), Vector2(0.0, 0.15)], 12, [EISEN, EISEN])
	f.lage = Transform3D.IDENTITY


## Deck vor der Bugwand, Vordersteven und Ladung. Hier kommt niemand hin.
func _vorschiff() -> void:
	var y := 2.0
	_enddeck(24.5, 36.8, y)
	var g := GOLD
	f.rohr("matt", [Vector3(36.4, 1.0, 0), Vector3(37.7, 4.2, 0), Vector3(38.4, 6.4, 0), Vector3(38.2, 8.2, 0), Vector3(37.2, 9.2, 0), Vector3(36.0, 9.0, 0), Vector3(35.6, 8.1, 0), Vector3(36.2, 7.5, 0)], [0.6, 0.5, 0.42, 0.36, 0.3, 0.24, 0.18, 0.1], 10, ROT_S, g)
	for q: Array in [[Vector3(25.6, y, 3.4), Vector3(27.4, y + 1.7, 5.2)], [Vector3(25.7, y, 5.4), Vector3(26.9, y + 1.1, 6.6)], [Vector3(25.5, y, -6.8), Vector3(27.5, y + 1.5, -4.8)]]:
		_holzkiste(q[0], q[1])
	for q: Array in [[Vector3(27.9, y, -1.2), 1.0], [Vector3(29.0, y, 3.6), 1.1], [Vector3(29.0, y, -4.9), 0.9]]:
		f.lage = Transform3D(Basis.IDENTITY, q[0])
		for k in 5:  # aufgeschossenes Tau
			var r: float = q[1] * (0.75 - 0.03 * k)
			f.dreh("matt", [Vector2(r - 0.13, 0.13 * k), Vector2(r, 0.13 * k + 0.02), Vector2(r, 0.13 * k + 0.11), Vector2(r - 0.13, 0.13 * k + 0.13)], 16, [SEIL.darkened(0.12), SEIL.darkened(0.06), SEIL])
	f.lage = Transform3D.IDENTITY


## Dielen quer über das spitze Ende von x0 nach x1
func _enddeck(x0: float, x1: float, y: float) -> void:
	var halb := func(ort: float) -> float:  # so breit ist der Rumpf auf dieser Höhe
		var h := rand(ort)
		var v := (h - y) / (h - SEE + 0.8)
		var x := ort / (1.0 - 0.13 * v * v)
		for i in UMRISS.size() - 1:
			if x >= UMRISS[i][0] and x <= UMRISS[i + 1][0]:
				return lerpf(UMRISS[i][1], UMRISS[i + 1][1], (x - UMRISS[i][0]) / (UMRISS[i + 1][0] - UMRISS[i][0])) * (1.0 - 0.2 * v * v) - 0.05
		return 0.0
	var n := roundi((x1 - x0) / 0.36)
	for k in n:
		var a := lerpf(x0, x1, float(k) / n)
		var b := lerpf(x0, x1, float(k + 1) / n)
		var ha: float = halb.call(a)
		var hb: float = halb.call(b)
		var c := DIELE.lerp(DIELE_TIEF, f.z(0.1, 0.7))
		f.platt("matt", PackedVector3Array([Vector3(a, y - 0.03, -ha), Vector3(b, y - 0.03, -hb), Vector3(b, y - 0.03, hb), Vector3(a, y - 0.03, ha)]), Vector3.UP, RUMPF_TIEF)
		f.platt("matt", PackedVector3Array([Vector3(a + 0.01, y, -ha), Vector3(b - 0.01, y, -hb), Vector3(b - 0.01, y, hb), Vector3(a + 0.01, y, ha)]), Vector3.UP, c)


## Hinter dem Heck: Schwanenhals und zwei Steuerruder
func _heckzier() -> void:
	_enddeck(-32.9, -24.7, 3.0)
	f.platt("matt", PackedVector3Array([Vector3(-24.72, 2.9, -13.3), Vector3(-24.72, 2.9, 13.3), Vector3(-24.72, 4.6, 13.3), Vector3(-24.72, 4.6, -13.3)]), Vector3.LEFT, RUMPF)
	f.rohr("matt", [Vector3(-32.0, 0.6, 0), Vector3(-33.6, 4.6, 0), Vector3(-33.9, 8.0, 0), Vector3(-32.8, 10.8, 0), Vector3(-30.8, 12.0, 0), Vector3(-29.0, 11.6, 0), Vector3(-28.3, 10.5, 0), Vector3(-28.0, 9.7, 0)], [0.7, 0.6, 0.5, 0.4, 0.32, 0.3, 0.36, 0.05], 10, BLAU_S, GOLD)
	for s: float in [-1.0, 1.0]:
		var o := Vector3(-26.4, 5.2, s * 12.6)
		var u := Vector3(-28.6, SEE - 0.8, s * 14.4)
		f.rohr("matt", [o, u], [0.14, 0.17], 7, DIELE_TIEF, DIELE_TIEF)
		f.balken("matt", o.lerp(u, 0.58), u, 1.1, 0.14, RUMPF, Vector3(0, 0, s), 0.04)
	for s: float in [-1.0, 1.0]:  # Seitenwand des Hecks von außen
		f.platt("matt", PackedVector3Array([Vector3(-24.7, 2.4, s * 13.3), Vector3(-19.1, 2.4, s * 13.3), Vector3(-19.1, 4.6, s * 13.3), Vector3(-24.7, 4.6, s * 13.3)]), Vector3(0, 0, s), RUMPF.lightened(0.1))
		f.balken("matt", Vector3(-24.75, 4.5, s * 13.2), Vector3(-19.0, 4.5, s * 13.2), 0.3, 0.2, BLAU_S)
		f.platt("matt", PackedVector3Array([Vector3(-19.1, 2.3, s * 13.0), Vector3(-19.1, 2.3, s * 13.3), Vector3(-19.1, 4.6, s * 13.3), Vector3(-19.1, 4.6, s * 13.0)]), Vector3.RIGHT, RUMPF)


## Alles hängt an Wänden, über den Köpfen oder liegt außerhalb. Nichts ist im Weg.
func _deko() -> void:
	# Ranken vom Heckdach und an den Deckshäusern
	for q: Array in [[Vector3(-19.26, 4.62, 11.4), 0.0, 2.6, EFEU], [Vector3(-19.26, 4.62, -11.2), 0.0, 2.2, ROT], [Vector3(-19.26, 4.62, 1.2), 0.0, 1.9, EFEU]]:
		f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), q[0])
		var l: float = q[2]
		_ranke([Vector3(-l * 0.5, 0, 0), Vector3(0, -0.1, 0), Vector3(l * 0.5, 0, 0)], 0.17, q[3], 7.0, false)
	for q: Array in [[Vector3(-15.3, 0, -2.3), Vector3(-8.74, 5.18, 2.3), 2, 2.2, ROT], [Vector3(-15.3, 0, -2.3), Vector3(-8.74, 5.18, 2.3), 0, -2.3, EFEU], [Vector3(8.74, 0, -2.3), Vector3(15.3, 5.18, 2.3), 0, 2.3, EFEU], [Vector3(8.74, 0, -2.3), Vector3(15.3, 5.18, 2.3), 2, -2.2, WEISS]]:
		f.lage = _seite(q[0], q[1], q[2])[0]
		var x: float = q[3]
		_ranke([Vector3(x - 0.7, 5.1, 0), Vector3(x, 5.05, 0), Vector3(x + 0.1, 4.4, 0), Vector3(x - 0.05, 3.5, 0)], 0.17, q[4], 8.0, false)
	# Netze und Tauringe an der Bordwand
	for q: Array in [[Vector3(-3.6, 1.2, -15.0), 0.0], [Vector3(3.4, 1.2, 15.0), PI]]:
		f.lage = Transform3D(Basis(Vector3.UP, q[1]), q[0])
		_netz(3.0, 1.0)
	for q: Array in [[Vector3(4.6, 0.75, -14.98), 0.0], [Vector3(-4.6, 0.75, 14.98), PI], [Vector3(24.38, 2.0, 6.0), -PI * 0.5], [Vector3(24.38, 2.0, -6.0), -PI * 0.5]]:
		f.lage = Transform3D(Basis(Vector3.UP, q[1]), q[0])
		_tauring(0.3)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[7.1, 5.2, 6.2, 0.6], [-18.6, 5.2, -8.6, 2.4], [18.6, 5.2, 4.05, 3.6], [-0.58, 14.9, -7.0, 1.2]]:
		_moewe(Vector3(q[0], q[1], q[2]), q[3])


func _ferne() -> void:
	for q: Array in [[-46, -66, 0.3, 17.0], [58, -84, 2.6, 16.0], [78, 46, 0.9, 17.0], [-70, 58, 0.2, 15.0], [8, 104, 2.9, 18.0]]:
		_schiff(fern, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], SEE, q[1])), q[3], [BLAU, ROT_BRETT, OCKER][int(q[3]) % 3], [ROT_BRETT, BLAU][int(q[3]) % 2], 1.0)
	_leuchtturm(Vector3(62, SEE, -128))
	for q: Array in [[-120, -170, 40, 22], [-40, -230, 60, 34], [150, -190, 60, 38], [210, -40, 44, 26], [180, 120, 52, 30], [20, 240, 70, 36], [-160, 130, 56, 32], [-220, -20, 48, 28]]:
		fern.lage = Transform3D(Basis(Vector3.UP, q[0]), Vector3(q[0], SEE - 4.0, q[1]))
		fern.stein("matt", Vector3(-q[2], 0, -q[2] * 0.6), Vector3(q[2], q[3], q[2] * 0.6), Color("c0a08a"), Color("a3ad62"), 0.42, 20, 0.4)
		fern.stein("matt", Vector3(-q[2] * 0.6, 0, -q[2] * 0.5), Vector3(q[2] * 0.3, q[3] * 1.6, q[2] * 0.5), Color("c0a08a"), Color("a3ad62"), 0.5, 20, 0.4)
	fern.lage = Transform3D.IDENTITY


func _gelaende() -> void:
	_meer(SEE)
