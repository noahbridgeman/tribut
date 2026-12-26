extends "res://grafik/orte/hafen.gd"
## Segelschiff: eine große antike Galeere mit einem mächtigen Mast. Ihre Bordwand ist eine einzige glatte Kurve. Sie ankert
## in einer Bucht mit Klippen aus großen Blöcken, einem Dorf auf Terrassen und einem Strand mit Steg. Links das Heck
## unter dem Sonnensegel, rechts der offene Bug, in der Mitte das erhöhte Deck. An Bord ist alles aus Holz und Tuch.

const DIELE := Color("d8a868")
const DIELE_TIEF := Color("b8844a")
const RUMPF := Color("8a5636")
const RUMPF_TIEF := Color("5c3826")
const KRUG := Color("c8673a")
const LADEN := Color("4fa08c")
const LEINEN := Color("f6ead0")
const SEE := -2.6
const HECK := 1.3
const MITTE := 2.2
const TRAUFE := 4.4  # Wandhöhe der Deckshäuser
const BRONZE := Color("b98a3c")
const LAND_VON := -3.72  # die Küste in Winkeln, dazwischen liegt nach vorn (+z) das offene Meer
const LAND_BIS := 0.62
const TOR := -2.72
const TERRASSEN := [[-1.57, 4.8], [-1.5, 9.0], [-1.45, 13.4], [-1.55, 18.2]]  # [Winkel der Treppe, Höhe über dem Meer]
const VORN := 2.6  # Höhe der kurzen Decks hinter Heck und Bug
const RAH := 29.0
const SEGEL := 14.0


func _stimmung() -> Dictionary:
	return {"hoch": -42.0, "seite": 28.0, "nebel_ab": 110.0, "nebel_bis": 700.0}


## Höhe der Bordwand: in der Mitte niedrig, zu den Enden steigt sie gleichmäßig an
static func rand(x: float) -> float:
	var a := minf(absf(x), 24.4)
	var h := 1.5 + 1.45 * pow(a / 24.4, 2.0)
	if absf(x) > 24.4:
		var d := absf(x) - 24.4
		h += d * 0.12 + pow(d / 10.0, 2.0) * (1.2 if x > 0.0 else 2.4)
	return h


## Halbe Breite des Decks bis zur Bordwand: eine einzige glatte Kurve vom Heck bis zum Bug, der Bug läuft länger aus
static func breite(x: float) -> float:
	if x > 24.4:
		x = 24.4 + (x - 24.4) * 0.72
	return 14.2 * (1.0 - pow(minf(absf(x) / 33.0, 1.0), 4.0))


## An diesen Stellen knickt die Bordwand, im Bild und in den Kartendaten gleich
static func stationen() -> Array:
	return range(23).map(func(i: int) -> float: return lerpf(-24.4, 24.4, i / 22.0))


## So weit wölbt sich das Segel nach vorn. t: 0 oben, 1 unten, u: -1 bis 1 quer
static func bauch(t: float, u: float) -> float:
	return sin(clampf(t, 0.0, 1.0) * PI * 0.86) * 1.5 * (1.0 - 0.55 * u * u)


func _kasten(art: String, a: Vector3, b: Vector3, _i: int) -> void:
	f.lage = _b.lage
	var m := (a + b) * 0.5
	match art:
		"deck":
			_podest(a, b, [0, 1, 2, 3], 0)
		"planke":
			if _b.lage != Transform3D.IDENTITY:
				_tuerblatt(a, b)
			else:
				_block(Vector3(a.x + 0.006, maxf(b.y - 0.16, -0.05), a.z + 0.02), Vector3(b.x - 0.006, b.y, b.z - 0.02), DIELE_TIEF.darkened(f.z(0, 0.14)), DIELE.darkened(f.z(0, 0.1)), 0.02)
		"tritt":
			_block(Vector3(a.x + 0.004, b.y - 0.07, a.z + 0.12), Vector3(b.x - 0.004, b.y, b.z - 0.12), DIELE_TIEF, DIELE.darkened(f.z(0, 0.1)), 0.015)
			_glatt("matt", Vector3(a.x + (0.03 if m.x < 0.0 else 0.0), maxf(b.y - 0.21, -0.02), a.z + 0.14), Vector3(b.x - (0.0 if m.x < 0.0 else 0.03), b.y - 0.06, b.z - 0.14), RUMPF_TIEF, RUMPF_TIEF)
		"wand":
			_hauswand(a, b)
		"pfeiler":
			_pfeiler(a, b)
		"reling":
			_gelaender(a, b)
		"aufbau":
			_deckshaus(a, b)
		"ballen":
			_ballen(a, b)
		"querbalken":
			_block(a, b, RUMPF, RUMPF.lightened(0.18), 0.04)
		"faesser":
			a.z -= 0.15
			b.z += 0.15
			var y := (a.y + b.y) * 0.5
			_fassgruppe(a, Vector3(b.x, y, b.z))
			_fassgruppe(Vector3(a.x, y, a.z), b)
			_glatt("matt", Vector3(m.x - 0.55, 0.0, m.z - 0.55), Vector3(m.x + 0.55, b.y - 0.1, m.z + 0.55), RUMPF_TIEF.darkened(0.3), RUMPF_TIEF.darkened(0.3))
		"roof":
			if _b.lage != Transform3D.IDENTITY:
				_hausdach(a, b)
		"mast":
			_mast(a, b)


# --- Holz ---

## Dielen als flache Bretter: nur Oberseite und schmale Fasen. Oben liegt höchstens auf y.
func _dielen_auf(x0: float, x1: float, z0: float, z1: float, y: float, lang: int, frei := Callable(), weit := Callable()) -> void:
	var l0 := x0 if lang == 0 else z0
	var l1 := x1 if lang == 0 else z1
	var q0 := z0 if lang == 0 else x0
	var q1 := z1 if lang == 0 else x1
	var n := maxi(1, roundi((q1 - q0) / 0.5))
	var kante := q0
	for i in n:  # ungleich breite, dicke Bohlen
		var u0 := kante + 0.012
		kante = q1 if i == n - 1 else q0 + (q1 - q0) * (i + 1 + f.z(-0.16, 0.16)) / n
		var u1 := kante - 0.012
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
			var ton := DIELE.lerp(DIELE_TIEF, f.z(0.0, 0.3))
			var k := [[p0, u0, 0.026], [p1, u0, -0.026], [p1, u1, -0.026], [p0, u1, 0.026]]
			if weit.is_valid():  # an der Schräge schräg abgeschnitten
				for v: Array in k:
					var ende: float = weit.call(absf(v[1]))
					v[0] = clampf(v[0], -ende, ende)
			var o := k.map(func(v: Array) -> Vector3:
				var pl: float = v[0] + v[2]
				var pq: float = v[1] + (0.026 if v[1] == u0 else -0.026)
				return Vector3(pl, h, pq) if lang == 0 else Vector3(pq, h, pl))
			var t := k.map(func(v: Array) -> Vector3: return Vector3(v[0], h - 0.024, v[1]) if lang == 0 else Vector3(v[1], h - 0.024, v[0]))
			f.platt("matt", PackedVector3Array(o), Vector3.UP, ton)
			for c in 4:
				var d := (c + 1) % 4
				var nn: Vector3 = ((o[c] + o[d]) * 0.5 - (o[0] + o[2]) * 0.5) * Vector3(1, 0, 1)
				f.platt("matt", PackedVector3Array([t[c], t[d], o[d], o[c]]), (nn.normalized() + Vector3.UP).normalized(), ton.lightened(0.06))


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
func _podest(a: Vector3, b: Vector3, seiten: Array, lang: int) -> void:
	var farbe := RUMPF.lightened(0.06)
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


## Dicker Pfosten aus verschraubten Balken mit Tauwerk. Daran sind die Taue des Mastes fest.
func _pfeiler(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var hin := f.lage
	_glatt("matt", a + Vector3(0.1, 0, 0.1), b - Vector3(0.1, 0.1, 0.1), RUMPF_TIEF, RUMPF_TIEF)
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * q[0]
		for i in 2:
			var x0 := lerpf(-l + 0.16, l - 0.16, i / 2.0) + 0.008
			var x1 := lerpf(-l + 0.16, l - 0.16, (i + 1) / 2.0) - 0.008
			var ton := DIELE_TIEF.lerp(RUMPF, f.z(0.1, 0.4))
			_block(Vector3(x0, 0.0, -0.12), Vector3(x1, b.y - 0.1, -0.045 + f.z(-0.01, 0.005)), ton, ton.lightened(0.12), 0.02)
		for x: float in [-1.0, 1.0]:
			_block(Vector3(minf(x * l, x * (l - 0.17)), 0.0, -0.17), Vector3(maxf(x * l, x * (l - 0.17)), b.y - 0.1, -0.003 - 0.003 * (s % 2)), RUMPF.lightened(0.06), RUMPF.lightened(0.2), 0.035)
		for y: float in [0.7, 2.9]:  # Tauwerk, viermal herumgelegt
			for k in 4:
				_block(Vector3(-l - 0.03, y + k * 0.1, -0.1), Vector3(l + 0.03, y + k * 0.1 + 0.094 - (s % 2) * 0.004, 0.035 - (s % 2) * 0.004), SEIL.darkened(0.12 + 0.06 * (k % 2)), SEIL, 0.03)
	f.lage = hin
	_block(Vector3(a.x - 0.07, b.y - 0.2, a.z - 0.07), Vector3(b.x + 0.07, b.y, b.z + 0.07), RUMPF, RUMPF.lightened(0.2), 0.05)
	if absf(m.x) < 10.0 and m.z * m.x > 0.0 or absf(m.x) > 10.0 and absf(m.z) > 7.0:
		f.lage = _seite(a, b, 0 if m.z > 0.0 else 2)[0]
		_ranke([Vector3(-0.3, 5.1, 0.03), Vector3(-0.1, 4.2, 0.03), Vector3(0.15, 3.5, 0.03)], 0.2, _bluehen(m.x, 0), 9.0, false)
	f.lage = hin


## Am Heck blüht es violett und weiß, am Bug leuchtend rosa. So weiß man immer, wo man ist.
static func _bluehen(x: float, nr: int) -> Array:
	if nr % 2:
		return EFEU
	return FLIEDER if x < 0.0 else ROT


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
	f.stein("matt", a + o, b - o - Vector3(0, 0.02, 0), c, c.lightened(0.16), 0.03, 2, 0.05)
	for u: float in [0.3, 0.7]:
		var x := lerpf(a.x, b.x, u)
		_block(Vector3(x - 0.03, 0.0, a.z), Vector3(x + 0.03, b.y, b.z), SEIL.darkened(0.25), SEIL, 0.02)
	_block(Vector3(a.x, b.y * 0.52, a.z + 0.004), Vector3(b.x, b.y * 0.52 + 0.06, b.z - 0.004), SEIL.darkened(0.25), SEIL, 0.02)


# --- Häuser ---

## Hölzernes Deckshaus: hell gestrichene Bretter in einem Rahmen, Rundtüren, Fensterläden. Am Bug trägt es ein
## Ziegeldach, am Heck ein gewölbtes Zeltdach.
func _deckshaus(a: Vector3, b: Vector3) -> void:
	var hin := f.lage
	var innen := 1 if a.x < 0.0 else 3  # diese Seite schaut zum erhöhten Deck
	_glatt("matt", a + Vector3(0.1, 0, 0.1), b - Vector3(0.1, 0.03, 0.1), RUMPF_TIEF, RUMPF_TIEF)
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
		_holzwand(l, 0.0, TRAUFE, s % 2, [0.12, TRAUFE - 0.14] if s % 2 else [0.12, 2.42, TRAUFE - 0.14])
		if s == innen:
			_rundtor(0.0, 1.25, MITTE, MITTE + 1.75)
		elif s % 2:
			_rundtor(0.0, 1.3, 0.0, 2.05)
			for x: float in [-1.35, 1.35]:
				_fenster([x, 0.72, 2.75, 3.65, 0.0, "blind"], 0.2, LADEN, 0, true)
		else:  # innen liegt die Treppe vor der Wand, die Tür sitzt weiter außen
			var aussen := signf(a.x) * (1.0 if s == 0 else -1.0)
			_rundtor(aussen * 1.75, 1.25, 0.0, 1.95)
			for x: float in [1.75, -1.75]:
				_fenster([aussen * x, 0.85, 2.85, 3.8, 0.0, "blind"], 0.2, LADEN, 0, true)
				_blumenkasten(aussen * x, 2.77, s + (0 if a.x > 0.0 else 1))
			if s == 0:
				_ranke([Vector3(aussen * 2.95, 0.0, 0.1), Vector3(aussen * 2.95, 1.6, 0.1), Vector3(aussen * 2.85, 3.0, 0.1), Vector3(aussen * 1.9, 4.15, 0.1), Vector3(aussen * 0.2, 4.2, 0.1)], 0.2, _bluehen(a.x, 0), 9.0)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, 0, 0))
	if a.x > 0.0:
		f.dach(b.x - a.x + 0.5, b.z - a.z + 0.5, TRAUFE, 1.05, ZIEGEL, ZIEGEL_TIEF, HOLZ)
	else:
		_block(Vector3(-3.45, TRAUFE - 0.03, -2.5), Vector3(3.45, TRAUFE + 0.09, 2.5), RUMPF, RUMPF.lightened(0.12), 0.03)
		_tonne(3.42, 2.45, TRAUFE + 0.05, 1.1)
	f.lage = hin


