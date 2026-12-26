extends "res://grafik/orte/hafen.gd"
## Segelschiff: eine riesige antike Galeere mit langen Ruderreihen, geschwungenem Heck und Rammsporn. Sie ankert in einer
## Bucht mit hellen Kalkfelsen, Grotte, Strand und Dorf. Links das Heck unter einem Ziegeldach, davor der Turm mit Zinnen,
## rechts der offene Bug, davor das verputzte Deckshaus. Auf dem erhöhten Deck in der Mitte stehen Mast und Zelthaus.

const DIELE := Color("d8a868")
const DIELE_TIEF := Color("b8844a")
const RUMPF := Color("8a5636")
const RUMPF_TIEF := Color("5c3826")
const KRUG := Color("c8673a")
const LADEN := Color("4fa08c")
const LEINEN := Color("f6ead0")
const WARM := Color("f6dcb0")
const SEE := -2.6
const HECK := 1.3
const MITTE := 2.2
const TRAUFE := 4.4  # Wandhöhe der Deckshäuser
## Umriss des Schiffs auf Höhe der Bordwand: [x, halbe Breite]
const UMRISS := [[-47.0, 0.0], [-46.0, 2.6], [-42.0, 6.8], [-34.5, 10.8], [-24.7, 13.3], [-11.6, 13.3], [-6.35, 15.3], [6.35, 15.3], [11.6, 13.3], [24.7, 13.3], [33.0, 11.0], [41.0, 7.2], [47.5, 3.0], [51.0, 0.0]]
const BRONZE := Color("b98a3c")
const FELS := Color("f6e3bd")
const LAND_VON := -3.72  # die Küste in Winkeln, dazwischen liegt nach vorn (+z) das offene Meer
const LAND_BIS := 0.62
const GROTTE := -2.62


func _stimmung() -> Dictionary:
	return {"hoch": -42.0, "seite": 28.0, "nebel_ab": 70.0, "nebel_bis": 420.0}


## Höhe der Bordwand: in der Mitte niedrig, zu den Enden steigt sie an, ganz hinten am höchsten
static func rand(x: float) -> float:
	var a := absf(x)
	var h := lerpf(1.5, 2.55, clampf((a - 12.6) / 6.5, 0.0, 1.0))
	if a > 24.7:
		h += pow((a - 24.7) / 24.0, 2.0) * (3.2 if x > 0.0 else 5.5)
	return h


## Halbe Breite des Rumpfs an der Stelle x
static func breite(x: float) -> float:
	for i in UMRISS.size() - 1:
		if x <= UMRISS[i + 1][0]:
			return lerpf(UMRISS[i][1], UMRISS[i + 1][1], inverse_lerp(UMRISS[i][0], UMRISS[i + 1][0], x))
	return 0.0


## So weit wölbt sich das Segel nach vorn. t: 0 oben, 1 unten, u: -1 bis 1 quer
static func bauch(t: float, u: float) -> float:
	return sin(clampf(t, 0.0, 1.0) * PI * 0.86) * 1.5 * (1.0 - 0.55 * u * u)


func _kasten(art: String, a: Vector3, b: Vector3, _i: int) -> void:
	f.lage = _b.lage
	var m := (a + b) * 0.5
	match art:
		"heck":
			_podest(a, b, [3 if m.x > 0.0 else 1], 2)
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
			if a.y > 1.0:
				_kajuete(a, b)
			else:
				_deckshaus(a, b)
		"ballen":
			_ballen(a, b)
		"zinne":
			f.quader("matt", a, b, STEIN.lerp(SAND, f.z(0.35, 0.6)), STEIN_OBEN, 0.012, 0.03)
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
			if weit.is_valid() and minf(absf(u0), absf(u1)) > 13.1:  # an der Schräge schräg abgeschnitten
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


