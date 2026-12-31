extends Neubild
## Kolosseum im Abendlicht: rostgoldener Sand, honigfarbener Stein, pompejanisches Rot, Dächer mit Grünspan.
## In der Mitte ein Podium mit dem Koloss, rundherum eine hohe Mauer, steile Ränge und die Außenwand mit Bögen und Statuen.

const HONIG: Array[Color] = [Color("c98d52"), Color("e6b676"), Color("ffe2ac")]  # Podium, Türme, Treppen
const KALK: Array[Color] = [Color("d8bd94"), Color("f0dbb4"), Color("fff2d6")]  # Zierteile, Bögen, Pfeiler
const ROTPUTZ := Color("b23a2c")
const ROTPUTZ_UNTEN := Color("84282a")
const ROTTUCH := Color("cc3a30")
const GOLD := Color("dda032")
const BRONZE := Color("a8692f")
const SPAN := Color("5a9484")  # Grünspan
const PFLASTER := 0.62
const MAUER := 6.0  # Oberkante der Arenamauer, passt zu daten/karten.json
const BOHLE := Color("a5683a")
const DUNKEL := Color("2c1c2a")
const STAUB: Array[Color] = [Color("bf9668"), Color("e8cea2"), Color("f8e6c0")]  # Fuge und Schatten, Arenasand, frisch verweht
const SANDTIEF := -0.022  # der Sand liegt ganz eben, was darauf liegt, hat klare Kanten
const RING := [Vector2(29.1, 10.6), Vector2(25.7, 15.25), Vector2(13.7, 17.7), Vector2(10.8, 17.8), Vector2(-10.8, 17.8), Vector2(-13.7, 17.7), Vector2(-25.7, 15.25), Vector2(-29.1, 10.6),
	Vector2(-29.1, -10.6), Vector2(-25.7, -15.25), Vector2(-13.7, -17.7), Vector2(-10.8, -17.8), Vector2(10.8, -17.8), Vector2(13.7, -17.7), Vector2(25.7, -15.25), Vector2(29.1, -10.6)]


var _klappen: Array[Vector3] = []
var _rausch := FastNoiseLite.new()
var _verweht := {}  # Felder von 0,3 m, auf denen schon eine Harkspur oder Verwehung liegt
var _belegt := {}  # Felder von PFLASTER Metern, auf denen eine Platte liegt


func _stimmung() -> Dictionary:
	return {"hoch": -47.0, "seite": -52.0, "sonne": "a9bcff", "kraft": 0.55, "schatten": "7078cc", "umlicht": 0.56, "nebel": "333a72", "nebel_ab": 40.0, "nebel_bis": 260.0,
		"himmel": {"oben": "121a42", "mitte": "28346e", "rand": "5a5590", "bedeckt": 0.25, "wolke_tief": "28305c", "wolke_hell": "6470a8", "sterne": 1.0, "scheibe": 0.05, "scheibenfarbe": "fff2d8"}}


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = _b.lage
	_ton = HONIG
	_eckstein = 0.14
	var e := 0.002 + (i % 7) * 0.0013  # nie zwei Flächen genau aufeinander
	match art:
		"amauer":
			_arenamauer(a, b, e + 0.015 * (i / 2 % 2))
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
				_koloss(a, b)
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
			var q := Vector3(schnitt[i + 1] - 0.006, b.y - f.z(0.0, 0.022), z + t - 0.006)
			var am_rand := i == 0 or i == nx - 1 or z == a.z or z + t >= b.z - 0.01
			if i == 0: p.x -= 0.045
			if i == nx - 1: q.x += 0.045
			if z == a.z: p.z -= 0.045
			if z + t >= b.z - 0.01: q.z += 0.045
			var ton := KALK[0].lerp(KALK[1], f.z(0.0, 0.8)).lerp(HONIG[0], f.z(0.0, 0.45)).darkened(f.z(0.0, 0.1))
			if am_rand:  # am Rand dicke, angeschlagene Blöcke, jeder dritte quer gebrochen
				var laengs := 0 if q.x - p.x > q.z - p.z else 2
				var m := lerpf(p[laengs], q[laengs], f.z(0.35, 0.65))
				var teile := 2 if wuerfel(3) == 0 and q[laengs] - p[laengs] > 0.7 else 1
				for k in teile:
					var u := p
					var v := q
					if k == 1:
						u[laengs] = m + 0.012
						v.y -= f.z(0.006, 0.02)
					elif teile == 2:
						v[laengs] = m
					f.stein("matt", u, v, ton, ton.lightened(0.16), 0.006, 2, 0.022)
				continue
			var alt := f.lage
			f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(0, b.y - 0.022, 0))
			var ecken := PackedVector2Array([Vector2(p.x, p.z), Vector2(q.x, p.z), Vector2(q.x, q.z), Vector2(p.x, q.z)])
			for k in 4:
				ecken[k] += (Vector2(p.x + q.x, p.z + q.z) * 0.5 - ecken[k]).sign() * Vector2(f.z(0.002, 0.018), f.z(0.002, 0.018))
			if f.wuerfel.randf() < 0.3:
				_scholle(ecken, f.z(0.0, 0.012), ton)
			else:  # gesprungen
				var n := wuerfel(2)
				var u := ecken[n].lerp(ecken[n + 1], f.z(0.25, 0.75))
				var v := ecken[n + 2].lerp(ecken[(n + 3) % 4], f.z(0.25, 0.75))
				var h := f.z(0.0, 0.012)
				_scholle(PackedVector2Array([ecken[n], u, v, ecken[(n + 3) % 4]]), h, ton)
				var rest := PackedVector2Array([u, ecken[n + 1], ecken[n + 2], v])
				if f.wuerfel.randf() < 0.5:  # zweiter Riss
					var w := u.lerp(v, f.z(0.35, 0.65))
					var x := ecken[n + 1].lerp(ecken[n + 2], f.z(0.3, 0.7))
					_scholle(PackedVector2Array([u, ecken[n + 1], x, w]), h - f.z(0.004, 0.014), ton.darkened(0.05))
					_scholle(PackedVector2Array([w, x, ecken[n + 2], v]), h - f.z(0.0, 0.01), ton.darkened(0.02))
				else:
					_scholle(rest, h - f.z(0.004, 0.014), ton.darkened(0.04))
			f.lage = alt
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