## Bretterwand in f.lage: die Vorderseite liegt bei z = 0,1. l: halbe Länge, riegel: Höhen der waagerechten Balken
func _holzwand(l: float, y0: float, y1: float, knapp: int, riegel: Array) -> void:
	var c := LEINEN.lerp(DIELE, 0.38)
	var n := roundi(l * 2.0 / 0.42)
	var x := -l + 0.1
	for i in n:
		var x1 := lerpf(-l + 0.1, l - 0.1, (i + 1.0) / n) + (f.z(-0.05, 0.05) if i < n - 1 else 0.0)
		var ton := c.darkened(f.z(0.0, 0.07)).lerp(DIELE, f.z(0.0, 0.15))
		_block(Vector3(x + 0.006, y0, -0.02), Vector3(x1 - 0.006, y1, 0.045 + f.z(0.0, 0.012)), ton, ton.lightened(0.08), 0.014)
		x = x1
	for s: float in [-1.0, 1.0]:
		_block(Vector3(minf(s * l, s * (l - 0.2)), y0, -0.1), Vector3(maxf(s * l, s * (l - 0.2)), y1, 0.098 - 0.004 * knapp), RUMPF, RUMPF.lightened(0.18), 0.025)
	for y: float in riegel:
		_block(Vector3(-l + 0.19, y - 0.1, -0.02), Vector3(l - 0.19, y + 0.1, 0.082), RUMPF.lightened(0.05), RUMPF.lightened(0.2), 0.02)


## Runde Bohlentür mit hölzernem Rahmen
func _rundtor(x: float, breit: float, y0: float, y1: float) -> void:
	var r := breit * 0.5
	_bogentuer([x, breit, y0, y1, r * 0.9, "tor"], y0 + 0.01, 0.105, 4, LADEN.darkened(0.08))
	var fuss := y1 - r * 0.9
	for s: float in [-1.0, 1.0]:
		_block(Vector3(x + s * (r + 0.05) - 0.09, y0, 0.0), Vector3(x + s * (r + 0.05) + 0.09, fuss + 0.02, 0.15), RUMPF, RUMPF.lightened(0.18), 0.022)
	var n := 7
	for i in n:
		var w := PI * i / n
		var v := PI * (i + 1) / n
		f.balken("matt", Vector3(x + cos(w) * (r + 0.05), fuss + sin(w) * (r * 0.9 + 0.05), 0.072), Vector3(x + cos(v) * (r + 0.05), fuss + sin(v) * (r * 0.9 + 0.05), 0.072), 0.17, 0.17, RUMPF, Vector3.BACK, 0.022)


## Bretterwand des schrägen Hauses mit Rahmen, von beiden Seiten zu sehen. Außen sitzen Fenster mit Läden.
func _hauswand(a: Vector3, b: Vector3) -> void:
	var hin := f.lage
	var m := (a + b) * 0.5
	var l := (b.x - a.x) * 0.5
	var aussen := signf(m.z)
	f.lage = hin * Transform3D(Basis(Vector3.UP, 0.0 if aussen > 0.0 else PI), Vector3(m.x, 0, m.z))
	_bohlen(Vector3(-l + 0.05, a.y, -0.035), Vector3(l - 0.05, b.y, 0.035), 1, 0.34, DIELE)
	for x: float in [-l + 0.09, 0.0, l - 0.09]:
		_block(Vector3(x - 0.09, a.y, -0.075), Vector3(x + 0.09, b.y, 0.08), RUMPF, RUMPF.lightened(0.15), 0.02)
	for y: float in [a.y + 0.1, b.y - 0.12]:
		_block(Vector3(-l + 0.1, y - 0.1, -0.062), Vector3(l - 0.1, y + 0.1, 0.066), RUMPF.lightened(0.05), RUMPF.lightened(0.18), 0.02)
	if aussen > 0.0:
		for x: float in [-1.5, 1.5]:
			_fenster([x, 0.9, a.y + 0.95, a.y + 1.85, 0.0, "blind"], 0.08, LADEN, 0, true)
		_ranke([Vector3(0.1, a.y, 0.09), Vector3(0.0, a.y + 1.2, 0.09), Vector3(0.2, a.y + 2.2, 0.09), Vector3(1.6, a.y + 2.4, 0.09)], 0.18, EFEU, 9.0)
	f.lage = hin


## Offener Türflügel aus Bohlen
func _tuerblatt(a: Vector3, b: Vector3) -> void:
	_bohlen(a + Vector3(0.0, 0.002, 0.012), b - Vector3(0.0, 0.0, 0.012), 1, 0.28, HOLZ)
	for y: float in [0.25, 1.75]:
		_block(Vector3(a.x + 0.02, a.y + y, a.z), Vector3(b.x - 0.02, a.y + y + 0.13, b.z), HOLZ.darkened(0.25), HOLZ, 0.012)


func _hausdach(a: Vector3, b: Vector3) -> void:
	_decke(a, b)
	_bohlen(a + Vector3(0, 0.03, 0), b - Vector3(0, 0.02, 0), 2, 0.34, HOLZ)
	for k in 5:
		var x := lerpf(a.x + 0.1, b.x - 0.1, k / 4.0)
		_block(Vector3(x - 0.06, a.y - 0.05, a.z + 0.05), Vector3(x + 0.06, a.y + 0.035, b.z - 0.05), HOLZ.darkened(0.15), HOLZ, 0.015)
	var hin := f.lage
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5))
	_tonne((b.x - a.x) * 0.5 + 0.12, (b.z - a.z) * 0.5 + 0.1, b.y - 0.06, 0.7)
	f.lage = hin


## Gewölbtes Zeltdach aus Leinen, läuft entlang x. l: halbe Länge, r: halbe Breite
func _tonne(l: float, r: float, y: float, hoch: float) -> void:
	var n := 12
	var bahnen := maxi(4, roundi(l * 2.0 / 0.75))
	for k in n:
		var w := [PI * k / n, PI * (k + 1) / n]
		var p := w.map(func(v: float) -> Vector3: return Vector3(0, y + sin(v) * hoch, cos(v) * r))
		var nn := w.map(func(v: float) -> Vector3: return Vector3(0, sin(v) / hoch, cos(v) / r).normalized())
		for i in bahnen:
			var x0 := Vector3(lerpf(-l, l, float(i) / bahnen), 0, 0)
			var x1 := Vector3(lerpf(-l, l, float(i + 1) / bahnen), 0, 0)
			var c := LEINEN if i % 2 else LEINEN.lerp(SAND, 0.4)
			f.tri("matt", p[0] + x0, p[0] + x1, p[1] + x1, nn[0], nn[0], nn[1], c, c, c)
			f.tri("matt", p[0] + x0, p[1] + x1, p[1] + x0, nn[0], nn[1], nn[1], c, c, c)
	for s: float in [-1.0, 1.0]:
		var rund := range(n + 1).map(func(k: int) -> Vector3: return Vector3(s * (l - 0.02), y + sin(PI * k / n) * hoch, cos(PI * k / n) * r))
		for k in n:
			f.platt("matt", PackedVector3Array([Vector3(s * (l - 0.02), y, 0), rund[k], rund[k + 1]]), Vector3(s, 0, 0), LEINEN.darkened(0.04))
		f.rohr("matt", rund, rund.map(func(_v: Vector3) -> float: return 0.055), 5, ZIEGEL, ZIEGEL)