## Pfeiler aus großen, behauenen Steinen mit Deckplatte. Oben wächst es, daran sind die Taue des Mastes fest.
func _pfeiler(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	_glatt("matt", a + Vector3(0.14, 0, 0.14), b - Vector3(0.14, 0.2, 0.14), STEIN.darkened(0.45), STEIN.darkened(0.35))
	var y := a.y
	var i := wuerfel(2)
	var oben := b.y - 0.26
	while y < oben - 0.01:
		var h := f.z(0.46, 0.68)
		if oben - y - h < 0.4:
			h = oben - y
		var teil := f.z(0.38, 0.62)
		var ax := 0 if i % 2 else 2
		for k in 2:  # je Lage zwei Steine, abwechselnd längs und quer
			var u := Vector3(a.x, y, a.z)
			var o := Vector3(b.x, y + h - 0.008, b.z)
			if k == 0:
				o[ax] = lerpf(a[ax], b[ax], teil) - 0.005
			else:
				u[ax] = lerpf(a[ax], b[ax], teil) + 0.005
			f.stein("matt", u, o, STEIN.lerp(SAND, f.z(0.3, 0.6)), STEIN_OBEN, 0.03, 2, 0.035)
		y += h
		i += 1
	f.stein("matt", Vector3(a.x - 0.05, oben, a.z - 0.05), Vector3(b.x + 0.05, b.y, b.z + 0.05), STEIN.lerp(SAND, 0.4), STEIN_OBEN, 0.03, 2, 0.04)
	var nr := absi(roundi(m.x * 3.0 + m.z * 7.0))
	_busch(Vector3(m.x, b.y - 0.06, m.z), 0.5, [Color.TRANSPARENT, ROT[1], WEISS[1]][nr % 3])
	if nr % 3 == 1 and absf(m.x) > 10.0:
		return
	var hin := f.lage
	var s := 0 if m.z > 0.0 else 2  # Ranke an der Seite zur Bordwand
	f.lage = _seite(a, b, s)[0]
	_ranke([Vector3(-0.3, 5.1, 0), Vector3(-0.1, 4.2, 0), Vector3(0.15, 3.3, 0), Vector3(0.05, 2.5 if absf(m.x) > 10.0 else 2.0, 0)], 0.2, _bluehen(m.x, nr), 9.0, false)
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

## Am Bug ein verputztes Deckshaus mit Ziegeldach, am Heck ein Turm aus Quadern. Seine Zinnen stehen in den Kartendaten.
func _deckshaus(a: Vector3, b: Vector3) -> void:
	var hin := f.lage
	var putz := WARM
	var turm := a.x < 0.0
	if turm:
		_glatt("matt", a + Vector3(0.24, 0, 0.24), b - Vector3(0.24, 0.05, 0.24), STEIN.darkened(0.45), STEIN.darkened(0.08))
	var innen := 1 if a.x < 0.0 else 3  # diese Seite schaut zum erhöhten Deck
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
		if turm:
			_quaderwand(l if s % 2 == 0 else l - 0.3, TRAUFE)
		else:
			_lochwand(-l + 0.04, l - 0.04, 0.0, TRAUFE, 0.2, [], putz.lerp(PUTZ_UNTEN, 0.6), putz, putz)
		if s == innen:
			var tor := [0.0, 1.25, MITTE, MITTE + 1.75, 0.55, "tor"]
			_bogentuer(tor, MITTE, 0.135, 5, HOLZ)
			_steinbogen(tor, MITTE, 0.2, 0.24)
		elif s % 2:
			var tor := [0.0, 1.3, 0.0, 2.05, 0.6, "tor"]
			_bogentuer(tor, 0.01, 0.135, 5, HOLZ)
			_steinbogen(tor, 0.0, 0.2, 0.26)
			for x: float in [-1.35, 1.35]:
				_fenster([x, 0.72, 2.75, 3.65, 0.0, "blind"], 0.2, LADEN, 0, true)
		else:  # innen liegt die Treppe vor der Wand, die Tür sitzt weiter außen
			var aussen := signf(a.x) * (1.0 if s == 0 else -1.0)
			var tor := [aussen * 1.75, 1.25, 0.0, 1.95, 0.58, "tor"]
			_bogentuer(tor, 0.01, 0.135, 5, HOLZ)
			_steinbogen(tor, 0.0, 0.2, 0.26)
			for x: float in [1.75, -1.75]:
				var fe := [aussen * x, 0.85, 2.85, 3.8, 0.0, "blind"]
				_fenster(fe, 0.2, LADEN, 0, true)
				_blumenkasten(aussen * x, 2.77, s + (0 if a.x > 0.0 else 1))
			var nr := s / 2 + (0 if a.x < 0.0 else 1)
			_ranke([Vector3(aussen * 3.0, 0.0, 0.1), Vector3(aussen * 2.95, 1.6, 0.1), Vector3(aussen * 2.85, 3.0, 0.1), Vector3(aussen * 1.9, 4.15, 0.1), Vector3(aussen * 0.2, 4.2, 0.1)], 0.2, _bluehen(a.x, nr), 9.0)
	f.lage = hin
	if turm:
		return
	for e: Array in [[b.x, b.z, 1, 1], [b.x, a.z, 1, -1], [a.x, b.z, -1, 1], [a.x, a.z, -1, -1]]:
		_ecken(Vector3(e[0], 0, e[1]), Vector2(e[2], e[3]), 0.0, TRAUFE - 0.12)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, 0, 0))
	f.dach(b.x - a.x + 0.5, b.z - a.z + 0.5, TRAUFE, 1.05, ZIEGEL, ZIEGEL_TIEF, HOLZ)
	f.lage = hin


## Ecksteine eines geschlossenen Hauses: je Lage ein Stein, abwechselnd zur einen und zur anderen Seite länger
func _ecken(o: Vector3, aussen: Vector2, y0: float, y1: float) -> void:
	var y := y0
	var i := wuerfel(2)
	while y < y1 - 0.15:
		var h := minf(f.z(0.28, 0.42), y1 - y)
		if y < 1.0 or f.wuerfel.randf() < 0.8:
			var a := o + Vector3(aussen.x * 0.05, 0, aussen.y * 0.05)
			var b := o - Vector3(aussen.x * (0.62 if i % 2 else 0.34) * f.z(0.85, 1.15), 0, aussen.y * (0.34 if i % 2 else 0.62) * f.z(0.85, 1.15))
			f.quader("matt", Vector3(minf(a.x, b.x), y, minf(a.z, b.z)), Vector3(maxf(a.x, b.x), y + h - 0.008, maxf(a.z, b.z)), STEIN.lerp(SAND, f.z(0.35, 0.6)), STEIN_OBEN, 0.02, 0.025)
		y += h
		i += 1


## Lagen aus großen Quadern, 0,3 m tief. Die Vorderseite liegt bei z = 0,1 wie bei den verputzten Wänden.
func _quaderwand(l: float, hoch: float) -> void:
	var lagen := roundi(hoch / 0.6)
	for i in lagen:
		var x := -l
		while x < l - 0.01:
			var x1 := x + (f.z(0.75, 1.25) if x > -l or i % 2 else 0.55)
			if l - x1 < 0.5:
				x1 = l
			f.quader("matt", Vector3(x + 0.005, hoch * i / lagen, -0.2), Vector3(x1 - 0.005, hoch * (i + 1) / lagen - 0.01, 0.1), STEIN.lerp(SAND, f.z(0.3, 0.65)), STEIN_OBEN, 0.014, 0.028)
			x = x1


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


