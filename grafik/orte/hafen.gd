extends Neubild
## Hafen: Kaiplatz am Meer. Im Norden und Osten liegt hinter einer niedrigen Kaimauer das Wasser mit Schiffen und
## Leuchtturm, im Westen und Süden stehen bunte Hafenhäuser. Aus den Containern der Vorlage sind Frachtkästen aus
## bemalten Brettern, ein Speicherturm, ein Torhaus und offene Bretterschuppen geworden.

const Bruchpflaster := preload("res://grafik/bruchpflaster.gd")
const KALK: Array[Color] = [Color("b5936a"), Color("d8bd8c"), Color("f0dcb2")]  # honigfarbener Stein
const KAI := Color("a99a8a")
const KAI_HELL := Color("c9b99e")
const KAI_BLAU := Color("8d95a6")
const BLAU := Color("2f6f9f")
const BLAU_TIEF := Color("1f4a78")
const ROT_BRETT := Color("b8402f")
const GRUEN_BRETT := Color("4f9384")
const OCKER := Color("cf9440")
const DACH := Color("3f86ad")
const DACH_TIEF := Color("234f7c")
const KREIDE := Color("f6efe0")
const SEIL := Color("d8b578")
const BRETT := Color("a8744a")
const MEER := -1.3
const FASSADEN := [Color("f3e3c0"), Color("8fc0c6"), Color("eeb08c"), Color("f6efe0"), Color("e9c877"), Color("a8c8d8")]

var _innen: Array[AABB] = []

func _stimmung() -> Dictionary:
	return {"hoch": -33.0, "seite": -40.0, "sonne": "ffe9cc", "kraft": 1.2, "schatten": "93aad2", "umlicht": 0.68, "nebel": "7f9aa6", "nebel_ab": 45.0, "nebel_bis": 260.0,
		"himmel": {"oben": "33475f", "mitte": "5c7686", "rand": "c9d3c4", "bedeckt": 0.95, "wolke_tief": "2c3b52", "wolke_hell": "8a9dac", "schauer": 0.75, "schauer_ort": 0.62},
		"see": {"vorn": "3f9a90", "hinten": "24586b", "gischt": 0.70}}


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = _b.lage
	_ton = KALK
	var m := (a + b) * 0.5
	match art:
		"bound":
			if b.y > 2.0:
				_fassade(a, b, i)
			else:
				_mauerwerk(a, b, 0 if b.x - a.x > b.z - a.z else 2, 0.44, 0.24, 1.15, 0.03)
		"cont":
			if absf(m.x) < 8.0 and m.z > 0.0 and m.z < 7.0:
				return  # Speicherturm und Torhaus, siehe _umgebung
			if m.x < -12.0 or m.z > 9.0 and a.y < 1.0:
				_magazin(a, b)
			else:
				_frachtkasten(a, b, _kastenfarbe(m))
		"contside":
			if b.y < 2.48:
				_torfluegel(a, b)
			elif a.y > 1.0 and b.x - a.x > 1.0:  # Gang im Torhaus
				_duenne_mauer(a, b)
			else:
				_bohlen(a, b, 1, 0.3, BRETT.lerp(BLAU, 0.25))
				var dm := (a.z + b.z) * 0.5  # Kern, damit niemand durch die Fugen schaut
				if b.x - a.x > b.z - a.z:
					_glatt("matt", Vector3(a.x + 0.02, a.y, dm - 0.02), Vector3(b.x - 0.02, b.y - 0.01, dm + 0.02), HOLZ.darkened(0.5), HOLZ.darkened(0.5))
				else:
					_glatt("matt", Vector3((a.x + b.x) * 0.5 - 0.02, a.y, a.z + 0.02), Vector3((a.x + b.x) * 0.5 + 0.02, b.y - 0.01, b.z - 0.02), HOLZ.darkened(0.5), HOLZ.darkened(0.5))
				if b.x - a.x > 3.0:
					for y: float in [0.35, 2.05]:
						_block(Vector3(a.x + 0.02, y, a.z - 0.03), Vector3(b.x - 0.02, y + 0.16, b.z + 0.03), HOLZ.darkened(0.15), HOLZ, 0.015)
		"controof":
			_decke(a, b)
			f.lage = _b.lage * Transform3D(Basis.IDENTITY, Vector3(0, b.y - 2.6, 0))  # der Gang im Torhaus liegt oben
			_dielen(Vector3(a.x + 0.02, 0, a.z + 0.02), Vector3(b.x - 0.02, 0, b.z - 0.02))
			f.lage = _b.lage
			var tief := (i % 3) * 0.002
			_bohlen(a - Vector3(0, 0, 0.0), b - Vector3(0, tief, 0), 2, 0.34, BRETT.lightened(0.1))
			for k in 6:
				var x := lerpf(a.x + 0.12, b.x - 0.12, k / 5.0)
				_block(Vector3(x - 0.08, a.y - 0.13, a.z + 0.06), Vector3(x + 0.08, a.y + 0.02, b.z - 0.06), HOLZ.darkened(0.2), HOLZ, 0.015)
		"faesser":
			_fassgruppe(a, b)
		"muelle":
			if i % 2:
				_amphorenregal(a, b)
			else:
				_sackstapel(a, b)
		"karren":
			_fasskarren(a, b)
		"crate":
			_holzkiste(a, b)
		"cont_klein":
			_marmorbloecke(a, b)
		"fass1":
			_holzfass(Transform3D(Basis(Vector3.UP, f.z(0, 3)).scaled(Vector3((b.x - a.x) * 0.5 / 0.44, (b.y - a.y) / 0.96, (b.z - a.z) * 0.5 / 0.44)), Vector3(m.x, a.y, m.z)))
		"rad":
			_raeder(a, b)
		"planke":
			_bohlen(a, b, 0, 0.28, BRETT.lightened(0.05))


## Welcher Kasten welche Farbe hat
static func _kastenfarbe(m: Vector3) -> Color:
	if m.z < -9.0:
		return ROT_BRETT
	if m.z > 9.0:  # Stapel im Süden
		return BLAU if m.z < 12.0 or m.y > 5.2 else ROT_BRETT
	if absf(m.x) > 9.0:
		return GRUEN_BRETT
	if m.x > 0.0:
		return BLAU
	if m.y < 2.6:
		return ROT_BRETT if m.z < -4.0 else BLAU
	return GRUEN_BRETT if m.z < -4.0 else OCKER


## Lage an einer Seite des Kastens: x läuft an ihr entlang, +z zeigt nach außen, y = 0 ist der Fuß. Dazu die halbe Breite
func _seite(a: Vector3, b: Vector3, s: int) -> Array:
	var n: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][s]
	var h := (b - a) * 0.5
	var m := (a + b) * 0.5
	return [Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), Vector3(m.x, a.y, m.z) + n * (h.z if s % 2 == 0 else h.x)), h.x if s % 2 == 0 else h.z]


# --- Fracht ---

## Großer Frachtkasten: bemalte Bretter in einem Rahmen aus Balken, Eisen an den Ecken. Alles bleibt im Kasten.
func _frachtkasten(a: Vector3, b: Vector3, farbe: Color) -> void:
	var hin := f.lage
	var h := b.y - a.y
	var eng := (int(absf(a.x + b.x) + absf(a.z + b.z) + a.y) % 4) * 0.0022  # Nachbarkästen liegen nie genau gleich
	_glatt("matt", a + Vector3(0.1, 0.02, 0.1), b - Vector3(0.1, 0.08, 0.1), farbe.darkened(0.6), farbe.darkened(0.6))
	_bohlen(Vector3(a.x + 0.05, b.y - 0.08, a.z + 0.05), Vector3(b.x - 0.05, b.y - 0.018, b.z - 0.05), 2, 0.36, BRETT.lerp(farbe, 0.3))
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * q[0]
		var n := roundi((l * 2.0 - 0.3) / 0.3)
		for i in n:  # Bretter, einige ohne Farbe
			var x := lerpf(-l + 0.15, l - 0.15, float(i) / n)
			var x1 := lerpf(-l + 0.15, l - 0.15, float(i + 1) / n)
			var ton := farbe.darkened(f.z(0, 0.16)).lightened(f.z(0, 0.08))
			if f.wuerfel.randf() < 0.13:
				ton = BRETT.lerp(farbe, f.z(0.1, 0.4))
			_block(Vector3(x + 0.006, 0.1, -0.14), Vector3(x1 - 0.006, h - 0.1, -0.06 + f.z(-0.012, 0.012)), ton, ton.lightened(0.1), 0.012)
		var felder := maxi(1, roundi(l * 2.0 / 2.0))
		var rahmen := farbe.darkened(0.3).lerp(HOLZ, 0.35)
		for y: Array in [[0.0, 0.24], [h - 0.22, h - 0.007 - (s % 2) * 0.003]]:
			_block(Vector3(-l + 0.03, y[0], -0.16), Vector3(l - 0.03, y[1], -0.012), rahmen, rahmen.lightened(0.18), 0.03)
		for i in range(1, felder):
			var x := lerpf(-l, l, float(i) / felder)
			_block(Vector3(x - 0.1, 0.23, -0.15), Vector3(x + 0.1, h - 0.21, -0.022), rahmen, rahmen.lightened(0.15), 0.025)
		for i in felder:  # Streben, jede zweite andersherum
			if felder == 3 and i == 1:
				continue
			var x0 := lerpf(-l, l, float(i) / felder) + 0.14
			var x1 := lerpf(-l, l, float(i + 1) / felder) - 0.14
			if i % 2:
				var t := x0
				x0 = x1
				x1 = t
			f.balken("matt", Vector3(x0, 0.3, -0.055), Vector3(x1, h - 0.28, -0.055), 0.16, 0.06, rahmen.lightened(0.06), Vector3.BACK, 0.015)
		if felder == 3:
			_zeichen(Vector3(0, h * 0.5, -0.035), int(absf(a.x * 3.0 + a.y + a.z * 2.0)) + s / 2, KREIDE)
		for x: float in [-1.0, 1.0]:  # Eckpfosten mit Eisen
			_block(Vector3(minf(x * l, x * (l - 0.17)), 0.23, -0.17), Vector3(maxf(x * l, x * (l - 0.17)), h - 0.21, -0.004), rahmen, rahmen.lightened(0.15), 0.03)
			for y: float in [0.0, h - 0.34]:
				_block(Vector3(minf(x * (l + 0.0025), x * (l - 0.32)), y, -0.18), Vector3(maxf(x * (l + 0.0025), x * (l - 0.32)), y + 0.34 - (s % 2) * 0.003, 0.012 - eng), EISEN, EISEN.lightened(0.25), 0.02)
	f.lage = hin


