extends Neubild
## Kolosseum im Abendlicht: rostgoldener Sand, honigfarbener Stein, pompejanisches Rot, Dächer mit Grünspan.
## In der Mitte ein Podium mit Tempel, rundherum Mauer, Ränge mit Publikum, Arkaden und Sonnensegel.

const HONIG: Array[Color] = [Color("c98d52"), Color("e6b676"), Color("ffe2ac")]  # Podium, Türme, Treppen
const KALK: Array[Color] = [Color("d8bd94"), Color("f0dbb4"), Color("fff2d6")]  # Zierteile, Bögen, Pfeiler
const ROTPUTZ := Color("b23a2c")
const ROTPUTZ_UNTEN := Color("84282a")
const ROTTUCH := Color("cc3a30")
const CREME := Color("f8e4ac")
const GOLD := Color("dda032")
const SPAN := Color("4f9c8c")  # Kupferdach mit Grünspan
const SPAN_TIEF := Color("2f6a68")
const BOHLE := Color("a5683a")
const DUNKEL := Color("2c1c2a")
const ERDE := Color("dc9c58")
const ERDE_HELL := Color("efbd78")
const ERDE_TIEF := Color("b86c3e")
const RING := [Vector2(29.1, 10.6), Vector2(25.7, 15.25), Vector2(13.7, 17.7), Vector2(10.8, 17.8), Vector2(-10.8, 17.8), Vector2(-13.7, 17.7), Vector2(-25.7, 15.25), Vector2(-29.1, 10.6),
	Vector2(-29.1, -10.6), Vector2(-25.7, -15.25), Vector2(-13.7, -17.7), Vector2(-10.8, -17.8), Vector2(10.8, -17.8), Vector2(13.7, -17.7), Vector2(25.7, -15.25), Vector2(29.1, -10.6)]


var _klappen: Array[Vector3] = []


func _stimmung() -> Dictionary:
	return {"hoch": -47.0, "seite": -52.0, "sonne": "ffdca0", "kraft": 1.12, "schatten": "a893e2", "umlicht": 0.56, "nebel": "f0cfa0", "nebel_ab": 40.0, "nebel_bis": 260.0}


func _licht(s: Dictionary) -> void:
	super(s)
	var h := ShaderMaterial.new()
	h.shader = load("res://grafik/orte/kolosseum_himmel.gdshader")
	_umwelt.sky.sky_material = h


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = _b.lage
	_ton = HONIG
	var e := 0.002 + (i % 7) * 0.0013  # nie zwei Flächen genau aufeinander
	match art:
		"amauer":
			_arenamauer(a, b)
		"podium":
			if a.y > 1.0:
				_bruecke(a, b)
			else:
				_massiv(a, b)
		"stufe":
			_stufe(a, b, i)
		"bruestung":
			_ton = [HONIG[1], KALK[0], KALK[2]]
			_mauerwerk(a + Vector3(e, 0, e), b - Vector3(e, e, e), 0 if b.x - a.x > b.z - a.z else 2, 0.4, 0.17, 0.75, 0.035)
		"crate":
			_frachtkiste(a + Vector3(e, 0, e), b - Vector3(e, e, e))
		"palisade":
			_palisade(a, b)
		"loge":
			if a.y > 1.0:
				_logendach(a, b)
			else:
				_massiv(a, b - Vector3(0, 0.02, 0), false)
		"wand":
			if a.y > 2.6:
				_tempel(a, b)
			elif a.y > 1.0:  # Sturz über dem Eingang der Loge
				f.koerper("matt", Form._quader(a + Vector3(-0.12, 0.002, -0.03), b + Vector3(0.12, -0.012, 0.03)), 0.04, BOHLE.darkened(0.15), BOHLE, 0.05)
			elif b.x - a.x > 2.0:
				_logenwand(a, b)
			else:
				_mauerwerk(a + Vector3(0, 0, e), b - Vector3(0, e, e), 2, 0.45, 0.2 if b.y < 2.4 else 0.0, 0.8, 0.05)


## Massiver Block: vier gemauerte Seiten, oben große Platten
func _massiv(a: Vector3, b: Vector3, platten := true) -> void:
	var o := b.y - (0.17 if platten else 0.0)
	var d := 0.36
	_glatt("matt", a + Vector3(0.1, 0, 0.1), Vector3(b.x - 0.1, o - 0.03, b.z - 0.1), _ton[0].darkened(0.45), _ton[0].darkened(0.35))
	_mauerwerk(a, Vector3(b.x, o, a.z + d), 0, 0.46, 0.0, 0.92)
	_mauerwerk(Vector3(a.x, a.y, b.z - d), Vector3(b.x, o, b.z), 0, 0.46, 0.0, 0.92)
	_mauerwerk(Vector3(a.x, a.y, a.z + d), Vector3(a.x + d, o - 0.004, b.z - d), 2, 0.46, 0.0, 0.92)
	_mauerwerk(Vector3(b.x - d, a.y, a.z + d), Vector3(b.x, o - 0.004, b.z - d), 2, 0.46, 0.0, 0.92)
	if platten:
		_platten(a, b, o)


## Bodenplatten, am Rand stehen sie etwas vor
func _platten(a: Vector3, b: Vector3, unten: float) -> void:
	_glatt("matt", Vector3(a.x + 0.04, unten + 0.01, a.z + 0.04), Vector3(b.x - 0.04, b.y - 0.045, b.z - 0.04), KALK[0].darkened(0.4), KALK[0].darkened(0.4))
	var nx := maxi(1, roundi((b.x - a.x) / 1.15))
	var z := a.z
	while z < b.z - 0.02:
		var t := f.z(0.8, 1.2)
		if b.z - z - t < 0.6:
			t = b.z - z
		var schnitt := [a.x]
		for i in range(1, nx):
			schnitt.append(lerpf(a.x, b.x, (i + f.z(-0.2, 0.2)) / nx))
		schnitt.append(b.x)
		for i in nx:
			var p := Vector3(schnitt[i] + 0.006, unten, z + 0.006)
			var q := Vector3(schnitt[i + 1] - 0.006, b.y - f.z(0.0, 0.014), z + t - 0.006)
			if i == 0: p.x -= 0.045
			if i == nx - 1: q.x += 0.045
			if z == a.z: p.z -= 0.045
			if z + t >= b.z - 0.01: q.z += 0.045
			var ton := KALK[0].lerp(KALK[1], f.z(0.1, 0.9)).lerp(HONIG[0], f.z(0.0, 0.3))
			f.quader("matt", p, q, ton, ton.lightened(0.18), 0.008, 0.02)
		z += t


## Steinplatten auf dicken Balken, darunter führt ein Weg hindurch
func _bruecke(a: Vector3, b: Vector3) -> void:
	_decke(a, b)
	_platten(a + Vector3(0.05, 0, 0), b - Vector3(0.05, 0, 0), a.y + 0.13)
	_bohlen(a + Vector3(0, 0.05, 0.02), Vector3(b.x, a.y + 0.14, b.z - 0.02), 0, 0.34, BOHLE.darkened(0.1), true)
	var n := roundi((b.z - a.z) / 1.4)
	for k in n + 1:
		var z := lerpf(a.z + 0.13, b.z - 0.13, float(k) / n)
		_block(Vector3(a.x, a.y - 0.05, z - 0.12), Vector3(b.x, a.y + 0.09, z + 0.12), BOHLE.darkened(0.3), BOHLE, 0.03)


