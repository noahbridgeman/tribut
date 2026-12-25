extends Neubild
## Forum: Machtzentrum Roms. Rund um den Platz tragen hohe Mauern riesige Säulenreihen, im Norden ragt der Haupttempel auf,
## hinter den Startplätzen stehen Triumphbögen, dazu Siegessäulen und Kolosse. Warmer Marmor, Ocker und viel Grün,
## Purpur und Gold nur am Tempel und an den Triumphbögen.

const PURPUR := Color("9c2f30")
const MARMOR := Color("f0dab6")
const MARMOR_HELL := Color("fff4e4")
const STUFE := Color("d9b888")  # Stufen, Sockel und Gesimse, etwas dunkler
const QUADER: Array[Color] = [Color("b0805a"), Color("cf9f6c"), Color("f0d2a0")]  # Deckungen aus Sandstein: dunkler als die Figuren
const WEISSER: Array[Color] = [Color("cfae8c"), Color("e6cba6"), Color("fff0d8")]
const PLATTE := Color("bb9674")
const PLATTE_HELL := Color("dbbd94")
const PORPHYR := Color("94484a")
const PATINA := Color("4f9488")
const BRONZE := Color("7a5230")
const TUCHROT := Color("c4282c")
const GOLD := Color("f4b93c")
const OCKER := Color("cf8f45")
const TERRA := Color("b4613c")
const GRUENSTEIN := Color("5f8a72")
const HALMGRUEN: Array[Color] = [Color("5d7f34"), Color("b9cc58"), Color("5f9c40")]

var _rauschen := FastNoiseLite.new()
var _mauern: Array[Transform3D] = []  # Innenseite je Außenmauer: x läuft an ihr entlang, +z zeigt auf den Platz
var _fugen: Array[Array] = []  # Fugen im Pflaster als [Anfang, Ende], dort wächst Gras
var _halbe: Array[float] = []  # und ihre halbe Länge


func _stimmung() -> Dictionary:
	return {"hoch": -56.0, "seite": 30.0, "sonne": "ffe2ae", "kraft": 1.25, "schatten": "ccbbd6", "umlicht": 0.66, "nebel": "f6dcc0", "nebel_ab": 40.0, "nebel_bis": 250.0}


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
				_ton = QUADER
				_mauerwerk(a, b - Vector3(0, e, 0), lang, 0.52, 0.2, 1.15, 0.07)
				if a.y < 0.2 and b.y > 0.9 and i % 3 != 1:
					_efeuwand(a, b, lang, i)
		"altar":
			if g.z > 2.0:
				_hauptaltar(a, b)
			else:
				_altar(a, b)
		"sockel":
			_kolossalfuss(a, Vector3(b.x, karte.kern_bis[i + 1].y, b.z))  # der runde Teil folgt als eigener Kasten
		"trommel":
			if a.y < 0.1:
				_saeulenstumpf(a, b)
		"hallenwand":
			_hallenwand(a, b)
		"torfluegel":
			_torfluegel(a, b)
		"hallendecke":
			_hallendach(a, b)


# --- Kleine Bausteine ---

## Reihe behauener Marmorstücke entlang x
func _gesims(w: Form, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, breit := 1.5, c := MARMOR) -> void:
	var n := maxi(1, roundi((x1 - x0) / breit))
	for k in n:
		w.quader("matt", Vector3(lerpf(x0, x1, float(k) / n) + 0.004, y0, z0), Vector3(lerpf(x0, x1, float(k + 1) / n) - 0.004, y1, z1), c.lerp(OCKER, w.z(0.0, 0.2)).darkened(w.z(0, 0.06)), MARMOR_HELL, 0.012, 0.03)


# --- Was auf dem Platz steht ---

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
			var bruch := 0.0 if t < 2 else 0.17 * (0.5 + 0.5 * sin(TAU * k / n * 1.0 + m.x)) + f.z(0, 0.06)
			oben.append((y + h - 0.012) if t < 2 else b.y - bruch)
		var mitte := Vector3(0.05, (y + h - 0.012) if t < 2 else b.y - 0.15, 0.02)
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


## Altar: profilierter Sockel, Relief oder Laubgirlande auf jeder Seite, schwere Deckplatte. Steinfarbe je nach Ort
func _altar(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	var art := posmod(roundi(m.x * 3.1 + m.z * 1.7), 4)
	f.quader("matt", Vector3(a.x, -0.05, a.z), Vector3(b.x, 0.24, b.z), STUFE, MARMOR_HELL, 0.01, 0.04)
	f.quader("matt", Vector3(a.x + 0.05, 0.23, a.z + 0.05), Vector3(b.x - 0.05, 0.36, b.z - 0.05), MARMOR, MARMOR_HELL, 0.01, 0.04)
	_block(Vector3(a.x + 0.1, 0.34, a.z + 0.1), Vector3(b.x - 0.1, b.y - 0.28, b.z - 0.1), [STUFE, MARMOR, OCKER.lightened(0.25), STUFE][art], MARMOR_HELL, 0.03)
	f.quader("matt", Vector3(a.x + 0.04, b.y - 0.3, a.z + 0.04), Vector3(b.x - 0.04, b.y - 0.17, b.z - 0.04), MARMOR, MARMOR_HELL, 0.01, 0.04)
	f.quader("matt", Vector3(a.x, b.y - 0.18, a.z), b, STUFE, MARMOR_HELL, 0.01, 0.04)
	var alt := f.lage
	for q: Array in [[0.0, h.z, h.x], [PI, h.z, h.x], [PI * 0.5, h.x, h.z], [-PI * 0.5, h.x, h.z]]:
		f.lage = alt * Transform3D(Basis(Vector3.UP, q[0]), Vector3(m.x, 0, m.z)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, q[1] - 0.1))
		_feld(q[2] - 0.24, 0.44, b.y - 0.38, art, [OCKER, GRUENSTEIN, TERRA, OCKER][art])
		if art == 2:
			_girlande(Vector3(-q[2] + 0.34, b.y - 0.5, 0.04), Vector3(q[2] - 0.34, b.y - 0.5, 0.04), 0.3)
	f.lage = alt


## Schlichtes Feld auf der Ebene z = 0. art: 0 Laubgirlande, 1 Raute im Relief, 2 eingelegter farbiger Stein, 3 senkrechte Rillen
func _feld(hb: float, y0: float, y1: float, art: int, stein: Color) -> void:
	var m := (y0 + y1) * 0.5
	var hh := (y1 - y0) * 0.5
	if art != 3:
		_block(Vector3(-hb, y0, -0.05), Vector3(hb, y1, 0.012), stein if art == 2 else MARMOR.lerp(stein, 0.45), stein.lightened(0.2), 0.008)
	match art:
		0:
			_girlande(Vector3(-hb * 0.9, y1 - hh * 0.25, 0.03), Vector3(hb * 0.9, y1 - hh * 0.25, 0.03), minf(hh * 0.9, hb * 0.8))
		1:
			var alt := f.lage
			var k := minf(hb, hh) * 0.62
			f.lage = alt * Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(0, m, 0))
			_block(Vector3(-k, -k, -0.04), Vector3(k, k, 0.03), stein, stein.lightened(0.15), 0.012)
			_block(Vector3(-k * 0.6, -k * 0.6, -0.04), Vector3(k * 0.6, k * 0.6, 0.045), MARMOR, MARMOR_HELL, 0.012)
			f.lage = alt
		3:
			var n := maxi(3, roundi(hb * 2.0 / 0.16))
			for k in n:
				var x := lerpf(-hb, hb, (k + 0.5) / n)
				_block(Vector3(x - hb / n * 0.62, y0, -0.05), Vector3(x + hb / n * 0.62, y1, 0.03), MARMOR, MARMOR_HELL, 0.015)


## Hängende Girlande aus Lorbeerblättern
func _girlande(a: Vector3, b: Vector3, tief: float) -> void:
	var n := ceili((a.distance_to(b) + tief) * 26.0)
	for i in n:
		var u := (i + 0.5) / n
		var bauch := sin(PI * u)
		var o := a.lerp(b, u) + Vector3.DOWN * tief * bauch
		var dicke := 0.05 + 0.05 * bauch
		var w := i * 2.39996
		var d := Vector3(cos(w), sin(w) - 0.3, 0.35).normalized()
		var c := EFEU[0].lerp(EFEU[1], f.z(0.1, 0.9))
		f.blatt_klein("blatt", o + Vector3(cos(w), sin(w), 0) * dicke * 0.6, d, Vector3(cos(w) * 0.4, sin(w) * 0.4, 1).normalized(), f.z(0.12, 0.18), 0.09, c.darkened(0.2), c)