## Langes Ziegeldach über dem Heck, von unten sieht man die Balken
func _heckdach(a: Vector3, b: Vector3) -> void:
	_decke(a, b)
	_glatt("matt", a + Vector3(0, 0.04, 0), b - Vector3(0.05, 0.04, 0), RUMPF_TIEF, RUMPF_TIEF)
	for k in 14:
		var z := lerpf(a.z + 0.3, b.z - 0.3, k / 13.0)
		_block(Vector3(a.x, a.y - 0.08, z - 0.09), Vector3(b.x - 0.04, a.y + 0.05, z + 0.09), RUMPF, RUMPF.lightened(0.1), 0.02)
	var hin := f.lage
	f.lage = hin * _seite(a, b, 1)[0]
	_block(Vector3(-12.98, -0.06, -0.1), Vector3(12.98, 0.262, 0.03), RUMPF, RUMPF.lightened(0.12), 0.03)
	for s: float in [1.0, -1.0]:  # vorn und hinten je eine Dachfläche, der First liegt über der Mitte
		f.lage = hin * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(-21.85, 0, 0))
		_pultdach(-13.2, 13.2, 0.0, 2.65, 4.6, 0.75, 4)
		f.platt("matt", PackedVector3Array([Vector3(-13.15, 4.55, 0), Vector3(-13.15, 4.55, 2.6), Vector3(-13.15, 5.32, 0)]), Vector3.LEFT, PUTZ)
		f.platt("matt", PackedVector3Array([Vector3(13.15, 4.55, 0), Vector3(13.15, 4.55, 2.6), Vector3(13.15, 5.32, 0)]), Vector3.RIGHT, PUTZ)
	f.lage = hin
	f.balken("matt", Vector3(-21.85, 5.45, -13.3), Vector3(-21.85, 5.45, 13.3), 0.3, 0.16, ZIEGEL.darkened(0.08), Vector3.UP, 0.04)


## Häuschen auf dem Heckdach, wie der Turm eines Landhauses
func _kajuete(a: Vector3, b: Vector3) -> void:
	var hin := f.lage
	var o := a.y + 1.75
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, -a.y, -0.1))
		_lochwand(-l + (0.02 if s % 2 else 0.0), l - (0.02 if s % 2 else 0.0), a.y, o, 0.2, [], PUTZ, PUTZ, PUTZ)
		for x: float in ([-2.2, 0.0, 2.2] if s % 2 else [0.0]):
			_fenster([x, 0.75, a.y + 0.7, a.y + 1.45, 0.0, "blind"], 0.2, LADEN, 0, true)
	f.lage = hin
	for e: Array in [[b.x, b.z, 1, 1], [b.x, a.z, 1, -1], [a.x, b.z, -1, 1], [a.x, a.z, -1, -1]]:
		_ecken(Vector3(e[0], 0, e[1]), Vector2(e[2], e[3]), a.y, o - 0.12)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, 0, 0))
	f.dach(b.x - a.x + 0.6, b.z - a.z + 0.6, o, 0.85, ZIEGEL, ZIEGEL_TIEF, HOLZ)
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
	f.dreh("matt", [Vector2(0.2, -0.2), Vector2(0.34, -0.1), Vector2(0.34, 0.06), Vector2(0.12, 0.14), Vector2(0.24, 0.34), Vector2(0.0, 0.75)], 12, [HOLZ])
	f.lage = Transform3D.IDENTITY
	var rah := m + Vector3(0.5, 14.75, 0)
	f.rohr("matt", [rah + Vector3(0, 0.3, -10.2), rah + Vector3(0, 0, -5), rah, rah + Vector3(0, 0, 5), rah + Vector3(0, 0.3, 10.2)], [0.08, 0.16, 0.2, 0.16, 0.08], 8, hell, hell)
	_segel(rah, 9.0, 6.2)
	for s: float in [-1.0, 1.0]:  # Schoten
		f.rohr("matt", [rah + Vector3(0.3, -6.3, s * 8.9), Vector3(-10.0, 1.5, s * 13.72)], [0.035, 0.035], 4, SEIL.darkened(0.2), SEIL)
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
	_rumpf()
	_ruder()
	_vorschiff()
	_heckzier()
	_deko()
	_ferne()


func _hauptdeck() -> void:
	for q: Array in [[-24.6, -13.1, 13.1, -11.6, -13.1, 13.1], [-11.6, -13.1, 13.1, -6.35, -15.1, 15.1], [-6.35, -15.1, 15.1, 6.35, -15.1, 15.1], [6.35, -15.1, 15.1, 11.6, -13.1, 13.1], [11.6, -13.1, 13.1, 24.6, -13.1, 13.1]]:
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
			f.balken("matt", a - Vector3(0, 0.08, 0), b - Vector3(0, 0.14, 0), 0.06, 0.26, RUMPF, Vector3.UP, 0.015)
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
	var zahl := roundi(l / 0.5)
	for i in zahl:
		var x0 := l * i / zahl
		var x1 := l * (i + 1) / zahl
		var p := a + d * (x0 + x1) * 0.5
		var fuss := HECK - 0.1 if absf(p.x) > 19.1 else -0.1
		var h: float = minf(oben.call(x0), oben.call(x1))
		var ton := DIELE_TIEF.lerp(RUMPF, 0.35).darkened(f.z(0.0, 0.08))
		_block(Vector3(minf(vor * x0, vor * x1) + 0.006, fuss, -0.12), Vector3(maxf(vor * x0, vor * x1) - 0.006, h + 0.03, -f.z(0.004, 0.02)), ton, ton.lightened(0.1), 0.014)
		var dunkel := PackedVector3Array([Vector3(vor * x0, fuss, -0.1), Vector3(vor * x1, fuss, -0.1), Vector3(vor * x1, h, -0.1), Vector3(vor * x0, h, -0.1)])
		f.platt("matt", dunkel, Vector3.BACK, RUMPF_TIEF.darkened(0.3))
		if i % 5 == 0:  # Spant
			_block(Vector3(vor * x0 - 0.08, fuss, -0.08), Vector3(vor * x0 + 0.08, h + 0.02, 0.03), RUMPF, RUMPF.lightened(0.15), 0.02)
	if hoch:
		f.lage = Transform3D.IDENTITY
		return
	var farbe := RUMPF.lightened(0.05)
	var teile := maxi(1, roundi(l / 1.6))
	for i in teile:
		var x0 := l * i / teile
		var x1 := l * (i + 1) / teile
		var u := Vector3(vor * x0, oben.call(x0) + 0.06, -0.15)
		var o := Vector3(vor * x1, oben.call(x1) + 0.06, -0.15)
		f.balken("matt", u - (o - u).normalized() * 0.01, o + (o - u).normalized() * 0.01, 0.42, 0.13, RUMPF.lightened(0.08), Vector3.UP, 0.03)
		f.balken("matt", u + Vector3(0, -0.28, 0.17), o + Vector3(0, -0.28, 0.17), 0.05, 0.2, farbe.darkened(f.z(0, 0.05)), Vector3.UP, 0.012)
	f.lage = Transform3D.IDENTITY


