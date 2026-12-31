extends "res://grafik/orte/werft.gd"
## Neapolis: über den Dächern eines reichen Viertels am Golf. Terrassen, Ziegelschrägen, ein Durchgang unter dem Balkonhaus,
## ein Holzsteg an der Rückseite und ein Haus mit Galerie, durch das man läuft.
## q(px, y, py): Maße des Grundrisses, ein Schritt = 0,175 m. Die Kästen schreibt karte.py mit denselben Zahlen.

const Stadt := preload("res://grafik/orte/rom_stadt.gd")
const S := 0.175
const ROTPUTZ := Color("b4452f")
const CREME := Color("f6e6c8")
const ROSA := Color("eab08e")
const HELLBLAU := Color("a9cbd0")
const TONE: Array[Color] = [Color("dc6c3e"), Color("c9573a"), Color("e58a56"), Color("b9583c"), Color("d9966a")]
const BRICK: Array[Color] = [Color("b5603f"), Color("cc7a52"), Color("e0a078")]


static func q(px: float, y: float, py: float) -> Vector3:
	return Vector3((px - 294.0) * S, y, (py - 172.0) * S)


func _stoffe() -> void:
	super._stoffe()
	f = Weitform.new()
	fern = Weitform.new()


func _stimmung() -> Dictionary:
	return {"hoch": -46.0, "seite": 118.0, "sonne": "a4b4ff", "kraft": 0.5, "schatten": "6c88de", "umlicht": 0.7, "nebel": "6a7ab4", "nebel_ab": 60.0, "nebel_bis": 420.0,
		"himmel": {"oben": "1c2f6c", "mitte": "4c6cb4", "rand": "a9a4cc", "schein": "ffb488", "schein_eng": 5.0, "bedeckt": 0.3, "wolke_tief": "46558f", "wolke_hell": "d8a0b0", "sterne": 0.8}}


func _kasten(_art: String, _a: Vector3, _b2: Vector3, _i: int) -> void:
	pass


var _dachton := Color(0, 0, 0, 0)  # jedes Dach ist anders verwittert


## Viereck, fein genug geteilt, dass es sich mit den Wänden krümmt
func _blatt4(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ca: Color, cd := Color.TRANSPARENT, id := "matt") -> void:
	var o := ca if cd.a == 0.0 else cd
	var nu := clampi(ceili(a.distance_to(b) / 0.8), 1, 60)
	var nv := clampi(ceili(a.distance_to(d) / 0.8), 1, 40)
	var p := func(i: int, k: int) -> Vector3: return a.lerp(b, float(i) / nu).lerp(d.lerp(c, float(i) / nu), float(k) / nv)
	for k in nv:
		var c0 := ca.lerp(o, float(k) / nv)
		var c1 := ca.lerp(o, float(k + 1) / nv)
		for i in nu:
			f.tri(id, p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), n, n, n, c0, c0, c1)
			f.tri(id, p.call(i, k), p.call(i + 1, k + 1), p.call(i, k + 1), n, n, n, c0, c1, c1)


func _glatt(id: String, a: Vector3, b: Vector3, unten: Color, oben: Color, y0 := 0.0, y1 := 2.7) -> void:
	if not f.biegen.is_valid() or maxf(maxf(b.x - a.x, b.z - a.z), b.y - a.y) < 1.2:
		super._glatt(id, a, b, unten, oben, y0, y1)
		return
	var c0 := unten.lerp(oben, clampf(inverse_lerp(y0, y1, a.y), 0.0, 1.0))
	var c1 := unten.lerp(oben, clampf(inverse_lerp(y0, y1, b.y), 0.0, 1.0))
	for w: Array in [[a.x, a.z, b.x, a.z, Vector3.FORWARD], [a.x, b.z, b.x, b.z, Vector3.BACK], [a.x, a.z, a.x, b.z, Vector3.LEFT], [b.x, a.z, b.x, b.z, Vector3.RIGHT]]:
		_blatt4(Vector3(w[0], a.y, w[1]), Vector3(w[2], a.y, w[3]), Vector3(w[2], b.y, w[3]), Vector3(w[0], b.y, w[1]), w[4], c0, c1, id)
	_blatt4(Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), b, Vector3(a.x, b.y, b.z), Vector3.UP, c1, c1, id)
	_blatt4(a, Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), Vector3.DOWN, c0, c0, id)


func _dunkel(l: Array) -> void:
	var hin := f.lage
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.03))
	if _bewohnt(Vector3(l[0], l[2], 0)):
		_leuchtglas(l[0], l[1] * 0.5, l[2], l[3], 0.104)
	else:
		super._dunkel(l)
	f.lage = hin


## Ob in einem Fenster Licht brennt, hängt nur vom Ort ab. So bleibt alles, was gewürfelt wird, an seinem Platz.
func _bewohnt(o: Vector3) -> bool:
	var p := f.lage * o
	return absf(fmod(sin(p.x * 12.9 + p.y * 37.7 + p.z * 78.2) * 437.58, 1.0)) < 0.62


## Erleuchtetes Fenster: unten hell von der Lampe auf dem Tisch, oben dunkler
func _leuchtglas(x: float, hb: float, u: float, o: float, z: float) -> void:
	var tief := Color("c8601f", 0.0)
	var hell := Color("ffc56a", 0.0)
	var m := lerpf(u, o, 0.4)
	for q: Array in [[u, m, hell.darkened(0.12), hell], [m, o, hell, tief]]:
		var p := [Vector3(x - hb, q[0], z), Vector3(x + hb, q[0], z), Vector3(x + hb, q[1], z), Vector3(x - hb, q[1], z)]
		f.tri("glut", p[0], p[1], p[2], Vector3.BACK, Vector3.BACK, Vector3.BACK, q[2], q[2], q[3])
		f.tri("glut", p[0], p[2], p[3], Vector3.BACK, Vector3.BACK, Vector3.BACK, q[2], q[3], q[3])


## Laterne aus Bronzestäben, hängt an ihrem Haken bei o
func _laterne(o: Vector3) -> void:
	var bronze := Color("8a6238")
	f.lage = Transform3D(Basis.IDENTITY, o)
	f.rohr("matt", [Vector3.ZERO, Vector3(0, -0.24, 0)], [0.014, 0.014], 5, SEIL, SEIL)
	f.dreh("matt", [Vector2(0.2, -0.42), Vector2(0.16, -0.36), Vector2(0.07, -0.26), Vector2(0.0, -0.23)], 8, [bronze.lightened(0.15), bronze, bronze.darkened(0.1)])
	f.dreh("matt", [Vector2(0.02, -0.86), Vector2(0.15, -0.84), Vector2(0.17, -0.78), Vector2(0.02, -0.78)], 8, [bronze.darkened(0.2), bronze, bronze.lightened(0.2)])
	f.dreh("glut", [Vector2(0.1, -0.78), Vector2(0.14, -0.62), Vector2(0.11, -0.42)], 8, [Color("ffd27a", 0.0), Color("ff9a38", 0.0)])
	for k in 6:
		var w := TAU * k / 6.0
		f.rohr("matt", [Vector3(cos(w) * 0.155, -0.8, sin(w) * 0.155), Vector3(cos(w) * 0.155, -0.4, sin(w) * 0.155)], [0.013, 0.013], 4, bronze, bronze.lightened(0.15))
	f.lage = Transform3D.IDENTITY


## Laternen an einem Seil hoch über den Köpfen. Nur die mittlere leuchtet wirklich, das spart Rechenzeit.
func _laternenseil(a: Vector3, b: Vector3, zahl: int) -> void:
	f.lage = Transform3D.IDENTITY
	var p := func(u: float) -> Vector3: return a.lerp(b, u) - Vector3(0, a.distance_to(b) * 0.16 * u * (1.0 - u), 0)
	for i in 12:
		f.rohr("matt", [p.call(i / 12.0), p.call((i + 1) / 12.0)], [0.016, 0.016], 4, SEIL, SEIL)
	for k in zahl:
		_laterne(p.call((k + 0.5) / zahl))
	_lampe(p.call(0.5) - Vector3(0, 1.0, 0), "ffa552", 12.0, 4.5)


# --- Dach aus einzelnen Tonziegeln ---

## Dachfläche: a, b am First, t irgendwo auf der Traufe unter a. Flache Ziegel, auf den Fugen halbrunde.
func _ziegelflaeche(a: Vector3, b: Vector3, t: Vector3, alt_ := 0.12, unten := true) -> void:
	var d := (t - a).normalized()
	var n := (b - a).cross(d).normalized()
	n = n if n.y > 0.0 else -n
	var x := n.cross(d).normalized()
	if x.dot(b - a) < 0.0:
		var w := b - a
		a = b
		b = a - w
	var breit := a.distance_to(b)
	var lang := (t - a).dot(d) if (t - a).dot(d) > 0.0 else a.distance_to(t)
	lang = absf((t - b).dot(d)) if absf((t - a).dot(x)) > breit * 0.5 else absf((t - a).dot(d))
	var hin := f.lage * Transform3D(Basis(x, n, d), a)
	var vorher := f.lage
	f.lage = hin
	_blatt4(Vector3(0, -0.07, 0), Vector3(breit, -0.07, 0), Vector3(breit, -0.07, lang), Vector3(0, -0.07, lang), Vector3.UP, LEHM_TIEF.darkened(0.25))
	if unten:
		_blatt4(Vector3(0, -0.11, 0), Vector3(breit, -0.11, 0), Vector3(breit, -0.11, lang), Vector3(0, -0.11, lang), Vector3.DOWN, HOLZ.darkened(0.2))
	if unten:  # Bretter schließen die Ränder, sonst sähe man von der Seite zwischen die Ziegel
		var zufall := f.wuerfel.state
		var teile := maxi(1, roundi(lang / 1.6))
		var v := 0.007 if d.x + d.z > 0.0 else 0.0  # am First treffen sich zwei Bretter
		for x0: float in [-0.03 - v, breit - 0.03 + v]:
			for k in teile:
				_block(Vector3(x0, -0.15, lang * k / teile), Vector3(x0 + 0.06, 0.1, lang * (k + 1) / teile - 0.004), HOLZ.darkened(f.z(0, 0.12)), HOLZ, 0.01)
		teile = maxi(1, roundi(breit / 2.0))
		for k in teile:
			_block(Vector3(breit * k / teile, -0.13, lang - 0.03), Vector3(breit * (k + 1) / teile - 0.004, 0.045, lang + 0.02), HOLZ.darkened(f.z(0, 0.12)), HOLZ, 0.01)
		f.wuerfel.state = zufall
		# Unterseite der überstehenden Ziegel, sonst sähe man von unten durch sie hindurch in den Himmel
		for r: Array in [[-0.16, breit + 0.16, lang + 0.01, lang + 0.13], [-0.16, 0.0, 0.0, lang + 0.01], [breit, breit + 0.16, 0.0, lang + 0.01]]:
			_blatt4(Vector3(r[0], 0.012, r[2]), Vector3(r[1], 0.012, r[2]), Vector3(r[1], 0.012, r[3]), Vector3(r[0], 0.012, r[3]), Vector3.DOWN, HOLZ.darkened(0.3))
		# und aufrecht unter den Rändern der Ziegel, gegen den Spalt schräg von unten
		_blatt4(Vector3(-0.07, 0.01, lang + 0.06), Vector3(breit + 0.07, 0.01, lang + 0.06), Vector3(breit + 0.07, 0.07, lang + 0.06), Vector3(-0.07, 0.07, lang + 0.06), Vector3.BACK, HOLZ.darkened(0.3))
		for s: Array in [[-0.075, Vector3.LEFT], [breit + 0.075, Vector3.RIGHT]]:
			_blatt4(Vector3(s[0], 0.01, 0.0), Vector3(s[0], 0.01, lang + 0.05), Vector3(s[0], 0.09, lang + 0.05), Vector3(s[0], 0.09, 0.0), s[1], LEHM_TIEF)
	var sp := maxi(1, roundi(breit / 0.62))
	var re := maxi(1, roundi(lang / 0.66))
	var w0 := breit / sp
	var l0 := lang / re
	for i in sp + 1:
		var schief := f.z(-0.02, 0.02)
		for k in re:
			var c: Color = TONE[wuerfel(5)].lerp(TONE[0], 0.45).darkened(f.z(0, 0.1)).lerp(_dachton, _dachton.a * 0.5)
			var los := f.wuerfel.randf()
			if los < alt_:
				c = c.lerp(Color("9a9a5c"), f.z(0.25, 0.6))  # bemoost
			elif los < alt_ * 1.8:
				c = c.lerp(Color("cdb79c"), f.z(0.3, 0.6))  # ausgeblichen
			var o := Vector3(i * w0, 0, k * l0)
			if i < sp:
				f.lage = hin * Transform3D(Basis(Vector3.RIGHT, -0.075) * Basis(Vector3.UP, f.z(-0.022, 0.022)), o + Vector3(w0 * 0.5, -0.01 + f.z(0, 0.015), 0))
				_flachziegel(w0 * 0.5 - 0.01, l0 + 0.07 + f.z(0, 0.05), c)
			if f.wuerfel.randf() < 0.012 and k > 0:
				continue
			f.lage = hin * Transform3D(Basis(Vector3.RIGHT, -0.085) * Basis(Vector3.UP, f.z(-0.05, 0.05)), o + Vector3(schief + f.z(-0.012, 0.012), 0.02, 0))
			_halbrohr(f.z(0.085, 0.1), f.z(0.115, 0.14), -0.03, l0 + 0.06 + f.z(-0.02, 0.05), TONE[wuerfel(5)].lerp(c, 0.5).darkened(f.z(0, 0.08)))
	f.lage = vorher


## Nur was man sieht: Oberseite, gebrochene Kante und Stirn. Die Seiten decken die Rundziegel zu.
func _flachziegel(b: float, l: float, c: Color) -> void:
	var s := f.z(-0.02, 0.02)
	var p := [Vector3(-b, 0.03, -0.05), Vector3(b, 0.03, -0.05), Vector3(b, 0.03, l - 0.018 + s), Vector3(-b, 0.03, l - 0.018 - s)]
	f.platt("matt", PackedVector3Array(p), Vector3.UP, c)
	var u := [p[3], p[2], Vector3(b, 0.012, l + s), Vector3(-b, 0.012, l - s)]
	f.platt("matt", PackedVector3Array(u), Vector3(0, 0.7, 0.7), c.lightened(0.1))
	f.platt("matt", PackedVector3Array([u[3], u[2], Vector3(b, -0.035, l + s), Vector3(-b, -0.035, l - s)]), Vector3.BACK, c.darkened(0.08))


func _halbrohr(r0: float, r1: float, z0: float, z1: float, c: Color) -> void:
	for k in 5:
		var w := [PI * k / 5.0, PI * (k + 1) / 5.0]
		var p := []
		var nn := []
		for e: Array in [[w[0], r0, z0], [w[1], r0, z0], [w[1], r1, z1], [w[0], r1, z1]]:
			nn.append(Vector3(cos(e[0]), sin(e[0]), 0.05).normalized())
			p.append(Vector3(cos(e[0]) * e[1], sin(e[0]) * e[1], e[2]))
		var h := c.lightened(0.06) if k == 2 else c
		f.tri("matt", p[0], p[1], p[2], nn[0], nn[1], nn[2], h, h, h)
		f.tri("matt", p[0], p[2], p[3], nn[0], nn[2], nn[3], h, h, h)
		var s := [p[3], p[2], Vector3(p[2].x * 0.72, p[2].y * 0.72, z1), Vector3(p[3].x * 0.72, p[3].y * 0.72, z1)]
		f.platt("matt", PackedVector3Array(s), Vector3.BACK, c.lightened(0.12))
		f.platt("matt", PackedVector3Array([s[3], s[2], Vector3(0, 0, z1 - 0.02)]), Vector3.BACK, c.darkened(0.62))


## First oder Grat aus dicken Halbschalen
func _first(a: Vector3, b: Vector3, r := 0.17) -> void:
	var d := (b - a).normalized()
	var x := Vector3.UP.cross(d).normalized()
	var n := maxi(1, roundi(a.distance_to(b) / 0.62))
	var alt := f.lage
	var kern := range(n + 1).map(func(i: int) -> Vector3: return a.lerp(b, float(i) / n) + d * (0.03 if i == 0 else (-0.03 if i == n else 0.0)) - Vector3(0, 0.03, 0))
	f.rohr("matt", kern, kern.map(func(_p: Vector3) -> float: return r * 0.8), 8, LEHM_TIEF, LEHM_TIEF)  # Mörtel füllt die Firstziegel, sonst sähe man darunter hindurch. In Stücken, damit er sich mitbiegt
	for e: Array in [[kern[0], -d], [kern[n], d]]:  # beide Enden zu
		f.platt("matt", PackedVector3Array(range(10).map(func(k: int) -> Vector3: return e[0] + (x * cos(TAU * k / 10.0) + d.cross(x) * sin(TAU * k / 10.0)) * r * 0.82)), e[1], LEHM_TIEF)
	for i in n:
		f.lage = alt * Transform3D(Basis(x, d.cross(x), d) * Basis(Vector3.UP, f.z(-0.04, 0.04)), a.lerp(b, float(i) / n) + Vector3(0, f.z(0, 0.02), 0))
		_halbrohr(r * 0.86, r * f.z(1.0, 1.14), -0.03, a.distance_to(b) / n + 0.05, TONE[wuerfel(5)].darkened(f.z(0.03, 0.14)))
	f.lage = alt


## Sparrenköpfe unter einer Traufe von a nach b, d zeigt nach außen
func _sparren(a: Vector3, b: Vector3, d: Vector3) -> void:
	var n := maxi(2, roundi(a.distance_to(b) / 0.8))
	for i in n:
		var o := a.lerp(b, (i + 0.5) / n) + Vector3(0, f.z(-0.02, 0.02), 0)
		f.balken("matt", o - d * 0.5, o + d * f.z(0.0, 0.06), 0.13, 0.15, HOLZ.darkened(f.z(0, 0.2)), Vector3.UP, 0.03)


# --- Wände ---

## Bemalter Sockelputz aus dicken, ungleichen Stücken. Hier und da fehlt eines, dahinter sitzt Ziegelwerk.
func _farbsockel(x0: float, x1: float, y0: float, y1: float, farbe: Color, frei: Array = []) -> void:
	var stand := _stand()
	var x := x0
	while x < x1 - 0.05:
		var e := x + f.z(0.5, 1.5)
		if x1 - e < 0.4:
			e = x1
		var a := x
		x = e
		for l: Array in frei:
			if e > l[0] - l[1] * 0.5 and a < l[0] + l[1] * 0.5:
				if a < l[0] - l[1] * 0.5 - 0.1:
					e = l[0] - l[1] * 0.5
				elif e > l[0] + l[1] * 0.5 + 0.1:
					a = l[0] + l[1] * 0.5
				else:
					e = a
		if e - a < 0.08:
			continue
		if f.wuerfel.randf() < 0.13:
			_ziegelfleck(a, e, y0, y1 - 0.1)
			continue
		var c := farbe.darkened(f.z(0, 0.1)).lerp(CREME, f.z(0, 0.1))
		f.stein("matt", Vector3(a + 0.004, y0, -0.12), Vector3(e - 0.004, y1 - f.z(0, 0.06), f.z(0.03, 0.048)), c, c.lightened(0.2), 0.012, 1, 0.022)
	if _stand() > stand:
		_ohne_ruecken(stand, f.lage.basis.z.normalized())


## Stelle, an der der Putz fehlt: einzelne flache Ziegel
func _ziegelfleck(x0: float, x1: float, y0: float, y1: float) -> void:
	var stand := _stand()
	var y := y0
	var r := 0
	while y < y1 - 0.04:
		var x := x0 - (0.14 if r % 2 else 0.0)
		while x < x1 - 0.04:
			var e := minf(x + f.z(0.26, 0.36), x1)
			f.quader("matt", Vector3(maxf(x, x0) + 0.006, y + 0.005, -0.1), Vector3(e - 0.006, minf(y + 0.115, y1), f.z(0.022, 0.038)), BRICK[0].lerp(BRICK[1], f.z(0, 1.1)), BRICK[2], 0.008, 0.012)
			x = e
		y += 0.125
		r += 1
	if _stand() > stand:
		_ohne_ruecken(stand, f.lage.basis.z.normalized())


## Abgeplatzter Putz mitten in der Wand, mit unregelmäßigem Rand
func _platzer(x: float, y: float, g: float) -> void:
	var n := roundi(g / 0.125)
	for r in n:
		var b := g * (0.35 + 0.5 * sin(PI * (r + 0.6) / n)) * f.z(0.8, 1.15)
		_ziegelfleck(x - b, x + b, y + r * 0.125, y + (r + 1) * 0.125)


## Reihe aus behauenen Gesimssteinen
func _gesimsreihe(x0: float, x1: float, y: float, h: float, vor: float) -> void:
	var stand := _stand()
	var x := x0
	while x < x1 - 0.02:
		var e := x + f.z(0.7, 1.4)
		if x1 - e < 0.5:
			e = x1
		var c := MAUER[1].lerp(CREME, f.z(0.2, 0.7))
		f.stein("matt", Vector3(x + 0.004, y, -0.2), Vector3(e - 0.004, y + h, vor + f.z(-0.02, 0.02)), c, Color("fff2dc"), 0.02, 3, 0.035)
		x = e
	if _stand() > stand:
		_ohne_ruecken(stand, f.lage.basis.z.normalized())


## Säule aus einzelnen, leicht verrutschten Trommeln, unten rot gestrichen
func _trommelsaeule(o: Vector3, h: float, r: float, rot := 0.36) -> void:
	var alt := f.lage
	var hell := Color("f3e6cf")
	f.lage = alt * Transform3D(Basis(Vector3.UP, f.z(-0.05, 0.05)), o)
	f.stein("matt", Vector3(-r * 1.4, 0, -r * 1.4), Vector3(r * 1.4, 0.13, r * 1.4), MAUER[1], MAUER[2], 0.03, 3, 0.03)
	f.dreh("matt", [Vector2(r * 1.1, 0.12), Vector2(r * 1.27, 0.17), Vector2(r * 1.24, 0.23), Vector2(r * 1.02, 0.27)], 14, [hell, hell, hell.darkened(0.05)])
	var y := 0.26
	var ende := h - 0.3
	while y < ende - 0.02:
		var e := minf(y + f.z(0.42, 0.75), ende)
		if ende - e < 0.25:
			e = ende
		var c := ROTPUTZ.lerp(CREME, f.z(0.02, 0.14)) if e < h * rot + 0.3 else hell.darkened(f.z(0, 0.07))
		var dick := r * (1.0 - 0.14 * y / h) * f.z(0.98, 1.02)
		f.lage = alt * Transform3D(Basis(Vector3(f.z(-1, 1), 0, f.z(-1, 1)).normalized(), f.z(0, 0.012)) * Basis(Vector3.UP, f.z(0, 1)), o + Vector3(f.z(-0.012, 0.012), 0, f.z(-0.012, 0.012)))
		f.dreh("matt", [Vector2(dick * 0.92, y), Vector2(dick, y + 0.03), Vector2(dick * 0.985, e - 0.03), Vector2(dick * 0.9, e)], 14, [c.lightened(0.1), c, c.darkened(0.12)])
		y = e
	f.lage = alt * Transform3D(Basis.IDENTITY, o)
	f.dreh("matt", [Vector2(r * 0.86, h - 0.31), Vector2(r * 0.98, h - 0.27), Vector2(r * 0.9, h - 0.24), Vector2(r * 1.28, h - 0.12)], 14, [hell, hell, hell.lightened(0.1)])
	f.stein("matt", Vector3(-r * 1.4, h - 0.13, -r * 1.4), Vector3(r * 1.4, h, r * 1.4), MAUER[1].lerp(hell, 0.5), MAUER[2], 0.03, 3, 0.03)
	f.lage = alt


## Geländer: krumme Pfosten, dazwischen gekreuzte Latten. x von x0 bis x1, y = 0 ist der Boden
func _gitter(x0: float, x1: float, h := 0.95) -> void:
	var n := maxi(1, roundi((x1 - x0) / 1.25))
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		_balken_grob(Vector3(x, 0, 0), Vector3(x + f.z(-0.02, 0.02), h + 0.05, f.z(-0.02, 0.02)), 0.12, 0.12, 0.0, Vector3.RIGHT)
		if i == n:
			continue
		var e := lerpf(x0, x1, float(i + 1) / n)
		var c := KREIDE.lerp(GRAUHOLZ, f.z(0.15, 0.6))
		f.balken("matt", Vector3(x, 0.14, 0.02), Vector3(e, h - 0.1, 0.02), 0.07, 0.045, c, Vector3.BACK)
		f.balken("matt", Vector3(x, h - 0.1, -0.03), Vector3(e, 0.14, -0.03), 0.07, 0.045, c.darkened(0.06), Vector3.BACK)
		f.balken("matt", Vector3(x, 0.12, 0), Vector3(e, 0.12, 0), 0.07, 0.07, GRAUHOLZ)
	_balken_grob(Vector3(x0 - 0.08, h, 0), Vector3(x1 + 0.08, h + 0.01, 0), 0.15, 0.1)


# --- Böden ---

## Dachterrasse: Hauskörper bis zur Straße, darauf gesprungene Platten
func _terrassenboden(px0: float, px1: float, py0: float, py1: float, y: float, zelle: float, toene: Array, moos := 0.15) -> void:
	var a := q(px0, y, py0)
	var b := q(px1, y, py1)
	f.lage = Transform3D.IDENTITY
	_glatt("putz", Vector3(a.x, -9, a.z), Vector3(b.x, y - 0.05, b.z), CREME.darkened(0.25), CREME, -9, 0)
	f.lage = Transform3D(Basis.IDENTITY, Vector3(0, y, 0))
	var p := Engpflaster.new(f)
	p.zelle = zelle
	p.erde = Color("8b7a4e")
	p.waechst = func(_o: Vector3) -> bool: return f.wuerfel.randf() < 0.45
	p.farbe = func(_o: Vector2) -> Color:
		var t: Color = (toene[wuerfel(toene.size())] as Color).lerp(toene[0], f.z(0, 0.7))
		if f.wuerfel.randf() < moos:
			t = t.lerp(MOOS[0].lerp(MOOS[1], 0.4), f.z(0.1, 0.35))
		return t.darkened(f.z(0, 0.1))
	p.lege(Vector2(a.x, a.z), Vector2(b.x, b.z))
	f.lage = Transform3D.IDENTITY


func _bretterboden(a: Vector3, b: Vector3) -> void:
	var n := roundi((b.z - a.z) / 0.3)
	for i in n:
		var z := lerpf(a.z, b.z, float(i) / n)
		var x := a.x
		while x < b.x - 0.05:
			var e := x + f.z(1.6, 3.4)
			if b.x - e < 0.9:
				e = b.x
			var c := GRAUHOLZ.lerp(HONIG, f.z(0, 0.8)).darkened(f.z(0, 0.16))
			_block(Vector3(x + 0.006, b.y - 0.09, z + 0.006), Vector3(e - 0.006, b.y + f.z(-0.008, 0.016), z + (b.z - a.z) / n - 0.006), c, c.lightened(0.1), 0.016)
			for s: float in [x + 0.09, e - 0.09]:
				_block(Vector3(s - 0.018, b.y, z + 0.13), Vector3(s + 0.018, b.y + 0.026, z + 0.166), EISEN, EISEN.lightened(0.2), 0.006)
			x = e


func _mauerkrone(a: Vector3, b: Vector3) -> void:
	_ton = MAUER
	_mauerwerk(a, b, 0 if b.x - a.x > b.z - a.z else 2, 0.36, 0.14, 0.8)


# --- Häuser ---

func _wand(a: Vector3, b: Vector3, s: int) -> float:
	var t := _seite(a, b, s)
	f.lage = t[0]
	return t[1]


## Verputzte Wand: Sockel in Farbe, abgeplatzte Stellen. loecher nur für den Sockel
func _putzwand(l: float, h: float, farbe: Color, sockel: Color, sh: float, frei: Array = []) -> void:
	var hin := f.lage
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
	_lochwand(-l + 0.013, l - 0.013, 0.0, h, 0.2, [], farbe.darkened(0.05), farbe, farbe)
	f.lage = hin
	if sh > 0.0:
		_farbsockel(-l + 0.02, l - 0.02, 0.0, sh, sockel, frei)


func _tuer(x: float, b: float, h: float, farbe: Color) -> void:
	var hin := f.lage
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.093))
	_blindtor(x, b, h, farbe)
	f.lage = hin


## Haus mit drei Mauern Kern, damit nirgends durchgesehen wird
func _kern(a: Vector3, b: Vector3, c: Color) -> void:
	f.lage = Transform3D.IDENTITY
	_glatt("putz", a + Vector3(0.12, 0, 0.12), b - Vector3(0.12, 0, 0.12), c, c)


func _balkonhaus() -> void:
	_dachton = Color(0.85, 0.62, 0.42, 0.7)
	_ton = MAUER
	# Durchgang unten: Steinmauer mit Bogen im Osten und Westen
	for s: int in [1, 3]:
		var l := _wand(q(200, 0, 135), q(240, 2.7, 155.5), s)
		var x := -0.13 if s == 1 else 0.13
		var loch := [x, 2.6, 0.0, 2.3, 0.95, "tor"]
		var hin := f.lage
		_steinwand(-l, l, -0.05, 2.62, 0.45, [loch])
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.22))
		_steinbogen(loch, 0.0, 0.45, 0.32)
		f.lage = hin
		_gesimsreihe(-l - 0.05, l + 0.05, 2.6, 0.17, 0.12)
	var flucht := [[q(200.15, 0, 135), q(239.85, 2.3, 138), 0], [q(200.15, 0, 154), q(239.85, 2.3, 155.5), 2], [q(240, 0, 135), q(251, 2.6, 138), 0], [q(240, 0, 135), q(251, 2.6, 138), 1], [q(187, 0, 135), q(200, 2.6, 138), 0]]
	for i in 4:  # die Mauer fällt neben den Ziegelschrägen in Stufen ab
		flucht.append([q(239.4 + 2.9 * i, 0, 154), q(242.3 + 2.9 * i, lerpf(1.25, 0.26, (i + 0.5) / 4.0), 155.5), 2])
		flucht.append([q(187 + 3.25 * i, 0, 154), q(190.25 + 3.25 * i, lerpf(1.56, 2.6, (i + 0.5) / 4.0), 155.5), 2])
	for w: Array in flucht:
		var l := _wand(w[0], w[1], w[2])
		_steinwand(-l, l, -0.05, w[1].y, 0.24, [])
	f.lage = Transform3D.IDENTITY
	_glatt("matt", q(200, 2.42, 137), q(240, 2.6, 155), HOLZ.darkened(0.2), HOLZ)
	_glatt("matt", q(213, 2.425, 154.9), q(240.3, 2.66, 161.1), HOLZ.darkened(0.2), HOLZ)
	for i in 9:
		var x := lerpf(202, 238, i / 8.0)
		_balken_grob(q(x, 2.34, 137.5), q(x, 2.34, 154.5), 0.16, 0.17)
	_mauerkrone(q(240, 2.55, 135), q(251.5, 2.77, 138.2))
	# Obergeschoss
	var o := 2.6
	_kern(q(200, o, 135), q(213, 6.2, 181.5), CREME)
	_kern(q(212, 0, 161), q(232, 5.7, 181.5), CREME)
	var schraeg := func(px: float) -> float: return 7.05 - (px - 198.0) / 36.0 * 1.45
	var l := _wand(q(200, 2.75, 138), q(213, 6.1, 161), 1)
	_putzwand(l, 3.55, ROSA, ROTPUTZ, 1.15, [[0.1, 1.9]])
	_tuer(0.1, 1.35, 2.25, TUERKIS.darkened(0.1))
	_platzer(-1.45, 1.75, 0.55)
	l = _wand(q(213, 2.75, 161), q(232, 5.6, 181.5), 2)
	_putzwand(l, 2.95, ROSA, ROTPUTZ, 1.15)
	_laden(0.1, 1.35, 0.75, 0.9, TUERKIS)
	l = _wand(q(213, 0, 161), q(232, 5.6, 181.5), 1)
	_ton = SAND_STEIN
	_steinwand(-l, l, 0.0, 2.9, 0.2, [])
	var h2 := f.lage
	f.lage = h2 * Transform3D(Basis.IDENTITY, Vector3(0, 2.85, 0))
	_putzwand(l, 2.75, CREME, ROTPUTZ, 0.0)
	_laden(0.75, 1.05, 0.8, 1.0, TUERKIS)
	_platzer(-0.9, 0.35, 0.5)
	f.lage = h2
	_blumenkasten(0.75, 3.85, 0)
	_ranke([Vector3(-1.55, 2.0, 0), Vector3(-1.5, 3.2, 0), Vector3(-1.2, 4.6, 0), Vector3(0.0, 5.35, 0), Vector3(1.2, 5.3, 0)], 0.27, EFEU, 9.0)
	l = _wand(q(200, 2.6, 135), q(232, 5.6, 181.5), 0)
	_putzwand(l, 3.05, CREME, ROTPUTZ, 0.9)
	_laden(-0.9, 1.15, 0.8, 1.05, TUERKIS)
	_laden(1.2, 1.15, 0.8, 1.05, TUERKIS, true)
	l = _wand(q(200, 0, 135), q(213, 5.6, 181.5), 3)
	f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, 2.63, 0))
	_putzwand(l, 4.35, CREME, ROTPUTZ, 0.9)
	f.lage = Transform3D.IDENTITY
	for py: float in [181.5, 161.0, 135.0]:  # Giebel
		var x1 := 213.0 if py == 135.0 else 232.0
		var x0 := 213.0 if py == 161.0 else 200.0
		var nn := Vector3(0, 0, 1 if py == 181.5 else -1)
		f.platt("putz", PackedVector3Array([q(x0, 5.5, py), q(x1, 5.5, py), q(x1, schraeg.call(x1), py), q(x0, schraeg.call(x0), py)]), nn, CREME if py != 161.0 else ROSA)
	_ton = MAUER
	f.lage = Transform3D.IDENTITY
	_eckquader(q(232, 0, 161), Vector2(1, -1), 2.75, 5.6)
	_eckquader(q(232, 0, 181.5), Vector2(1, 1), 1.0, 5.6)
	_ziegelflaeche(q(198, 7.1, 159.5), q(198, 7.1, 183.5), q(235, 5.6, 159.5), 0.15)
	_ziegelflaeche(q(198, 7.1, 133.5), q(198, 7.1, 159.5), q(217, 6.33, 133.5), 0.15)
	_first(q(198, 7.12, 183.6), q(198, 7.12, 133.4))
	_sparren(q(234, 5.5, 160), q(234, 5.5, 183), Vector3.RIGHT)
	_sparren(q(216, 6.2, 134), q(216, 6.2, 159), Vector3.RIGHT)
	# Balkon mit Säulen und Weinlaube
	_terrassen_nur(q(213, 2.75, 138), q(240.6, 2.75, 161), 0.42, [Color("d98a62"), Color("e6b48a"), Color("c9704c")])
	for py: float in [139.6, 149.5, 159.4]:
		_trommelsaeule(q(238.4, 2.76, py), 2.55, 0.17)
	f.lage = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), q(239.6, 2.78, 138.4))
	_gitter(0.0, 21.8 * S)
	f.lage = Transform3D(Basis.IDENTITY, q(232.4, 2.78, 160.4))
	_gitter(0.0, 7.0 * S)
	f.lage = Transform3D.IDENTITY
	_balken_grob(q(238.4, 5.4, 136.5), q(238.4, 5.42, 162), 0.2, 0.2)
	for i in 8:
		var py := lerpf(138.2, 160.3, i / 7.0)
		_balken_grob(q(214, 6.0, py), q(241.5 + f.z(-1, 1), 5.5, py + f.z(-0.4, 0.4)), 0.1, 0.12)
	for i in 34:
		var u := f.z(0, 1)
		var v := f.z(0, 1)
		var m := q(lerpf(219, 242, u), lerpf(5.98, 5.62, u), lerpf(136.5, 161.5, v))
		var bunt := i % 5 == 0
		f.krone("blatt", m, Vector3(f.z(0.35, 0.6), 0.16, f.z(0.35, 0.6)), 30, 0.27, ROT[0] if bunt else EFEU[0], ROT[1] if bunt else EFEU[1], 0.75, true)
	for i in 9:  # Trauben und hängende Triebe
		var m := q(f.z(222, 240), 5.35, f.z(139, 160))
		for k in 7:
			_knolle(m + Vector3(f.z(-0.06, 0.06), -k * 0.045, f.z(-0.06, 0.06)), 0.05 - k * 0.003, Color("6a3576").lerp(Color("8f4a8a"), f.z(0, 1)))
	_wand(q(200, 0, 135), q(240, 2.7, 155.5), 1)
	_ranke([Vector3(1.75, 0, 0), Vector3(1.7, 1.5, 0), Vector3(1.55, 2.7, 0.05), Vector3(1.62, 4.0, 0.05), Vector3(1.6, 5.3, 0.05)], 0.3, ROT, 10.0)
	_ranke([Vector3(1.4, 3.0, 0.12), Vector3(0.5, 2.7, 0.12), Vector3(-0.5, 2.85, 0.12), Vector3(-1.2, 2.6, 0.12)], 0.2, EFEU, 9.0, false)
	f.lage = Transform3D.IDENTITY
	_krug(q(237, 2.76, 143), 0.7, TONE[0])
	_krug(q(236.4, 2.76, 157), 0.55, TONE[2])