## Hohe Mauer aus großen Quadern mit Strebepfeilern, Toren und Gesims. Man sieht nur die Seite zur Mitte.
func _arenamauer(a: Vector3, b: Vector3, e: float) -> void:
	var lang := 0 if b.x - a.x > b.z - a.z else 2
	var m := (a + b) * 0.5
	var n := Vector3.ZERO
	n[2 - lang] = 1.0
	if (_b.lage.basis * n).dot(_b.lage * m) > 0.0:
		n = -n
	var l := (b[lang] - a[lang]) * 0.5
	f.lage = _b.lage * Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), Vector3(m.x, e, m.z) + n * (0.25 + e))  # Nachbarn überlappen sich an den Ecken
	_glatt("matt", Vector3(-l, 0, -0.5), Vector3(l, MAUER - 0.1, -0.06), HONIG[0].darkened(0.5), HONIG[0].darkened(0.4))
	_ton = [HONIG[0].darkened(0.12), HONIG[0].lerp(HONIG[1], 0.4), HONIG[1]]
	_mauerwerk(Vector3(-l, 0, -0.3), Vector3(l, 1.3, 0.035), 0, 0.64, 0.0, 1.9, 0.0)
	_ton = HONIG
	_mauerwerk(Vector3(-l, 1.3, -0.3), Vector3(l, 4.95, 0.0), 0, 0.61, 0.0, 1.55, 0.0)
	for q: Array in [[4.95, 5.2, 0.05, 1.5], [5.2, 5.75, 0.0, 1.1], [5.75, MAUER, 0.1, 1.7]]:  # Gesims, Brüstung, Deckplatten
		var x := -l
		while x < l - 0.02:
			var w: float = float(q[3]) * f.z(0.8, 1.2)
			if l - x - w < 0.7:
				w = l - x
			f.quader("matt", Vector3(x + 0.005, q[0], -0.5), Vector3(x + w - 0.005, float(q[1]) - 0.006, q[2]), KALK[0].lerp(KALK[1], f.z(0.0, 0.9)), KALK[2], 0.012, 0.035)
			x += w
	var tor := 0.0
	if l > 10.0 and lang == 2:
		tor = 2.6
		_blendtor(0.0, 3.4, 4.3, false)
		for s: float in [-1.0, 1.0]:
			_strebe(s * 2.55, 0.42)
	elif l > 3.0 and l < 7.0:
		tor = 1.7
		_blendtor(0.0, 2.3, 3.5, false)
	if l < 2.0:
		return
	var zahl := maxi(2, roundi(l * 2.0 / 4.6))
	for k in zahl + 1:
		var x := lerpf(-l + 0.35, l - 0.35, float(k) / zahl)
		if absf(x) > tor + 0.5:
			_strebe(x, 0.3)


## Flacher Pfeiler aus großen Quadern
func _strebe(x: float, halb: float) -> void:
	var y := 0.0
	while y < 4.9:
		var h := minf(0.62, 4.95 - y)
		var w := halb + (0.1 if y < 0.6 else f.z(0.0, 0.03))
		f.quader("matt", Vector3(x - w, y, -0.12), Vector3(x + w, y + h - 0.008, 0.085), KALK[0].lerp(HONIG[1], f.z(0.0, 0.8)), KALK[2], 0.014, 0.03)
		y += 0.62


func _goldrahmen(x0: float, x1: float, y0: float, y1: float, vor := -0.018) -> void:
	for q: Array in [[x0, x1, y0, y0 + 0.05], [x0, x1, y1 - 0.05, y1], [x0, x0 + 0.05, y0 + 0.05, y1 - 0.05], [x1 - 0.05, x1, y0 + 0.05, y1 - 0.05]]:
		_glatt("matt", Vector3(q[0], q[2], -0.06), Vector3(q[1], q[3], vor), GOLD, GOLD)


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
		f.platt("matt", PackedVector3Array([Vector3(x0, 0.0, 0.056), Vector3(x1, 0.0, 0.056), Vector3(x1, _bogen(l, x1), 0.056), Vector3(x0, _bogen(l, x0), 0.056)]), Vector3.BACK, DUNKEL)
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
		var dick := 0.028 if breit < 2.0 else 0.042
		while u < breit * 0.5 - 0.06:
			f.rohr("matt", [Vector3(u, 0.0, 0.085), Vector3(u, _bogen(l, u) + 0.02, 0.085)], [dick, dick], 6, EISEN, EISEN.lightened(0.15))
			u += 0.235 if breit < 2.0 else 0.3
		for i in roundi((hoch - 0.6) / 0.65):
			var y := 0.4 + i * 0.65
			var hb := breit * 0.5
			if y > hoch - breit * 0.5:
				hb = sqrt(maxf(0.0, hb * hb - pow(y + 0.04 - hoch + hb, 2.0)))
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


## Reihe aus einzelnen runden Stämmen, oben mit der Axt angespitzt, mit Seilen verzurrt
func _palisade(a: Vector3, b: Vector3) -> void:
	var lang := 0 if b.x - a.x > b.z - a.z else 2
	var weit := b[lang] - a[lang]
	var dick: Array[float] = []
	var summe := 0.0
	while summe < weit - 0.1:
		dick.append(f.z(0.098, 0.128))
		summe += dick[-1] * 1.78
	var m := (a + b) * 0.5
	m.y = 0.0
	var kern_a := Vector3(-0.035, 0, -0.035) + m
	var kern_b := Vector3(0.035, b.y - 0.52, 0.035) + m
	kern_a[lang] = a[lang] + 0.13
	kern_b[lang] = b[lang] - 0.13
	_glatt("matt", kern_a, kern_b, HOLZ.darkened(0.5), HOLZ.darkened(0.45), 0.0, 1.8)  # nur gegen Durchblicke
	var orte: Array[Vector3] = []
	var x := a[lang]
	for i in dick.size():
		dick[i] *= weit / summe
		var o := m
		x += dick[i] * 0.89
		o[lang] = x
		x += dick[i] * 0.89
		o[2 - lang] += f.z(-0.008, 0.008)
		orte.append(o)
		_stamm(o, minf(dick[i], 0.13), b.y - f.z(0.0, 0.15))
	for y: float in [0.5, 1.28]:
		for k in 3:
			_seil(orte, dick, lang, y + k * 0.043)


## Stamm mit kantiger Rinde und heller, in Flächen gehauener Spitze
func _stamm(o: Vector3, r: float, h: float) -> void:
	const N := 12
	var rinde := Color("99643c").lerp(Color("bd8656"), f.z(0.0, 1.0)).darkened(f.z(0.0, 0.14))
	var holz := Color("e9bd80").lerp(Color("f6d8a2"), f.z(0.0, 1.0))
	var dreh := f.z(0.0, TAU)
	var ringe := []
	for y: float in [-0.08, h * f.z(0.25, 0.4), h * f.z(0.55, 0.68), h - 0.3]:
		var ring := PackedVector3Array()
		for k in N:
			var w := dreh + TAU * k / N
			var q := r * (f.z(0.97, 1.03) if k % 2 else f.z(0.89, 0.95))
			ring.append(o + Vector3(cos(w) * q, y + (f.z(-0.035, 0.035) if y > h * 0.8 else 0.0), sin(w) * q))
		ringe.append(ring)
	for i in 3:
		for k in N:
			var l := (k + 1) % N
			var w := dreh + TAU * (k + 0.5) / N
			var c := rinde.darkened(f.z(0.0, 0.05) + (0.12 if k % 4 == 0 else 0.0))
			f.platt("matt", PackedVector3Array([ringe[i][k], ringe[i][l], ringe[i + 1][l], ringe[i + 1][k]]), Vector3(cos(w), 0, sin(w)), c)
	# Schmaler heller Rand, wo die Rinde aufhört, dann die gehauenen Flächen
	var spitze := o + Vector3(f.z(-0.012, 0.012), h, f.z(-0.012, 0.012))
	var rand := PackedVector3Array()
	for p: Vector3 in ringe[3]:
		rand.append(Vector3(lerpf(p.x, o.x, 0.1), p.y + 0.008, lerpf(p.z, o.z, 0.1)))
	for k in N:
		var l := (k + 1) % N
		f.platt("matt", PackedVector3Array([ringe[3][k], ringe[3][l], rand[l], rand[k]]), Vector3.UP, rinde.lerp(holz, 0.45))
	for k in range(0, N, 2):  # sechs Hiebe
		var ton := holz.darkened(f.z(0.0, 0.1))
		for i in 2:
			var p := rand[(k + i) % N]
			var q := rand[(k + i + 1) % N]
			var n := (rand[(k + 2) % N] - rand[k]).cross(spitze - rand[k]).normalized()
			if n.y < 0.0:
				n = -n
			f.tri("matt", p, q, spitze, n, n, n, ton, ton, ton.lightened(0.1))
	if wuerfel(3) == 0:  # abgesägter Ast
		var w := f.z(0.0, TAU)
		var aus := Vector3(cos(w), 0.25, sin(w)).normalized()
		var p := o + Vector3(cos(w) * r * 0.8, f.z(0.75, 1.15), sin(w) * r * 0.8)
		f.rohr("matt", [p, p + aus * 0.055], [0.034, 0.028], 6, rinde, rinde)
		f.rohr("matt", [p + aus * 0.05, p + aus * 0.058], [0.024, 0.004], 6, holz, holz)