## Sonnensegel über dem ganzen Heck: helle Bahnen auf einem Balkengerüst, vorn hängt ein Saum
func _heckdach() -> void:
	var weit := func(x: float) -> float: return breite(x) + 0.1
	var xs := [-24.45, -23.2, -21.9, -20.6, -19.2]
	var hoch := [4.62, 5.0, 5.2, 5.0, 4.62]
	_decke(Vector3(-24.4, 4.35, -12.0), Vector3(-19.3, 4.6, 12.0))
	var bahnen := 26
	for i in xs.size() - 1:
		for k in bahnen:
			var c := LEINEN if k % 2 else LEINEN.lerp(ZIEGEL, 0.5)
			var u0 := 2.0 * k / bahnen - 1.0
			var u1 := 2.0 * (k + 1) / bahnen - 1.0
			var q := [[xs[i], hoch[i], u0], [xs[i + 1], hoch[i + 1], u0], [xs[i + 1], hoch[i + 1], u1], [xs[i], hoch[i], u1]].map(func(v: Array) -> Vector3: return Vector3(v[0], v[1], v[2] * weit.call(v[0])))
			var n: Vector3 = Vector3(-(hoch[i + 1] - hoch[i]) / (xs[i + 1] - xs[i]), 1, 0).normalized()
			f.platt("matt", PackedVector3Array(q), n, c)
			f.platt("matt", PackedVector3Array(q.map(func(v: Vector3) -> Vector3: return v - n * 0.03)), -n, c.darkened(0.12))
			if i == xs.size() - 2:  # Saum an der Vorderkante, unten spitz
				var o: Vector3 = q[1]
				var p: Vector3 = q[2]
				for s: float in [-1.0, 1.0]:
					f.platt("matt", PackedVector3Array([o, p, p - Vector3(0, 0.2, 0), (o + p) * 0.5 - Vector3(0, 0.36, 0), o - Vector3(0, 0.2, 0)].map(func(v: Vector3) -> Vector3: return v + Vector3(0.012 * s, 0, 0))), Vector3(s, 0, 0), c)
	for k in 9:
		var z := lerpf(-9.6, 9.6, k / 8.0)
		f.balken("matt", Vector3(-24.3, 4.46, z), Vector3(-19.4, 4.46, z), 0.12, 0.13, DIELE_TIEF, Vector3.UP, 0.02)
	for s: float in [-1.0, 1.0]:  # Stützen auf der Bordwand
		for x: float in [-19.4, -21.8, -24.1]:
			f.balken("matt", Vector3(x, rand(x) - 0.2, s * (breite(x) + 0.12)), Vector3(x, 4.5, s * (breite(x) + 0.06)), 0.15, 0.15, RUMPF, Vector3.RIGHT, 0.025)


# --- Mast und Segel ---

func _mast(a: Vector3, b: Vector3) -> void:
	var m := Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5)
	var hell := DIELE_TIEF.lerp(RUMPF, 0.3)
	f.rohr("matt", [m + Vector3(0, a.y - 0.1, 0), m + Vector3(0, 12, 0), m + Vector3(0, 24, 0), m + Vector3(0, b.y, 0)], [0.56, 0.52, 0.42, 0.26], 14, hell, hell.lightened(0.1))
	for y: float in [2.9, 4.6, 7.0, 10.0, 13.5]:  # Tauwicklungen
		for k in 4:
			f.lage = Transform3D(Basis.IDENTITY, m + Vector3(0, y + k * 0.1, 0))
			f.dreh("matt", [Vector2(0.5, 0), Vector2(0.6, 0.02), Vector2(0.6, 0.08), Vector2(0.5, 0.1)], 14, [SEIL.darkened(0.15), SEIL.darkened(0.08)])
	f.lage = Transform3D(Basis.IDENTITY, m + Vector3(0, 30.6, 0))  # Mastkorb
	f.dreh("matt", [Vector2(0.3, -0.3), Vector2(1.15, 0.0), Vector2(1.35, 1.15), Vector2(1.45, 1.15), Vector2(1.45, 1.3), Vector2(1.25, 1.3), Vector2(1.05, 0.12), Vector2(0.0, 0.12)], 12, [RUMPF, DIELE_TIEF, RUMPF, RUMPF, RUMPF, DIELE_TIEF, DIELE])
	f.lage = Transform3D(Basis.IDENTITY, m + Vector3(0, b.y, 0))
	f.dreh("matt", [Vector2(0.26, -0.2), Vector2(0.42, -0.1), Vector2(0.42, 0.06), Vector2(0.16, 0.14), Vector2(0.3, 0.4), Vector2(0.0, 0.85)], 12, [HOLZ])
	f.lage = Transform3D.IDENTITY
	var rah := m + Vector3(0.75, RAH, 0)
	f.rohr("matt", [rah + Vector3(0, 0.7, -15.6), rah + Vector3(0, 0.15, -8), rah, rah + Vector3(0, 0.15, 8), rah + Vector3(0, 0.7, 15.6)], [0.14, 0.27, 0.34, 0.27, 0.14], 9, hell, hell)
	_segel(rah, 14.2, SEGEL)
	var tau := func(u: Vector3, o: Vector3, r: float) -> void: f.rohr("matt", [u, o], [r, r], 5, SEIL.darkened(0.2), SEIL)
	for s: float in [-1.0, 1.0]:
		tau.call(rah + Vector3(0.4, -SEGEL + 0.1, s * 14.0), Vector3(-12.0, rand(-12.0), s * (breite(-12.0) + 0.1)), 0.05)  # Schoten
		tau.call(rah + Vector3(0, 0.7, s * 14.8), m + Vector3(0, 32.4, 0), 0.05)
		var oben := m + Vector3(0, 27.0, s * 0.3)
		var fuss := range(4).map(func(k: int) -> Vector3: return Vector3(-6.0 + k * 1.5, rand(-6.0 + k * 1.5) + 0.05, s * (breite(-6.0 + k * 1.5) + 0.1)))
		for v: Vector3 in fuss:
			tau.call(v, oben, 0.05)
		for k in range(1, 26):  # Webleinen
			var t := k / 30.0
			tau.call(fuss[0].lerp(oben, t), fuss[3].lerp(oben, t), 0.025)
		for x: float in [-7.1, 7.1]:
			tau.call(Vector3(x, 5.1, s * 6.2), m + Vector3(0, 28.4, 0), 0.05)
	tau.call(Vector3(37.0, 9.0, 0), m + Vector3(0, 32.6, 0), 0.06)
	tau.call(Vector3(-32.6, 6.0, 0), m + Vector3(0, 32.6, 0), 0.06)
	var w := m + Vector3(0, b.y + 0.6, 0)  # Wimpel weht nach vorn
	for s: float in [-1.0, 1.0]:
		var alt := [w, w - Vector3(0, 1.3, 0)]
		for k in 8:
			var t := (k + 1) / 8.0
			var o := w + Vector3(6.0 * t, -0.5 * t + 0.2 * sin(t * 7.0), 0.5 * sin(t * 6.0))
			var neu := [o, o - Vector3(0, 1.3 * (1.0 - t * 0.85), 0)]
			f.platt("matt", PackedVector3Array([alt[0], alt[1], neu[1], neu[0]]), Vector3(0, 0, s), ZIEGEL.lerp(LEINEN, 0.15))
			alt = neu


## Großes Rahsegel aus hellem Leinen, die Bahnen sind kaum sichtbar verschieden
func _segel(rah: Vector3, breit: float, hoch: float) -> void:
	var nu := 48 if breit > 5.0 else 24
	var nv := 16 if breit > 5.0 else 8
	var g := hoch / 6.2
	var ort := func(u: float, t: float, vor := 0.0) -> Vector3:
		return rah + Vector3(0.1 + vor + g * (bauch(t, u) + 0.05 * sin(u * 26.0) * t), -0.12 - hoch * t + 0.45 * g * t * (1.0 - u * u), u * breit * (1.0 - 0.07 * sin(t * PI)))
	for seite: float in [0.0, -0.03]:
		for i in nu:
			for k in nv:
				var c := LEINEN if (i / 4) % 2 == 0 else LEINEN.lerp(SAND, 0.45)
				if k == 0 or k == nv - 1:
					c = LEINEN.lerp(SEIL, 0.45)
				var u0 := 2.0 * i / nu - 1.0
				var u1 := 2.0 * (i + 1) / nu - 1.0
				var t0 := float(k) / nv
				var t1 := float(k + 1) / nv
				var ecken := [Vector2(u0, t0), Vector2(u1, t0), Vector2(u1, t1), Vector2(u0, t1)]
				var q := ecken.map(func(e: Vector2) -> Vector3: return ort.call(e.x, e.y, seite))
				var n := ecken.map(func(e: Vector2) -> Vector3:  # weiche Wölbung statt sichtbarer Felder
					var nn := ((ort.call(e.x + 0.02, e.y) - ort.call(e.x - 0.02, e.y)) as Vector3).cross(ort.call(e.x, e.y + 0.03) - ort.call(e.x, e.y - 0.03)).normalized()
					return nn if (nn.x > 0.0) == (seite == 0.0) else -nn)
				f.tri("matt", q[0], q[1], q[2], n[0], n[1], n[2], c, c, c)
				f.tri("matt", q[0], q[2], q[3], n[0], n[2], n[3], c, c, c)


# --- Rumpf und Umgebung ---

func _umgebung() -> void:
	f.lage = Transform3D.IDENTITY
	_hauptdeck()
	_treppenwangen()
	_bordwand()
	_heckwand()
	_heckdach()
	f.lage = Transform3D.IDENTITY
	_rumpf()
	_ruder()
	_vorschiff()
	_heckzier()
	_deko()
	_ferne()


func _hauptdeck() -> void:
	var xs := stationen()
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		var b0 := breite(x0) + 0.12
		var b1 := breite(x1) + 0.12
		f.platt("matt", PackedVector3Array([Vector3(x0, -0.03, -b0), Vector3(x1, -0.03, -b1), Vector3(x1, -0.03, b1), Vector3(x0, -0.03, b0)]), Vector3.UP, RUMPF_TIEF)
		if absf(x0 + x1) > 38.0:
			f.platt("matt", PackedVector3Array([Vector3(x0, HECK - 0.03, -b0), Vector3(x1, HECK - 0.03, -b1), Vector3(x1, HECK - 0.03, b1), Vector3(x0, HECK - 0.03, b0)]), Vector3.UP, RUMPF_TIEF)
	_dielen_auf(-19.0, 19.0, -14.25, 14.25, 0.0, 0, func(m: Vector2, l: float) -> bool:
		return not ((absf(m.x) + l < 8.7 and absf(m.y) < 5.4) or (absf(m.y) < 2.1 and absf(m.x) - l > 8.8 and absf(m.x) + l < 15.2)),
		func(z: float) -> float: return minf(19.0, 33.0 * pow(maxf(0.0, 1.0 - (z - 0.06) / 14.2), 0.25)))
	for s: float in [-1.0, 1.0]:  # Heck und Bug: vorn die Stufe, dahinter Dielen bis in die Rundung
		var h := breite(19.1) + 0.02
		_podest(Vector3(minf(s * 19.1, s * 19.9), 0, -h), Vector3(maxf(s * 19.1, s * 19.9), HECK, h), [3 if s > 0.0 else 1], 2)
		_dielen_auf(minf(s * 19.96, s * 24.4), maxf(s * 19.96, s * 24.4), 0.0, 1.0, HECK, 2, Callable(), func(x: float) -> float: return breite(x) + 0.06)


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
			f.balken("matt", a - Vector3(0, 0.08, 0), b - Vector3(0, 0.14, 0), 0.06, 0.26, RUMPF, Vector3.UP, 0.015)
			f.platt("matt", PackedVector3Array([a, Vector3(b.x, 0, b.z), b]), Vector3(0, 0, -sz), DIELE_TIEF.darkened(0.2))