## Eine Stufe über die ganze Breite, an den Seiten sieht man die Lagen der Mauer
func _stufe(a: Vector3, b: Vector3, i: int) -> void:
	var e := (i % 8) * 0.0015
	var lagen := roundi(b.y / 0.3)
	for r in lagen - 1:
		for s in 2:
			var z0 := a.z if s == 0 else b.z - 0.4
			var ton := HONIG[0].lerp(HONIG[1], f.z(0.1, 0.6))
			f.quader("matt", Vector3(a.x + 0.004, r * 0.3 - (0.05 if r == 0 else 0.0), z0), Vector3(b.x - 0.004, (r + 1) * 0.3 - 0.006, z0 + 0.4), ton, HONIG[2], 0.012)
	var z := a.z - 0.04
	while z < b.z + 0.03:
		var l := f.z(0.9, 1.4)
		if b.z + 0.04 - z - l < 0.6:
			l = b.z + 0.04 - z
		var ton := KALK[0].lerp(KALK[1], f.z(0.2, 0.9))
		var vor := 0.025
		f.quader("matt", Vector3(a.x - (vor if a.x < 0.0 else 0.0), b.y - 0.3, z + 0.005), Vector3(b.x + (vor if a.x > 0.0 else 0.0), b.y - e, z + l - 0.005), ton, KALK[2], 0.008, 0.03)
		z += l


# --- Mauer der Arena ---

## Unten Quader, darüber rote Felder zwischen Pfeilern, oben ein Gesims. Man sieht nur die Seite zur Mitte.
func _arenamauer(a: Vector3, b: Vector3) -> void:
	var lang := 0 if b.x - a.x > b.z - a.z else 2
	var m := (a + b) * 0.5
	var n := Vector3.ZERO
	n[2 - lang] = 1.0
	if (_b.lage.basis * n).dot(_b.lage * m) > 0.0:
		n = -n
	var l := (b[lang] - a[lang]) * 0.5
	f.lage = _b.lage * Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), Vector3(m.x, 0, m.z) + n * 0.25)
	_glatt("putz", Vector3(-l, 0.7, -0.5), Vector3(l, 3.0, -0.035), ROTPUTZ_UNTEN, ROTPUTZ, 0.4, 2.6)
	_ton = HONIG
	_mauerwerk(Vector3(-l, 0, -0.3), Vector3(l, 0.86, 0.0), 0, 0.38, 0.14, 1.0, 0.035)
	var x := -l
	while x < l - 0.02:  # Gesims
		var w := f.z(1.1, 1.8)
		if l - x - w < 0.7:
			w = l - x
		var ton := KALK[0].lerp(KALK[1], f.z(0.3, 0.9))
		f.quader("matt", Vector3(x + 0.005, 2.9, -0.5), Vector3(x + w - 0.005, 3.2, 0.09), ton, KALK[2], 0.01, 0.035)
		f.quader("matt", Vector3(x + 0.005, 2.72, -0.3), Vector3(x + w - 0.005, 2.9, 0.035), ton.darkened(0.08), KALK[1], 0.01, 0.025)
		x += w
	var tor := 0.0
	if l > 10.0 and lang == 2:
		tor = 1.75
		_blendtor(0.0, 3.0, 2.62, true)
	elif l > 3.0 and l < 7.0:
		tor = 1.35
		_blendtor(0.0, 1.9, 2.4, false)
	if l < 2.0:
		return
	var zahl := maxi(2, roundi(l * 2.0 / 3.1))
	for k in zahl + 1:
		x = lerpf(-l + 0.3, l - 0.3, float(k) / zahl)
		if absf(x) < tor + 0.35:
			continue
		var y := 0.86
		while y < 2.7:  # Pfeiler
			var h := 0.46
			f.quader("matt", Vector3(x - 0.24 - f.z(0, 0.02), y, -0.1), Vector3(x + 0.24 + f.z(0, 0.02), minf(y + h, 2.72) - 0.006, 0.05), KALK[0].lerp(KALK[1], f.z(0.2, 0.9)), KALK[2], 0.012)
			y += h
		if k < zahl:
			var x1: float = lerpf(-l + 0.3, l - 0.3, float(k + 1) / zahl)
			if minf(absf(x), absf(x1)) > tor + 0.3 or x * x1 > 0.0:
				_goldrahmen(x + 0.42, x1 - 0.42, 1.08, 2.52)
				if k % 2 == 0:
					_schild(Vector3((x + x1) * 0.5, 1.82, -0.02), 0.44)


func _goldrahmen(x0: float, x1: float, y0: float, y1: float) -> void:
	for q: Array in [[x0, x1, y0, y0 + 0.05], [x0, x1, y1 - 0.05, y1], [x0, x0 + 0.05, y0 + 0.05, y1 - 0.05], [x1 - 0.05, x1, y0 + 0.05, y1 - 0.05]]:
		_glatt("matt", Vector3(q[0], q[2], -0.06), Vector3(q[1], q[3], -0.018), GOLD, GOLD)


## Runder Bronzeschild an einer Wand, +z zeigt nach außen
func _schild(o: Vector3, r: float) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), o)
	f.dreh("matt", [Vector2(r, 0.0), Vector2(r, 0.05), Vector2(r * 0.82, 0.065), Vector2(r * 0.8, 0.045), Vector2(r * 0.3, 0.08), Vector2(r * 0.26, 0.11), Vector2(0.0, 0.14)], 14, [GOLD.darkened(0.3), GOLD.lightened(0.15), GOLD.darkened(0.15), ROTTUCH, GOLD, GOLD.lightened(0.2)])
	f.lage = alt