## Ein Seil rund um die ganze Reihe. Es liegt an jedem Stamm an und zieht sich dazwischen ein.
func _seil(orte: Array[Vector3], dick: Array[float], lang: int, y: float) -> void:
	var weg := PackedVector3Array()
	var n := orte.size()
	for s: float in [1.0, -1.0]:
		for i in n:
			var j := i if s > 0.0 else n - 1 - i
			var von := -55.0
			var bis := 55.0
			if i == 0:
				von = -90.0
			if i == n - 1:
				bis = 60.0
			for w: float in [von, 0.0, bis]:
				var p := orte[j]
				var r := minf(dick[j], 0.13) + 0.012
				p[lang] += sin(deg_to_rad(w)) * r * s
				p[2 - lang] += cos(deg_to_rad(w)) * r * s
				p.y = y + sin(j * 1.7 + y * 9.0) * 0.006
				weg.append(p)
	weg.append(weg[0])
	var glatt := []
	for p in weg:
		if glatt.is_empty() or p.distance_to(glatt[-1]) > 0.02:
			glatt.append(p)
	var radien := []
	for i in glatt.size():
		radien.append(0.021)
	var c := Color("cfa66c").darkened(f.z(0.0, 0.14))
	f.rohr("matt", glatt, radien, 6, c, c)


# --- Logen an den Langseiten ---

func _logenwand(a: Vector3, b: Vector3) -> void:
	var s := signf(a.z)
	var m := (a + b) * 0.5
	var l := (b.x - a.x) * 0.5
	_ton = HONIG
	_mauerwerk(a, b - Vector3(0, 0.02, 0), 0, 0.43, 0.0, 0.95, 0.0)
	f.lage = Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(m.x, 0, m.z - s * 0.125))
	var hin := -signf(m.x) * -s  # zur Mitte der Loge
	var x0 := minf(hin * (l - 0.62), hin * (l - 2.75))
	_glatt("putz", Vector3(x0, 0.86, -0.1), Vector3(x0 + 2.13, 2.36, 0.022), ROTPUTZ_UNTEN, ROTPUTZ, 0.4, 2.4)
	_goldrahmen(x0 + 0.12, x0 + 2.01, 0.985, 2.268, 0.05)
	_schild(Vector3(x0 + 1.065, 1.61, 0.015), 0.42)
	for x: float in [a.x, b.x]:  # Steine an den Enden
		for r in 6:
			var d := 0.36 if r % 2 else 0.24
			f.lage = Transform3D.IDENTITY
			f.quader("matt", Vector3(x - 0.02 if x == a.x else x - d, r * 0.42, a.z - 0.05), Vector3(x + d if x == a.x else x + 0.02, minf(r * 0.42 + 0.414, 2.58), b.z + 0.05), KALK[0].lerp(KALK[1], f.z(0.2, 0.9)), KALK[2], 0.012)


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


# --- Der Koloss auf dem Podium ---

func _koloss(a: Vector3, b: Vector3) -> void:
	var rand := func(y0: float, y1: float, ein: float, weit: float) -> void:  # eine Lage großer Blöcke rundherum
		_glatt("matt", Vector3(a.x + ein + 0.08, y0 + 0.004, a.z + ein + 0.08), Vector3(b.x - ein - 0.08, y1 - 0.03, b.z - ein - 0.08), KALK[0].darkened(0.4), KALK[0].darkened(0.4))
		for z: float in [a.z + ein, b.z - ein - 0.7]:
			var x := a.x + ein
			while x < b.x - ein - 0.02:
				var w := weit * f.z(0.75, 1.25)
				if b.x - ein - x - w < 0.6:
					w = b.x - ein - x
				f.stein("matt", Vector3(x + 0.004, y0, z), Vector3(x + w - 0.004, y1 - 0.006, z + 0.7), KALK[0].lerp(HONIG[1], f.z(0, 0.8)), KALK[2], 0.012, 2, 0.045)
				x += w
		for x: float in [a.x + ein, b.x - ein - 0.7]:
			for k in 3:
				var z0 := lerpf(a.z + ein + 0.7, b.z - ein - 0.7, k / 3.0)
				var z1 := lerpf(a.z + ein + 0.7, b.z - ein - 0.7, (k + 1) / 3.0)
				f.stein("matt", Vector3(x, y0, z0 + 0.004), Vector3(x + 0.7, y1 - 0.006, z1 - 0.004), KALK[0].lerp(HONIG[1], f.z(0, 0.8)), KALK[2], 0.012, 2, 0.045)
	rand.call(2.7, 3.16, 0.0, 1.6)
	rand.call(3.16, 3.7, 0.14, 1.3)
	rand.call(3.7, 4.22, 0.17, 1.5)
	rand.call(4.22, 4.7, 0.14, 1.2)
	rand.call(4.7, 5.2, 0.0, 1.7)
	_platten(a + Vector3(0.75, 0, 0.75), Vector3(b.x - 0.75, 5.2, b.z - 0.75), 5.0)
	for s: float in [-1.0, 1.0]:
		f.lage = Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(0, 0, s * 2.52))
		for k in 2:
			_girlande(Vector3(-2.5 + k * 2.65, 4.5, 0.03), Vector3(-0.15 + k * 2.65, 4.5, 0.03), 0.5)
		f.lage = Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 2.87, 0, 0))
		_block(Vector3(-1.1, 3.5, -0.1), Vector3(1.1, 4.42, 0.05), BRONZE.darkened(0.25), BRONZE, 0.03)
		for y in 3:  # Inschrift
			_block(Vector3(-0.85, 4.14 - y * 0.24, 0.03), Vector3(0.85 - 0.3 * y, 4.22 - y * 0.24, 0.07), GOLD, GOLD.lightened(0.2), 0.01)
	_riese()
	f.lage = Transform3D.IDENTITY