## Innenseite der Bordwand: stehende Bretter, Spanten, breite Kappe. Folgt derselben Linie wie die Grenze der Karte.
func _bordwand() -> void:
	var xs := stationen()
	for sz: float in [-1.0, 1.0]:
		for i in xs.size() - 1:
			_wandstueck(Vector3(xs[i], 0, sz * breite(xs[i])), Vector3(xs[i + 1], 0, sz * breite(xs[i + 1])), Vector3(0, 0, -sz))
	# Stufe zum Vorschiff: verkleidete Wand mit Geländer darauf
	f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(24.4, 0, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
	_holzwand(10.0, HECK, VORN - 0.02, 0, [HECK + 0.11])
	_block(Vector3(-10.0, VORN - 0.16, -0.15), Vector3(10.0, VORN, 0.11), RUMPF, RUMPF.lightened(0.18), 0.03)
	for x: float in [-6.0, 6.0]:
		_fenster([x, 0.8, HECK + 0.42, HECK + 0.98, 0.0, "blind"], 0.2, LADEN, 0, true)
	f.lage = Transform3D.IDENTITY


func _wandstueck(a: Vector3, b: Vector3, innen: Vector3) -> void:
	var d := (b - a).normalized()
	var n := Vector3.UP.cross(d).normalized()
	if n.dot(innen) < 0.0:
		n = -n
	var vor := 1.0 if d.cross(Vector3.UP).dot(n) > 0.0 else -1.0
	f.lage = Transform3D(Basis(d * vor, Vector3.UP, n), a)
	var l := a.distance_to(b)
	var oben := func(x: float) -> float: return rand((a + d * x).x) - 0.12
	for i in 4:
		var x0 := l * i / 4.0
		var x1 := l * (i + 1) / 4.0
		var p := a + d * (x0 + x1) * 0.5
		var fuss := HECK - 0.1 if absf(p.x) > 19.1 else -0.1
		var h: float = minf(oben.call(x0), oben.call(x1))
		var ton := DIELE_TIEF.lerp(RUMPF, 0.35).darkened(f.z(0.0, 0.08))
		_block(Vector3(minf(vor * x0, vor * x1) + 0.006, fuss, -0.12), Vector3(maxf(vor * x0, vor * x1) - 0.006, h + 0.06, -f.z(0.004, 0.02)), ton, ton.lightened(0.1), 0.014)
		f.platt("matt", PackedVector3Array([Vector3(vor * x0, fuss, -0.1), Vector3(vor * x1, fuss, -0.1), Vector3(vor * x1, h, -0.1), Vector3(vor * x0, h, -0.1)]), Vector3.BACK, RUMPF_TIEF.darkened(0.3))
		if i == 0:  # Spant
			_block(Vector3(vor * x0 - 0.09, fuss, -0.1), Vector3(vor * x0 + 0.09, h + 0.02, 0.035), RUMPF, RUMPF.lightened(0.15), 0.02)
	var u := Vector3(0, oben.call(0.0) + 0.06, -0.15)
	var o := Vector3(vor * l, oben.call(l) + 0.06, -0.15)
	f.balken("matt", u - (o - u).normalized() * 0.03, o + (o - u).normalized() * 0.03, 0.46, 0.13, RUMPF.lightened(0.1), Vector3.UP, 0.03)
	f.balken("matt", u + Vector3(0, -0.28, 0.17), o + Vector3(0, -0.28, 0.17), 0.05, 0.2, RUMPF.lightened(0.05), Vector3.UP, 0.012)
	f.lage = Transform3D.IDENTITY


## Hölzerne Rückwand unter dem Sonnensegel mit runden Türen und Fensterläden
func _heckwand() -> void:
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-24.4, 0, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
	_holzwand(10.05, HECK, 4.4, 0, [HECK + 0.12, 4.26])
	for x: float in [-6.8, 0.0, 6.8]:
		_rundtor(x, 1.35, HECK, HECK + 2.1)
	for x: float in [-3.4, 3.4]:
		for v: float in [-0.75, 0.75]:
			_fenster([x + v, 0.9, HECK + 1.15, HECK + 2.1, 0.0, "blind"], 0.2, LADEN, 0, true)
			_blumenkasten(x + v, HECK + 1.06, 1)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[9.4, 0.8], [8.5, 0.7], [-9.3, 0.85], [-1.7, 0.7]]:  # Krüge dicht an der Wand
		_krug(Vector3(-24.1, HECK, q[0]), q[1], KRUG.lerp(Color("d98a4e"), f.z(0, 0.6)))


## Außenseite: Plankengänge vom Rand bis unter die Wasserlinie
func _rumpf() -> void:
	var xs := [-33.0, -32.7, -31.8, -30.2, -28.0, -26.2]
	xs.append_array(stationen())
	xs.append_array([26.8, 29.4, 32.0, 34.2, 35.7, 36.34])
	var reihen := 8
	var pkt := func(i: int, k: int, s: float) -> Vector3:
		var x: float = xs[i]
		var v := float(k) / reihen  # 0 oben, 1 unten
		var h := breite(x) + 0.3 * smoothstep(0.0, 1.0, breite(x))
		return Vector3(x * (1.0 - 0.13 * v * v), lerpf(rand(x), SEE - 0.8, v), s * h * (1.0 - 0.24 * v * v) + s * 0.25 * sin(v * PI))
	var toene := [RUMPF.lightened(0.12), ZIEGEL.lerp(RUMPF, 0.3), LEINEN.lerp(DIELE, 0.4), ZIEGEL.lerp(RUMPF, 0.4), RUMPF, RUMPF_TIEF.lightened(0.05), RUMPF_TIEF, RUMPF_TIEF]
	for s: float in [-1.0, 1.0]:
		for i in xs.size() - 1:
			for k in reihen:
				var q := [pkt.call(i, k, s), pkt.call(i + 1, k, s), pkt.call(i + 1, k + 1, s), pkt.call(i, k + 1, s)]
				var nn: Vector3 = ((q[2] - q[0]) as Vector3).cross(q[3] - q[1]).normalized()
				if nn.dot(((q[0] + q[2]) * 0.5) * Vector3(0.2, 0, 1)) < 0.0:
					nn = -nn
				f.platt("matt", PackedVector3Array(q), nn, (toene[k] as Color).darkened(f.z(0.0, 0.05)))
				var ende := maxf(absf(q[0].x), absf(q[1].x)) > 24.5
				if k < 5 and ende:  # hinter den Enden sieht man auch die Innenseite
					f.platt("matt", PackedVector3Array(q.map(func(p: Vector3) -> Vector3: return p - nn * 0.12)), -nn, DIELE_TIEF)
				if k in [1, 2, 3, 5]:
					f.balken("matt", q[0], q[1], 0.16, 0.18, RUMPF_TIEF.lightened(0.1))
			var q0: Vector3 = pkt.call(i, 0, s)
			var q1: Vector3 = pkt.call(i + 1, 0, s)
			if maxf(absf(q0.x), absf(q1.x)) > 24.5:
				f.balken("matt", q0, q1, 0.46, 0.16, RUMPF.lightened(0.1), Vector3.UP, 0.03)
	f.lage = Transform3D.IDENTITY


## Eine lange Reihe kräftiger Ruder auf jeder Seite, die Blätter stehen im Wasser
func _ruder() -> void:
	for s: float in [-1.0, 1.0]:
		for k in 19:
			var x := -21.0 + k * 2.33
			var o := Vector3(x, 0.35, s * (breite(x) + 0.22))
			var u := Vector3(x - 3.4, SEE - 0.35, s * (breite(x) + 11.0)) + Vector3(f.z(-0.2, 0.2), 0, f.z(-0.3, 0.3))
			f.rohr("matt", [o, u], [0.15, 0.12], 7, DIELE, DIELE)
			f.balken("matt", o.lerp(u, 0.76), u, 0.75, 0.1, ZIEGEL.lerp(RUMPF, 0.35), Vector3.UP, 0.03)
			f.balken("matt", o.lerp(u, 0.035) - Vector3(0.32, 0, 0), o.lerp(u, 0.035) + Vector3(0.32, 0, 0), 0.6, 0.12, RUMPF_TIEF.lightened(0.1), Vector3.BACK, 0.03)