## Geschlossenes Tor mit Steinbogen auf einer Wand, holz: Bohlen mit Eisenbändern, sonst Gitter vor dunkler Tiefe
func _blendtor(x: float, breit: float, hoch: float, holz: bool) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0))
	var l := [0.0, breit, 0.0, hoch, breit * 0.5, "tor"]
	var n := 14
	for i in n:
		var x0 := -breit * 0.5 * cos(PI * i / n)
		var x1 := -breit * 0.5 * cos(PI * (i + 1) / n)
		f.platt("matt", PackedVector3Array([Vector3(x0, 0.0, 0.042), Vector3(x1, 0.0, 0.042), Vector3(x1, _bogen(l, x1), 0.042), Vector3(x0, _bogen(l, x0), 0.042)]), Vector3.BACK, DUNKEL)
	_ton = KALK
	_steinbogen(l, 0.0, 0.12, 0.34)
	if holz:
		_bogentuer(l, 0.0, 0.08, roundi(breit / 0.34), BOHLE)
		for y: float in [0.5, 1.5]:
			var hb: float = breit * 0.48 if y < hoch - breit * 0.5 + 0.1 else breit * 0.4
			_block(Vector3(-hb, y - 0.06, 0.085), Vector3(hb, y + 0.06, 0.12), EISEN, EISEN.lightened(0.25), 0.012)
			var naegel := maxi(3, roundi(hb * 4.0))
			for k in naegel:
				var u := lerpf(-hb + 0.12, hb - 0.12, float(k) / (naegel - 1))
				_block(Vector3(u - 0.035, y - 0.035, 0.11), Vector3(u + 0.035, y + 0.035, 0.145), GOLD, GOLD.lightened(0.2), 0.012)
	else:
		var u := -breit * 0.5 + 0.14
		while u < breit * 0.5 - 0.06:
			f.rohr("matt", [Vector3(u, 0.0, 0.085), Vector3(u, _bogen(l, u) + 0.02, 0.085)], [0.028, 0.028], 6, EISEN, EISEN.lightened(0.15))
			u += 0.235
		for y: float in [0.4, 1.05, 1.7]:
			var hb: float = breit * 0.5 if y < hoch - breit * 0.5 else breit * 0.4
			_block(Vector3(-hb, y - 0.035, 0.07), Vector3(hb, y + 0.035, 0.125), EISEN.lightened(0.05), EISEN.lightened(0.25), 0.01)
	f.lage = alt


# --- Holz ---

func _frachtkiste(a: Vector3, b: Vector3) -> void:
	var c := Color("b97a42")
	_glatt("matt", a + Vector3.ONE * 0.05, b - Vector3.ONE * 0.05, c.darkened(0.45), c.darkened(0.3), a.y, b.y)
	for ax: int in [0, 2]:
		for s in 2:
			var p := a
			var q := b
			p[ax] = a[ax] + 0.01 if s == 0 else b[ax] - 0.06
			q[ax] = a[ax] + 0.06 if s == 0 else b[ax] - 0.01
			p[2 - ax] += 0.08
			q[2 - ax] -= 0.08
			_bohlen(p + Vector3(0, 0.02, 0), q - Vector3(0, 0.06, 0), 2 - ax, 0.3, c)
			var n := Vector3.ZERO  # Strebe quer über die Seite
			n[ax] = -1.0 if s == 0 else 1.0
			var aus: float = (a[ax] if s == 0 else b[ax]) - n[ax] * 0.012
			var u := p
			var v := q
			u[ax] = aus
			v[ax] = aus
			f.balken("matt", u + Vector3(0, 0.1, 0), v - Vector3(0, 0.16, 0), 0.13, 0.03, HOLZ, n)
	_bohlen(Vector3(a.x, b.y - 0.06, a.z), b, 0, 0.34, c.lightened(0.06))
	for x: float in [a.x, b.x - 0.13]:
		for z: float in [a.z, b.z - 0.13]:
			_block(Vector3(x - 0.012, a.y, z - 0.012), Vector3(x + 0.142, b.y - 0.062, z + 0.142), HOLZ.darkened(0.12), HOLZ, 0.02)


## Dicht an dicht stehende Stämme, oben angespitzt, mit Seil gebunden
func _palisade(a: Vector3, b: Vector3) -> void:
	var lang := 0 if b.x - a.x > b.z - a.z else 2
	var n := roundi((b[lang] - a[lang]) / 0.235)
	var m := (a + b) * 0.5
	var g := b
	var k0 := a
	k0[2 - lang] += 0.07
	g[2 - lang] -= 0.07
	g.y -= 0.24
	_glatt("matt", k0, g, HOLZ.darkened(0.5), HOLZ.darkened(0.35), 0.0, 1.8)
	for k in n:
		var p := m
		p[lang] = lerpf(a[lang], b[lang], (k + 0.5) / n)
		p.y = 0.0
		var c := Color("a06a40").darkened(f.z(0.0, 0.25))
		var r := (b[lang] - a[lang]) / n * 0.53
		var h := b.y - f.z(0.0, 0.05)
		f.rohr("matt", [p - Vector3(0, 0.05, 0), p + Vector3(0, h * 0.5, 0), p + Vector3(0, h - 0.2, 0)], [r * 1.02, r * 0.98, r * 0.95], 8, c.darkened(0.2), c)
		f.rohr("matt", [p + Vector3(0, h - 0.2, 0), p + Vector3(0, h, 0)], [r * 0.95, 0.015], 8, Color("e0ae70"), Color("f0c88c"))
	for y: float in [0.55, 1.35]:
		var p := a
		var q := b
		p[lang] -= 0.012
		q[lang] += 0.012
		p[2 - lang] -= 0.022
		q[2 - lang] += 0.022
		p.y = y - 0.055
		q.y = y + 0.055
		_block(p, q, Color("d9b878"), Color("f0d8a0"), 0.03)


# --- Logen an den Langseiten ---

func _logenwand(a: Vector3, b: Vector3) -> void:
	var s := signf(a.z)
	var m := (a + b) * 0.5
	var l := (b.x - a.x) * 0.5
	_glatt("putz", a + Vector3(0, 0.7, 0.035), b - Vector3(0, 0.01, 0.035), CREME.darkened(0.15), CREME, 0.0, 2.0)
	_mauerwerk(a, Vector3(b.x, 0.8, b.z), 0, 0.36, 0.13, 0.9, 0.03)
	for seite: float in [-1.0, 1.0]:  # außen zur Arena rot, innen hell
		f.lage = Transform3D(Basis(Vector3.UP, 0.0 if seite > 0.0 else PI), Vector3(m.x, 0, m.z + seite * 0.125))
		var aussen := seite != s
		if not aussen:
			continue
		_glatt("putz", Vector3(-l + 0.02, 0.8, -0.1), Vector3(l - 0.02, 2.5, -0.02), ROTPUTZ_UNTEN, ROTPUTZ, 0.4, 2.4)
		var zahl := 4
		for k in zahl + 1:
			var x := lerpf(-l + 0.24, l - 0.24, float(k) / zahl)
			for r in 4:
				f.quader("matt", Vector3(x - 0.22, 0.8 + r * 0.42, -0.08), Vector3(x + 0.22, 1.214 + r * 0.42, 0.045), KALK[0].lerp(KALK[1], f.z(0.2, 0.9)), KALK[2], 0.012)
			if k < zahl:
				var x1: float = lerpf(-l + 0.24, l - 0.24, float(k + 1) / zahl)
				_goldrahmen(x + 0.36, x1 - 0.36, 1.0, 2.3)
				if k % 2 == 1:
					_schild(Vector3((x + x1) * 0.5, 1.65, -0.02), 0.4)
	for x: float in [a.x, b.x]:  # Steine an den Enden
		for r in 6:
			var d := 0.36 if r % 2 else 0.24
			f.lage = Transform3D.IDENTITY
			f.quader("matt", Vector3(x if x == a.x else x - d, r * 0.42, a.z - 0.03), Vector3(x + d if x == a.x else x, minf(r * 0.42 + 0.414, 2.58), b.z + 0.03), KALK[0].lerp(KALK[1], f.z(0.2, 0.9)), KALK[2], 0.012)