## Bronzener Gladiator, gut acht Meter mit Schwert. Maße passen zu den Kästen „brunnenfigur“ in daten/karten.json
func _riese() -> void:
	f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 5.21, 0))
	var teil := func(m: Vector3, g: Vector3, c: Color, kipp := Vector3.ZERO, fase := 0.07) -> void:
		var alt := f.lage
		f.lage = alt * Transform3D(Basis.from_euler(kipp), m)
		f.koerper("matt", Form._quader(-g * 0.5, g * 0.5), fase, c.lerp(SPAN, f.z(0.0, 0.22)), c.lightened(0.22), 0.04)
		f.lage = alt
	var haut := BRONZE.lightened(0.06)
	for s: float in [-1.0, 1.0]:
		var vor := 0.22 * s
		teil.call(Vector3(s * 0.52, 0.17, vor + 0.12), Vector3(0.56, 0.32, 1.05), BRONZE.darkened(0.15))
		teil.call(Vector3(s * 0.52, 0.9, vor), Vector3(0.52, 1.25, 0.56), GOLD.darkened(0.12))  # Beinschienen
		teil.call(Vector3(s * 0.5, 1.56, vor + 0.05), Vector3(0.6, 0.34, 0.64), GOLD)
		teil.call(Vector3(s * 0.45, 2.1, vor * 0.5), Vector3(0.62, 1.0, 0.68), haut)
	for k in 7:  # Lederstreifen
		for z: float in [-1.0, 1.0]:
			teil.call(Vector3(-0.78 + k * 0.26, 2.72, z * 0.42), Vector3(0.23, 0.92, 0.12), BRONZE.darkened(0.3 if k % 2 else 0.15), Vector3(-z * 0.12, 0, 0), 0.03)
	teil.call(Vector3(0, 2.75, 0), Vector3(1.6, 0.8, 0.8), BRONZE.darkened(0.4))
	teil.call(Vector3(0, 3.2, 0), Vector3(1.72, 0.26, 0.98), GOLD)
	teil.call(Vector3(0, 3.62, 0), Vector3(1.42, 0.72, 0.8), haut)
	teil.call(Vector3(0, 4.4, 0.02), Vector3(1.86, 1.02, 1.0), haut)
	for s: float in [-1.0, 1.0]:
		teil.call(Vector3(s * 0.44, 4.5, 0.5), Vector3(0.8, 0.62, 0.16), haut.lightened(0.05))
	teil.call(Vector3(0.0, 4.32, 0.0), Vector3(0.3, 2.3, 1.14), BRONZE.darkened(0.35), Vector3(0, 0, 0.72), 0.03)  # Schultergurt
	teil.call(Vector3(0, 5.05, 0), Vector3(0.5, 0.36, 0.5), haut)
	teil.call(Vector3(0, 5.5, 0.02), Vector3(0.78, 0.82, 0.84), GOLD.darkened(0.08))  # Helm
	teil.call(Vector3(0, 5.44, 0.42), Vector3(0.56, 0.12, 0.1), DUNKEL, Vector3.ZERO, 0.01)
	teil.call(Vector3(0, 5.2, 0.42), Vector3(0.1, 0.36, 0.1), DUNKEL, Vector3.ZERO, 0.01)
	teil.call(Vector3(0, 5.7, 0.06), Vector3(1.06, 0.1, 1.2), GOLD, Vector3.ZERO, 0.03)
	teil.call(Vector3(0, 6.12, -0.06), Vector3(0.2, 0.5, 1.15), ROTTUCH.darkened(0.2))
	# rechter Arm hebt das Schwert
	teil.call(Vector3(-1.14, 4.75, 0), Vector3(0.66, 0.6, 0.76), GOLD.darkened(0.1), Vector3(0, 0, -0.3))
	teil.call(Vector3(-1.42, 5.2, 0), Vector3(0.46, 1.0, 0.5), haut, Vector3(0, 0, 0.35))
	teil.call(Vector3(-1.5, 6.0, 0), Vector3(0.42, 0.95, 0.46), GOLD.darkened(0.15), Vector3(0, 0, -0.12))
	teil.call(Vector3(-1.44, 6.6, 0), Vector3(0.46, 0.36, 0.48), haut)
	teil.call(Vector3(-1.44, 6.86, 0), Vector3(0.3, 0.14, 0.86), GOLD, Vector3.ZERO, 0.03)
	teil.call(Vector3(-1.44, 7.75, 0), Vector3(0.12, 1.7, 0.36), KALK[1].lerp(SPAN, 0.35), Vector3.ZERO, 0.04)
	teil.call(Vector3(-1.44, 8.66, 0), Vector3(0.1, 0.26, 0.26), KALK[1].lerp(SPAN, 0.35), Vector3(PI * 0.25, 0, 0), 0.03)
	# linker Arm mit rundem Schild
	teil.call(Vector3(1.14, 4.65, 0), Vector3(0.66, 0.6, 0.76), GOLD.darkened(0.1), Vector3(0, 0, 0.3))
	teil.call(Vector3(1.26, 4.0, 0.05), Vector3(0.46, 1.0, 0.5), haut, Vector3(0, 0, 0.12))
	teil.call(Vector3(1.28, 3.4, 0.4), Vector3(0.42, 0.42, 1.0), haut)
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(1.55, 3.45, 0.35))
	_schild(Vector3.ZERO, 1.15)
	var rund := PackedVector3Array()
	for k in 14:
		rund.append(Vector3(cos(TAU * k / 14.0) * 1.15, sin(TAU * k / 14.0) * 1.15, 0.0))
	f.platt("matt", rund, Vector3.FORWARD, BRONZE.darkened(0.3))
	f.lage = alt


# --- Ränge ---

const OBEN := 15.2  # hier beginnt der obere Rang
const WAND := 20.7  # hier beginnt die Außenwand
const KRONE := WAND + 5.6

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


## [Kante, Nummer, Teile] für alle Stücke rundherum, je etwa weit Meter lang, gemessen im Abstand d
func _stuecke(weit: float, d := 8.0) -> Array:
	var r := []
	var aussen := _ring(d)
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
	reihen.append([0.45, 1.5, MAUER - 0.3, MAUER - 0.05, false])
	for i in 9:
		reihen.append([1.5 + 0.75 * i, 1.5 + 0.75 * (i + 1), 5.95 + 0.62 * i, 6.57 + 0.62 * i, true])
	reihen.append([8.25, 9.3, 11.53, 11.62, false])
	for i in 8:
		reihen.append([9.3 + 0.75 * i, 9.3 + 0.75 * (i + 1), OBEN + 0.68 * i, OBEN + 0.68 * (i + 1), true])
	reihen.append([15.3, 16.2, OBEN + 5.44, OBEN + 5.5, false])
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
					_zuschauer(Transform3D(Basis(u.cross(n), u, n) * Basis(u, f.z(-0.3, 0.3)), o), k)


func _ist_gang(s: Array) -> bool:
	return s[2] >= 4 and s[1] % 5 == 2


const GEWAND := [Color("e8d6b0"), Color("d9b98a"), Color("c07a52"), Color("9a5a4a"), Color("8a9a80"), Color("b8a0a0"), Color("e0c078"), Color("6f8f94")]

## platz: Nachbarn sind nie genau gleich groß, sonst flimmern überlappende Köpfe und Knie
func _zuschauer(t: Transform3D, platz: int) -> void:
	var c: Color = GEWAND[wuerfel(GEWAND.size())]
	c = c.darkened(f.z(0.0, 0.2))
	var haut := Color("d09a6c").darkened(f.z(0.0, 0.35))
	fern.lage = t
	var h := 0.58 + 0.045 * platz + f.z(0.0, 0.035)
	_klotz(Vector3(-0.23, 0.0, -0.05), Vector3(0.23, 0.236 + 0.024 * platz + f.z(0.0, 0.016), 0.36), c.darkened(0.12), 1.0)
	_klotz(Vector3(-0.23, 0.0, -0.22), Vector3(0.23, h, 0.12), c, 0.78)
	_klotz(Vector3(-0.11, h, -0.16), Vector3(0.11, h + 0.25, 0.08), haut, 0.9)
	_klotz(Vector3(-0.12, h + 0.16, -0.19), Vector3(0.12, h + 0.29, 0.05), haut.darkened(0.6), 0.9)
	fern.lage = Transform3D.IDENTITY