## Vor der Bugwand das kurze Vorschiff: Vormast mit kleinem Segel, geschwungener Steven und Rammsporn. Hier kommt niemand hin.
func _vorschiff() -> void:
	_enddeck(24.45, 35.6, VORN)
	var hell := DIELE_TIEF.lerp(RUMPF, 0.3)
	f.rohr("matt", [Vector3(31.0, SEE - 0.8, 0), Vector3(34.0, 0.4, 0), Vector3(36.3, 4.6, 0), Vector3(38.0, 8.6, 0), Vector3(38.2, 11.8, 0), Vector3(36.7, 13.8, 0), Vector3(34.8, 13.6, 0), Vector3(34.2, 12.1, 0), Vector3(35.0, 11.4, 0)], [0.85, 0.8, 0.7, 0.62, 0.54, 0.46, 0.4, 0.34, 0.2], 10, RUMPF, RUMPF.lightened(0.2))
	f.rohr("matt", [Vector3(29.5, SEE + 0.1, 0), Vector3(34.5, SEE + 0.2, 0), Vector3(39.4, SEE + 0.5, 0)], [1.6, 1.1, 0.55], 10, RUMPF_TIEF, RUMPF)
	for k: float in [-0.35, 0.15, 0.65]:  # drei Klingen aus Bronze
		f.balken("matt", Vector3(36.6, SEE + 0.35 + k * 0.7, 0), Vector3(41.2, SEE + 0.4 + k * 0.8, 0), 2.0, 0.3, BRONZE, Vector3.UP, 0.06)
	f.balken("matt", Vector3(36.8, SEE + 0.45, 0), Vector3(40.6, SEE + 0.6, 0), 0.5, 1.9, BRONZE.darkened(0.1), Vector3.UP, 0.06)
	f.rohr("matt", [Vector3(27.6, VORN - 0.1, 0), Vector3(36.6, 16.6, 0)], [0.4, 0.22], 10, hell, hell.lightened(0.1))  # Vormast
	var rah := Vector3(36.0, 15.0, 0)
	f.rohr("matt", [rah - Vector3(0, 0, 5.8), rah, rah + Vector3(0, 0, 5.8)], [0.1, 0.18, 0.1], 7, hell, hell)
	_segel(rah, 5.2, 6.0)
	for s: float in [-1.0, 1.0]:
		f.rohr("matt", [rah + Vector3(0.3, -5.9, s * 5.0), Vector3(31.0, rand(31.0), s * (breite(31.0) + 0.1))], [0.04, 0.04], 4, SEIL.darkened(0.2), SEIL)
	for q: Array in [[Vector3(25.0, VORN, 4.4), Vector3(26.8, VORN + 1.5, 6.2)], [Vector3(25.1, VORN, -5.9), Vector3(26.5, VORN + 1.1, -4.5)]]:
		_holzkiste(q[0], q[1])
	for q: Array in [[Vector3(26.0, VORN, 2.2), 1.0], [Vector3(26.2, VORN, -2.4), 1.1]]:
		f.lage = Transform3D(Basis.IDENTITY, q[0])
		for k in 5:  # aufgeschossenes Tau
			var r: float = q[1] * (0.75 - 0.03 * k)
			f.dreh("matt", [Vector2(r - 0.13, 0.13 * k), Vector2(r, 0.13 * k + 0.02), Vector2(r, 0.13 * k + 0.11), Vector2(r - 0.13, 0.13 * k + 0.13)], 16, [SEIL.darkened(0.12), SEIL.darkened(0.06), SEIL])
	f.lage = Transform3D.IDENTITY


## Dielen quer über das spitze Ende von x0 nach x1
func _enddeck(x0: float, x1: float, y: float) -> void:
	var halb := func(x: float) -> float:
		return maxf(0.0, breite(x / (1.0 - 0.13 * pow((rand(x) - y) / (rand(x) - SEE + 0.8), 2.0))) + 0.12)
	var n := roundi((x1 - x0) / 0.42)
	for k in n:
		var a := lerpf(x0, x1, float(k) / n)
		var b := lerpf(x0, x1, float(k + 1) / n)
		var ha: float = halb.call(a)
		var hb: float = halb.call(b)
		var c := DIELE.lerp(DIELE_TIEF, f.z(0.0, 0.4))
		f.platt("matt", PackedVector3Array([Vector3(a, y - 0.03, -ha), Vector3(b, y - 0.03, -hb), Vector3(b, y - 0.03, hb), Vector3(a, y - 0.03, ha)]), Vector3.UP, RUMPF_TIEF)
		f.platt("matt", PackedVector3Array([Vector3(a + 0.012, y, -ha), Vector3(b - 0.012, y, -hb), Vector3(b - 0.012, y, hb), Vector3(a + 0.012, y, ha)]), Vector3.UP, c)


## Hinter dem Heck: hoch geschwungener Achtersteven und zwei Steuerruder
func _heckzier() -> void:
	_enddeck(-32.4, -24.5, VORN)
	f.platt("matt", PackedVector3Array([Vector3(-24.62, VORN - 0.1, -9.9), Vector3(-24.62, VORN - 0.1, 9.9), Vector3(-24.62, 4.45, 9.9), Vector3(-24.62, 4.45, -9.9)]), Vector3.LEFT, RUMPF)
	for k in 5:  # fünf Bohlen laufen vom Steven hoch und fächern sich über dem Heck auf
		var v := k - 2.0
		var bogen := [Vector3(-28.4, SEE - 0.4, 0), Vector3(-31.8, 1.8, v * 0.18), Vector3(-34.0, 6.8, v * 0.25), Vector3(-34.9, 11.0, v * 0.28), Vector3(-34.1 + 0.05 * k, 14.4 - 0.05 * k, v * 0.26), Vector3(-31.8 + 0.1 * k, 16.6 - 0.2 * k, v * 0.24), Vector3(-29.4 + 0.1 * k, 17.0 - 0.35 * k, v * 0.22), Vector3(-27.8 + 0.1 * k, 18.2 - 0.6 * k, v * 0.2)]
		f.rohr("matt", bogen, [0.6, 0.52, 0.45, 0.42, 0.4, 0.37, 0.32, 0.12], 8, RUMPF, DIELE_TIEF)
	for s: float in [-1.0, 1.0]:
		var o := Vector3(-26.6, 4.9, s * (breite(26.6) + 0.5))
		var u := Vector3(-30.4, SEE - 1.0, s * (breite(26.6) + 3.0))
		f.rohr("matt", [o, u], [0.22, 0.26], 8, DIELE_TIEF, DIELE_TIEF)
		f.balken("matt", o.lerp(u, 0.5), u, 2.0, 0.2, ZIEGEL.lerp(RUMPF, 0.35), Vector3(0, 0, s), 0.05)


## Alles hängt an Wänden, über den Köpfen oder liegt außerhalb. Nichts ist im Weg.
func _deko() -> void:
	for sz: float in [-1.0, 1.0]:  # über der Kappe der Bordwand
		for q: Array in [[-15.4, 2.6, 0], [2.6, 2.4, 0], [14.6, 3.0, 0], [21.4, 2.4, 1]]:
			f.lage = _an_bord(q[0], sz, rand(q[0]) + 0.04)
			var l: float = q[1]
			_ranke([Vector3(-l * 0.5, 0, -0.03), Vector3(0, -0.12, 0.02), Vector3(l * 0.5, 0, -0.03)], 0.15, _bluehen(q[0], q[2]), 7.0, false)
	f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(24.42, VORN, 0))
	for q: Array in [[8.0, 3.0, 0], [-1.0, 2.6, 1], [-8.0, 2.6, 0]]:  # an der Stufe zum Vorschiff
		var l: float = q[1]
		_ranke([Vector3(q[0] - l * 0.5, 0, 0), Vector3(q[0] - l * 0.1, -0.3, 0.02), Vector3(q[0] + l * 0.5, 0, 0)], 0.17, _bluehen(1.0, q[2]), 8.0, false)
	for q: Array in [[4.6, -1.0], [-0.2, 1.0]]:
		f.lage = _an_bord(q[0], q[1], 1.15)
		_netz(2.0, 0.9)
	for q: Array in [[0.2, -1.0], [-5.6, 1.0], [12.0, 1.0]]:
		f.lage = _an_bord(q[0], q[1], 0.75)
		_tauring(0.3)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[-12.0, 5.52, 0.0, 0.6], [12.6, 5.55, 0.0, 2.4], [0.4, RAH + 0.45, -7.0, 1.2]]:
		_moewe(Vector3(q[0], q[1], q[2]), q[3])


## Lage innen an der Bordwand, z zeigt zum Deck
func _an_bord(x: float, sz: float, y: float) -> Transform3D:
	var d := Vector3(0.2, 0, sz * (breite(x + 0.1) - breite(x - 0.1))).normalized()
	var n := Vector3(-d.z, 0, d.x)
	if n.z * sz > 0.0:
		n = -n
	return Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), Vector3(x, y, sz * (breite(x) - 0.03)))


# --- Die Bucht ---

## 1 am Strand, 0 vor den Felsen
static func strand(a: float) -> float:
	return smoothstep(0.66, 0.5, absf(a + 1.5))


## Die Küste im Winkel a vom Wasser ins Land: [Abstand vom Ufer, Höhe über dem Meer]. Hinter dem Strand liegen Terrassen.
static func schnitt(a: float) -> Array:
	var h := klippe(a)
	var fels := [[-3.0, -3.0], [4.0, -1.0], [6.0, 0.3 * h], [6.4, 0.6 * h], [7.0, 0.92 * h], [9.0, h], [13.0, h + 0.8], [18.0, h + 1.8], [24.0, h + 3.2], [32.0, h + 5.5], [42.0, h + 9.0], [54.0, h + 13.0], [70.0, h + 18.0], [95.0, h + 23.0], [130.0, h + 21.0]]
	var sand := [[-12.0, -3.0], [-4.0, -0.7], [0.0, 0.1], [4.0, 0.7], [10.0, 1.5], [16.0, 2.3], [17.0, TERRASSEN[0][1]], [27.0, TERRASSEN[0][1] + 0.5], [28.0, TERRASSEN[1][1]], [38.0, TERRASSEN[1][1] + 0.5], [39.0, TERRASSEN[2][1]], [50.0, TERRASSEN[2][1] + 0.6], [51.0, TERRASSEN[3][1]], [66.0, TERRASSEN[3][1] + 2.0], [130.0, 39.0]]
	var t := strand(a)
	var ende := smoothstep(0.0, 0.5, minf(a - LAND_VON, LAND_BIS - a))  # die Landzungen laufen flach ins Meer aus
	var r := []
	for j in fels.size():
		r.append([lerpf(fels[j][0], sand[j][0], t), lerpf(lerpf(-3.4, fels[j][1], ende), sand[j][1], t)])
	return r


static func klippe(a: float) -> float:
	return 14.0 + 4.0 * sin(2.3 * a + 1.0) + 2.5 * sin(5.0 * a)


## Ort in Richtung a, d Meter hinter der Uferlinie, auf der Höhe y über dem Meer
static func _ufer(a: float, d: float, y: float) -> Vector3:
	var w := 3.0 * sin(3.0 * a + 0.6) + 2.0 * sin(7.0 * a)
	return Vector3(cos(a) * (76.0 + w + d), SEE + y, sin(a) * (56.0 + w + d))


## Meter am Ufer entlang je Winkel
func _strecke(a: float, d: float) -> float:
	return _ufer(a, d, 0.0).distance_to(_ufer(a + 0.02, d, 0.0)) / 0.02


func _am_hang(a: float, d: float) -> Vector3:
	var q := schnitt(a)
	for j in range(1, q.size() - 1):
		if d <= q[j + 1][0]:
			return _ufer(a, d, lerpf(q[j][1], q[j + 1][1], clampf(inverse_lerp(q[j][0], q[j + 1][0], d), 0.0, 1.0)))
	return _ufer(a, d, q[-1][1])