## Efeu an einer Seite einer Deckungsmauer, dicht am Stein
func _efeuwand(a: Vector3, b: Vector3, lang: int, i: int) -> void:
	var m := (a + b) * 0.5
	var l := (b[lang] - a[lang]) * 0.5
	if l < 0.45:
		return
	var alt := f.lage
	var dreh := (0.0 if lang == 0 else PI * 0.5) + (PI if i % 2 else 0.0)
	f.lage = alt * Transform3D(Basis(Vector3.UP, dreh), Vector3(m.x, 0, m.z)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, (b[2 - lang] - a[2 - lang]) * 0.5 + 0.02))
	var x := l * f.z(-0.75, -0.35) * (1.0 if i % 4 < 2 else -1.0)
	_ranke([Vector3(x, 0.05, 0), Vector3(x + 0.12, b.y * 0.55, 0), Vector3(x - 0.1, b.y - 0.12, 0)], 0.2, EFEU, 7.0)
	if l > 1.2:
		_ranke([Vector3(x, b.y - 0.1, 0), Vector3(x - signf(x) * l * 0.55, b.y - 0.2, 0)], 0.16, EFEU, 6.0, false)
	f.lage = alt


## Efeu, der sich um eine Säule windet
func _efeusaeule(o: Vector3, r: float, h: float) -> void:
	var n := ceili(h * 95.0)
	for i in n:
		var u := float(i) / n
		var w := u * h * 0.85 + o.x * 2.0 + f.z(-0.42, 0.42) * (1.25 - u * 0.7)
		var aus := Vector3(cos(w), 0, sin(w))
		var c := EFEU[0].lerp(EFEU[1], f.z(0.05, 0.95))
		var d := (Vector3.DOWN * 0.7 + aus * 0.35 + Vector3(-aus.z, 0, aus.x) * f.z(-0.7, 0.7)).normalized()
		f.blatt_klein("blatt", o + aus * (r + f.z(0.0, 0.12)) + Vector3.UP * (u * h + f.z(-0.2, 0.2)), d, (aus + Vector3.UP * 0.4).normalized(), f.z(0.26, 0.4), 0.26, c.darkened(0.18), c)


## Steinerner Pflanztrog auf der Randmauer, davor hängen Ranken herab. Nur mit Mauerlage aufrufen: +z zeigt auf den Platz
func _trog(x: float, y: float, z: float, hb: float, haengt: float, bunt := Color.TRANSPARENT) -> void:
	_block(Vector3(x - hb, y - 0.02, z - 0.34), Vector3(x + hb, y + 0.5, z + 0.34), TERRA.lightened(0.1), OCKER.lightened(0.2), 0.04)
	_block(Vector3(x - hb - 0.06, y + 0.4, z - 0.4), Vector3(x + hb + 0.06, y + 0.54, z + 0.4), STUFE, MARMOR_HELL, 0.03)
	var n := maxi(1, roundi(hb * 2.0 / 0.75))
	for k in n:
		_busch(Vector3(lerpf(x - hb, x + hb, (k + 0.5) / n), y + 0.45, z), f.z(0.46, 0.62), bunt if k % 2 == 0 else Color.TRANSPARENT)
	if haengt > 0.0:
		for s: float in [-0.55, 0.45]:
			var u := x + s * hb
			_ranke([Vector3(u, y + 0.45, z + 0.42), Vector3(u + 0.1, 3.5, 0.24), Vector3(u - 0.08, 3.5 - haengt * f.z(0.7, 1.1), 0.12)], 0.24, EFEU, 6.0, false)


## Zypresse im Kübel, steht auf der Randmauer
func _kuebelzypresse(o: Vector3, h: float) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, o)
	f.dreh("matt", [Vector2(0.4, -0.02), Vector2(0.46, 0.1), Vector2(0.62, 0.7), Vector2(0.7, 0.74), Vector2(0.7, 0.88), Vector2(0.55, 0.86), Vector2(0.0, 0.8)], 14, [TERRA.darkened(0.1), TERRA, TERRA.lightened(0.1), OCKER, OCKER.lightened(0.1), Color("5a3d28"), Color("5a3d28")])
	_baum_spitz(f, Vector3(0, 0.6, 0), h)
	f.lage = alt


## Rotes Feld mit Goldrahmen, in der Mitte ein goldener Schild. Liegt auf der Ebene z = 0
func _tafel(hb: float, y0: float, y1: float, tief := 0.05) -> void:
	_block(Vector3(-hb, y0, -0.05), Vector3(hb, y1, tief * 0.5), GOLD.darkened(0.12), GOLD.lightened(0.2), 0.012)
	_block(Vector3(-hb + 0.05, y0 + 0.05, -0.05), Vector3(hb - 0.05, y1 - 0.05, tief * 0.5 + 0.007), PURPUR, PURPUR, 0.004, 0.0)
	_schild(Vector3(0, (y0 + y1) * 0.5, tief * 0.5), minf(hb, (y1 - y0) * 0.5) * 0.62)


func _schild(o: Vector3, r: float) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), o)
	f.dreh("matt", [Vector2(r, 0.0), Vector2(r * 0.94, r * 0.16), Vector2(r * 0.76, r * 0.16), Vector2(r * 0.7, r * 0.06), Vector2(r * 0.36, r * 0.1), Vector2(r * 0.3, r * 0.24), Vector2(0.0, r * 0.3)], 18, [GOLD, GOLD.lightened(0.15), GOLD.darkened(0.25), GOLD.darkened(0.05), GOLD.darkened(0.2), GOLD.lightened(0.25)])
	f.lage = alt


## Säule mit Rillen, Fuß und Blattkapitell. Für die ganz großen am Rand des Platzes und ihre Reste darauf
func _riesensaeule(o: Vector3, h: float, r: float, kapitell := true, seiten := 32) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, o)
	var c := MARMOR.lightened(0.1)
	_block(Vector3(-r * 1.4, -0.03, -r * 1.4), Vector3(r * 1.4, r * 0.32, r * 1.4), c, MARMOR_HELL, 0.04)
	f.dreh("matt", [Vector2(r * 1.34, r * 0.31), Vector2(r * 1.38, r * 0.45), Vector2(r * 1.3, r * 0.6), Vector2(r * 1.12, r * 0.64), Vector2(r * 1.12, r * 0.76), Vector2(r * 1.2, r * 0.86), Vector2(r * 1.02, r * 0.98)], 18, [c, c.lightened(0.15), c, c.darkened(0.15), c, c.lightened(0.1)])
	var y0 := r * 0.96
	var y1 := h - r * 2.1 if kapitell else h
	var ringe := [y0, lerpf(y0, y1, 0.4), y1]
	for i in 2:
		var ra := r * (1.0 - 0.02 * i)
		var rb := r * (0.98 if i == 0 else (0.86 if kapitell else 0.97))
		for k in seiten:
			var w0 := TAU * k / seiten
			var w1 := TAU * (k + 1) / seiten
			var g0 := 0.9 if k % 2 else 1.0
			var g1 := 1.9 - g0
			var u := Vector3(cos(w0), 0, sin(w0)) * g0
			var v := Vector3(cos(w1), 0, sin(w1)) * g1
			var n := Vector3(v.z - u.z, 0, u.x - v.x).normalized()
			if n.dot(u) < 0.0:
				n = -n
			f.platt("matt", PackedVector3Array([u * ra + Vector3.UP * ringe[i], v * ra + Vector3.UP * ringe[i], v * rb + Vector3.UP * ringe[i + 1], u * rb + Vector3.UP * ringe[i + 1]]), n, c)
	if kapitell:
		f.dreh("matt", [Vector2(r * 0.86, y1), Vector2(r * 0.98, y1 + r * 0.08), Vector2(r * 0.86, y1 + r * 0.18), Vector2(r * 0.9, y1 + r * 1.0), Vector2(r * 1.25, y1 + r * 1.72)], 16, [GOLD, GOLD.darkened(0.1), c.darkened(0.12), c.darkened(0.05)])
		for lage_ in 2:  # Akanthus: zwei Kränze aus dicken Steinblättern
			for k in 8:
				var w := TAU * (k + 0.5 * lage_) / 8.0
				var d := Vector3(cos(w), 0, sin(w))
				var s := Vector3(-d.z, 0, d.x) * r * 0.27
				var fuss := d * r * 0.9 + Vector3.UP * (y1 + r * (0.2 + 0.55 * lage_))
				var bauch := d * r * 1.04 + Vector3.UP * (y1 + r * (0.65 + 0.55 * lage_))
				var spitze := d * r * (1.32 + 0.1 * lage_) + Vector3.UP * (y1 + r * (0.85 + 0.6 * lage_))
				var n := (d + Vector3.UP * 0.25).normalized()
				for m: float in [-1.0, 1.0]:
					var nn := (n + s.normalized() * m * 0.5).normalized()
					f.tri("matt", fuss, fuss + s * m, bauch + s * m, nn, nn, nn, c.darkened(0.1), c.darkened(0.1), c)
					f.tri("matt", fuss, bauch + s * m, bauch, nn, nn, nn, c.darkened(0.1), c, MARMOR_HELL)
					f.tri("matt", bauch, bauch + s * m, spitze, nn, nn, nn, MARMOR_HELL, c, MARMOR_HELL)
		_block(Vector3(-r * 1.4, h - r * 0.4, -r * 1.4), Vector3(r * 1.4, h, r * 1.4), c, MARMOR_HELL, 0.04)
	f.lage = alt