func _terrassen_nur(a: Vector3, b: Vector3, zelle: float, toene: Array) -> void:
	f.lage = Transform3D(Basis.IDENTITY, Vector3(0, b.y, 0))
	var p := Engpflaster.new(f)
	p.zelle = zelle
	p.erde = Color("8b6a4e")
	p.waechst = func(_o: Vector3) -> bool: return false
	p.farbe = func(_o: Vector2) -> Color: return (toene[wuerfel(toene.size())] as Color).darkened(f.z(0, 0.1))
	p.lege(Vector2(a.x, a.z), Vector2(b.x, b.z))
	f.lage = Transform3D.IDENTITY


## Rotes Giebelhaus: Lager eines Weinhändlers
func _giebelhaus() -> void:
	_dachton = Color(0.66, 0.3, 0.2, 0.7)
	_kern(q(253, -1, 215), q(281, 2.75, 244), ROTPUTZ)
	var rot := Color("c65a3c")
	for s in 4:
		var l := _wand(q(253, 0, 215), q(281, 2.7, 244), s)
		_ton = MAUER
		var frei := [[0.0, 2.6]] if s == 2 else []
		_putzwand(l, 2.72, rot, CREME, 0.0)
		var x := -l + 0.03
		while x < l - 0.12:  # Bruchsteinsockel
			var e := minf(x + f.z(0.4, 0.8), l - 0.03)
			if frei.is_empty() or absf((x + e) * 0.5) > 1.55:
				f.stein("matt", Vector3(x, -0.05, -0.1), Vector3(e - 0.008, f.z(0.36, 0.6), f.z(0.05, 0.1)), MAUER[0].lerp(MAUER[1], f.z(0, 1)), MAUER[2], 0.05, 3, 0.035)
			x = e
	var l := _wand(q(253, 0, 215), q(281, 2.7, 244), 2)
	var hin := f.lage
	f.platt("putz", PackedVector3Array([Vector3(-l, 2.7, 0), Vector3(l, 2.7, 0), Vector3(0, 5.35, 0)]), Vector3.BACK, rot)
	_tuer(0.0, 2.1, 2.35, TUERKIS.lerp(MARINE, 0.35))
	_platzer(-1.75, 1.3, 0.62)
	_platzer(1.15, 3.0, 0.5)
	# rundes Fenster im Steinkranz
	var m := Vector3(0, 3.75, 0)
	f.lage = hin
	var kreis := PackedVector3Array()
	for k in 14:
		kreis.append(m + Vector3(cos(TAU * k / 14), sin(TAU * k / 14), 0.12) * Vector3(0.36, 0.36, 0.1))
	f.platt("matt", kreis, Vector3.BACK, Color("2c3658"))
	_ton = MAUER
	for k in 9:
		f.lage = hin * Transform3D(Basis(Vector3.BACK, TAU * k / 9 + f.z(-0.04, 0.04)), m)
		f.stein("matt", Vector3(-0.15, 0.3, -0.1), Vector3(0.15, f.z(0.52, 0.6), f.z(0.06, 0.1)), MAUER[1].darkened(f.z(0, 0.12)), MAUER[2], 0.05, 2, 0.025)
	for w: float in [0.0, PI * 0.5]:
		f.lage = hin * Transform3D(Basis(Vector3.BACK, w), m)
		f.balken("matt", Vector3(-0.36, 0, 0.03), Vector3(0.36, 0, 0.03), 0.05, 0.05, EISEN, Vector3.BACK)
	# Ortgang aus schweren Steinen
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * (l + 0.12), 2.62, 0)
		var b := Vector3(0, 5.42, 0)
		var d := (b - a).normalized()
		var n := 7
		for k in n:
			f.lage = hin * Transform3D(Basis(d, Vector3.BACK.cross(d), Vector3.BACK), a.lerp(b, float(k) / n))
			f.stein("matt", Vector3(0.005, -0.12, -0.24), Vector3(a.distance_to(b) / n - 0.005, f.z(0.2, 0.26), f.z(0.1, 0.15)) if s < 0.0 else Vector3(a.distance_to(b) / n - 0.005, f.z(0.2, 0.26), f.z(0.1, 0.15)), MAUER[1].lerp(CREME, f.z(0, 0.6)), MAUER[2], 0.03, 2, 0.03) if s < 0.0 else f.stein("matt", Vector3(0.005, -0.26, -0.24), Vector3(a.distance_to(b) / n - 0.005, 0.12, f.z(0.1, 0.15)), MAUER[1].lerp(CREME, f.z(0, 0.6)), MAUER[2], 0.03, 2, 0.03)
	f.lage = hin
	_eckquader(Vector3(-l - 0.034, 0, 0.031), Vector2(-1, 1), 0.0, 2.6)
	_eckquader(Vector3(l + 0.034, 0, 0.031), Vector2(1, 1), 0.0, 2.6)
	_ranke([Vector3(1.95, 0, 0), Vector3(2.0, 1.2, 0), Vector3(1.75, 2.3, 0), Vector3(0.9, 3.0, 0)], 0.27, WEISS, 9.0)
	f.lage = Transform3D.IDENTITY
	f.platt("putz", PackedVector3Array([q(253, 2.65, 243.9), q(281, 2.65, 243.9), q(267, 5.35, 243.9)]), Vector3.BACK, rot)  # Rückseite
	_ziegelflaeche(q(267, 5.4, 216), q(267, 5.4, 245), q(250.6, 2.5, 216))
	_ziegelflaeche(q(267, 5.4, 216), q(267, 5.4, 245), q(283.4, 2.5, 216))
	_first(q(267, 5.42, 245), q(267, 5.42, 215.6))
	_ton = MAUER
	_mauerwerk(q(281.6, -0.05, 205), q(286, 3.2, 244), 2, 0.42, 0.18, 0.8)


func _mittelhaus() -> void:
	_dachton = Color(0.62, 0.55, 0.36, 0.7)
	_kern(q(198, 0, 209), q(233, 5, 239), CREME)
	var gelb := Color("f0c98c")
	for s in 4:
		var l := _wand(q(198, 1.2, 209), q(233, 5, 239), s)
		_putzwand(l, 3.72, gelb, CREME, 0.0)
		if s == 2:
			f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0))
			_farbsockel(-l, l, 0, 0.75, HELLBLAU.darkened(0.25), [[0.9, 1.7]])
			_tuer(0.9, 1.15, 2.0, ROT_BRETT.lerp(GRAUHOLZ, 0.3))
			_laden(-1.3, 1.05, 0.85, 0.95, ROT_BRETT.lerp(GRAUHOLZ, 0.3))
			_platzer(-0.35, 1.55, 0.4)
			f.platt("putz", PackedVector3Array([Vector3(-l, 2.28, 0), Vector3(l, 2.28, 0), Vector3(0, 3.6, 0)]), Vector3.BACK, gelb)
			_ranke([Vector3(-2.8, 0, 0), Vector3(-2.7, 1.2, 0), Vector3(-2.2, 2.3, 0), Vector3(-1.0, 2.6, 0)], 0.26, FLIEDER, 9.0)
		if s == 1:
			_laden(1.0, 2.1, 0.8, 0.95, ROT_BRETT.lerp(GRAUHOLZ, 0.3))
			_laden(-1.0, 2.1, 0.8, 0.95, ROT_BRETT.lerp(GRAUHOLZ, 0.3), true)
			_blumenkasten(1.0, 2.05, 1)
			_platzer(0.1, 1.2, 0.5)
	_ton = SAND_STEIN
	f.lage = Transform3D.IDENTITY
	_eckquader(q(233, 0, 209), Vector2(1, -1), 1.8, 4.85)
	_eckquader(q(198, 0, 209), Vector2(-1, -1), 2.5, 4.85)
	f.lage = Transform3D.IDENTITY
	_ziegelflaeche(q(215.5, 6.3, 206.8), q(215.5, 6.3, 241), q(195.6, 4.72, 206.8), 0.2)
	_ziegelflaeche(q(215.5, 6.3, 206.8), q(215.5, 6.3, 241), q(235.4, 4.72, 206.8), 0.2)
	_first(q(215.5, 6.32, 241), q(215.5, 6.32, 206.6))
	f.platt("putz", PackedVector3Array([q(198, 4.86, 238.9), q(233, 4.86, 238.9), q(215.5, 6.2, 238.9)]), Vector3.BACK, gelb)  # Rückseite
	_sparren(q(234.6, 4.62, 208), q(234.6, 4.62, 240), Vector3.RIGHT)
	# gemauerter Rauchabzug mit Ziegelhut
	_mauerwerk(q(204, 5.0, 226), q(209, 7.1, 231), 0, 0.3, 0.12, 0.5)
	_ziegelflaeche(q(206.5, 7.6, 225), q(206.5, 7.6, 232), q(203, 7.25, 225))
	_ziegelflaeche(q(206.5, 7.6, 225), q(206.5, 7.6, 232), q(210, 7.25, 225))


## Stadtpalast eines Ratsherrn: unten Quader, oben Säulengang vor roter Wand
func _palast(px0: float, px1: float, py: float) -> void:
	_dachton = Color(0.8, 0.68, 0.56, 0.75)
	_palastkern(px0, px1, py)
	var l := _wand(q(px0, 0, 80), q(px1, 7.5, py), 2 if false else 0)
	var hin := f.lage
	_ton = MAUER
	var unten := []  # Ausgang der Halle in den Hof
	var oben := []  # Tür der Stube, auf Höhe der Dachterrasse
	if px0 == 197.0:
		unten = [[(267.75 - 240.0) * S, 9.5 * S, 0.0, 2.45, 0.3, "tor"]]
	elif px0 == 344.0:
		oben = [[(366.5 - 387.0) * S, 8.4 * S, STUBE, 4.95, 0.4, "tor"]]
	_steinwand(-l, l, -0.1, 3.0, 0.5, unten + oben)
	if unten:
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.25))
		_steinbogen(unten[0], 0.0, 0.5, 0.3)
		f.lage = hin
	if oben:
		_gesimsreihe(-l - 0.05, oben[0][0] - oben[0][1] * 0.5, 2.98, 0.26, 0.16)
		_gesimsreihe(oben[0][0] + oben[0][1] * 0.5, l + 0.05, 2.98, 0.26, 0.16)
	else:
		_gesimsreihe(-l - 0.05, l + 0.05, 2.98, 0.26, 0.16)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 3.2, -0.62))
	var felder := maxi(1, roundi(l * 2.0 / 2.5))
	var tueren := []
	for i in range(1, felder, 3):
		tueren.append([lerpf(-l + 0.35, l - 0.35, (i + 0.5) / felder), 1.75])
	if oben:
		var o: Array = oben[0].duplicate()
		o[2] = 0.0
		o[3] -= 3.2
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 3.2, -0.72))
		_lochwand(-l + 0.013, l - 0.013, 0.0, 3.4, 0.2, [o], Color("cf7a5c"), Color("cf7a5c"), CREME)
		_ton = MAUER
		_steinbogen(o, 0.0, 0.2, 0.24)
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 3.2, -0.62))
		_farbsockel(-l + 0.02, l - 0.02, 0.0, 0.7, Color("8a3f38"), [[o[0], 2.1], tueren[1]])
	else:
		_putzwand(l, 3.4, Color("cf7a5c"), Color("8a3f38"), 0.7, tueren)
	for i in roundi(l * 0.9):
		var mitte := f.z(-l + 0.8, l - 0.8)
		if oben and absf(mitte - oben[0][0]) < 1.9:  # nicht in die offene Tür der Stube
			mitte += 2.8 if mitte > oben[0][0] else -2.8
			if absf(mitte) > l - 0.8:
				mitte = oben[0][0] + (2.8 if mitte < 0.0 else -2.8)
		_platzer(mitte, f.z(0.9, 2.4), f.z(0.35, 0.8))
	for i in felder + 1:
		var x := lerpf(-l + 0.35, l - 0.35, float(i) / felder)
		f.lage = hin
		_trommelsaeule(Vector3(x, 3.22, -0.22), 3.1, 0.22, 0.0)
		if i < felder:
			var m := lerpf(-l + 0.35, l - 0.35, (i + 0.5) / felder)
			f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 3.2, -0.62))
			if oben and i == 1:
				_bogentor([oben[0][0], oben[0][1], 0.0, oben[0][3] - 3.2, oben[0][4]], 0.0, 0.0, TUERKIS.darkened(0.1))
			elif i % 3 == 1:
				_tuer(m, 1.1, 2.3, TUERKIS.darkened(0.2))
			else:
				_laden(m, 1.25, 0.8, 1.15, TUERKIS.lerp(MARINE, 0.3), i % 2 == 0)
	f.lage = hin
	_gesimsreihe(-l - 0.05, l + 0.05, 6.3, 0.34, 0.1)
	_gesimsreihe(-l - 0.1, l + 0.1, 6.64, 0.2, 0.26)
	for i in felder:  # Efeu fällt über das Gesims
		if i % 2 == 0 and not (unten and i == 4):
			var m := lerpf(-l + 0.35, l - 0.35, (i + 0.5) / felder)
			_ranke([Vector3(m - 0.9, 3.15, 0.14), Vector3(m - 0.2, 3.1, 0.14), Vector3(m + 0.6, 2.6, 0.04), Vector3(m + 0.8, 1.7, 0.02)], 0.25, [EFEU, ROT, FLIEDER, EFEU][i % 4], 9.0, false)
	f.lage = Transform3D.IDENTITY
	_ziegelflaeche(q(px0 - 2, 9.3, 101), q(px1 + 2, 9.3, 101), q(px0 - 2, 6.95, py + 4), 0.16)
	_sparren(q(px0, 6.86, py + 3.4), q(px1, 6.86, py + 3.4), Vector3.BACK)
	_first(q(px0 - 2, 9.33, 101), q(px1 + 2, 9.33, 101), 0.2)


## Kleines Privatbad: gemauertes Achteck mit Kuppel aus einzelnen Steinen
func _badehaus() -> void:
	var p := [q(338, 0, 210), q(338, 0, 183), q(348, 0, 175), q(378, 0, 175), q(387, 0, 184), q(387, 0, 210)]
	_ton = [Color("c98d68"), Color("e2b48c"), Color("f6dcb8")]
	for i in 5:
		var a: Vector3 = p[i]
		var b: Vector3 = p[i + 1]
		var d := (b - a).normalized()
		var aus := d.cross(Vector3.UP) * -1.0
		if aus.dot((a + b) * 0.5 - q(362, 0, 195)) < 0.0:
			aus = -aus
		f.lage = Transform3D(Basis(Vector3.UP.cross(aus), Vector3.UP, aus), (a + b) * 0.5)
		var l := a.distance_to(b) * 0.5
		var loecher := []
		_steinwand(-l, l, -0.1, 3.7 + i * 0.006, 0.35, loecher)
		_gesimsreihe(-l - 0.06, l + 0.06, 3.7 + i * 0.004, 0.25, 0.14)
		if i in [1, 2, 3]:  # schmale Bogenfenster mit Steingitter
			for x: float in ([0.0] if i != 2 else [-1.4, 1.4]):
				var hin := f.lage
				f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(x, 0, -0.07))
				var bogen := PackedVector3Array([Vector3(-0.34, 2.62, 0.105), Vector3(0.34, 2.62, 0.105)])
				for k in 7:
					bogen.append(Vector3(cos(PI * k / 6) * 0.34, 3.0 + sin(PI * k / 6) * 0.34, 0.105))
				f.platt("matt", bogen, Vector3.BACK, Color("2c3658"))
				_steinbogen([0.0, 0.68, 2.6, 3.34, 0.34, "tor"], 2.62, 0.2, 0.2)
				f.lage = hin
	f.lage = Transform3D.IDENTITY
	var m := q(362.5, 3.9, 193.5)
	f.platt("matt", PackedVector3Array(p.map(func(v: Vector3) -> Vector3: return Vector3(v.x, 3.86, v.z))), Vector3.UP, Color("c9a27c"))
	var ringe := 7
	for r in ringe:
		var w0 := PI * 0.5 * r / ringe
		var w1 := PI * 0.5 * (r + 0.992) / ringe
		var n := maxi(5, roundi(26 * cos(w0)))
		for k in n:
			var u0 := TAU * (k + (0.5 if r % 2 else 0.0)) / n + f.z(0, 0.03) * 0.25
			var u1 := TAU * (k + 0.994 + (0.5 if r % 2 else 0.0)) / n
			var pkt := func(u: float, w: float, g: float) -> Vector3: return m + Vector3(cos(u) * cos(w) * 3.75, sin(w) * 1.95, sin(u) * cos(w) * 2.85) * g
			var g := f.z(0.99, 1.02)
			var auss := [pkt.call(u0, w0, g), pkt.call(u1, w0, g), pkt.call(u1, w1, g), pkt.call(u0, w1, g)]
			var inn := [pkt.call(u0, w0, 0.9), pkt.call(u1, w0, 0.9), pkt.call(u1, w1, 0.9), pkt.call(u0, w1, 0.9)]
			if r == ringe - 1:
				auss = [auss[0], auss[1], pkt.call(0, PI * 0.5, 1.0)]
				inn = [inn[0], inn[1], pkt.call(0, PI * 0.5, 0.9)]
			var fl := [PackedVector3Array(auss), PackedVector3Array(inn)]
			for e in auss.size():
				var e1: int = (e + 1) % auss.size()
				fl.append(PackedVector3Array([inn[e], inn[e1], auss[e1], auss[e]]))
			var c := Color("d99b78").lerp(CREME, f.z(0.05, 0.55))
			if f.wuerfel.randf() < 0.14:
				c = c.lerp(MOOS[0], f.z(0.15, 0.4))
			f.koerper("matt", fl, 0.02, c, c.lightened(0.1), 0.0)
	f.lage = Transform3D(Basis.IDENTITY, m + Vector3(0, 1.9, 0))
	f.dreh("matt", [Vector2(0.55, 0), Vector2(0.5, 0.12), Vector2(0.2, 0.2), Vector2(0.14, 0.4), Vector2(0.26, 0.58), Vector2(0.18, 0.78), Vector2(0, 0.95)], 12, [MAUER[2], MAUER[1], MAUER[2], TONE[0], TONE[2], TONE[0]])
	f.lage = Transform3D.IDENTITY


# --- Dinge auf den Dächern ---

## Gemauertes Wasserbecken, in dem sich der Regen sammelt (Deckung 5)
func _becken() -> void:
	var a := q(284, 0, 174)
	var b := q(295, 1.08, 186)
	_ton = MAUER
	for w: Array in [[a, Vector3(b.x, b.y, a.z + 0.32), 0], [Vector3(a.x, 0, b.z - 0.32), b, 0], [Vector3(a.x, 0, a.z + 0.3), Vector3(a.x + 0.32, b.y - 0.01, b.z - 0.3), 2], [Vector3(b.x - 0.32, 0, a.z + 0.3), Vector3(b.x, b.y - 0.01, b.z - 0.3), 2]]:
		_mauerwerk(w[0], w[1], w[2], 0.34, 0.15, 0.62)
	f.platt("matt", PackedVector3Array([Vector3(a.x + 0.2, 0.88, a.z + 0.2), Vector3(b.x - 0.2, 0.88, a.z + 0.2), Vector3(b.x - 0.2, 0.88, b.z - 0.2), Vector3(a.x + 0.2, 0.88, b.z - 0.2)]), Vector3.UP, Color("3f9aa2"))
	for k in 7:
		var o := Vector3(f.z(a.x + 0.55, b.x - 0.55), 0.9, f.z(a.z + 0.55, b.z - 0.55))
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, 6)), o)
		f.dreh("matt", [Vector2(f.z(0.15, 0.24), 0.0), Vector2(0, 0.012)], 9, [Color("6fa04a")])
		if k % 3 == 0:
			_bluete(Vector3(0, 0.06, 0), 0.1, WEISS[1])
	f.lage = Transform3D.IDENTITY


func _stange(o: Vector3, h: float) -> void:
	f.rohr("matt", [o, o + Vector3(f.z(-0.05, 0.05), h * 0.5, f.z(-0.05, 0.05)), o + Vector3(f.z(-0.03, 0.03), h + 0.2, 0)], [0.075, 0.065, 0.055], 9, HOLZ, GRAUHOLZ)


func _ballen_rolle(o: Vector3, lang: float, r: float, c: Color) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, f.z(-0.06, 0.06)) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, f.z(0, 3)), o - Vector3(0, 0, lang * 0.5))
	f.dreh("matt", [Vector2(0.0, 0.0), Vector2(r * 0.9, 0), Vector2(r, 0.04), Vector2(r * 0.93, lang * 0.3), Vector2(r * 1.02, lang * 0.5), Vector2(r * 0.94, lang * 0.72), Vector2(r, lang - 0.04), Vector2(r * 0.9, lang), Vector2(0.0, lang)], 15, [c.lightened(0.22), c, c, c.lightened(0.04), c, c, c, c.lightened(0.22)])
	for y: float in [lang * 0.3, lang * 0.72]:
		f.dreh("matt", [Vector2(r * 0.93, y - 0.03), Vector2(r * 1.03, y), Vector2(r * 0.93, y + 0.03)], 13, [SEIL])
	f.lage = Transform3D.IDENTITY


# --- Zusammenbau ---

## Alles über Kniehöhe ist leicht krumm: Wände beulen sich, Firste hängen durch. Überall dieselbe Welle, damit nichts klafft.
static func _schief(v: Vector3) -> Vector3:
	var u := smoothstep(0.4, 3.0, v.y) if v.y > 0.0 else 0.0
	return v + Vector3(0.045 * sin(v.y * 1.15 + v.z * 0.55), 0.13 * sin(v.x * 0.62 + 0.7) * cos(v.z * 0.7) * smoothstep(3.0, 5.5, v.y), 0.045 * sin(v.y * 1.3 + v.x * 0.48 + 1.0)) * u


## Die Stadt fällt nach Süden zum Meer ab und steigt nach Norden an
static func grund(x: float, w: float) -> float:
	return -8.6 + clampf((-w - 14.0) * 0.17, 0.0, 26.0) - clampf((w - 20.0) * 0.12, 0.0, 16.0) + clampf((absf(x) - 60.0) * 0.03, 0.0, 6.0)


func _stadt_rundum() -> void:
	var st: Object = Stadt.new()
	st._o = self
	st._r.seed = 23
	for ring in 5:
		var gx := 50.0 + ring * 17.0
		var gz := 27.0 + ring * 16.0
		for seite in 4:
			var quer := seite % 2 == 1
			var halb := gz - 5.0 if quer else gx + 6.0
			var dreh := Basis(Vector3.UP, PI * 0.5 * seite)
			var x := -halb
			while x < halb - 1.0:
				var b := f.z(7.5, 12.0)
				if halb - x - b < 7.0:
					b = halb - x
				var m := dreh * Vector3(x + b * 0.5, 0, -(gx if quer else gz + (3.2 if ring == 0 and seite == 2 else 0.0)))  # vorn ist Platz für den Kanal
				x += b
				st._nr += 1
				if m.z > 96.0:
					continue
				st._fein = ring < 2
				st._w = f if ring == 0 else fern
				if ring == 0 and seite == 2:
					st._w = Form.new()  # hier stehen die Häuser am Kanal, siehe _kanalreihe
				m.y = grund(m.x, m.z)
				if ring == 0 and seite == 2:
					m.y = SPIEGEL + 0.5
				st._w.lage = Transform3D(dreh * Basis(Vector3.UP, f.z(-0.08, 0.08)), m)
				if st._nr % 7 == 0 and ring > 0:
					st._garten(b, 9.0)
				else:
					var hoch := (2 + wuerfel(2)) if ring < 2 or m.z > 0 else 2 + wuerfel(3)
					st._wohnhaus(b - f.z(0.3, 1.2), f.z(9.0, 11.5), hoch)
	f.lage = Transform3D.IDENTITY
	fern.lage = Transform3D.IDENTITY
	for p: Array in [[-34, -33, 8.0], [22, 37, 8.5], [-20, 38, 9.0], [48, 12, 8.0], [-52, 10, 9.0], [62, 40, 9.0], [5, 52, 9.0], [-48, 50, 9.0], [36, -36, 9.0]]:
		_baum_spitz(fern, Vector3(p[0], grund(p[0], p[1]), p[1]), p[2] + f.z(2, 5))
	for k in 40:
		var o := Vector3(f.z(-110, 110), 0, f.z(-95, 92))
		if absf(o.x) > 60 or absf(o.z) > 45:
			_baum_rund(fern, Vector3(o.x, grund(o.x, o.z) + 3.0, o.z), f.z(1.4, 2.2), true)


func _gelaende() -> void:
	var s := 14.0
	for i in range(-22, 23):
		for k in range(-20, 9):
			var e := []
			for v: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var x: float = (i + v[0]) * s
				var w: float = (k + v[1]) * s
				e.append(Vector3(x, grund(x, w) + (6.0 * sin(x * 0.021) * smoothstep(-90.0, -180.0, w)), w))
			var n: Vector3 = (e[1] - e[0]).cross(e[3] - e[0]).normalized()
			n = n if n.y > 0 else -n
			var c := Color("d9c094")
			c.a = clampf(0.25 + 0.4 * sin(i * 1.3) * cos(k * 1.7) + (0.5 if k < -8 else 0.0), 0.0, 1.0)
			fern.tri("boden", e[0], e[1], e[2], n, n, n, c, c, c)
			fern.tri("boden", e[0], e[2], e[3], n, n, n, c, c, c)
	_meer(-17.5)
	# Der Vesuv vor dem Ausbruch: breit, grün, mit Weinbergen, weit hinter der Bucht
	var m := Vector3(330, -20, 330)
	var stufen := [[230.0, 0.0], [150.0, 16.0], [95.0, 40.0], [55.0, 66.0], [26.0, 88.0], [12.0, 93.0]]
	for r in stufen.size() - 1:
		for k in 26:
			var pkt := func(a: Array, kk: int) -> Vector3:
				var w := TAU * kk / 26.0
				var g: float = a[0] * (1.0 + 0.08 * sin(w * 5.0 + a[1] * 0.05) + 0.05 * sin(w * 9.0))
				return m + Vector3(cos(w) * g, a[1] + 2.5 * sin(w * 4.0 + a[0]), sin(w) * g)
			var e := [pkt.call(stufen[r], k), pkt.call(stufen[r], k + 1), pkt.call(stufen[r + 1], k + 1), pkt.call(stufen[r + 1], k)]
			var n: Vector3 = (e[1] - e[0]).cross(e[3] - e[0]).normalized()
			n = n if n.y > 0 else -n
			var c := Color("7f9a5c").lerp(Color("8f8290"), r / 4.0).darkened(f.z(0, 0.07))
			fern.platt("matt", PackedVector3Array(e), n, c)
	_weglassen(f, true)
	_weglassen(fern, false)



## Pinie: hoher Stamm, flacher Schirm
func _pinie_rund(w: Form, o: Vector3, g: float, weit := false) -> void:
	var s := Color("7a4a3c")
	var h := Color("b57a55")
	w.rohr("matt", [o - Vector3(0, 0.1, 0), o + Vector3(0.1, 2.6, 0) * g, o + Vector3(-0.1, 5.4, 0.1) * g, o + Vector3(0.1, 7.6, 0) * g], [0.36 * g, 0.26 * g, 0.21 * g, 0.12 * g], 5 if weit else 8, s, h)
	for q: Vector3 in [Vector3(1.7, 7.7, 0.4), Vector3(-1.6, 7.9, -0.5), Vector3(0.1, 7.8, 1.5)]:
		w.rohr("matt", [o + Vector3(-0.05, 5.6, 0.05) * g, o + q * g], [0.13 * g, 0.05 * g], 5, s, h)
	for q: Array in [[Vector3(0, 8.8, 0), Vector3(2.7, 0.85, 2.6), 130], [Vector3(1.9, 8.1, 0.5), Vector3(1.5, 0.6, 1.4), 54], [Vector3(-1.8, 8.3, -0.5), Vector3(1.6, 0.6, 1.5), 54]]:
		w.krone("blatt", o + q[0] * g, q[1] * g, q[2] / 4 if weit else q[2], (1.5 if weit else 0.85) * g, Color("2f6b48"), Color("8fb84a"), 0.5, weit)


# --- Südhaus, innen begehbar ---

const FUSS := 0.5  # Boden im Zimmer am Deck
const GAL := 3.2


## Wand mit Öffnungen in Grundrissmaßen: s = Seite, die nach außen zeigt. loecher: [von, bis, unten, oben, Bogenhöhe].
## Danach steht f.lage außen an der Wand, x = 0 in ihrer Mitte. Gibt die Öffnungen in diesem Maß zurück.
func _lochmauer(x0: float, x1: float, y0: float, y1: float, s: int, h0: float, h1: float, loecher: Array, aussen: Color, innen: Color) -> Array:
	var laengs := x1 - x0 > y1 - y0
	var m := q((x0 + x1) * 0.5, 0, (y0 + y1) * 0.5)
	var n: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][s]
	f.lage = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), m)
	var v := 1.0 if s in [0, 3] else -1.0
	var mitte := (x0 + x1) * 0.5 if laengs else (y0 + y1) * 0.5
	var l: float = (x1 - x0 if laengs else y1 - y0) * 0.5 * S
	var d: float = (y1 - y0 if laengs else x1 - x0) * S
	var r := []
	for o: Array in loecher:
		r.append([((o[0] + o[1]) * 0.5 - mitte) * S * v, (o[1] - o[0]) * S, o[2], o[3], o[4], "tor" if o[4] > 0.0 else "fenster"])
	_lochwand(-l, l, h0, h1, d, r, aussen, aussen, innen)
	return r


## Dieselbe Wand von der anderen Seite: x läuft andersherum, z = 0 ist die Oberfläche
func _innenseite(dick: float) -> void:
	f.lage = f.lage * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -dick * 0.5))


func _gespiegelt(loecher: Array) -> Array:
	return loecher.map(func(l: Array) -> Array: return [-l[0], l[1]] + l.slice(2))