## Aufgemaltes Handelszeichen: Amphore, Dreizack oder römische Zahl
func _zeichen(o: Vector3, nr: int, c: Color) -> void:
	var strich := func(a: Vector2, b: Vector2, breit: float) -> void:
		f.balken("matt", o + Vector3(a.x, a.y, 0), o + Vector3(b.x, b.y, 0), breit, 0.012, c, Vector3.BACK, 0.003)
	match nr % 3:
		0:  # Amphore
			var profil := [[-0.62, 0.05], [-0.5, 0.09], [-0.2, 0.25], [0.05, 0.33], [0.2, 0.29], [0.32, 0.13], [0.4, 0.085], [0.56, 0.085], [0.6, 0.15], [0.67, 0.15]]
			for k in profil.size() - 1:
				if k == 3:  # ein Band bleibt frei
					continue
				var u: Array = profil[k]
				var v: Array = profil[k + 1]
				f.platt("matt", PackedVector3Array([o + Vector3(-u[1], u[0], 0.004), o + Vector3(u[1], u[0], 0.004), o + Vector3(v[1], v[0], 0.004), o + Vector3(-v[1], v[0], 0.004)]), Vector3.BACK, c)
			for s: float in [-1.0, 1.0]:
				strich.call(Vector2(s * 0.08, 0.53), Vector2(s * 0.3, 0.48), 0.05)
				strich.call(Vector2(s * 0.29, 0.5), Vector2(s * 0.27, 0.24), 0.05)
		1:  # Dreizack
			strich.call(Vector2(0, -0.68), Vector2(0, 0.7), 0.08)
			strich.call(Vector2(-0.31, 0.16), Vector2(0.31, 0.16), 0.08)
			for x: float in [-0.29, 0.0, 0.29]:
				if x != 0.0:
					strich.call(Vector2(x, 0.14), Vector2(x, 0.55), 0.08)
				var y := 0.68 if x == 0.0 else 0.52
				f.platt("matt", PackedVector3Array([o + Vector3(x - 0.1, y, 0.008), o + Vector3(x + 0.1, y, 0.008), o + Vector3(x, y + 0.2, 0.008)]), Vector3.BACK, c)
		2:  # römische Zahl
			var x := -0.52
			for z: String in ["XII", "VII", "XVI"][nr / 3 % 3]:
				var b := 0.12 if z == "I" else 0.42
				if z == "I":
					strich.call(Vector2(x + 0.06, -0.4), Vector2(x + 0.06, 0.4), 0.09)
				elif z == "X":
					strich.call(Vector2(x, -0.4), Vector2(x + b, 0.4), 0.09)
					strich.call(Vector2(x, 0.4), Vector2(x + b, -0.4), 0.06)
				else:
					strich.call(Vector2(x, 0.4), Vector2(x + b * 0.5, -0.4), 0.09)
					strich.call(Vector2(x + b, 0.4), Vector2(x + b * 0.5, -0.4), 0.06)
				x += b + 0.12


## Gemauertes Lager mit runden Toren und einer Deckplatte
func _magazin(a: Vector3, b: Vector3) -> void:
	var hin := f.lage
	_mauerkasten(a, b - Vector3(0, 0.2, 0), 0.46)
	var x := a.x - 0.03
	var lang := 0 if b.x - a.x > b.z - a.z else 2
	x = a[lang] - 0.03
	while x < b[lang]:  # Deckplatten
		var l := f.z(1.0, 1.5)
		if b[lang] + 0.03 - x - l < 0.7:
			l = b[lang] + 0.03 - x
		var p := a - Vector3(0.03, 0, 0.03)
		var q := b + Vector3(0.03, 0, 0.03)
		p.y = b.y - 0.21
		q.y = b.y - f.z(0.0, 0.012)
		p[lang] = x + 0.006
		q[lang] = x + l - 0.006
		f.quader("matt", p, q, KALK[1], KALK[2], 0.01, 0.035)
		x += l
	for s in 4:
		var q := _seite(a, b, s)
		f.lage = hin * (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
		var tore := [-1.55, 1.55] if q[1] > 2.0 else [0.0]
		for t: float in tore:
			_blindtor(t, 1.35, 2.02, [BLAU, ROT_BRETT, GRUEN_BRETT][wuerfel(3)])
	f.lage = hin


## Vier Mauern um einen Kasten, der oben zu ist
func _mauerkasten(a: Vector3, b: Vector3, lage_h: float) -> void:
	_mauerwerk(a, Vector3(b.x, b.y, a.z + 0.4), 0, lage_h, 0.0, 0.85)
	_mauerwerk(Vector3(a.x, a.y, b.z - 0.4), b, 0, lage_h, 0.0, 0.85)
	_mauerwerk(Vector3(a.x, a.y, a.z + 0.38), Vector3(a.x + 0.4, b.y - 0.01, b.z - 0.38), 2, lage_h, 0.0, 0.85)
	_mauerwerk(Vector3(b.x - 0.4, a.y, a.z + 0.38), Vector3(b.x, b.y - 0.01, b.z - 0.38), 2, lage_h, 0.0, 0.85)
	_glatt("matt", Vector3(a.x + 0.2, b.y - 0.1, a.z + 0.2), Vector3(b.x - 0.2, b.y - 0.03, b.z - 0.2), KALK[0], KALK[0])


## Geschlossenes Tor aus Bohlen im Steinbogen. Die Wand liegt bei z = 0.1.
func _blindtor(x: float, breit: float, hoch: float, farbe: Color) -> void:
	var loch := [x, breit, 0.0, hoch, breit * 0.5, "tor"]
	_bogentuer(loch, 0.01, 0.135, roundi(breit / 0.25), farbe)
	for y: float in [0.4, hoch - breit * 0.5]:
		_block(Vector3(x - breit * 0.47, y - 0.05, 0.12), Vector3(x + breit * 0.47, y + 0.05, 0.15), EISEN, EISEN.lightened(0.25), 0.01)
	_steinbogen(loch, 0.0, 0.2, 0.26)


## Offener Torflügel aus Bohlen mit Eisenbändern
func _torfluegel(a: Vector3, b: Vector3) -> void:
	_bohlen(a, b, 1, 0.24, BLAU)
	for y: float in [0.3, 1.2, 2.1]:
		_block(Vector3(a.x + 0.02, y, a.z - 0.02), Vector3(b.x - 0.02, y + 0.12, b.z + 0.02), EISEN, EISEN.lightened(0.25), 0.012)


func _fassgruppe(a: Vector3, b: Vector3) -> void:
	var g := b - a
	for k in 4:
		var o := Vector3(lerpf(a.x, b.x, 0.25 + 0.5 * (k % 2)), a.y, lerpf(a.z, b.z, 0.25 + 0.5 * (k / 2)))
		_holzfass(Transform3D(Basis(Vector3.UP, f.z(0, 3)).scaled(Vector3(g.x / 4.0 / 0.44, g.y / 0.96, g.z / 4.0 / 0.44)), o))


## Gestell voller Amphoren
func _amphorenregal(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	_bohlen(Vector3(a.x + 0.05, a.y, m.z - 0.04), Vector3(b.x - 0.05, b.y - 0.1, m.z + 0.04), 0, 0.3, BRETT.darkened(0.3))
	for y: float in [0.06, 0.7]:
		_bohlen(Vector3(a.x + 0.03, a.y + y, a.z + 0.03), Vector3(b.x - 0.03, a.y + y + 0.07, b.z - 0.03), 0, 0.3, BRETT)
		for s: float in [-1.0, 1.0]:
			var n := 6
			for i in n:
				_krug(Vector3(lerpf(a.x + 0.27, b.x - 0.27, i / (n - 1.0)), a.y + y + 0.07, m.z + s * 0.38), f.z(0.54, 0.58), [Color("c8673a"), Color("b9552f"), Color("d98a4e")][wuerfel(3)])
	for x: float in [a.x, m.x - 0.06, b.x - 0.12]:
		for z: float in [a.z, b.z - 0.1]:
			_block(Vector3(x, a.y, z), Vector3(x + 0.12, b.y, z + 0.1), HOLZ.darkened(0.12), HOLZ, 0.018)
	for z: float in [a.z + 0.01, b.z - 0.09]:
		_block(Vector3(a.x + 0.02, b.y - 0.13, z), Vector3(b.x - 0.02, b.y - 0.01, z + 0.08), HOLZ.darkened(0.05), HOLZ.lightened(0.1), 0.018)
		_block(Vector3(a.x + 0.02, a.y + 1.0, z + 0.015), Vector3(b.x - 0.02, a.y + 1.06, z + 0.065), HOLZ, HOLZ.lightened(0.1), 0.012)


## Säcke auf einer Palette, halb unter einem gestreiften Tuch
func _sackstapel(a: Vector3, b: Vector3) -> void:
	_bohlen(Vector3(a.x, a.y, a.z), Vector3(b.x, a.y + 0.14, b.z), 2, 0.3, BRETT)
	_glatt("matt", a + Vector3(0.18, 0.1, 0.18), b - Vector3(0.18, 0.16, 0.18), Color("7a5a3c"), Color("8a6a48"))
	var lagen := 4
	var h := (b.y - a.y - 0.14) / lagen
	for r in lagen:
		var n := 5 if r % 2 else 4
		for i in n:
			for s in 2:
				var x0 := lerpf(a.x, b.x, float(i) / n)
				var x1 := lerpf(a.x, b.x, float(i + 1) / n)
				var z0 := a.z if s == 0 else (a.z + b.z) * 0.5
				var c := Color("ecc27a").lerp(Color("d99a4c"), f.z(0, 1))
				if wuerfel(6) == 0:
					c = Color("5f9fc0")
				f.stein("matt", Vector3(x0 + 0.01, a.y + 0.14 + r * h - 0.03, z0 + 0.01 + f.z(0, 0.05)), Vector3(x1 - 0.01, a.y + 0.14 + (r + 1) * h, z0 + (b.z - a.z) * 0.5 - f.z(0.01, 0.05)), c, c.lightened(0.25), 0.1, 7, 0.09)


## Zweirädriger Karren mit Fässern
func _fasskarren(a: Vector3, b: Vector3) -> void:
	_glatt("matt", Vector3(a.x + 0.3, 0.12, a.z + 0.28), Vector3(b.x - 0.3, 0.62, b.z - 0.28), HOLZ.darkened(0.45), HOLZ.darkened(0.35))
	_bohlen(Vector3(a.x, 0.6, a.z + 0.12), Vector3(b.x, 0.72, b.z - 0.12), 0, 0.3, BRETT)
	for z: float in [a.z + 0.12, b.z - 0.2]:
		_bohlen(Vector3(a.x + 0.05, 0.72, z), Vector3(b.x - 0.05, 1.12, z + 0.08), 0, 0.2, GRUEN_BRETT)
		for k in 4:
			var x := lerpf(a.x + 0.05, b.x - 0.15, k / 3.0)
			_block(Vector3(x, 0.55, z - 0.02), Vector3(x + 0.1, 1.2, z + 0.1), HOLZ.darkened(0.15), HOLZ, 0.015)
	for x: float in [lerpf(a.x, b.x, 0.26), lerpf(a.x, b.x, 0.74)]:
		_rolle(Vector3(x, 0.5, a.z + 0.05), 0.5, 0.1)
		_rolle(Vector3(x, 0.5, b.z - 0.05), 0.5, 0.1)
	var n := 3
	for i in n:  # liegende Fässer
		var x := lerpf(a.x + 0.52, b.x - 0.52, i / (n - 1.0))
		_holzfass(Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(1, 1, 1.02)), Vector3(x, 1.16, a.z + 0.24)))