## Rest einer Kolossalsäule: quadratische Platte, Wulst und das unterste Stück des Schafts
func _kolossalfuss(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var r := (b.x - a.x) * 0.5
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
	var c := STUFE
	f.quader("matt", Vector3(-r, -0.05, -r), Vector3(r, 0.36, r), c, MARMOR_HELL, 0.015, 0.05)
	f.dreh("matt", [Vector2(r * 0.97, 0.35), Vector2(r, 0.46), Vector2(r * 0.97, 0.58), Vector2(r * 0.9, 0.62), Vector2(r * 0.9, 0.68), Vector2(r * 0.95, 0.74), Vector2(r * 0.9, 0.8)], 24, [c, c.lightened(0.18), c, c.darkened(0.15), c.lightened(0.1), c])
	for k in 20:  # Gras am Fuß
		var u := f.z(-r, r)
		var o: Vector3 = [Vector3(u, 0, r + 0.05), Vector3(u, 0, -r - 0.05), Vector3(r + 0.05, 0, u), Vector3(-r - 0.05, 0, u)][k % 4]
		f.grasbueschel("blatt", o, 6, f.z(0.16, 0.34), 0.07, HALMGRUEN[0], HALMGRUEN[1])
	var n := 40
	var mitte := Vector3(0, b.y - 0.04, 0)
	for k in n:
		var pkt := func(q: int, y: float) -> Vector3: return Vector3(cos(TAU * q / n), 0, sin(TAU * q / n)) * r * (0.93 if q % 2 else 0.85) + Vector3(0, y, 0)
		var y0 := b.y - 0.07 * (0.5 + 0.5 * sin(TAU * k / n * 3.0 + m.x))
		var y1 := b.y - 0.07 * (0.5 + 0.5 * sin(TAU * (k + 1) / n * 3.0 + m.x))
		var p := [pkt.call(k, 0.78), pkt.call(k + 1, 0.78), pkt.call(k + 1, y1), pkt.call(k, y0)]
		var nn: Vector3 = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
		if nn.dot(p[0]) < 0.0:
			nn = -nn
		f.platt("matt", PackedVector3Array(p), nn, c.darkened(0.0 if k % 2 else 0.05))
		f.tri("matt", mitte, p[3], p[2], Vector3.UP, Vector3.UP, Vector3.UP, MARMOR_HELL, MARMOR_HELL, MARMOR_HELL)
	f.lage = alt


## Marmorpfeiler neben dem Altar, darauf eine goldene Feuerschale
func _pylon(a: Vector3, b: Vector3) -> void:
	_ton = QUADER
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	_mauerwerk(a, b, 0, 0.55, 0.24, 1.4, 0.07)
	var alt := f.lage
	for q: Array in [[0.0, h.z, h.x], [PI, h.z, h.x], [PI * 0.5, h.x, h.z], [-PI * 0.5, h.x, h.z]]:
		f.lage = alt * Transform3D(Basis(Vector3.UP, q[0]), Vector3(m.x, 0, m.z)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, q[1] + 0.02))
		_feld(q[2] - 0.2, 0.62, 2.34, 0, OCKER)
	f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(m.x, b.y, m.z))
	f.dreh("matt", [Vector2(0.34, -0.01), Vector2(0.3, 0.1), Vector2(0.12, 0.18), Vector2(0.12, 0.3), Vector2(0.46, 0.52), Vector2(0.62, 0.74), Vector2(0.66, 0.76), Vector2(0.64, 0.84), Vector2(0.5, 0.78), Vector2(0.0, 0.7)], 18, [GOLD.darkened(0.2), GOLD, GOLD.darkened(0.25), GOLD.darkened(0.1), GOLD, GOLD.lightened(0.2), GOLD.lightened(0.3), GOLD.darkened(0.3), Color("5a2a1c")])
	_flamme(Vector3(0, 0.72, 0), 0.52, 5)
	f.lage = alt


## Langer Altar zwischen den Feuerschalen
func _hauptaltar(a: Vector3, b: Vector3) -> void:
	f.quader("matt", Vector3(a.x, -0.05, a.z), Vector3(b.x, 0.2, b.z), STUFE, MARMOR_HELL, 0.01, 0.04)
	_block(Vector3(a.x + 0.09, 0.18, a.z), Vector3(b.x - 0.09, b.y - 0.2, b.z), MARMOR, MARMOR_HELL, 0.03)
	f.quader("matt", Vector3(a.x, b.y - 0.21, a.z), b, STUFE, MARMOR_HELL, 0.01, 0.04)
	var alt := f.lage
	for s: float in [-1.0, 1.0]:
		for k in 3:
			f.lage = alt * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3((b.x if s > 0 else a.x) - s * 0.09, 0, lerpf(a.z, b.z, (k + 0.5) / 3.0)))
			_feld(0.52, 0.28, b.y - 0.28, 1 if k == 1 else 3, GRUENSTEIN)
	f.lage = alt


## Pfeiler auf der langen Mauer: Marmor mit eingelegtem Feld
func _pfeilerfeld(a: Vector3, b: Vector3) -> void:
	_block(a + Vector3(0.02, 0, 0.02), b - Vector3(0.02, 0.1, 0.02), STUFE, MARMOR_HELL, 0.03)
	_block(Vector3(a.x - 0.04, a.y - 0.03, a.z - 0.05), Vector3(b.x + 0.04, a.y + 0.13, b.z + 0.05), MARMOR, MARMOR_HELL, 0.03)
	f.quader("matt", Vector3(a.x - 0.08, b.y - 0.2, a.z - 0.09), Vector3(b.x + 0.08, b.y, b.z + 0.09), MARMOR, MARMOR_HELL, 0.012, 0.04)
	var alt := f.lage
	var m := (a + b) * 0.5
	for s in 2:
		f.lage = alt * Transform3D(Basis(Vector3.UP, PI * s), Vector3(m.x, 0, m.z)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, (b.z - a.z) * 0.5 - 0.02))
		_feld((b.x - a.x) * 0.5 - 0.17, a.y + 0.22, b.y - 0.28, 2 if posmod(roundi(m.x), 2) else 1, TERRA if posmod(roundi(m.x), 2) else OCKER)
	f.lage = alt


# --- Säulenhallen auf dem Platz ---