## Klotz, den man von unten sieht
func _vorsprung(a: Vector3, b: Vector3, c: Color) -> void:
	_klotz(a, b, c, 1.0)
	fern.platt("matt", PackedVector3Array([a, Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z)]), Vector3.DOWN, c.darkened(0.2))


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


## Wand zwischen den Rängen mit Nischen, darüber die Außenwand mit einem hohen Bogengeschoss
func _oben() -> void:
	var nr := 0
	for q: Array in [[9.3, 11.62, OBEN - 11.62, 3.4, 0], [16.2, WAND, 5.6, 4.6, 1]]:
		var ring := _ring(q[0])
		for s: Array in _stuecke(q[3], q[0]):
			nr += 1
			_joch(_auf(ring, s[0], float(s[1]) / s[2], q[1]), _auf(ring, s[0], float(s[1] + 1) / s[2], q[1]), q[2], q[4], nr)
	var ring := _ring(16.2)
	for s: Array in _stuecke(4.6, 16.2):
		_krone(_auf(ring, s[0], float(s[1]) / s[2], KRONE), _auf(ring, s[0], float(s[1] + 1) / s[2], KRONE))


## +z zeigt zur Arena, x läuft an der Wand entlang. Gibt die halbe Länge zurück.
func _an_wand(a: Vector3, b: Vector3) -> float:
	var u := Vector3.UP
	var n := Vector3(-(b - a).z, 0, (b - a).x).normalized()
	if n.dot(a) > 0.0:
		n = -n
	fern.lage = Transform3D(Basis(u.cross(n), u, n), (a + b) * 0.5)
	return a.distance_to(b) * 0.5


## Ein Bogen der Wand, hinten zu: dunkler Gang, Tür oder Nische mit Statue
func _joch(a: Vector3, b: Vector3, hoch: float, geschoss: int, nr: int) -> void:
	var h := _an_wand(a, b)
	var klein := geschoss == 0
	var w := maxf(h - (0.6 if klein else 0.85), 0.5)
	var sims := 0.45 if klein else 0.85
	var y0 := minf(hoch - sims - 0.3 - w, 1.6 if klein else 2.7)
	var tief := -0.9 if klein else -1.5
	var c := HONIG[0].lerp(HONIG[1], f.z(0.35, 0.8)).lerp(KALK[0], 0.35)
	for x: float in [-1.0, 1.0]:
		var y := 0.0
		while y < y0 - 0.05:  # Pfeiler in Quadern
			var y1 := minf(y + 0.9, y0)
			var cc := c.darkened(f.z(0.0, 0.13))
			fern.platt("matt", PackedVector3Array([Vector3(x * w, y, 0), Vector3(x * h, y, 0), Vector3(x * h, y1, 0), Vector3(x * w, y1, 0)]), Vector3.BACK, cc)
			fern.platt("matt", PackedVector3Array([Vector3(x * w, y, 0), Vector3(x * w, y1, 0), Vector3(x * w, y1, tief), Vector3(x * w, y, tief)]), Vector3(-x, 0, 0), cc.darkened(0.18))
			y = y1
		_vorsprung(Vector3(minf(x * (w - 0.07), x * h), y0 - 0.24, -0.4), Vector3(maxf(x * (w - 0.07), x * h), y0, 0.09), KALK[1])
		fern.platt("matt", PackedVector3Array([Vector3(x * w, y0, 0), Vector3(x * h, y0, 0), Vector3(x * h, hoch - sims, 0), Vector3(x * w, hoch - sims, 0)]), Vector3.BACK, c)
	var innen := Color("8a4634") if nr % 2 else Color("6d4436")
	var oben := Color("33202c")
	var teile := 9
	for k in teile:
		var x0 := -w * cos(PI * k / teile)
		var x1 := -w * cos(PI * (k + 1) / teile)
		var b0 := y0 + w * sin(PI * k / teile)
		var b1 := y0 + w * sin(PI * (k + 1) / teile)
		fern.platt("matt", PackedVector3Array([Vector3(x0, b0, 0), Vector3(x1, b1, 0), Vector3(x1, hoch - sims, 0), Vector3(x0, hoch - sims, 0)]), Vector3.BACK, c)
		var r := 1.0 + 0.36 / w
		fern.platt("matt", PackedVector3Array([Vector3(x0, b0, 0.06), Vector3(x1, b1, 0.06), Vector3(x1 * r, y0 + (b1 - y0) * r, 0.06), Vector3(x0 * r, y0 + (b0 - y0) * r, 0.06)]), Vector3.BACK, KALK[1].darkened(0.14 * (k % 2)))
		fern.platt("matt", PackedVector3Array([Vector3(x0, b0, 0.06), Vector3(x1, b1, 0.06), Vector3(x1, b1, tief), Vector3(x0, b0, tief)]), Vector3(-(x0 + x1), 2.0 * y0 - b0 - b1, 0).normalized(), c.darkened(0.42))
		# Rückwand, nach oben dunkler
		var v := Vector3.BACK
		fern.tri("matt", Vector3(x0, 0, tief), Vector3(x1, 0, tief), Vector3(x1, b1, tief), v, v, v, innen, innen, oben)
		fern.tri("matt", Vector3(x0, 0, tief), Vector3(x1, b1, tief), Vector3(x0, b0, tief), v, v, v, innen, oben, oben)
	fern.platt("matt", PackedVector3Array([Vector3(-w, 0.01, 0), Vector3(w, 0.01, 0), Vector3(w, 0.01, tief), Vector3(-w, 0.01, tief)]), Vector3.UP, c.darkened(0.3))
	if nr % 2 == 0 and w > 0.75:
		_standbild(Vector3(0, 0, tief * 0.55), minf((y0 + w * 0.75) / 3.3, 1.25))
	elif w > 0.75:  # dunkle Tür zum Gang
		var t := w * 0.62
		for k in 6:
			var x0 := -t * cos(PI * k / 6.0)
			var x1 := -t * cos(PI * (k + 1) / 6.0)
			var yy := y0 * 0.72
			fern.platt("matt", PackedVector3Array([Vector3(x0, 0, tief + 0.05), Vector3(x1, 0, tief + 0.05), Vector3(x1, yy + t * sin(PI * (k + 1) / 6.0), tief + 0.05), Vector3(x0, yy + t * sin(PI * k / 6.0), tief + 0.05)]), Vector3.BACK, Color("21141f"))
	if not klein:  # Halbsäule vor dem Pfeiler
		var r := 0.36
		var fuss := 0.4
		var kopf := hoch - sims - 0.35
		_vorsprung(Vector3(-h - 0.48, 0, -0.1), Vector3(-h + 0.48, fuss, 0.5), KALK[0])
		for k in 5:
			var w0 := PI * k / 5.0
			var w1 := PI * (k + 1) / 5.0
			var n0 := Vector3(-cos(w0), 0, sin(w0))
			var n1 := Vector3(-cos(w1), 0, sin(w1))
			var o := Vector3(-h, 0, 0)
			var p := [o + n0 * r + Vector3.UP * fuss, o + n1 * r + Vector3.UP * fuss, o + n1 * r * 0.86 + Vector3.UP * kopf, o + n0 * r * 0.86 + Vector3.UP * kopf]
			fern.tri("matt", p[0], p[1], p[2], n0, n1, n1, KALK[0], KALK[0], KALK[1])
			fern.tri("matt", p[0], p[2], p[3], n0, n1, n0, KALK[0], KALK[1], KALK[1])
		_vorsprung(Vector3(-h - 0.46, kopf, -0.1), Vector3(-h + 0.46, hoch - sims, 0.48), KALK[1])
	_vorsprung(Vector3(-h - 0.03, hoch - sims, -0.6), Vector3(h + 0.03, hoch - sims * 0.4, 0.14 if klein else 0.42), c.lerp(KALK[1], 0.5))
	_vorsprung(Vector3(-h - 0.05, hoch - sims * 0.4, -0.6), Vector3(h + 0.05, hoch, 0.24 if klein else 0.66), KALK[1].darkened(f.z(0.0, 0.06)))
	fern.lage = Transform3D.IDENTITY