func _holzkiste(a: Vector3, b: Vector3) -> void:
	_glatt("matt", a + Vector3.ONE * 0.05, b - Vector3.ONE * 0.05, BRETT.darkened(0.45), BRETT.darkened(0.35), a.y, b.y)
	_bohlen(Vector3(a.x + 0.03, b.y - 0.07, a.z + 0.03), b - Vector3(0.03, 0.01, 0.03), 0, 0.36, BRETT.lightened(0.08))
	for s in 4:
		var hin := f.lage
		var q := _seite(a, b, s)
		var l: float = q[1]
		var h := b.y - a.y
		f.lage = hin * q[0]
		_bohlen(Vector3(-l + 0.1, 0.03, -0.1), Vector3(l - 0.1, h - 0.03, -0.04), 0, 0.3, BRETT)
		for y: float in [0.0, h - 0.15]:
			_block(Vector3(-l + 0.02, y, -0.1), Vector3(l - 0.02, y + 0.15 - 0.004, -0.006), HOLZ, HOLZ.lightened(0.15), 0.02)
		f.balken("matt", Vector3(-l + 0.18, 0.18, -0.03), Vector3(l - 0.18, h - 0.18, -0.03), 0.15, 0.04, HOLZ.lightened(0.05), Vector3.BACK)
		_block(Vector3(-l, 0.14, -0.12), Vector3(-l + 0.14, h - 0.14, -0.002), HOLZ.darkened(0.1), HOLZ, 0.02)
		_block(Vector3(l - 0.14, 0.14, -0.12), Vector3(l, h - 0.14, -0.002), HOLZ.darkened(0.1), HOLZ, 0.02)
		f.lage = hin


## Wagenräder: flach gestapelt oder an die Wand im Norden gelehnt
func _raeder(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var r := (b.x - a.x) * 0.5
	var hin := f.lage
	if b.z - a.z < r:
		f.lage = hin * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(m.x, a.y + r, m.z))
		_speichenrad(r, 0.1)
	else:
		for k in 2:
			f.lage = hin * Transform3D(Basis(Vector3.UP, 0.5 + k), Vector3(m.x + k * 0.03, a.y + 0.11 + k * 0.22, m.z))
			_speichenrad(r - 0.03 * k, 0.2)
	f.lage = hin


## Liegt flach um die Mitte
func _speichenrad(r: float, dick: float) -> void:
	var h := dick * 0.5
	f.dreh("matt", [Vector2(r - 0.1, -h), Vector2(r, -h), Vector2(r, h), Vector2(r - 0.1, h), Vector2(r - 0.1, -h)], 16, [BRETT.darkened(0.25), BRETT.darkened(0.1)])
	f.dreh("matt", [Vector2(0, -h * 1.05), Vector2(0.09, -h * 1.05), Vector2(0.09, h * 1.05), Vector2(0, h * 1.05)], 8, [EISEN.lightened(0.15)])
	for k in 8:
		var d := Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0))
		f.balken("matt", d * 0.07, d * (r - 0.06), 0.06, minf(0.06, dick * 0.5), BRETT.lightened(0.05))


## Marmorblöcke, die auf ihr Schiff warten
func _marmorbloecke(a: Vector3, b: Vector3) -> void:
	var h := (b.y - a.y) * 0.5
	for r in 2:
		var z := a.z
		while z < b.z - 0.1:
			var l := f.z(1.0, 1.4)
			if b.z - z - l < 0.7:
				l = b.z - z
			f.stein("matt", Vector3(a.x + 0.01, a.y + r * h, z + 0.01), Vector3(b.x - f.z(0, 0.05), a.y + (r + 1) * h - 0.01, z + l - 0.01), Color("cfc4c0").lerp(Color("bfc4cf"), f.z(0, 1)), Color("f4ece2"), 0.015, 3, 0.04)
			z += l


## Dünne Wand aus einzelnen Steinen, beide Seiten sind sichtbar
func _duenne_mauer(a: Vector3, b: Vector3) -> void:
	var m := (a.z + b.z) * 0.5
	_glatt("matt", Vector3(a.x + 0.03, a.y, m - 0.025), Vector3(b.x - 0.03, b.y, m + 0.025), KALK[0].darkened(0.4), KALK[0].darkened(0.4))
	for r in 5:
		var y := a.y + r * 0.5
		var x := a.x - (0.4 if r % 2 else 0.0)
		while x < b.x - 0.02:
			var x1 := x + f.z(0.6, 1.1)
			if b.x - x1 < 0.35:
				x1 = b.x
			f.quader("matt", Vector3(maxf(x, a.x) + 0.006, y + 0.003, a.z - f.z(0, 0.015)), Vector3(x1 - 0.006, y + 0.497, b.z + f.z(0, 0.015)), KALK[0].lerp(KALK[1], f.z(0.2, 0.8)), KALK[2], 0.01, 0.025)
			x = x1


# --- Häuser ---

## Speicherturm: unten Stein, oben Putz, blaues Ziegeldach
func _turm(a: Vector3, b: Vector3) -> void:
	_ton = KALK
	f.lage = Transform3D.IDENTITY
	_mauerkasten(a, Vector3(b.x, 2.62, b.z), 0.5)
	var traufe := 6.55
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.15))
		var fe := []
		for x: float in ([-1.9, 0.0, 1.9] if s % 2 == 0 else [-1.1, 1.1]):
			fe.append([x, 0.85, 4.0, 5.3, 0.0, "blind"])
		_lochwand(-l + 0.05, l - 0.05, 2.6, traufe, 0.2, fe, KREIDE, KREIDE, KREIDE)
		for l_: Array in fe:
			_dunkel(l_)
			_fenster(l_, 0.2, BLAU, 0, false)
			_blumenkasten(l_[0], l_[2] - 0.08, s)
		f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
		if s % 2 == 0:
			_blindtor(-1.5, 1.5, 2.1, BLAU)
			_blindtor(1.5, 1.5, 2.1, ROT_BRETT if s == 0 else BLAU)
		else:
			_blindtor(0.0, 1.6, 2.15, GRUEN_BRETT)
		_block(Vector3(-l - 0.03, 2.55, -0.08), Vector3(l + 0.03, 2.74, 0.14), HOLZ, HOLZ.lightened(0.15), 0.03)
	f.lage = Transform3D.IDENTITY
	for e: Array in [[b.x, b.z, 1, 1], [b.x, a.z, 1, -1], [a.x, b.z, -1, 1], [a.x, a.z, -1, -1]]:
		_ecksteine(Vector3(e[0] - e[2] * 0.06, 0, e[1] - e[3] * 0.06), Vector2(e[2], e[3]), 2.74, traufe - 0.1)
	f.lage = Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5))
	f.dach(b.x - a.x + 0.5, b.z - a.z + 0.5, traufe, 1.5, DACH, DACH_TIEF, HOLZ)
	# Seilzug über dem Tor
	f.lage = _seite(a, b, 0)[0]
	f.balken("matt", Vector3(1.5, 6.1, -0.2), Vector3(1.5, 6.1, 0.95), 0.18, 0.2, HOLZ)
	f.balken("matt", Vector3(1.5, 5.5, -0.1), Vector3(1.5, 6.05, 0.6), 0.12, 0.12, HOLZ)
	f.lage = Transform3D.IDENTITY


## Dunkles Glas hinter einem gemalten Fenster
func _dunkel(l: Array) -> void:
	var hb: float = l[1] * 0.5
	f.platt("matt", PackedVector3Array([Vector3(l[0] - hb, l[2], 0.104), Vector3(l[0] + hb, l[2], 0.104), Vector3(l[0] + hb, l[3], 0.104), Vector3(l[0] - hb, l[3], 0.104)]), Vector3.BACK, Color("2c3658"))