## Lange Seite: Marmorwand mit Halbsäulen auf einem Sockel, innen farbig
func _hallenwand(a: Vector3, b: Vector3) -> void:
	var halle := karte.kern_von.find(a)
	var dach := -1
	for k in range(halle, halle + 3):  # das Dach folgt in den Daten kurz nach den Wänden
		if karte.arten[k] == "hallendecke":
			dach = k
			break
	var m := (a + b) * 0.5
	var ziel := f.lage.affine_inverse() * ((karte.von[dach] + karte.bis[dach]) * 0.5)
	var aus := 1.0 if ziel.z < m.z else -1.0
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, 0.0 if aus > 0 else PI), Vector3(m.x, 0, m.z))
	var l := (b.x - a.x) * 0.5
	var d := (b.z - a.z) * 0.5
	_glatt("putz", Vector3(-l, 0, -d), Vector3(l, b.y, d), _hallenton(m.x).darkened(0.25), _hallenton(m.x), 0.0, 2.0)
	_gesims(f, -l, l, -0.05, 0.4, -d - 0.02, d + 0.07, 1.1, STUFE)
	_gesims(f, -l, l, b.y - 0.24, b.y, -d - 0.03, d + 0.08, 1.2)
	var n := 5
	for k in n + 1:
		var u := lerpf(-l + 0.17, l - 0.17, float(k) / n)
		_block(Vector3(u - 0.17, 0.38, -d - 0.03), Vector3(u + 0.17, b.y - 0.22, d + 0.07), MARMOR, MARMOR_HELL, 0.03)
		_block(Vector3(u - 0.22, b.y - 0.42, -d - 0.05), Vector3(u + 0.22, b.y - 0.23, d + 0.1), MARMOR, MARMOR_HELL, 0.03)
		_block(Vector3(u - 0.21, 0.38, -d - 0.05), Vector3(u + 0.21, 0.53, d + 0.1), MARMOR, MARMOR_HELL, 0.03)
		for s: float in [-0.085, 0.0, 0.085]:
			_glatt("matt", Vector3(u + s - 0.016, 0.62, d), Vector3(u + s + 0.016, b.y - 0.52, d + 0.073), MARMOR.darkened(0.24), MARMOR.darkened(0.18))
	f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, 0, d + 0.06))
	for u: float in [-l + 0.3, l * 0.35]:
		_ranke([Vector3(u, 0.05, 0), Vector3(u + 0.15, b.y * 0.5, 0), Vector3(u - 0.1, b.y - 0.1, 0.03)], 0.26, EFEU, 8.0)
	_ranke([Vector3(-l + 0.3, b.y - 0.12, 0.04), Vector3(-l * 0.2, b.y - 0.22, 0.04)], 0.18, EFEU, 7.0, false)
	f.lage = alt


## Eine Halle ist ocker, die andere aus grünem Stein
func _hallenton(_x: float) -> Color:
	return OCKER if (f.lage.origin.x) < 0.0 else GRUENSTEIN


## Offener Torflügel aus Bronze mit Feldern und Nägeln
func _torfluegel(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var d := (b.z - a.z) * 0.5
	_block(Vector3(a.x, 0.03, a.z + 0.012), Vector3(b.x, b.y, b.z - 0.012), BRONZE, BRONZE.lightened(0.3), 0.012)
	var alt := f.lage
	var hb := (b.x - a.x) * 0.5
	for s in 2:
		f.lage = alt * Transform3D(Basis(Vector3.UP, PI * s), Vector3(m.x, 0, m.z)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, d - 0.012))
		for y: Array in [[0.12, 0.8], [0.9, 1.58], [1.68, 2.38]]:
			for x: Array in [[-hb + 0.07, -0.035], [0.035, hb - 0.07]]:
				_block(Vector3(x[0], y[0], -0.02), Vector3(x[1], y[1], 0.016), GOLD.darkened(0.3), GOLD, 0.01)
				_block(Vector3(x[0] + 0.05, y[0] + 0.05, -0.02), Vector3(x[1] - 0.05, y[1] - 0.05, 0.022), BRONZE.darkened(0.12), BRONZE, 0.008)
	f.lage = alt


## Marmorgiebel mit Laubgirlande, Dach aus Bronzeplatten, innen Kassettendecke
func _hallendach(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
	var hin := f.lage
	var l := (b.x - a.x) * 0.5
	var t := (b.z - a.z) * 0.5
	var y := b.y + 0.3
	var hoch := 0.95
	_glatt("matt", Vector3(-l, a.y + 0.07, -t), Vector3(l, y, t), _hallenton(m.x).darkened(0.2), _hallenton(m.x).darkened(0.1), a.y, y)
	var altb := _b.lage
	_b.lage = hin
	_decke(Vector3(-l, a.y + 0.07, -t), Vector3(l, a.y + 0.17, t))
	_b.lage = altb
	for k in 8:
		var x := lerpf(-l + 0.1, l - 0.1, k / 7.0)
		_block(Vector3(x - 0.1, a.y - 0.012, -t + 0.1), Vector3(x + 0.1, a.y + 0.09, t - 0.1), MARMOR, MARMOR, 0.02)
	for z: float in [-0.4, 0.4]:
		_block(Vector3(-l + 0.02, a.y - 0.006, z - 0.09), Vector3(l - 0.02, a.y + 0.09, z + 0.09), MARMOR, MARMOR, 0.02)
	for s: float in [-1.0, 1.0]:
		_gesims(f, -l - 0.1, l + 0.1, a.y - 0.015, y + 0.06, minf(s * t, s * (t + 0.12)), maxf(s * t, s * (t + 0.12)), 1.5)
	for s in 2:
		f.lage = hin * Transform3D(Basis(Vector3.UP, PI * s), Vector3.ZERO)
		_bronzedach(-l - 0.28, l + 0.28, t + 0.34, y + 0.06, hoch, s == 0)
		var x := l + 0.06
		_block(Vector3(l - 0.05, a.y - 0.02, -t - 0.12), Vector3(l + 0.14, y + 0.06, t + 0.12), MARMOR, MARMOR_HELL, 0.03)
		var h := hoch * t / (t + 0.34)
		f.platt("putz", PackedVector3Array([Vector3(x, y, -t), Vector3(x, y, t), Vector3(x, y + hoch - h + 0.06, t), Vector3(x, y + hoch + 0.06, 0), Vector3(x, y + hoch - h + 0.06, -t)]), Vector3.RIGHT, _hallenton(m.x))
		for q: float in [-1.0, 1.0]:
			f.balken("matt", Vector3(x + 0.08, y - 0.02, q * (t + 0.26)), Vector3(x + 0.08, y + hoch - 0.09, 0), 0.2, 0.2, MARMOR, Vector3.RIGHT, 0.03)
		f.lage = f.lage * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0, 0))
		_girlande(Vector3(-0.75, y + 0.36, 0.05), Vector3(0.75, y + 0.36, 0.05), 0.22)
	f.lage = alt


## Eine Dachhälfte aus gefalzten Bronzeplatten, First bei z = 0, Traufe bei z = weit
func _bronzedach(x0: float, x1: float, weit: float, y: float, hoch: float, first: bool) -> void:
	var auf := Vector3(0, hoch, -weit).normalized()
	var n := Vector3(0, weit, hoch).normalized()
	var u := [Vector3(x0, y, weit), Vector3(x1, y, weit), Vector3(x1, y + hoch, 0), Vector3(x0, y + hoch, 0)]
	f.platt("matt", PackedVector3Array(u), -n, MARMOR.darkened(0.2))
	var o := u.map(func(v: Vector3) -> Vector3: return v + n * 0.09)
	f.platt("matt", PackedVector3Array(o), n, PATINA)
	f.platt("matt", PackedVector3Array([u[0], u[1], o[1], o[0]]), -auf, PATINA.darkened(0.15))
	for s: Array in [[0, 3, -1.0], [1, 2, 1.0]]:
		f.platt("matt", PackedVector3Array([u[s[0]], u[s[1]], o[s[1]], o[s[0]]]), Vector3(s[2], 0, 0), PATINA.darkened(0.1))
	var k := maxi(2, roundi((x1 - x0) / 0.62))
	for i in k + 1:
		var x := lerpf(x0 + 0.05, x1 - 0.05, float(i) / k)
		f.balken("matt", Vector3(x, y, weit) + n * 0.1, Vector3(x, y + hoch, 0) + n * 0.1, 0.09, 0.09, PATINA.darkened(0.06), n, 0.02)
	if first:
		f.balken("matt", Vector3(x0 - 0.02, y + hoch + 0.1, 0), Vector3(x1 + 0.02, y + hoch + 0.1, 0), 0.24, 0.16, GOLD.darkened(0.1), Vector3.UP, 0.04)


# --- Rand des Platzes ---