## Giebelwand in schmalen Streifen, oben folgt sie dem Dach. tor: Bogen in der Mitte oder leer
func _giebelwand(px: float, dick: float, unten: float, tor: Array, aussen: Color, innen: Color) -> void:
	f.lage = Transform3D.IDENTITY
	var n := 40
	for i in n:
		var a := lerpf(210, 240, float(i) / n)
		var b := lerpf(210, 240, float(i + 1) / n)
		var oben := func(y: float) -> float: return 4.62 + 3.2 * (1.0 - absf(y - 225.0) / 15.0)
		var ua := unten
		var ub := unten
		if tor and (a + b) * 0.5 > tor[0] and (a + b) * 0.5 < tor[1]:
			ua = _bogen([0, (tor[1] - tor[0]) * S, 0, tor[2], tor[3]], (a - (tor[0] + tor[1]) * 0.5) * S)
			ub = _bogen([0, (tor[1] - tor[0]) * S, 0, tor[2], tor[3]], (b - (tor[0] + tor[1]) * 0.5) * S)
			f.platt("putz", PackedVector3Array([q(px, ua, a), q(px, ub, b), q(px + dick, ub, b), q(px + dick, ua, a)]), Vector3.DOWN, innen.darkened(0.1))
		for s: float in [0.0, 1.0]:
			var x := px + dick * s
			var hm := 3
			for k in hm:
				var e := [q(x, lerpf(ua, oben.call(a), float(k) / hm), a), q(x, lerpf(ub, oben.call(b), float(k) / hm), b), q(x, lerpf(ub, oben.call(b), float(k + 1) / hm), b), q(x, lerpf(ua, oben.call(a), float(k + 1) / hm), a)]
				var nn := Vector3(-1 if s == 0.0 else 1, 0, 0)
				var c := aussen if (s == 0.0) == (px < 380.0) else innen
				f.tri("putz", e[0], e[1], e[2], nn, nn, nn, c, c, c)
				f.tri("putz", e[0], e[2], e[3], nn, nn, nn, c, c, c)
	if tor:
		for y: float in [tor[0], tor[1]]:
			f.platt("putz", PackedVector3Array([q(px, unten, y), q(px + dick, unten, y), q(px + dick, tor[2] - tor[3], y), q(px, tor[2] - tor[3], y)]), Vector3(0, 0, 1 if y == tor[0] else -1), innen.darkened(0.06))


func _suedhaus() -> void:
	f.lage = Transform3D.IDENTITY
	_glatt("putz", q(326.6, -9, 210.4), q(429.7, -0.06, 239.6), CREME.darkened(0.12), CREME.darkened(0.12))  # Geschosse darunter
	_dachton = Color(0.6, 0.32, 0.25, 0.85)
	var gruen := Color("8fb0a0")
	var warm := Color("f0cfa2")
	var sockel := Color("9c4a3a")
	var d := 2.0 * S
	_ton = SAND_STEIN
	# Westwand am Deck: Stein, die Tür steht offen
	var hin := Transform3D(Basis(Vector3.UP.cross(Vector3.LEFT), Vector3.UP, Vector3.LEFT), q(326, 0, 225))
	f.lage = hin
	var tuer := [3.0 * S, 10.0 * S, FUSS, 2.72, 0.5, "tor"]
	_steinwand(-2.62, 2.62, 0.0, 3.0, 0.34, [tuer])
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.17))
	_steinbogen(tuer, FUSS, 0.35, 0.3)
	f.lage = hin
	_fensterblind(-1.88, 1.35, 0.52, 0.95, TUERKIS)
	_blumenkasten(-1.88, 1.28, 2)
	_gesimsreihe(-2.68, 2.68, 2.98, 0.19, 0.12)
	_bogentor(tuer, FUSS, 0.0, TUERKIS.darkened(0.05))
	_ranke([Vector3(2.45, 0.4, 0), Vector3(2.4, 1.7, 0), Vector3(2.45, 3.1, 0.05), Vector3(1.6, 3.2, 0.1), Vector3(0.4, 3.12, 0.1)], 0.24, ROT, 9.0)
	_ranke([Vector3(-0.3, 3.1, 0.1), Vector3(-1.5, 3.15, 0.1), Vector3(-2.45, 3.0, 0.08), Vector3(-2.45, 1.9, 0)], 0.2, EFEU, 9.0, false)
	# Lange Wände
	var suedl := [[333, 338, 1.35, 2.6, 0.0], [343, 348, 1.35, 2.6, 0.0], [384, 389, 0.9, 2.3, 0.0], [396, 401, 0.9, 2.3, 0.0], [408, 413, 0.9, 2.3, 0.0]]
	var nordl := [[395, 402, 0.8, 2.3, 0.0], [410, 421, 0.0, 2.48, 0.55]]
	for w: Array in [[210.0, 212.0, 2, nordl, 0], [238.0, 240.0, 0, suedl, 1]]:
		var l := _lochmauer(326.4, 430, w[0], w[1], w[2], 0.0, 4.74, w[3], CREME, warm)
		var aussen := f.lage
		for o: Array in l:
			if o[5] == "tor":
				_ton = MAUER
				_steinbogen(o, 0.0, d, 0.3)
				_bogentor(o, 0.0, d * 0.5, ROT_BRETT.lerp(GRAUHOLZ, 0.35))
			else:
				_fenster(o, d, TUERKIS)
		f.lage = aussen * Transform3D(Basis.IDENTITY, Vector3(0, 0, d * 0.5))
		if w[4] == 0:
			for px: float in [334.0, 372.0, 384.0]:
				_fensterblind(-(px - 378.0) * S, 2.95, 0.7, 0.95, TUERKIS, px == 372.0)
			_platzer(-2.3, 3.0, 0.5)
			_farbsockel(-9.0, -3.7, 0.0, 0.7, ROTPUTZ, l.map(func(o: Array) -> Array: return [o[0], o[1] + 0.75]).slice(1))
			_ranke([Vector3(-8.7, 0, 0), Vector3(-8.6, 1.6, 0), Vector3(-8.0, 2.9, 0), Vector3(-6.6, 3.1, 0), Vector3(-5.2, 3.0, 0)], 0.26, FLIEDER, 9.0)
		f.lage = aussen
		_innenseite(d)
		var g := _gespiegelt(l)
		var v := 1.0 if w[2] == 2 else -1.0  # px wächst innen im Norden mit x, im Süden dagegen
		var teil := func(p0: float, p1: float) -> Vector2:
			var a := (p0 - 378.0) * S * v
			var b := (p1 - 378.0) * S * v
			return Vector2(minf(a, b), maxf(a, b))
		var tief := g.filter(func(o: Array) -> bool: return o[2] < 0.5).map(func(o: Array) -> Array: return [o[0], o[1] + 0.7])
		var z: Vector2 = teil.call(328.35, 350)
		_farbsockel(z.x, z.y, FUSS, FUSS + 0.78, gruen.darkened(0.35))
		z = teil.call(352, 372)
		if w[4] == 0:
			_farbsockel(z.x, z.y, FUSS, FUSS + 0.78, sockel)
		z = teil.call(372 if w[4] == 0 else 374, 428)
		_farbsockel(z.x, z.y, 0.0, 0.7, sockel, tief)
	# Zimmerwand mit versetzter Tür
	var t := _lochmauer(350, 352, 212, 238, 1, FUSS, 2.95, [[217, 225, FUSS, FUSS + 2.2, 0.4]], warm, gruen)
	_ton = SAND_STEIN
	_steinbogen(t[0], FUSS, d, 0.24)
	hin = f.lage
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, d * 0.5))
	_wandbild(-1.35, 1.75, 0.8, 0.8, 0)
	# Westwand innen, Ostwand mit großem Fenster
	f.lage = Transform3D(Basis(Vector3.UP.cross(Vector3.RIGHT), Vector3.UP, Vector3.RIGHT), q(328, 0, 225))
	_putzstreifen(-2.28, 2.28, FUSS, 3.08, gruen, [-tuer[0], tuer[1] + 0.5, 2.8])
	var halb: float = tuer[1] * 0.5
	for i in 20:  # die Zwickel zwischen Bogen und Putz
		var a := (i / 10.0 - 1.0) * (halb + 0.28)
		var b := ((i + 1) / 10.0 - 1.0) * (halb + 0.28)
		var bogen := func(x: float) -> float:
			return tuer[3] - tuer[4] + (tuer[4] + 0.17) * sqrt(maxf(0.0, 1.0 - pow(x / (halb + 0.17), 2.0)))
		var ua: float = minf(bogen.call(a), 2.8) if absf(a) < halb + 0.17 else FUSS
		var ub: float = minf(bogen.call(b), 2.8) if absf(b) < halb + 0.17 else FUSS
		if absf(a) < halb + 0.17 and absf(b) >= halb + 0.17:
			ub = tuer[3] - tuer[4]
		if absf(b) < halb + 0.17 and absf(a) >= halb + 0.17:
			ua = tuer[3] - tuer[4]
		_blatt4(Vector3(a - tuer[0], ua, 0.012), Vector3(b - tuer[0], ub, 0.012), Vector3(b - tuer[0], 2.82, 0.012), Vector3(a - tuer[0], 2.82, 0.012), Vector3.BACK, gruen, gruen, "putz")
	_wandbild(1.35, 1.55, 0.95, 0.75, 1)
	t = _lochmauer(428, 430, 210, 240, 1, 0.0, 4.68, [[219, 227, 0.9, 2.5, 0.0]], CREME, warm)
	_fenster(t[0], d, TUERKIS)
	hin = f.lage
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, d * 0.5))
	_farbsockel(-2.6, 2.6, 0.0, 0.8, ROTPUTZ)
	f.lage = hin
	_innenseite(d)
	_farbsockel(-2.28, 2.28, 0.0, 0.78, sockel)
	_giebelwand(331, 2, GAL, [221.2, 228.8, 5.37, 0.55], Color("f2c896"), warm)
	_giebelwand(428, 2, 4.64, [], warm, CREME)
	# Balkon
	f.lage = Transform3D(Basis(Vector3.UP.cross(Vector3.LEFT), Vector3.UP, Vector3.LEFT), q(332, 0, 225))
	_ton = MAUER
	_steinbogen([0.0, 7.6 * S, GAL, 5.37, 0.55, "tor"], GAL, d, 0.26)
	f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, GAL, d * 0.5))
	_farbsockel(-2.55, 2.55, 0, 0.8, ROTPUTZ, [[0.0, 1.95]])
	_platzer(1.7, 0.9, 0.35)
	f.lage = Transform3D.IDENTITY
	_bretterboden(q(326, 3.1, 210), q(328, GAL, 240))
	f.lage = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), q(326.4, GAL, 210.6))
	_gitter(0.0, 28.8 * S)
	for py: float in [210.3, 239.7]:
		f.lage = Transform3D(Basis.IDENTITY, q(326.9, GAL, py))
		_gitter(0.0, 4.0 * S)
	f.lage = Transform3D.IDENTITY
	for py: float in [219.6, 230.6]:
		_trommelsaeule(q(327.5, GAL, py), 2.8, 0.12)
	_balken_grob(q(327.5, 6.08, 217.5), q(327.5, 6.1, 232.6), 0.18, 0.2)
	# Dach, darunter sichtbare Sparren und Bundbalken
	_ziegelflaeche(q(322.5, 7.95, 225), q(432, 7.95, 225), q(322.5, 4.2, 207.5), 0.18)
	_ziegelflaeche(q(322.5, 7.95, 225), q(432, 7.95, 225), q(322.5, 4.2, 242.5), 0.18)
	_first(q(322.4, 7.98, 225), q(432, 7.98, 225))
	for py: float in [207.8, 242.2]:
		for px: float in [322.7, 431.7]:
			_balken_grob(q(px, 4.15, py), q(px, 7.85, 225), 0.12, 0.22)
	_sparren(q(326, 4.13, 208.2), q(430, 4.13, 208.2), Vector3.FORWARD)
	_sparren(q(326, 4.13, 241.8), q(430, 4.13, 241.8), Vector3.BACK)
	for i in 15:
		var px := lerpf(336, 425, i / 14.0)
		for s: float in [-1.0, 1.0]:
			f.balken("matt", q(px, 4.62, 225 + s * 13.2), q(px + f.z(-0.4, 0.4), 7.66, 225 + s * 0.5), 0.1, 0.13, HOLZ.darkened(f.z(0, 0.22)))
	_balken_grob(q(333, 7.62, 225), q(428, 7.6, 225), 0.17, 0.2)
	for px: float in [366.0, 384.0, 402.0, 418.0]:
		_balken_grob(q(px, 4.22, 211.5), q(px, 4.22, 238.5), 0.2, 0.22)
		_balken_grob(q(px, 4.3, 225), q(px, 7.55, 225), 0.15, 0.15, 0.0, Vector3.RIGHT)
		for s: float in [-1.0, 1.0]:
			_balken_grob(q(px, 4.7, 225), q(px, 6.4, 225 + s * 5.6), 0.1, 0.11)
	_b.lage = Transform3D.IDENTITY
	_decke(q(328, 2.93, 212), q(352, 3.0, 238))
	# Böden, Stufen, Galerie
	_glatt("matt", q(326, 0, 210.5), q(371.9, FUSS - 0.1, 239.5), HOLZ.darkened(0.3), HOLZ.darkened(0.2))
	_dielenquer(q(326, FUSS - 0.09, 212), q(350, FUSS, 238))
	_dielenquer(q(350, FUSS - 0.09, 212), q(372, FUSS, 238))
	_terrassen_nur(q(372, 0, 212), q(428, 0.004, 238), 0.42, [Color("c97f5c"), Color("dba37c"), Color("b56a4c"), Color("e6c39c")])
	for k in 3:
		_steinstufe(q(372 + 2 * k, 0, 212), q(374 + 2 * k, FUSS * (3 - k) / 4.0, 231), 2)
	_dielenquer(q(328, RAND_UNTEN, 212), q(352, GAL, 238))
	_glatt("matt", q(328, 3.0, 212), q(351.9, 3.06, 238), HONIG.lerp(GRAUHOLZ, 0.6).darkened(0.2), HONIG.lerp(GRAUHOLZ, 0.6).darkened(0.2))
	for i in 7:
		var py := lerpf(213.5, 236.5, i / 6.0)
		_balken_grob(q(327.6, 2.93, py), q(351.6, 2.93, py), 0.14, 0.16)
	_balken_grob(q(351.7, 3.04, 211.8), q(351.7, 3.04, 238.2), 0.16, 0.24)
	f.lage = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), q(351.6, GAL, 212.4))
	_gitter(0.0, 18.0 * S)
	f.lage = Transform3D.IDENTITY
	_innentreppe()
	_einrichtung_haus()


const RAND_UNTEN := 3.11


## Dielen, die entlang z laufen
func _dielenquer(a: Vector3, b: Vector3) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(a.x, 0, b.z))
	_bretterboden(Vector3(0, a.y, 0), Vector3(b.z - a.z, b.y, b.x - a.x))
	f.lage = alt


## Ausgetretene Stufe aus einzelnen Steinen. lang: Achse
func _steinstufe(a: Vector3, b: Vector3, lang: int) -> void:
	var u := a[lang]
	while u < b[lang] - 0.05:
		var e := u + f.z(0.6, 1.1)
		if b[lang] - e < 0.4:
			e = b[lang]
		var p := a
		var o := b
		p[lang] = u + 0.004
		o[lang] = e - 0.004
		p.y = minf(a.y, b.y - 0.1) - 0.02
		o.y = b.y + f.z(-0.012, 0.004)
		f.stein("matt", p, o, MAUER[0].lerp(MAUER[1], f.z(0.2, 1.0)), MAUER[2], 0.025, 3, 0.035)
		u = e


## Offene Torflügel zu einem Steinbogen, an die Wand geklappt. Jeder ist halb so breit wie das Tor und oben rund,
## zusammen füllen sie den Bogen. wand: z der Wandfläche
func _bogentor(l: Array, y0: float, wand: float, farbe: Color, seiten := [-1.0, 1.0]) -> void:
	var alt := f.lage
	var hb: float = l[1] * 0.5
	var fuss: float = l[3] - l[4]
	var n := maxi(4, roundi(hb / 0.17))
	for s: float in seiten:
		# Der Flügel liegt vor den Bogensteinen, nicht in ihnen
		f.lage = alt * Transform3D(Basis(Vector3.UP, -s * f.z(0.03, 0.08)), Vector3(l[0] + s * (hb + 0.02), 0, wand + 0.125))
		var rand := func(u: float) -> float: return fuss - 0.03 + l[4] * sqrt(maxf(0.0, 1.0 - pow(1.0 - u, 2.0)))
		for i in n:
			var c := farbe.lerp(GRAUHOLZ, f.z(0.1, 0.35)).darkened(f.z(0, 0.1))
			var ua := float(i) / n
			var ub := float(i + 1) / n
			var a := Vector2(s * (hb * ua + 0.004), rand.call(ua))
			var b := Vector2(s * (hb * ub - 0.004), rand.call(ub))
			var u0 := y0 + f.z(0.03, 0.05)
			var e := [Vector2(a.x, u0), Vector2(b.x, u0), b, a]
			var fl := []
			for z: float in [-0.025, 0.025]:
				fl.append(PackedVector3Array(e.map(func(v: Vector2) -> Vector3: return Vector3(v.x, v.y, z))))
			for g in 4:
				var v: Vector2 = e[g]
				var w: Vector2 = e[(g + 1) % 4]
				fl.append(PackedVector3Array([Vector3(v.x, v.y, -0.025), Vector3(w.x, w.y, -0.025), Vector3(w.x, w.y, 0.025), Vector3(v.x, v.y, 0.025)]))
			f.koerper("matt", fl, 0.012, c, c.lightened(0.12))
		for y: float in [y0 + 0.35, fuss - 0.3]:
			_block(Vector3(minf(-s * 0.05, s * hb * 0.92), y, 0.02), Vector3(maxf(-s * 0.05, s * hb * 0.92), y + 0.08, 0.043), EISEN, EISEN.lightened(0.25), 0.01)
			f.rohr("matt", [Vector3(-s * 0.03, y - 0.05, 0.0), Vector3(-s * 0.03, y + 0.13, 0.0)], [0.028, 0.028], 7, EISEN, EISEN)  # Angel
			for k in 4:
				_knolle(Vector3(s * hb * (k + 0.5) / 4.4, y + 0.04, 0.043), 0.018, EISEN.lightened(0.15))
	f.lage = alt


## Fenster, hinter dem kein Raum liegt. Die Wand ist bei z = 0
func _fensterblind(x: float, y: float, b: float, h: float, farbe: Color, zu := false) -> void:
	_laden(x, y, b, h, farbe, zu)


## Glatter Putz vor einer Steinmauer, mit einer Türöffnung [Mitte, Breite, Höhe]
func _putzstreifen(x0: float, x1: float, y0: float, y1: float, farbe: Color, tor: Array) -> void:
	for t: Array in [[x0, tor[0] - tor[1] * 0.5, y0, y1], [tor[0] + tor[1] * 0.5, x1, y0, y1], [tor[0] - tor[1] * 0.5, tor[0] + tor[1] * 0.5, tor[2], y1]]:
		if t[1] - t[0] > 0.03 and t[3] - t[2] > 0.03:
			_blatt4(Vector3(t[0], t[2], 0.017), Vector3(t[1], t[2], 0.017), Vector3(t[1], t[3], 0.017), Vector3(t[0], t[3], 0.017), Vector3.BACK, farbe, farbe, "putz")
			_farbsockel(t[0], t[1], y0, y0 + 0.78, farbe.darkened(0.35)) if t[2] == y0 else null


## Holztreppe vom Podest zur Galerie, über Eck
func _innentreppe() -> void:
	var stufe := func(x0: float, x1: float, y0: float, y1: float, h: float) -> void:
		var c := HONIG.lerp(GRAUHOLZ, f.z(0.1, 0.8))
		_block(q(x0, h - 0.09, y0), q(x1, h + f.z(-0.008, 0.004), y1), c, c.lightened(0.12), 0.02)
	stufe.call(366, 372, 228, 229.6, 0.72)
	stufe.call(366, 372, 229.5, 231.1, 0.94)
	for k in 3:
		stufe.call(366 + k * 2, 367.96 + k * 2, 230.9, 238, 1.16)
	_glatt("matt", q(366.2, FUSS, 228.3), q(371.8, 0.63, 238), HOLZ.darkened(0.25), HOLZ.darkened(0.1))
	_glatt("matt", q(366.2, 0.6, 229.7), q(371.8, 0.85, 238), HOLZ.darkened(0.25), HOLZ.darkened(0.1))
	_glatt("matt", q(366.2, 0.8, 231.1), q(371.8, 1.07, 238), HOLZ.darkened(0.25), HOLZ.darkened(0.1))
	for k in 7:
		stufe.call(364 - 2 * k - 0.2, 366 - 2 * k, 231, 238, 1.16 + (GAL - 1.16) * (k + 1) / 7.0)
	for py: float in [231.4, 237.6]:
		_balken_grob(q(366.4, 1.0, py), q(352, GAL - 0.16, py), 0.12, 0.24)
	_balken_grob(q(366.2, FUSS, 231.2), q(366.2, 2.1, 231.2), 0.13, 0.13, 0.0, Vector3.RIGHT)
	_balken_grob(q(366.2, 2.05, 231.2), q(352, GAL + 0.9, 231.2), 0.08, 0.09)
	_balken_grob(q(352, GAL - 0.2, 231.1), q(352, GAL + 1.0, 231.1), 0.13, 0.13, 0.0, Vector3.RIGHT)


## Gemaltes Bild als flaches Relief im Holzrahmen
func _wandbild(x: float, y: float, b: float, h: float, nr: int) -> void:
	var grund: Color = [Color("33466a"), Color("e8d6b0"), Color("7d2f2a")][nr % 3]
	_block(Vector3(x - b * 0.5, y, -0.02), Vector3(x + b * 0.5, y + h, 0.035), grund, grund.lightened(0.1), 0.01)
	for q_: Array in [[x - b * 0.5, y - 0.03, x + b * 0.5, y - 0.03], [x - b * 0.5, y + h + 0.03, x + b * 0.5, y + h + 0.03], [x - b * 0.5, y - 0.06, x - b * 0.5, y + h + 0.06], [x + b * 0.5, y - 0.06, x + b * 0.5, y + h + 0.06]]:
		f.balken("matt", Vector3(q_[0], q_[1], 0.035), Vector3(q_[2], q_[3], 0.035), 0.075, 0.06, HOLZ.darkened(f.z(0, 0.2)), Vector3.BACK, 0.012)
	var m := Vector3(x, y + h * 0.5, 0.045)
	match nr % 3:
		0:  # zwei Fische
			for k in 2:
				var s := -1.0 if k else 1.0
				var o := m + Vector3(0.03 * s, 0.14 - k * 0.28, 0)
				var c: Color = [Color("e9b08a"), Color("9fc6c2")][k]
				f.lage = f.lage * Transform3D(Basis.IDENTITY, o)
				var p := PackedVector3Array()
				for i in 10:
					p.append(Vector3(cos(TAU * i / 10) * 0.2, sin(TAU * i / 10) * 0.075, 0))
				f.platt("matt", p, Vector3.BACK, c)
				f.platt("matt", PackedVector3Array([Vector3(-s * 0.17, 0, 0.002), Vector3(-s * 0.3, 0.09, 0.002), Vector3(-s * 0.3, -0.09, 0.002)]), Vector3.BACK, c.darkened(0.12))
				_knolle(Vector3(s * 0.12, 0.02, 0), 0.014, EISEN)
				f.lage = f.lage * Transform3D(Basis.IDENTITY, -o)
		1:  # Segelschiff
			f.platt("matt", PackedVector3Array([m + Vector3(-0.3, -0.1, 0), m + Vector3(0.32, -0.08, 0), m + Vector3(0.2, -0.22, 0), m + Vector3(-0.2, -0.22, 0)]), Vector3.BACK, ROT_BRETT)
			f.platt("matt", PackedVector3Array([m + Vector3(-0.2, -0.04, 0.002), m + Vector3(0.2, -0.04, 0.002), m + Vector3(0.16, 0.24, 0.002), m + Vector3(-0.16, 0.24, 0.002)]), Vector3.BACK, BLAU)
			f.balken("matt", m + Vector3(0, -0.12, 0.004), m + Vector3(0, 0.29, 0.004), 0.025, 0.01, HOLZ, Vector3.BACK, 0.002)
		2:  # Zitronenzweig
			f.balken("matt", m + Vector3(-0.24, -0.16, 0), m + Vector3(0.22, 0.16, 0), 0.025, 0.012, Color("6b4a30"), Vector3.BACK, 0.003)
			for i in 9:
				var u := i / 8.0
				var o := m + Vector3(lerpf(-0.24, 0.22, u), lerpf(-0.16, 0.16, u), 0.006)
				f.blatt_klein("matt", o, Vector3(-0.6 if i % 2 else 0.5, 0.7 if i % 2 else -0.6, 0.05).normalized(), Vector3.BACK, 0.13, 0.07, EFEU[0], EFEU[1])
			for o: Vector3 in [Vector3(-0.1, 0.05, 0), Vector3(0.12, -0.02, 0)]:
				_knolle(m + o, 0.045, Color("f6c834"))


## Liege für das Gastmahl: gedrechselte Beine, Polster und Kissen. Rücken bei z0, Länge entlang x
func _liege(a: Vector3, b: Vector3, stoff: Color, kopf: float) -> void:
	for x: float in [a.x + 0.09, b.x - 0.09]:
		for z: float in [a.z + 0.09, b.z - 0.08]:
			f.lage = Transform3D(Basis.IDENTITY, Vector3(x, a.y, z))
			f.dreh("matt", [Vector2(0.035, 0), Vector2(0.06, 0.05), Vector2(0.035, 0.1), Vector2(0.055, 0.17), Vector2(0.04, 0.26), Vector2(0.05, 0.3)], 9, [HOLZ, HOLZ.lightened(0.15), HOLZ])
	f.lage = Transform3D.IDENTITY
	_block(Vector3(a.x, a.y + 0.28, a.z), Vector3(b.x, a.y + 0.38, b.z), HOLZ, HOLZ.lightened(0.15), 0.025)
	var n := roundi((b.x - a.x) / 0.32)
	for i in n:
		var c := (stoff if i % 3 else stoff.lerp(KREIDE, 0.55)).darkened(f.z(0, 0.06))
		f.quader("matt", Vector3(lerpf(a.x + 0.04, b.x - 0.04, float(i) / n), a.y + 0.37, a.z + 0.03), Vector3(lerpf(a.x + 0.04, b.x - 0.04, (i + 1.0) / n) + 0.004, a.y + 0.53 + f.z(-0.012, 0.012), b.z + 0.01 + f.z(-0.02, 0.01)), c, c.lightened(0.08), 0.012, 0.045)
	for k in 2:
		var x := a.x + 0.27 + k * 0.05 if kopf < 0.0 else b.x - 0.27 - k * 0.05
		f.lage = Transform3D(Basis(Vector3.BACK, kopf * -0.35), Vector3(x, a.y + 0.6 + k * 0.03, lerpf(a.z + 0.2, b.z - 0.2, k)))
		f.stein("matt", Vector3(-0.17, -0.07, -0.19), Vector3(0.17, 0.07, 0.19), [KREIDE, stoff.darkened(0.25)][k], KREIDE, 0.05, 3, 0.06)
	f.lage = Transform3D.IDENTITY


func _truhe(a: Vector3, b: Vector3, c: Color) -> void:
	_bohlen(a, Vector3(b.x, b.y - 0.13, b.z), 0 if b.x - a.x > b.z - a.z else 2, 0.17, c)
	_block(Vector3(a.x - 0.02, b.y - 0.12, a.z - 0.01), Vector3(b.x + 0.02, b.y, b.z + 0.02), c.darkened(0.1), c.lightened(0.12), 0.035)
	for u: float in [0.22, 0.78]:
		if b.x - a.x > b.z - a.z:
			var x := lerpf(a.x, b.x, u)
			_block(Vector3(x - 0.035, a.y + 0.03, a.z - 0.025), Vector3(x + 0.035, b.y + 0.012, b.z + 0.03), EISEN, EISEN.lightened(0.2), 0.012)


func _obstschale(o: Vector3, r: float, c: Color, frucht: Color) -> void:
	f.lage = Transform3D(Basis.IDENTITY, o)
	f.dreh("matt", [Vector2(r * 0.4, 0), Vector2(r * 0.45, 0.02), Vector2(r * 0.9, r * 0.45), Vector2(r, r * 0.55), Vector2(r * 0.86, r * 0.5), Vector2(0, r * 0.3)], 12, [c, c, c.lightened(0.1), c.lightened(0.15), c.darkened(0.2)])
	for k in 6:
		_knolle(Vector3(cos(k * 1.26) * r * 0.5, r * 0.55, sin(k * 1.26) * r * 0.5) if k < 5 else Vector3(0, r * 0.75, 0), r * 0.27, frucht.darkened(f.z(0, 0.12)))
	f.lage = Transform3D.IDENTITY


func _kissen(o: Vector3, c: Color) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, f.z(-0.4, 0.4)), o)
	f.stein("matt", Vector3(-0.2, 0, -0.2), Vector3(0.2, 0.13, 0.2), c, c.lightened(0.1), 0.04, 3, 0.05)
	f.lage = Transform3D.IDENTITY


## Alles steht an den Wänden, die Mitte bleibt frei. Teppiche liegen flach, Lampen hängen über Kopfhöhe.
func _einrichtung_haus() -> void:
	f.lage = Transform3D.IDENTITY
	# Zimmer am Deck: Kontor des Hausherrn
	_grobtisch(q(334, FUSS, 212.2), q(346, FUSS + 0.88, 214.8))
	for k in 3:
		_sack(q(335.4 + k * 1.7, FUSS + 0.88, 213.4), 0.14)
	var w := q(342.5, FUSS + 0.88, 213.5)
	f.rohr("matt", [w, w + Vector3(0, 0.45, 0)], [0.03, 0.015], 7, EISEN, EISEN)
	f.rohr("matt", [w + Vector3(-0.25, 0.41, 0), w + Vector3(0.25, 0.45, 0)], [0.014, 0.014], 6, EISEN, EISEN)
	for x: float in [-0.25, 0.25]:
		f.rohr("matt", [w + Vector3(x, 0.43, 0), w + Vector3(x, 0.14, 0), w + Vector3(x, 0.1, 0), w + Vector3(x, 0.09, 0)], [0.006, 0.006, 0.11, 0.0], 11, Color("b98a4a"), Color("d0a565"))
	_block(q(344.2, FUSS + 0.885, 212.7), q(345.8, FUSS + 0.915, 214.3), HOLZ, Color("5a4636"), 0.01)
	_holzfass(Transform3D(Basis.IDENTITY, q(340.75, FUSS, 236.4)).scaled_local(Vector3(0.52, 0.98, 0.52)))
	_teppich(q(338.5, FUSS + 0.012, 225.5), 2.3, 1.35, 0.05, Color("a5493a"))
	# Podest: Schriftrollen
	_bord(q(354, FUSS, 212.1), q(363, FUSS + 1.9, 214.4), 4, 2)
	# Dachwohnung: Gastmahl
	_liege(q(379, 0, 235), q(392, 0.62, 238), Color("5c7fa0"), 1.0)
	_liege(q(397, 0, 234.6), q(406, 0.62, 238), Color("a8483c"), -1.0)
	_grobtisch(q(414, 0, 235.1), q(422, 0.85, 238))
	_obstschale(q(416, 0.85, 236.6), 0.19, TONE[1], Color("f0b43c"))
	_krug(q(418.6, 0.85, 236.9), 0.36, TONE[0])
	_obstschale(q(420.6, 0.85, 236.4), 0.13, Color("5f8a8a"), Color("6a3576"))
	_bord(q(380, 0, 212.1), q(391, 1.9, 214.6), 4, 0)
	_amphorenwand()
	_hausaltar(q(426.4, 0, 214.75))
	_teppich(q(400, 0.016, 226), 3.4, 1.7, -0.04, Color("41608a"))
	_teppich(q(383, 0.016, 225), 2.0, 1.3, 0.09, Color("8f5a3c"))
	# Galerie: Bett, Truhe, Schreibtisch
	_liege(q(334, GAL, 212.2), q(345, GAL + 0.62, 217), Color("6f8f6a"), -1.0)
	_truhe(q(346.4, GAL + 0.01, 212.2), q(350.6, GAL + 0.6, 214.8), HONIG.lerp(GRAUHOLZ, 0.4).darkened(0.12))
	_grobtisch(q(333.4, GAL, 232.5), q(336, GAL + 0.85, 237.5))
	_block(q(333.7, GAL + 0.852, 233.4), q(335.7, GAL + 0.862, 235.6), Color("ecdcb6"), Color("f3e6c8"), 0.003)
	f.rohr("matt", [q(334, GAL + 0.89, 236), q(335.6, GAL + 0.89, 236.6)], [0.035, 0.035], 9, Color("ead9b4"), Color("f3e6c8"))
	_teppich(q(341, GAL + 0.012, 225), 1.9, 1.2, 0.03, Color("b9803f"))
	# Bilder an den freien Wandflächen
	for b: Array in [[372.8, 238, 0, 1.45, 1.0, 0.75, 2], [393.0, 238, 0, 1.45, 0.85, 0.85, 0], [405.6, 212, 2, 1.45, 0.9, 0.75, 1]]:
		f.lage = Transform3D(Basis(Vector3.UP, PI if b[2] == 0 else 0.0), q(b[0], 0, b[1]))
		_wandbild(0, b[3], b[4], b[5], b[6])
	f.lage = Transform3D.IDENTITY
	for p: Array in [[339, 2.42, 219, 0.35], [361, 3.25, 222, 1.9], [387, 2.75, 225, 1.4], [408, 2.75, 225, 1.4]]:
		_haengelampe(q(p[0], p[1], p[2]), p[3])
		_lampe(q(p[0], p[1] - 0.15, p[2]), "ffb060", 7.0, 1.7)
	# Kräuterbunde an den Bundbalken
	for px: float in [384.0, 402.0]:
		for k in 4:
			var m := q(px, 3.86, 214.5 + k * 1.6)
			f.rohr("matt", [m + Vector3(0, 0.3, 0), m], [0.008, 0.02], 5, SEIL, SEIL)
			f.krone("blatt", m - Vector3(0, 0.12, 0), Vector3(0.09, 0.18, 0.09), 16, 0.12, EFEU[0], [EFEU[1], FLIEDER[1], Color("c9a24a"), EFEU[1]][k], 0.9, true)


func _amphorenwand() -> void:
	_bord(q(424.7, 0, 229), q(428, 1.9, 237), 3, 1)