## Torhaus: unten ein Lager aus Stein, darüber im Norden ein offener Gang und im Süden eine verputzte Kammer, auf dem Gang
## eine Stube mit Ziegeldach. gang: Tiefe des Gangs, stube: Höhe der Traufe
func _torhaus(a: Vector3, b: Vector3, gang: float, stube: float) -> void:
	f.lage = Transform3D.IDENTITY
	_mauerkasten(a, Vector3(b.x, 2.6, b.z), 0.5)
	for s in 4:
		var q := _seite(a, b, s)
		f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
		if s % 2 == 0:
			_blindtor(-1.5, 1.4, 2.05, BLAU)
			_blindtor(1.6, 1.4, 2.05, OCKER.darkened(0.2))
		else:
			_blindtor(0.0, 1.6, 2.1, [BLAU, ROT_BRETT][s / 2])
	# Kammer: drei Seiten, die vierte ist die Wand des Gangs
	var k := Vector3(a.x, 2.6, a.z + gang)
	for s: int in [0, 1, 3]:
		var q := _seite(k, b, s)
		var l: float = q[1]
		f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.14))
		var fe := []
		for x: float in ([-2.0, 0.0, 2.0] if s == 0 else [0.0]):
			fe.append([x, 0.9, 0.75, 1.85, 0.0, "blind"])
		_lochwand(-l + 0.04, l - 0.04, 0.02, 2.35, 0.2, fe, FASSADEN[2], FASSADEN[2], KREIDE)
		for l_: Array in fe:
			_dunkel(l_)
			_fenster(l_, 0.2, GRUEN_BRETT, 0, false)
			_blumenkasten(l_[0], l_[2] - 0.08, s + 1)
		f.lage = (q[0] as Transform3D)
		_block(Vector3(-l - 0.03, -0.07, -0.2), Vector3(l + 0.03, 0.14, 0.04), HOLZ, HOLZ.lightened(0.15), 0.03)
		var x := -l - 0.032
		while x < l:  # Gesims
			var w := minf(f.z(0.9, 1.4), l + 0.032 - x)
			if l + 0.032 - x - w < 0.5:
				w = l + 0.032 - x
			f.quader("matt", Vector3(x + 0.005, 2.33, -0.45), Vector3(x + w - 0.005, 2.578 - s * 0.003, 0.04), KALK[1], KALK[2], 0.008, 0.03)
			x += w
	f.lage = Transform3D.IDENTITY
	_bohlen(Vector3(a.x + 0.4, 5.05, k.z + 0.02), Vector3(b.x - 0.4, 5.16, b.z - 0.4), 0, 0.34, BRETT)
	for s: int in [1, 3]:  # Steinbogen an beiden Enden des Gangs
		f.lage = (_seite(Vector3(a.x, 2.6, a.z), Vector3(b.x, 5, a.z + gang), s)[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.165))
		_steinbogen([0.0, 2.12, 0.0, 2.5, 0.4, "tor"], 0.0, 0.33, 0.2)
	# Stube
	var o := Vector3(b.x, stube, k.z)
	for s in 4:
		var q := _seite(Vector3(a.x, 5.2, a.z), o, s)
		var l: float = q[1]
		f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.14))
		var fe := []
		for x: float in ([-2.0, 0.0, 2.0] if s % 2 == 0 else [0.0]):
			fe.append([x, 0.7, 0.6, 1.4, 0.0, "blind"])
		_lochwand(-l + 0.04, l - 0.04, 0.02, stube - 5.2, 0.2, fe, KREIDE, KREIDE, KREIDE)
		for l_: Array in fe:
			_dunkel(l_)
			_fenster(l_, 0.2, BLAU, 0, false)
		f.lage = (q[0] as Transform3D)
		_block(Vector3(-l - 0.03, -0.07, -0.2), Vector3(l + 0.03, 0.14, 0.04), HOLZ, HOLZ.lightened(0.15), 0.03)
	f.lage = Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, 0, a.z + gang * 0.5))
	f.dach(b.x - a.x + 0.4, gang + 0.4, stube, 0.9, DACH, DACH_TIEF, HOLZ)
	f.lage = Transform3D.IDENTITY


## Hafenhaus als Rand der Karte. Man sieht nur die Seite zum Platz.
func _fassade(a: Vector3, b: Vector3, nr: int) -> void:
	var s := 1 if b.x - a.x < b.z - a.z else 2  # Westen schaut nach +x, Süden nach -z
	var q := _seite(a, b, s)
	var l: float = q[1]
	var h := b.y
	var farbe: Color = FASSADEN[nr % 6]
	f.lage = (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.16))
	var hin := f.lage
	var sockel := 2.5 if nr % 2 else 1.1
	_mauerwerk(Vector3(-l, 0, -0.3), Vector3(l, sockel, 0.16), 0, 0.46, 0.0, 0.95)
	_lochwand(-l, l, sockel - 0.05, h, 0.2, [], farbe.darkened(0.12), farbe, farbe)
	_glatt("putz", Vector3(-l, 4.0, -6.0), Vector3(l, h, -0.11), farbe, farbe)
	_block(Vector3(-l, 2.78, 0.05), Vector3(l, 2.94, 0.17), HOLZ, HOLZ.lightened(0.15), 0.025)
	var n := maxi(2, roundi(l * 2.0 / 2.7))
	var laden: Color = [BLAU, ROT_BRETT, GRUEN_BRETT, BLAU_TIEF][nr % 4]
	for i in n:
		var x := lerpf(-l, l, (i + 0.5) / n)
		f.lage = hin
		if h > 4.4:
			var fe := [x, 0.9, 3.45, 4.65, 0.0, "blind"]
			_dunkel(fe)
			_fenster(fe, 0.2, laden, 0, (i + nr) % 3 == 0)
			if i % 2 == nr % 2:  # Blumenkasten
				_blumenkasten(x, 3.38, nr + i)
		if h > 6.5:
			_dunkel([x, 0.8, 5.35, 6.2])
			_fenster([x, 0.8, 5.35, 6.2, 0.0, "blind"], 0.2, laden, 0, (i + nr) % 2 == 0)
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.07))
		if i % 2 == 0:
			_blindtor(x, 1.52, 2.15, laden.darkened(0.05))
	for x: float in [-1.0, 1.0]:  # Ecksteine zum Nachbarn
		var y := 0.0
		while y < h - 0.3:
			var w := f.z(0.22, 0.5)
			var hoch := f.z(0.34, 0.5)
			f.lage = hin
			f.quader("matt", Vector3(minf(x * l, x * (l - w)), y, -0.1), Vector3(maxf(x * l, x * (l - w)), minf(y + hoch, h - 0.05) - 0.01, 0.185), KALK[0].lerp(KALK[1], f.z(0.2, 0.8)), KALK[2], 0.01, 0.025)
			y += hoch
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.17))  # Ranken zwischen den Toren
	for i in range(1, n):
		if (i + nr) % 2:
			continue
		var x := lerpf(-l, l, float(i) / n)
		var oben := minf(h - 0.4, 5.0)
		_ranke([Vector3(x, 0, 0), Vector3(x + 0.1, 1.5, 0), Vector3(x - 0.1, 3.0, 0), Vector3(x + 0.05, oben, 0)], 0.26, [ROT, EFEU, WEISS, FLIEDER, EFEU][(nr + i) % 5], 7.0)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -2.9))
	f.dach(l * 2.0 + 0.3, 6.5, h + 0.02, 1.7, DACH if nr % 3 else ZIEGEL.lerp(ROT_BRETT, 0.35), DACH_TIEF if nr % 3 else ZIEGEL_TIEF, HOLZ)
	f.lage = Transform3D.IDENTITY


## Blumenkasten unter einem Fenster. oben: Höhe der Oberkante
func _blumenkasten(x: float, oben: float, nr: int) -> void:
	_block(Vector3(x - 0.5, oben - 0.2, 0.1), Vector3(x + 0.5, oben, 0.33), BRETT.darkened(0.2), BRETT, 0.02)
	var bunt: Array = [ROT, WEISS, FLIEDER][nr % 3]
	for k in 5:
		f.krone("blatt", Vector3(x - 0.4 + k * 0.2, oben + 0.05, 0.24), Vector3(0.16, 0.15, 0.13), 14, 0.17, EFEU[0] if k % 2 else bunt[0], EFEU[1] if k % 2 else bunt[1], 0.6, true)
	for k in 3:  # hängt über den Rand
		f.krone("blatt", Vector3(x - 0.3 + k * 0.3, oben - 0.14, 0.33), Vector3(0.13, 0.17, 0.05), 10, 0.15, EFEU[0], EFEU[1], 0.9, true)


## Segeltuch, das über eine Kante hängt. x an der Wand entlang, y = 0 ist die Oberkante
func _segeltuch(t: Transform3D, breit: float, hoch: float, streif: Color) -> void:
	f.lage = t
	var nx := 14
	var ny := 8
	var p := func(i: int, k: int) -> Vector3:
		var u := float(i) / nx
		var v := float(k) / ny
		var lang := hoch * (0.62 + 0.38 * sin(u * PI * 0.85 + 0.5))
		var falte := 0.05 + 0.055 * sin(u * 17.0 + v * 1.5) * v
		return Vector3((u - 0.5) * breit * (1.0 - 0.18 * v), 0.02 - v * lang, 0.04 + falte)
	for i in nx:
		for k in ny:
			var q := [p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), p.call(i, k + 1)]
			var n: Vector3 = (q[1] - q[0]).cross(q[0] - q[3]).normalized()
			var c: Color = streif if i % 4 < 1 else Color("f0dfba")
			for r: float in [1.0, -1.0]:
				f.platt("matt", PackedVector3Array(q.map(func(v: Vector3) -> Vector3: return v + Vector3(0, 0, signf(n.z) * 0.006 * r))), n * r, c)
	f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))
	_block(Vector3(-breit * 0.5, -0.02, -1.4), Vector3(breit * 0.5, 0.025, 0.1), Color("f0dfba"), Color("f6e8c8"), 0.012)
	f.lage = Transform3D.IDENTITY