## Abschluss der Außenwand: niedrige Brüstung mit Konsolen und schwerem Gesims
func _krone(a: Vector3, b: Vector3) -> void:
	var h := _an_wand(a, b)
	_vorsprung(Vector3(-h - 0.02, 0, -0.8), Vector3(h + 0.02, 0.95, 0.1), HONIG[0].lerp(HONIG[1], f.z(0.4, 0.8)).lerp(KALK[0], 0.35))
	for k in 4:
		var x := lerpf(-h, h, (k + 0.5) / 4.0)
		_vorsprung(Vector3(x - 0.16, 0.5, 0.0), Vector3(x + 0.16, 0.95, 0.42), KALK[1])
	_vorsprung(Vector3(-h - 0.05, 0.95, -0.9), Vector3(h + 0.05, 1.4, 0.62), KALK[2])
	fern.lage = Transform3D.IDENTITY


## Statue in einer Nische, g = 1 ist etwa 3 Meter hoch
func _standbild(o: Vector3, g: float) -> void:
	var alt := fern.lage
	fern.lage = alt * Transform3D(Basis(Vector3.UP, f.z(-0.25, 0.25)).scaled(Vector3.ONE * g), o)
	var c := KALK[1].darkened(f.z(0.24, 0.34))  # sie stehen im Schatten
	var s := 1.0 if f.wuerfel.randf() < 0.5 else -1.0
	_klotz(Vector3(-0.55, 0, -0.45), Vector3(0.55, 0.45, 0.45), KALK[0].darkened(0.3), 0.92)
	_klotz(Vector3(-0.42, 0.45, -0.3), Vector3(0.42, 1.6, 0.3), c.darkened(0.12), 0.76)
	_klotz(Vector3(-0.35, 1.6, -0.24), Vector3(0.35, 2.4, 0.24), c, 1.0)
	_klotz(Vector3(-0.18, 2.42, -0.18), Vector3(0.18, 2.86, 0.2), c, 0.95)
	_klotz(Vector3(s * 0.45 - 0.1, 1.4, -0.12), Vector3(s * 0.45 + 0.1, 2.3, 0.14), c.darkened(0.05), 1.0)
	_klotz(Vector3(-s * 0.45 - 0.1, 1.85, -0.12), Vector3(-s * 0.45 + 0.1, 2.3, 0.55), c.darkened(0.05), 1.0)
	_klotz(Vector3(-s * 0.52 - 0.04, 0.45, 0.5), Vector3(-s * 0.52 + 0.04, 3.1, 0.58), GOLD.darkened(0.3), 1.0)
	fern.lage = alt


## Sonnensegel ganz oben an der Außenwand: Bahnen in Rot und Creme, an Masten und Seilen
func _segel() -> void:
	var ringe := [15.6, 13.6, 11.6, 9.8].map(func(d: float) -> Array: return _ring(d))
	var y := [KRONE + 3.2, KRONE + 2.4, KRONE + 1.8, KRONE + 1.5]
	var nr := 0
	for s: Array in _stuecke(4.6, 16.2):
		nr += 1
		var rot: bool = nr % 2 == 0
		var c := ROTTUCH if rot else Color("f0b850")
		if nr % 7 != 3:  # hier und da ist eine Bahn eingeholt
			for k in 3:
				for h in 2:
					var ta: float = (float(s[1]) + 0.04 + 0.46 * h) / s[2]
					var tb: float = (float(s[1]) + 0.5 + 0.46 * h) / s[2]
					var ya := -0.4 * h
					var yb := -0.4 * (1 - h)
					var p := PackedVector3Array([_auf(ringe[k], s[0], ta, y[k] + ya), _auf(ringe[k], s[0], tb, y[k] + yb), _auf(ringe[k + 1], s[0], tb, y[k + 1] + yb), _auf(ringe[k + 1], s[0], ta, y[k + 1] + ya)])
					var n := (p[1] - p[0]).cross(p[3] - p[0]).normalized()
					if n.y < 0.0:
						n = -n
					fern.platt("matt", p, n, c)
					for i in 4:
						p[i] -= Vector3(0, 0.05, 0)
					fern.platt("matt", p, -n, c.lightened(0.2))
					if k == 2:  # Zackensaum
						var aus := Vector3((p[2] + p[3]).x, 0, (p[2] + p[3]).z).normalized()
						fern.tri("matt", p[3], p[2], (p[2] + p[3]) * 0.5 - Vector3(0, 0.8, 0), -aus, -aus, -aus, c, c, GOLD)
		var mast := _auf(ringe[0], s[0], float(s[1]) / s[2], 0)
		fern.rohr("matt", [mast + Vector3(0, KRONE + 1.0, 0), mast + Vector3(0, KRONE + 5.2, 0)], [0.17, 0.1], 5, HOLZ, HOLZ.lightened(0.1))
		fern.rohr("matt", [mast + Vector3(0, KRONE + 4.9, 0), _auf(ringe[3], s[0], float(s[1]) / s[2], y[3])], [0.04, 0.04], 3, Color("c8a878"), Color("c8a878"))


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
			_fahne(Vector3(x, OBEN - 0.2, s * 26.7), Vector3(0, 0, -s), 1.5, 3.0)
		for x: float in [-22.0, -14.5, -5.0, 5.0, 14.5, 22.0]:
			_feuerschale(Vector3(x, MAUER, s * 17.95))
		for z: float in [-3.0, 3.0]:
			_feuerschale(Vector3(s * 29.35, MAUER, z))
		# Acht Lichter reichen für alle Schalen. Sie hängen etwas vor der Mauer und werfen keine Schatten.
		for x: float in [-18.0, 0.0, 18.0]:
			_lampe(Vector3(x, MAUER + 1.4, s * 15.6), "ff9440", 17.0, 7.0)
		_lampe(Vector3(s * 27.0, MAUER + 1.4, 0), "ff9440", 17.0, 7.0)
		for q: Array in [[19.0, 1.0, 0.1], [13.8, -6.6, 0.5], [13.2, 7.4, -0.3], [23.0, 12.0, 0.8], [0.0, 8.6, 0.0], [23.5, -8.0, 1.2]]:
			if q[1] != 1.0:
				_klappe(Vector3(q[0] * s, 0, q[1] * s), q[2])
	_rausch.seed = 5
	_rausch.frequency = 0.07
	_pflaster()
	_harke()
	_verwehungen()
	_steine()
	_ranken()
	_saum(["amauer", "podium", "wand", "stufe", "palisade", "crate"], [Color("9a8436"), Color("ecd070"), Color("8a9a44")], null, 0.7)