## Sockel, auf dem die Säulenreihen stehen: Marmor mit großen Feldern aus Ocker, Ziegelrot und grünem Stein. Vor ihm sieht man helle Figuren gut.
func _sockelmauer(nr: int) -> void:
	var t := _mauern[nr]
	var l := _halbe[nr]
	f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, nr * 0.009, 0))  # sonst liegen an den Ecken Flächen aufeinander
	_glatt("putz", Vector3(-l, -0.1, -0.5), Vector3(l, 3.3, 0), TERRA.darkened(0.3), TERRA, 0.0, 2.8)
	_gesims(f, -l, l, -0.05, 0.38, -0.05, 0.16, 2.2, STUFE)
	_gesims(f, -l, l, 0.37, 0.62, -0.05, 0.1, 2.6)
	_gesims(f, -l, l, 2.86, 3.14, -0.1, 0.08, 2.6)
	_gesims(f, -l, l, 3.13, 3.62, -0.5, 0.2, 2.2, STUFE)
	var n := _teile(nr)
	for k in n + 1:
		var x := clampf(-l + k * l * 2.0 / n, -l + 0.5, l - 0.5)
		_block(Vector3(x - 0.5, 0.6, -0.05), Vector3(x + 0.5, 2.88, 0.09), MARMOR, MARMOR_HELL, 0.04)
	for k in n:
		var x0 := -l + k * l * 2.0 / n
		var x1 := -l + (k + 1) * l * 2.0 / n
		var m := (x0 + x1) * 0.5
		var hb := (x1 - x0) * 0.5 - 0.72
		var ton: Color = [OCKER, GRUENSTEIN, TERRA, OCKER.darkened(0.12)][(k + nr) % 4]
		_glatt("matt", Vector3(m - hb, 0.86, -0.02), Vector3(m + hb, 2.64, 0.03), ton.darkened(0.22), ton.darkened(0.04), 0.8, 2.6)
		if (k + nr) % 3 != 1:  # Efeu wächst von unten hoch
			var u := m + f.z(-0.5, 0.5) * hb
			_ranke([Vector3(u, 0.05, 0.14), Vector3(u + 0.2, 1.3, 0.05), Vector3(u - 0.15, f.z(2.0, 2.9), 0.05)], 0.34, EFEU, 9.0)
	f.lage = Transform3D.IDENTITY


func _teile(nr: int) -> int:
	return maxi(2, roundi(_halbe[nr] * 2.0 / 3.45))


## Säulenreihe auf dem Sockel, so hoch wie ein Palast. zu: mit Rückwand, Bannern und Attika, sonst frei gegen den Himmel
func _kolonnade(nr: int, x0: float, x1: float, zu: bool) -> void:
	f.lage = _mauern[nr] * Transform3D(Basis.IDENTITY, Vector3(0, nr * 0.009 + (0.002 if x0 < 0.0 else 0.0), 0))
	var n := maxi(1, roundi((x1 - x0 - 1.8) / 3.3))
	var z := -1.35
	var y0 := 3.95
	var y1 := 13.2
	_gesims(f, x0, x1, 3.5, y0, -2.7 if not zu else -5.4, 0.0, 2.6, STUFE)
	for k in n + 1:
		var x := lerpf(x0 + 0.95, x1 - 0.95, float(k) / n)
		_riesensaeule(Vector3(x, y0, z), y1 - y0, 0.62)
		if (k + nr) % 2 == 0:
			_efeusaeule(Vector3(x, y0 + 0.5, z), 0.62, 3.4 + 1.7 * ((k * 2 + nr) % 3))
	for k in n:
		_trog(lerpf(x0 + 0.95, x1 - 0.95, (k + 0.5) / n), y0, -0.62, 0.72, 0.0 if k % 2 else 1.3, Color("e8839a") if k % 2 else Color("fff1c4"))
	var tief := -5.4 if zu else z - 0.95
	_gesims(f, x0, x1, y1, y1 + 0.75, tief, z + 0.85, 3.3)
	_glatt("putz", Vector3(x0 + 0.05, y1 + 0.7, tief + 0.05), Vector3(x1 - 0.05, y1 + 1.65, z + 0.9), OCKER.darkened(0.05), OCKER)
	var m := roundi((x1 - x0) / 1.65)
	for k in m:
		_dreischlitz(lerpf(x0, x1, (k + 0.5) / m), y1 + 0.74, y1 + 1.62, z + 0.9)
	_gesims(f, x0 - 0.2, x1 + 0.2, y1 + 1.6, y1 + 2.15, tief - 0.2, z + 1.35, 2.4, STUFE)
	if not zu:
		f.lage = Transform3D.IDENTITY
		return
	_glatt("putz", Vector3(x0, 3.8, -5.4), Vector3(x1, y1 + 0.1, -5.0), TERRA.darkened(0.35), TERRA.darkened(0.05), 4.0, 11.0)
	for x: float in [x0, x1 - 0.5]:
		_glatt("matt", Vector3(x, 3.9, -5.4), Vector3(x + 0.5, y1 + 0.1, -2.6), MARMOR.darkened(0.1), MARMOR, 4.0, 12.0)
	_glatt("matt", Vector3(x0 + 0.1, y1 + 2.1, -5.2), Vector3(x1 - 0.1, y1 + 4.0, z + 0.7), MARMOR.darkened(0.05), MARMOR.lightened(0.1), y1 + 2, y1 + 4)
	_gesims(f, x0 - 0.1, x1 + 0.1, y1 + 3.95, y1 + 4.4, -5.4, z + 1.0, 2.4, STUFE)
	_prunkbanner(Vector3(lerpf(x0 + 0.95, x1 - 0.95, (floorf(n * 0.5) + 0.5) / n), 12.7, z + 0.1), 1.5, 6.2)
	f.lage = Transform3D.IDENTITY


## Drei senkrechte Marmorstege im Fries
func _dreischlitz(x: float, y0: float, y1: float, z: float) -> void:
	for s: float in [-0.17, 0.0, 0.17]:
		_block(Vector3(x + s - 0.065, y0, z - 0.05), Vector3(x + s + 0.065, y1, z + 0.09), MARMOR, MARMOR_HELL, 0.02)


## Rotes Banner mit Goldsaum, hängt an einer Stange
func _prunkbanner(o: Vector3, breit: float, lang: float) -> void:
	var hb := breit * 0.5
	f.balken("matt", o + Vector3(-hb - 0.35, 0.05, 0), o + Vector3(hb + 0.35, 0.05, 0), 0.12, 0.12, GOLD)
	var n := 6
	for seite: float in [1.0, -1.0]:
		for i in n:
			var y0 := -lang * i / n
			var y1 := -lang * (i + 1) / n
			for k in 3:
				var x0: float = [-hb, -hb + 0.13, hb - 0.13][k]
				var x1: float = [-hb + 0.13, hb - 0.13, hb][k]
				var w0 := 0.1 * sin(i * 1.1 + o.x)
				var w1 := 0.1 * sin((i + 1) * 1.1 + o.x)
				var p := [o + Vector3(x0, y0, w0), o + Vector3(x1, y0, w0), o + Vector3(x1, y1, w1), o + Vector3(x0, y1, w1)]
				f.platt("matt", PackedVector3Array(p.map(func(v: Vector3) -> Vector3: return v + Vector3(0, 0, 0.015 * seite))), Vector3(0, (w1 - w0) * 0.8 * seite, seite).normalized(), GOLD if k != 1 else TUCHROT)
		var u := 0.1 * sin(n * 1.1 + o.x) + 0.015 * seite
		f.tri("matt", o + Vector3(-hb, -lang, u), o + Vector3(hb, -lang, u), o + Vector3(0, -lang - 0.7, u), Vector3(0, 0, seite), Vector3(0, 0, seite), Vector3(0, 0, seite), TUCHROT, TUCHROT, GOLD)