## Hausaltar für die Schutzgeister, mit kleinem Ziegeldach und Öllampe
func _hausaltar(o: Vector3) -> void:
	_ton = MAUER
	_mauerwerk(o + Vector3(-0.28, 0, -0.48), o + Vector3(0.28, 0.95, 0.48), 2, 0.3, 0.12, 0.45)
	f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), o + Vector3(0.12, 0.95, 0))
	_block(Vector3(-0.36, 0, -0.14), Vector3(0.36, 0.72, -0.08), Color("7d2f2a"), Color("7d2f2a"), 0.01)
	for x: float in [-0.33, 0.33]:
		_trommelsaeule(Vector3(x, 0, 0.12), 0.72, 0.045, 0.0)
	for s: float in [-1.0, 1.0]:
		f.balken("matt", Vector3(s * 0.48, 0.72, 0.03), Vector3(0, 1.0, 0.03), 0.4, 0.06, TONE[0], Vector3.UP, 0.02)
	for x: float in [-0.13, 0.11]:  # zwei kleine Figuren
		f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), o + Vector3(0.12, 0.95, 0)) * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.02))
		f.dreh("matt", [Vector2(0.06, 0), Vector2(0.07, 0.03), Vector2(0.045, 0.06), Vector2(0.065, 0.2), Vector2(0.075, 0.28), Vector2(0.025, 0.32), Vector2(0.045, 0.37), Vector2(0.03, 0.43), Vector2(0, 0.44)], 10, [Color("b98a4a"), Color("cda06a")])
	f.lage = Transform3D.IDENTITY
	_flamme(o + Vector3(-0.17, 0.99, 0.32), 0.07, 2)
	_obstschale(o + Vector3(-0.17, 0.95, 0.32), 0.07, TONE[1], TONE[1])


# --- Kleine Dinge auf den Terrassen ---

## Zitronenbaum im niedrigen Topf
func _zitrone(o: Vector3, g: float) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, f.z(0, 3)), o)
	var c: Color = TONE[wuerfel(5)]
	f.dreh("matt", [Vector2(0.24, 0), Vector2(0.33, 0.32), Vector2(0.385, 0.34), Vector2(0.385, 0.44), Vector2(0.32, 0.44), Vector2(0.3, 0.38)], 15, [c, c.lightened(0.1), c.lightened(0.05), c.lightened(0.2), c.darkened(0.2)])
	f.dreh("matt", [Vector2(0.31, 0.39), Vector2(0, 0.42)], 12, [Color("5f4430")])
	f.rohr("matt", [Vector3(0, 0.3, 0), Vector3(0.05, 0.9, 0.03) * g, Vector3(-0.03, 1.4, 0) * g], [0.06, 0.045, 0.03], 8, HOLZ, GRAUHOLZ)
	for k in 5:
		f.krone("blatt", Vector3(f.z(-0.25, 0.25), f.z(1.4, 1.95), f.z(-0.25, 0.25)) * g, Vector3(0.4, 0.36, 0.4) * g, 34, 0.24 * g, EFEU[0], EFEU[1], 0.6, true)
	for k in 9:
		var w := k * 2.4
		_knolle(Vector3(cos(w) * 0.5, f.z(1.25, 1.9), sin(w) * 0.5) * g, 0.065, Color("f6c834"))
	f.lage = Transform3D.IDENTITY


## Händlerecke: Kisten und Krüge hinten, Stoffballen vorn, darüber das Sonnensegel
func _haendlerecke() -> void:
	f.lage = Transform3D.IDENTITY
	for p: Array in [[284.6, 157.2, 2.55], [301.4, 157.2, 2.45]]:
		_stange(q(p[0], 0, p[1]), p[2])
	var z := [[q(283.5, 3.15, 127.6), q(304, 3.1, 127.6)], [q(283.2, 2.72, 143), q(304, 2.68, 143)], [q(283.3, 2.66, 158.5), q(303, 2.55, 158)]]
	for r in 2:
		for i in 10:
			var u0 := i / 10.0
			var u1 := (i + 1) / 10.0
			for k in 4:
				var v0 := k / 4.0
				var v1 := (k + 1) / 4.0
				var e := []
				for uv: Array in [[u0, v0], [u1, v0], [u1, v1], [u0, v1]]:
					var o: Vector3 = (z[r][0] as Vector3).lerp(z[r][1], uv[0]).lerp((z[r + 1][0] as Vector3).lerp(z[r + 1][1], uv[0]), uv[1])
					e.append(o - Vector3(0, 0.2 * sin(PI * uv[1]) + 0.06 * sin(PI * uv[0] * 3.0) * sin(PI * uv[1]), 0))
				var nn: Vector3 = (e[1] - e[0]).cross(e[3] - e[0]).normalized()
				nn = nn if nn.y > 0 else -nn
				var c := (Color("c9705a") if i % 4 == 1 else TUCH).darkened(f.z(0, 0.05))
				f.platt("matt", PackedVector3Array(e), nn, c)
				f.platt("matt", PackedVector3Array(e.map(func(v: Vector3) -> Vector3: return v - Vector3(0, 0.02, 0))), -nn, c.darkened(0.1))
	_holzkiste(q(283.7, 0, 127.4), q(289.6, 1.0, 135.8))
	_holzkiste(q(290.0, 0, 127.6), q(296.4, 0.92, 135.4))
	_holzkiste(q(297, 0, 127.4), q(302.8, 1.0, 135.9))
	for p: Array in [[285.6, 1.0, 130, 0.5], [288, 1.0, 133, 0.42], [299, 1.0, 130.5, 0.55], [301, 1.0, 133.5, 0.4]]:
		_krug(q(p[0], p[1], p[2]), p[3], TONE[wuerfel(5)])
	_sack(q(293, 0.92, 131.5), 0.3)
	var stoffe := [Color("3f6a8c"), Color("b4553f"), Color("e6c98a"), Color("71578a"), Color("4b8a7c"), Color("f0e2c2")]
	_bretterboden(q(283.7, 0.02, 145.6), q(301.8, 0.1, 155.4))
	for r in 3:  # Ballen, die Rollen liegen quer
		for k in 7 - r:
			var g := 0.235
			_ballen_rolle(q(285.6 + r * 1.3 + k * 2.55, 0.1 + g + r * 0.39, 150.5 + f.z(-0.3, 0.3)), 1.6 - f.z(0, 0.1), g * f.z(0.93, 1.0), stoffe[(r * 3 + k * 2 + k / 3) % 6].darkened(f.z(0, 0.1)))
	f.lage = Transform3D.IDENTITY


## Gemauerter Rauchabzug mit Ziegelhut
func _rauchfang(x0: float, x1: float, y0: float, y1: float, h0: float, h1: float, raucht := false) -> void:
	_ton = BRICK
	f.lage = Transform3D.IDENTITY
	_mauerwerk(q(x0, h0, y0), q(x1, h1 - 0.28, y1), 2, 0.2, 0.0, 0.42, 0.0)
	_ton = MAUER
	_mauerwerk(q(x0 - 0.5, h1 - 0.29, y0 - 0.5), q(x1 + 0.5, h1 - 0.1, y1 + 0.5), 2, 0.2, 0.0, 0.6, 0.0)
	_block(q(x0 + 1.2, h1 - 0.12, y0 + 1.2), q(x1 - 1.2, h1 - 0.08, y1 - 1.2), TEER, TEER, 0.01)
	for p: Array in [[x0 + 0.5, y0 + 0.5], [x1 - 0.5, y0 + 0.5], [x0 + 0.5, y1 - 0.5], [x1 - 0.5, y1 - 0.5]]:
		f.stein("matt", q(p[0] - 0.45, h1 - 0.11, p[1] - 0.45), q(p[0] + 0.45, h1 + 0.24, p[1] + 0.45), BRICK[1], BRICK[2], 0.03, 2, 0.02)
	var m := (y0 + y1) * 0.5
	var xm := (x0 + x1) * 0.5
	_ziegelflaeche(q(xm, h1 + 0.52, y0 - 1.2), q(xm, h1 + 0.52, y1 + 1.2), q(x0 - 1.4, h1 + 0.26, y0 - 1.2))
	_ziegelflaeche(q(xm, h1 + 0.52, y0 - 1.2), q(xm, h1 + 0.52, y1 + 1.2), q(x1 + 1.4, h1 + 0.26, y0 - 1.2))
	_first(q(xm, h1 + 0.53, y1 + 1.3), q(xm, h1 + 0.53, y0 - 1.3), 0.1)
	if raucht:
		_rauch(q(xm, h1 + 0.6, m))


## Lichtschacht: flacher Rahmen, darin ein Holzrost. Man läuft einfach darüber.
func _lichtschacht(x0: float, x1: float, y0: float, y1: float, h: float) -> void:
	f.lage = Transform3D.IDENTITY
	var a := q(x0, h, y0)
	var b := q(x1, h + 0.15, y1)
	_glatt("matt", a + Vector3(0.1, 0, 0.1), Vector3(b.x - 0.1, h + 0.045, b.z - 0.1), Color("2c3658"), Color("2c3658"))
	_balken_grob(Vector3(a.x, h + 0.08, a.z + 0.08), Vector3(b.x, h + 0.08, a.z + 0.08), 0.16, 0.15)
	_balken_grob(Vector3(a.x, h + 0.08, b.z - 0.08), Vector3(b.x, h + 0.08, b.z - 0.08), 0.16, 0.15)
	_balken_grob(Vector3(a.x + 0.08, h + 0.075, a.z + 0.1), Vector3(a.x + 0.08, h + 0.075, b.z - 0.1), 0.16, 0.14)
	_balken_grob(Vector3(b.x - 0.08, h + 0.075, a.z + 0.1), Vector3(b.x - 0.08, h + 0.075, b.z - 0.1), 0.16, 0.14)
	var n := maxi(2, roundi((b.x - a.x) / 0.24))
	for i in range(1, n):
		var x := lerpf(a.x, b.x, float(i) / n) + f.z(-0.012, 0.012)
		f.balken("matt", Vector3(x, h + 0.105, a.z + 0.12), Vector3(x + f.z(-0.015, 0.015), h + 0.105, b.z - 0.12), 0.055, 0.05, GRAUHOLZ.darkened(f.z(0.05, 0.3)))
	var m := maxi(2, roundi((b.z - a.z) / 0.5))
	for i in range(1, m):
		var z := lerpf(a.z, b.z, float(i) / m)
		f.balken("matt", Vector3(a.x + 0.12, h + 0.07, z), Vector3(b.x - 0.12, h + 0.07, z), 0.06, 0.05, GRAUHOLZ.darkened(0.3))


## Bretterwand mit krummen Pfosten und Ranken, von beiden Seiten zu sehen
func _trennwand(y0: float, y1: float, h: float, hoch: float, farben: Array) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), q(114, h, (y0 + y1) * 0.5))
	var l := (y1 - y0) * 0.5 * S
	# Weidengeflecht, von beiden Seiten gleich und dicht
	_block(Vector3(-l + 0.05, 0.03, -0.012), Vector3(l - 0.05, hoch - 0.14, 0.012), HOLZ.darkened(0.35), HOLZ.darkened(0.3), 0.004)
	for feld: float in [-1.0, 0.0]:
		var links := feld * (l - 0.08)
		var weit := (l - 0.08) / 6.0
		for k in range(1, 6):
			f.rohr("matt", [Vector3(links + k * weit, 0.0, 0), Vector3(links + k * weit, hoch - 0.12, 0)], [0.024, 0.02], 6, HOLZ, HOLZ)
		var y := 0.09
		var reihe := 0
		while y < hoch - 0.2:
			var c := Color("b08a5c").lerp(GRAUHOLZ, f.z(0.1, 0.6)).darkened(f.z(0, 0.18))
			var zug := []
			for k in 7:
				zug.append(Vector3(links + k * weit, y + f.z(-0.012, 0.012), 0.0 if k in [0, 6] else (0.045 if (k + reihe) % 2 else -0.045)))
			f.rohr("matt", zug, [0.034, 0.034, 0.034, 0.034, 0.034, 0.034, 0.034], 5, c, c.lightened(0.08))
			y += 0.082
			reihe += 1
	for x: float in [-l + 0.08, 0.0, l - 0.08]:
		_balken_grob(Vector3(x, 0, 0), Vector3(x + f.z(-0.03, 0.03), hoch, 0), 0.2, 0.24, 0.0, Vector3.RIGHT)
	_balken_grob(Vector3(-l, hoch - 0.1, 0), Vector3(l, hoch - 0.08, 0), 0.24, 0.14)
	var hin := f.lage
	for s in 2:
		f.lage = hin * Transform3D(Basis(Vector3.UP, PI * s), Vector3(0, 0, 0.06 if s == 0 else -0.06))
		_ranke([Vector3(-l + 0.3, 0, 0), Vector3(-l * 0.5, 1.2, 0), Vector3(-0.1, 1.9, 0), Vector3(l * 0.7, 2.15, 0)], 0.27, farben[s], 8.0)
	f.lage = Transform3D.IDENTITY


## Haus am Rand. waende: [Seite, Bodenhöhe davor, Türen [px …], Fenster [px …]], First: "x" oder "y"
func _randhaus(x0: float, x1: float, y0: float, y1: float, h: float, first: String, hoch: float, farbe: Color, sockel: Color, laden: Color, ton: Color, waende: Array, fachwerk := false) -> void:
	_kern(q(x0, -9, y0), q(x1, h - 0.05 + fposmod(x0 + y0, 7.0) * 0.004, y1), farbe)
	_dachton = ton
	for w: Array in waende:
		var s: int = w[0]
		var boden: float = w[1]
		var l := _wand(q(x0, boden, y0), q(x1, h, y1), s)
		var hin := f.lage
		var ort := func(p: float) -> float:
			var m := (x0 + x1) * 0.5 if s % 2 == 0 else (y0 + y1) * 0.5
			return (p - m) * S * (1.0 if s in [0, 3] else -1.0)
		var tueren: Array = (w[2] as Array).map(func(p: float) -> Array: return [ort.call(p), 2.0])
		if fachwerk:  # unten grauer Stein, oben Bretter
			_ton = MAUER
			_steinwand(-l, l, -0.1, 2.75, 0.2, [])
			_balken_grob(Vector3(-l, 2.85, 0.02), Vector3(l, 2.86, 0.02), 0.22, 0.24)
			f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.12))
			_brettwand(-l, l, 2.9, h - boden, [], GRAUHOLZ)
			f.lage = hin
			var n := maxi(2, roundi(l * 2.0 / 2.6))
			for i in n + 1:
				var x := lerpf(-l + 0.1, l - 0.1, float(i) / n)
				_balken_grob(Vector3(x, 2.9, 0.03), Vector3(x + f.z(-0.03, 0.03), h - boden, 0.03), 0.18, 0.16, 0.0, Vector3.RIGHT)
		else:
			_putzwand(l, h - boden + 0.03 + s * 0.006, farbe, sockel, 0.85, tueren)
			_platzer(f.z(-0.7, 0.7) * l, 1.1, f.z(0.4, 0.75))
		for t: Array in tueren:
			_ton = MAUER
			_tuer(t[0], 1.3, 2.2, laden)
		var nr := 0
		for p: float in w[3]:
			var y := 3.15 if fachwerk else (1.35 if h - boden < 4.0 else 1.5 + (nr % 2) * 0.05)
			_laden(ort.call(p), y, 0.85, 1.0, laden, nr % 3 == 2)
			if nr % 2 == 0:
				_blumenkasten(ort.call(p), y - 0.06, nr + int(x0))
			if h - boden > 4.6 and not fachwerk:
				_laden(ort.call(p) + 0.05, 3.55, 0.75, 0.9, laden, nr % 2 == 1)
			nr += 1
		var giebel: bool = (first == "x") == (s % 2 == 1)
		if giebel:
			var hh := h - boden
			f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, hh, 0))
			f.tri("putz", Vector3(-l, 0, 0), Vector3(l, 0, 0), Vector3(0, hoch - 0.1, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK, farbe, farbe, farbe)
			for k in 12:  # Streifen dahinter: Das krumme Haus zieht Giebel und Wand sonst einen Spalt weit auseinander
				var g0 := lerpf(-l + 0.3, l - 0.3, k / 12.0)
				var g1 := lerpf(-l + 0.3, l - 0.3, (k + 1) / 12.0)
				f.platt("putz", PackedVector3Array([Vector3(g0, -0.3, -0.04), Vector3(g1, -0.3, -0.04), Vector3(g1, minf(0.25, (l - absf(g1)) / l * (hoch - 0.1)), -0.04), Vector3(g0, minf(0.25, (l - absf(g0)) / l * (hoch - 0.1)), -0.04)]), Vector3.BACK, farbe)
			_laden(0, 0.25, 0.7, 0.8, laden) if hoch > 1.7 else null
	f.lage = Transform3D.IDENTITY
	_ton = MAUER
	var seiten := waende.map(func(w: Array) -> int: return w[0])
	for e: Array in [[x1, y0, 1, 2], [x1, y1, 1, 0], [x0, y0, 3, 2], [x0, y1, 3, 0]]:
		if e[2] in seiten or e[3] in seiten:
			_eckquader(q(e[0], 0, e[1]), Vector2(1 if e[2] == 1 else -1, 1 if e[3] == 0 else -1), 0.0, h - 0.1)
	var u := 2.4
	if first == "x":
		var m := (y0 + y1) * 0.5
		var fall := hoch / ((y1 - y0) * 0.5) * u
		_ziegelflaeche(q(x0 - u, h + hoch + 0.1, m), q(x1 + u, h + hoch + 0.1, m), q(x0 - u, h - fall + 0.1, y0 - u), 0.18)
		_ziegelflaeche(q(x0 - u, h + hoch + 0.1, m), q(x1 + u, h + hoch + 0.1, m), q(x0 - u, h - fall + 0.1, y1 + u), 0.18)
		_first(q(x0 - u, h + hoch + 0.13, m), q(x1 + u, h + hoch + 0.13, m))
		_sparren(q(x0, h - fall, y0 - u + 0.6), q(x1, h - fall, y0 - u + 0.6), Vector3.FORWARD)
	else:
		var m := (x0 + x1) * 0.5
		var fall := hoch / ((x1 - x0) * 0.5) * u
		_ziegelflaeche(q(m, h + hoch + 0.1, y0 - u), q(m, h + hoch + 0.1, y1 + u), q(x0 - u, h - fall + 0.1, y0 - u), 0.18)
		_ziegelflaeche(q(m, h + hoch + 0.1, y0 - u), q(m, h + hoch + 0.1, y1 + u), q(x1 + u, h - fall + 0.1, y0 - u), 0.18)
		_first(q(m, h + hoch + 0.13, y1 + u), q(m, h + hoch + 0.13, y0 - u))
		_sparren(q(x1 + u - 0.6, h - fall, y0), q(x1 + u - 0.6, h - fall, y1), Vector3.RIGHT)
		_sparren(q(x0 - u + 0.6, h - fall, y0), q(x0 - u + 0.6, h - fall, y1), Vector3.LEFT)


## Brüstung aus Bruchstein mit Deckplatten, darauf Blumentröge
func _bruestung(x0: float, x1: float, y0: float, y1: float, h: float, oben: float, bunt := 0) -> void:
	f.lage = Transform3D.IDENTITY
	_ton = [MAUER, SAND_STEIN][bunt % 2]
	var laengs := x1 - x0 > y1 - y0
	_mauerwerk(q(x0, h - 0.05, y0), q(x1, oben, y1), 0 if laengs else 2, 0.36, 0.14, 0.75)
	var lang := (x1 - x0) if laengs else (y1 - y0)
	var n := int(lang / 26.0)
	for i in n:
		var u := (i + 0.5) / n
		var o := q(lerpf(x0, x1, u) if laengs else (x0 + x1) * 0.5, oben, (y0 + y1) * 0.5 if laengs else lerpf(y0, y1, u))
		f.lage = Transform3D(Basis.IDENTITY if laengs else Basis(Vector3.UP, PI * 0.5), o)
		var c: Color = TONE[wuerfel(5)]
		f.stein("matt", Vector3(-0.5, 0, -0.12), Vector3(0.5, 0.19, 0.12), c, c.lightened(0.1), 0.02, 2, 0.025)
		for k in 6:
			var farbe: Array = [ROT, WEISS, FLIEDER][(i + bunt) % 3]
			f.krone("blatt", Vector3(-0.42 + k * 0.17, 0.25, 0), Vector3(0.17, 0.15, 0.15), 16, 0.17, EFEU[0] if k % 2 else farbe[0], EFEU[1] if k % 2 else farbe[1], 0.7, true)
	f.lage = Transform3D.IDENTITY


## Holzsteg an der Rückseite, auf Streben über der Gasse
func _rueckensteg() -> void:
	f.lage = Transform3D.IDENTITY
	_bretterboden(q(163, W14 - 0.1, 240), q(198, W14, 249))
	_bretterboden(q(233, 0.05, 239.1), q(319, 0.15, 253))
	var a := q(198, W14 + 0.02, 239)
	var b := q(236, 0.17, 239)
	var d := (b - a).normalized()
	f.lage = Transform3D(Basis(d, Vector3.BACK.cross(d), Vector3.BACK), a)
	var lang := a.distance_to(b)
	var n := roundi(lang / 0.33)
	for i in n:
		var c := GRAUHOLZ.lerp(HONIG, f.z(0, 0.8)).darkened(f.z(0, 0.16))
		_block(Vector3(lang * i / n + 0.006, -0.09, f.z(0, 0.05)), Vector3(lang * (i + 1) / n - 0.006, f.z(-0.01, 0.014), 11.0 * S - f.z(0, 0.05)), c, c.lightened(0.1), 0.016)
	_gitterschraeg(lang, 10.7 * S)
	f.lage = Transform3D.IDENTITY
	for g: Array in [[q(163.4, W14, 248.8), 34.0 * S, 0.0], [q(236.4, 0.15, 252.6), 82.0 * S, 0.0], [q(162.8, W14, 249), 8.6 * S, PI * 0.5], [q(318.6, 0.15, 252.4), 11.8 * S, PI * 0.5]]:
		f.lage = Transform3D(Basis(Vector3.UP, g[2]), g[0])
		_gitter(0.0, g[1])
	f.lage = Transform3D.IDENTITY
	for px: float in [166.0, 182.0, 197.0, 215.0, 240.0, 262.0, 284.0, 302.0, 316.0]:
		var y := W14 - 0.2 if px < 198.0 else (0.75 if px < 230.0 else -0.05)
		var py := 248.0 if px < 200.0 else 251.5
		_balken_grob(q(px, y - 0.1, 238), q(px, y - 0.1, py + 1.0), 0.18, 0.2)
		_balken_grob(q(px, y - 2.3, 238.5), q(px, y - 0.15, py), 0.16, 0.18)


const W14 := 1.4


func _gitterschraeg(lang: float, z: float) -> void:
	var n := 6
	var ab := atan2(1.23, 6.65)
	for i in n + 1:
		var x := lang * i / n
		var hin := f.lage
		f.lage = hin * Transform3D(Basis(Vector3.BACK, ab), Vector3(x, 0, z))
		_balken_grob(Vector3.ZERO, Vector3(0, 1.0, 0), 0.12, 0.12, 0.0, Vector3.RIGHT)
		f.lage = hin
	for y: float in [0.12, 0.55, 0.95]:
		_balken_grob(Vector3(0, y, z), Vector3(lang, y, z), 0.09, 0.08)


## Kräuterbeet in einem Steintrog (Deckung im Osten)
func _kraeuterbeet() -> void:
	f.lage = Transform3D.IDENTITY
	_ton = SAND_STEIN
	var a := q(480, 0, 187)
	var b := q(488.5, 0.98, 206)
	for w: Array in [[a, Vector3(a.x + 0.3, b.y, b.z), 2], [Vector3(b.x - 0.3, 0, a.z), b, 2], [Vector3(a.x + 0.28, 0, a.z), Vector3(b.x - 0.28, b.y - 0.01, a.z + 0.3), 0], [Vector3(a.x + 0.28, 0, b.z - 0.3), Vector3(b.x - 0.28, b.y - 0.01, b.z), 0]]:
		_mauerwerk(w[0], w[1], w[2], 0.3, 0.13, 0.6)
	_glatt("matt", Vector3(a.x + 0.2, 0.7, a.z + 0.2), Vector3(b.x - 0.2, 0.88, b.z - 0.2), Color("5f4430"), Color("6b4e36"))
	for k in 26:
		var o := Vector3(f.z(a.x + 0.42, b.x - 0.42), 0.88, f.z(a.z + 0.45, b.z - 0.45))
		if k % 3 == 0:
			f.krone("blatt", o + Vector3(0, 0.12, 0), Vector3(0.2, 0.17, 0.2), 18, 0.17, EFEU[0], EFEU[1], 0.6, true)
		else:
			f.grasbueschel("blatt", o, 12, f.z(0.25, 0.42), 0.12, Color("5f8a4c"), [FLIEDER[1], FLIEDER[0], Color("c4d080")][k % 3])


# --- Zusammenbau ---

## Große alte Schirmpinie nach dem Vorbild der Werft: knorriger Stamm mit Schuppenrinde, drei geschwungene Hauptäste,
## abgebrochene Aststümpfe und eine dichte Krone, hier besonders breit. Sie wächst unten aus der Straße, ab Mauerhöhe sieht
## man den Stamm. hoch: Oberkante der Krone, weit: ihr Halbmesser
func _schirmpinie(o: Vector3, hoch: float, weit: float, k: float, q_: float, dreh: float) -> void:
	var alt := f.lage
	var u := -1.0  # ab hier ist der Stamm über der Mauer zu sehen
	var g := (hoch - u) / 9.7
	var b := weit / 4.6  # so viel breiter sind Äste und Krone
	f.lage = Transform3D(Basis(Vector3.UP, dreh), Vector3(o.x, u, o.z))
	f.rohr("matt", [Vector3(-0.15 * k, o.y - u - 0.4, 0) * Vector3(g, 1, g), Vector3(-0.12 * k, (o.y - u) * 0.5, 0) * Vector3(g, 1, g), Vector3(-0.1 * k, 0.1, 0) * g], [0.85 * g, 0.6 * g, 0.52 * g], 9, Color("7d5240"), Color("8a5b45"))
	_rindenstamm(f, [Vector3(-0.1 * k, -0.25, 0) * g, Vector3(0.1 * k, 0.9, q_ * 0.4) * g, Vector3(0.42 * k, 2.2, q_ * 0.8) * g, Vector3(0.34 * k, 3.4, q_ * 0.4) * g, Vector3(-0.2 * k, 4.6, -q_ * 0.8) * g, Vector3(-0.28 * k, 5.6, -q_ * 0.6) * g, Vector3(0.05, 6.7, 0) * g, Vector3(0.1, 7.9, 0) * g],
		[0.54 * g, 0.47 * g, 0.4 * g, 0.38 * g, 0.36 * g, 0.31 * g, 0.2 * g, 0.1 * g], 9)
	for e: Array in [
		[0.21, Vector3(-0.28 * k, 5.4, -q_ * 0.6), Vector3(0.8 * b, 5.9, 0.35), Vector3(1.25 * b, 6.9, 0.1), Vector3(2.5 * b, 7.9, 0.6 * b)],
		[0.18, Vector3(-0.22 * k, 4.8, -q_ * 0.75), Vector3(-1.0 * b, 5.6, -0.1), Vector3(-1.3 * b, 6.8, -0.7 * b), Vector3(-2.6 * b, 7.9, -0.8 * b)],
		[0.15, Vector3(-0.1 * k, 6.2, 0), Vector3(-0.15, 6.6, 0.9 * b), Vector3(0.5 * b, 7.3, 1.3 * b), Vector3(0.1, 8.1, 2.4 * b)],
		[0.12, Vector3(0.0, 6.6, 0), Vector3(0.3, 7.0, -0.8 * b), Vector3(-0.1, 7.6, -1.5 * b), Vector3(0.7 * b, 8.1, -2.4 * b)],
		[0.1, Vector3(1.2 * b, 6.8, 0.1), Vector3(1.7 * b, 7.1, -0.5 * b), Vector3(2.0 * b, 7.9, -1.4 * b)],
		[0.09, Vector3(-1.25 * b, 6.6, -0.6 * b), Vector3(-1.9 * b, 7.0, 0.1), Vector3(-2.1 * b, 7.9, 1.0 * b)]]:
		var r: float = e[0] * g
		var weg := e.slice(1).map(func(v: Vector3) -> Vector3: return v * g)
		_rindenstamm(f, weg, [r, r * 0.82, r * 0.62, r * 0.3], 6)
	for e: Array in [[Vector3(0.42 * k, 2.9, q_ * 0.7), Vector3(0.8 * k, 0.35, 0.3)], [Vector3(-0.12 * k, 4.3, -q_ * 0.7), Vector3(-0.85 * k, 0.3, -0.35)]]:  # abgebrochene Äste
		var v: Vector3 = e[0] * g
		var d: Vector3 = e[1] * g * f.z(0.7, 1.1)
		_rindenstamm(f, [v, v + d * 0.55, v + d + Vector3(0, 0.12, 0) * g], [0.13 * g, 0.1 * g, 0.07 * g], 5)
	for e: Array in [[Vector3(0.2, 9.0, 0), Vector3(2.7, 1.45, 2.6), 250], [Vector3(2.75, 8.1, 0.7), Vector3(1.75, 0.7, 1.6), 84], [Vector3(-2.7, 8.25, -0.8), Vector3(1.85, 0.7, 1.7), 88],
			[Vector3(0.1, 8.2, 2.6), Vector3(1.8, 0.66, 1.6), 80], [Vector3(0.8, 8.3, -2.6), Vector3(1.7, 0.68, 1.55), 76], [Vector3(-2.2, 8.0, 1.5), Vector3(1.4, 0.58, 1.3), 56], [Vector3(2.4, 8.0, -1.6), Vector3(1.35, 0.6, 1.3), 56]]:
		f.krone("blatt", e[0] * Vector3(b, g, b), e[1] * Vector3(b, g, b), e[2], 0.98 * g, Color("2f6b48"), Color("8fb84a"), 0.5)
	f.lage = alt


## Stamm oder Ast entlang einer weichen Kurve: leicht knollig, in ruhigen Farbflächen, dazu wenige flache Rindenplatten
func _rindenstamm(w: Form, punkte: Array, radien: Array, n: int) -> void:
	var grund := Color("8a5b45")
	var bahn := range(n).map(func(_k: int) -> Color: return grund.darkened(w.z(0.0, 0.14)))  # breite Bahnen den Stamm hinauf
	var fern_ := _fern_von(w.lage * (punkte[0] as Vector3)) > 6.0
	var ringe := []
	var je := 3 if n > 6 else 2
	for i in (punkte.size() - 1) * je + 1:
		var s := mini(i / je, punkte.size() - 2)
		var u := float(i - s * je) / je
		var p0: Vector3 = punkte[maxi(s - 1, 0)]
		var p3: Vector3 = punkte[mini(s + 2, punkte.size() - 1)]
		var o := (punkte[s] as Vector3).cubic_interpolate(punkte[s + 1], p0, p3, u)
		var vor := (punkte[s] as Vector3).cubic_interpolate(punkte[s + 1], p0, p3, minf(u + 0.05, 1.0)) - (punkte[s] as Vector3).cubic_interpolate(punkte[s + 1], p0, p3, maxf(u - 0.05, 0.0))
		vor = vor.normalized()
		var x := vor.cross(Vector3(0.12, 0.08, 1.0)).normalized()
		var y := vor.cross(x)
		var r := lerpf(radien[s], radien[s + 1], u) * w.z(0.9, 1.13)
		var ring := []
		for k in n:
			var wi := TAU * (k + 0.35 * sin(i * 0.7) + w.z(-0.16, 0.16)) / n
			var d := x * cos(wi) + y * sin(wi)
			var wurzel := 1.0 + (0.3 * maxf(0.0, sin(wi * 4.0)) if n > 6 and i < 3 else 0.0) * (1.0 - i / 3.0)
			ring.append([o + d * r * wurzel * w.z(0.9, 1.1), d])
		ringe.append(ring)
	for i in ringe.size() - 1:
		for k in n:
			var l := (k + 1) % n
			var e := [ringe[i][k], ringe[i][l], ringe[i + 1][l], ringe[i + 1][k]]
			var tief: Color = bahn[k]
			w.tri("matt", e[0][0], e[1][0], e[2][0], e[0][1], e[1][1], e[2][1], tief, tief, tief)
			w.tri("matt", e[0][0], e[2][0], e[3][0], e[0][1], e[2][1], e[3][1], tief, tief, tief)
	# Schuppen: längliche, ungleich lange Platten, Reihe für Reihe versetzt, an den Enden schmaler
	var ort := func(h: float, k: float) -> Array:
		h = clampf(h, 0.0, ringe.size() - 1.001)
		var i := int(h)
		var l := floori(k)
		var e := [ringe[i][posmod(l, n)], ringe[i][posmod(l + 1, n)], ringe[i + 1][posmod(l, n)], ringe[i + 1][posmod(l + 1, n)]]
		var r := []
		for m in 2:
			r.append((e[0][m] as Vector3).lerp(e[1][m], k - l).lerp((e[2][m] as Vector3).lerp(e[3][m], k - l), h - i))
		return r
	for k in n:
		var h := w.z(0.0, 4.0)
		while h < ringe.size() - 1.2:
			var lang := w.z(1.3, 2.6)
			var c := (bahn[k] as Color).lightened(w.z(0.04, 0.12))
			var dick: float = radien[0] * w.z(0.04, 0.07)
			var form := [[0.0, w.z(0.3, 0.5)], [0.0, w.z(0.55, 0.75)], [w.z(0.2, 0.4), w.z(0.95, 1.12)], [w.z(0.65, 0.8), w.z(0.9, 1.08)], [1.0, w.z(0.5, 0.7)], [1.0, w.z(0.28, 0.45)], [w.z(0.6, 0.8), w.z(-0.1, 0.06)], [w.z(0.2, 0.4), w.z(-0.12, 0.05)]]
			var mitte: Array = ort.call(h + lang * 0.5, k + 0.5)
			var hoch: Vector3 = mitte[0] + mitte[1] * dick * 1.25
			var rand := form.map(func(q: Array) -> Array:
				var v: Array = ort.call(h + lang * q[0], k + q[1])
				return [v[0] - v[1] * dick * 0.3, (v[0] as Vector3).lerp(mitte[0], 0.13) + v[1] * dick, v[1]])
			for i in rand.size():
				var a: Array = rand[i]
				var b: Array = rand[(i + 1) % rand.size()]
				w.tri("matt", hoch, a[1], b[1], mitte[1], a[2], b[2], c, c, c)
				if fern_:
					continue  # die Kanten der Schuppen sieht man von dort nicht mehr
				var aus: Vector3 = (((a[0] + b[0]) * 0.5 - mitte[0]).normalized() + mitte[1] * 0.8).normalized()
				w.platt("matt", PackedVector3Array([a[0], b[0], b[1], a[1]]), aus, c.darkened(0.12))
			h += lang + w.z(2.5, 6.5)


## Grün, das von außen über die Karte wächst, dazu Ranken an den kahlsten Wänden
func _gruen() -> void:
	var alt := f.biegen
	f.biegen = Callable()
	f.lage = Transform3D.IDENTITY
	for b: Array in [[122, 91, 10.0, 7.8, 1.0, 0.55, 0.3], [306, 68, 14.6, 7.6, -1.1, 0.5, 2.0], [533, 204, 10.8, 7.0, -0.9, -0.6, 4.2]]:
		var fuss := q(b[0], 0, b[1])
		_schirmpinie(Vector3(fuss.x, grund(fuss.x, fuss.z), fuss.z), b[2], b[3], b[4], b[5], b[6])
	f.biegen = alt
	# große weiße Westwand am Balkonhaus
	_wand(q(200, 0, 135), q(213, 5.6, 181.5), 3)
	_ranke([Vector3(3.3, 2.3, 0), Vector3(3.2, 3.6, 0), Vector3(2.5, 5.0, 0), Vector3(1.0, 5.7, 0), Vector3(-0.8, 5.5, 0)], 0.36, EFEU, 9.0)
	# hohes Haus im Osten
	_wand(q(459, 0, 118), q(523, 6.0, 166), 0)
	_ranke([Vector3(-5.25, 0, 0), Vector3(-5.2, 1.6, 0), Vector3(-5.0, 3.1, 0), Vector3(-3.7, 3.35, 0), Vector3(-2.2, 3.2, 0)], 0.27, EFEU, 9.0)
	f.lage = Transform3D.IDENTITY


func _westen() -> void:
	_gewaechshaus()
	f.wuerfel.state = 2974853903746453415  # so würfelt alles dahinter wie erprobt
	_randhaus(33, 119, 206, 243, 5.0, "x", 3.0, ROSA, HELLBLAU.darkened(0.3), ROT_BRETT.lerp(GRAUHOLZ, 0.3), Color(0.8, 0.6, 0.45, 0.7), [[2, 1.4, [101.0], [92.5, 110.5]]])
	_randhaus(119, 145, 206, 240, 4.0, "y", 1.3, HELLBLAU, CREME.darkened(0.1), MARINE.lerp(TUERKIS, 0.3), Color(0.6, 0.5, 0.36, 0.7), [[2, 1.4, [132.0], []], [1, 1.4, [], [217.0, 230.0]]])
	_randhaus(177, 197, 99, 135, 6.5, "y", 1.4, CREME, ROTPUTZ, TUERKIS.darkened(0.1), Color(0.7, 0.4, 0.3, 0.7), [[3, 0.0, [126.0], [107.0, 117.0]], [0, 0.0, [], [187.0]]])
	_steinpfeiler(q(50, 0, 134), q(59, 3.0, 138.1))
	_bruestung(58, 176.7, 98.4, 99.8, 0.0, 1.05, 0)
	_bruestung(57.4, 58.8, 99.8, 134, 0.0, 1.05, 1)
	_bruestung(98, 132.8, 163.5, 165.2, W14, 2.3, 2)
	_ton = MAUER
	_steinpfeiler(q(86, W14 - 0.05, 163.5), q(88, 2.3, 165.2))
	for k in 5:
		_steinstufe(q(88, 0, 147 + 3.3 * k), q(98, W14 * (k + 1) / 5.0, 147 + 3.3 * (k + 1)), 0)
	_rauchfang(159, 167, 135.5, 151.5, 0.0, 2.0)
	for k in 5:
		_steinstufe(q(133, 0, 163.5 + 3.3 * k), q(147.5, W14 * (k + 1) / 5.0, 163.5 + 3.3 * (k + 1)), 0)
	_ton = MAUER
	_steinpfeiler(q(129, W14 - 0.05, 170), q(133, W14 + 3.0, 181))
	_krug(q(131, W14 + 3.0, 175.5), 0.62, TONE[0])
	f.lage = _seite(q(129, W14, 170), q(133, W14 + 3, 181), 1)[0]
	_ranke([Vector3(0.6, 0, 0), Vector3(0.4, 1.1, 0), Vector3(0.6, 2.1, 0), Vector3(-0.2, 2.8, 0)], 0.3, EFEU, 9.0)
	_trennwand(165.2, 177, W14, 2.4, [WEISS, EFEU])
	_trennwand(194, 206, W14, 2.4, [ROT, EFEU])
	_rauchfang(109.5, 117, 114, 124, 0.0, 2.8, true)
	_rauchfang(189, 193.5, 221, 228, 1.4, 4.3)
	_lichtschacht(128, 139.5, 128, 147, 0.0)
	_lichtschacht(168.5, 174.5, 172.5, 178.5, W14)
	_lichtschacht(168.5, 174.5, 193, 200, W14)
	f.lage = Transform3D(Basis.IDENTITY, q(145.6, W14, 239.5))
	_gitter(0.0, 17.0 * S)
	f.lage = Transform3D.IDENTITY


## Pfeiler aus Lagen großer Blöcke, abwechselnd einer und zwei, oben eine überstehende Platte
func _steinpfeiler(a: Vector3, b: Vector3) -> void:
	f.lage = Transform3D.IDENTITY
	var y := a.y
	var i := 0
	while y < b.y - 0.2:
		var h := minf(f.z(0.34, 0.5), b.y - 0.17 - y)
		if b.y - 0.17 - y - h < 0.2:
			h = b.y - 0.17 - y
		var schnitte := [a.z, b.z] if i % 2 else [a.z, lerpf(a.z, b.z, f.z(0.35, 0.65)), b.z]
		for k in schnitte.size() - 1:
			f.stein("matt", Vector3(a.x + f.z(0, 0.03), y, schnitte[k] + 0.004), Vector3(b.x - f.z(0, 0.03), y + h - 0.006, schnitte[k + 1] - 0.004), MAUER[0].lerp(MAUER[1], f.z(0.1, 1.0)), MAUER[2], 0.04, 4, 0.04)
		y += h
		i += 1
	f.stein("matt", Vector3(a.x - 0.07, b.y - 0.17, a.z - 0.07), Vector3(b.x + 0.07, b.y, b.z + 0.07), MAUER[1], MAUER[2], 0.02, 4, 0.04)


func _osten() -> void:
	_randhaus(459, 523, 118, 166, 6.0, "y", 3.0, Color("ecd7ae"), ROTPUTZ, TUERKIS, Color(0.72, 0.45, 0.32, 0.7), [[0, 0.0, [482.0], [471.0, 491.5]], [3, 0.0, [], [142.0, 157.0]]])
	_randhaus(496.8, 529, 166, 186, 2.93, "x", 0.9, Color("d9c8ac"), CREME, ROT_BRETT.lerp(GRAUHOLZ, 0.35), Color(0.6, 0.5, 0.36, 0.7), [[3, 0.0, [], [176.0]], [0, 0.0, [507.0], []]])
	_randhaus(516, 529, 186, 221, 2.9, "y", 0.8, ROSA, ROTPUTZ, TUERKIS.darkened(0.1), Color(0.8, 0.6, 0.45, 0.7), [[3, 0.0, [203.0], [193.0]]])
	_randhaus(495, 529, 221, 236, 2.96, "x", 0.8, HELLBLAU, CREME.darkened(0.08), MARINE.lerp(TUERKIS, 0.3), Color(0.66, 0.42, 0.3, 0.7), [[2, 0.0, [502.0], [510.0]], [3, 0.0, [], [228.5]]])
	_randhaus(481, 555, 236, 271, 5.0, "x", 3.0, Color("f0c98c"), HELLBLAU.darkened(0.25), ROT_BRETT.lerp(GRAUHOLZ, 0.3), Color(0.7, 0.4, 0.3, 0.7), [[2, 0.0, [], [488.0]], [3, 0.0, [], [244.0]]])
	_bruestung(432.8, 459, 165, 166.4, 0.0, 1.05, 1)
	_bruestung(431.4, 433, 135, 165, 0.0, 1.05, 2)
	_bruestung(433, 481, 238.2, 239.8, 0.0, 1.05, 0)
	_glatt("putz", q(433.4, -9, 235), q(482, -0.065, 239.4), CREME.darkened(0.25), CREME.darkened(0.12), -9, 0)  # Boden unter der Brüstung, sonst schwebt sie über der Tiefe
	_rauchfang(425.5, 430.5, 177, 185, 0.0, 1.95)
	_lichtschacht(407, 417, 165, 175, 0.0)
	_kraeuterbeet()
	_holzkiste(q(445.5, 0, 232), q(449.7, 0.95, 236.5))
	_holzkiste(q(449.9, 0, 232.2), q(453.5, 0.8, 236.3))
	_krug(q(451.6, 0.8, 234.2), 0.34, TONE[1])


func _umgebung() -> void:
	f.biegen = _schief
	var warm := [Color("e3b48c"), Color("eccfa4"), Color("cf8f68"), Color("d9c4a6")]
	var grau := [Color("bdb6ac"), Color("d2cabb"), Color("a9a7a6"), Color("cdb79c"), Color("d9a983")]
	var hell := [Color("e9d8b8"), Color("d8c09a"), Color("c9c0b0"), Color("dba67e")]
	_terrassenboden(58, 177, 99, 163.5, 0, 0.62, hell)
	_terrassenboden(177, 187, 134, 163.5, 0, 0.5, hell)
	_terrassenboden(86, 133, 163.5, 206, W14, 0.6, warm)
	_terrassenboden(133, 147.5, 180, 208, W14 - 0.001, 0.55, warm)
	_terrassenboden(147.5, 178.5, 163.5, 208, W14, 0.6, grau, 0.25)
	_terrassenboden(145, 178.5, 208, 240, W14, 0.6, hell)
	_terrassenboden(200, 228, 181.5, 209, 2.6, 0.5, warm)
	_terrassenboden(187, 251, 137, 155, 0.0, 0.5, grau)
	_terrassenboden(251, 281.5, 127, 216, 0.0, 0.6, warm)
	_terrassenboden(281.5, 323.5, 127, 205, -0.002, 0.52, grau, 0.25)
	_terrassenboden(347, 375, 134, 176, 2.6, 0.5, hell)
	_terrassenboden(397.5, 432.5, 134, 210.5, 0, 0.6, warm)
	_terrassenboden(432.5, 467, 165, 239, 0, 0.6, hell)
	_terrassenboden(429, 432.5, 210.5, 239, -0.001, 0.5, hell)
	_terrassenboden(467, 516, 166, 236.5, 0, 0.6, grau, 0.25)
	# Schrägen, jede in ihrem eigenen Ton
	_dachton = Color(0, 0, 0, 0)
	_ziegelflaeche(q(228, 2.62, 155.5), q(228, 2.62, 239), q(253, 0.0, 155.5), 0.16)
	_dachton = Color(0.78, 0.52, 0.36, 0.6)
	_ziegelflaeche(q(347, 2.62, 127), q(347, 2.62, 211), q(323, 0.0, 127), 0.16)
	_dachton = Color(0.62, 0.36, 0.28, 0.7)
	_ziegelflaeche(q(200, 2.62, 163.5), q(200, 2.62, 240), q(178, 1.42, 163.5), 0.22)
	_ziegelflaeche(q(200, 2.62, 155.5), q(200, 2.62, 163.5), q(168, 0.0, 155.5), 0.22)
	_dachton = Color(0.7, 0.55, 0.38, 0.6)
	_ziegelflaeche(q(375, 2.62, 133), q(375, 2.62, 211), q(398, 0.0, 133), 0.2)
	_first(q(347, 2.6, 176), q(347, 2.6, 134), 0.15)
	_first(q(375, 2.6, 176), q(375, 2.6, 134), 0.15)
	_first(q(228, 2.6, 209), q(228, 2.6, 181.5), 0.15)
	_first(q(200, 2.6, 209), q(200, 2.6, 181.5), 0.15)
	_glatt("putz", q(178, 0, 162.8), q(200, 1.38, 163.6), CREME.darkened(0.1), CREME)
	# gemauerte Seiten der Schrägen
	_wange(168, 187, 155.62, 0.0, 1.56, 2)
	_wange(228, 253, 238.95, 2.6, 0.0, 0)
	_wange(323, 347, 210.95, 0.0, 2.6, 0)
	_wange(375, 398, 210.95, 2.6, 0.0, 0)
	_wange(178, 200, 239.95, 1.4, 2.6, 0)
	_westen()
	f.wuerfel.state = -4900357642227351507
	_balkonhaus()
	_giebelhaus()
	_mittelhaus()
	_palast(197, 283, 135)
	_palast(283, 344, 127)
	_palast(344, 430, 134)
	f.lage = Transform3D.IDENTITY
	for e: Array in [[282.2, 283.0, 131.7], [344.0, 344.8, 130.7]]:  # die Teile stehen verschieden weit vor, hier ist die Seite dazwischen
		_glatt("putz", q(e[0], 0.0, 122.5), q(e[1], 3.1, e[2] + 0.4), MAUER[0], MAUER[0])
		_glatt("putz", q(e[0], 3.1, 122.5), q(e[1], 7.0, e[2]), Color("cf7a5c"), Color("cf7a5c"))
	_grosses_haus()
	f.wuerfel.state = 2087068753249595383
	_osten()
	_suedhaus()
	_badehaus()
	_rueckensteg()
	# Holzdeck
	f.lage = Transform3D.IDENTITY
	_glatt("putz", q(286, -9, 207), q(326, 0.33, 240), CREME.darkened(0.2), CREME.darkened(0.1))
	_bretterboden(q(286, 0.35, 207), q(326, 0.45, 240))
	_bretterboden(q(287, 0.1, 205), q(325, 0.2, 206.9))
	_block(q(286, 0.0, 206.9), q(326, 0.355, 207.2), HOLZ, HOLZ)
	for g: Array in [[286.5, 302], [312, 325.5]]:
		f.lage = Transform3D(Basis.IDENTITY, q(g[0], 0.45, 239.6))
		_gitter(0, (g[1] - g[0]) * S)
	f.lage = Transform3D.IDENTITY
	_becken()
	_haendlerecke()
	# niedrige Kante zwischen zwei Häusern, man steigt einfach darüber
	var z := q(0, 0, 164).z
	while z < q(0, 0, 204).z - 0.1:
		var e := minf(z + f.z(0.5, 1.1), q(0, 0, 204).z)
		f.stein("matt", Vector3(q(281, 0, 0).x + f.z(0, 0.03), -0.05, z), Vector3(q(282.4, 0, 0).x - f.z(0, 0.03), f.z(0.1, 0.15), e - 0.012), MAUER[0].lerp(MAUER[1], f.z(0.2, 1)), MAUER[2], 0.05, 4, 0.035)
		z = e
	_ton = SAND_STEIN
	_mauerwerk(q(351, 2.55, 157), q(356, 3.35, 175), 2, 0.34, 0.14, 0.7)
	for k in 3:
		_krug(q(353.5, 3.35, 160 + k * 6.0), f.z(0.35, 0.48), TONE[wuerfel(5)])
	for p: Array in KUEBEL:
		_zitrone(q(p[0], p[2], p[1]), f.z(0.85, 1.0))
	_holzfass(Transform3D(Basis.IDENTITY, q(278.4, 0, 212.2)))
	# Krüge stehen dicht an der Wand
	for p: Array in [[255.5, 136.9, 0, 0.44], [257.7, 136.5, 0, 0.36], [254.9, 213.4, 0, 0.42], [205, 207.6, 2.6, 0.41], [324.6, 238, 0.45, 0.41], [87.6, 143, 0, 0.44], [87.4, 140.3, 0, 0.38], [121.5, 204.6, 1.4, 0.41], [463, 236.8, 0, 0.41], [514.6, 188, 0, 0.41], [496, 180.5, 0, 0.36], [404.6, 208.4, 0, 0.42], [160, 238, 1.4, 0.36]]:
		_krug(q(p[0], p[2], p[1]), p[3], TONE[wuerfel(5)])
	# Wäsche und Segel hoch zwischen den Häusern
	_segelleine(q(281, 5.0, 222), q(326, 5.8, 238))
	_segelleine(q(145.5, 5.2, 217), q(198, 5.4, 214))
	_segelleine(q(430, 5.4, 214), q(481, 5.6, 238))
	_wimpel(q(177, 5.6, 108), q(112, 3.9, 119))
	_wimpel(q(430, 6.4, 140), q(459, 5.6, 160))
	_leben()
	var stand := f.wuerfel.state
	for l: Array in LATERNEN:
		_laternenseil(q(l[0], l[1], l[2]), q(l[3], l[4], l[5]), l[6])
	_gruen()
	f.wuerfel.state = stand
	for k in 170:  # Halme in den Fugen an den Wänden
		var a: Array = [[252, 281, 136, 0], [304, 322, 128.5, 0], [262, 276, 213.8, 0], [60, 176, 101, 0], [88, 128, 162.6, 0], [434, 458, 167.5, 0], [468, 495, 167.3, 0], [399, 424, 135.5, 0]][wuerfel(8)]
		f.grasbueschel("blatt", q(f.z(a[0], a[1]), a[3], a[2] + f.z(-0.5, 0.6)), 6, f.z(0.1, 0.24), 0.1, MOOS[0], MOOS[1])
	f.biegen = Callable()
	_stadt_rundum()
	_kanal()


## Seile mit Laternen in Grundrissmaßen: [px, y, py, px, y, py, Laternen]
const LATERNEN := [[177, 5.4, 112, 100, 4.6, 124, 4], [251, 5.6, 150, 324, 5.6, 138, 4], [430, 5.8, 150, 398, 5.4, 190, 3], [481, 5.4, 170, 500, 5.4, 234, 3], [200, 6.0, 185, 145, 5.4, 190, 3], [286, 5.2, 210, 326, 5.4, 232, 3]]
const KUEBEL := [[278.4, 138.6, 0], [320.4, 203, 0], [203, 184.4, 2.6], [289.4, 236.6, 0.45], [349.8, 136.8, 2.6], [62, 102.6, 0], [170, 102.6, 0], [149.6, 236.6, 1.4], [435.6, 169.4, 0], [470, 233.8, 0], [513, 218.4, 0], [401, 138, 0], [429, 206.6, 0], [89, 203, 1.4]]


## Wäscheleine, straff genug, dass niemand mit dem Kopf daran hängt
func _segelleine(a: Vector3, b: Vector3) -> void:
	var p := func(u: float) -> Vector3: return a.lerp(b, u) - Vector3(0, 1.1 * u * (1.0 - u), 0)
	for i in 16:
		f.rohr("matt", [p.call(i / 16.0), p.call((i + 1) / 16.0)], [0.022, 0.022], 4, SEIL, SEIL)
	var d := (b - a).normalized()
	var x := Vector3(d.x, 0, d.z).normalized()
	for t: Array in [[0.24, 2.1, 1.1, KREIDE], [0.5, 1.5, 0.85, OCKER.lerp(KREIDE, 0.5)], [0.72, 2.2, 1.15, ROT_BRETT.lerp(KREIDE, 0.2)]]:
		f.lage = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), p.call(t[0]))
		_segeltuch_schlicht(t[1], t[2], t[3])
	f.lage = Transform3D.IDENTITY