# --- Umgebung ---

func _umgebung() -> void:
	var t0 := Vector3(1.35, 0, 1.03)  # Speicherturm
	var t1 := Vector3(7.45, 8.05, 5.91)
	var h0 := Vector3(-7.77, 0, 0.78)  # Torhaus
	var h1 := Vector3(-1.67, 5.18, 5.66)
	var k0 := Vector3(-7.5, 0, -6.46)  # Kästen im Nordwesten
	var k1 := Vector3(-1.4, 5.2, -1.58)
	_turm(t0, t1)
	_torhaus(h0, h1, 2.44, 7.1)
	_segeltuch(_seite(k0, k1, 0)[0] * Transform3D(Basis.IDENTITY, Vector3(-1.4, 5.2, 0)), 2.9, 3.3, ROT_BRETT)
	_segeltuch(_seite(k0, k1, 2)[0] * Transform3D(Basis.IDENTITY, Vector3(1.2, 5.2, 0)), 2.6, 2.6, BLAU)
	# Ranken am Turm und am Torhaus
	f.lage = _seite(t0, t1, 0)[0]
	_ranke([Vector3(-2.85, 0, 0), Vector3(-2.75, 1.6, 0), Vector3(-2.85, 3.2, 0), Vector3(-2.6, 4.6, 0), Vector3(-2.75, 5.7, 0)], 0.24, ROT, 9.0)
	f.lage = _seite(t0, t1, 1)[0]
	_ranke([Vector3(1.95, 0, 0), Vector3(1.9, 1.4, 0), Vector3(1.8, 2.7, 0), Vector3(1.9, 4.2, 0)], 0.26, EFEU, 9.0)
	f.lage = _seite(h0, h1, 0)[0]
	_ranke([Vector3(-2.7, 0, 0), Vector3(-2.75, 1.5, 0), Vector3(-2.6, 2.8, 0), Vector3(-1.6, 3.0, 0), Vector3(-0.3, 2.9, 0)], 0.24, EFEU, 8.0)
	f.lage = _seite(h0, h1, 1)[0]
	_ranke([Vector3(-2.1, 5.1, 0), Vector3(-2.05, 4.0, 0), Vector3(-2.1, 3.0, 0)], 0.26, ROT, 9.0, false)
	f.lage = Transform3D.IDENTITY
	_pflaster()
	_kaikante()
	_saum(["bound", "cont", "crate", "cont_klein", "faesser", "muelle", "fass1"], [Color("6f8a44"), Color("c4cc74"), Color("4f8f58")], ROT[1], 0.85)
	_schmuck()
	_wasserseite()
	_stadt()


## Dielenboden, bündig mit dem Pflaster
func _dielen(a: Vector3, b: Vector3) -> void:
	_innen.append(AABB(a - Vector3.ONE * 0.1, b - a + Vector3.ONE * 0.2) if f.lage == Transform3D.IDENTITY else f.lage * AABB(a - Vector3.ONE * 0.1, b - a + Vector3.ONE * 0.2))
	_glatt("matt", Vector3(a.x + 0.01, -0.06, a.z + 0.01), Vector3(b.x - 0.01, 0.0338, b.z - 0.01), HOLZ.darkened(0.55), HOLZ.darkened(0.55))
	var n := roundi((b.z - a.z) / 0.3)
	for i in n:
		var z0 := lerpf(a.z, b.z, float(i) / n) + 0.005
		var z1 := lerpf(a.z, b.z, float(i + 1) / n) - 0.005
		var x := a.x
		while x < b.x - 0.05:
			var x1 := x + f.z(1.4, 2.8)
			if b.x - x1 < 0.8:
				x1 = b.x
			var ton := Color("b98452").darkened(f.z(0, 0.2))
			_block(Vector3(x + 0.004, -0.02, z0), Vector3(x1 - 0.004, f.z(0.037, 0.042), z1), ton, ton.lightened(0.1), 0.008)
			x = x1


## Alte, gesprungene Kaiplatten
func _pflaster() -> void:
	var p := Bruchpflaster.new(f)
	p.erde = KAI.darkened(0.35).lerp(Color("8a8a50"), 0.35)
	p.waechst = func(o: Vector3) -> bool: return _waechst(o) and _frei(o, 0.05)
	p.farbe = func(_o: Vector2) -> Color:
		var ton := KAI.lerp(KAI_HELL, f.z(0.1, 1.2))
		if f.wuerfel.randf() < 0.13:
			ton = ton.lerp(KAI_BLAU, f.z(0.3, 0.65))
		return ton.darkened(f.z(0, 0.08))
	p.lege(Vector2(-16.6, -18.4), Vector2(18.6, 15.6))
	for i in 90:  # Gras in den Fugen
		var o := Vector3(f.z(-16, 16), 0, f.z(-15, 15))
		if _waechst(o) and _frei(o, 0.25):
			f.grasbueschel("blatt", o, 9, f.z(0.1, 0.2), 0.09, Color("6f8a44"), Color("c4cc74"))


## Kein Kasten steht näher als r
func _frei(o: Vector3, r: float) -> bool:
	for i in karte.fest:
		if karte.kern_von[i].y > 1.0 or karte.arten[i] == "luft":
			continue
		var m := (karte.kern_von[i] + karte.kern_bis[i]) * 0.5
		var q := _ort(m, karte.winkel[i]).affine_inverse() * Vector3(o.x, m.y, o.z)
		var h := (karte.kern_bis[i] - karte.kern_von[i]) * 0.5
		if absf(q.x) < h.x + r and absf(q.z) < h.z + r:
			return false
	return true


func _waechst(o: Vector3) -> bool:
	for k: AABB in _innen:  # auf Dielen wächst nichts
		if k.has_point(Vector3(o.x, 0, o.z)):
			return false
	return absf(o.x) < 16.5 and absf(o.z) < 15.5 and _frei(o, 0.0)


## Außen vor der Kaimauer: die Kante zum Wasser, Poller und Taue
func _kaikante() -> void:
	_ton = [KAI_BLAU.darkened(0.15), KAI, KAI_HELL]
	_mauerwerk(Vector3(-40, -3.0, -18.9), Vector3(19.1, -0.02, -18.4), 0, 0.7, 0.3, 1.6, 0.05)
	_mauerwerk(Vector3(18.6, -3.0, -18.4), Vector3(19.1, -0.03, 60), 2, 0.7, 0.3, 1.6, 0.05)
	for q: Array in [[-13, -18.0], [-6.5, -18.0], [6, -18.0], [12.5, -18.0], [18.0, -10], [18.0, -2], [18.0, 6.5], [18.0, 13]]:
		f.lage = Transform3D(Basis.IDENTITY, Vector3(q[0], 0, q[1]))
		f.dreh("matt", [Vector2(0.26, 0), Vector2(0.22, 0.1), Vector2(0.19, 0.55), Vector2(0.3, 0.62), Vector2(0.3, 0.78), Vector2(0.0, 0.88)], 10, [EISEN, EISEN, EISEN.lightened(0.1), EISEN.lightened(0.2), EISEN.lightened(0.25)])
	f.lage = Transform3D.IDENTITY


func _wasserseite() -> void:
	_schiff(f, Transform3D(Basis(Vector3.UP, 0.04), Vector3(-7.5, MEER, -22.6)), 17.0, BLAU, ROT_BRETT, 1.0)
	_schiff(f, Transform3D(Basis(Vector3.UP, PI + 0.06), Vector3(10.5, MEER, -23.2)), 13.0, ROT_BRETT, OCKER, 0.0)
	_schiff(f, Transform3D(Basis(Vector3.UP, PI * 0.5 - 0.05), Vector3(23.0, MEER, 2.0)), 15.0, GRUEN_BRETT, BLAU, 1.0)
	for q: Array in [[-38, -62, 0.5, 15.0], [42, -78, 2.4, 16.0], [58, -46, 0.2, 14.0], [70, -4, 1.3, 17.0], [-8, -112, 0.1, 18.0]]:
		_schiff(fern, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], MEER, q[1])), q[3], [BLAU, ROT_BRETT, OCKER][int(q[3]) % 3], [ROT_BRETT, BLAU][int(q[3]) % 2], 1.0)
	_kran(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(20.6, 0, -12.5)))
	_leuchtturm(Vector3(15, MEER, -62))
	for q: Array in [[-95, -150, 26, 16], [-50, -190, 34, 22], [70, -185, 40, 26], [130, -110, 30, 18], [150, -20, 34, 22]]:  # Felseninseln
		fern.lage = Transform3D(Basis(Vector3.UP, q[0]), Vector3(q[0], MEER - 4.0, q[1]))
		fern.stein("matt", Vector3(-q[2], 0, -q[2] * 0.6), Vector3(q[2], q[3], q[2] * 0.6), Color("b7a08c"), Color("9fb466"), 0.42, 20, 0.4)
		fern.stein("matt", Vector3(-q[2] * 0.6, 0, -q[2] * 0.5), Vector3(q[2] * 0.3, q[3] * 1.6, q[2] * 0.5), Color("b7a08c"), Color("9fb466"), 0.5, 20, 0.4)
	fern.lage = Transform3D.IDENTITY