## Verputzte Rückwand unter dem Heckdach mit runden Türen und Fensterläden
func _heckwand() -> void:
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-24.4, 0, 0))
	var vorn := Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
	f.lage = f.lage * vorn
	_lochwand(-13.05, 13.05, HECK - 0.05, 4.4, 0.2, [], PUTZ.lerp(PUTZ_UNTEN, 0.6), PUTZ, PUTZ)
	for x: float in [-10.2, -3.4, 3.4, 10.2]:
		var tor := [x, 1.35, HECK, HECK + 2.1, 0.62, "tor"]
		_bogentuer(tor, HECK + 0.01, 0.135, 5, HOLZ)
		_steinbogen(tor, HECK, 0.2, 0.26)
	for x: float in [-6.8, 0.0, 6.8]:
		_fenster([x, 1.0, HECK + 1.15, HECK + 2.15, 0.0, "blind"], 0.2, LADEN, 0, true)
		_blumenkasten(x, HECK + 1.06, 1 + absi(int(x)) % 2)
	for q: Array in [[-8.6, FLIEDER], [1.7, EFEU], [8.4, FLIEDER]]:
		var x: float = q[0]
		_ranke([Vector3(x, HECK, 0.1), Vector3(x + 0.05, HECK + 1.3, 0.1), Vector3(x - 0.1, HECK + 2.5, 0.1), Vector3(x + 0.9, HECK + 2.9, 0.1)], 0.18, q[1], 9.0)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[-24.1, 12.7, 0.8], [-24.12, -12.7, 0.85], [-24.12, 5.0, 0.75], [-24.12, -1.9, 0.7]]:  # Krüge dicht an der Wand
		_krug(Vector3(q[0], HECK, q[1]), q[2], KRUG.lerp(Color("d98a4e"), f.z(0, 0.6)))


## Außenseite: Plankengänge vom Rand bis unter die Wasserlinie
func _rumpf() -> void:
	var reihen := 8
	var pkt := func(i: int, k: int, s: float) -> Vector3:
		var q: Array = UMRISS[i]
		var v := float(k) / reihen  # 0 oben, 1 unten
		var eng := 1.0 - 0.2 * v * v
		var h: float = rand(q[0]) if q[0] > -24.6 or q[0] < -24.8 else 2.55
		return Vector3(q[0] * (1.0 - 0.13 * v * v), lerpf(h, SEE - 0.8, v), s * q[1] * eng)
	var toene := [RUMPF.lightened(0.12), ZIEGEL.lerp(RUMPF, 0.3), ZIEGEL.lerp(RUMPF, 0.4), RUMPF, RUMPF, RUMPF_TIEF.lightened(0.05), RUMPF_TIEF, RUMPF_TIEF]
	for s: float in [-1.0, 1.0]:
		for i in UMRISS.size() - 1:
			for k in reihen:
				var q := [pkt.call(i, k, s), pkt.call(i + 1, k, s), pkt.call(i + 1, k + 1, s), pkt.call(i, k + 1, s)]
				var nn: Vector3 = ((q[2] - q[0]) as Vector3).cross(q[3] - q[1]).normalized()
				if nn.dot(((q[0] + q[2]) * 0.5) * Vector3(0.2, 0, 1)) < 0.0:
					nn = -nn
				var c: Color = toene[k]
				f.platt("matt", PackedVector3Array(q), nn, c.darkened(f.z(0.0, 0.05)))
				if k < 4 and maxf(absf(q[0].x), absf(q[1].x)) > 25.0:  # hinter den Enden sieht man auch die Innenseite
					f.platt("matt", PackedVector3Array(q.map(func(p: Vector3) -> Vector3: return p - nn * 0.12)), -nn, DIELE_TIEF)
				if k in [1, 2, 5]:
					f.balken("matt", q[0], q[1], 0.16, 0.18, RUMPF_TIEF.lightened(0.1))
			var q0: Vector3 = pkt.call(i, 0, s)
			var q1: Vector3 = pkt.call(i + 1, 0, s)
			if maxf(absf(q0.x), absf(q1.x)) > 25.0:
				f.balken("matt", q0, q1, 0.34, 0.16, RUMPF.lightened(0.1), Vector3.UP, 0.03)
				_gitter(q0, q1)
	f.lage = Transform3D.IDENTITY


## Schmales Geländer aus gekreuzten Latten auf der Bordwand der beiden Enden
func _gitter(a: Vector3, b: Vector3) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 1.5))
	var h := Vector3(0, 0.95, 0)
	for i in n:
		var u := a.lerp(b, float(i) / n)
		var v := a.lerp(b, float(i + 1) / n)
		f.balken("matt", u, u + h, 0.1, 0.1, RUMPF, Vector3.RIGHT, 0.0)
		f.balken("matt", u + h * 0.08, v + h * 0.94, 0.045, 0.07, DIELE_TIEF)
		f.balken("matt", u + h * 0.94, v + h * 0.08, 0.055, 0.06, DIELE_TIEF)
		f.balken("matt", u + h, v + h, 0.12, 0.09, DIELE, Vector3.UP, 0.02)


## Zwei Ruderreihen auf jeder Seite, die Blätter stehen im Wasser
func _ruder() -> void:
	for s: float in [-1.0, 1.0]:
		for reihe in 2:
			for k in 33:
				var x := -33.0 + k * 2.0 + reihe * 0.9
				var o := Vector3(x, 0.45 - reihe * 0.9, s * (breite(x) - 0.35))
				var u := Vector3(x - 2.6, SEE - 0.25, s * (breite(x) + 9.2 - reihe * 1.9)) + Vector3(f.z(-0.15, 0.15), 0, f.z(-0.2, 0.2))
				f.rohr("matt", [o, u], [0.075, 0.06], 5, DIELE, DIELE)
				f.balken("matt", o.lerp(u, 0.84), u, 0.42, 0.07, RUMPF.lightened(0.1), Vector3.UP, 0.0)