## Seitenwand unter einer Ziegelschräge: Lagen aus Bruchstein, oben schräg abgeschnitten. s: 0 zeigt nach +z, 2 nach -z
func _wange(x0: float, x1: float, py: float, h0: float, h1: float, s: int) -> void:
	f.lage = Transform3D.IDENTITY
	var z := q(0, 0, py).z
	var nn := Vector3(0, 0, 1 if s == 0 else -1)
	var a := q(x0, 0, py).x
	var b := q(x1, 0, py).x
	var dach := func(x: float) -> float: return lerpf(h0, h1, (x - a) / (b - a)) - 0.05
	f.platt("putz", PackedVector3Array([Vector3(a, -0.05, z - nn.z * 0.03), Vector3(b, -0.05, z - nn.z * 0.03), Vector3(b, dach.call(b), z - nn.z * 0.03), Vector3(a, dach.call(a), z - nn.z * 0.03)]), nn, MAUER[0].darkened(0.45))
	var y := 0.0
	while y < maxf(h0, h1) - 0.08:
		var h := f.z(0.26, 0.38)
		var x := a - f.z(0, 0.4)
		while x < b:
			var e := x + f.z(0.45, 0.95)
			var l := maxf(x, a) + 0.008
			var r := minf(e, b) - 0.008
			var p := PackedVector3Array()
			for k: Vector2 in [Vector2(l, y + 0.006), Vector2(r, y + 0.006), Vector2(r, minf(y + h - 0.006, dach.call(r))), Vector2(l, minf(y + h - 0.006, dach.call(l)))]:
				p.append(Vector3(k.x, k.y, z))
			if r - l > 0.05 and p[2].y > y + 0.03 and p[3].y > y + 0.03:
				f.platt("matt", p, nn, MAUER[0].lerp(MAUER[1], f.z(0.1, 1.0)))
			elif r - l > 0.05 and maxf(p[2].y, p[3].y) > y + 0.05:  # unter der Traufe nur ein Keil
				f.platt("matt", PackedVector3Array([p[0], p[1], p[2]] if p[2].y > p[3].y else [p[0], p[1], p[3]]), nn, MAUER[0].lerp(MAUER[1], f.z(0.1, 1.0)))
			x = e
		y += h


# --- Leben auf den Dächern ---

func _segeltuch_schlicht(breit: float, hoch: float, c: Color) -> void:
	var p := func(i: int, k: int) -> Vector3:
		var u := i / 12.0
		var v := k / 6.0
		return Vector3((u - 0.5) * breit * (1.0 - 0.06 * v), 0.03 - v * hoch * (0.86 + 0.14 * sin(u * 5.0 + 0.6)), 0.03 + 0.05 * sin(u * 19.0 + v) * v)
	var streif := wuerfel(3) == 0
	for i in 12:
		for k in 6:
			var ton := (c.darkened(0.03 * (i % 3)) if not streif or k != 4 else c.lerp(ROTPUTZ, 0.55))
			_tuchfeld(p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), p.call(i, k + 1), ton, k / 6.0, (k + 1) / 6.0)
	for s: float in [-0.42, 0.0, 0.42]:  # Klammern aus Holz
		_block(Vector3(s * breit - 0.012, -0.03, -0.01), Vector3(s * breit + 0.012, 0.06, 0.06), BRETT, BRETT, 0.004)


## Ein Stück Stoff, das im Wind schwingt: oben um va, unten um vb
func _tuchfeld(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ton: Color, va: float, vb: float) -> void:
	var n := (b - a).cross(a - d).normalized()
	var o := Color(ton, va)
	var u := Color(ton, vb)
	f.tri("tuch", a, b, c, n, n, n, o, o, u)
	f.tri("tuch", a, c, d, n, n, n, o, u, u)


## Decke zum Lüften über einem Geländer. f.lage: x längs, y = 0 auf der Stange
func _decke_lueften(x: float, breit: float, lang: float, c: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var l := lang if s > 0.0 else lang * 0.55
		for i in 6:
			for k in 5:
				var p := func(ii: int, kk: int) -> Vector3: return Vector3(x + (ii / 6.0 - 0.5) * breit, 0.065 - kk / 5.0 * l, s * (0.075 + 0.02 * sin(ii * 2.1) * kk / 5.0))
				var ton := c if k % 2 else c.lerp(KREIDE, 0.6)
				_tuchfeld(p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), p.call(i, k + 1), ton, 0.1 * k / 5.0, 0.1 * (k + 1) / 5.0)
	_block(Vector3(x - breit * 0.5, 0.055, -0.08), Vector3(x + breit * 0.5, 0.075, 0.08), c, c, 0.004)


## Offene Fenster sind bewohnt: Vorhang, Krug oder Kräutertopf auf der Bank
func _laden(x: float, y: float, b: float, h: float, farbe: Color, zu := false) -> void:
	var hin := f.lage
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.096))
	if not zu:
		_dunkel([x, b, y, y + h])
	_fenster([x, b, y, y + h, 0.0, "blind"], 0.2, farbe, 0, zu)
	f.lage = hin
	if zu:
		return
	var art := wuerfel(4)
	if art < 3:  # Vorhang, zur Seite gerafft
		var s := -1.0 if art == 1 else 1.0
		var c: Color = [KREIDE, Color("e6b89a"), Color("bcd0c4"), Color("e8d29a")][wuerfel(4)]
		for i in 4:
			for k in 5:
				var p := func(ii: int, kk: int) -> Vector3:
					var v := kk / 5.0
					return Vector3(x + s * (b * 0.5 - 0.01 - ii / 4.0 * b * (0.5 - 0.3 * sin(v * 2.4))), y + h - 0.02 - v * h * 0.94, 0.05 + 0.018 * (ii % 2))
				var e := [p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), p.call(i, k + 1)]
				if s > 0.0:
					e = [e[1], e[0], e[3], e[2]]
				_tuchfeld(e[0], e[1], e[2], e[3], c.darkened(0.05 * (i % 2)), 0.22 * k / 5.0, 0.22 * (k + 1) / 5.0)
	if art == 0 or art == 3:
		var o := hin * Vector3(x - 0.18, y + 0.035, 0.03)
		f.lage = Transform3D.IDENTITY
		_krug(o, 0.24, TONE[wuerfel(5)])
		f.lage = hin


func _tauben(orte: Array) -> void:
	for t: Array in orte:
		var hin := Transform3D(Basis(Vector3.UP, t[1]).scaled(Vector3.ONE * f.z(0.62, 0.74)), t[0])
		var c: Color = [Color("8d9ab2"), Color("e9e4da"), Color("a98f86"), Color("73809c")][wuerfel(4)]
		f.lage = hin
		f.rohr("matt", [Vector3(-0.3, 0.13, 0), Vector3(-0.16, 0.14, 0), Vector3(-0.02, 0.15, 0), Vector3(0.1, 0.2, 0), Vector3(0.13, 0.28, 0), Vector3(0.17, 0.33, 0), Vector3(0.215, 0.325, 0)], [0.02, 0.06, 0.095, 0.075, 0.045, 0.045, 0.0], 8, c, c.lightened(0.1))
		f.rohr("matt", [Vector3(0.205, 0.325, 0), Vector3(0.26, 0.31, 0)], [0.014, 0.0], 4, Color("d98a4a"), Color("d98a4a"))
		f.rohr("matt", [Vector3(0.105, 0.21, 0), Vector3(0.13, 0.27, 0)], [0.066, 0.052], 8, Color("5f8a7c"), Color("7d6a9a"))
		for s: float in [-1.0, 1.0]:
			f.lage = hin * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0, 0, 0))
			f.stein("matt", Vector3(-0.3, 0.11, minf(s * 0.06, s * 0.1)), Vector3(0.06, 0.21, maxf(s * 0.06, s * 0.1)), c.darkened(0.12), c, 0.1, 2, 0.012)
			f.lage = hin
			f.rohr("matt", [Vector3(0.01, 0, s * 0.035), Vector3(0.0, 0.09, s * 0.035)], [0.01, 0.01], 3, Color("d98a4a"), Color("d98a4a"))
	f.lage = Transform3D.IDENTITY


## Katze, eingerollt oder sitzend
func _katze(o: Vector3, dreh: float, c: Color, sitzt := false) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, dreh), o)
	var hell := c.lerp(KREIDE, 0.55)
	var kopf := Vector3(0.13, 0.1, 0.09)
	if sitzt:
		f.rohr("matt", [Vector3(-0.11, 0.01, 0), Vector3(-0.1, 0.09, 0), Vector3(-0.02, 0.2, 0), Vector3(0.05, 0.3, 0), Vector3(0.07, 0.35, 0)], [0.07, 0.115, 0.095, 0.065, 0.04], 9, c, c)
		for s: float in [-0.035, 0.035]:
			f.rohr("matt", [Vector3(0.085, 0, s), Vector3(0.075, 0.12, s), Vector3(0.05, 0.24, s * 1.2)], [0.024, 0.02, 0.035], 6, hell, c)
		f.rohr("matt", [Vector3(-0.17, 0.02, 0), Vector3(-0.14, 0.022, 0.12), Vector3(-0.02, 0.022, 0.16), Vector3(0.06, 0.022, 0.13)], [0.024, 0.024, 0.02, 0.012], 6, c, c.darkened(0.25))
		kopf = Vector3(0.095, 0.385, 0)
	else:
		var p := []
		var r := []
		for i in 9:  # Rücken im Bogen
			var w := lerpf(-0.6, 3.4, i / 8.0)
			p.append(Vector3(cos(w) * 0.13, 0.075, -sin(w) * 0.1))
			r.append([0.05, 0.07, 0.085, 0.09, 0.09, 0.085, 0.07, 0.05, 0.02][i])
		f.rohr("matt", p, r, 8, c, c)
		_knolle(Vector3(0, 0.06, 0), 0.09, c.darkened(0.08))
		f.rohr("matt", [Vector3(-0.13, 0.03, 0.04), Vector3(-0.08, 0.03, 0.14), Vector3(0.03, 0.03, 0.17), Vector3(0.1, 0.035, 0.15)], [0.026, 0.024, 0.02, 0.01], 6, c, c.darkened(0.25))
	var hin := f.lage
	f.lage = hin * Transform3D(Basis.IDENTITY, kopf)
	f.stein("matt", Vector3(-0.055, -0.05, -0.06), Vector3(0.05, 0.045, 0.06), c, c.lightened(0.06), 0.03, 3, 0.03)
	f.stein("matt", Vector3(0.035, -0.045, -0.028), Vector3(0.072, 0.0, 0.028), hell, hell, 0.02, 2, 0.012)
	for s: float in [-1.0, 1.0]:
		f.rohr("matt", [Vector3(-0.005, 0.035, s * 0.036), Vector3(-0.01, 0.085, s * 0.046)], [0.024, 0.0], 4, c, c.darkened(0.15))
		_knolle(Vector3(0.05, 0.014, s * 0.027), 0.008, Color("2c3658") if not sitzt else Color("9fb04a"))
	f.lage = Transform3D.IDENTITY


## Geflochtener Korb, offen, mit Früchten, Fischen oder Brot
func _korb(o: Vector3, r: float, inhalt: int) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, f.z(0, 3)), o)
	var c := Color("c49a5c")
	for k in 5:
		var rr := r * (0.78 + 0.055 * k)
		var y := r * 0.13 * k
		f.dreh("matt", [Vector2(rr - 0.012, y), Vector2(rr + 0.012, y + r * 0.065), Vector2(rr - 0.004, y + r * 0.13)], 13, [c.darkened(0.12 * (k % 2)), c])
	f.dreh("matt", [Vector2(r * 1.0, r * 0.62), Vector2(r * 1.06, r * 0.68), Vector2(r * 0.93, r * 0.72), Vector2(r * 0.88, r * 0.55), Vector2(0, r * 0.5)], 13, [c.lightened(0.1), c.lightened(0.15), c.darkened(0.2), c.darkened(0.35)])
	for k in 11:
		var w := k * 2.4
		var p := Vector3(cos(w), 0, sin(w)) * r * 0.24 * sqrt(k) + Vector3(0, r * (0.72 - 0.03 * k) + 0.02, 0)
		match inhalt:
			0:
				_knolle(p, r * 0.2, Color("f6c834").darkened(f.z(0, 0.1)))
			1:
				_knolle(p, r * 0.19, Color("6a3a62").lerp(Color("8a9a4a"), f.z(0, 0.6)))
			2:
				if k < 7:
					f.rohr("matt", [p + Vector3(-r * 0.45, 0, 0), p + Vector3(-r * 0.2, 0.01, 0), p + Vector3(r * 0.2, 0.01, 0), p + Vector3(r * 0.38, 0, 0), p + Vector3(r * 0.52, 0.01, 0)], [0.0, r * 0.13, r * 0.11, r * 0.035, r * 0.1], 6, Color("8fa9b8"), Color("c4d2d6"))
			_:
				if k < 5:
					_brot(p, r * 0.36)
	f.lage = Transform3D.IDENTITY


## Rundes Brot mit eingeschnittenen Vierteln, wie es in Pompeji gebacken wurde
func _brot(o: Vector3, r: float) -> void:
	var hin := f.lage
	var c := Color("b87a3e")
	for k in 6:
		f.lage = hin * Transform3D(Basis(Vector3.UP, TAU * k / 6.0 + 0.2), o)
		f.stein("matt", Vector3(r * 0.12, 0, -r * 0.4), Vector3(r, r * 0.5, r * 0.4), c.darkened(f.z(0, 0.1)), Color("dba764"), 0.05, 2, r * 0.16)
	f.lage = hin


func _becher(o: Vector3, c: Color) -> void:
	f.lage = Transform3D(Basis.IDENTITY, o)
	f.dreh("matt", [Vector2(0.026, 0), Vector2(0.024, 0.012), Vector2(0.042, 0.05), Vector2(0.044, 0.095), Vector2(0.036, 0.09), Vector2(0, 0.07)], 10, [c, c, c.lightened(0.1), c.lightened(0.15), Color("6d2436")])
	f.lage = Transform3D.IDENTITY


## Angefangene Mahlzeit: Brot, Käse, Becher, Krug. breit entlang x
func _mahlzeit(o: Vector3, breit: float) -> void:
	_block(o + Vector3(-0.2, 0, -0.12), o + Vector3(0.12, 0.022, 0.12), BRETT, BRETT.lightened(0.1), 0.01)
	_brot(o + Vector3(-0.09, 0.022, 0), 0.1)
	f.platt("matt", PackedVector3Array([o + Vector3(0.03, 0.08, 0.06), o + Vector3(0.1, 0.08, 0.02), o + Vector3(0.04, 0.08, -0.06)]), Vector3.UP, Color("f0dc9a"))
	_block(o + Vector3(0.03, 0.022, -0.06), o + Vector3(0.1, 0.075, 0.05), Color("ecd27e"), Color("f3e2a2"), 0.02)
	_becher(o + Vector3(breit * 0.5 - 0.06, 0, 0.05), TONE[1])
	_becher(o + Vector3(-breit * 0.5 + 0.02, 0, -0.06), TONE[3])
	_krug(o + Vector3(breit * 0.5 - 0.02, 0, -0.1), 0.27, TONE[0])