## Terrasse über der Loge, vorn ein Gesims mit Balkenköpfen
func _logendach(a: Vector3, b: Vector3) -> void:
	_decke(a, b)
	_glatt("matt", Vector3(a.x + 0.05, a.y + 0.002, a.z + 0.05), Vector3(b.x - 0.05, a.y + 0.06, b.z - 0.05), BOHLE.darkened(0.2), BOHLE.darkened(0.2))
	_platten(a, b, a.y + 0.02)
	var s := signf(a.z)
	for k in 14:
		var x := lerpf(a.x + 0.4, b.x - 0.4, k / 13.0)
		if absf(x) > 0.5:
			f.balken("matt", Vector3(x, a.y - 0.07, s * 15.4), Vector3(x, a.y - 0.07, s * 12.9), 0.16, 0.14, BOHLE.darkened(0.2), Vector3.UP, 0.02)


# --- Tempel auf dem Podium ---

const FIRST := 5.9
const TRAUFE := 4.72

func _tempel(a: Vector3, b: Vector3) -> void:
	_glatt("putz", a + Vector3(0.08, 0, 0.08), Vector3(b.x - 0.08, TRAUFE, b.z - 0.08), CREME.darkened(0.12), CREME.lightened(0.15), 2.7, 4.4)
	for w: Array in [[Vector3(0, 0, 1), b.x, b.z], [Vector3(0, 0, -1), b.x, b.z], [Vector3(1, 0, 0), b.z, b.x], [Vector3(-1, 0, 0), b.z, b.x]]:
		var n: Vector3 = w[0]
		var l: float = w[1]
		f.lage = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), n * (float(w[2]) - 0.08) + Vector3(0, 2.7, 0))
		_block(Vector3(-l, 0, -0.1), Vector3(l, 0.3, 0.1), KALK[0], KALK[2], 0.03)
		_glatt("putz", Vector3(-l + 0.1, 0.3, -0.1), Vector3(l - 0.1, 0.78, 0.015), ROTPUTZ_UNTEN, ROTPUTZ, 0.3, 0.8)
		for u: float in ([-1.0, -0.36, 0.36, 1.0] if n.z != 0.0 else [-0.36, 0.36]):  # Säulen, an den Ecken eine für beide Seiten
			var alt := f.lage
			f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(u * (l - 0.17), 0, -0.09))
			f.dreh("matt", [Vector2(0.25, 0.3), Vector2(0.25, 0.38), Vector2(0.21, 0.44), Vector2(0.18, 1.6), Vector2(0.22, 1.66), Vector2(0.25, 1.74)], 12, [KALK[1], KALK[1], KALK[2], KALK[1], KALK[1]])
			_block(Vector3(-0.26, 1.74, -0.26), Vector3(0.26, 1.845, 0.26), KALK[1], KALK[2], 0.02)
			f.lage = alt
		_block(Vector3(-l - 0.02, 1.84, -0.1), Vector3(l + 0.02, 2.05, 0.13), KALK[1], KALK[2], 0.03)
		if n.x != 0.0:
			for s: float in [-1.0, 1.0]:  # Bronzetür
				_block(Vector3(minf(0.0, s * 0.6) + 0.01, 0.3, 0.0), Vector3(maxf(0.0, s * 0.6) - 0.01, 1.7, 0.05), SPAN_TIEF, SPAN, 0.02)
				for y: float in [0.5, 1.1]:
					_block(Vector3(s * 0.3 - 0.19, y, 0.03), Vector3(s * 0.3 + 0.19, y + 0.42, 0.075), SPAN, SPAN.lightened(0.2), 0.03)
		else:
			_schild(Vector3(0, 1.2, 0.0), 0.42)
	f.lage = Transform3D.IDENTITY
	_giebeldach(b.x + 0.28, b.z + 0.28)


## Satteldach, First entlang z, passend zur Kugelform „first“
func _giebeldach(hx: float, hz: float) -> void:
	_glatt("matt", Vector3(-hx + 0.05, TRAUFE, -hz + 0.05), Vector3(hx - 0.05, TRAUFE + 0.08, hz - 0.05), KALK[1], KALK[1])
	var hoch := FIRST - TRAUFE - 0.1
	for s: float in [-1.0, 1.0]:
		var u := Vector3(s * hx, TRAUFE + 0.08, 0)
		var auf := Vector3(-s * hx, hoch - 0.08, 0)
		var lang := auf.length()
		auf /= lang
		var n := Vector3(-auf.y * -s, absf(auf.x), 0).normalized()
		f.platt("matt", PackedVector3Array([u + Vector3(0, 0, -hz), u + Vector3(0, 0, hz), Vector3(0, TRAUFE + hoch, hz), Vector3(0, TRAUFE + hoch, -hz)]), n, SPAN_TIEF)
		var reihen := 5
		for r in reihen:
			var teile := 6 + r % 2
			for k in teile:
				var z0 := lerpf(-hz, hz, clampf((k - 0.5 * (r % 2)) / 6.0, 0.0, 1.0)) + 0.005
				var z1 := lerpf(-hz, hz, clampf((k + 1 - 0.5 * (r % 2)) / 6.0, 0.0, 1.0)) - 0.005
				var v0 := lang * r / reihen - (0.05 if r == 0 else 0.0)
				var v1 := minf(lang * (r + 1.15) / reihen, lang)
				var p := [u + auf * v0 + Vector3(0, 0, z0), u + auf * v0 + Vector3(0, 0, z1), u + auf * v1 + Vector3(0, 0, z1), u + auf * v1 + Vector3(0, 0, z0)]
				var o := [p[0] + n * 0.11, p[1] + n * 0.11, p[2] + n * 0.03, p[3] + n * 0.03]
				p = p.map(func(x: Vector3) -> Vector3: return x - n * 0.03)
				var fl := [PackedVector3Array(p), PackedVector3Array(o)]
				for m in 4:
					fl.append(PackedVector3Array([p[m], p[(m + 1) % 4], o[(m + 1) % 4], o[m]]))
				var c := SPAN.lerp(SPAN_TIEF, f.z(0.0, 0.4)).lerp(GOLD, 0.25 if f.wuerfel.randf() < 0.15 else 0.0)
				f.koerper("matt", fl, 0.025, c, c.lightened(0.12), 0.0)
		for z: float in [-hz, hz]:  # Giebel
			var nz := Vector3(0, 0, signf(z))
			var z2 := z - nz.z * 0.3
			f.tri("putz", Vector3(s * (hx - 0.1), TRAUFE + 0.08, z2), Vector3(0, TRAUFE + 0.08, z2), Vector3(0, TRAUFE + hoch, z2), nz, nz, nz, ROTPUTZ_UNTEN, ROTPUTZ, ROTPUTZ)
			f.balken("matt", u + Vector3(0, 0.05, z - nz.z * 0.14), Vector3(0, TRAUFE + hoch + 0.03, z - nz.z * 0.14), 0.3, 0.17, KALK[1], n, 0.03)
	f.balken("matt", Vector3(0, FIRST - 0.06, -hz - 0.02), Vector3(0, FIRST - 0.06, hz + 0.02), 0.3, 0.16, SPAN.darkened(0.1), Vector3.UP, 0.05)
	for s: float in [-1.0, 1.0]:
		f.lage = Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(0, TRAUFE + 0.46, s * (hz - 0.3)))
		_schild(Vector3.ZERO, 0.27)
	f.lage = Transform3D.IDENTITY