## Vor der Bugwand: Vormast mit kleinem Segel, geschwungener Steven und Rammsporn. Hier kommt niemand hin.
func _vorschiff() -> void:
	var y := 2.0
	_enddeck(24.5, 48.6, y)
	var hell := DIELE_TIEF.lerp(RUMPF, 0.3)
	f.rohr("matt", [Vector3(44.6, SEE - 0.6, 0), Vector3(48.4, 0.6, 0), Vector3(51.0, 5.2, 0), Vector3(52.3, 8.4, 0), Vector3(52.0, 10.8, 0), Vector3(50.4, 12.0, 0), Vector3(48.8, 11.4, 0), Vector3(48.7, 10.2, 0), Vector3(49.6, 9.9, 0)], [0.75, 0.7, 0.55, 0.45, 0.38, 0.32, 0.27, 0.22, 0.14], 10, RUMPF, RUMPF.lightened(0.2))
	f.rohr("matt", [Vector3(43.0, SEE + 0.1, 0), Vector3(48.5, SEE + 0.15, 0), Vector3(53.6, SEE + 0.4, 0)], [1.3, 0.9, 0.45], 10, RUMPF_TIEF, RUMPF)
	for k: float in [-0.5, 0.15, 0.8]:  # drei Klingen aus Bronze
		f.balken("matt", Vector3(50.4, SEE + 0.3 + k * 0.7, 0), Vector3(55.0, SEE + 0.45 + k, 0), 1.7, 0.2, BRONZE, Vector3.UP, 0.05)
	f.balken("matt", Vector3(50.6, SEE + 0.4, 0), Vector3(54.4, SEE + 0.5, 0), 0.4, 1.7, BRONZE.darkened(0.1), Vector3.UP, 0.05)
	f.rohr("matt", [Vector3(32.0, y - 0.1, 0), Vector3(43.5, 12.6, 0)], [0.3, 0.17], 10, hell, hell.lightened(0.1))  # Vormast
	var rah := Vector3(42.9, 11.6, 0)
	f.rohr("matt", [rah - Vector3(0, 0, 4.4), rah, rah + Vector3(0, 0, 4.4)], [0.07, 0.13, 0.07], 7, hell, hell)
	_segel(rah, 3.9, 4.6)
	for s: float in [-1.0, 1.0]:
		f.rohr("matt", [rah + Vector3(0.2, -4.6, s * 3.8), Vector3(36.0, rand(36.0), s * (breite(36.0) - 0.2))], [0.03, 0.03], 4, SEIL.darkened(0.2), SEIL)
		f.rohr("matt", [Vector3(43.3, 12.3, 0), Vector3(29.0, rand(29.0) + 0.1, s * (breite(29.0) - 0.2))], [0.03, 0.03], 4, SEIL.darkened(0.2), SEIL)
	for q: Array in [[Vector3(25.6, y, 3.4), Vector3(27.4, y + 1.7, 5.2)], [Vector3(25.7, y, 5.4), Vector3(26.9, y + 1.1, 6.6)], [Vector3(25.5, y, -6.8), Vector3(27.5, y + 1.5, -4.8)]]:
		_holzkiste(q[0], q[1])
	for q: Array in [[Vector3(27.9, y, -1.2), 1.0], [Vector3(29.0, y, 3.6), 1.1], [Vector3(29.0, y, -4.9), 0.9]]:
		f.lage = Transform3D(Basis.IDENTITY, q[0])
		for k in 5:  # aufgeschossenes Tau
			var r: float = q[1] * (0.75 - 0.03 * k)
			f.dreh("matt", [Vector2(r - 0.13, 0.13 * k), Vector2(r, 0.13 * k + 0.02), Vector2(r, 0.13 * k + 0.11), Vector2(r - 0.13, 0.13 * k + 0.13)], 16, [SEIL.darkened(0.12), SEIL.darkened(0.06), SEIL])
	f.lage = Transform3D.IDENTITY
	for q: Array in [[25.7, 8.3, 0.75, 1], [25.6, 1.6, 0.6, 0], [25.6, -2.6, 0.65, 1], [25.7, -8.7, 0.7, 2]]:
		_topf(Vector3(q[0], y, q[1]), 0.55)
		_busch(Vector3(q[0], y + 0.65, q[1]), q[2], [Color.TRANSPARENT, ROT[1], WEISS[1]][q[3]])


## Großer Kübel aus gebranntem Ton
func _topf(o: Vector3, r: float) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, o)
	var c := KRUG.lerp(Color("d98a4e"), f.z(0, 0.5))
	f.dreh("matt", [Vector2(r * 0.62, 0), Vector2(r * 0.95, r * 1.05), Vector2(r * 1.08, r * 1.05), Vector2(r * 1.08, r * 1.3), Vector2(r * 0.92, r * 1.3), Vector2(r * 0.88, r * 1.15), Vector2(0, r * 1.15)], 14, [c, c, c.lightened(0.05), c.lightened(0.1), c.darkened(0.2), Color("5a4030")])
	f.lage = alt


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