## Brettspiel mit Steinen, mitten in der Partie
func _brettspiel(o: Vector3, dreh: float) -> void:
	var hin := Transform3D(Basis(Vector3.UP, dreh), o)
	f.lage = hin
	_block(Vector3(-0.2, 0, -0.2), Vector3(0.2, 0.025, 0.2), HOLZ, HOLZ, 0.01)
	for i in 6:
		for k in 6:
			f.platt("matt", PackedVector3Array([Vector3(-0.18 + i * 0.06, 0.028, -0.18 + k * 0.06), Vector3(-0.12 + i * 0.06, 0.028, -0.18 + k * 0.06), Vector3(-0.12 + i * 0.06, 0.028, -0.12 + k * 0.06), Vector3(-0.18 + i * 0.06, 0.028, -0.12 + k * 0.06)]), Vector3.UP, Color("e8d6b0") if (i + k) % 2 else Color("8a5a3c"))
	for t: Array in [[0, 1, 0], [1, 3, 0], [2, 2, 1], [3, 4, 1], [4, 1, 0], [5, 3, 1], [3, 0, 0], [1, 5, 1]]:
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(-0.15 + t[0] * 0.06, 0.028, -0.15 + t[1] * 0.06))
		var c: Color = [KREIDE, Color("3a4668")][t[2]]
		f.dreh("matt", [Vector2(0.022, 0), Vector2(0.024, 0.012), Vector2(0, 0.018)], 9, [c, c.lightened(0.1)])
	f.lage = Transform3D.IDENTITY


## Besen oder Leiter lehnt flach an der Wand. f.lage steht an der Wand
func _besen(x: float) -> void:
	f.rohr("matt", [Vector3(x, 0.3, 0.11), Vector3(x + 0.03, 0.9, 0.08), Vector3(x + 0.08, 1.55, 0.03)], [0.017, 0.018, 0.015], 6, HOLZ, GRAUHOLZ)
	for k in 9:
		var d := (k - 4) * 0.022
		f.rohr("matt", [Vector3(x, 0.38, 0.11), Vector3(x + d * 0.8, 0.2, 0.115 + 0.012 * (k % 2)), Vector3(x + d * 1.5, 0.01, 0.12 + 0.02 * (k % 2))], [0.016, 0.015, 0.012], 4, Color("b98d4e"), Color("d0a868"))
	f.rohr("matt", [Vector3(x, 0.33, 0.112), Vector3(x, 0.37, 0.11)], [0.04, 0.036], 8, ROT_BRETT, ROT_BRETT)


func _leiter(x: float, h: float) -> void:
	for s: float in [-0.2, 0.2]:
		_balken_grob(Vector3(x + s, 0, 0.12), Vector3(x + s * 0.8, h, 0.05), 0.06, 0.06, 0.0, Vector3.RIGHT)
	for k in int(h / 0.32) - 1:
		var y := 0.3 + k * 0.32
		f.balken("matt", Vector3(x - 0.2, y, lerpf(0.12, 0.05, y / h)), Vector3(x + 0.2, y + f.z(-0.02, 0.02), lerpf(0.12, 0.05, y / h)), 0.04, 0.045, GRAUHOLZ)


## Bündel zum Trocknen an der Wand: Knoblauch, Zwiebeln, Kräuter
func _buendel(x: float, y: float, n: int) -> void:
	f.rohr("matt", [Vector3(x - 0.12, y + 0.04, 0.07), Vector3(x + n * 0.2, y + 0.03, 0.07)], [0.016, 0.016], 5, HOLZ, GRAUHOLZ)
	for k in n:
		var o := Vector3(x + k * 0.2, y, 0.08)
		if k % 3 == 2:
			f.krone("blatt", o - Vector3(0, 0.2, 0), Vector3(0.07, 0.2, 0.06), 14, 0.12, EFEU[0], [EFEU[1], FLIEDER[1]][k % 2], 0.9, true)
			continue
		f.rohr("matt", [o, o - Vector3(0, 0.46, 0)], [0.012, 0.008], 4, SEIL, SEIL)
		for i in 7:
			_knolle(o + Vector3(0.032 * (1 if i % 2 else -1), -0.09 - 0.055 * i, 0.01), 0.04 - i * 0.002, Color("efe4d2") if k % 3 == 0 else Color("b5583c"))


## Webstuhl mit angefangenem Stoff, lehnt an der Wand
func _webstuhl(a: Vector3, b: Vector3) -> void:
	for x: float in [a.x + 0.05, b.x - 0.05]:
		_balken_grob(Vector3(x, a.y, b.z - 0.06), Vector3(x, b.y, a.z + 0.06), 0.09, 0.09, 0.0, Vector3.RIGHT)
	_balken_grob(Vector3(a.x - 0.02, b.y - 0.08, a.z + 0.09), Vector3(b.x + 0.02, b.y - 0.08, a.z + 0.09), 0.1, 0.1)
	_balken_grob(Vector3(a.x, a.y + 0.62, b.z - 0.1), Vector3(b.x, a.y + 0.62, b.z - 0.1), 0.06, 0.06)
	var n := 14
	for i in n:
		var x := lerpf(a.x + 0.16, b.x - 0.16, float(i) / (n - 1))
		f.rohr("matt", [Vector3(x, b.y - 0.1, a.z + 0.12), Vector3(x, a.y + 0.3, b.z - 0.08)], [0.006, 0.006], 3, KREIDE, KREIDE)
		if i % 2 == 0:
			f.lage = Transform3D(Basis.IDENTITY, Vector3(x, a.y + 0.2, b.z - 0.08))
			f.dreh("matt", [Vector2(0.02, 0.12), Vector2(0.035, 0.03), Vector2(0.03, 0), Vector2(0, 0)], 7, [TONE[1], TONE[1]])
			f.lage = Transform3D.IDENTITY
	for k in 7:
		var c: Color = [Color("a8483c"), KREIDE, Color("41608a"), Color("a8483c"), Color("e0b45a"), KREIDE, Color("41608a")][k]
		var y1 := b.y - 0.13 - k * 0.1
		_block(Vector3(a.x + 0.14, y1 - 0.1, a.z + 0.11 + k * 0.011), Vector3(b.x - 0.14, y1, a.z + 0.14 + k * 0.011), c, c, 0.006)


## Schwalben ziehen über dem Viertel ihre Kreise
func _schwalben(o: Vector3, anzahl: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in anzahl:
		var c := Color(0.2, 0.23, 0.36, float(i) / anzahl)
		for s: float in [-1.0, 1.0]:
			for e: Array in [[Vector3(0, 0, 0.16), 0.0], [Vector3(s * 0.4, 0, -0.14), 1.0], [Vector3(0, 0, -0.06), 0.0], [Vector3(0, 0, 0.0), 0.0], [Vector3(s * 0.09, 0, -0.32), 0.0], [Vector3(s * 0.015, 0, -0.12), 0.0]]:
				st.set_color(c)
				st.set_uv(Vector2(e[1], i))
				st.add_vertex(e[0])
	var m := MeshInstance3D.new()
	m.name = "rauch_schwalben"
	m.mesh = st.commit()
	m.position = o
	m.material_override = werk("vogel")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 200.0
	add_child(m)


## Wand in Grundrissmaßen: x = 0 liegt bei (px, py), z zeigt nach s
func _wandpunkt(px: float, y: float, py: float, s: int) -> void:
	var n: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][s]
	f.lage = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), q(px, y, py))


## Spuren der Bewohner. Alles liegt auf Mauern, Kisten und Tischen, hängt an Wänden oder über den Köpfen.
func _leben() -> void:
	f.lage = Transform3D.IDENTITY
	# Mahlzeiten und Spiele, eben erst verlassen
	_mahlzeit(q(417.8, 0.852, 235.7), 0.5)
	_mahlzeit(q(287, 1.0, 129.2), 0.55)
	_brettspiel(q(447.6, 0.95, 234.2), 0.2)
	_becher(q(446.4, 0.95, 232.9), TONE[1])
	_becher(q(449, 0.95, 235.6), TONE[2])
	_brettspiel(q(293.4, 0.92, 129.6), -0.15)
	_brot(q(335.2, GAL + 0.86, 233), 0.09)
	_becher(q(334.2, GAL + 0.85, 237), TONE[1])
	f.lage = Transform3D.IDENTITY
	_mahlzeit(q(108, 2.3, 164.4), 0.6)
	_mahlzeit(q(462, 1.05, 239), 0.55)
	# Körbe stehen auf Mauern und Kisten
	for t: Array in [[299.6, 1.0, 134, 0.24, 1], [353.5, 3.35, 172.6, 0.23, 0], [126, 2.3, 164.4, 0.13, 0], [120, 2.3, 164.4, 0.13, 3], [482.2, 0.98, 189.2, 0.17, 1], [448.4, 1.05, 239, 0.13, 2], [445, 1.05, 165.7, 0.13, 0], [348.4, GAL + 0.6, 213.5, 0.16, 3]]:
		_korb(q(t[0], t[1], t[2]), t[3], t[4])
	# Tiere
	_katze(q(291.6, 0.92, 134), 0.6, Color("d98a4a"))
	_katze(q(75, 1.05, 99.1), 2.9, Color("e8dcc4"), true)
	_katze(q(386.6, 0.93, 239), -1.2, Color("5f5a66"), true)
	_katze(q(401, 0.55, 236.5), 0.4, Color("8a7a70"))
	_katze(q(440.4, 1.05, 165.7), 0.8, Color("c9a27a"))
	_katze(q(353.5, 3.35, 157.8), 0.2, Color("d98a4a"), true)
	_tauben([[q(68, 1.05, 99.1), 0.3], [q(70.5, 1.05, 99.2), 2.2], [q(58.1, 1.05, 121), 1.2], [q(131, 4.4, 172.6), 1.9], [q(101, 2.3, 164.4), 0.4], [q(103, 2.3, 164.3), 3.3],
		[q(289.5, 1.08, 175), 0.2], [q(294.2, 1.08, 180), 1.6], [q(362, 5.93, 192), 0.5], [q(364.6, 5.9, 194.4), 2.5], [q(350, 7.98, 225), 1.4], [q(353, 7.98, 225.1), 1.8], [q(361, 7.98, 225), 4.6], [q(432.2, 1.05, 148), 1.5], [q(432.3, 1.05, 151), 0.3], [q(454, 1.05, 165.7), 2.6], [q(471, 1.05, 239), 0.9], [q(207, 5.99, 207.5), 1.1]])
	_moewe(q(33, 8.6, 170), 0.7)
	_moewe(q(491, 9.25, 121), 2.5)
	_schwalben(q(300, 13.0, 170), 14)
	_schwalben(q(480, 15.0, 260), 9)
	# Decken und Teppiche lüften
	_wandpunkt(326.4, GAL + 1.0, 214.5, 3)
	_decke_lueften(0.0, 1.0, 0.8, Color("a5493a"))
	_wandpunkt(294, 0.45 + 1.0, 239.6, 0)
	_decke_lueften(0.0, 1.1, 0.75, Color("41608a"))
	_wandpunkt(180, W14 + 1.0, 248.8, 0)
	_decke_lueften(0.0, 1.0, 0.75, Color("c98f4a"))
	_wandpunkt(150, W14 + 1.0, 239.5, 0)
	_decke_lueften(0.0, 0.9, 0.7, Color("6f8f6a"))
	# Arbeitsgerät an den Wänden
	_wandpunkt(177, 0, 131.6, 3)
	_besen(0.0)
	_wandpunkt(86, W14, 187, 1)
	_leiter(0.0, 2.9)
	_wandpunkt(86, 2.9, 142.5, 1)
	_buendel(-0.4, 0.0, 3)
	_wandpunkt(252, 2.5, 135, 0)
	_buendel(0.0, 0.0, 7)
	_wandpunkt(405, 2.5, 134, 0)
	_buendel(0.0, 0.0, 8)
	_wandpunkt(464, 0, 166, 0)
	_besen(0.0)
	_wandpunkt(512, 1.95, 186, 0)
	_buendel(-0.6, 0.0, 4)
	_wandpunkt(495, 1.95, 225, 3)
	_buendel(-0.5, 0.0, 3)
	_wandpunkt(424, 2.45, 210, 2)
	_buendel(-0.6, 0.0, 5)
	f.lage = Transform3D.IDENTITY
	# Rückseiten zum Holzsteg hin
	_wandpunkt(261.5, 0.95, 244, 0)
	_laden(0, 0, 0.8, 0.95, TUERKIS.lerp(GRAUHOLZ, 0.2))
	_blumenkasten(0, -0.06, 2)
	_platzer(-1.0, 0.5, 0.5)
	_ranke([Vector3(3.0, -0.9, 0), Vector3(2.9, 0.4, 0), Vector3(2.2, 1.3, 0), Vector3(1.1, 1.5, 0)], 0.26, EFEU, 9.0)
	_wandpunkt(273, 1.65, 244, 0)
	_buendel(-0.4, 0.0, 4)
	_wandpunkt(222, 2.35, 239, 0)
	_laden(0, 0, 0.8, 0.95, ROT_BRETT.lerp(GRAUHOLZ, 0.3))
	_laden(-2.3, 0.35, 0.7, 0.85, ROT_BRETT.lerp(GRAUHOLZ, 0.3), true)
	_blumenkasten(0, -0.06, 0)
	_platzer(-1.2, 0.2, 0.55)
	f.lage = Transform3D.IDENTITY
	_webstuhl(q(372.9, 0.0, 212.1), q(379.2, 1.95, 214.4))
	# Licht im Durchgang, Rauch aus Herd und Badeofen
	_haengelampe(q(219, 2.05, 139.7), 0.25)
	_lampe(q(219, 1.8, 141), "ffc27a", 5.0, 0.7)
	_rauch(q(206.5, 7.6, 228.5))
	_rauch(q(362.5, 6.0, 193.5), 5)
	_rauch(q(191.2, 4.9, 224.5), 5)
	_segelleine(q(145.5, 5.0, 224), q(198, 5.3, 226))
	_segelleine(q(86.5, 5.4, 178), q(129, 4.6, 176))
	_wimpel(q(344, 6.3, 133), q(326, 5.9, 211))


# --- Sparsam: Rückseiten, die in der Wand stecken, werden gar nicht erst gezeichnet ---

func _stand() -> int:
	return f._p["matt"].size() if f._p.has("matt") else 0


## Wirft alle Dreiecke ab Stelle ab weg, die von der Wand aus nach hinten zeigen
func _ohne_ruecken(ab: int, vorn: Vector3) -> void:
	var p: PackedVector3Array = f._p["matt"]
	var n: PackedVector3Array = f._n["matt"]
	var c: PackedColorArray = f._c["matt"]
	var j := ab
	for i in range(ab, p.size(), 3):
		if (p[i + 2] - p[i]).cross(p[i + 1] - p[i]).normalized().dot(vorn) < -0.3:
			continue
		if i != j:
			for e in 3:
				p[j + e] = p[i + e]
				n[j + e] = n[i + e]
				c[j + e] = c[i + e]
		j += 3
	p.resize(j)
	n.resize(j)
	c.resize(j)
	f._p["matt"] = p
	f._n["matt"] = n
	f._c["matt"] = c


func _steinwand(x0: float, x1: float, y0: float, y1: float, dick: float, loecher: Array, oben := Callable()) -> void:
	var ab := _stand()
	var o := loecher.duplicate()  # je Öffnung ein Stück Mauer, sonst fallen Steine in die Nachbarbögen
	o.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var von := x0
	for i in maxi(1, o.size()):
		var bis := x1
		if i < o.size() - 1:
			bis = (o[i][0] + o[i][1] * 0.5 + o[i + 1][0] - o[i + 1][1] * 0.5) * 0.5
		super._steinwand(von, bis, y0, y1, dick, o.slice(i, i + 1), oben)
		von = bis
	_ohne_ruecken(ab, f.lage.basis.z.normalized())
	# Mörtel hinter den Fugen, sonst schaut man durch schmale Ritzen ins Haus oder in den Himmel
	var z := -minf(0.09, dick * 0.5)
	var teile := ceili((x1 - x0) / 0.5)
	var kanten := [x0 + 0.01, x1 - 0.01]
	for l: Array in o:
		kanten.append_array([l[0] - l[1] * 0.5 - 0.03, l[0] + l[1] * 0.5 + 0.03])
	if oben.is_valid():
		for i in range(1, teile):
			kanten.append(lerpf(x0, x1, float(i) / teile))
	kanten.sort()
	var ton: Color = _ton[1].darkened(0.3)
	for i in kanten.size() - 1:
		var a: float = maxf(kanten[i], x0 + 0.01)
		var b: float = minf(kanten[i + 1], x1 - 0.01)
		if b - a < 0.02:
			continue
		var m := (a + b) * 0.5
		var decke := y1 - 0.02
		if oben.is_valid():
			decke = minf(decke, minf(oben.call(a), oben.call(b)) - 0.06)
		var stuecke := [[y0, decke]]
		for l: Array in o:
			if absf(m - l[0]) < l[1] * 0.5 + 0.03:
				stuecke = [[y0, minf(decke, l[2] - 0.03)], [l[3] + 0.03, decke]]
		for s: Array in stuecke:
			if s[1] - s[0] > 0.03:
				_blatt4(Vector3(a, s[0], z), Vector3(b, s[0], z), Vector3(b, s[1], z), Vector3(a, s[1], z), Vector3.BACK, ton)


func _eckquader(o: Vector3, aussen: Vector2, y0: float, y1: float) -> void:
	var ab := _stand()
	super._eckquader(o, aussen, y0, y1)
	_ohne_ruecken(ab, f.lage.basis * Vector3(aussen.x, 0, aussen.y).normalized())


func _brettwand(x0: float, x1: float, y0: float, y1: float, loecher: Array, farbe: Color, oben := Callable()) -> void:
	var ab := _stand()
	super._brettwand(x0, x1, y0, y1, loecher, farbe, oben)
	_ohne_ruecken(ab, f.lage.basis.z.normalized())


# --- Kanal hinter dem Holzsteg ---

const SPIEGEL := -6.9
const WAENDE := Vector2(11.8, 25.0)
var _schwimmt := []  # [Knoten, Ort, Drehung, Takt, Weite]


## Das Wasser steht direkt an den Hauswänden. Boote und Enten sind eigene Knoten, sie schaukeln und treiben.
func _kanal() -> void:
	f.lage = Transform3D.IDENTITY
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(124, WAENDE.y - WAENDE.x + 5.0)
	p.subdivide_width = 90
	p.subdivide_depth = 8
	m.mesh = p
	m.name = "wasser"
	m.position = Vector3(0, SPIEGEL, (WAENDE.x + WAENDE.y) * 0.5)
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = load("res://grafik/kanal.gdshader")
	m.material_override.set_shader_parameter("mauer", WAENDE)
	m.material_override.set_shader_parameter("lichter", 0.5)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_ton = MAUER
	for bx: float in [-36.0, 21.0]:
		_kanalbruecke(bx)
	_kanalreihe()
	var ufer := Image.create(256, 1, false, Image.FORMAT_RF)  # wie weit jedes Haus vorsteht, damit der Schaum an der Wand sitzt
	for i in 256:
		var x := (i + 0.5) / 256.0 * 128.0 - 64.0
		ufer.set_pixel(i, 0, Color(_ufer_bei(x), 0, 0))
	m.material_override.set_shader_parameter("ufer", ImageTexture.create_from_image(ufer))
	# Türen zum Wasser und Fenster in den eigenen Untergeschossen
	for w: Array in [[340, 239.6, -5.2, 1], [358, 239.6, -3.6, 0], [376, 239.6, -3.6, 0], [394, 239.6, -5.2, 1], [262, 244, -3.4, 0], [274, 244, -3.4, 0], [166, 240, -3.4, 0], [188, 240, -3.4, 0], [214, 239, -3.4, 0]]:
		_wandpunkt(w[0], w[2], w[1] - (0.5 if w[1] == 239.6 else 0.0), 0)
		_laden(0, 0, 0.95, 1.15, [TUERKIS, ROT_BRETT.lerp(GRAUHOLZ, 0.3)][int(w[0]) % 2])
		if w[3] == 0:
			_blumenkasten(0, -0.06, int(w[0]) % 3)
	f.lage = Transform3D.IDENTITY
	for l: Array in [[-17.5, -0.05, 14.15, -13.2, -1.25], [-3.0, -0.05, 14.15, 1.2, -1.4], [9.0, -1.4, 12.2, 12.6, -1.2]]:
		_segelleine(Vector3(l[0], l[1], l[2]), Vector3(l[3], l[4], _ufer_bei(l[3]) + 0.05))
	# Boote an Ringen, dazu zwei, die mitten im Wasser treiben
	var streifen := [ROT_BRETT, TUERKIS, OCKER, BLAU, KREIDE]
	var i := 0
	for b: Array in [[-24.0, 23.2, 0.05, 5.2, 0, 0.0], [-10.5, 23.3, 3.2, 4.6, 1, 0.0], [3.5, 23.2, 0.0, 5.4, 3, 0.0], [12.5, 23.3, 3.1, 4.8, 2, 0.0], [33.0, 23.2, 0.0, 5.0, 0, 0.0], [-14.0, 18.2, 0.12, 5.2, 3, 5.0], [6.0, 19.6, 3.05, 5.0, 0, 6.0]]:
		_schwimmer(func() -> void: _boot(Transform3D.IDENTITY, b[3], streifen[i % 5], CREME.lerp(BRETT, 0.4), b[4]), Vector3(b[0], SPIEGEL + 0.16, b[1]), b[2], i * 1.7, b[5])
		if b[5] == 0.0:
			f.rohr("matt", [Vector3(b[0] + 1.6, SPIEGEL + 0.55, b[1]), Vector3(b[0] + 1.9, SPIEGEL + 0.35, b[1] + 0.8), Vector3(b[0] + 2.0, SPIEGEL + 0.6, _ufer_bei(b[0] + 2.0) + 0.02)], [0.025, 0.025, 0.025], 5, SEIL, SEIL)
		i += 1
	for e: Array in [[-19.5, 17.0, 0.4, 3.0], [-1.0, 17.4, 2.8, 4.0], [14.0, 17.8, 0.2, 3.5]]:
		_schwimmer(_entenfamilie, Vector3(e[0], SPIEGEL, e[1]), e[2], e[0], e[3])


## Baut etwas als eigenen Knoten, der auf dem Wasser schaukelt und um weite Meter hin und her treibt
func _schwimmer(bauen: Callable, o: Vector3, dreh: float, takt: float, weite: float) -> void:
	var alt := f
	f = Form.new()
	f.wuerfel.seed = 40 + _schwimmt.size()
	bauen.call()
	var n := Node3D.new()
	n.name = "schwimmt%d" % _schwimmt.size()
	n.transform = Transform3D(Basis(Vector3.UP, dreh), o)
	var netze := f.netze()
	f = alt
	for id: String in netze:
		var m := MeshInstance3D.new()
		m.mesh = netze[id]
		m.material_override = werk(id)
		n.add_child(m)
	add_child(n)
	_schwimmt.append([n, o, dreh, takt, weite])


func _process(dt: float) -> void:
	super(dt)
	for s: Array in _schwimmt:
		var t: float = _t + s[3] * 3.0
		var u := t * 0.35 / maxf(s[4], 1.0)
		var ort: Vector3 = s[1] + Vector3(sin(u) * s[4], 0.04 * sin(t * 1.3), 0.35 * sin(u * 2.0) * signf(s[4]))
		(s[0] as Node3D).transform = Transform3D(Basis(Vector3.UP, s[2] + 0.09 * sin(t * 0.31)) * Basis(Vector3.RIGHT, 0.045 * sin(t * 1.1)) * Basis(Vector3.BACK, 0.02 * sin(t * 0.8 + 1.0)), ort)


func _entenfamilie() -> void:
	for e: Array in [[0.0, 0.0, 1.0], [-0.75, 0.3, 0.55], [-1.15, -0.05, 0.5], [-1.5, 0.35, 0.52]]:
		var klein: bool = e[2] < 0.9
		var c := Color("e9c65a") if klein else Color("a98a6a")
		f.lage = Transform3D(Basis(Vector3.UP, f.z(-0.2, 0.2)).scaled(Vector3.ONE * e[2]), Vector3(e[0], 0, e[1]))
		f.rohr("matt", [Vector3(-0.36, 0.2, 0), Vector3(-0.24, 0.1, 0), Vector3(-0.05, 0.07, 0), Vector3(0.12, 0.1, 0), Vector3(0.22, 0.12, 0)], [0.0, 0.1, 0.16, 0.13, 0.0], 9, c, c.lightened(0.15))
		f.rohr("matt", [Vector3(0.14, 0.12, 0), Vector3(0.2, 0.27, 0), Vector3(0.21, 0.37, 0), Vector3(0.25, 0.43, 0), Vector3(0.3, 0.42, 0)], [0.07, 0.05, 0.065, 0.065, 0.0], 8, c if klein else Color("3f7a5c"), c if klein else Color("5a9a70"))
		f.rohr("matt", [Vector3(0.29, 0.39, 0), Vector3(0.38, 0.37, 0)], [0.028, 0.012], 5, Color("f0a030"), Color("f0a030"))
	f.lage = Transform3D.IDENTITY


## Steinbrücke über den Kanal, ein flacher Bogen aus Keilsteinen
func _kanalbruecke(x: float) -> void:
	f.lage = Transform3D.IDENTITY
	var a := WAENDE.x - 0.3
	var b := WAENDE.y + 0.4
	var n := 17
	var unten := func(u: float) -> float: return SPIEGEL - 0.5 + 3.2 * pow(maxf(sin(PI * u), 0.0), 0.7)
	var oben := func(u: float) -> float: return SPIEGEL + 1.5 + 1.9 * sin(PI * u)
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var z0 := lerpf(a, b, u0)
		var z1 := lerpf(a, b, u1)
		for s: float in [-1.0, 1.0]:
			var x0 := x + s * 1.75
			var nn := Vector3(s, 0, 0)
			f.platt("matt", PackedVector3Array([Vector3(x0, unten.call(u0), z0), Vector3(x0, unten.call(u1), z1), Vector3(x0, oben.call(u1) + 0.1, z1), Vector3(x0, oben.call(u0) + 0.1, z0)]), nn, MAUER[0].lerp(MAUER[1], f.z(0, 0.5)))
			# Keilstein und Brüstung
			var y0: float = unten.call(u0)
			var y1: float = unten.call(u1)
			f.balken("matt", Vector3(x0 + s * 0.03, y0 + 0.12, z0 + 0.01), Vector3(x0 + s * 0.03, y1 + 0.12, z1 - 0.01), 0.16, 0.42, MAUER[1].lerp(MAUER[2], f.z(0, 0.6)), Vector3.UP, 0.03)
			f.balken("matt", Vector3(x0, oben.call(u0) + 0.42, z0 + 0.01), Vector3(x0, oben.call(u1) + 0.42, z1 - 0.01), 0.34, 0.8, MAUER[0].lerp(MAUER[1], f.z(0.2, 1)), Vector3.UP, 0.04)
		var c := MAUER[0].lerp(MAUER[1], f.z(0, 0.8))
		f.platt("matt", PackedVector3Array([Vector3(x - 1.75, oben.call(u0), z0), Vector3(x + 1.75, oben.call(u0), z0), Vector3(x + 1.75, oben.call(u1), z1), Vector3(x - 1.75, oben.call(u1), z1)]), Vector3.UP, c)
		f.platt("matt", PackedVector3Array([Vector3(x - 1.75, unten.call(u0), z0), Vector3(x + 1.75, unten.call(u0), z0), Vector3(x + 1.75, unten.call(u1), z1), Vector3(x - 1.75, unten.call(u1), z1)]), Vector3.DOWN, MAUER[0].darkened(0.2))
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x + 1.92, 0, 18.0))
	_ranke([Vector3(-3.2, SPIEGEL + 4.1, 0), Vector3(-2.4, SPIEGEL + 4.2, 0), Vector3(-2.2, SPIEGEL + 3.4, 0), Vector3(-2.3, SPIEGEL + 2.8, 0)], 0.3, EFEU, 9.0, false)
	f.lage = Transform3D.IDENTITY


# --- Häuser am Wasser: jedes eigen, mit tiefen Öffnungen, Wassertoren, Balkonen, Loggien und Erkern ---

## [x von, x bis, Traufe über dem Wasser, wie weit vorn, Giebel zum Wasser, Art, Putz, Läden]
## Art: 0 Balkon, 1 Loggia, 2 Fachwerk kragt vor, 3 Lastbalken am Giebel, 4 Bogengang am Wasser
const KANALHAEUSER := [
	[-62.0, -54.6, 8.6, 0.0, 0, 0, "eab08e", 1], [-54.6, -48.4, 10.4, 0.4, 1, 3, "f6e6c8", 0], [-48.4, -40.6, 7.4, -0.5, 0, 4, "d98a62", 2],
	[-40.6, -34.6, 9.2, 0.2, 1, 2, "a9cbd0", 1], [-34.6, -27.2, 7.0, -0.6, 0, 1, "f0d9b0", 0], [-27.2, -21.6, 10.6, 0.5, 1, 3, "c8654a", 2],
	[-21.6, -14.0, 8.4, -0.3, 0, 0, "f6e6c8", 1], [-14.0, -8.6, 9.6, 0.35, 1, 2, "e6a887", 0], [-8.6, -0.6, 7.2, -0.7, 0, 4, "ead2a4", 2],
	[-0.6, 4.6, 10.8, 0.45, 1, 3, "f3ead8", 1], [4.6, 11.8, 8.8, -0.2, 0, 1, "c25c44", 0], [11.8, 17.4, 9.4, 0.4, 1, 2, "f0d9b0", 2],
	[17.4, 25.0, 7.0, -0.5, 0, 0, "b5cdc4", 1], [25.0, 30.6, 10.2, 0.3, 1, 3, "e0a07a", 0], [30.6, 38.4, 8.0, -0.6, 0, 4, "f6e6c8", 2],
	[38.4, 44.0, 9.8, 0.4, 1, 2, "d98a62", 1], [44.0, 51.6, 7.6, -0.3, 0, 1, "eab08e", 0], [51.6, 57.0, 10.0, 0.2, 1, 3, "ead2a4", 2], [57.0, 63.0, 8.2, 0.0, 0, 0, "c8654a", 1]]


func _ufer_bei(x: float) -> float:
	for h: Array in KANALHAEUSER:
		if x >= h[0] and x < h[1]:
			return WAENDE.y - h[3]
	return WAENDE.y


func _kanalreihe() -> void:
	var zufall := f.wuerfel.state
	f.wuerfel.seed = 77
	var alt_ton := _ton
	for i in KANALHAEUSER.size():
		_kanalhaus(KANALHAEUSER[i], i)
	_weit = false
	# Das große Haus gegenüber steht auf eigenen Wassertoren
	for w: Array in [[8.7, 2.95, 4, "ead2a4"], [14.7, 3.0, 0, "f0d9b0"], [20.7, 2.95, 5, "ead2a4"]]:
		f.lage = Transform3D(Basis.IDENTITY, Vector3(w[0], SPIEGEL, 12.24))
		_wasserfront(w[1], 6.35, w[2], Color(w[3]), TUERKIS, int(w[0]), 0.38)
		_kgesims(-w[1], w[1], 6.3, 0.22, 0.14)
	_dachton = Color(0, 0, 0, 0)
	_ton = alt_ton
	f.lage = Transform3D.IDENTITY
	f.wuerfel.state = zufall