# --- Ränge ---

## Der Umriss der Arena, um d nach außen geschoben
func _ring(d: float) -> Array:
	var r := []
	var n := RING.size()
	for i in n:
		var a: Vector2 = RING[i]
		var u: Vector2 = (a - RING[(i + n - 1) % n]).normalized()
		var v: Vector2 = (RING[(i + 1) % n] - a).normalized()
		var nu := Vector2(u.y, -u.x)
		var nv := Vector2(v.y, -v.x)
		var m := (nu + nv).normalized()
		r.append(a + m * d / m.dot(nu))
	return r


## [Kante, Nummer, Teile] für alle Stücke rundherum, je etwa weit Meter lang
func _stuecke(weit: float) -> Array:
	var r := []
	var aussen := _ring(8.0)
	for i in RING.size():
		var n := maxi(1, roundi((aussen[i] as Vector2).distance_to(aussen[(i + 1) % RING.size()]) / weit))
		for k in n:
			r.append([i, k, n])
	return r


static func _auf(ring: Array, i: int, t: float, y: float) -> Vector3:
	var p: Vector2 = (ring[i] as Vector2).lerp(ring[(i + 1) % ring.size()], t)
	return Vector3(p.x, y, p.y)


func _raenge() -> void:
	var st := _stuecke(2.2)
	var reihen := []  # [Abstand vorn, hinten, Höhe vorn unten, oben, Sitzreihe]
	reihen.append([0.45, 1.7, 2.9, 3.16, false])
	for i in 7:
		reihen.append([1.7 + 0.85 * i, 1.7 + 0.85 * (i + 1), 3.16 + 0.5 * i, 3.66 + 0.5 * i, true])
	reihen.append([7.65, 8.8, 6.6, 6.68, false])
	for i in 5:
		reihen.append([8.8 + 0.85 * i, 8.8 + 0.85 * (i + 1), 8.75 + 0.55 * i, 9.3 + 0.55 * i, true])
	for q: Array in reihen:
		var vorn := _ring(q[0])
		var hinten := _ring(q[1])
		var kante := _ring(float(q[0]) + 0.05)
		for s: Array in st:
			var t0: float = float(s[1]) / s[2]
			var t1: float = float(s[1] + 1) / s[2]
			var a := _auf(vorn, s[0], t0, 0)
			var b := _auf(vorn, s[0], t1, 0)
			var n := Vector3(-(b - a).z, 0, (b - a).x).normalized()
			if n.dot(a) > 0.0:
				n = -n
			var c := HONIG[1].lerp(KALK[1], f.z(0.2, 0.9)).darkened(f.z(0.0, 0.1))
			var u := Vector3.UP
			fern.platt("matt", PackedVector3Array([a + u * q[2], b + u * q[2], b + u * (q[3] - 0.05), a + u * (q[3] - 0.05)]), n, c.darkened(0.16))
			var ka := _auf(kante, s[0], t0, q[3])
			var kb := _auf(kante, s[0], t1, q[3])
			fern.platt("matt", PackedVector3Array([a + u * (q[3] - 0.05), b + u * (q[3] - 0.05), kb, ka]), (n + u).normalized(), KALK[2])
			fern.platt("matt", PackedVector3Array([ka, kb, _auf(hinten, s[0], t1, q[3]), _auf(hinten, s[0], t0, q[3])]), u, c)
			if not q[4]:
				continue
			if _ist_gang(s):  # halbe Stufe dazwischen, hier sitzt niemand
				var h: float = (q[2] + q[3]) * 0.5
				var va := _auf(_ring(float(q[0]) - 0.4), s[0], lerpf(t0, t1, 0.25), 0)
				var vb := _auf(_ring(float(q[0]) - 0.4), s[0], lerpf(t0, t1, 0.75), 0)
				var ha := a.lerp(b, 0.25)
				var hb := a.lerp(b, 0.75)
				fern.platt("matt", PackedVector3Array([va + u * (h - 0.28), vb + u * (h - 0.28), vb + u * h, va + u * h]), n, KALK[1])
				fern.platt("matt", PackedVector3Array([va + u * h, vb + u * h, hb + u * h, ha + u * h]), u, KALK[2])
				continue
			for k in 3:
				if f.wuerfel.randf() < 0.6:
					var t := lerpf(t0, t1, (k + 0.5 + f.z(-0.18, 0.18)) / 3.0)
					var o := _auf(vorn, s[0], t, q[3]).lerp(_auf(hinten, s[0], t, q[3]), 0.35)
					_zuschauer(Transform3D(Basis(u.cross(n), u, n) * Basis(u, f.z(-0.3, 0.3)), o))


func _ist_gang(s: Array) -> bool:
	return s[2] >= 4 and s[1] % 5 == 2


const GEWAND := [Color("e8d6b0"), Color("d9b98a"), Color("c07a52"), Color("9a5a4a"), Color("8a9a80"), Color("b8a0a0"), Color("e0c078"), Color("6f8f94")]

func _zuschauer(t: Transform3D) -> void:
	var c: Color = GEWAND[wuerfel(GEWAND.size())]
	c = c.darkened(f.z(0.0, 0.2))
	var haut := Color("d09a6c").darkened(f.z(0.0, 0.35))
	fern.lage = t
	var h := f.z(0.58, 0.7)
	_klotz(Vector3(-0.23, 0.0, -0.05), Vector3(0.23, 0.26, 0.36), c.darkened(0.12), 1.0)
	_klotz(Vector3(-0.23, 0.0, -0.22), Vector3(0.23, h, 0.12), c, 0.78)
	_klotz(Vector3(-0.11, h, -0.16), Vector3(0.11, h + 0.25, 0.08), haut, 0.9)
	_klotz(Vector3(-0.12, h + 0.16, -0.19), Vector3(0.12, h + 0.29, 0.05), haut.darkened(0.6), 0.9)
	fern.lage = Transform3D.IDENTITY


## Einfacher Klotz im Umland, nach oben schmaler
func _klotz(a: Vector3, b: Vector3, c: Color, schmal: float) -> void:
	var m := (a + b) * 0.5
	var fl := Form._quader(a, b)
	for i in fl.size():
		var q: PackedVector3Array = fl[i]
		if q[0].y == a.y and q[1].y == a.y and q[2].y == a.y:
			continue
		var n := Vector3.ZERO
		n[i / 2] = 1.0 if i % 2 else -1.0
		for k in 4:
			if q[k].y == b.y:
				q[k] = Vector3(m.x + (q[k].x - m.x) * schmal, q[k].y, m.z + (q[k].z - m.z) * schmal)
		fern.platt("matt", q, n, c)