## Alles Weitere hängt an Wänden, über den Köpfen oder steht hinter der Kaimauer. Nichts davon ist im Weg.
func _schmuck() -> void:
	# Ranken an Lagern und Schuppen: [Kasten, Seite, x, Farben]
	for q: Array in [[Vector3(-16.48, 0, -3.629), Vector3(-14.04, 2.58, 2.471), 2, 0.0, EFEU], [Vector3(-3.071, 0, 9.58), Vector3(3.029, 2.58, 12.02), 2, 0.0, ROT],
			[Vector3(-3.071, 0, 9.58), Vector3(3.029, 2.58, 12.02), 3, 1.0, EFEU]]:
		f.lage = _seite(q[0], q[1], q[2])[0]
		var x: float = q[3]
		_ranke([Vector3(x, 0, 0), Vector3(x + 0.05, 1.2, 0), Vector3(x - 0.1, 2.3, 0), Vector3(x + 0.7, 2.45, 0)], 0.2, q[4], 9.0)
	for q: Array in [[Vector3(-14.04, 0, -3.58), Vector3(-11.6, 2.6, 2.52), 1, -2.6, 2.6, ROT], [Vector3(11.6, 0, -3.629), Vector3(16.48, 2.6, 2.471), 0, -2.2, -0.2, EFEU], [Vector3(-3.071, 0, 12.02), Vector3(3.029, 2.6, 14.46), 0, -2.7, 2.6, FLIEDER], [Vector3(-3.071, 0, -15.5), Vector3(3.029, 2.6, -13.06), 3, -1.1, 0.0, EFEU]]:
		f.lage = _seite(q[0], q[1], q[2])[0]  # hängt von der Dachkante, die Tore bleiben frei
		_ranke([Vector3(q[3], 2.5, 0), Vector3(lerpf(q[3], q[4], 0.5), 2.44, 0), Vector3(q[4], 2.5, 0)], 0.15, q[5], 6.0, false)
	f.lage = Transform3D.IDENTITY
	# Leinen mit Wimpeln über den Gassen
	for q: Array in [[Vector3(-7.5, 5.0, -4.6), Vector3(-16.4, 4.95, -3.0)], [Vector3(-7.77, 4.8, 4.2), Vector3(-16.4, 4.95, 6.2)], [Vector3(-1.4, 5.1, -2.4), Vector3(1.35, 5.9, 1.4)],
			[Vector3(-1.67, 4.8, 4.9), Vector3(1.35, 5.1, 5.2)], [Vector3(4.0, 6.1, 5.91), Vector3(5.2, 5.0, 15.4)], [Vector3(-4.6, 4.8, 5.66), Vector3(-5.6, 5.4, 15.4)]]:
		_wimpel(q[0], q[1])
	# Netze und Tauwerk an der Kaimauer und an Schuppenwänden
	for q: Array in [[Vector3(-11.8, 1.1, -15.5), 0.0, 2.6, 0.95], [Vector3(6.4, 1.1, -15.5), 0.0, 2.8, 0.95], [Vector3(16.5, 1.1, 5.2), -PI * 0.5, 2.6, 0.95], [Vector3(16.5, 1.1, -8.5), -PI * 0.5, 2.8, 0.95], [Vector3(-11.52, 2.3, -0.5), PI * 0.5, 2.6, 1.5]]:
		f.lage = Transform3D(Basis(Vector3.UP, q[1]), q[0])
		_netz(q[2], q[3])
	for q: Array in [[-8.6, -15.42, 0.0], [10.6, -15.42, 0.0], [16.42, -5.6, -PI * 0.5], [16.42, 8.4, -PI * 0.5]]:
		f.lage = Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0.72, q[1]))
		_tauring(0.3)
	f.lage = Transform3D.IDENTITY
	# Palmen und Blumenkübel hinter der Kaimauer
	for q: Array in [[-15.2, -17.3, 6.4], [3.9, -17.2, 7.2], [15.6, -17.0, 6.0], [17.6, 5.0, 6.8], [17.7, 11.4, 5.8]]:
		_palme(f, Vector3(q[0], 0, q[1]), q[2])
	var nr := 0
	for q: Array in [[-9.6, -16.9], [-4.6, -16.9], [8.6, -16.9], [11.0, -16.9], [17.4, -6.0], [17.4, 0.6], [17.4, 8.6], [17.4, 13.8]]:
		f.lage = Transform3D(Basis.IDENTITY, Vector3(q[0], 0, q[1]))
		f.dreh("matt", [Vector2(0.3, 0), Vector2(0.4, 0.5), Vector2(0.5, 0.85), Vector2(0.54, 0.95), Vector2(0.44, 0.95), Vector2(0, 0.88)], 12, [Color("c8673a"), Color("b9552f"), Color("d98a4e"), Color("e0a068"), HOLZ.darkened(0.5)])
		_busch(Vector3(0, 0.95, 0), 0.62, [ROT[1], WEISS[1], FLIEDER[1]][nr % 3])
		nr += 1
	f.lage = Transform3D.IDENTITY
	# Möwen auf Pollern, Turm und Kran
	for q: Array in [[-6.5, 0.88, -18.0, 0.6], [6.0, 0.88, -18.0, 2.4], [18.0, 0.88, 6.5, 3.6], [18.0, 0.88, -2.0, 1.2], [3.95, 8.1, 3.47, 0.9], [5.05, 8.1, 3.47, 2.7]]:
		_moewe(Vector3(q[0], q[1], q[2]), q[3])
	# Blütenblätter am Boden, flach wie Papier
	for q: Array in [[-7.3, -1.0], [-1.0, 3.4], [-0.6, 9.0], [-11.0, 0.0]]:
		for k in 26:
			var o := Vector3(q[0] + f.z(-0.9, 0.9) * f.z(0.3, 1.0), 0.045, q[1] + f.z(-0.9, 0.9) * f.z(0.3, 1.0))
			if _frei(o, 0.05):
				var w := f.z(0, TAU)
				f.blatt_klein("blatt", o, Vector3(cos(w), 0.06, sin(w)).normalized(), Vector3.UP, 0.08, 0.07, ROT[0], ROT[1])