func _kanalhaus(h: Array, nr: int) -> void:
	var l: float = (h[1] - h[0]) * 0.5
	var hoch: float = h[2]
	var hin := Transform3D(Basis(Vector3.UP, PI), Vector3((h[0] + h[1]) * 0.5, SPIEGEL, WAENDE.y - h[3]))
	var c := Color(h[6])
	var laden: Color = [TUERKIS, ROT_BRETT, Color("7f9a5a")][h[7]]
	const T := 7.6
	_weit = absf(h[0] + h[1]) * 0.5 > 34.0
	f.lage = hin
	_wasserfront(l, hoch, h[5], c, laden, nr, 0.36)
	f.lage = hin
	var seite := c.darkened(0.1)
	for s: float in [-1.0, 1.0]:
		_blatt4(Vector3(s * l, -1, -0.02), Vector3(s * l, -1, -T), Vector3(s * l, hoch, -T), Vector3(s * l, hoch, -0.02), Vector3(s, 0, 0), seite.darkened(0.12), seite, "putz")
	# Dach
	_dachton = [Color(0.85, 0.5, 0.34, 0.6), Color(0.62, 0.34, 0.26, 0.8), Color(0.86, 0.66, 0.46, 0.7)][nr % 3]
	var vor := 0.5 + (0.75 if h[5] == 2 else 0.0)
	if h[4]:
		var fh := l * f.z(0.62, 0.8)
		var fall := fh / l * 0.4
		var gz := 0.82 if h[5] == 2 else -0.02
		var spitz := Vector3(0, hoch + fh, gz)
		f.tri("putz", Vector3(-l, hoch, gz), Vector3(l, hoch, gz), spitz, Vector3.BACK, Vector3.BACK, Vector3.BACK, c, c, c)
		for s: float in [-1.0, 1.0]:
			_kdach(Vector3(0, hoch + fh + 0.14, -T), Vector3(0, hoch + fh + 0.14, vor), Vector3(s * (l + 0.4), hoch - fall + 0.14, -T), 0.2)
			_kbalken(Vector3(s * (l + 0.3), hoch - fall + 0.06, vor - 0.14), Vector3(0, hoch + fh + 0.02, vor - 0.14), 0.16, 0.22)
		_first(Vector3(0, hoch + fh + 0.18, -T), Vector3(0, hoch + fh + 0.18, vor))
		for s: float in [-0.8, 0.0, 0.8]:  # Pfettenköpfe
			f.balken("matt", Vector3(s * l, hoch + fh * (1.0 - absf(s)) - 0.12, -0.2), Vector3(s * l, hoch + fh * (1.0 - absf(s)) - 0.12, vor - 0.05), 0.18, 0.2, HOLZ, Vector3.UP, 0.03)
		if h[5] != 3:  # rundes Giebelloch mit Steinkranz
			var r := 0.36
			var o := Vector3(0, hoch + fh * 0.34, gz + 0.02)
			var p := PackedVector3Array()
			for k in 12:
				p.append(o + Vector3(cos(TAU * k / 12.0) * r, sin(TAU * k / 12.0) * r, -0.005))
			f.platt("matt", p, Vector3.BACK, Color("2c3658"))
			for k in 10:
				f.lage = hin * Transform3D(Basis(Vector3.BACK, TAU * k / 10.0), o)
				_kstein(Vector3(r - 0.03, -0.125, -0.05), Vector3(r + 0.19, 0.125, f.z(0.08, 0.13)), MAUER[1], MAUER[2])
			f.lage = hin
		else:
			_lastbalken(hoch, fh, laden)
	else:
		var fh := f.z(1.5, 2.0)
		var m := -T * 0.5
		var fall := fh / -m * (vor + 0.2)
		_kdach(Vector3(-l - 0.12, hoch + fh + 0.14, m), Vector3(l + 0.12, hoch + fh + 0.14, m), Vector3(-l - 0.12, hoch - fall + 0.14, vor + 0.2), 0.2)
		f.platt("matt", PackedVector3Array([Vector3(-l, hoch + fh + 0.1, m), Vector3(l, hoch + fh + 0.1, m), Vector3(l, hoch - 0.2, -T - 0.4), Vector3(-l, hoch - 0.2, -T - 0.4)]), Vector3(0, 1, -0.5).normalized(), TONE[nr % 5].darkened(0.1))
		_first(Vector3(-l - 0.12, hoch + fh + 0.18, m), Vector3(l + 0.12, hoch + fh + 0.18, m))
		_sparren(Vector3(-l + 0.1, hoch - fall * 0.8, vor + 0.05), Vector3(l - 0.1, hoch - fall * 0.8, vor + 0.05), Vector3.BACK)
		for s: float in [-1.0, 1.0]:
			f.tri("putz", Vector3(s * l, hoch, 0), Vector3(s * l, hoch, -T), Vector3(s * l, hoch + fh, m), Vector3(s, 0, 0), Vector3(s, 0, 0), Vector3(s, 0, 0), seite, seite, seite)
	if nr % 3 != 1:  # Schornstein
		var sx := l * (0.5 if nr % 2 else -0.45)
		_ton = BRICK
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(sx, hoch, -2.6))
		_mauerwerk(Vector3(-0.38, 0.1, -0.32), Vector3(0.38, 2.7, 0.32), 0, 0.3, 0.14, 0.5)
	f.lage = hin


## Eine Hauswand am Wasser. x längs, y = 0 ist der Wasserspiegel, z = 0 die Außenseite, tief: wie weit die Öffnungen zurückspringen
func _wasserfront(l: float, hoch: float, art: int, c: Color, laden: Color, nr: int, tief: float) -> void:
	var hin := f.lage
	var y1 := 3.05  # Sockel aus Stein
	var stein: Array[Color] = [MAUER, SAND_STEIN, BRICK][nr % 3]
	_ton = stein
	var flach := tief > 0.37  # vor dem großen Haus ist hinter der Wand kein Platz für Räume
	var tore := []
	if art == 4:
		var n := 3
		for i in n:
			tore.append([(i - (n - 1) * 0.5) * l * 0.64, l * 0.46, -1.0, 2.35, l * 0.23, "tor"])
	else:
		var gx := l * (0.36 if nr % 2 else -0.36)
		tore.append([gx, 1.9, -1.0, 2.3, 0.95, "tor"])
		tore.append([-gx * 1.15, 0.8, 1.15, 2.05, 0.0, "fenster"])
	_steinwand(-l, l, -0.9, y1, tief, tore)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -tief * 0.5))
	_ton = MAUER if stein != MAUER else SAND_STEIN
	for t: Array in tore:
		if t[4] > 0.0:
			_kbogen(t, -0.3, tief, 0.28)
	f.lage = hin
	if flach or _weit:
		for t: Array in tore:
			_scheibe(t, -tief + 0.01, false)
			if t[4] > 0.0:
				_wassertor(t, -tief + 0.06, laden)
	else:
		_torraum(-l + 0.1, l - 0.1, y1 - 0.15, tief, tore, laden, nr)
	for t: Array in tore:
		if t[4] == 0.0:
			_eisengitter(t, -0.12)
			_kstein(Vector3(t[0] - 0.58, t[2] - 0.16, -0.2), Vector3(t[0] + 0.58, t[2], 0.13), MAUER[1], MAUER[2])
			_kstein(Vector3(t[0] - 0.62, t[3], -0.2), Vector3(t[0] + 0.62, t[3] + 0.24, 0.09), MAUER[1], MAUER[2])
	# Tang am Wasser und Festmacherringe
	for k in int(l * 2.4):
		var x := f.z(-l, l)
		if not tore.any(func(t: Array) -> bool: return absf(x - t[0]) < t[1] * 0.5 + 0.15):
			f.krone("blatt", Vector3(x, 0.08, 0.05), Vector3(0.24, 0.13, 0.05), 8, 0.15, MOOS[0].darkened(0.25), MOOS[0], 0.8, true)
	# Obergeschosse
	var stock := maxi(1, roundi((hoch - y1) / 2.75))
	var sh := (hoch - y1) / stock
	var vor := 0.0
	for s in stock:
		var u := y1 + s * sh
		var o := u + sh
		var letzter := s == stock - 1
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, vor))
		if art == 1 and letzter:
			_loggia(l, u, o, c, laden, tief, nr)
			continue
		if art == 2 and s == stock - 1 and s > 0:
			_vorkragung(l, u, o, c, laden, nr)
			continue
		var n := maxi(2, roundi(l * 2.0 / 2.35))
		var loecher := []
		var balkon := art == 0 and s == 0
		for i in n:
			var x := lerpf(-l, l, (i + 0.5) / n) + f.z(-0.12, 0.12)
			var tuer := balkon and i == n / 2
			var bogen := (nr + s) % 2 == 0
			var b := 0.95 if tuer else f.z(0.78, 0.95)
			var y0 := u + (0.12 if tuer else f.z(0.75, 0.88))
			loecher.append([x, b, y0, minf(o - 0.42, y0 + (2.1 if tuer else f.z(1.3, 1.5))), b * 0.5 if bogen else 0.0, "tor"])
		f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, 0, -tief * 0.5))
		_lochwand(-l, l, u, o, tief, loecher, c.darkened(0.04), c, c.lightened(0.08))
		_ton = MAUER if nr % 2 else SAND_STEIN
		for t: Array in loecher:
			if t[4] > 0.0:
				_kbogen(t, t[2], tief, 0.2)
		f.lage = hin
		for i in loecher.size():
			_wohnfenster(loecher[i], tief, laden, balkon and i == n / 2, nr + s * 3 + i)
		_kgesims(-l, l, u - 0.09, 0.2, 0.13)
		if f.wuerfel.randf() < 0.7:
			var x := lerpf(-l, l, float(1 + wuerfel(n - 1)) / n) if n > 1 else 0.0
			_platzer(x, u + 0.3, f.z(0.3, 0.5))
		if balkon:
			_wasserbalkon(l * 0.86, u + 0.06, nr)
	f.lage = hin
	var y := -0.5  # Ecksteine
	var i := 0
	while y < hoch - 0.3 and (art != 2 or y < hoch - sh - 0.3) and (art != 1 or y < hoch - sh - 0.2):
		var e := y + f.z(0.34, 0.5)
		for s: float in [-1.0, 1.0]:
			var lang := (0.62 if (i + int(s > 0.0)) % 2 else 0.36) * f.z(0.85, 1.15)
			_kstein(Vector3(minf(s * l, s * (l - lang)), y, -0.2), Vector3(maxf(s * l, s * (l - lang)), minf(e, hoch - 0.05) - 0.01, f.z(0.05, 0.1)), MAUER[0].lerp(MAUER[1], f.z(0.3, 1)), MAUER[2])
		y = e
		i += 1
	if nr % 2 == 0 and art != 2:  # Ranke vom Dach bis fast ans Wasser
		var x := l * (0.93 if nr % 4 else -0.93)
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.1))
		_ranke([Vector3(x, hoch - 0.3, 0), Vector3(x * 0.95, hoch * 0.7, 0), Vector3(x * 0.98, hoch * 0.45, 0), Vector3(x * 0.92, 1.4, 0)], 0.36, [ROT, EFEU, FLIEDER, EFEU][nr / 2 % 4], 9.0)
	f.lage = hin


## Hintergrund einer Öffnung: dunkel, manche Stube ist erleuchtet
func _scheibe(t: Array, z: float, hell: bool) -> void:
	var c := Color("2c3658")
	var b: float = t[1] * 0.5 + 0.1
	var u: float = t[2] - 0.05
	var o: float = t[3] + 0.08
	if hell or _bewohnt(Vector3(t[0], u, 0)):
		_leuchtglas(t[0], b, u, o, z)
		return
	var p := [Vector3(t[0] - b, u, z), Vector3(t[0] + b, u, z), Vector3(t[0] + b, o, z), Vector3(t[0] - b, o, z)]
	var d := c.darkened(0.35)
	f.tri("matt", p[0], p[1], p[2], Vector3.BACK, Vector3.BACK, Vector3.BACK, c, c, d)
	f.tri("matt", p[0], p[2], p[3], Vector3.BACK, Vector3.BACK, Vector3.BACK, c, d, d)


## Fenster in einer dicken Wand: Rahmen weit hinten, Steinbank, Läden stehen schräg offen, Vorhang oder Blumen
func _wohnfenster(t: Array, tief: float, laden: Color, tuer: bool, nr: int) -> void:
	var x: float = t[0]
	var hb: float = t[1] * 0.5
	var u: float = t[2]
	var o: float = t[3]
	_scheibe(t, -tief + 0.015, nr % 4 == 1)
	var holz := KREIDE.lerp(GRAUHOLZ, 0.35)
	var z := -tief + 0.09
	var fuss: float = o - t[4]
	for s: float in [-1.0, 1.0]:
		f.balken("matt", Vector3(x + s * (hb - 0.035), u, z), Vector3(x + s * (hb - 0.035), fuss, z), 0.08, 0.09, holz, Vector3.BACK)
	f.balken("matt", Vector3(x, u, z), Vector3(x, o, z), 0.06, 0.08, holz, Vector3.BACK)
	f.balken("matt", Vector3(x - hb, fuss, z), Vector3(x + hb, fuss, z), 0.07, 0.08, holz, Vector3.UP)
	if not tuer:
		_kstein(Vector3(x - hb - 0.2, u - 0.14, -0.25), Vector3(x + hb + 0.2, u, 0.19), MAUER[1], MAUER[2])
	if t[4] == 0.0:
		_kstein(Vector3(x - hb - 0.2, o, -0.25), Vector3(x + hb + 0.2, o + 0.22, 0.1), MAUER[1], MAUER[2])
	for s: float in [-1.0, 1.0]:
		if nr % 5 == 3 and s > 0.0:
			continue
		_fluegel(Vector3(x + s * (hb + (0.24 if t[4] > 0.0 else 0.03)), u + 0.03, 0.12), s, hb * 0.98, fuss + t[4] * 0.45 - u - 0.05, f.z(0.25, 1.0), laden)
	if not tuer and nr % 3 == 0:
		_kblumen(x, u - 0.02, nr)
	elif not tuer and nr % 3 == 1:
		var hin := f.lage
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(x, u - 0.02, 0.17))
		_segeltuch_schlicht(hb * 1.5, 0.75, [ROT_BRETT, KREIDE, OCKER.lerp(KREIDE, 0.4), HELLBLAU][nr % 4])
		f.lage = hin


## Fensterladen aus Brettern, um die Angel o gedreht. weit: 0 liegt an der Wand
func _fluegel(o: Vector3, s: float, b: float, h: float, weit: float, farbe: Color) -> void:
	var hin := f.lage
	var c := farbe.lerp(GRAUHOLZ, f.z(0.15, 0.35))
	f.lage = hin * Transform3D(Basis(Vector3.UP, -s * weit) * Basis(Vector3.BACK, f.z(-0.02, 0.02)), o)
	for k in 3:
		var a := s * b * k / 3.0
		var e := s * (b * (k + 1) / 3.0 - 0.012)
		_kstein(Vector3(minf(a, e), 0, -0.022), Vector3(maxf(a, e), h + f.z(-0.015, 0.01), 0.022), c.darkened(f.z(0, 0.14)), c.lightened(0.1))
	for y: float in [0.18, 0.8]:
		for z: float in [-0.04, 0.04]:
			f.balken("matt", Vector3(s * 0.02, y * h, z), Vector3(s * b * 0.97, y * h, z), 0.09, 0.03, c.darkened(0.2), Vector3.BACK)
	f.lage = hin


func _eisengitter(t: Array, z: float) -> void:
	_scheibe(t, -0.33, false)
	for k in 4:
		var x: float = t[0] + (k - 1.5) * t[1] * 0.24
		f.rohr("matt", [Vector3(x, t[2], z), Vector3(x, t[3], z)], [0.022, 0.022], 5, EISEN, EISEN.lightened(0.15))
	f.rohr("matt", [Vector3(t[0] - t[1] * 0.5, (t[2] + t[3]) * 0.5, z), Vector3(t[0] + t[1] * 0.5, (t[2] + t[3]) * 0.5, z)], [0.022, 0.022], 5, EISEN, EISEN)


## Zwei Torflügel, die bis ins Wasser reichen, oben ein Gitter
func _wassertor(t: Array, z: float, farbe: Color) -> void:
	_bogentuer(t, -0.6, z, 7, farbe.lerp(GRAUHOLZ, 0.35))
	for y: float in [0.45, 1.35]:
		f.balken("matt", Vector3(t[0] - t[1] * 0.5, y, z + 0.03), Vector3(t[0] + t[1] * 0.5, y, z + 0.03), 0.12, 0.05, HOLZ, Vector3.BACK)


## Halle hinter den Wassertoren: Stufen steigen aus dem Wasser, hinten Tür und Lampe
func _torraum(x0: float, x1: float, decke: float, tief: float, tore: Array, laden: Color, nr: int) -> void:
	if tore.size() == 2:  # nur ein Tor: der Raum ist schmal
		x0 = tore[0][0] - 1.35
		x1 = tore[0][0] + 1.35
	var v := -tief + 0.02
	var h := v - 2.6
	var c := Color("c99a76")
	var d := Color("7d6258")
	f.platt("matt", PackedVector3Array([Vector3(x0, -1, h), Vector3(x1, -1, h), Vector3(x1, decke, h), Vector3(x0, decke, h)]), Vector3.BACK, c)
	for s: Array in [[x0, 1.0], [x1, -1.0]]:
		f.platt("matt", PackedVector3Array([Vector3(s[0], -1, h), Vector3(s[0], -1, v), Vector3(s[0], decke, v), Vector3(s[0], decke, h)]), Vector3(s[1], 0, 0), d.lerp(c, 0.4))
	f.platt("matt", PackedVector3Array([Vector3(x0, decke, h), Vector3(x1, decke, h), Vector3(x1, decke, v), Vector3(x0, decke, v)]), Vector3.DOWN, d)
	for k in 3:
		var z := h + 1.5 - k * 0.42
		_kstein(Vector3(x0, -1.0, h), Vector3(x1, 0.14 + k * 0.17, z), MAUER[0].lerp(MOOS[0], 0.3 - k * 0.1), MAUER[1])
	var hin := f.lage
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0.46, h - 0.05))
	_blindtor((x0 + x1) * 0.5 + (0.5 if tore.size() == 2 else 0.0), 1.05, 1.95, laden)
	f.lage = hin
	_haengelampe(Vector3((x0 + x1) * 0.5 - 0.3, decke - 0.85, h + 1.4), 0.85)
	f.lage = Transform3D.IDENTITY
	_krug(hin * Vector3((x0 + x1) * 0.5 - 0.75, 0.48, h + 0.35), 0.6, TONE[nr % 5])
	_krug(hin * Vector3((x0 + x1) * 0.5 - 0.35, 0.48, h + 0.28), 0.45, TONE[(nr + 2) % 5])
	f.lage = hin


## Balkon auf Kragbalken, mit Geländer, Pfosten und kleinem Ziegeldach
func _wasserbalkon(l: float, y: float, nr: int) -> void:
	var hin := f.lage
	var t := 1.15
	var n := maxi(3, roundi(l * 2.0 / 1.3))
	for i in n + 1:
		var x := lerpf(-l + 0.1, l - 0.1, float(i) / n)
		_kbalken(Vector3(x, y - 0.2, -0.2), Vector3(x, y - 0.2, t + 0.14), 0.17, 0.2)
		_kbalken(Vector3(x, y - 1.0, 0.02), Vector3(x, y - 0.28, t * 0.75), 0.12, 0.12)
	var k := maxi(6, roundi(l * 2.0 / 0.32))
	for i in k:
		var c := GRAUHOLZ.lerp(HONIG, f.z(0, 0.7)).darkened(f.z(0, 0.16))
		_kstein(Vector3(lerpf(-l, l, float(i) / k) + 0.006, y - 0.1, 0.02), Vector3(lerpf(-l, l, float(i + 1) / k) - 0.006, y - 0.02 + f.z(0, 0.015), t + f.z(0, 0.06)), c, c.lightened(0.1))
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, y, t - 0.06))
	_gitter(-l + 0.08, l - 0.08, 0.85)
	f.lage = hin
	for s: float in [-1.0, 1.0]:
		f.balken("matt", Vector3(s * (l - 0.06), y + 0.83, 0), Vector3(s * (l - 0.06), y + 0.83, t), 0.09, 0.09, GRAUHOLZ)
		f.balken("matt", Vector3(s * (l - 0.06), y + 0.15, 0), Vector3(s * (l - 0.06), y + 0.75, t), 0.07, 0.05, GRAUHOLZ)
		_kbalken(Vector3(s * (l - 0.06), y, t - 0.06), Vector3(s * (l - 0.06), y + 2.2, t - 0.06), 0.14, 0.14, 0.0, Vector3.RIGHT)
	_kbalken(Vector3(-l, y + 2.24, t - 0.06), Vector3(l, y + 2.24, t - 0.06), 0.14, 0.15)
	_kdach(Vector3(-l - 0.1, y + 2.78, 0.06), Vector3(l + 0.1, y + 2.78, 0.06), Vector3(-l - 0.1, y + 2.36, t + 0.25), 0.15)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, y + 0.86, t - 0.06))
	_decke_lueften(l * (0.45 if nr % 2 else -0.45), 1.1, 0.8, [ROT_BRETT, HELLBLAU, OCKER][nr % 3])
	f.lage = Transform3D.IDENTITY
	for x: float in [-0.75, 0.2, 0.7]:
		_krug(hin * Vector3(x * l, y, 0.4), f.z(0.4, 0.6), TONE[wuerfel(5)])
	f.lage = hin


## Offene Säulenhalle im obersten Geschoss, 1,9 m tief, hinten rot bemalt mit Türen
func _loggia(l: float, u: float, o: float, c: Color, laden: Color, tief: float, nr: int) -> void:
	var hin := f.lage
	var t := 1.9
	for s: float in [-1.0, 1.0]:  # Seitenpfeiler
		_glatt("putz", Vector3(minf(s * l, s * (l - 0.45)), u, -0.5), Vector3(maxf(s * l, s * (l - 0.45)), o, -0.01), c, c)
		f.platt("putz", PackedVector3Array([Vector3(s * (l - 0.02), u, -t), Vector3(s * (l - 0.02), u, 0), Vector3(s * (l - 0.02), o, 0), Vector3(s * (l - 0.02), o, -t)]), Vector3(-s, 0, 0), ROTPUTZ.lerp(CREME, 0.25))
	_blatt4(Vector3(-l, u, -t), Vector3(l, u, -t), Vector3(l, u + 1.0, -t), Vector3(-l, u + 1.0, -t), Vector3.BACK, ROTPUTZ, ROTPUTZ, "putz")
	_blatt4(Vector3(-l, u + 1.0, -t), Vector3(l, u + 1.0, -t), Vector3(l, o, -t), Vector3(-l, o, -t), Vector3.BACK, CREME, CREME, "putz")
	f.platt("matt", PackedVector3Array([Vector3(-l, u + 0.1, -t), Vector3(l, u + 0.1, -t), Vector3(l, u + 0.1, 0), Vector3(-l, u + 0.1, 0)]), Vector3.UP, PLATTE)
	f.platt("matt", PackedVector3Array([Vector3(-l, o - 0.02, -t), Vector3(l, o - 0.02, -t), Vector3(l, o - 0.02, 0), Vector3(-l, o - 0.02, 0)]), Vector3.DOWN, HOLZ)
	var n := maxi(3, roundi(l * 2.0 / 1.7))
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, u + 0.1, -t))
	for i in n:
		var x := lerpf(-l + 0.3, l - 0.3, (i + 0.5) / n)
		if i % 2 == nr % 2:
			_tuer(x, 0.95, 1.95, laden)
	f.lage = hin
	_kgesims(-l, l, u - 0.09, 0.22, 0.2)
	for i in range(1, n):
		_trommelsaeule(Vector3(lerpf(-l + 0.2, l - 0.2, float(i) / n), u + 0.12, -0.24), o - u - 0.42, 0.16)
	_kbalken(Vector3(-l, o - 0.17, -0.24), Vector3(l, o - 0.17, -0.24), 0.36, 0.3)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, u + 0.12, -0.1))
	_gitter(-l + 0.45, l - 0.45, 0.72)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, u + 0.86, -0.1))
	_decke_lueften(l * 0.35, 1.0, 0.9, [OCKER, HELLBLAU, ROT_BRETT][nr % 3])
	f.lage = hin
	_haengelampe(Vector3(-l * 0.3, o - 0.75, -1.0), 0.6)


## Oberstes Geschoss aus Fachwerk, ragt auf Balkenköpfen über das Wasser
func _vorkragung(l: float, u: float, o: float, c: Color, laden: Color, nr: int) -> void:
	var hin := f.lage
	var v := 0.85
	var n := maxi(3, roundi(l * 2.0 / 1.25))
	for i in n + 1:
		var x := lerpf(-l + 0.12, l - 0.12, float(i) / n)
		_kbalken(Vector3(x, u + 0.02, -0.3), Vector3(x, u + 0.02, v + 0.16), 0.2, 0.22)
		_kbalken(Vector3(x, u - 0.85, 0.02), Vector3(x, u - 0.08, v * 0.8), 0.14, 0.14)
	_kgesims(-l, l, u - 1.02, 0.18, 0.13)
	_blatt4(Vector3(-l, u - 1.0, -0.02), Vector3(l, u - 1.0, -0.02), Vector3(l, u + 0.2, -0.02), Vector3(-l, u + 0.2, -0.02), Vector3.BACK, c.darkened(0.12), c.darkened(0.2), "putz")
	f.platt("matt", PackedVector3Array([Vector3(-l, u + 0.13, -0.05), Vector3(l, u + 0.13, -0.05), Vector3(l, u + 0.13, v), Vector3(-l, u + 0.13, v)]), Vector3.DOWN, HOLZ.darkened(0.15))
	for s: float in [-1.0, 1.0]:
		f.platt("putz", PackedVector3Array([Vector3(s * l, u + 0.13, -0.05), Vector3(s * l, u + 0.13, v), Vector3(s * l, o, v), Vector3(s * l, o, -0.05)]), Vector3(s, 0, 0), c.darkened(0.06))
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, v))
	var m := maxi(2, roundi(l * 2.0 / 2.1))
	var loecher := []
	for i in m:
		var y0 := u + 0.95
		loecher.append([lerpf(-l, l, (i + 0.5) / m), 0.9, y0, minf(o - 0.4, y0 + 1.3), 0.0, "tor"])
	var vorn := f.lage
	f.lage = vorn * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.17))
	_lochwand(-l, l, u + 0.13, o, 0.34, loecher, c, c, c.lightened(0.06))
	f.lage = vorn
	for i in m:
		_wohnfenster(loecher[i], 0.34, laden, false, nr + i)
	# Balken: Schwelle, Rähm, Ständer und Streben
	for y: float in [u + 0.2, o - 0.12]:
		_kbalken(Vector3(-l, y, 0.02), Vector3(l, y, 0.02), 0.16, 0.2)
	for i in m + 1:
		var x := lerpf(-l + 0.09, l - 0.09, float(i) / m)
		_kbalken(Vector3(x, u + 0.28, 0.02), Vector3(x, o - 0.2, 0.02), 0.17, 0.15, 0.0, Vector3.RIGHT)
		if i < m:
			var e := lerpf(-l + 0.09, l - 0.09, float(i + 1) / m)
			f.balken("matt", Vector3(x + 0.08, u + 0.3, 0.01), Vector3(lerpf(x, e, 0.36), u + 0.76, 0.01), 0.12, 0.1, HOLZ, Vector3.BACK, 0.02)
			f.balken("matt", Vector3(e - 0.08, u + 0.3, 0.01), Vector3(lerpf(e, x, 0.36), u + 0.76, 0.01), 0.12, 0.1, HOLZ, Vector3.BACK, 0.02)
	# der Giebel darüber steht genauso weit vorn
	f.lage = hin


## Luke im Giebel, darüber ein Balken mit Rolle, Seil und Korb
func _lastbalken(hoch: float, fh: float, laden: Color) -> void:
	var hin := f.lage
	var y := hoch + 0.12
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, y, 0.0))
	_tuer(0, 0.95, minf(1.35, fh * 0.55), laden)
	f.lage = hin
	_kstein(Vector3(-0.68, hoch - 0.06, -0.2), Vector3(0.68, y, 0.24), MAUER[1], MAUER[2])
	var b := hoch + fh * 0.72
	_kbalken(Vector3(0, b, -0.3), Vector3(0, b, 1.35), 0.18, 0.22)
	f.lage = hin * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, b - 0.24, 1.15))
	f.dreh("matt", [Vector2(0, -0.04), Vector2(0.13, -0.04), Vector2(0.1, 0.0), Vector2(0.13, 0.04), Vector2(0, 0.04)], 10, [HOLZ, BRETT, HOLZ])
	f.lage = hin
	var tief := f.z(2.6, 4.6)
	f.rohr("matt", [Vector3(0, b - 0.1, 1.15), Vector3(0.02, b - tief * 0.5, 1.15), Vector3(0, b - tief + 0.42, 1.15)], [0.024, 0.024, 0.024], 5, SEIL, SEIL)
	for s: float in [-1.0, 1.0]:
		f.rohr("matt", [Vector3(0, b - tief + 0.45, 1.15), Vector3(s * 0.24, b - tief, 1.15)], [0.016, 0.016], 4, SEIL, SEIL)
	f.lage = Transform3D.IDENTITY
	_korb(hin * Vector3(0, b - tief - 0.24, 1.15), 0.27, wuerfel(3))
	f.lage = hin


# Sparsame Bausteine für die Häuser am Wasser: nur was man von vorn sieht

var _weit := false  # Häuser am Rand des Blicks: einfacher


## Behauener Stein: Vorderseite mit gebrochenen Kanten und vier Seiten, ohne Rückseite
func _kstein(a: Vector3, b: Vector3, c: Color, hell: Color) -> void:
	var k := minf(0.028, minf(b.x - a.x, b.y - a.y) * 0.25)
	var r := func() -> Vector3: return Vector3(f.z(-0.012, 0.012), f.z(-0.012, 0.012), 0)
	var aus := [Vector3(a.x, a.y, b.z - k), Vector3(b.x, a.y, b.z - k), Vector3(b.x, b.y, b.z - k), Vector3(a.x, b.y, b.z - k)]
	var inn := [Vector3(a.x + k, a.y + k, b.z) + r.call(), Vector3(b.x - k, a.y + k, b.z) + r.call(), Vector3(b.x - k, b.y - k, b.z) + r.call(), Vector3(a.x + k, b.y - k, b.z) + r.call()]
	f.platt("matt", PackedVector3Array(inn), Vector3.BACK, c)
	for i in 4:
		var j := (i + 1) % 4
		var n: Vector3 = [Vector3.DOWN, Vector3.RIGHT, Vector3.UP, Vector3.LEFT][i]
		var ton := c.lerp(hell, [0.0, 0.5, 1.0, 0.5][i])
		f.platt("matt", PackedVector3Array([aus[i], aus[j], inn[j], inn[i]]), (n + Vector3.BACK).normalized(), ton)
		f.platt("matt", PackedVector3Array([Vector3(aus[i].x, aus[i].y, a.z), Vector3(aus[j].x, aus[j].y, a.z), aus[j], aus[i]]), n, ton)


func _kbalken(a: Vector3, b: Vector3, breit: float, hoch: float, _krumm := 0.0, auf := Vector3.UP) -> void:
	f.balken("matt", a, b + Vector3(f.z(-0.02, 0.02), f.z(-0.02, 0.02), 0), breit * f.z(0.92, 1.08), hoch, EICHE.lerp(EICHE_HELL, f.z(0.0, 0.45)), auf, 0.025)


func _kgesims(x0: float, x1: float, y: float, h: float, vor: float) -> void:
	var x := x0
	while x < x1 - 0.02:
		var e := x + f.z(0.7, 1.4)
		if x1 - e < 0.5:
			e = x1
		_kstein(Vector3(x + 0.004, y, -0.2), Vector3(e - 0.004, y + h, vor + f.z(-0.02, 0.02)), MAUER[1].lerp(CREME, f.z(0.2, 0.7)), Color("fff2dc"))
		x = e


## Keilsteine um einen Bogen und Steine an den Seiten, z = 0 ist die Mitte der Wand
func _kbogen(l: Array, y0: float, dick: float, breit := 0.3) -> void:
	var hb: float = l[1] * 0.5
	var fuss: float = l[3] - l[4]
	var d := dick * 0.5
	var n := maxi(7, roundi(PI * (hb + 0.15) / 0.36)) | 1
	var weit: float = PI * (hb + l[4] + breit) * 0.5 / n
	var alt := f.lage
	for i in n:
		var w := PI * (i + 0.5) / n
		var auf := Vector2(cos(w) / hb, sin(w) / l[4]).normalized()
		f.lage = alt * Transform3D(Basis(Vector3.BACK, atan2(auf.y, auf.x) - PI * 0.5 + f.z(-0.04, 0.04)), Vector3(l[0] + cos(w) * (hb + breit * 0.5 - 0.02), fuss + sin(w) * (l[4] + breit * 0.5 - 0.02), 0))
		_kstein(Vector3(-weit * 0.5, -breit * 0.5, -d + 0.01), Vector3(weit * 0.5, breit * f.z(0.48, 0.58), d + f.z(0.05, 0.085)), _ton[0].lerp(_ton[1], f.z(0.4, 0.65)), _ton[2])
	f.lage = alt
	for s: float in [-1.0, 1.0]:
		var y := y0
		while y < fuss - 0.1:
			var h := minf(f.z(0.26, 0.4), fuss - y)
			if fuss - y - h < 0.12:
				h = fuss - y
			var innen: float = l[0] + s * (hb - 0.02)
			var aussen := innen + s * f.z(0.27, 0.42)
			_kstein(Vector3(minf(innen, aussen), y, -d + 0.01), Vector3(maxf(innen, aussen), y + h - 0.006, d + f.z(0.05, 0.085)), _ton[0].lerp(_ton[1], f.z(0.4, 0.65)), _ton[2])
			y += h


func _kblumen(x: float, oben: float, nr: int) -> void:
	_kstein(Vector3(x - 0.5, oben - 0.2, 0.1), Vector3(x + 0.5, oben, 0.36), BRETT.darkened(0.2), BRETT)
	var bunt: Array = [ROT, WEISS, FLIEDER][nr % 3]
	for k in 4:
		f.krone("blatt", Vector3(x - 0.38 + k * 0.25, oben + 0.05, 0.25), Vector3(0.18, 0.15, 0.13), 8, 0.21, EFEU[0] if k % 2 else bunt[0], EFEU[1] if k % 2 else bunt[1], 0.6, true)
	f.krone("blatt", Vector3(x, oben - 0.12, 0.36), Vector3(0.42, 0.16, 0.05), 12, 0.18, EFEU[0], EFEU[1], 0.9, true)


## Dach: in der Nähe einzelne Ziegel, am Rand des Blicks Bahnen mit Rippen
func _kdach(a: Vector3, b: Vector3, t: Vector3, alt_: float) -> void:
	if not _weit:
		_ziegelflaeche(a, b, t, alt_)
		return
	var v := t - a if absf((t - a).dot((b - a).normalized())) < 0.01 else t - b
	var n := (b - a).cross(v).normalized()
	n = n if n.y > 0.0 else -n
	var bahnen := maxi(4, roundi(a.distance_to(b) / 0.62))
	for i in bahnen:
		var p := a.lerp(b, float(i) / bahnen)
		var q0 := a.lerp(b, float(i + 1) / bahnen)
		for k in 3:
			var c: Color = TONE[wuerfel(5)].lerp(TONE[0], 0.4).darkened(f.z(0, 0.1)).lerp(_dachton, _dachton.a * 0.5)
			f.platt("matt", PackedVector3Array([p + v * k / 3.0, q0 + v * k / 3.0, q0 + v * (k + 1) / 3.0, p + v * (k + 1) / 3.0]), n, c)
		f.balken("matt", p + n * 0.05, p + v + n * 0.05, 0.22, 0.12, TONE[wuerfel(5)].lerp(_dachton, _dachton.a * 0.4), n, 0.05)
	f.platt("matt", PackedVector3Array([a - n * 0.1, b - n * 0.1, b + v - n * 0.1, a + v - n * 0.1]), -n, HOLZ.darkened(0.2))


# --- Großes Haus von innen: Stube am Dach, Treppengang nach unten, Halle, Ausgang in den Hof ---

const STUBE := 2.6
const GANG := Color("e9c27a")  # warmer, alter Kalkputz