## Rote Wand zwischen den Rängen mit dunklen Bogentüren, ganz oben die Arkaden
func _oben() -> void:
	var wand := _ring(8.8)
	for s: Array in _stuecke(2.2):
		var a := _auf(wand, s[0], float(s[1]) / s[2], 6.68)
		var b := _auf(wand, s[0], float(s[1] + 1) / s[2], 6.68)
		var n := Vector3(-(b - a).z, 0, (b - a).x).normalized()
		if n.dot(a) > 0.0:
			n = -n
		var u := Vector3.UP
		var h := a.distance_to(b) * 0.5
		fern.lage = Transform3D(Basis(u.cross(n), u, n), (a + b) * 0.5)
		for q: Array in [[0.0, 0.5, KALK[0], KALK[0]], [0.5, 2.1, ROTPUTZ_UNTEN, ROTPUTZ]]:
			fern.tri("putz", Vector3(-h, q[0], 0), Vector3(h, q[0], 0), Vector3(h, q[1], 0), Vector3.BACK, Vector3.BACK, Vector3.BACK, q[2], q[2], q[3])
			fern.tri("putz", Vector3(-h, q[0], 0), Vector3(h, q[1], 0), Vector3(-h, q[1], 0), Vector3.BACK, Vector3.BACK, Vector3.BACK, q[2], q[3], q[3])
		_klotz(Vector3(-h - 0.05, 1.85, -0.1), Vector3(h + 0.05, 2.1, 0.12), KALK[1], 1.0)
		_klotz(Vector3(-h - 0.12, 0.0, -0.1), Vector3(-h + 0.12, 1.85, 0.07), KALK[1], 1.0)
		if _ist_gang(s):
			for k in 8:
				var x0 := -0.6 * cos(PI * k / 8.0)
				var x1 := -0.6 * cos(PI * (k + 1) / 8.0)
				fern.platt("matt", PackedVector3Array([Vector3(x0, 0, 0.03), Vector3(x1, 0, 0.03), Vector3(x1, 1.1 + 0.6 * sin(PI * (k + 1) / 8.0), 0.03), Vector3(x0, 1.1 + 0.6 * sin(PI * k / 8.0), 0.03)]), Vector3.BACK, DUNKEL)
	fern.lage = Transform3D.IDENTITY
	var innen := _ring(13.05)
	for s: Array in _stuecke(3.5):
		var a := _auf(innen, s[0], float(s[1]) / s[2], 11.5)
		var b := _auf(innen, s[0], float(s[1] + 1) / s[2], 11.5)
		_arkade(a, b)


func _arkade(a: Vector3, b: Vector3) -> void:
	var u := Vector3.UP
	var n := Vector3(-(b - a).z, 0, (b - a).x).normalized()
	if n.dot(a) > 0.0:
		n = -n
	var h := a.distance_to(b) * 0.5
	var w := maxf(h - 0.42, 0.4)
	fern.lage = Transform3D(Basis(u.cross(n), u, n), (a + b) * 0.5)
	var c := HONIG[1].lerp(KALK[1], f.z(0.2, 0.7))
	var y0 := 2.6
	for x: float in [-1.0, 1.0]:  # halbe Pfeiler links und rechts
		_klotz(Vector3(minf(x * w, x * (h + 0.3)), 0, -0.9), Vector3(maxf(x * w, x * (h + 0.3)), y0, 0), c, 1.0)
		_klotz(Vector3(minf(x * (w - 0.08), x * (h + 0.3)), y0 - 0.22, -0.95), Vector3(maxf(x * (w - 0.08), x * (h + 0.3)), y0, 0.08), KALK[2], 1.0)
	for k in 10:
		var x0 := -w * cos(PI * k / 10.0)
		var x1 := -w * cos(PI * (k + 1) / 10.0)
		var b0 := y0 + w * sin(PI * k / 10.0)
		var b1 := y0 + w * sin(PI * (k + 1) / 10.0)
		fern.platt("matt", PackedVector3Array([Vector3(x0, b0, 0), Vector3(x1, b1, 0), Vector3(x1, 4.75, 0), Vector3(x0, 4.75, 0)]), Vector3.BACK, c)
		var r := 1.0 + 0.3 / w  # heller Bogen
		fern.platt("matt", PackedVector3Array([Vector3(x0, b0, 0.05), Vector3(x1, b1, 0.05), Vector3(x1 * r, y0 + (b1 - y0) * r, 0.05), Vector3(x0 * r, y0 + (b0 - y0) * r, 0.05)]), Vector3.BACK, KALK[2].darkened(0.08 * (k % 2)))
		fern.platt("matt", PackedVector3Array([Vector3(x0, b0, 0.05), Vector3(x1, b1, 0.05), Vector3(x1, b1, -0.9), Vector3(x0, b0, -0.9)]), Vector3(-(x0 + x1), 2.0 * y0 - b0 - b1, 0).normalized(), c.darkened(0.12))
	for x: float in [-1.0, 1.0]:
		fern.platt("matt", PackedVector3Array([Vector3(x * w, y0, 0), Vector3(x * (h + 0.02), y0, 0), Vector3(x * (h + 0.02), 4.75, 0), Vector3(x * w, 4.75, 0)]), Vector3.BACK, c)
	_klotz(Vector3(-h - 0.1, 4.75, -1.0), Vector3(h + 0.1, 5.1, 0.2), KALK[1], 1.0)
	_klotz(Vector3(-h - 0.05, 5.1, -0.9), Vector3(h + 0.05, 5.7, 0.05), c, 1.0)
	_klotz(Vector3(-h - 0.1, 5.7, -1.0), Vector3(h + 0.1, 5.95, 0.22), KALK[2], 1.0)
	fern.lage = Transform3D.IDENTITY