## Durchhängende Leine mit bunten Wimpeln
func _wimpel(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	var n := maxi(3, roundi(l / 0.6))
	var tief := l * 0.045
	var p := func(u: float) -> Vector3: return a.lerp(b, u) - Vector3(0, 4.0 * tief * u * (1.0 - u), 0)
	var quer := Vector3.UP.cross(b - a).normalized()
	for i in n:
		var u: Vector3 = p.call(float(i) / n)
		var v: Vector3 = p.call(float(i + 1) / n)
		f.rohr("matt", [u, v], [0.014, 0.014], 3, SEIL, SEIL)
		var c: Color = [ROT_BRETT, KREIDE, BLAU, OCKER][i % 4]
		for s: float in [-1.0, 1.0]:
			f.platt("matt", PackedVector3Array([u.lerp(v, 0.15) + quer * s * 0.003, u.lerp(v, 0.85) + quer * s * 0.003, u.lerp(v, 0.5) + Vector3(0, -0.42, 0) + quer * s * 0.003]), quer * s, c)


## Fischernetz, das von y = 0 an einer Wand herunterhängt
func _netz(breit: float, hoch: float) -> void:
	var nx := roundi(breit / 0.2)
	var ny := roundi(hoch / 0.2)
	var p := func(i: int, k: int) -> Vector3:
		var u := float(i) / nx
		var v := float(k) / ny
		return Vector3((u - 0.5) * breit * (1.0 - 0.12 * v), -hoch * v * (0.72 + 0.28 * sin(u * PI)) - 0.09 * sin(u * PI * 3.0) * sin(u * PI * 3.0) * (1.0 - v), 0.05 + 0.02 * sin(i * 1.3 + k))
	for i in nx + 1:
		for k in ny + 1:
			if i < nx and k < ny:  # Rauten
				f.rohr("matt", [p.call(i, k), p.call(i + 1, k + 1)], [0.011, 0.011], 3, SEIL, SEIL)
				f.rohr("matt", [p.call(i + 1, k), p.call(i, k + 1)], [0.011, 0.011], 3, SEIL, SEIL)
			if i < nx and k == 0:
				f.rohr("matt", [p.call(i, 0), p.call(i + 1, 0)], [0.025, 0.025], 4, SEIL, SEIL)
				if i % 2:
					_block(p.call(i, 0) - Vector3(0.06, 0.045, 0.045), p.call(i, 0) + Vector3(0.06, 0.045, 0.045), Color("d9683c"), Color("f08a52"), 0.02)


## Aufgerolltes Tau an einem Haken
func _tauring(r: float) -> void:
	for k in 3:
		var pkt := []
		var rad := []
		for i in 15:
			var w := TAU * i / 14.0
			pkt.append(Vector3(cos(w) * (r - k * 0.035), sin(w) * (r - k * 0.035) * 1.12 - k * 0.02, 0.035 + k * 0.022))
			rad.append(0.026)
		f.rohr("matt", pkt, rad, 5, SEIL.darkened(0.05 * k), SEIL)
	_block(Vector3(-0.035, r - 0.05, 0), Vector3(0.035, r + 0.12, 0.12), EISEN, EISEN.lightened(0.25), 0.012)


## Palme mit gefiederten Wedeln
func _palme(w: Form, o: Vector3, h: float) -> void:
	var neig := Vector3(f.z(-0.5, 0.5), 0, f.z(-0.5, 0.5))
	var pkt := []
	var rad := []
	for i in 9:
		var t := i / 8.0
		pkt.append(o + neig * t * t + Vector3(0, h * t, 0))
		rad.append(lerpf(0.26, 0.14, t) * (1.12 if i % 2 else 0.95))
	w.rohr("matt", pkt, rad, 8, Color("8a6446"), Color("b48a5c"))
	var kopf: Vector3 = pkt[-1]
	for k in 13:
		var a := k * 2.39996
		var steil := 0.75 - 0.085 * k
		var r := Vector3(cos(a), 0, sin(a))
		var quer := Vector3(-r.z, 0, r.x)
		var alt := kopf
		for i in 9:
			var t := (i + 1) / 9.0
			var p := kopf + r * 2.5 * t * (1.0 - 0.12 * t) + Vector3(0, steil * 1.9 * t - 2.1 * t * t, 0)
			var d := (p - alt).normalized()
			var ton := BLATT_T.lerp(BLATT_H, clampf(0.25 + steil * 0.5 + f.z(-0.1, 0.15), 0.0, 1.0))
			for s: float in [-1.0, 1.0]:
				var v := (quer * s * 0.9 + d * 0.65 + Vector3(0, -0.32, 0)).normalized()
				w.blatt_klein("blatt", p, v, (Vector3.UP + quer * s * 0.3).normalized(), 0.75 * (1.0 - 0.45 * absf(t - 0.4)), 0.2, ton.darkened(0.15), ton)
			w.rohr("matt", [alt, p], [0.03, 0.02], 3, Color("7f9238"), Color("a9b84a"))
			alt = p
	for k in 4:  # Datteln
		var a := k * 1.6
		w.krone("blatt", kopf + Vector3(cos(a) * 0.22, -0.25, sin(a) * 0.22), Vector3(0.12, 0.2, 0.12), 10, 0.12, Color("b06a24"), Color("e0a040"), 0.8, true)


func _moewe(o: Vector3, dreh: float) -> void:
	var alt := f.lage
	f.lage = Transform3D(Basis(Vector3.UP, dreh), o)
	var weiss := Color("f7f3ea")
	var grau := Color("8f9bb0")
	f.rohr("matt", [Vector3(-0.2, 0.2, 0), Vector3(-0.1, 0.2, 0), Vector3(0.05, 0.22, 0), Vector3(0.14, 0.28, 0), Vector3(0.17, 0.36, 0), Vector3(0.22, 0.38, 0), Vector3(0.26, 0.37, 0)], [0.015, 0.07, 0.09, 0.06, 0.05, 0.045, 0.0], 7, weiss, weiss)
	f.rohr("matt", [Vector3(0.25, 0.375, 0), Vector3(0.34, 0.355, 0)], [0.018, 0.0], 5, Color("f0a030"), Color("f0a030"))
	for s: float in [-1.0, 1.0]:
		f.stein("matt", Vector3(-0.28, 0.17, minf(s * 0.05, s * 0.095)), Vector3(0.08, 0.27, maxf(s * 0.05, s * 0.095)), grau, grau.lightened(0.15), 0.12, 2, 0.01)
		f.rohr("matt", [Vector3(0.02, 0, s * 0.03), Vector3(0.0, 0.16, s * 0.03)], [0.009, 0.009], 3, Color("f0a030"), Color("f0a030"))
	f.lage = alt


## Handelsschiff. x zeigt zum Bug, y = 0 ist die Wasserlinie. offen: 1 = Segel gesetzt, 0 = gerefft
func _schiff(w: Form, t: Transform3D, lang: float, farbe: Color, streif: Color, offen: float) -> void:
	w.lage = t
	var n := 16
	var reihen := 6
	var rand := func(u: float) -> float: return lang * (0.135 + 0.10 * pow(absf(u), 2.6) + (0.05 * u * u if u < 0.0 else 0.0))
	var pkt := func(i: int, k: int, s: float) -> Vector3:
		var u := 2.0 * i / n - 1.0
		var v := float(k) / reihen
		var b := lang * 0.15 * pow(1.0 - pow(absf(u), 2.4), 0.6) * pow(v, 0.42) * (1.0 - 0.1 * v * v)
		return Vector3(u * lang * (0.4 + 0.1 * v), lerpf(-0.9, rand.call(u), v), s * b)
	var toene := [HOLZ.darkened(0.45), HOLZ.darkened(0.2), HOLZ, HOLZ.lightened(0.1), KREIDE.darkened(0.08), farbe]
	for i in n:
		for k in reihen:
			for s: float in [-1.0, 1.0]:
				var q := [pkt.call(i, k, s), pkt.call(i + 1, k, s), pkt.call(i + 1, k + 1, s), pkt.call(i, k + 1, s)]
				var nn: Vector3 = ((q[2] - q[0]) as Vector3).cross(q[3] - q[1]).normalized()
				if nn.z * s < 0.0:
					nn = -nn
				w.platt("matt", PackedVector3Array(q), nn, (toene[k] as Color).darkened(0.05 * (i % 2)))
				if k == reihen - 1:
					w.platt("matt", PackedVector3Array(q.map(func(p: Vector3) -> Vector3: return p - nn * 0.08)), -nn, HOLZ)
		var o := Vector3(0, -lang * 0.03, 0)
		w.platt("matt", PackedVector3Array([pkt.call(i, reihen, -1.0) + o, pkt.call(i + 1, reihen, -1.0) + o, pkt.call(i + 1, reihen, 1.0) + o, pkt.call(i, reihen, 1.0) + o]), Vector3.UP, BRETT)
		for s: float in [-1.0, 1.0]:
			w.balken("matt", pkt.call(i, reihen, s), pkt.call(i + 1, reihen, s), 0.16, 0.12, HOLZ.darkened(0.2))
	# Heck wie ein Schwanenhals, Bug mit Pfosten
	var heck := Vector3(-lang * 0.5, rand.call(-1.0), 0)
	w.rohr("matt", [heck + Vector3(0.2, -0.6, 0), heck + Vector3(-0.35, 0.5, 0), heck + Vector3(-0.3, 1.5, 0), heck + Vector3(0.35, 2.0, 0), heck + Vector3(0.8, 1.6, 0)], [0.24, 0.2, 0.16, 0.12, 0.05], 6, farbe, OCKER.lightened(0.2))
	var bug := Vector3(lang * 0.5, rand.call(1.0), 0)
	w.rohr("matt", [bug + Vector3(-0.25, -0.8, 0), bug + Vector3(0.2, 0.3, 0), bug + Vector3(0.35, 1.0, 0)], [0.24, 0.2, 0.14], 6, farbe, OCKER.lightened(0.2))
	# Mast, Rah, Segel, Taue
	var hoch := lang * 0.72
	var mast := Vector3(lang * 0.04, hoch, 0)
	w.rohr("matt", [Vector3(lang * 0.04, 0.3, 0), mast], [0.2, 0.11], 7, HOLZ, BRETT)
	var y := hoch * 0.88
	var halb := lang * 0.27
	var vor := 0.28
	w.rohr("matt", [Vector3(mast.x + vor, y - 0.25, -halb), Vector3(mast.x + vor, y, 0), Vector3(mast.x + vor, y - 0.25, halb)], [0.06, 0.12, 0.06], 6, HOLZ, HOLZ)
	var tuch := func(i: int, k: int) -> Vector3:
		var u := i / 10.0 * 2.0 - 1.0
		var v := k / 6.0
		var fall := hoch * (0.52 if offen > 0.5 else 0.09)
		return Vector3(mast.x + vor + 0.1 + sin(v * PI * 0.9) * (lang * 0.075 if offen > 0.5 else 0.25) * (1.0 - 0.35 * u * u), y - 0.12 - 0.22 * absf(u) - v * fall * (1.0 - 0.1 * u * u), u * halb * (0.94 - 0.08 * sin(v * PI)))
	for i in 10:
		for k in 6:
			var q := [tuch.call(i, k), tuch.call(i + 1, k), tuch.call(i + 1, k + 1), tuch.call(i, k + 1)]
			var nn: Vector3 = ((q[2] - q[0]) as Vector3).cross(q[3] - q[1]).normalized()
			var c := streif if i % 3 == 1 else Color("f7e9c9")
			w.platt("matt", PackedVector3Array(q), nn, c)
			w.platt("matt", PackedVector3Array(q.map(func(p: Vector3) -> Vector3: return p - nn * 0.02)), -nn, c.darkened(0.06))
	for e: Vector3 in [bug + Vector3(-0.2, 0, 0), heck + Vector3(0.4, 0.3, 0), pkt.call(6, reihen, 1.0), pkt.call(6, reihen, -1.0), pkt.call(10, reihen, 1.0), pkt.call(10, reihen, -1.0)]:
		w.rohr("matt", [mast - Vector3(0, 0.25, 0), e], [0.03, 0.03], 3, SEIL, SEIL)
	var u0 := mast + Vector3(0, 0.05, 0)  # Wimpel
	w.platt("matt", PackedVector3Array([u0, u0 + Vector3(-1.5, -0.3, 0.25), u0 - Vector3(0, 0.55, 0)]), Vector3.BACK, streif)
	w.platt("matt", PackedVector3Array([u0, u0 + Vector3(-1.5, -0.3, 0.25), u0 - Vector3(0, 0.55, 0)]), Vector3.FORWARD, streif)
	w.lage = Transform3D.IDENTITY


## Hafenkran mit Tretrad
func _kran(t: Transform3D) -> void:
	f.lage = t
	_mauerwerk(Vector3(-2.2, -3.0, -1.5), Vector3(2.2, 0.0, 1.5), 0, 0.7, 0.3, 1.2)
	for s: float in [-1.0, 1.0]:
		f.balken("matt", Vector3(-1.6, 0.0, s * 1.1), Vector3(1.8, 7.6, s * 0.18), 0.32, 0.32, HOLZ)
		f.balken("matt", Vector3(1.5, 0.0, s * 1.1), Vector3(0.5, 5.2, s * 0.55), 0.24, 0.24, HOLZ.darkened(0.12))
	f.balken("matt", Vector3(0.4, 4.6, -0.7), Vector3(0.4, 4.6, 0.7), 0.24, 0.24, HOLZ.darkened(0.2))
	_rolle(Vector3(-0.35, 1.9, 1.45), 1.75, 0.6)
	f.rohr("matt", [Vector3(1.85, 7.5, 0), Vector3(1.95, 3.6, 0)], [0.04, 0.04], 5, SEIL, SEIL)
	f.rohr("matt", [Vector3(1.85, 7.5, 0), Vector3(-0.2, 2.2, 0.6)], [0.035, 0.035], 5, SEIL, SEIL)
	_holzkiste(Vector3(1.4, 2.5, -0.55), Vector3(2.5, 3.5, 0.55))
	f.lage = Transform3D.IDENTITY


## Leuchtturm auf seiner Klippe, drei Stockwerke, oben das Feuer
func _leuchtturm(o: Vector3) -> void:
	for q: Array in [[0, 0, 9, 4.2, 7], [-7, 3, 5, 2.6, 4], [7, -2, 5, 3.0, 5], [3, 6, 4, 1.8, 3.5]]:
		fern.lage = Transform3D(Basis(Vector3.UP, q[0] + 0.4), o + Vector3(q[0], -1.5, q[1]))
		fern.stein("matt", Vector3(-q[2], 0, -q[4]), Vector3(q[2], q[3] + 1.5, q[4]), Color("a8968a"), Color("c9b48c"), 0.2, 9, 0.2)
	fern.lage = Transform3D(Basis(Vector3.UP, 0.5), o + Vector3(0, 4.0, 0))
	fern.dreh("matt", [Vector2(5.4, -0.5), Vector2(5.4, 1.0), Vector2(4.6, 1.0), Vector2(3.9, 12.0), Vector2(4.5, 12.1), Vector2(4.5, 13.0), Vector2(0, 13.0)], 4, [KALK[0], KALK[1], KALK[2].lerp(KREIDE, 0.35), KALK[1], KALK[2], KALK[1]])
	fern.dreh("matt", [Vector2(2.7, 13.0), Vector2(2.35, 19.5), Vector2(2.9, 19.6), Vector2(2.9, 20.2), Vector2(0, 20.2)], 8, [KALK[1].lerp(KALK[2], 0.6), KALK[1], KALK[2], KALK[1]])
	fern.dreh("matt", [Vector2(1.5, 20.2), Vector2(1.4, 21.4), Vector2(0.0, 21.4)], 10, [KALK[2], KALK[1]])
	for k in 6:
		var v := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0)) * 1.35
		fern.rohr("matt", [v + Vector3(0, 21.3, 0), v + Vector3(0, 23.6, 0)], [0.16, 0.14], 6, KREIDE, KREIDE)
	fern.dreh("matt", [Vector2(1.9, 23.5), Vector2(1.9, 23.8), Vector2(0.55, 24.3), Vector2(0.5, 25.0), Vector2(0.0, 25.0)], 10, [KALK[2], KALK[1], KALK[2]])
	fern.dreh("glut", [Vector2(0.4, 21.4), Vector2(1.0, 22.1), Vector2(0.0, 23.5)], 7, [Color("ffcf52", 0.0), Color("ff8a1e", 0.0)])
	_lichthof(o + Vector3(0, 26.3, 0), 11.0, Color("ffb45a"), 0.75)
	fern.rohr("matt", [Vector3(0, 25.0, 0), Vector3(0, 26.2, 0), Vector3(0, 27.0, 0), Vector3(0, 27.5, 0)], [0.42, 0.34, 0.4, 0.05], 7, Color("b98a3c"), Color("d9ae5a"))  # Poseidon mit Dreizack
	fern.rohr("matt", [Vector3(0.65, 25.0, 0), Vector3(0.65, 28.6, 0)], [0.07, 0.07], 4, Color("b98a3c"), Color("d9ae5a"))
	for k in 14:  # Steinlagen
		var y := 1.0 + k * 0.79
		var r := lerpf(4.6, 3.9, (y - 1.0) / 11.0) + 0.05
		fern.dreh("matt", [Vector2(r - 0.05, y), Vector2(r, y + 0.03), Vector2(r, y + 0.1), Vector2(r - 0.06, y + 0.13)], 4, [KALK[0].lerp(KALK[1], 0.7)])
	for s in 4:  # dunkle Fenster
		fern.lage = Transform3D(Basis(Vector3.UP, 0.5 + PI * 0.25 + PI * 0.5 * s), o + Vector3(0, 4, 0))
		for y: float in [3.0, 7.0]:
			var z := lerpf(4.6, 3.9, (y - 1.0) / 11.0) * 0.7071 + 0.07
			fern.platt("matt", PackedVector3Array([Vector3(-0.45, y, z), Vector3(0.45, y, z), Vector3(0.45, y + 1.6, z - 0.06), Vector3(-0.45, y + 1.6, z - 0.06)]), Vector3.BACK, Color("2c3658"))
	fern.lage = Transform3D.IDENTITY