## Hinter dem Heck: hoch geschwungener Achtersteven, Zelt und zwei Steuerruder
func _heckzier() -> void:
	_enddeck(-45.6, -24.7, 3.0)
	f.platt("matt", PackedVector3Array([Vector3(-24.72, 2.9, -13.3), Vector3(-24.72, 2.9, 13.3), Vector3(-24.72, 4.6, 13.3), Vector3(-24.72, 4.6, -13.3)]), Vector3.LEFT, RUMPF)
	for k in 5:  # fünf Bohlen laufen vom Steven hoch und fächern sich über dem Heck auf
		var v := k - 2.0
		var bogen := [Vector3(-42.4, SEE - 0.4, 0), Vector3(-45.6, 1.6, v * 0.16), Vector3(-47.6, 6.0, v * 0.22), Vector3(-48.3, 9.6, v * 0.24), Vector3(-47.6 + 0.1 * k, 12.4 - 0.1 * k, v * 0.24), Vector3(-45.6 + 0.2 * k, 14.2 - 0.35 * k, v * 0.24), Vector3(-43.2 + 0.2 * k, 14.9 - 0.65 * k, v * 0.26), Vector3(-41.2 + 0.2 * k, 16.0 - 0.95 * k, v * 0.3)]
		f.rohr("matt", bogen, [0.5, 0.44, 0.38, 0.35, 0.33, 0.31, 0.27, 0.1], 8, RUMPF, DIELE_TIEF)
	f.lage = Transform3D(Basis.IDENTITY, Vector3(-35.6, 3.0, 0))  # Zelt des Steuermanns
	_glatt("matt", Vector3(-4.6, 0, -2.9), Vector3(4.6, 1.3, 2.9), LEINEN.darkened(0.12), LEINEN.darkened(0.04))
	_tonne(4.75, 3.05, 1.28, 1.7)
	f.lage = Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:
		var o := Vector3(-35.4, 4.6, s * 11.0)
		var u := Vector3(-39.0, SEE - 0.8, s * 13.0)
		f.rohr("matt", [o, u], [0.16, 0.2], 7, DIELE_TIEF, DIELE_TIEF)
		f.balken("matt", o.lerp(u, 0.52), u, 1.5, 0.16, RUMPF, Vector3(0, 0, s), 0.04)
	for s: float in [-1.0, 1.0]:  # Seitenwand des Hecks von außen
		f.platt("matt", PackedVector3Array([Vector3(-24.7, 2.4, s * 13.3), Vector3(-19.1, 2.4, s * 13.3), Vector3(-19.1, 4.6, s * 13.3), Vector3(-24.7, 4.6, s * 13.3)]), Vector3(0, 0, s), RUMPF.lightened(0.1))
		f.balken("matt", Vector3(-24.75, 4.5, s * 13.2), Vector3(-19.0, 4.5, s * 13.2), 0.3, 0.2, RUMPF)
		f.platt("matt", PackedVector3Array([Vector3(-19.1, 2.3, s * 13.0), Vector3(-19.1, 2.3, s * 13.3), Vector3(-19.1, 4.6, s * 13.3), Vector3(-19.1, 4.6, s * 13.0)]), Vector3.RIGHT, RUMPF)


## Alles hängt an Wänden, über den Köpfen oder liegt außerhalb. Nichts ist im Weg.
func _deko() -> void:
	for q: Array in [[11.2, 3.0, FLIEDER], [-11.0, 3.2, FLIEDER], [1.4, 3.4, EFEU], [-4.8, 2.2, FLIEDER]]:  # vom Heckdach
		f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-19.27, 4.55, q[0]))
		var l: float = q[1]
		_ranke([Vector3(-l * 0.5, 0.05, 0), Vector3(0, -0.05, 0), Vector3(l * 0.5, 0.05, 0)], 0.2, q[2], 8.0, false)
	for sz: float in [-1.0, 1.0]:  # über der Kappe der Bordwand
		for q: Array in [[-15.4, 13.0, 2.6, 0], [-3.4, 15.0, 3.4, 1], [2.6, 15.0, 2.4, 0], [14.6, 13.0, 3.0, 0], [21.4, 13.0, 3.2, 1]]:
			var x: float = q[0]
			var h := rand(x) + 0.02
			f.lage = Transform3D(Basis(Vector3.UP, 0.0 if sz < 0.0 else PI), Vector3(x, h, sz * (q[1] as float) - sz * 0.02))
			var l: float = q[2]
			_ranke([Vector3(-l * 0.5, 0, -0.05), Vector3(0, -0.12, 0), Vector3(l * 0.5, 0, -0.05)], 0.15, _bluehen(x, q[3]), 7.0, false)
	for q: Array in [[8.0, 3.4, 0], [-1.0, 2.6, 1], [-8.6, 3.0, 0]]:  # an der Bugwand
		f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(24.42, rand(20.0), q[0]))
		var l: float = q[1]
		_ranke([Vector3(-l * 0.5, 0, 0), Vector3(-l * 0.1, -0.3, 0), Vector3(l * 0.5, 0, 0)], 0.17, _bluehen(1.0, q[2]), 8.0, false)
	for q: Array in [[Vector3(4.4, 1.15, -15.0), 0.0], [Vector3(-0.4, 1.15, 15.0), PI]]:
		f.lage = Transform3D(Basis(Vector3.UP, q[1]), q[0])
		_netz(2.4, 0.9)
	for q: Array in [[Vector3(0.6, 0.75, -14.98), 0.0], [Vector3(-5.8, 0.75, 14.98), PI], [Vector3(24.38, 2.0, 4.0), -PI * 0.5]]:
		f.lage = Transform3D(Basis(Vector3.UP, q[1]), q[0])
		_tauring(0.3)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[-12.0, 5.55, 0.0, 0.6], [12.6, 5.55, 0.0, 2.4], [-0.58, 14.9, -7.0, 1.2]]:
		_moewe(Vector3(q[0], q[1], q[2]), q[3])


# --- Die Bucht ---

## 1 am Strand, 0 vor den Felsen
static func strand(a: float) -> float:
	return smoothstep(0.62, 0.44, absf(a + 1.5))