## Sonnensegel über den Rängen: Bahnen in Rot und Creme, an Masten und Seilen
func _segel() -> void:
	var tiefen := [13.0, 11.0, 9.0, 7.0, 5.0]
	var ringe := tiefen.map(func(d: float) -> Array: return _ring(d))
	var nr := 0
	for s: Array in _stuecke(3.5):
		var t0: float = (float(s[1]) + 0.03) / s[2]
		var t1: float = (float(s[1]) + 0.97) / s[2]
		var tm: float = (t0 + t1) * 0.5
		var rot: bool = nr % 2 == 0
		nr += 1
		var c := ROTTUCH if rot else CREME
		var y := [17.35, 16.5, 15.95, 15.65, 15.6]
		for k in 4:
			for h in 2:
				var ta: float = t0 if h == 0 else tm
				var tb: float = tm if h == 0 else t1
				var ya := 0.0 if h == 0 else -0.28
				var yb := -0.28 if h == 0 else 0.0
				var p := PackedVector3Array([_auf(ringe[k], s[0], ta, y[k] + ya), _auf(ringe[k], s[0], tb, y[k] + yb), _auf(ringe[k + 1], s[0], tb, y[k + 1] + yb), _auf(ringe[k + 1], s[0], ta, y[k + 1] + ya)])
				var n := (p[1] - p[0]).cross(p[3] - p[0]).normalized()
				if n.y < 0.0:
					n = -n
				f.platt("matt", p, n, c)
				for i in 4:
					p[i] -= Vector3(0, 0.03, 0)
				f.platt("matt", p, -n, c.lightened(0.22) if rot else c.lightened(0.3))
				if k == 3:  # Zackensaum
					var a := p[3]
					var b := p[2]
					var m := (a + b) * 0.5 - Vector3(0, 0.55, 0)
					var nn := Vector3((a + b).x, 0, (a + b).z).normalized()
					f.tri("matt", a, b, m, -nn, -nn, -nn, c.lightened(0.1), c.lightened(0.1), GOLD)
					f.tri("matt", a + nn * 0.02, b + nn * 0.02, m + nn * 0.02, nn, nn, nn, c, c, GOLD)
		var mast := _auf(ringe[0], s[0], float(s[1]) / s[2], 0)
		var ende := _auf(ringe[4], s[0], float(s[1]) / s[2], 15.62)
		f.rohr("matt", [mast + Vector3(0, 16.3, 0), mast + Vector3(0, 19.0, 0)], [0.11, 0.08], 6, HOLZ, HOLZ.lightened(0.1))
		f.rohr("matt", [mast + Vector3(0, 18.8, 0), ende], [0.03, 0.03], 4, Color("c8a878"), Color("c8a878"))


# --- Schmuck ---

## Lorbeergirlande auf einer Wand zwischen zwei Punkten
func _girlande(a: Vector3, b: Vector3, tief: float) -> void:
	var n := maxi(6, roundi(a.distance_to(b) * 15.0))
	for i in n:
		var t := (i + 0.5) / n
		var o := a.lerp(b, t) - Vector3(0, tief * 4.0 * t * (1.0 - t), 0)
		var dick := 0.6 + 0.6 * sin(PI * t)
		for k in 4:
			var d := Vector3(f.z(-1, 1), f.z(-0.9, 0.5), f.z(0.2, 0.7)).normalized()
			f.blatt_klein("blatt", o + Vector3(0, f.z(-0.03, 0.03), 0.01), d, Vector3.BACK, f.z(0.1, 0.17) * dick, 0.08, Color("3f7434"), Color("a3bf4c"))
	_schleife(a)
	_schleife(b)


func _schleife(o: Vector3) -> void:
	_block(o + Vector3(-0.05, -0.05, 0.0), o + Vector3(0.05, 0.05, 0.05), GOLD, GOLD.lightened(0.2), 0.015)
	for s: float in [-1.0, 1.0]:
		f.platt("matt", PackedVector3Array([o + Vector3(0, 0, 0.03), o + Vector3(s * 0.09, -0.34, 0.035), o + Vector3(s * 0.01, -0.3, 0.035)]), Vector3.BACK, ROTTUCH)


func _fahne(o: Vector3, n: Vector3, breit := 1.0, lang := 2.0) -> void:
	f.lage = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), o)
	f.balken("matt", Vector3(-breit * 0.6, 0, 0.07), Vector3(breit * 0.6, 0, 0.07), 0.055, 0.055, GOLD)
	for k in 6:
		var x0 := (-0.5 + k / 6.0) * breit
		var x1 := x0 + breit / 6.0
		var t0 := 0.055 + 0.025 * sin(k * 2.1)
		var t1 := 0.055 + 0.025 * sin((k + 1) * 2.1)
		var u0 := -lang - 0.25 * (1.0 - absf(x0 / breit) * 2.0)
		var u1 := -lang - 0.25 * (1.0 - absf(x1 / breit) * 2.0)
		f.platt("matt", PackedVector3Array([Vector3(x0, u0, t0), Vector3(x1, u1, t1), Vector3(x1, 0, t1), Vector3(x0, 0, t0)]), Vector3(t0 - t1, 0, breit / 6.0).normalized(), ROTTUCH.darkened(0.1 * (k % 2)))
	_glatt("matt", Vector3(-breit * 0.51, -lang + 0.12, 0.08), Vector3(breit * 0.51, -lang + 0.26, 0.095), GOLD, GOLD)
	f.lage = Transform3D.IDENTITY


## Feuerschale auf der Mauer
func _feuerschale(o: Vector3) -> void:
	f.lage = Transform3D(Basis.IDENTITY, o)
	f.dreh("matt", [Vector2(0.24, 0), Vector2(0.24, 0.1), Vector2(0.09, 0.18), Vector2(0.09, 0.42), Vector2(0.42, 0.66), Vector2(0.46, 0.8), Vector2(0.36, 0.8), Vector2(0.02, 0.66)], 12, [GOLD.darkened(0.35), GOLD.darkened(0.2), GOLD.darkened(0.25), GOLD.darkened(0.1), GOLD.lightened(0.15), GOLD.lightened(0.2), Color("6a2e1c")])
	_flamme(Vector3(0, 0.72, 0), 0.42)
	f.lage = Transform3D.IDENTITY


## Bodenklappe der Aufzüge, flach im Sand
func _klappe(o: Vector3, dreh: float) -> void:
	_klappen.append(o)
	f.lage = Transform3D(Basis(Vector3.UP, dreh), o)
	for q: Array in [[-1.0, 1.0, -0.78, -0.62], [-1.0, 1.0, 0.62, 0.78], [-1.0, -0.84, -0.62, 0.62], [0.84, 1.0, -0.62, 0.62]]:
		f.quader("matt", Vector3(q[0], -0.06, q[2]), Vector3(q[1], 0.018, q[3]), KALK[0], KALK[1], 0.004, 0.012)
	_bohlen(Vector3(-0.83, -0.05, -0.61), Vector3(0.83, 0.01, 0.61), 2, 0.27, BOHLE.darkened(0.12))
	for z: float in [-0.35, 0.35]:
		_block(Vector3(-0.8, 0.0, z - 0.045), Vector3(0.8, 0.022, z + 0.045), EISEN, EISEN.lightened(0.2), 0.006)
	f.lage = Transform3D.IDENTITY


func _umgebung() -> void:
	f.lage = Transform3D.IDENTITY
	_raenge()
	_oben()
	_segel()
	_ton = KALK
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			f.lage = Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(0, 0, s * 5.6))
			_blendtor(t * 3.2, 1.5, 2.12, false)
			f.lage = Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 6.2, 0, 0))
			_blendtor(t * 4.05, 1.4, 2.12, false)
			f.lage = Transform3D(Basis(Vector3.UP, 0.0 if t > 0.0 else PI), Vector3(s * 10.45, 0, t * 2.4))
			_blendtor(0.0, 1.5, 2.12, true)
		f.lage = Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(0, 0, s * 5.625))
		for k in 6:  # Girlanden an der Brüstung, in der Mitte ein Schild
			var x := -5.7 + k * 1.95
			_girlande(Vector3(x, 3.42, 0), Vector3(x + 1.65, 3.42, 0), 0.24)
		f.lage = Transform3D.IDENTITY
		for x: float in [-7.0, 7.0]:
			_fahne(Vector3(x, 9.4, s * 26.4), Vector3(0, 0, -s), 1.4, 2.4)
		for x: float in [-14.5, 14.5]:
			_feuerschale(Vector3(x, 3.2, s * 18.05))
		for z: float in [-3.0, 3.0]:
			_feuerschale(Vector3(s * 29.8, 3.2, z))
		for q: Array in [[19.0, 1.0, 0.1], [13.8, -6.6, 0.5], [13.2, 7.4, -0.3], [23.0, 12.0, 0.8], [0.0, 8.6, 0.0], [23.5, -8.0, 1.2]]:
			if q[1] != 1.0:
				_klappe(Vector3(q[0] * s, 0, q[1] * s), q[2])
	_steine()
	_ranken()
	_saum(["amauer", "podium", "wand", "stufe", "palisade", "crate"], [Color("9a8436"), Color("ecd070"), Color("8a9a44")], null, 0.7)