## Weicher Schein um ein fernes Licht. Eine einzige Fläche, die immer zur Kamera zeigt
func _lichthof(o: Vector3, r: float, c: Color, stark: float) -> void:
	var v := Gradient.new()
	v.offsets = PackedFloat32Array([0.0, 0.16, 0.45, 1.0])
	v.colors = PackedColorArray([Color(c, stark), Color(c, stark * 0.42), Color(c, stark * 0.1), Color(c, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = v
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	s.disable_fog = true
	s.albedo_texture = t
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(r, r) * 2.0
	m.mesh = q
	m.material_override = s
	m.position = o
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Land im Westen und Süden, sonst Meer
static func hoehe(x: float, w: float) -> float:
	var west := -x - 17.0
	var sued := w - 16.0
	var d := maxf(west, sued)
	var ufer := minf(smoothstep(-22.0, -17.0, w), smoothstep(23.0, 18.0, x))
	var berg := smoothstep(4.0, 90.0, d) * (24.0 + 5.0 * sin(x * 0.05) + 4.0 * cos(w * 0.06))
	return lerpf(-6.0, berg - 0.1, ufer) if d > -3.0 else -6.0


func _stadt() -> void:
	var toene := [KREIDE, Color("f3e3c0"), Color("eeb08c"), Color("a8c8d8"), Color("f6efe0")]
	var i := 0
	for r in 5:
		for k in 9:
			var w := lerpf(-12.0, 78.0, k / 8.0)
			var d := 30.0 + r * 11.0
			for seite in 2:
				var x := -d - f.z(-2, 2) if seite == 0 else -w + 6.0 + f.z(-3, 3)
				var z := w * 0.62 - 6.0 + f.z(-2, 2) if seite == 0 else d + f.z(-2, 2)
				if hoehe(x, z) < 0.0 or (seite == 0 and z > d) or (seite == 1 and -x > d) or x > 14.0:
					continue
				_haus_fern(Vector3(x, hoehe(x, z) - 1.2, z), (PI * 0.5 if seite == 0 else PI) + f.z(-0.2, 0.2), 5.0 + i % 3, 4.8, f.z(4.6, 6.6), toene[i % 5])
				i += 1
				if i % 3 == 0:
					_baum_spitz(fern, Vector3(x + 4.0, hoehe(x + 4.0, z + 1.0) - 0.2, z + 1.0), f.z(6, 9), true)
	# Tempel auf dem Hügel
	var o := Vector3(-98, hoehe(-98, 2) - 0.8, 2)
	fern.lage = Transform3D(Basis(Vector3.UP, PI * 0.5 - 0.2).scaled(Vector3.ONE * 0.8), o)
	fern.koerper("matt", Form._quader(Vector3(-9, 0, -13), Vector3(9, 1.6, 13)), 0.1, KALK[1], KALK[2])
	# Terrasse aus großen Steinen, die bis in den Hang reicht, davor die Freitreppe
	fern.koerper("matt", Form._quader(Vector3(-12, -15, -16), Vector3(12, 0.05, 17)), 0.15, KALK[0], KALK[2])
	for r in 5:
		for k in 8:
			var x0 := -12.0 + k * 3.0 + (1.0 if r % 2 else 0.0)
			fern.koerper("matt", Form._quader(Vector3(x0 + 0.06, -1.6 - r * 1.5, 16.8), Vector3(minf(x0 + 2.94, 12.0), -0.2 - r * 1.5, 17.2)), 0.08, KALK[0].lerp(KALK[1], fern.z(0.2, 0.9)), KALK[2])
	for k in 5:
		fern.koerper("matt", Form._quader(Vector3(-4, 0, 13.0 - 0.1), Vector3(4, 1.6 - k * 0.32, 13.6 + k * 0.6)), 0.04, KALK[1], KALK[2])
	for k in 22:
		fern.koerper("matt", Form._quader(Vector3(-4.5, -17, 16.9), Vector3(4.5, -0.02 - k * 0.45, 17.7 + k * 0.7)), 0.04, KALK[1], KALK[2])
	for s: float in [-1.0, 1.0]:
		fern.koerper("matt", Form._quader(Vector3(s * 5.2 - 0.7, -17, 16.9), Vector3(s * 5.2 + 0.7, 0.9, 19.5)), 0.1, KALK[1], KALK[2])
	for k in 6:
		for s: float in [-1.0, 1.0]:
			fern.rohr("matt", [Vector3(-7.5 + k * 3.0, 1.6, s * 11.5), Vector3(-7.5 + k * 3.0, 9.0, s * 11.5)], [0.75, 0.62], 8, KREIDE, KREIDE)
			fern.rohr("matt", [Vector3(s * 7.5, 1.6, -11.5 + k * 4.6), Vector3(s * 7.5, 9.0, -11.5 + k * 4.6)], [0.75, 0.62], 8, KREIDE, KREIDE)
	fern.koerper("matt", Form._quader(Vector3(-5, 1.6, -9), Vector3(5, 9, 9)), 0.05, KALK[1], KALK[1])
	fern.koerper("matt", Form._quader(Vector3(-9, 9.0, -13), Vector3(9, 10.2, 13)), 0.05, KALK[1], KALK[2])
	fern.lage = fern.lage * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	fern.dach(27, 19, 10.2, 3.6, DACH, DACH_TIEF, HOLZ, true)
	fern.lage = Transform3D.IDENTITY


func _gelaende() -> void:
	var s := 6.0
	var x := -174.0
	while x < 24.0:
		var w := -30.0
		while w < 150.0:
			if x < -17.0 or w > 11.0:
				var q := []
				for e: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var a: float = x + e[0] * s
					var b: float = w + e[1] * s
					q.append([Vector3(a, hoehe(a, b), b), Vector3(hoehe(a - 0.5, b) - hoehe(a + 0.5, b), 1.0, hoehe(a, b - 0.5) - hoehe(a, b + 0.5)).normalized()])
				if q.any(func(v: Array) -> bool: return v[0].y > -5.0):
					var c := Color("d8c69c")
					c.a = clampf(0.62 + 0.3 * sin(x * 0.21) * cos(w * 0.17), 0.0, 1.0)
					fern.tri("boden", q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], c, c, c)
					fern.tri("boden", q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], c, c, c)
			w += s
		x += s
	_meer(MEER)