## Die Küste im Winkel a vom Wasser ins Land: 14 Punkte [Abstand vom Ufer, Höhe über dem Meer]
static func schnitt(a: float) -> Array:
	var h := 18.0 + 5.0 * sin(2.3 * a + 1.0) + 3.0 * sin(5.0 * a) + 1.6 * sin(13.0 * a)
	var kante := 1.5 * sin(23.0 * a) + 1.1 * sin(41.0 * a + 2.0) + 0.7 * sin(67.0 * a)
	var fels := [[-5.0, -3.0], [0.0, -0.3], [1.4, 1.6], [0.5, 3.0], [2.4, 0.32 * h], [3.0, 0.52 * h], [5.2, 0.74 * h], [5.8, 0.93 * h], [9.0, h], [18.0, h + 2.0], [32.0, h + 6.0], [52.0, h + 13.0], [82.0, h + 21.0], [125.0, h + 19.0]]
	var sand := [[-14.0, -3.0], [-6.0, -0.8], [0.0, 0.25], [7.0, 1.0], [13.0, 1.8], [18.0, 3.0], [24.0, 5.0], [30.0, 7.4], [36.0, 10.0], [44.0, 13.5], [52.0, 17.0], [64.0, 22.0], [90.0, 31.0], [130.0, 32.0]]
	var t := strand(a)
	var ende := smoothstep(0.0, 0.55, minf(a - LAND_VON, LAND_BIS - a))  # die Landzungen laufen flach ins Meer aus
	var loch := 1.0 - pow((a - GROTTE) / 0.085, 2.0)
	var r := []
	for j in fels.size():
		var d: float = fels[j][0] + kante * (1.0 - 0.1 * j if j < 9 else 0.1)
		var y: float = fels[j][1]
		if loch > 0.0 and j in [1, 2, 3, 4]:  # Grotte: Die unteren Punkte liegen weit hinten, darüber die Decke
			d = [15.0, 15.5, 13.0, 1.8][j - 1] * (sqrt(loch) if j < 4 else 1.0)
			y = [-1.5, 4.0, 7.6, 8.6][j - 1] * sqrt(loch) + (0.0 if j < 4 else 0.6)
		y = lerpf(-3.4, y, ende)
		r.append([lerpf(d, sand[j][0], t), lerpf(y, sand[j][1], t)])
	return r


## Ort in Richtung a, d Meter hinter der Uferlinie, auf der Höhe y über dem Meer
static func _ufer(a: float, d: float, y: float) -> Vector3:
	var w := 4.0 * sin(3.0 * a + 0.6) + 2.5 * sin(7.0 * a)
	return Vector3(cos(a) * (90.0 + w + d), SEE + y, sin(a) * (62.0 + w + d))


func _am_hang(a: float, d: float) -> Vector3:
	var q := schnitt(a)
	for j in q.size() - 1:
		if d <= q[j + 1][0] and j >= 7 or (j >= 2 and strand(a) > 0.5 and d <= q[j + 1][0]):
			return _ufer(a, d, lerpf(q[j][1], q[j + 1][1], clampf(inverse_lerp(q[j][0], q[j + 1][0], d), 0.0, 1.0)))
	return _ufer(a, d, q[-1][1])


func _ferne() -> void:
	var toene := [Color("f2dcb8"), PUTZ, Color("eec48e"), Color("f6efe0"), Color("e9b494")]
	var i := 0
	for r in 5:  # das Dorf steigt hinter dem Strand den Hang hinauf
		var zahl := 9 - r
		for k in zahl:
			var a := -1.5 + 0.84 * ((k + 0.5 + (0.3 if r % 2 else 0.0)) / zahl - 0.5) + f.z(-0.02, 0.02)
			var o := _am_hang(a, 21.0 + r * 8.5 + f.z(-1.5, 1.5))
			_haus_fern(o - Vector3(0, 1.4, 0), atan2(-o.x, -o.z) + f.z(-0.25, 0.25), 5.4 + i % 3, 4.8 + (i + 1) % 2 * 0.8, f.z(4.8, 7.6), toene[i % 5])
			i += 1
			if i % 2 == 0:
				_baum_spitz(fern, _am_hang(a + 0.05, 24.0 + r * 8.5) - Vector3(0, 0.2, 0), f.z(6.0, 10.0), true)
	for k in 30:  # Zypressen oben auf den Felsen
		var a := f.z(LAND_VON + 0.35, LAND_BIS - 0.3)
		if strand(a) < 0.1:
			_baum_spitz(fern, _am_hang(a, f.z(11.0, 45.0)) - Vector3(0, 0.3, 0), f.z(6.0, 10.0), true)
	for k in 52:  # Pinien und Oliven
		_baum_fern(_am_hang(f.z(LAND_VON + 0.3, LAND_BIS - 0.25), f.z(62.0, 100.0) if k % 3 == 0 else f.z(12.0, 60.0)), f.z(0.9, 1.5))
	var n := roundi((LAND_BIS - LAND_VON) / 0.045)
	for k in n:  # Büsche hängen über die Felskante, einzelne wachsen in der Wand
		var a := LAND_VON + 0.3 + (LAND_BIS - LAND_VON - 0.5) * (k + f.z(0.1, 0.9)) / n
		if strand(a) > 0.3:
			continue
		var q := schnitt(a)
		var j: int = [8, 8, 7, 8, 5, 8, 8, 6][k % 8]
		if j < 7 and absf(a - GROTTE) < 0.11:
			continue
		var g := f.z(1.5, 2.6) if j == 8 else f.z(0.8, 1.4)
		fern.krone("blatt", _ufer(a, q[j][0] - 0.4, q[j][1]), Vector3(g * 1.3, g * 0.85, g * 1.3), 46, g * 0.62, BLATT_T, Color("8fbf46"), 0.2, true)
	_tempel(-0.42, 17.0)
	for q: Array in [[30, 84, 2.7, 15.0], [-72, 40, 0.5, 13.0], [26, -46, 0.4, 11.0]]:
		_schiff(fern, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], SEE, q[1])), q[3], HOLZ, OCKER, 1.0)
	_leuchtturm(Vector3(104, SEE, 66))
	for q: Array in [[-60, 190, 26, 12], [40, 250, 40, 18]]:  # Inseln am Horizont
		fern.lage = Transform3D(Basis(Vector3.UP, q[0]), Vector3(q[0], SEE - 4.0, q[1]))
		fern.stein("matt", Vector3(-q[2], 0, -q[2] * 0.6), Vector3(q[2], q[3], q[2] * 0.6), STEIN.lerp(SAND, 0.4), Color("a9b84a"), 0.3, 9, 0.2)
	fern.lage = Transform3D.IDENTITY