## Haupttempel über dem Platz: breite Freitreppe, acht Säulen, Giebel mit goldenem Schild. Vorn ist +z, o liegt am Fuß der Treppe
func _tempel(o: Vector3) -> void:
	var hin := Transform3D(Basis.IDENTITY, o)
	f.lage = hin
	var yb := 7.6
	var hb := 12.6
	var stufen := 17
	for k in stufen:  # die unteren Stufen verdeckt die Mauer
		_block(Vector3(-hb + 1.6, 2.0, -0.42 * (k + 1)), Vector3(hb - 1.6, 3.0 + k * (yb - 3.0) / (stufen - 1), -0.42 * k), STUFE.darkened(0.16), MARMOR_HELL, 0.045)
	for s: float in [-1.0, 1.0]:  # Wangen
		_block(Vector3(minf(s * (hb - 1.6), s * (hb + 0.4)), 0, -9.0), Vector3(maxf(s * (hb - 1.6), s * (hb + 0.4)), 6.0, -3.0), MARMOR, MARMOR_HELL, 0.06)
		_gesims(f, minf(s * (hb - 1.75), s * (hb + 0.6)), maxf(s * (hb - 1.75), s * (hb + 0.6)), 5.95, 6.4, -9.0, -2.9, 1.2)
	_glatt("matt", Vector3(-hb - 0.4, 0, -30), Vector3(hb + 0.4, yb - 0.3, -7.3), MARMOR.darkened(0.12), MARMOR, 0, yb)
	_gesims(f, -hb - 0.6, hb + 0.6, yb - 0.4, yb, -30.2, -7.0, 2.4)
	var h := 11.8
	for k in 8:
		_riesensaeule(Vector3(lerpf(-hb + 0.6, hb - 0.6, k / 7.0), yb, -8.4), h, 0.86)
	for k in range(1, 6):
		for s: float in [-1.0, 1.0]:
			_riesensaeule(Vector3(s * (hb - 0.6), yb, -8.4 - k * 3.6), h, 0.86, true, 20)
	_glatt("putz", Vector3(-9.2, yb, -29), Vector3(9.2, yb + h, -13), PURPUR.darkened(0.3), PURPUR, yb, yb + 8)
	_block(Vector3(-2.7, yb, -13.1), Vector3(2.7, yb + 8.6, -12.8), MARMOR, MARMOR_HELL, 0.05)
	_glatt("matt", Vector3(-2.1, yb, -12.9), Vector3(2.1, yb + 8.0, -12.74), BRONZE.darkened(0.2), BRONZE, yb, yb + 8)
	for x in 2:
		for y in 4:
			_block(Vector3(-1.95 + x * 2.0, yb + 0.25 + y * 1.92, -12.9), Vector3(-0.05 + x * 2.0, yb + 1.95 + y * 1.92, -12.68), GOLD.darkened(0.25), GOLD, 0.04)
	var ya := yb + h
	_gesims(f, -hb - 0.5, hb + 0.5, ya, ya + 1.0, -30, -7.3, 3.4)
	_glatt("putz", Vector3(-hb - 0.4, ya + 0.95, -29.9), Vector3(hb + 0.4, ya + 2.2, -7.25), OCKER, OCKER)
	for k in 15:
		_dreischlitz(lerpf(-hb + 0.4, hb - 0.4, k / 14.0), ya + 0.98, ya + 2.18, -7.25)
	_gesims(f, -hb - 1.1, hb + 1.1, ya + 2.15, ya + 2.8, -30.5, -6.4, 2.4, STUFE)
	var g := 4.6
	var yg := ya + 2.75
	f.platt("putz", PackedVector3Array([Vector3(-hb - 0.4, yg, -7.4), Vector3(hb + 0.4, yg, -7.4), Vector3(0, yg + g, -7.4)]), Vector3.BACK, PURPUR)
	_schild(Vector3(0, yg + 1.75, -7.4), 1.25)
	for s: float in [-1.0, 1.0]:
		f.balken("matt", Vector3(s * (hb + 1.2), yg + 0.1, -7.0), Vector3(0, yg + g + 0.25, -7.0), 1.1, 0.65, MARMOR, Vector3.BACK, 0.08)
		f.lage = hin * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(0, 0, -18.4))
		_bronzedach(-12.0, 12.0, hb + 1.2, yg, g, s > 0.0)
		f.lage = hin
	f.lage = Transform3D.IDENTITY


## Triumphbogen mit drei Durchgängen, ragt hinter den Startplätzen auf
func _triumphbogen(nr: int) -> void:
	var hin := _mauern[nr] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -4.0))
	f.lage = hin
	var tore := [[0.0, 4.6, 0.0, 10.6, 2.3, "tor"], [-5.4, 2.5, 0.0, 7.4, 1.25, "tor"], [5.4, 2.5, 0.0, 7.4, 1.25, "tor"]]
	_lochwand(-8.3, 8.3, 0, 13.6, 4.4, tore, MARMOR.darkened(0.08), MARMOR.lightened(0.12), MARMOR.darkened(0.12))
	_ton = QUADER
	for t: Array in tore:
		_steinbogen([t[0], t[1] - 0.2, t[2], t[3] - 0.1, t[4] - 0.1, t[5]], 3.4, 4.4, 0.5)  # etwas enger, damit die Steine vor der Wand liegen
	for x: float in [-7.6, -3.2, 3.2, 7.6]:
		_block(Vector3(x - 0.75, 0, 2.1), Vector3(x + 0.75, 4.6, 3.6), STUFE, MARMOR_HELL, 0.05)
		_gesims(f, x - 0.88, x + 0.88, 4.5, 4.85, 2.1, 3.75, 2.0)
		_riesensaeule(Vector3(x, 4.85, 2.9), 7.6, 0.5)
		_block(Vector3(x - 0.7, 12.4, 2.1), Vector3(x + 0.7, 13.9, 3.6), MARMOR, MARMOR_HELL, 0.05)
	for x: float in [-5.4, 5.4]:
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(x, 0, 2.2))
		_feld(1.35, 8.4, 11.6, 2, OCKER)
	f.lage = hin
	_gesims(f, -8.8, 8.8, 13.4, 14.2, -2.7, 2.7, 2.4, STUFE)
	_glatt("matt", Vector3(-8.2, 14.1, -2.2), Vector3(8.2, 18.0, 2.2), MARMOR.darkened(0.04), MARMOR.lightened(0.12), 14, 18)
	_block(Vector3(-4.6, 14.8, 2.0), Vector3(4.6, 17.4, 2.3), GOLD.darkened(0.1), GOLD.lightened(0.2), 0.05)
	_block(Vector3(-4.35, 15.05, 2.0), Vector3(4.35, 17.15, 2.35), PURPUR, PURPUR, 0.02)
	_schild(Vector3(0, 16.1, 2.35), 0.72)
	_gesims(f, -8.7, 8.7, 17.9, 18.6, -2.7, 2.7, 2.4, STUFE)
	f.lage = _mauern[nr]
	for x: float in [-8.95, 8.95]:
		_kuebelzypresse(Vector3(x, 3.6, -0.75), 8.5)
	for x: float in [-5.4, 5.4]:
		_trog(x, 3.6, -0.6, 1.0, 1.7, Color("e8839a"))
	_trog(0.0, 3.6, -0.6, 1.9, 1.5, Color("fff1c4"))
	for x: float in [-7.6, 3.2]:
		_efeusaeule(Vector3(x, 5.4, -1.1), 0.5, 5.0)
	f.lage = Transform3D.IDENTITY
	for x: float in [-6.6, 0.0, 6.6]:
		_koloss(hin * Vector3(x, 18.5, 0.8), hin.basis.z, 2.6 if x == 0.0 else 1.9, "hoplit" if x == 0.0 else "medusa")


## Riesiges Standbild aus Marmor mit Gold, in der Form der Spielfiguren
func _koloss(o: Vector3, schaut: Vector3, g: float, wer: String) -> void:
	var b := Figur.new(GOLD.darkened(0.1), false, wer)
	b.position = o
	b.rotation.y = atan2(schaut.x, schaut.z)
	b.scale = Vector3.ONE * g
	add_child(b)


## Hoher Sockel mit Koloss, steht auf der Mauer
func _denkmal(o: Vector3, schaut: Vector3, g: float, wer: String) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, atan2(schaut.x, schaut.z)), o)
	_block(Vector3(-1.7, 0, -1.7), Vector3(1.7, 4.3, 1.7), STUFE, MARMOR_HELL, 0.05)
	_block(Vector3(-1.45, 4.2, -1.45), Vector3(1.45, 6.7, 1.45), MARMOR, MARMOR_HELL, 0.05)
	_gesims(f, -1.75, 1.75, 6.6, 7.1, -1.75, 1.75, 1.8, STUFE)
	for q: float in [0.0, PI * 0.5, -PI * 0.5]:
		var alt := f.lage
		f.lage = alt * Transform3D(Basis(Vector3.UP, q), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.45))
		_feld(1.1, 4.55, 6.4, 0, OCKER)
		f.lage = alt
	_koloss(o + Vector3(0, 7.05, 0), schaut, g, wer)
	f.lage = Transform3D.IDENTITY