## Lage an der Küste: z zeigt zur Bucht, x am Ufer entlang
func _landlage(a: float, d: float, dreh := 0.0) -> Transform3D:
	var o := _am_hang(a, d)
	var am := _ufer(a + 0.02, d, 0.0) - _ufer(a - 0.02, d, 0.0)
	am.y = 0.0
	am = am.normalized()
	var n := Vector3(-am.z, 0, am.x)
	if n.dot(-o) < 0.0:
		n = -n
	return Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n) * Basis(Vector3.UP, dreh), o)


func _ferne() -> void:
	_felsen()
	_dorf()
	_strandgut()
	for k in 26:  # Zypressen oben auf den Felsen und am Hang
		var a := f.z(LAND_VON + 0.4, LAND_BIS - 0.35)
		_baum_spitz(fern, _am_hang(a, f.z(66.0, 90.0) if strand(a) > 0.1 else f.z(12.0, 55.0)) - Vector3(0, 0.3, 0), f.z(7.0, 12.0), true)
	for k in 30:  # Haine aus Pinien und Oliven, dazwischen Buschwerk und Felsbrocken
		var a := f.z(LAND_VON + 0.35, LAND_BIS - 0.3)
		var d := f.z(66.0, 100.0) if strand(a) > 0.1 else f.z(12.0, 85.0)
		for i in 4:
			_baum_fern(_am_hang(a + f.z(-0.05, 0.05), d + f.z(-4.0, 4.0)), f.z(0.8, 1.6))
		for i in 3:
			_polster(_am_hang(a + f.z(-0.07, 0.07), d + f.z(-7.0, 7.0)), f.z(0.9, 1.7))
	for k in 26:
		var a := f.z(LAND_VON + 0.4, LAND_BIS - 0.35)
		var d := f.z(68.0, 105.0) if strand(a) > 0.1 else f.z(16.0, 90.0)
		for i in 3:
			var g := f.z(1.2, 2.8) / (1.0 + i * 0.6)
			fern.lage = _landlage(a + i * 0.03, d + f.z(-2.0, 2.0), f.z(-0.8, 0.8))
			fern.stein("matt", Vector3(-g, -g, -g * 0.8), Vector3(g, g * f.z(0.5, 1.1), g * 0.8), STEIN.lerp(SAND, f.z(0.1, 0.3)), STEIN_OBEN, 0.1, 2, 0.15 * g)
	_tempel(-0.5, 20.0)
	for q: Array in [[34, 74, 2.7, 16.0], [-66, 46, 0.5, 14.0]]:
		_schiff(fern, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], SEE, q[1])), q[3], HOLZ, OCKER, 1.0)
	_leuchtturm(Vector3(92, SEE, 60))
	fern.lage = Transform3D.IDENTITY


## Klippen aus großen, behauenen Blöcken mit weichen Kanten, wie die Steine des alten Steinkreises
func _felsen() -> void:
	var a := LAND_VON + 0.1
	var k := 0
	while a < LAND_BIS - 0.06:
		var breit := fern.z(8.0, 12.5)
		var schritt := breit / _strecke(a, 0.0)
		var mitte := a + schritt * 0.5
		if strand(mitte) < 0.72:
			var ende := smoothstep(0.0, 0.5, minf(mitte - LAND_VON, LAND_BIS - mitte))
			var h := maxf(klippe(mitte) * ende, 2.5) * fern.z(0.9, 1.1) * (1.0 - 0.8 * strand(mitte))
			var ton := STEIN.lerp(SAND, fern.z(0.02, 0.16)).lightened(fern.z(0.0, 0.08))
			var vor := fern.z(-1.6, 1.4)
			var hier := _landlage(mitte, 5.0)
			hier.origin.y = SEE
			fern.lage = hier * Transform3D(Basis(Vector3.UP, fern.z(-0.12, 0.12)), Vector3(0, 0, 0))
			var teil := h if k % 3 == 1 or h < 7.0 else h * fern.z(0.45, 0.62)
			fern.stein("matt", Vector3(-breit * 0.54, -3.0, -7.0), Vector3(breit * 0.54, teil, 4.5 + vor), ton, STEIN_OBEN, 0.05, 2, 0.45)
			if teil < h:  # zweiter Block, zurückgesetzt und leicht verdreht
				fern.lage = hier * Transform3D(Basis(Vector3.UP, fern.z(-0.14, 0.14)), Vector3(fern.z(-0.8, 0.8), 0, 0))
				fern.stein("matt", Vector3(-breit * 0.5, teil - 0.5, -8.0), Vector3(breit * 0.5, h, 2.4 + vor), ton.lightened(0.05), STEIN_OBEN, 0.05, 2, 0.45)
				if k % 2 == 0:
					_polster(hier * Vector3(fern.z(-3, 3), teil + 0.1, 3.0 + vor), fern.z(1.2, 1.9))
			for q in 2:
				_polster(hier * Vector3(fern.z(-0.45, 0.45) * breit, h, 1.4 + vor - q * 2.5), fern.z(1.5, 2.6))
			fern.lage = hier * Transform3D(Basis(Vector3.UP, fern.z(-0.6, 0.6)), Vector3(fern.z(-4, 4), 0, 7.0 + vor))
			var g := fern.z(1.4, 3.0)  # abgestürzte Brocken im Wasser
			fern.stein("matt", Vector3(-g, -2.0, -g * 0.8), Vector3(g, g * fern.z(0.5, 1.1), g * 0.8), ton, STEIN_OBEN, 0.12, 2, 0.25)
		a += schritt
		k += 1
	# Felsentor im Wasser: zwei Pfeiler und ein Deckstein
	var tor := _landlage(TOR, -9.0, 0.35)
	tor.origin.y = SEE
	fern.lage = tor
	var c := STEIN.lerp(SAND, 0.06).lightened(0.04)
	fern.stein("matt", Vector3(-8.2, -3, -3.0), Vector3(-3.6, 11.0, 3.0), c, STEIN_OBEN, 0.05, 2, 0.4)
	fern.stein("matt", Vector3(3.4, -3, -2.6), Vector3(8.6, 10.6, 3.2), c.darkened(0.04), STEIN_OBEN, 0.05, 2, 0.4)
	fern.stein("matt", Vector3(-9.6, 10.6, -3.4), Vector3(9.8, 15.2, 3.4), c.lightened(0.04), STEIN_OBEN, 0.05, 2, 0.5)
	_polster(tor * Vector3(-4.0, 15.1, 0.0), 2.4)
	_polster(tor * Vector3(5.0, 15.1, 0.6), 1.8)
	fern.lage = Transform3D.IDENTITY


## Grünes Polster auf einem Felsen
func _polster(o: Vector3, g: float) -> void:
	fern.lage = Transform3D.IDENTITY
	fern.krone("blatt", o, Vector3(g * 1.4, g * 0.6, g * 1.2), 90, g * 0.36, BLATT_T, Color("8fbf46"), 0.2, true)


## Das Dorf steht auf vier Terrassen mit Stützmauern. Kein Haus gleicht dem anderen.
func _dorf() -> void:
	for r in 4:  # Stützmauern aus großen Steinen, dazwischen Treppen
		var d: float = [16.5, 27.5, 38.5, 50.5][r]
		var hoch: float = TERRASSEN[r][1]
		var unten: float = [2.2, TERRASSEN[0][1] + 0.4, TERRASSEN[1][1] + 0.4, TERRASSEN[2][1] + 0.5][r]
		var a := -1.5 - 0.6
		while a < -1.5 + 0.6:
			var breit := fern.z(2.6, 4.2)
			var schritt := breit / _strecke(a, d)
			var treppe := absf(a + schritt * 0.5 - (TERRASSEN[r][0] as float)) < 0.035
			var hier := _landlage(a + schritt * 0.5, d)
			hier.origin.y = SEE
			fern.lage = hier
			if treppe:
				var stufen := 7
				for k in stufen:
					var v := float(k) / stufen
					fern.quader("matt", Vector3(-breit * 0.5, unten - 0.6, -0.8), Vector3(breit * 0.5, lerpf(hoch + 0.05, unten, v), 0.5 + k * 0.5), KALK[1].lerp(STEIN, 0.4), STEIN_OBEN, 0.0, 0.05)
			else:
				var mittig := lerpf(unten - 0.6, hoch, fern.z(0.45, 0.6))
				var teil := fern.z(-0.3, 0.3)
				for q: Array in [[-breit * 0.5, teil * breit, unten - 0.8, mittig], [teil * breit, breit * 0.5, unten - 0.8, mittig], [-breit * 0.5, breit * 0.5, mittig, hoch + 0.25]]:
					fern.quader("matt", Vector3(q[0] + 0.02, q[2], -0.7), Vector3(q[1] - 0.02, q[3] - 0.02, 0.45 + fern.z(-0.1, 0.1)), STEIN.lerp(SAND, fern.z(0.25, 0.65)), STEIN_OBEN, 0.05, 0.08)
			a += schritt
	fern.lage = Transform3D.IDENTITY
	# [Winkel, Reihe, Vorrücken, Drehung, Art, Breite, Tiefe, Höhe, Farbe]
	var t := [Color("f2dcb8"), PUTZ, Color("eec48e"), Color("e9b494"), Color("f6efe0")]
	for q: Array in [
			[-2.01, 0, 0.5, 0.25, 0, 6.0, 5.0, 3.8, 1], [-1.86, 0, 0.0, -0.1, 1, 8.5, 5.4, 5.6, 2], [-1.70, 0, 1.0, 0.12, 3, 4.4, 4.6, 8.2, 4], [-1.42, 0, 0.0, 0.05, 2, 9.5, 5.2, 4.4, 0], [-1.25, 0, 0.8, -0.3, 0, 5.2, 4.6, 3.6, 3], [-1.09, 0, 0.0, 0.2, 1, 7.6, 5.4, 6.4, 1],
			[-1.95, 1, 0.0, 0.1, 1, 7.4, 5.2, 6.0, 3], [-1.79, 1, 0.6, -0.25, 0, 5.6, 5.0, 4.4, 0], [-1.61, 1, 0.0, 0.05, 2, 10.0, 5.4, 5.0, 1], [-1.36, 1, 0.5, 0.3, 3, 4.8, 4.8, 9.0, 2], [-1.22, 1, 0.0, -0.05, 1, 8.0, 5.6, 5.4, 4],
			[-1.88, 2, 0.3, 0.2, 2, 8.4, 5.2, 4.6, 4], [-1.70, 2, 0.0, -0.1, 1, 6.6, 5.2, 7.2, 1], [-1.52, 2, 0.8, 0.1, 0, 5.4, 5.0, 4.0, 2], [-1.40, 2, 0.0, 0.0, 4, 4.4, 4.4, 15.5, 1], [-1.27, 2, 0.4, -0.15, 2, 8.8, 5.4, 5.6, 3], [-1.10, 2, 0.0, 0.25, 0, 6.0, 5.0, 4.2, 0],
			[-1.80, 3, 0.0, -0.2, 0, 6.6, 5.4, 4.6, 0], [-1.62, 3, 0.4, 0.15, 1, 8.8, 5.8, 6.4, 4], [-1.30, 3, 0.0, 0.05, 1, 9.0, 5.8, 5.2, 1], [-1.16, 3, 0.6, -0.2, 3, 4.6, 4.6, 7.8, 2]]:
		var lage := _landlage(q[0], [22.5, 33.5, 45.0, 57.5][q[1]] - (q[2] as float), q[3])
		lage.origin.y -= 0.25
		_dorfhaus(lage, q[4], q[5], q[6], q[7], t[q[8]])
	for q: Array in [[-1.94, 0], [-1.57, 0], [-1.34, 0], [-1.17, 0], [-2.03, 1], [-1.70, 1], [-1.48, 1], [-1.12, 1], [-1.97, 2], [-1.79, 2], [-1.34, 2], [-1.19, 2], [-1.71, 3], [-1.46, 3], [-1.22, 3]]:
		var o := _am_hang(q[0], [23.0, 35.5, 47.0, 59.0][q[1]])
		if (q[1] + roundi(absf(q[0]) * 100.0)) % 2:
			_baum_spitz(fern, o, fern.z(7.0, 11.0), true)
		else:
			_baum_fern(o, fern.z(0.9, 1.25))
	for k in 46:  # Büsche und blühende Ranken an den Mauern
		var r := k % 4
		var a := -1.5 + fern.z(-0.54, 0.54)
		var o := _am_hang(a, [17.6, 28.6, 39.6, 51.6][r])
		var g := fern.z(0.7, 1.2)
		if k % 3 == 0:
			fern.krone("blatt", o + Vector3(0, 0.2, 0), Vector3(g * 1.5, g * 0.9, g), 60, g * 0.38, Color("a8264e"), Color("e0447a"), 0.7, true)
		else:
			fern.krone("blatt", o + Vector3(0, 0.3, 0), Vector3(g * 1.2, g * 0.8, g), 60, g * 0.4, BLATT_T, Color("86bf3e"), 0.4, true)