## Kleiner heller Tempel mit rotem Dach auf den Felsen
func _tempel(a: float, d: float) -> void:
	var o := _am_hang(a, d)
	fern.lage = Transform3D(Basis(Vector3.UP, atan2(-o.x, -o.z)), o - Vector3(0, 1.0, 0))
	for k in 3:
		fern.quader("matt", Vector3(-5.6 + 0.4 * k, 0.6 * k, -7.6 + 0.4 * k), Vector3(5.6 - 0.4 * k, 0.6 * k + 0.6, 7.6 - 0.4 * k), KALK[1], KALK[2], 0.02, 0.05)
	fern.quader("matt", Vector3(-2.8, 1.8, -5.2), Vector3(2.8, 7.4, 4.0), KALK[1], KALK[2], 0.02, 0.05)
	for x in 4:
		for z in 6:
			if x in [0, 3] or z in [0, 5]:
				var p := Vector3(-4.2 + x * 2.8, 1.8, -6.2 + z * 2.48)
				fern.rohr("matt", [p, p + Vector3(0, 5.6, 0)], [0.5, 0.4], 8, KALK[1], KALK[2])
	fern.quader("matt", Vector3(-4.9, 7.4, -6.9), Vector3(4.9, 8.4, 6.9), KALK[1], KALK[2], 0.02, 0.05)
	fern.platt("matt", PackedVector3Array([Vector3(-5.1, 8.4, 6.8), Vector3(5.1, 8.4, 6.8), Vector3(0, 10.8, 6.8)]), Vector3.BACK, KALK[2])
	for s: float in [-1.0, 1.0]:
		fern.platt("matt", PackedVector3Array([Vector3(s * 5.4, 8.35, -7.2), Vector3(s * 5.4, 8.35, 7.2), Vector3(0, 11.0, 7.2), Vector3(0, 11.0, -7.2)]), Vector3(s * 0.45, 1, 0).normalized(), ZIEGEL)
	fern.lage = Transform3D.IDENTITY


## Baum am Hang mit runder, dichter Krone
func _baum_fern(o: Vector3, g: float) -> void:
	fern.rohr("matt", [o - Vector3(0, 0.3, 0), o + Vector3(0.1, 1.6, 0) * g, o + Vector3(-0.1, 3.2, 0) * g], [0.3 * g, 0.22 * g, 0.16 * g], 5, HOLZ, HOLZ)
	fern.krone("blatt", o + Vector3(0, 4.2, 0) * g, Vector3(2.5, 1.9, 2.4) * g, 72, 1.25 * g, BLATT_T, Color("8fb846"), 0.15, true)


## Felsen aus kantigen Flächen mit hellen und dunklen Schichten, oben Wiese, in der Mitte der Strand
func _gelaende() -> void:
	var n := 200
	var netz := []
	for i in n + 1:
		var a := lerpf(LAND_VON, LAND_BIS, float(i) / n)
		var q := schnitt(a)
		var reihe := []
		for j in q.size():
			var rau := (1.0 - strand(a)) * (1.0 if j > 0 and j < 8 else 0.0)
			var weg := 14.0 * sin(a * 9.0 + j * 2.1) * 0.12 * float(j > 9)
			reihe.append(_ufer(a, q[j][0] + rau * 1.3 * (_wuerfel(i, j) - 0.5), q[j][1] + weg + rau * 1.1 * (_wuerfel(j, i) - 0.5)))
		netz.append(reihe)
	var m: int = netz[0].size()
	var senk := func(i: int, j: int) -> Vector3:
		var d1: Vector3 = netz[mini(i + 1, n)][j] - netz[maxi(i - 1, 0)][j]
		var d2: Vector3 = netz[i][mini(j + 1, m - 1)] - netz[i][maxi(j - 1, 0)]
		var v := d1.cross(d2).normalized()
		return v if v.y > 0.0 else -v
	for i in n:
		var a := lerpf(LAND_VON, LAND_BIS, (i + 0.5) / n)
		var t := strand(a)
		for j in m - 1:
			var q := [netz[i][j], netz[i + 1][j], netz[i + 1][j + 1], netz[i][j + 1]]
			if j < 8 and t < 0.75:
				var c := FELS.lerp(Color("dcc096"), 0.7 * _wuerfel(i / 3, j)).darkened(0.1 * float(j in [2, 5]))
				if j < 2:
					c = c.lerp(Color("8f9a86"), 0.55)  # nasser Fuß
				if absf(a - GROTTE) < 0.085 and j < 4:
					c = Color("35586a") if j < 3 else Color("5f7a80")
				for e: Array in [[0, 1, 2], [0, 2, 3]] if (i + j) % 2 else [[0, 1, 3], [1, 2, 3]]:
					var nn: Vector3 = ((q[e[1]] - q[e[0]]) as Vector3).cross(q[e[2]] - q[e[0]]).normalized()
					var mitte: Vector3 = (q[e[0]] + q[e[1]] + q[e[2]]) / 3.0
					if nn.dot(Vector3(-mitte.x, 25.0, -mitte.z)) < 0.0:
						nn = -nn
					fern.platt("matt", PackedVector3Array([q[e[0]], q[e[1]], q[e[2]]]), nn, c.darkened(0.06 * _wuerfel(i * 2 + int(e[1]), j)))
			else:
				var ec := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
				var no := ec.map(func(v: Array) -> Vector3: return senk.call(v[0], v[1]))
				var fa := ec.map(func(v: Array) -> Color:  # Sand, dahinter Wiese
					var g := SAND.lerp(Color("fff0cf"), 0.35)
					g.a = lerpf(0.85, smoothstep(4.0, 7.5, v[1]) * 0.8, t) + 0.1 * sin(v[0] * 0.7) * cos(v[1] * 1.9)
					g.a = clampf(g.a, 0.0, 1.0)
					return g)
				fern.tri("boden", q[0], q[1], q[2], no[0], no[1], no[2], fa[0], fa[1], fa[2])
				fern.tri("boden", q[0], q[2], q[3], no[0], no[2], no[3], fa[0], fa[2], fa[3])
	_meer(SEE, Vector2(92, 64))


static func _wuerfel(i: int, j: int) -> float:
	return fposmod(sin(i * 12.9898 + j * 78.233) * 43758.5453, 1.0)