## Siegessäule mit umlaufendem Goldband, oben ein Koloss
func _siegessaeule(o: Vector3, schaut: Vector3) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, atan2(schaut.x, schaut.z)), o)
	_block(Vector3(-2.6, 0, -2.6), Vector3(2.6, 5.4, 2.6), STUFE, MARMOR_HELL, 0.06)
	_gesims(f, -2.9, 2.9, 5.3, 6.0, -2.9, 2.9, 2.0)
	f.dreh("matt", [Vector2(2.1, 6.0), Vector2(2.2, 6.4), Vector2(1.9, 6.8), Vector2(1.6, 7.0), Vector2(1.45, 24.0), Vector2(1.7, 24.4), Vector2(2.1, 25.0)], 24, [MARMOR, MARMOR_HELL, MARMOR, MARMOR.lightened(0.1), MARMOR, MARMOR_HELL])
	_block(Vector3(-2.2, 25, -2.2), Vector3(2.2, 25.7, 2.2), STUFE, MARMOR_HELL, 0.06)
	var n := 150
	for k in n:  # Band in neun Windungen
		var p := []
		for i in 2:
			var w := TAU * 8.0 * (k + i) / n
			var y := 7.6 + 15.2 * (k + i) / n
			var r := lerpf(1.6, 1.45, (y - 7.0) / 17.0) + 0.07
			p.append(Vector3(cos(w) * r, y, sin(w) * r))
		var aus := Vector3(p[0].x, 0, p[0].z).normalized()
		f.platt("matt", PackedVector3Array([p[0], p[1], p[1] + Vector3(0, 0.55, 0), p[0] + Vector3(0, 0.55, 0)]), aus, GOLD.darkened(0.12 if k % 3 else 0.32))
		f.platt("matt", PackedVector3Array([p[0], p[1], p[1] - aus * 0.12, p[0] - aus * 0.12]), Vector3.DOWN, GOLD.darkened(0.4))
	f.lage = Transform3D.IDENTITY
	_koloss(o + Vector3(0, 25.7, 0), schaut, 2.7, "hoplit")


func _umgebung() -> void:
	_rauschen.seed = 5
	_rauschen.frequency = 0.11
	f.biegen = Callable()
	f.lage = Transform3D.IDENTITY
	for i in _mauern.size():
		_sockelmauer(i)
	# Reihenfolge der Mauern in den Daten: Nord, Ost, Südost, Süd, Südwest, West
	_kolonnade(0, -24.6, -15.2, true)
	_kolonnade(0, 15.2, 24.6, true)
	_kolonnade(3, -17.4, 17.4, false)
	for i: int in [1, 5]:
		for s: float in [-1.0, 1.0]:
			_kolonnade(i, minf(s * 9.3, s * (_halbe[i] + 0.2)), maxf(s * 9.3, s * (_halbe[i] + 0.2)), true)
		_triumphbogen(i)
	_tempel(Vector3(0, 0, -17.2))
	for s: float in [-1.0, 1.0]:  # Eckturm schließt die Lücke zwischen zwei Säulenreihen
		var x0 := minf(s * 24.9, s * 30.0)
		_glatt("matt", Vector3(x0, 3.0, -22.1), Vector3(x0 + 5.1, 18.2, -17.0), MARMOR.darkened(0.1), MARMOR, 4.0, 17.0)
		_gesims(f, x0 - 0.3, x0 + 5.4, 18.1, 18.8, -22.4, -16.7, 2.4, STUFE)
	for s: float in [-1.0, 1.0]:
		_denkmal(Vector3(s * 13.0, 0, -18.3), Vector3(-s * 0.35, 0, 1), 4.0, "hoplit" if s < 0 else "medusa")
		_siegessaeule(Vector3(s * 25.5, 0, 17.6), Vector3(-s, 0, -1))
	f.lage = _mauern[0]
	for x: float in [-9.6, -4.8, 0.0, 4.8, 9.6]:  # Lorbeer am Fuß der Freitreppe
		_trog(x, 3.6, -0.6, 1.0, 1.6, Color("fff1c4") if absf(x) > 5.0 else Color("e8839a"))
	for x: float in [-11.0, 11.0]:
		_kuebelzypresse(Vector3(x, 3.6, -0.75), 5.0)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[-3.4, 22, 14], [3.4, 22, 14.5], [-10, 22.5, 15], [10, 22.5, 14], [-16.5, 23, 15], [16.5, 23, 15], [-31, 13, 15], [31, 13, 15], [-14.6, -27.5, 22], [14.6, -27.5, 22], [-34, -5, 13], [34, 5, 13]]:
		_baum_spitz(f, Vector3(q[0], 0, q[1]), q[2])
	for q: Array in [[-6.8, 24, 1.5], [6.8, 24, 1.55], [0, 25, 1.6], [-13.5, 25, 1.5], [13.5, 25, 1.5], [-34, 1, 1.15], [34, -1, 1.15]]:
		_pinie_rund(f, Vector3(q[0], 0, q[1]), q[2])
	_pflaster()
	_saum(["wand", "rmauer", "trommel", "altar", "hallenwand"], HALMGRUEN, Color("fff1c4"), 0.55)
	_fugengras()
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


## Alte Marmor- und Tuffplatten im wilden Verband, in der Mitte ein Rund aus rotem Porphyr. Viele sind gesprungen, manchen
## fehlt eine Ecke, keine liegt ganz gerade. Fugen und Risse sind schmal und flach, gelaufen wird auf der glatten Ebene y = 0.
func _pflaster() -> void:
	var zelle := 0.7
	var nx := 72
	var nz := 48
	var pkt := {}  # verschobenes Raster: Nachbarn teilen sich die Ecken, so bleiben die Fugen überall gleich schmal
	for x in nx + 1:
		for z in nz + 1:
			pkt[Vector2i(x, z)] = Vector2(x - nx * 0.5 + f.z(-0.07, 0.07), z - nz * 0.5 + f.z(-0.07, 0.07)) * zelle
	var belegt := {}
	var formen := [Vector2i(3, 2), Vector2i(2, 3), Vector2i(4, 2), Vector2i(3, 3), Vector2i(2, 2), Vector2i(4, 3), Vector2i(2, 4), Vector2i(3, 2)]
	var rest := [Vector2i(2, 2), Vector2i(3, 1), Vector2i(1, 3), Vector2i(2, 1), Vector2i(1, 2), Vector2i(1, 1)]
	for z in nz:
		for x in nx:
			if belegt.has(Vector2i(x, z)):
				continue
			var i := wuerfel(formen.size())
			var liste: Array = [formen[i], formen[(i + 3) % formen.size()], formen[(i + 5) % formen.size()]] + rest
			for g: Vector2i in liste:
				if _passt(belegt, x, z, g, nx, nz):
					_steinplatte(pkt, x, z, g)
					break


## Passt eine Platte der Größe g hierher? Wenn ja, ist der Platz danach belegt.
func _passt(belegt: Dictionary, x: int, z: int, g: Vector2i, nx: int, nz: int) -> bool:
	if x + g.x > nx or z + g.y > nz:
		return false
	for u in g.x:
		for v in g.y:
			if belegt.has(Vector2i(x + u, z + v)):
				return false
	for u in g.x:
		for v in g.y:
			belegt[Vector2i(x + u, z + v)] = true
	return true