## Haus im Dorf. art: 0 klein, 1 mit Anbau, 2 mit Laube aus Bögen, 3 Wohnturm, 4 Glockenturm
func _dorfhaus(lage: Transform3D, art: int, b: float, t: float, h: float, farbe: Color) -> void:
	_hauskoerper(lage, b, t, h, farbe, art == 4)
	var hin := lage * Transform3D(Basis.IDENTITY, Vector3(0, 0, t * 0.5))
	var alt := f
	f = fern
	f.lage = hin
	var x := 0.0 if art in [3, 4] else b * (0.22 if roundi(b * 10.0) % 2 else -0.22)
	if art != 2:  # Tür mit Steinbogen
		fern.quader("matt", Vector3(x - 0.95, 0, -0.1), Vector3(x + 0.95, 2.75, 0.1), KALK[1].lerp(STEIN_OBEN, 0.5), STEIN_OBEN, 0.06, 0.06)
		fern.platt("matt", _torform(x, 0.6, 0.0, 2.35, 0.13), Vector3.BACK, HOLZ)
	else:  # Laube: drei dunkle Bögen, darüber ein schmales Dach
		for k in 3:
			var m := (k - 1) * b * 0.29
			fern.platt("matt", _torform(m, b * 0.11, 0.0, 2.6, 0.06), Vector3.BACK, Color("4a3f56"))
		fern.lage = hin
		_pultdach(-b * 0.5, b * 0.5, 0.0, 1.5, 2.9, 0.6, 2)
		for k in 4:
			var m := (k - 1.5) * b * 0.3
			fern.rohr("matt", [Vector3(m, 0, 1.25), Vector3(m, 2.9, 1.25)], [0.16, 0.14], 6, HOLZ, HOLZ)
	f = alt
	if art == 1:  # niedriger Anbau an der Seite
		var s := -signf(x)
		_hauskoerper(lage * Transform3D(Basis.IDENTITY, Vector3(s * (b * 0.5 + 1.4), 0, 0.5)), 3.6, t * 0.78, h * 0.56, farbe.lerp(PUTZ, 0.5), false)
	if art < 3:  # Schornstein
		fern.lage = lage
		fern.quader("matt", Vector3(b * 0.22, h + 0.2, -0.9), Vector3(b * 0.22 + 0.7, h + 2.1, -0.2), farbe, STEIN_OBEN, 0.03, 0.05)
	if art in [0, 1]:  # Ranke an der Hausecke
		fern.lage = hin
		var c: Array = [[Color("a8264e"), Color("e0447a")], [BLATT_T, Color("86bf3e")]][art]
		for k in 3:
			fern.krone("blatt", Vector3(-signf(x) * (b * 0.5 - 0.5), 0.7 + k * 1.1, 0.1), Vector3(0.7 - 0.12 * k, 0.75, 0.35), 18, 0.62, c[0], c[1], 0.7, true)
	fern.lage = Transform3D.IDENTITY


static func _torform(x: float, r: float, y0: float, y1: float, z: float) -> PackedVector3Array:
	var p := PackedVector3Array([Vector3(x - r, y0, z), Vector3(x + r, y0, z)])
	for i in 7:
		p.append(Vector3(x + cos(PI * i / 6.0) * r, y1 - r + sin(PI * i / 6.0) * r, z))
	return p


## Verputzter Körper mit Fensterreihen je Stockwerk, Steinsockel und Ziegeldach
func _hauskoerper(lage: Transform3D, b: float, t: float, h: float, farbe: Color, glocke: bool) -> void:
	fern.lage = lage
	var u := farbe.lerp(PUTZ_UNTEN, 0.6)
	for w in 4:
		var d := Vector3(cos(PI * 0.5 * w), 0, -sin(PI * 0.5 * w))
		var n := Vector3(sin(PI * 0.5 * w), 0, cos(PI * 0.5 * w))
		var hb := (b if w % 2 == 0 else t) * 0.5
		var m := n * (t if w % 2 == 0 else b) * 0.5
		var o := Vector3.UP * h
		var s := Vector3.UP * -1.5
		fern.tri("putz", m - d * hb + s, m + d * hb + s, m + d * hb + o, n, n, n, u, u, farbe)
		fern.tri("putz", m - d * hb + s, m + d * hb + o, m - d * hb + o, n, n, n, u, farbe, farbe)
		if w == 2:
			continue
		if glocke:  # offene Bögen in der Glockenstube
			var p := _torform(0, 0.95, h - 3.6, h - 0.6, 0.04)
			for i in p.size():
				p[i] = m + d * p[i].x + Vector3.UP * p[i].y + n * p[i].z
			fern.platt("matt", p, n, Color("3a3a4c"))
			continue
		var spalten := maxi(1, roundi(hb * 2.0 / 2.7))
		var stock := maxi(1, floori((h - 1.2) / 2.5))
		for i in spalten:
			for k in stock:
				if stock > 1 and k == 0 and w == 0 or fern.wuerfel.randf() < 0.16:
					continue
				var p := m + d * ((i + 0.5) / spalten - 0.5) * hb * 1.8 + Vector3.UP * (h - 1.75 - (stock - 1 - k) * 2.5) + n * 0.03
				var zu := fern.wuerfel.randf() < 0.3
				fern.platt("matt", PackedVector3Array([p - d * 0.38, p + d * 0.38, p + d * 0.38 + Vector3.UP * 1.05, p - d * 0.38 + Vector3.UP * 1.05]), n, LADEN if zu else Color("3a3a4c"))
				if not zu:
					for v: float in [-1.0, 1.0]:
						var e := p + d * v * 0.6 + n * 0.03
						fern.platt("matt", PackedVector3Array([e - d * 0.2, e + d * 0.2, e + d * 0.2 + Vector3.UP * 1.05, e - d * 0.2 + Vector3.UP * 1.05]), n, LADEN)
				fern.platt("matt", PackedVector3Array([p - d * 0.6 - Vector3.UP * 0.16, p + d * 0.6 - Vector3.UP * 0.16, p + d * 0.6 - Vector3.UP * 0.02, p - d * 0.6 - Vector3.UP * 0.02].map(func(v: Vector3) -> Vector3: return v + n * 0.05)), n, HOLZ)
	for s: float in [-1.0, 1.0]:  # Sockel aus einzelnen Steinen an den vorderen Ecken
		for k in 3:
			var g: float = [0.9, 0.55, 0.75][k]
			fern.quader("matt", Vector3(minf(s * (b * 0.5 + 0.06), s * (b * 0.5 - g)), -0.6 + k * 0.6, t * 0.5 - 0.4), Vector3(maxf(s * (b * 0.5 + 0.06), s * (b * 0.5 - g)), k * 0.6 - 0.03, t * 0.5 + 0.07), STEIN.lerp(SAND, 0.4), STEIN_OBEN, 0.03, 0.05)
	fern.dach(b + 0.9, t + 0.9, h + 0.03, 1.1 + b * 0.07, ZIEGEL.lerp(ZIEGEL_TIEF, fern.z(0.0, 0.25)), ZIEGEL_TIEF, HOLZ, true)