## Kiesel und Bruchsteine im Sand, so flach, dass niemand daran hängen bleibt
func _steine() -> void:
	for i in 450:
		var o := Vector3(f.z(-28.5, 28.5), 0, f.z(-17, 17))
		var am_rand := maxf(absf(o.x) / 29.0, absf(o.z) / 17.8) > 0.72
		if not _frei_um(o, 0.5) or _klappen.any(func(k: Vector3) -> bool: return k.distance_to(o) < 1.6):
			continue
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), o)
		if am_rand or i % 3 == 0:
			for k in 3:
				var g := f.z(0.038, 0.075)
				var p := Vector3((k - 1) * 0.32 + f.z(-0.06, 0.06), 0, f.z(-0.4, 0.4))
				f.quader("matt", p - Vector3(g, g * 0.5, g), p + Vector3(g, g * 0.8 + 0.008, g), STAUB[0].lerp(KALK[0], f.z(0.2, 0.8)), KALK[1], g * 0.5, 0.015)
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
		for q: float in ([-1.0, 1.0] if g.x > 10.0 else [-1.0]):  # vom Gesims herab, über einem Strebepfeiler
			var x := q * (g.x * 0.5 - 1.4)
			_ranke([Vector3(x - 0.8, MAUER - 0.02, 0), Vector3(x, MAUER - 0.15, 0.04), Vector3(x + 1.1, MAUER, 0)], 0.3, EFEU, 8.0, false)
			_ranke([Vector3(x, MAUER - 0.1, 0.02), Vector3(x + 0.15, 4.3, 0), Vector3(x - 0.1, 2.9, 0), Vector3(x + 0.05, f.z(1.2, 2.2), 0)], 0.32, EFEU, 8.0, false)
			_ranke([Vector3(x + 0.6, MAUER - 0.1, 0.02), Vector3(x + 0.7, 4.6, 0), Vector3(x + 0.6, 3.8, 0)], 0.26, EFEU, 8.0, false)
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


## 0 = Sand, 1 = freigelegtes Pflaster: rund um das Podium, vor den Toren und in einigen Flecken
func _blank(x: float, z: float) -> float:
	var g := _rausch.get_noise_2d(x * 1.6 + 40.0, z * 1.6) + 0.45 * _rausch.get_noise_2d(x * 5.0, z * 5.0 + 90.0)
	var podium := Vector2(maxf(absf(x) - 6.2, 0.0), maxf(absf(z) - 5.6, 0.0)).length()
	var tor := Vector2(maxf(absf(x) - 29.0, 0.0) + maxf(24.0 - absf(x), 0.0) * 0.6, maxf(absf(z) - 1.7, 0.0)).length()
	return smoothstep(0.1, 0.3, g + 0.14 + 0.3 * smoothstep(2.6, 0.3, podium) + 0.35 * smoothstep(1.8, 0.0, tor))


## Liegt hier nur Sand: keine Platte, keine Klappe, kein Bau?
func _nur_sand(x: float, z: float) -> bool:
	for e: Vector2 in [Vector2(-0.1, -0.1), Vector2(0.1, -0.1), Vector2(-0.1, 0.1), Vector2(0.1, 0.1)]:
		if _belegt.has(Vector2i(floori((x + e.x) / PFLASTER), floori((z + e.y) / PFLASTER))):
			return false
	var o := Vector3(x, 0, z)
	return _frei_um(o, 0.12) and not _klappen.any(func(k: Vector3) -> bool: return k.distance_to(o) < 1.4)


## Flache Sandzungen, die der Wind gelegt hat: vorn ein heller Hang, hinten eine klare Kante im Schatten
func _verwehungen() -> void:
	for i in 900:
		var o := Vector3(f.z(-28.5, 28.5), 0, f.z(-17.2, 17.2))
		var laenge := f.z(1.6, 4.6)
		var breit := laenge * f.z(0.12, 0.18)
		var d := Vector3(1, 0, 0).rotated(Vector3.UP, 0.5 + _rausch.get_noise_2d(o.x, o.z) * 1.1)
		var quer := Vector3(-d.z, 0, d.x)
		var bogen := laenge * f.z(0.02, 0.07)
		var hoch := f.z(0.018, 0.034)
		var n := 4 + int(laenge * 1.4)
		var vorn := PackedVector3Array()
		var grat := PackedVector3Array()
		var hinten := PackedVector3Array()
		for k in n + 1:
			var t := float(k) / n
			var s := pow(sin(PI * t), 0.75)
			var m := o + d * (t - 0.5) * laenge + quer * (4.0 * t * (1.0 - t) * bogen + (f.z(-0.03, 0.03) if k > 0 and k < n else 0.0))
			m.y = SANDTIEF - 0.003
			vorn.append(m - quer * breit * s * f.z(0.75, 1.1))
			hinten.append(m + quer * breit * 0.2 * s)
			grat.append(m + Vector3.UP * hoch * s)
		var frei := true
		for p in vorn + grat + hinten:
			frei = frei and _nur_sand(p.x, p.z) and not _verweht.has(Vector2i(floori(p.x / 0.3), floori(p.z / 0.3)))
		if not frei:
			continue
		for k in n + 1:
			for t: float in [0.0, 0.33, 0.66, 1.0]:
				var p := vorn[k].lerp(hinten[k], t)
				_verweht[Vector2i(floori(p.x / 0.3), floori(p.z / 0.3))] = true
		for k in n:
			f.platt("matt", PackedVector3Array([vorn[k], vorn[k + 1], grat[k + 1], grat[k]]), Vector3.UP, STAUB[1].lerp(STAUB[2], 0.35))
			f.platt("matt", PackedVector3Array([grat[k], grat[k + 1], hinten[k + 1], hinten[k]]), (Vector3.UP + quer * 0.9).normalized(), STAUB[1].lerp(STAUB[0], f.z(0.4, 0.5)))


## Harkspuren: vor den Kämpfen wird der Sand in Bahnen rund um das Podium gezogen
func _harke() -> void:
	for ring: float in [8.2, 9.3, 10.4, 11.5, 12.6, 13.7, 14.8, 15.9]:
		var w := f.z(0.0, 0.6)
		while w < TAU:
			var bis := w + f.z(0.25, 0.7)
			var bahn: Array[PackedVector3Array] = []
			for zinke in 7:
				var r := ring + (zinke - 3) * 0.13
				var weg := PackedVector3Array()
				var q := w + f.z(-0.012, 0.012)
				while q < bis + 0.03:
					var p := Vector3(cos(q) * r * 1.55, SANDTIEF - 0.002, sin(q) * r)
					if _nur_sand(p.x, p.z) and not _verweht.has(Vector2i(floori(p.x / 0.3), floori(p.z / 0.3))):
						weg.append(p)
					else:
						if weg.size() >= 6:
							bahn.append(weg.duplicate())
						weg.clear()
					q += 0.4 / Vector2(sin(q) * r * 1.55, cos(q) * r).length()
				if weg.size() >= 6:
					bahn.append(weg)
			if bahn.size() >= 4:
				for spur in bahn:
					_rille(spur)
			w = bis + f.z(0.1, 0.45)


## Schmaler Grat aus Sand, an den Enden spitz
func _rille(weg: PackedVector3Array) -> void:
	var links := PackedVector3Array()
	var rechts := PackedVector3Array()
	var oben := PackedVector3Array()
	for i in weg.size():
		_verweht[Vector2i(floori(weg[i].x / 0.3), floori(weg[i].z / 0.3))] = true
		var d := (weg[mini(i + 1, weg.size() - 1)] - weg[maxi(i - 1, 0)]).normalized()
		var quer := Vector3(-d.z, 0, d.x) * (0.0 if i == 0 or i == weg.size() - 1 else 0.034)
		links.append(weg[i] - quer)
		rechts.append(weg[i] + quer)
		oben.append(weg[i] + Vector3.UP * (0.016 if quer else 0.0))
	for i in weg.size() - 1:
		var d := (weg[i + 1] - weg[i]).normalized()
		var n := Vector3(-d.z, 0, d.x) * 0.8
		f.platt("matt", PackedVector3Array([links[i], links[i + 1], oben[i + 1], oben[i]]), (Vector3.UP - n).normalized(), STAUB[1].lerp(STAUB[2], 0.35))
		f.platt("matt", PackedVector3Array([oben[i], oben[i + 1], rechts[i + 1], rechts[i]]), (Vector3.UP + n).normalized(), STAUB[1].lerp(STAUB[0], 0.3))