func _steinplatte(pkt: Dictionary, x: int, z: int, g: Vector2i) -> void:
	var q := PackedVector2Array()
	for u in g.x:
		q.append(pkt[Vector2i(x + u, z)])
	for v in g.y:
		q.append(pkt[Vector2i(x + g.x, z + v)])
	for u in g.x:
		q.append(pkt[Vector2i(x + g.x - u, z + g.y)])
	for v in g.y:
		q.append(pkt[Vector2i(x, z + g.y - v)])
	var o := (q[0] + q[g.x + g.y]) * 0.5
	var rand := _zum_rand(Vector3(o.x, 0, o.y))
	var rau := _rauschen.get_noise_2d(o.x * 1.4, o.y * 1.4)
	if rand < 0.75 + rau * 1.5:  # am Rand bricht das Pflaster auf
		return
	var weg := Vector2(o.x, o.y + 0.35).length()
	var ton := PLATTE.lerp(PLATTE_HELL, f.z(0, 1.0)).darkened(f.z(0, 0.1))
	if f.wuerfel.randf() < 0.1:
		ton = ton.lerp(Color("b98f88"), 0.6)
	if weg < 4.6:
		ton = PORPHYR.lerp(PLATTE, f.z(0.0, 0.35))
	elif weg < 5.9 or absf(absf(o.x) - 14.8) < 0.85:
		ton = Color("eed6b4").darkened(f.z(0, 0.1))
	ton = ton.lerp(Color("93a052"), clampf(maxf(0.42 - rand * 0.16, rau * 0.3), 0.0, 0.42) * f.z(0.3, 1.0))  # bemoost
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		_fugen.append([Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y)])
	var hoch := f.z(-0.01, 0.016)
	var stuecke := [q]
	if g.x * g.y >= 4 and f.wuerfel.randf() < 0.78:
		stuecke = _spalte(q, wuerfel(3) if g.x * g.y > 5 else wuerfel(2))
	for n in stuecke.size():
		# Letztes Stück ist oft eine abgebrochene Ecke, manchmal fehlt sie ganz und Erde und Gras kommen durch
		if n > 0 and n == stuecke.size() - 1 and _flaeche(stuecke[n]) < 0.34 and f.wuerfel.randf() < 0.6:
			_loch(stuecke[n])
			continue
		_bruchstueck(stuecke[n], hoch + (f.z(-0.012, 0.008) if n else 0.0), ton.darkened(f.z(0.0, 0.1) if n else 0.0))


## Zerbricht eine Platte: mehr Risse quer hindurch, am Ende bricht eine Ecke ab
func _spalte(q: PackedVector2Array, risse: int) -> Array:
	var teile := [q]
	for k in risse:
		teile.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return _flaeche(a) > _flaeche(b))
		var t: PackedVector2Array = teile.pop_front()
		var m := _mitte(t) + Vector2(f.z(-0.22, 0.22), f.z(-0.22, 0.22))
		var lang := Vector2.ZERO  # quer zur längsten Ausdehnung
		for p in t:
			if (p - m).length() > lang.length():
				lang = p - m
		var n := lang.normalized().rotated(f.z(-0.5, 0.5))
		teile.append_array([_halb(t, m, n), _halb(t, m, -n)])
	if f.wuerfel.randf() < 0.75:
		teile.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return _flaeche(a) > _flaeche(b))
		var t: PackedVector2Array = teile.pop_front()
		var mitte := _mitte(t)
		var ecke := t[0]
		for p in t:
			if (p - mitte).length() * f.z(0.8, 1.0) > (ecke - mitte).length():
				ecke = p
		var n := (ecke - mitte).normalized().rotated(f.z(-0.35, 0.35))
		var m := ecke.lerp(mitte, f.z(0.28, 0.55))
		teile.append_array([_halb(t, m, -n), _halb(t, m, n)])
	return teile


static func _mitte(q: PackedVector2Array) -> Vector2:
	var m := Vector2.ZERO
	for p in q:
		m += p / q.size()
	return m


static func _flaeche(q: PackedVector2Array) -> float:
	var fl := 0.0
	for i in q.size():
		fl += q[i].cross(q[(i + 1) % q.size()]) * 0.5
	return absf(fl)


## Fehlende Ecke: ein paar Splitter, ganz selten ein Büschel Gras
func _loch(q: PackedVector2Array) -> void:
	var m := _mitte(q)
	for k in 3:
		var p := m.lerp(q[wuerfel(q.size())], f.z(0.1, 0.6))
		var r := f.z(0.05, 0.1)
		var w := f.z(0, TAU)
		var stein := PackedVector2Array()
		for e in 5:
			stein.append(p + Vector2.from_angle(w + TAU * e / 5.0) * r * f.z(0.7, 1.2))
		_bruchstueck(stein, f.z(-0.016, 0.0), PLATTE.darkened(f.z(0.0, 0.15)), 0.004)
	for k in 2 if f.wuerfel.randf() < 0.2 else 0:
		var p := m.lerp(q[wuerfel(q.size())], f.z(0.0, 0.5))
		if _platz(Vector3(p.x, 0, p.y), 0.05):
			f.grasbueschel("blatt", Vector3(p.x, 0, p.y), 5, f.z(0.09, 0.16), 0.07, HALMGRUEN[0], HALMGRUEN[1])


## Niedriges Gras und Klee in den Fugen dicht an Mauern und Sockeln. Wo viel gelaufen wird, wächst nichts. Bleibt unter Knöchelhöhe, damit es keine Sicht nimmt
func _fugengras() -> void:
	for fuge in _fugen:
		var a: Vector3 = fuge[0]
		var b: Vector3 = fuge[1]
		var n := ceili(a.distance_to(b) / 0.11)
		for i in n:
			var o := a.lerp(b, (i + f.z(0.1, 0.9)) / n) + Vector3(f.z(-0.03, 0.03), 0, f.z(-0.03, 0.03))
			var dicht := _rauschen.get_noise_2d(o.x * 2.2 + 40.0, o.z * 2.2) + clampf(0.35 - _zum_rand(o) * 0.12, 0.0, 0.3)
			if (_zum_rand(o) > 1.5 and _platz(o, 0.4)) or dicht < 0.05 + f.z(0.0, 0.12) or not _platz(o, 0.05):
				continue
			if i % 3:
				f.grasbueschel("blatt", o, 5, f.z(0.09, 0.12) + minf(dicht, 0.4) * 0.2, 0.05, HALMGRUEN[0], HALMGRUEN[1])
			else:
				for k in 4:
					var w := k * 1.6 + i
					var d := Vector3(cos(w), 0.3, sin(w)).normalized()
					var c := HALMGRUEN[2].lerp(HALMGRUEN[1], f.z(0.0, 0.5))
					f.blatt_klein("blatt", o + Vector3(0, 0.025, 0), d, Vector3.UP, f.z(0.08, 0.13), 0.08, c.darkened(0.2), c)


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


## Ein Stück Platte: Kanten ausgebrochen, Oberfläche leicht gekippt und in flachen Facetten
func _bruchstueck(q: PackedVector2Array, hoch: float, ton: Color, klein := 0.03) -> void:
	if q.size() < 3 or _flaeche(q) < klein:
		return
	var m := _mitte(q)
	var rand := PackedVector2Array()
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var n := maxi(1, roundi(a.distance_to(b) / 0.42))
		for k in n:
			var p := a.lerp(b, (k + (f.z(-0.25, 0.25) if k else 0.0)) / n)
			var tief := f.z(0.05, 0.09) if klein > 0.01 and f.wuerfel.randf() < 0.07 else f.z(0.006, 0.02 if k == 0 else 0.014)  # hier und da ausgeschlagen
			rand.append(p + (m - p).normalized() * tief)
	var kipp := Vector2(f.z(-0.015, 0.015), f.z(-0.015, 0.015))
	var oben := PackedVector3Array()
	var unten := PackedVector3Array()
	for p in rand:
		var i := p + (m - p).normalized() * f.z(0.012, 0.026)
		oben.append(Vector3(i.x, clampf(hoch + kipp.dot(i - m) + f.z(-0.01, 0.006), -0.02, 0.03), i.y))
		unten.append(Vector3(p.x, -0.05, p.y))
	var g := Vector3(m.x, minf(hoch + f.z(-0.006, 0.008), 0.032), m.y)
	for i in rand.size():
		var j := (i + 1) % rand.size()
		var n := (oben[i] - g).cross(oben[j] - g).normalized()
		if n.y < 0.0:
			n = -n
		n = n.lerp(Vector3.UP, 0.5).normalized()  # sonst sieht man einen Stern
		var c := ton.darkened(f.z(0.0, 0.012))
		f.tri("matt", g, oben[i], oben[j], n, n, n, c, c, c)
		var aus := Vector3(rand[i].x + rand[j].x - 2.0 * m.x, 0, rand[i].y + rand[j].y - 2.0 * m.y).normalized()
		f.platt("matt", PackedVector3Array([unten[i], unten[j], oben[j], oben[i]]), (aus + Vector3.UP * 0.8).normalized(), ton.darkened(0.24))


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
		c.a = clampf((g * 0.55 + smoothstep(2.6, 0.2, rand) * 0.64) if innen else 0.75 + g * 0.8, 0.0, 1.0)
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