## Strand: nasser Saum und Schaum am Wasser, Steine, Gras, Ruderboote und ein Steg
func _strandgut() -> void:
	for reihe: Array in [[-0.9, 0.55, 0.0, 0.8], [-3.4, 0.35, 2.0, 0.45]]:  # Schaumlinien
		var alt := []
		for i in 141:
			var a := -1.5 + lerpf(-0.66, 0.66, i / 140.0)
			var welle: float = reihe[0] + 0.7 * sin(a * 47.0 + reihe[2]) + 0.4 * sin(a * 83.0)
			var dick: float = reihe[1] * (0.6 + 0.4 * sin(a * 61.0 + reihe[2]))
			var neu := [_ufer(a, welle, 0.05), _ufer(a, welle + dick, 0.05)]
			if i:
				fern.platt("matt", PackedVector3Array([alt[0], neu[0], neu[1], alt[1]]), Vector3.UP, Color("dff2ee"))
			alt = neu
	for k in 34:  # Steine, zu den Felsen hin mehr und größer
		var v := pow(fern.z(0.0, 1.0), 0.5) * (1.0 if k % 2 else -1.0)
		var g := fern.z(0.3, 0.7) + 1.3 * pow(absf(v), 4.0)
		fern.lage = _landlage(-1.5 + v * 0.5, fern.z(-1.0, 14.0), fern.z(-1.5, 1.5))
		fern.stein("matt", Vector3(-g, -0.4 * g, -g * 0.8), Vector3(g, g * fern.z(0.5, 0.9), g * 0.8), STEIN.lerp(SAND, fern.z(0.1, 0.35)), STEIN_OBEN, 0.12, 2, 0.1 * g)
	for k in 70:
		var a := -1.5 + fern.z(-0.6, 0.6)
		fern.lage = Transform3D.IDENTITY
		fern.grasbueschel("blatt", _am_hang(a, fern.z(10.5, 16.0)), 9, fern.z(0.7, 1.3), 0.5, Color("6f8a34"), Color("c4c95a"))
	for q: Array in [[-1.78, 4.5, 0.5, ZIEGEL], [-1.71, 5.5, 0.9, LADEN], [-1.08, 4.0, -0.6, LEINEN]]:
		_kahn(_landlage(q[0], q[1], q[2]), 5.6, q[3])
	# Steg mit Pfählen, Fässern und Kisten
	var steg := _landlage(-1.28, 5.0)
	steg.origin.y = SEE + 1.15
	fern.lage = steg
	for k in 44:
		var c := DIELE.lerp(DIELE_TIEF, fern.z(0.0, 0.8))
		var z := -3.0 + k * 0.6
		fern.koerper("matt", Form._quader(Vector3(-1.7 + fern.z(-0.1, 0.1), -0.14, z), Vector3(1.7 + fern.z(-0.1, 0.1), 0.0, z + 0.55)), 0.03, c, c.lightened(0.1))
	for k in 7:
		for s: float in [-1.0, 1.0]:
			fern.rohr("matt", [Vector3(s * 1.55, -5.0, -1.0 + k * 3.9), Vector3(s * 1.55, 0.9, -1.0 + k * 3.9)], [0.2, 0.18], 8, RUMPF_TIEF, RUMPF)
	var alt_f := f
	f = fern
	_holzkiste(Vector3(-1.4, 0, 18.0), Vector3(-0.3, 1.0, 19.1))
	_holzfass(steg * Transform3D(Basis.IDENTITY, Vector3(1.0, 0, 20.6)))
	_holzfass(steg * Transform3D(Basis.IDENTITY, Vector3(0.95, 0, 14.6)))
	f = alt_f
	_kahn(steg * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(3.4, -1.0, 12.0)), 5.6, ZIEGEL)
	fern.lage = Transform3D.IDENTITY


## Kleines Ruderboot
func _kahn(lage: Transform3D, lang: float, streif: Color) -> void:
	fern.lage = lage
	var n := 10
	var pkt := func(i: int, k: int, s: float) -> Vector3:
		var u := 2.0 * i / n - 1.0
		var v := k / 3.0
		return Vector3(u * lang * (0.42 + 0.08 * v), -0.1 + v * (0.75 + 0.35 * u * u), s * lang * 0.17 * (1.0 - pow(absf(u), 2.6)) * (0.45 + 0.55 * sqrt(v)))
	for s: float in [-1.0, 1.0]:
		for i in n:
			for k in 3:
				var q := [pkt.call(i, k, s), pkt.call(i + 1, k, s), pkt.call(i + 1, k + 1, s), pkt.call(i, k + 1, s)]
				var nn := Vector3(0.0, -0.3, s).normalized()
				var c: Color = [RUMPF, DIELE_TIEF, streif][k]
				fern.platt("matt", PackedVector3Array(q), nn, c)
				fern.platt("matt", PackedVector3Array(q.map(func(p: Vector3) -> Vector3: return p - nn * 0.07)), -nn, DIELE_TIEF)
			fern.balken("matt", pkt.call(i, 3, s), pkt.call(i + 1, 3, s), 0.14, 0.1, RUMPF)
	for x: float in [-0.2, 0.18]:
		fern.balken("matt", Vector3(x * lang, 0.42, -lang * 0.15), Vector3(x * lang, 0.42, lang * 0.15), 0.34, 0.07, DIELE)
	fern.platt("matt", PackedVector3Array([Vector3(-lang * 0.36, 0.1, -0.35), Vector3(lang * 0.36, 0.1, -0.35), Vector3(lang * 0.36, 0.1, 0.35), Vector3(-lang * 0.36, 0.1, 0.35)]), Vector3.UP, DIELE_TIEF)


## Kleiner heller Tempel mit rotem Dach auf den Felsen
func _tempel(a: float, d: float) -> void:
	fern.lage = _landlage(a, d) * Transform3D(Basis.IDENTITY, Vector3(0, -1.2, 0))
	for k in 3:
		fern.quader("matt", Vector3(-5.6 + 0.4 * k, 0.6 * k, -7.6 + 0.4 * k), Vector3(5.6 - 0.4 * k, 0.6 * k + 0.6, 7.6 - 0.4 * k), KALK[1].lerp(PUTZ, 0.6), PUTZ, 0.02, 0.05)
	fern.quader("matt", Vector3(-2.8, 1.8, -5.2), Vector3(2.8, 7.4, 4.0), KALK[1].lerp(PUTZ, 0.4), PUTZ, 0.02, 0.05)
	for x in 4:
		for z in 6:
			if x in [0, 3] or z in [0, 5]:
				var p := Vector3(-4.2 + x * 2.8, 1.8, -6.2 + z * 2.48)
				fern.rohr("matt", [p, p + Vector3(0, 5.6, 0)], [0.5, 0.4], 8, PUTZ, PUTZ)
	fern.quader("matt", Vector3(-4.9, 7.4, -6.9), Vector3(4.9, 8.4, 6.9), KALK[1].lerp(PUTZ, 0.6), PUTZ, 0.02, 0.05)
	fern.platt("matt", PackedVector3Array([Vector3(-5.1, 8.4, 6.8), Vector3(5.1, 8.4, 6.8), Vector3(0, 10.8, 6.8)]), Vector3.BACK, PUTZ)
	for s: float in [-1.0, 1.0]:
		fern.platt("matt", PackedVector3Array([Vector3(s * 5.4, 8.35, -7.2), Vector3(s * 5.4, 8.35, 7.2), Vector3(0, 11.0, 7.2), Vector3(0, 11.0, -7.2)]), Vector3(s * 0.45, 1, 0).normalized(), ZIEGEL)
	fern.lage = Transform3D.IDENTITY


## Baum am Hang mit runder, dichter Krone
func _baum_fern(o: Vector3, g: float) -> void:
	fern.lage = Transform3D.IDENTITY
	fern.rohr("matt", [o - Vector3(0, 0.3, 0), o + Vector3(0.1, 1.6, 0) * g, o + Vector3(-0.1, 3.2, 0) * g], [0.3 * g, 0.22 * g, 0.16 * g], 5, HOLZ, HOLZ)
	fern.krone("blatt", o + Vector3(0, 4.2, 0) * g, Vector3(2.4, 1.8, 2.3) * g, 105, 0.86 * g, BLATT_T, Color("8fb846"), 0.15, true)


## Land in Ringen um die Bucht: Sand mit nassem Saum, dahinter Wiese mit Sandflecken, unter den Felsen dunkler Stein
func _gelaende() -> void:
	var r := FastNoiseLite.new()
	r.seed = 3
	r.frequency = 0.05
	var n := 260
	var m := 38
	var netz := []
	for i in n + 1:
		var a := lerpf(LAND_VON, LAND_BIS, float(i) / n)
		var q := schnitt(a)
		var reihe := []
		for j in m:  # die 15 Punkte des Schnitts, dazwischen je nach Abstand weitere
			var v := float(j) / (m - 1) * (q.size() - 1)
			var k := mini(int(v), q.size() - 2)
			var d := lerpf(q[k][0], q[k + 1][0], v - k)
			reihe.append(_ufer(a, d, lerpf(q[k][1], q[k + 1][1], v - k) + (1.4 * r.get_noise_2d(a * 300.0, d * 2.0) * smoothstep(60.0, 90.0, d))))
		netz.append(reihe)
	var senk := func(i: int, j: int) -> Vector3:
		var d1: Vector3 = netz[mini(i + 1, n)][j] - netz[maxi(i - 1, 0)][j]
		var d2: Vector3 = netz[i][mini(j + 1, m - 1)] - netz[i][maxi(j - 1, 0)]
		var v := d1.cross(d2).normalized()
		return v if v.y > 0.0 else -v
	var farbe := func(i: int, j: int) -> Color:
		var p: Vector3 = netz[i][j]
		var t := strand(lerpf(LAND_VON, LAND_BIS, float(i) / n))
		var g := r.get_noise_2d(p.x, p.z) + 0.4 * r.get_noise_2d(p.x * 3.1, p.z * 3.1)
		var c := SAND.lerp(WEG, 0.35)
		c = c.lerp(Color("b08d62"), smoothstep(0.55, 0.1, p.y - SEE) * t)  # nasser Sand
		var v := float(j) / (m - 1) * 14.0
		c.a = clampf(0.5 + lerpf(0.4, lerpf(-0.45, 0.12, smoothstep(4.2, 6.2, v)) + 0.1 * smoothstep(12.0, 13.5, v), t) + g * 1.1, 0.0, 1.0)
		return c
	for i in n:
		var t := strand(lerpf(LAND_VON, LAND_BIS, (i + 0.5) / n))
		for j in m - 1:
			var q := [netz[i][j], netz[i + 1][j], netz[i + 1][j + 1], netz[i][j + 1]]
			if q.all(func(v: Vector3) -> bool: return v.y < SEE - 2.0):
				continue
			var ec := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			var no := ec.map(func(v: Array) -> Vector3: return senk.call(v[0], v[1]))
			if t < 0.5 and j < 13:  # hinter den Blöcken
				fern.tri("matt", q[0], q[1], q[2], no[0], no[1], no[2], STEIN.darkened(0.25), STEIN.darkened(0.25), STEIN.darkened(0.2))
				fern.tri("matt", q[0], q[2], q[3], no[0], no[2], no[3], STEIN.darkened(0.25), STEIN.darkened(0.2), STEIN.darkened(0.2))
				continue
			var fa := ec.map(func(v: Array) -> Color: return farbe.call(v[0], v[1]))
			fern.tri("boden", q[0], q[1], q[2], no[0], no[1], no[2], fa[0], fa[1], fa[2])
			fern.tri("boden", q[0], q[2], q[3], no[0], no[2], no[3], fa[0], fa[2], fa[3])
	_meer(SEE, Vector2(78, 58))