## Außenhaut des Palasts. Wo Räume liegen, bleibt die Haut offen
func _palastkern(px0: float, px1: float, py: float) -> void:
	f.lage = Transform3D.IDENTITY
	var a := q(px0, -8, 80) + Vector3(0.12, 0, 0.12)
	var b := q(px1, 7.4, py - 4) - Vector3(0.12, 0, 0.12)
	_blatt4(Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), b, Vector3(a.x, b.y, b.z), Vector3.UP, CREME, CREME, "putz")
	_blatt4(a, Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), Vector3.FORWARD, CREME, CREME, "putz")
	var loch := []
	if px0 == 197.0:
		loch = [263, 272.5, 0.0, 2.45]
	elif px0 == 344.0:
		loch = [362.3, 370.7, STUBE, 4.95]
	_flaeche(a.x, b.x, a.y, b.y, b.z, 1.0, CREME, [loch] if loch else [])
	for s: Array in [[a.x, Vector3.LEFT, px0 == 197.0], [b.x, Vector3.RIGHT, px1 == 430.0]]:
		var z0 := a.z if s[2] else q(0, 0, 124).z  # zwischen den Teilen des Hauses liegen Räume
		_blatt4(Vector3(s[0], a.y, z0), Vector3(s[0], a.y, b.z), Vector3(s[0], b.y, b.z), Vector3(s[0], b.y, z0), s[1], CREME, CREME, "putz")


## Senkrechte Fläche quer zu z mit rechteckigen Löchern [px0, px1, h0, h1], n: Blickrichtung der Fläche
func _flaeche(x0: float, x1: float, y0: float, y1: float, z: float, n: float, c: Color, loecher: Array) -> void:
	var x := x0
	var teile := []
	for l: Array in loecher:
		var u := q(l[0], 0, 0).x
		var v := q(l[1], 0, 0).x
		teile.append_array([[x, u, y0, y1], [u, v, y0, l[2]], [u, v, l[3], y1]])
		x = v
	teile.append([x, x1, y0, y1])
	for t: Array in teile:
		if t[1] - t[0] > 0.02 and t[3] - t[2] > 0.02:
			_blatt4(Vector3(t[0], t[2], z), Vector3(t[1], t[2], z), Vector3(t[1], t[3], z), Vector3(t[0], t[3], z), Vector3(0, 0, n), c, c, "putz")


## Innenwand von a nach b, n zeigt in den Raum. Unten ein farbiger Sockel aus Putzstücken, loecher: [Mitte, Breite, Höhe] längs
func _innenwand(a: Vector3, b: Vector3, n: Vector3, hoch: float, c: Color, sockel: Color, loecher: Array = [], schraeg := 0.0) -> void:
	var x := Vector3.UP.cross(n)
	if x.dot(b - a) < 0.0:
		var w := a
		a = b
		b = w
	var l := Vector2(b.x - a.x, b.z - a.z).length() * 0.5
	f.lage = Transform3D(Basis(x, Vector3.UP, n), (a + b) * 0.5)
	var u := -l
	for t: Array in loecher + [[l, 0.0, 0.0]]:
		var v: float = t[0] - t[1] * 0.5
		if v - u > 0.02:
			_blatt4(Vector3(u, 0, 0), Vector3(v, 0, 0), Vector3(v, hoch, 0), Vector3(u, hoch, 0), Vector3.BACK, c.darkened(0.04), c, "putz")
		if t[1] > 0.0:
			_blatt4(Vector3(v, t[2], 0), Vector3(v + t[1], t[2], 0), Vector3(v + t[1], hoch, 0), Vector3(v, hoch, 0), Vector3.BACK, c, c, "putz")
		u = v + t[1]
	if schraeg == 0.0:
		_farbsockel(-l + 0.02, l - 0.02, 0.0, 0.78, sockel, loecher)
	f.lage = Transform3D.IDENTITY


func _deckenfeld(x0: float, x1: float, y0: float, y1: float, h: float, balken: int, laengs := false) -> void:
	_blatt4(q(x0, h, y0), q(x1, h, y0), q(x1, h, y1), q(x0, h, y1), Vector3.DOWN, HOLZ.lerp(HONIG, 0.35), HOLZ.lerp(HONIG, 0.35))
	for i in balken:
		var u := (i + 0.5) / balken
		if laengs:
			_balken_grob(q(x0, h - 0.09, lerpf(y0, y1, u)), q(x1, h - 0.09, lerpf(y0, y1, u)), 0.17, 0.19)
		else:
			_balken_grob(q(lerpf(x0, x1, u), h - 0.09, y0), q(lerpf(x0, x1, u), h - 0.09, y1), 0.17, 0.19)


func _grosses_haus() -> void:
	f.lage = Transform3D.IDENTITY
	var gruen := Color("9fb79a")
	var rot := Color("9c4a3a")
	# Stube
	var h := 5.5 - STUBE
	_innenwand(q(348, STUBE, 102), q(384, STUBE, 102), Vector3.BACK, h, gruen, rot)
	_innenwand(q(384, STUBE, 102), q(384, STUBE, 128), Vector3.LEFT, h, gruen, rot)
	_innenwand(q(348, STUBE, 128), q(384, STUBE, 128), Vector3.FORWARD, h, gruen, rot, [[(366.0 - 366.5) * S, 8.4 * S, 2.35]])
	_innenwand(q(348, STUBE, 102), q(348, STUBE, 128), Vector3.RIGHT, h, gruen, rot, [[(115.0 - 111.25) * S, 8.5 * S, 2.2]])
	for px: float in [362.3, 370.7]:  # Laibung der Tür
		var n := Vector3.RIGHT if px < 366.0 else Vector3.LEFT
		_blatt4(q(px, STUBE, 128), q(px, STUBE, 131), q(px, 4.95, 131), q(px, 4.95, 128), n, CREME, CREME, "putz")
	_blatt4(q(362.3, 4.95, 128), q(370.7, 4.95, 128), q(370.7, 4.95, 131), q(362.3, 4.95, 131), Vector3.DOWN, CREME, CREME, "putz")
	_dielenquer(q(348, STUBE - 0.09, 102), q(384, STUBE, 128))
	_bretterboden(q(362.3, STUBE - 0.1, 128), q(370.7, STUBE + 0.004, 134))
	_deckenfeld(348, 384, 102, 128, 5.5, 4)
	# Gang mit Treppe
	for py: float in [107.0, 115.5]:
		var n := Vector3.BACK if py < 110.0 else Vector3.FORWARD
		_blatt4(q(346, STUBE, py), q(348, STUBE, py), q(348, 4.8, py), q(346, 4.8, py), n, CREME, CREME, "putz")
		_blatt4(q(300, 0, py), q(302, 0, py), q(302, 2.4, py), q(300, 2.4, py), n, CREME, CREME, "putz")
	for d: Array in [[346, 348, 4.8], [300, 302, 2.4]]:
		_blatt4(q(d[0], d[2], 107), q(d[1], d[2], 107), q(d[1], d[2], 115.5), q(d[0], d[2], 115.5), Vector3.DOWN, CREME, CREME, "putz")
	_bretterboden(q(346, STUBE - 0.1, 107), q(348, STUBE + 0.004, 115.5))
	_innenwand(q(302, 0, 106), q(346, 0, 106), Vector3.BACK, 5.0, GANG, rot, [], 1.0)
	_innenwand(q(302, 0, 116.5), q(346, 0, 116.5), Vector3.FORWARD, 5.0, GANG, rot, [], 1.0)
	_innenwand(q(346, STUBE, 106), q(346, STUBE, 116.5), Vector3.LEFT, 2.4, GANG, rot, [[0.0, 8.5 * S, 2.2]], 1.0)
	_innenwand(q(302, 0, 106), q(302, 0, 116.5), Vector3.RIGHT, 3.4, GANG, rot, [[0.0, 8.5 * S, 2.4]], 1.0)
	_dielenquer(q(334, STUBE - 0.09, 106), q(346, STUBE, 116.5))
	for i in 8:
		var y := STUBE * (7 - i) / 8.0
		if i < 7:
			_steinstufe(q(334 - 3.25 * (i + 1), 0, 106), q(334 - 3.25 * i + 0.3, y, 116.5), 2)
	_steinstufe(q(333.2, 1.9, 106), q(334.6, STUBE - 0.02, 116.5), 2)
	for d: Array in [[330, 346, 5.0, 4.6], [322, 330, 4.6, 4.0], [314, 322, 4.0, 3.4], [306, 314, 3.4, 2.9], [302, 306, 2.9, 0.0]]:  # Decke folgt der Treppe in Stufen
		_blatt4(q(d[0], d[2], 106), q(d[1], d[2], 106), q(d[1], d[2], 116.5), q(d[0], d[2], 116.5), Vector3.DOWN, HOLZ.lerp(HONIG, 0.35), HOLZ.lerp(HONIG, 0.35))
		if d[3] > 0.0:
			_blatt4(q(d[0], d[3], 106), q(d[0], d[3], 116.5), q(d[0], d[2], 116.5), q(d[0], d[2], 106), Vector3.RIGHT, GANG.darkened(0.1), GANG.darkened(0.1), "putz")
			_balken_grob(q(d[0] + 0.6, d[3] + 0.06, 106), q(d[0] + 0.6, d[3] + 0.06, 116.5), 0.2, 0.2)
	for py: float in [106.35, 116.15]:  # Handlauf und roter Streifen, beide fallen mit der Treppe
		_balken_grob(q(334, STUBE + 0.88, py), q(308, 0.88, py), 0.06, 0.07)
		var n := Vector3.BACK if py < 110.0 else Vector3.FORWARD
		var z := 106.08 if py < 110.0 else 116.42
		for t: Array in [[302, 308, 0.0, 0.0], [308, 334, 0.0, STUBE], [334, 346, STUBE, STUBE]]:
			_blatt4(q(t[0], t[2] + 0.0, z), q(t[1], t[3] + 0.0, z), q(t[1], t[3] + 0.7, z), q(t[0], t[2] + 0.7, z), n, rot, rot.lightened(0.08), "putz")
	# Halle
	_innenwand(q(262, 0, 100), q(300, 0, 100), Vector3.BACK, 3.0, CREME, ROTPUTZ)
	_innenwand(q(262, 0, 100), q(262, 0, 120), Vector3.RIGHT, 3.0, CREME, ROTPUTZ)
	_innenwand(q(300, 0, 100), q(300, 0, 120), Vector3.LEFT, 3.0, CREME, ROTPUTZ, [[(111.25 - 110.0) * S, 8.5 * S, 2.4]])
	_innenwand(q(262, 0, 120), q(300, 0, 120), Vector3.FORWARD, 3.0, CREME, ROTPUTZ, [[(281.0 - 267.75) * S, 9.5 * S, 2.4]])
	_terrassen_nur(q(262, 0, 100), q(302, 0.004, 120), 0.4, [Color("c97f5c"), Color("e6c39c"), Color("b56a4c"), Color("dba37c")])
	_terrassen_nur(q(302, 0, 106), q(311.3, 0.004, 116.5), 0.4, [Color("c97f5c"), Color("dba37c")])
	_deckenfeld(262, 300, 100, 120, 3.0, 5)
	# Ausgang
	_innenwand(q(263, 0, 120), q(263, 0, 132.4), Vector3.RIGHT, 2.45, GANG, rot)
	_innenwand(q(272.5, 0, 120), q(272.5, 0, 132.4), Vector3.LEFT, 2.45, GANG, rot)
	_blatt4(q(263, 2.44, 120), q(272.5, 2.44, 120), q(272.5, 2.44, 132.4), q(263, 2.44, 132.4), Vector3.DOWN, CREME, CREME, "putz")
	_terrassen_nur(q(263, 0, 120), q(272.5, 0.004, 126.98), 0.42, [Color("c97f5c"), Color("dba37c"), Color("b56a4c")])
	# Einrichtung an den Wänden
	_liege(q(351, STUBE, 102.1), q(363, STUBE + 0.62, 105), Color("5c7fa0"), 1.0)
	_bord(q(367, STUBE, 102.1), q(378, STUBE + 1.9, 104.4), 4, 2)
	_grobtisch(q(381.4, STUBE, 110), q(383.9, STUBE + 0.85, 121))
	_obstschale(q(382.7, STUBE + 0.85, 112.4), 0.18, TONE[1], Color("f0b43c"))
	_krug(q(382.7, STUBE + 0.85, 115.6), 0.36, TONE[0])
	_mahlzeit(q(382.7, STUBE + 0.852, 118.6), 0.4)
	_truhe(q(349, STUBE + 0.01, 125.4), q(354, STUBE + 0.6, 127.8), HONIG.lerp(GRAUHOLZ, 0.4).darkened(0.1))
	_teppich(q(366, STUBE + 0.012, 115.5), 3.0, 1.7, 0.05, Color("a5493a"))
	_grobtisch(q(262.1, 0, 103), q(264.4, 0.85, 113))
	_krug(q(263.2, 0.85, 104.6), 0.45, TONE[2])
	_krug(q(263.2, 0.85, 107), 0.34, TONE[0])
	_obstschale(q(263.2, 0.85, 110.4), 0.17, Color("5f8a8a"), Color("6a3576"))
	_liege(q(276, 0, 117.4), q(287, 0.62, 119.9), Color("a8483c"), -1.0)
	_bord(q(288, 0, 100.1), q(298, 1.9, 102.4), 4, 0)
	_teppich(q(281, 0.016, 110), 3.4, 1.7, -0.04, Color("41608a"))
	for b: Array in [[275, 0, 100, 0.0, 1.35, 1.1, 0.8, 2], [382.0, STUBE, 128, PI, 1.4, 0.0, 0.0, 0], [355, STUBE, 128, PI, 1.4, 0.95, 0.75, 1], [292, 0, 120, PI, 1.35, 0.9, 0.75, 0], [340, STUBE, 106, 0.0, 1.35, 0.8, 0.65, 1]]:
		if b[5] > 0.0:
			f.lage = Transform3D(Basis(Vector3.UP, b[3]), q(b[0], b[1], b[2]))
			_wandbild(0, b[4], b[5], b[6], b[7])
	f.lage = Transform3D.IDENTITY
	for p: Array in [[366, STUBE + 2.05, 115, 0.6, 8.0, 0.95], [281, 2.12, 110, 0.6, 7.0, 0.9], [322, 3.75, 107.2, 0.3, 6.5, 0.8]]:
		_haengelampe(q(p[0], p[1], p[2]), p[3])
		_lampe(q(p[0], p[1] - 0.15, p[2]), "ffb060", p[4], p[5] * 2.2)
	f.lage = Transform3D.IDENTITY


# --- Gewächshaus links: Zitronen und Kräuter, zwei Türen ---

func _gewaechshaus() -> void:
	var farbe := Color("d9c8ac")
	var innen := Color("f0dcb4")
	f.lage = Transform3D.IDENTITY
	_glatt("putz", q(33.7, -9, 138.7), q(61.9, 5.7, 205.3), farbe, farbe)
	_glatt("putz", q(33.7, -9, 138.7), q(85.3, -0.12, 205.3), farbe, farbe)
	_glatt("putz", q(61, 0, 204.4), q(85.3, 5.7, 205.3), farbe, innen, 0, 1)
	var d := 2.0 * S
	var ost := _lochmauer(84, 86, 138, 206, 1, 0.0, 5.8, [[146, 151, 2.4, 3.9, 0.0], [155, 160, 2.4, 3.9, 0.0], [168.5, 177, W14 - 0.2, 3.7, 0.5], [196, 201, 2.4, 3.9, 0.0]], farbe, innen)
	var hin := f.lage
	_ton = MAUER
	for l: Array in ost:
		if l[4] > 0.0:
			_steinbogen(l, W14, d, 0.28)
		else:
			_fenster(l, d, TUERKIS.lerp(GRAUHOLZ, 0.2))
			for k in 3:  # Holzgitter statt Glas
				var x: float = l[0] + (k - 1) * l[1] * 0.27
				f.balken("matt", Vector3(x, l[2], 0), Vector3(x, l[3], 0), 0.045, 0.045, GRAUHOLZ, Vector3.BACK)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, d * 0.5))
	var tor: float = ost[2][0]
	_farbsockel(-5.9, 5.9, W14, W14 + 0.8, ROTPUTZ, [[tor, 2.1]])
	_platzer(1.6, 4.3, 0.6)
	_platzer(-2.6, 3.0, 0.5)
	_bogentor(ost[2], W14, 0.0, TUERKIS.darkened(0.05))
	_ranke([Vector3(5.6, 0, 0), Vector3(5.5, 1.8, 0), Vector3(5.6, 3.6, 0), Vector3(4.6, 4.7, 0), Vector3(3.0, 4.9, 0)], 0.3, EFEU, 9.0)
	var nord := _lochmauer(33, 86, 138, 140, 2, 0.0, 5.8, [[69, 78, 0.0, 2.5, 0.5]], farbe, innen)
	hin = f.lage
	_steinbogen(nord[0], 0.0, d, 0.28)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, d * 0.5))
	_farbsockel(-4.6, 4.6, 0.0, 0.85, ROTPUTZ, [[nord[0][0], 2.2]])
	_bogentor(nord[0], 0.0, 0.0, TUERKIS.darkened(0.05))
	_ranke([Vector3(-4.2, 0, 0), Vector3(-4.1, 1.6, 0), Vector3(-4.2, 3.0, 0), Vector3(-2.6, 3.3, 0), Vector3(-0.6, 3.1, 0)], 0.28, WEISS, 9.0)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 5.8, d * 0.5 - 0.02))
	f.tri("putz", Vector3(-5.05, -0.21, 0), Vector3(5.05, -0.21, 0), Vector3(0, 2.4, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK, farbe, farbe, farbe)
	_laden(0, 0.25, 0.7, 0.8, TUERKIS)
	f.lage = Transform3D.IDENTITY
	_ton = MAUER
	_eckquader(q(86, 0, 138), Vector2(1, -1), 0.0, 5.7)
	_dachton = Color(0.66, 0.42, 0.3, 0.7)
	var fall := 2.5 / 26.5 * 2.4
	for s: Array in [[30.6, 0], [88.4, 0]]:
		_ziegelflaeche(q(59.5, 8.4, 135.6), q(59.5, 8.4, 208.4), q(s[0], 5.9 - fall, 135.6), 0.18)
	_first(q(59.5, 8.43, 208.4), q(59.5, 8.43, 135.6))
	_sparren(q(87.8, 5.8 - fall, 138), q(87.8, 5.8 - fall, 206), Vector3.RIGHT)
	# innen
	_innenwand(q(62, 0, 140), q(62, 0, 153.4), Vector3.RIGHT, 4.9, innen, ROTPUTZ, [], 1.0)
	_innenwand(q(62, W14, 153.4), q(62, W14, 204), Vector3.RIGHT, 3.5, innen, ROTPUTZ)
	_innenwand(q(62, W14, 204), q(84, W14, 204), Vector3.FORWARD, 3.5, innen, ROTPUTZ)
	_deckenfeld(62, 84, 140, 204, 4.9, 6)
	_dielenquer(q(62, W14 - 0.09, 153.4), q(84, W14, 204))
	for i in 3:
		_steinstufe(q(62, 0, 145.6 + 2.6 * i), q(84, W14 * (i + 1) / 4.0, 148.2 + 2.6 * i), 0)
	_steinstufe(q(62, 0, 153.3), q(84, W14 - 0.015, 154.6), 0)
	_bretterboden(q(84, W14 - 0.1, 168.5), q(86, W14 + 0.004, 177))
	var bunt := [ROT, WEISS, FLIEDER, EFEU]
	for t: Array in [[62.1, 64.6, 158, 176], [62.1, 64.6, 184, 202], [68, 80, 201.4, 203.9], [81.4, 83.9, 183, 195]]:
		f.lage = Transform3D.IDENTITY
		_grobtisch(q(t[0], W14, t[2]), q(t[1], W14 + 0.85, t[3]))
		var lang: bool = t[1] - t[0] > t[3] - t[2]
		for k in 4:
			var u := (k + 0.5) / 4.0
			var o := q(lerpf(t[0], t[1], u) if lang else (t[0] + t[1]) * 0.5, W14 + 0.85, (t[2] + t[3]) * 0.5 if lang else lerpf(t[2], t[3], u))
			var g := f.z(0.2, 0.3)
			f.lage = Transform3D(Basis(Vector3.UP, f.z(0, 6)), o)
			f.dreh("matt", [Vector2(g * 0.5, 0), Vector2(g * 0.72, g * 0.8), Vector2(g * 0.8, g * 0.82), Vector2(g * 0.78, g), Vector2(g * 0.62, g), Vector2(0, g * 0.85)], 11, [TONE[wuerfel(5)], TONE[wuerfel(5)].lightened(0.1), TONE[0], Color("5f4430"), Color("5f4430")])
			var f0: Array = bunt[wuerfel(4)]
			f.krone("blatt", Vector3(0, g + 0.13, 0), Vector3(0.17, 0.2, 0.17), 22, 0.17, EFEU[0], EFEU[1], 0.5, true)
			f.krone("blatt", Vector3(0, g + 0.22, 0), Vector3(0.15, 0.13, 0.15), 10, 0.14, f0[0], f0[1], 0.5, true)
	f.lage = Transform3D.IDENTITY
	for py: float in [160.0, 172.0, 196.0]:  # hängende Kräuter über Kopfhöhe
		for px: float in [66.0, 73.0, 80.0]:
			var m := q(px, 4.45, py + f.z(-2, 2))
			f.rohr("matt", [m + Vector3(0, 0.36, 0), m], [0.008, 0.02], 5, SEIL, SEIL)
			f.krone("blatt", m - Vector3(0, 0.14, 0), Vector3(0.12, 0.2, 0.12), 18, 0.14, EFEU[0], [EFEU[1], FLIEDER[1], Color("c9a24a")][wuerfel(3)], 0.9, true)
	_haengelampe(q(73, W14 + 2.2, 182), 1.2)
	_lampe(q(73, W14 + 2.05, 182), "ffc27a", 7.0, 0.85)
	f.lage = Transform3D.IDENTITY


## Wie im Hafen, nur sind die Schriftrollen an den Enden geschlossen
func _bord(a: Vector3, b: Vector3, reihen: int, art: int) -> void:
	var quer := b.x - a.x < b.z - a.z
	for u: float in [0.0, 0.5, 1.0]:
		for v: float in [0.08, 0.92]:
			var o := Vector3(lerpf(a.x + 0.05, b.x - 0.05, v if quer else u), a.y, lerpf(a.z + 0.05, b.z - 0.05, u if quer else v))
			_balken_grob(o, Vector3(o.x, b.y, o.z), 0.08, 0.08, 0.0, Vector3.RIGHT)
	for r in reihen:
		var y := lerpf(a.y + 0.14, b.y - 0.45, float(r) / maxi(1, reihen - 1))
		_bohlen(Vector3(a.x, y - 0.05, a.z), Vector3(b.x, y, b.z), 2 if quer else 0, 0.22, GRAUHOLZ)
		var lang := (b.z - a.z) if quer else (b.x - a.x)
		var x := 0.2
		while x < lang - 0.15:
			var o := Vector3((a.x + b.x) * 0.5, y, a.z + x) if quer else Vector3(a.x + x, y, (a.z + b.z) * 0.5)
			match (wuerfel(3) + art) % 4:
				0, 1:
					_krug(o, f.z(0.32, 0.44), [Color("c8673a"), Color("d98a55"), Color("a9583a"), Color("cdb894")][wuerfel(4)])
				2:  # Schriftrollen
					for k in 3:
						var d := Vector3(0.16, 0, 0) if quer else Vector3(0, 0, 0.14)
						var s := Vector3(0, 0.05 + 0.075 * (k / 2), (k % 2) * 0.1 - 0.05 + 0.05 * (k / 2))
						if not quer:
							s = Vector3(s.z, s.y, 0)
						f.rohr("matt", [o + s - d * 1.03, o + s - d, o + s + d, o + s + d * 1.03], [0.004, 0.045, 0.045, 0.004], 8, Color("ead9b4"), Color("f3e6c8"))
				3:
					_sack(o, 0.15)
			x += f.z(0.3, 0.42)


# --- Sparen: weglassen, was vom Spielfeld aus niemand sehen kann ---

const SICHT_VON := Vector3(-41.4, 0.35, -12.8)  # in diesem Raum ist jedes Auge, auch beim Schwingen am Haken
const SICHT_BIS := Vector3(41.4, 16.0, 14.2)


static func _fern_von(p: Vector3) -> float:
	return p.distance_to(p.clamp(SICHT_VON, SICHT_BIS))


## Bruchpflaster mit engeren Fugen: keine Platte fehlt, kleine Bruchstücke bleiben liegen, keine tiefen Kerben
class Engpflaster extends "res://grafik/bruchpflaster.gd":
	func _init(form: Form) -> void:
		super(form)
		luecken = 0.0

	func _stueck(q: PackedVector2Array, hoch: float, ton: Color, klein := 0.03) -> void:
		var m := mitte(q)
		var weit := PackedVector2Array()
		for p in q:
			weit.append(p + (p - m).normalized() * 0.005)
		super._stueck(weit, hoch, ton, minf(klein, 0.008))


## Wie Form, nur bekommen kleine Körper weit draußen keine Fasen: Die wären dort schmaler als ein Bildpunkt.
class Weitform extends Form:
	## Mauersteine sitzen hier dichter: weniger schief und schmalere Kanten, damit die Fugen eng bleiben
	func quader(id: String, a: Vector3, b: Vector3, farbe: Color, oben: Color, schief := 0.02, fase := 0.028) -> void:
		var eng := schief > 0.01  # flache Ziegel im Putz sind schon eng
		super.quader(id, a, b, farbe, oben, schief * 0.4 if eng else schief, fase * 0.65 if eng else fase)

	## Wie im Grundbau, nur sind die Ecken flacher abgeschlagen. Sonst klaffen zwischen vier Steinen Löcher
	func stein(id: String, a: Vector3, b: Vector3, farbe: Color, oben: Color, schief := 0.06, schnitte := 4, fase := 0.03) -> void:
		var m := (a + b) * 0.5
		var h := (b - a) * 0.5
		var kl := minf(h.x, minf(h.y, h.z))
		if kl < 0.06:
			super.stein(id, a, b, farbe, oben, schief, schnitte, fase)
			return
		var fl := _quader(a, b)
		for ax in 3:
			for s: float in [-1.0, 1.0]:
				if ax == 1 and s < 0.0:
					continue
				var n := Vector3(z(-schief, schief), z(-schief, schief), z(-schief, schief)) * 0.5
				n[ax] = s
				n = n.normalized()
				var e := Vector3(signf(n.x) * h.x, signf(n.y) * h.y, signf(n.z) * h.z)
				fl = _schnitt(fl, n, n.dot(m + e) - (absf(n.x) * h.x + absf(n.y) * h.y + absf(n.z) * h.z - h[ax]) * 0.9)
		for i in schnitte:
			var e := Vector3(1 if wuerfel.randf() > 0.5 else -1, 1 if wuerfel.randf() > 0.3 else -1, 1 if wuerfel.randf() > 0.5 else -1)
			var n := Vector3(e.x * z(0.1, 1.0), e.y * z(0.2, 1.0), e.z * z(0.1, 1.0))
			if wuerfel.randf() > 0.5:
				n[wuerfel.randi() % 3] *= 0.12
			n = n.normalized()
			fl = _schnitt(fl, n, n.dot(m + e * h) - minf(kl * z(0.12, 0.5) * 0.45, 0.035))
		koerper(id, fl, minf(fase * 0.65, kl * 0.3), farbe, oben)

	func koerper(id: String, fl: Array, fase: float, farbe: Color, oben: Color, streu := 0.05) -> void:
		var mitte := Vector3.ZERO
		for q: PackedVector3Array in fl:
			if q.size() > 0:
				mitte += q[0] / fl.size()
		var o := lage * mitte
		if fase >= 0.003 * o.distance_to(o.clamp(SICHT_VON, SICHT_BIS)):
			super.koerper(id, fl, fase, farbe, oben, streu)
			return
		for q: PackedVector3Array in fl:
			var n := Vector3.ZERO
			for i in range(1, q.size() - 1):
				n += (q[i] - q[0]).cross(q[i + 1] - q[0])
			if n.length() < 0.0000001:
				continue
			n = n.normalized()
			if n.dot(q[0] - mitte) < 0.0:
				n = -n
			var c := farbe.lerp(oben, smoothstep(0.35, 0.9, (lage.basis * n).normalized().y))
			c = c.lightened(z(0, streu)) if wuerfel.randf() > 0.5 else c.darkened(z(0, streu))
			platt(id, q, n, c)

	## Kronen weit draußen: weniger, dafür größere Blätter. Der Zufall danach bleibt derselbe
	func krone(id: String, m: Vector3, r: Vector3, anzahl: int, blatt: float, tief: Color, hell: Color, haengen := 0.75, grob := false) -> void:
		var o := lage * m
		var weit := o.distance_to(o.clamp(SICHT_VON, SICHT_BIS))
		if weit < 40.0 or anzahl < 12:
			super.krone(id, m, r, anzahl, blatt, tief, hell, haengen, grob)
			return
		var stand := wuerfel.state
		var teil := 0.62 if weit < 55.0 else 0.42
		super.krone(id, m, r, maxi(8, roundi(anzahl * teil)), blatt / sqrt(teil), tief, hell, haengen, true)
		wuerfel.state = stand
		for i in anzahl / 2 * 6 + anzahl * 7:
			wuerfel.randf()

	func _seiten(o: Vector3, seiten: int) -> int:
		var weit := o.distance_to(o.clamp(SICHT_VON, SICHT_BIS))
		return seiten if weit < 8.0 or seiten < 6 else maxi(5, roundi(seiten * (0.7 if weit < 20.0 else 0.5)))

	func dreh(id: String, profil: Array, seiten: int, farben: Array) -> void:
		super.dreh(id, profil, _seiten(lage.origin, seiten), farben)

	func rohr(id: String, punkte: Array, radien: Array, seiten: int, unten: Color, oben: Color) -> void:
		super.rohr(id, punkte, radien, _seiten(lage * (punkte[0] as Vector3), seiten), unten, oben)


## Lässt Dreiecke weg, die vom ganzen Spielfeld aus nur von hinten zu sehen wären, und in der Ferne jedes zweite Blatt.
## Die übrigen Blätter werden dort breiter, der Umriss bleibt. Was Schatten ins Spielfeld wirft, bleibt stehen.
func _weglassen(w: Form, schatten: bool) -> void:
	var sonne := Basis.from_euler(Vector3(deg_to_rad(_stimmung()["hoch"]), deg_to_rad(_stimmung()["seite"]), 0)).z
	var teile := []
	for id: String in w._p:
		for ab in range(0, w._p[id].size(), 24000):
			teile.append([id, ab, mini(ab + 24000, w._p[id].size())])
	var dicht := {}  # Feld -> massive Kästen, etwas geschrumpft: Was ganz darin steckt, sieht niemand
	for i in karte.fest:
		if karte.arten[i] in ["haus", "wand", "pfeiler", "grund", "bound"]:
			var k := AABB(karte.von[i], karte.bis[i] - karte.von[i]).grow(-0.3)
			if k.size.x <= 0.0 or k.size.y <= 0.0 or k.size.z <= 0.0:
				continue
			for x in range(floori(k.position.x / 4.0), floori(k.end.x / 4.0) + 1):
				for z in range(floori(k.position.z / 4.0), floori(k.end.z / 4.0) + 1):
					dicht.get_or_add(Vector2i(x, z), []).append(k)
	var neu := []
	neu.resize(teile.size())
	var eins := func(nr: int) -> void:
		var id: String = teile[nr][0]
		var p: PackedVector3Array = w._p[id]
		var n: PackedVector3Array = w._n[id]
		var c: PackedColorArray = w._c[id]
		var br: PackedVector3Array = w._breiter.get(id, PackedVector3Array())
		var laub := id.begins_with("blatt")
		var fein := id == "blattfein"
		var p2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		var c2 := PackedColorArray()
		var b2 := PackedVector3Array()
		for i in range(teile[nr][1], teile[nr][2], 3):
			var a := p[i]
			if laub:
				var weit := _fern_von(a) > 9.0
				if weit and fein:
					continue
				for e in 3:
					p2.append(p[i + e] + (br[i + e] if weit and br else Vector3.ZERO))
					n2.append(n[i + e])
					c2.append(c[i + e])
					if br:
						b2.append(Vector3.ZERO if weit else br[i + e])
				continue
			var g := (p[i + 2] - a).cross(p[i + 1] - a)
			var vorn := Vector3(SICHT_BIS.x if g.x > 0.0 else SICHT_VON.x, SICHT_BIS.y if g.y > 0.0 else SICHT_VON.y, SICHT_BIS.z if g.z > 0.0 else SICHT_VON.z)
			if g.dot(vorn - a) <= 0.0 and not (schatten and g.dot(sonne) > 0.0 and _fern_von(a) < 14.0):
				continue
			if schatten and dicht.get(Vector2i(floori(a.x / 4.0), floori(a.z / 4.0)), []).any(func(k: AABB) -> bool: return k.has_point(a) and k.has_point(p[i + 1]) and k.has_point(p[i + 2])):
				continue
			p2.append_array([a, p[i + 1], p[i + 2]])
			n2.append_array([n[i], n[i + 1], n[i + 2]])
			c2.append_array([c[i], c[i + 1], c[i + 2]])
		neu[nr] = [p2, n2, c2, b2]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(eins, teile.size(), -1, true))
	for id: String in w._p:
		w._p[id] = PackedVector3Array()
		w._n[id] = PackedVector3Array()
		w._c[id] = PackedColorArray()
		if w._breiter.has(id):
			w._breiter[id] = PackedVector3Array()
	for k in teile.size():
		var id: String = teile[k][0]
		w._p[id].append_array(neu[k][0])
		w._n[id].append_array(neu[k][1])
		w._c[id].append_array(neu[k][2])
		if w._breiter.has(id):
			w._breiter[id].append_array(neu[k][3])
	for id: String in w._p.keys():
		if w._p[id].is_empty():
			for l: Dictionary in [w._p, w._n, w._c, w._breiter]:
				l.erase(id)