## Reste des alten Pflasters: gesprungene Platten, am Rand vom Sand verschluckt
func _pflaster() -> void:
	var g := PFLASTER
	var pkt := func(x: int, z: int) -> Vector2:
		var v := sin(x * 127.1 + z * 311.7) * 43758.5
		var w := sin(x * 269.5 + z * 183.3) * 43758.5
		return Vector2(x + (v - floorf(v) - 0.5) * 0.22, z + (w - floorf(w) - 0.5) * 0.22) * g
	for z in range(-29, 29):
		for x in range(-47, 47):
			if _belegt.has(Vector2i(x, z)) or _blank((x + 0.5) * g, (z + 0.5) * g) < 0.55 or not _frei_um(Vector3(x + 0.5, 0, z + 0.5) * g, -0.3):
				continue
			if _klappen.any(func(k: Vector3) -> bool: return Vector2(k.x - (x + 0.9) * g, k.z - (z + 0.9) * g).length() < 1.85):
				continue
			for form: Vector2i in [[Vector2i(2, 2), Vector2i(2, 1)], [Vector2i(3, 2), Vector2i(1, 2)], [Vector2i(2, 1), Vector2i(1, 1)], [Vector2i(1, 2), Vector2i(1, 1)]][wuerfel(4)] + [Vector2i(1, 1)]:
				var frei := true
				for u in form.x:
					for v in form.y:
						frei = frei and not _belegt.has(Vector2i(x + u, z + v))
				if not frei:
					continue
				var q := PackedVector2Array()
				for u in form.x:
					q.append(pkt.call(x + u, z))
				for v in form.y:
					q.append(pkt.call(x + form.x, z + v))
				for u in form.x:
					q.append(pkt.call(x + form.x - u, z + form.y))
				for v in form.y:
					q.append(pkt.call(x, z + form.y - v))
				for u in form.x:
					for v in form.y:
						_belegt[Vector2i(x + u, z + v)] = true
				var ton := KALK[0].lerp(HONIG[0], f.z(0.05, 0.45)).lerp(Color("a08c80"), f.z(0.15, 0.5)).darkened(f.z(0.04, 0.2))
				var hoch := f.z(-0.004, 0.016)
				if form.x * form.y > 1 and f.wuerfel.randf() < 0.5:  # Riss quer durch
					var k := form.x + form.y
					var t := f.z(0.35, 0.65)
					var i := wuerfel(k)
					var p0 := q[i].lerp(q[i + 1], t)
					var p1 := q[i + k].lerp(q[(i + k + 1) % q.size()], t)
					var eins := PackedVector2Array([p0])
					for j in k:
						eins.append(q[i + 1 + j])
					eins.append(p1)
					var zwei := PackedVector2Array([p1])
					for j in k:
						zwei.append(q[(i + k + 1 + j) % q.size()])
					zwei.append(p0)
					_scholle(eins, hoch, ton)
					_scholle(zwei, hoch - f.z(0.004, 0.016), ton.darkened(0.05))
				else:
					_scholle(q, hoch, ton)
				break


## Flache Platte mit ausgebrochenem Rand
func _scholle(q: PackedVector2Array, hoch: float, ton: Color) -> void:
	var m := Vector2.ZERO
	for p in q:
		m += p / q.size()
	var rand := PackedVector2Array()
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var n := maxi(1, roundi(a.distance_to(b) / 0.32))
		for k in n:
			var p := a.lerp(b, (k + (f.z(-0.25, 0.25) if k else 0.0)) / n)
			rand.append(p + (m - p).normalized() * f.z(0.008, 0.045 if k == 0 else 0.022))
	var kipp := Vector2(f.z(-0.009, 0.009), f.z(-0.009, 0.009))
	var oben := PackedVector3Array()
	for p in rand:
		var i := p + (m - p).normalized() * f.z(0.016, 0.034)
		oben.append(Vector3(i.x, clampf(hoch + kipp.dot(i - m) + f.z(-0.007, 0.005), -0.004, 0.026 + f.z(0.0, 0.006)), i.y))
	var g := Vector3(m.x, hoch + f.z(-0.004, 0.007), m.y)
	for i in rand.size():
		var j := (i + 1) % rand.size()
		var n := (oben[i] - g).cross(oben[j] - g).normalized()
		if n.y < 0.0:
			n = -n
		var c := ton.darkened(f.z(0.0, 0.025))
		f.tri("matt", g, oben[i], oben[j], n, n, n, c, c, c)
		var aus := Vector3(rand[i].x + rand[j].x - 2.0 * m.x, 0, rand[i].y + rand[j].y - 2.0 * m.y).normalized()
		f.platt("matt", PackedVector3Array([Vector3(rand[i].x, -0.075, rand[i].y), Vector3(rand[j].x, -0.075, rand[j].y), oben[j], oben[i]]), (aus + Vector3.UP * 0.7).normalized(), ton.lightened(0.12))


## Ebener, trockener Sand in ruhiger Farbe, nur an den Mauern und zwischen den Platten dunkler
func _gelaende() -> void:
	var dunkel := []
	for i in karte.fest:
		if karte.arten[i] != "luft" and karte.kern_von[i].y < 0.2:
			dunkel.append(i)
	var s := 0.3
	var punkt := func(x: int, z: int) -> Array:
		var px := x * s
		var pz := z * s
		var c := STAUB[1].lerp(STAUB[2], 0.3 * smoothstep(-0.3, 0.4, _rausch.get_noise_2d(px, pz)))
		var nah := 9.0
		for i: int in dunkel:
			if px > karte.von[i].x - 1.0 and px < karte.bis[i].x + 1.0 and pz > karte.von[i].z - 1.0 and pz < karte.bis[i].z + 1.0:
				var q := karte._innen(i, px, pz).abs() - Vector2(karte.kern_bis[i].x - karte.kern_von[i].x, karte.kern_bis[i].z - karte.kern_von[i].z) * 0.5
				nah = minf(nah, q.max(Vector2.ZERO).length())
		c = c.lerp(STAUB[0], 0.3 * smoothstep(0.5, 0.0, nah))
		var h := SANDTIEF
		if _belegt.has(Vector2i(floori(px / PFLASTER), floori(pz / PFLASTER))):
			c = c.lerp(STAUB[0], 0.22)
		for k in _klappen:
			if Vector2(px - k.x, pz - k.z).length() < 1.3:
				h = -0.045
		c.a = 0.0
		return [Vector3(px, h, pz), Vector3.UP, c]
	var alt := []
	for x in range(-100, 101):
		var neu := []
		for z in range(-62, 63):
			neu.append(punkt.call(x, z))
		for k in (neu.size() - 1 if alt else 0):
			var q := [alt[k], neu[k], neu[k + 1], alt[k + 1]]
			f.tri("boden", q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], q[0][2], q[1][2], q[2][2])
			f.tri("boden", q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], q[0][2], q[2][2], q[3][2])
		alt = neu