## Halb verwehte Platten und Kiesel im Sand, so flach, dass niemand daran hängen bleibt
func _steine() -> void:
	for i in 260:
		var o := Vector3(f.z(-28.5, 28.5), 0, f.z(-17, 17))
		var am_rand := maxf(absf(o.x) / 29.0, absf(o.z) / 17.8) > 0.72
		if not _frei_um(o, 0.5) or _klappen.any(func(k: Vector3) -> bool: return k.distance_to(o) < 1.6):
			continue
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), o)
		if i % 4 == 0:
			var g := f.z(0.28, 0.55)
			f.stein("matt", Vector3(-g, -0.06, -g * 0.75), Vector3(g, f.z(0.012, 0.03), g * 0.75), ERDE_HELL.lerp(KALK[0], f.z(0.2, 0.7)), KALK[1].lerp(ERDE_HELL, 0.4), 0.01, 5, 0.02)
		elif am_rand:
			for k in 3:
				var g := f.z(0.03, 0.075)
				var p := Vector3(f.z(-0.4, 0.4), 0, f.z(-0.4, 0.4))
				f.quader("matt", p - Vector3(g, g * 0.5, g), p + Vector3(g, g * 0.8, g), ERDE_TIEF.lerp(KALK[0], f.z(0.2, 0.8)), KALK[1], g * 0.5, 0.015)
	f.lage = Transform3D.IDENTITY


## Efeu und Kapern hängen hier und da über die Mauer
func _ranken() -> void:
	for i in karte.fest:
		if karte.arten[i] != "amauer":
			continue
		var g := karte.kern_bis[i] - karte.kern_von[i]
		if g.x < 6.0 or g.x > 13.0:
			continue
		var m := (karte.kern_von[i] + karte.kern_bis[i]) * 0.5
		var t := _ort(m, karte.winkel[i])
		t.origin.y = 0.0
		if t.basis.z.dot(t.origin) > 0.0:
			t = t * Transform3D(Basis(Vector3.UP, PI))
		f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.29))
		var x := -g.x * 0.5 + 1.1
		_ranke([Vector3(x - 0.5, 3.2, 0), Vector3(x + 0.2, 3.1, 0), Vector3(x + 1.2, 3.2, 0)], 0.24, EFEU, 9.0, false)
		_ranke([Vector3(x, 3.1, 0), Vector3(x + 0.1, 2.1, 0), Vector3(x - 0.1, 1.2, 0)], 0.24, EFEU, 9.0, false)
	f.lage = Transform3D.IDENTITY


func _waechst(o: Vector3) -> bool:
	return _frei_um(o, 0.0) and not (absf(o.x) < 1.9 and absf(o.z) > 11.0)


## Innerhalb der Arena, und kein Kasten steht näher als r
func _frei_um(o: Vector3, r: float) -> bool:
	for i in karte.fest:
		if karte.kern_von[i].y > 1.0 or karte.arten[i] == "luft":
			continue
		var m := (karte.kern_von[i] + karte.kern_bis[i]) * 0.5
		var q := _ort(m, karte.winkel[i]).affine_inverse() * Vector3(o.x, m.y, o.z)
		var h := (karte.kern_bis[i] - karte.kern_von[i]) * 0.5
		if absf(q.x) < h.x + r and absf(q.z) < h.z + r:
			return false
	return Geometry2D.is_point_in_polygon(Vector2(o.x, o.z), PackedVector2Array(RING))


## Sand in weichen Farbflächen: hell in der Mitte der Wege, dunkler und röter an den Mauern
func _gelaende() -> void:
	var r := FastNoiseLite.new()
	r.seed = 5
	r.frequency = 0.07
	var dunkel := []
	for i in karte.fest:
		if karte.arten[i] != "luft" and karte.kern_von[i].y < 0.2:
			dunkel.append(i)
	var farbe := func(p: Vector3) -> Color:
		var g := r.get_noise_2d(p.x, p.z) + 0.4 * r.get_noise_2d(p.x * 3.3, p.z * 3.3)
		var c := ERDE.lerp(ERDE_HELL, smoothstep(-0.1, 0.5, g)).lerp(ERDE_TIEF, smoothstep(0.05, 0.55, -g) * 0.75)
		# geharkte Bögen rund um das Podium
		var w := Vector2(p.x * 0.62, p.z).length()
		c = c.lerp(ERDE_HELL, 0.32 * smoothstep(0.1, 0.9, sin(w * 2.6 + g * 1.2))).lerp(ERDE_TIEF, 0.22 * smoothstep(0.3, 0.95, -sin(w * 2.6 + g * 1.2)))
		var nah := 9.0
		for i: int in dunkel:
			if p.x > karte.von[i].x - 1.5 and p.x < karte.bis[i].x + 1.5 and p.z > karte.von[i].z - 1.5 and p.z < karte.bis[i].z + 1.5:
				var q := karte._innen(i, p.x, p.z).abs() - Vector2(karte.kern_bis[i].x - karte.kern_von[i].x, karte.kern_bis[i].z - karte.kern_von[i].z) * 0.5
				nah = minf(nah, q.max(Vector2.ZERO).length())
		c = c.lerp(ERDE_TIEF.darkened(0.12), 0.6 * smoothstep(1.3, 0.0, nah))
		c.a = 0.0
		return c
	var s := 0.5
	var punkte := {}
	var hol := func(x: int, z: int) -> Color:
		var k := Vector2i(x, z)
		if not punkte.has(k):
			punkte[k] = farbe.call(Vector3(x * s, 0, z * s))
		return punkte[k]
	var u := Vector3.UP
	for x in range(-60, 60):
		for z in range(-37, 37):
			var q := [Vector3(x, 0, z) * s, Vector3(x + 1, 0, z) * s, Vector3(x + 1, 0, z + 1) * s, Vector3(x, 0, z + 1) * s]
			var c := [hol.call(x, z), hol.call(x + 1, z), hol.call(x + 1, z + 1), hol.call(x, z + 1)]
			f.tri("boden", q[0], q[1], q[2], u, u, u, c[0], c[1], c[2])
			f.tri("boden", q[0], q[2], q[3], u, u, u, c[0], c[2], c[3])
