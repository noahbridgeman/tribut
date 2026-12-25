extends Neubild
## Toskana: zwei Landhäuser an einem runden Hof, rundherum Gärten hinter Mauern, dahinter Dorf, Hügel und Meer.
## Dächer bleiben flach, weil man mit dem Haken darauf stehen kann.

const LADEN := [Color("4fa08c"), Color("4d86a8")]
const HAUS := [Color("f4ecdc"), Color("f0c890")]
const MITTE := [Vector3(-15.2, 0, -4.9), Vector3(16.7, 0, 0.3)]

var _platten: Array[Vector3] = []  # liegende Steine: Ort, in y der Halbmesser


## Haus A links, Haus B rechts
func _seite(m: Vector3) -> int:
	return 0 if m.x < 0.0 else 1


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = _b.lage
	var m := (a + b) * 0.5
	var s := _seite(m)
	var e := 0.001 + (i % 7) * 0.0012  # nie zwei Flächen genau aufeinander
	match art:
		"mauer":
			_gartenmauer(a, b - Vector3(0, (i * 3 % 11) * 0.003, 0))
		"haus":
			_wand(a, b, m, s)
		"boden":
			_decke(a, b)
			_bohlen(a + Vector3.ONE * e, b - Vector3.ONE * e, 0, 0.42, Color("c48a58"), true)
			for k in int((b.x - a.x) / 1.5):  # flache Balken unter der Decke
				var x := a.x + 0.7 + k * 1.5
				_glatt("matt", Vector3(x - 0.07, a.y - 0.05, a.z + 0.02), Vector3(x + 0.07, a.y + 0.02, b.z - 0.02), HOLZ.darkened(0.2), HOLZ.darkened(0.2))
			if b.z - a.z > 1.0:
				_fliesen(Vector3(a.x, 0, a.z), Vector3(b.x, 0.012 + (i % 3) * 0.004, b.z))
		"balkon":
			if a.y < 2.8:
				_decke(a, b)
				_bohlen(a + Vector3.ONE * e, b - Vector3.ONE * e, 0, 0.35, Color("b57c4c"), true)
			else:  # Brüstung: dichte Bretter mit Handlauf
				var l := 0 if b.x - a.x > b.z - a.z else 2
				_bohlen(a + Vector3(e, 0, e), b - Vector3(e, 0.08, e), 1, 0.3, HOLZ.lightened(0.08))
				_block(Vector3(a.x - (0.0 if l == 0 else 0.03), b.y - 0.09, a.z - (0.03 if l == 0 else 0.0)), Vector3(b.x + (0.0 if l == 0 else 0.03), b.y, b.z + (0.03 if l == 0 else 0.0)), HOLZ.darkened(0.12), HOLZ, 0.02)
		"aussentreppe":
			_block(a + Vector3.ONE * e, b - Vector3.ONE * e * 0.5, STEIN.lerp(SAND, 0.5), STEIN_OBEN, 0.03)
		"dachplatte":
			_decke(a, b)
			_dachplatte(a, b)
		"hecke":
			_hecke(a, b)
		"schuppen":
			_schuppen(a, b)
		"crate":
			_holzkiste(a, b)
		"planwagen":
			_block(Vector3(a.x + 0.03, 0.12, a.z + 0.07), Vector3(b.x - 0.03, 0.62, b.z - 0.07), HOLZ.darkened(0.3), HOLZ.darkened(0.1), 0.04)
			_bohlen(Vector3(a.x, 0.6, a.z + 0.02), Vector3(b.x, 1.0, a.z + 0.08), 0, 0.2, HOLZ)
			_bohlen(Vector3(a.x, 0.6, b.z - 0.08), Vector3(b.x, 1.0, b.z - 0.02), 0, 0.2, HOLZ)
			_verdeck(Vector3(a.x + 0.05, 0.98, a.z + 0.04), Vector3(b.x - 0.05, b.y, b.z - 0.04))
			_raeder(a, b, 0.58)
		"bett":
			_block(a + Vector3(0.02, 0.06, 0.06), Vector3(b.x - 0.02, b.y - 0.07, b.z - 0.06), HOLZ.darkened(0.3), HOLZ, 0.03)
			_bohlen(Vector3(a.x, b.y - 0.08, a.z + 0.02), Vector3(b.x, b.y, b.z - 0.02), 0, 0.33, Color("a87748"))
			_raeder(a, b, 0.2)
		"plane":
			if b.y - a.y < 0.5:
				_decke(a, b)
			_glatt("matt", a + Vector3.ONE * e, b - Vector3.ONE * e, TUCH.darkened(0.12), TUCH, 0.4, 2.9)
			var lang := 0 if b.x - a.x > b.z - a.z else 2
			for k in 5 if lang == 0 else 0:  # Bügel, die sich im Tuch abzeichnen
				var x := lerpf(a.x + 0.15, b.x - 0.15, k / 4.0)
				_glatt("matt", Vector3(x - 0.05, a.y, a.z - 0.02), Vector3(x + 0.05, b.y - e - 0.002, b.z + 0.02), HOLZ, HOLZ.lightened(0.1), 0.4, 2.9)
		"wagen":
			_heuwagen(a, b)


func _raeder(a: Vector3, b: Vector3, r: float) -> void:
	for k in 4 if b.x - a.x > 5.0 else 2:
		var n := 3.0 if b.x - a.x > 5.0 else 1.0
		var x := lerpf(a.x + r + 0.25, b.x - r - 0.25, k / n)
		_rolle(Vector3(x, r + 0.005, a.z + 0.015), r, 0.09)
		_rolle(Vector3(x, r + 0.005, b.z - 0.015), r, 0.09)


## Karre voll Heu: füllt den Kasten
func _heuwagen(a: Vector3, b: Vector3) -> void:
	var g := b - a
	var y := minf(0.75, g.y * 0.45)
	var r := y * 0.6
	_bohlen(Vector3(a.x + 0.02, 0.15, a.z + 0.07), Vector3(b.x - 0.02, y, b.z - 0.07), 0, 0.3, HOLZ)
	var heu := Color("e3b950")
	f.stein("matt", Vector3(a.x + 0.03, y - 0.03, a.z + 0.03), Vector3(b.x - 0.03, b.y, b.z - 0.03), heu.darkened(0.12), heu.lightened(0.15), 0.02, 6, 0.09)
	for k in 2:  # Seile
		var x := lerpf(a.x, b.x, 0.3 + 0.4 * k)
		_glatt("matt", Vector3(x - 0.035, y, a.z + 0.012), Vector3(x + 0.035, b.y + 0.008, b.z - 0.012), Color("8d6a45"), Color("a98457"))
	_raeder(a, b, r)


func _holzkiste(a: Vector3, b: Vector3) -> void:
	var c := Color("b07a4a")
	_glatt("matt", a + Vector3.ONE * 0.04, b - Vector3.ONE * 0.04, c.darkened(0.25), c.darkened(0.1), a.y, b.y)
	for ax: int in [0, 2]:
		for s in 2:
			var p := a
			var q := b
			p[ax] = a[ax] if s == 0 else b[ax] - 0.05
			q[ax] = a[ax] + 0.05 if s == 0 else b[ax]
			p[2 - ax] += 0.06
			q[2 - ax] -= 0.06
			_bohlen(p + Vector3(0, 0.02, 0), q - Vector3(0, 0.05, 0), 2 - ax, 0.33, c)
	_bohlen(Vector3(a.x, b.y - 0.05, a.z), b, 0, 0.36, c.lightened(0.05))
	for x: float in [a.x, b.x - 0.13]:
		for z: float in [a.z, b.z - 0.13]:
			_block(Vector3(x - 0.012, a.y, z - 0.012), Vector3(x + 0.142, b.y - 0.052, z + 0.142), HOLZ.darkened(0.15), HOLZ, 0.02)


func _schuppen(a: Vector3, b: Vector3) -> void:
	var c := Color("b98254")
	_glatt("matt", a + Vector3(0.05, 0, 0.05), b - Vector3(0.05, 0.12, 0.05), c.darkened(0.4), c.darkened(0.3), a.y, b.y)
	for q: Array in [[a, Vector3(b.x, b.y - 0.12, a.z + 0.06)], [Vector3(a.x, a.y, b.z - 0.06), b - Vector3(0, 0.12, 0)]]:
		_bohlen(q[0], q[1], 1, 0.32, c)
	for q: Array in [[Vector3(a.x, a.y, a.z + 0.065), Vector3(a.x + 0.06, b.y - 0.12, b.z - 0.065)], [Vector3(b.x - 0.06, a.y, a.z + 0.065), b - Vector3(0, 0.12, 0.065)]]:
		_bohlen(q[0], q[1], 1, 0.32, c.darkened(0.05))
	_ziegeldecke(Vector3(a.x - 0.07, b.y - 0.13, a.z - 0.07), Vector3(b.x + 0.07, b.y, b.z + 0.07), 0.8)


## Große Tonplatten in einer Lage
func _ziegeldecke(a: Vector3, b: Vector3, gross: float) -> void:
	var nx := maxi(1, roundi((b.x - a.x) / gross / 1.4))
	var nz := maxi(1, roundi((b.z - a.z) / gross))
	for i in nz:
		for k in nx:
			var v := 0.0 if nx < 2 else (0.25 if i % 2 else -0.15)
			var x0 := a.x if k == 0 else lerpf(a.x, b.x, (k + v) / nx)
			var x1 := b.x if k == nx - 1 else lerpf(a.x, b.x, (k + 1 + v) / nx)
			var c := ZIEGEL.lerp(ZIEGEL_TIEF, f.z(0, 0.22)) if f.wuerfel.randf() > 0.3 else ZIEGEL.lightened(f.z(0.03, 0.1))
			_block(Vector3(x0 + 0.004, a.y, lerpf(a.z, b.z, float(i) / nz) + 0.004), Vector3(x1 - 0.004, b.y - f.z(0, 0.012), lerpf(a.z, b.z, float(i + 1) / nz) - 0.004), c, c.lightened(0.08), 0.03, 0.0)


func _dachplatte(a: Vector3, b: Vector3) -> void:
	var dick := b.y - a.y
	var y := b.y - 0.06 if dick > 0.1 else b.y - 0.045
	_glatt("putz", a + Vector3(0.02, 0.002, 0.02), Vector3(b.x - 0.02, y, b.z - 0.02), PUTZ_UNTEN, PUTZ_UNTEN)
	_ziegeldecke(Vector3(a.x + 0.1, y - 0.02, a.z + 0.1), Vector3(b.x - 0.1, b.y, b.z - 0.1), 1.0)
	# Traufe rundum: schräge Tonplatten, die den Rand der Decke verkleiden
	var alt := f.lage
	var m := (a + b) * 0.5
	for w in 4:
		var l := ((b.x - a.x) if w % 2 == 0 else (b.z - a.z)) * 0.5
		var t := ((b.z - a.z) if w % 2 == 0 else (b.x - a.x)) * 0.5
		f.lage = alt * Transform3D(Basis(Vector3.UP, PI * 0.5 * w), Vector3(m.x, 0, m.z))
		var n := maxi(2, roundi(l * 2.0 / 1.05))
		var tief := maxf(dick, 0.16)
		for k in n:
			var x0 := lerpf(-l - 0.1, l + 0.1, float(k) / n) + 0.004
			var x1 := lerpf(-l - 0.1, l + 0.1, float(k + 1) / n) - 0.004
			var c := ZIEGEL.lerp(ZIEGEL_TIEF, f.z(0, 0.25))
			var u := b.y - tief - f.z(0.0, 0.025)
			var p := [Vector2(t - 0.12, b.y - 0.07), Vector2(t - 0.12, b.y + 0.015), Vector2(t + 0.13, u + 0.07), Vector2(t + 0.13, u)]
			var fl := [PackedVector3Array(), PackedVector3Array()]
			for q: Vector2 in p:
				fl[0].append(Vector3(x0, q.y, q.x))
				fl[1].append(Vector3(x1, q.y, q.x))
			for j in 4:
				fl.append(PackedVector3Array([fl[0][j], fl[0][(j + 1) % 4], fl[1][(j + 1) % 4], fl[1][j]]))
			f.koerper("matt", fl, 0.025, c, c.lightened(0.06), 0.0)
	f.lage = alt


## Fliesen auf dem Boden der Häuser, flach wie Papier
func _fliesen(a: Vector3, b: Vector3) -> void:
	var nx := maxi(1, roundi((b.x - a.x) / 0.9))
	var nz := maxi(1, roundi((b.z - a.z) / 0.9))
	for i in nx:
		for k in nz:
			var c := Color("c98a60").lerp(Color("e0b184"), f.z(0, 0.6) + 0.35 * ((i + k) % 2))
			var p := func(u: int, v: int) -> Vector3: return Vector3(lerpf(a.x, b.x, float(u) / nx), b.y, lerpf(a.z, b.z, float(v) / nz))
			f.platt("matt", PackedVector3Array([p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), p.call(i, k + 1)]), Vector3.UP, c)


## Hauswand. Brüstungen bekommen ein Fensterbrett und Läden, Stürze einen Balken.
func _wand(a: Vector3, b: Vector3, m: Vector3, s: int) -> void:
	var g := b - a
	var oben := a.y > 2.8
	var y0 := 2.9 if oben else 0.0
	var ton: Color = HAUS[s]
	var garage := b.y < 2.65
	if garage:
		ton = ton.lerp(Color("efb8a0"), 0.35)
	var lang := 0 if g.x > g.z else 2
	var quer := 2 - lang
	_glatt("putz", a, b, ton.lerp(PUTZ_UNTEN, 0.5 if not oben else 0.15), ton, y0, y0 + 2.6)
	var mitte := (a + b) * 0.5
	var welt := f.lage.basis * (Vector3.RIGHT if quer == 0 else Vector3.BACK)
	var aussen := 1.0 if welt.dot(f.lage * mitte - Vector3(MITTE[s].x, mitte.y, MITTE[s].z)) > 0.0 else -1.0
	if g.y > 0.85 and g.y < 0.95 and b.y - y0 < 1.0 and g[quer] > 0.2:  # Fensterbrett und Läden
		var p := a
		var q := b
		p[quer] -= 0.05
		q[quer] += 0.05
		p.y = b.y - 0.07
		q.y = b.y + 0.004
		_block(p, q, HOLZ, HOLZ.lightened(0.12), 0.02)
		var unten := b.y + 0.02
		var hoch := (2.2 if not oben else 5.0) - unten
		for k: float in [-1.0, 1.0]:
			var x: float = mitte[lang] + k * (g[lang] * 0.5 + 0.31)
			p[lang] = x - 0.27
			q[lang] = x + 0.27
			p[quer] = (b[quer] if aussen > 0.0 else a[quer] - 0.05) - 0.002 * aussen
			q[quer] = p[quer] + 0.05
			p.y = unten
			q.y = unten + hoch
			_bohlen(p, q, 1, 0.18, LADEN[s])
	elif g.y < 0.55 and g[quer] > 0.2:  # Sturz über Türen und Fenstern
		var p := a
		var q := b
		p[quer] -= 0.035
		q[quer] += 0.035
		q.y = a.y + 0.15
		p.y = a.y - 0.004
		p[lang] -= 0.02
		q[lang] += 0.02
		_block(p, q, HOLZ.darkened(0.1), HOLZ, 0.02)
	elif not oben and g.y > 2.0:  # grobe Sockelsteine außen
		var x := a[lang]
		while x < b[lang] - 0.05:
			var l := minf(f.z(0.45, 0.85), b[lang] - x)
			if b[lang] - x - l < 0.25:
				l = b[lang] - x
			var p := a
			var q := b
			p[lang] = x + 0.004
			q[lang] = x + l - 0.004
			p[quer] = b[quer] - 0.05 if aussen > 0.0 else a[quer] - 0.045
			q[quer] = p[quer] + 0.095
			p.y = -0.05
			q.y = f.z(0.24, 0.42)
			_block(p, q, STEIN.lerp(SAND, 0.4), STEIN_OBEN, 0.025)
			x += l


func _umgebung() -> void:
	f.lage = Transform3D.IDENTITY
	# Rebstock mit Blüten an Hauswänden und Mauern: [Ort, Drehung, Höhe, Breite]
	for q: Array in _wandstellen():
		_ranke(q[0], q[1], q[2], q[3])
	# Hofpflaster: flache Steine im Rund und als Wege zu den Türen
	var orte := []
	for r in 5:
		var n := 6 + r * 7
		for k in n:
			var w := TAU * (k + 0.5 * (r % 2)) / n
			orte.append(Vector3(0.6 + cos(w) * (0.9 + r * 1.45), 0, 0.2 + sin(w) * (0.9 + r * 1.45)))
	for o: Vector3 in orte:
		if _frei(o, 0.5):
			_platte_flach(o + Vector3(f.z(-0.12, 0.12), 0, f.z(-0.12, 0.12)), f.z(0.5, 0.64))
	for w: Array in [[Vector3(7.5, 0, 0.5), Vector3(10.0, 0, 0.6)], [Vector3(-6.4, 0, -1.2), Vector3(-9.6, 0, -1.6)], [Vector3(25.5, 0, 3.5), Vector3(30, 0, -3)], [Vector3(-23.5, 0, -7.5), Vector3(-29.5, 0, -3.2)], [Vector3(0.4, 0, 7.5), Vector3(0, 0, 13)], [Vector3(-1, 0, -7.4), Vector3(-1.5, 0, -11)]]:
		var n := int(w[0].distance_to(w[1]) / 1.0)
		for k in n + 1:
			var o: Vector3 = w[0].lerp(w[1], float(k) / n) + Vector3(f.z(-0.2, 0.2), 0, f.z(-0.2, 0.2))
			if _frei(o, 0.4):
				_platte_flach(o, f.z(0.34, 0.48))
	# Gras nur am Fuß der Mauern, wo es niemandem im Weg steht
	for i in karte.fest:
		if karte.arten[i] != "mauer":
			continue
		var t := _ort((karte.kern_von[i] + karte.kern_bis[i]) * 0.5, karte.winkel[i])
		var l := (karte.kern_bis[i].x - karte.kern_von[i].x) * 0.5
		var innen := -1.0 if t.basis.z.dot(Vector3(t.origin.x, 0, t.origin.z)) > 0.0 else 1.0
		for k in int(l * 1.1):
			var o := t * Vector3(f.z(-l, l), 0, innen * f.z(0.24, 0.42))
			f.grasbueschel("blatt", Vector3(o.x, 0, o.z), 11, f.z(0.22, 0.42), 0.18, Color("7f9238"), Color("d8d058"))
			if k % 3 == 0:
				var c: Color = [Color("e8452f"), Color("fff4da"), Color("f2a53a")][wuerfel(3)]
				for j in 3:
					var p := Vector3(o.x + f.z(-0.25, 0.25), f.z(0.2, 0.34), o.z + f.z(-0.1, 0.1))
					for v in 4:
						f.blatt_an("blatt", p, Vector3(cos(TAU * v / 4.0), 0.3, sin(TAU * v / 4.0)).normalized(), Vector3.UP, 0.075, 0.09, c.darkened(0.15), c, true)
	# Bäume hinter den Mauern, nah genug für Schatten im Garten
	for q: Array in [[-24, -17.5, 6.5], [-17.5, -17.6, 7.5], [-37.5, 6.0, 7.0], [-22.5, 11.5, 6.0], [-15.5, 12.4, 7.2], [17, 12.6, 7.4], [24.5, 9.8, 6.2], [37.5, -9.8, 7.0], [15.5, -18.4, 6.8], [36, 6.5, 6.4]]:
		if _draussen(q[0], q[1]):
			_baum_spitz(f, Vector3(q[0], hoehe(q[0], q[1]), q[1]), q[2])
	for q: Array in [[-10.2, -15.6, 0.95], [-29, 11.5, 1.05], [10.8, 13.2, 1.0], [31.5, 9.2, 0.9], [4.6, -18.6, 1.05], [-39.6, -11.5, 1.0], [27.5, -19.5, 1.0]]:
		if _draussen(q[0], q[1]):
			_baum_rund(f, Vector3(q[0], hoehe(q[0], q[1]), q[1]), q[2])
	_dorf()


## Innen liegende Stellen für Ranken: an den Rückwänden der Häuser und an langen Mauern
func _wandstellen() -> Array:
	var r := []
	for i in karte.fest:
		var g := karte.kern_bis[i] - karte.kern_von[i]
		var m := (karte.kern_von[i] + karte.kern_bis[i]) * 0.5
		var t := _ort(m, karte.winkel[i])
		var mauer := karte.arten[i] == "mauer" and g.x > 9.0 and i % 4 == 0
		var haus := karte.arten[i] == "haus" and g.y > 2.5 and maxf(g.x, g.z) > 4.5
		if not mauer and not haus:
			continue
		var lang := 0 if g.x > g.z else 2
		var n := t.basis.z if lang == 0 else t.basis.x
		var ziel := Vector3.ZERO if mauer else Vector3(MITTE[_seite(m)].x, 0, MITTE[_seite(m)].z)
		var weg := n.dot(Vector3(m.x, 0, m.z) - ziel)
		if (weg > 0.0) == mauer:
			n = -n
		var d := t.basis.x if lang == 0 else t.basis.z
		var o := Vector3(m.x, 0, m.z) + d * g[lang] * (0.22 if i % 3 else -0.25) + n * (minf(g.x, g.z) * 0.5 + 0.02)
		if karte.kern_von[i].y > 1.0:
			continue
		r.append([o, atan2(n.x, n.z), 2.3 if mauer else 2.5, 0.8])
	return r


## Blühende Ranke flach an der Wand. +z zeigt von der Wand weg
func _ranke(o: Vector3, dreh: float, hoch: float, breit: float) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, dreh), o)
	var weiss := f.wuerfel.randf() < 0.25
	f.rohr("matt", [Vector3(0.05, 0, 0.05), Vector3(-0.06, 0.7, 0.04), Vector3(0.08, 1.4, 0.03)], [0.06, 0.045, 0.03], 5, HOLZ, HOLZ)
	for i in 13:
		var y := 0.35 + (hoch - 0.35) * i / 12.0
		var b := breit * sin(PI * clampf(float(i) / 13.0 * 0.8 + 0.2, 0, 1)) * 0.6
		var m := Vector3(f.z(-b, b), y, 0.03)
		var gruen := i % 3 == 0
		var tief := Color("3c7a34") if gruen else (Color("d9c6b0") if weiss else Color("b01f52"))
		var hell := Color("8cc43c") if gruen else (Color("fff6e6") if weiss else Color("ff5f8a").lerp(Color("f23f8f"), f.z(0, 1)))
		for k in 13:
			var w := k * 2.4 + f.z(-0.3, 0.3)
			var r := sqrt((k + 0.5) / 13.0) * f.z(0.3, 0.38)
			var c := tief.lerp(hell, clampf(0.45 + sin(w) * 0.35 + f.z(-0.15, 0.25), 0, 1))
			f.blatt_an("blatt", m + Vector3(cos(w) * r, sin(w) * r * 0.75, f.z(0.0, 0.05)), Vector3(cos(w) * 0.5, -0.8, 0.3).normalized(), Vector3(cos(w) * 0.3, 0.35, 1).normalized(), 0.21, 0.16, c.darkened(0.12), c, true)
	f.lage = Transform3D.IDENTITY


func _platte_flach(o: Vector3, g: float) -> void:
	for q in _platten:
		g = minf(g, (Vector2(o.x - q.x, o.z - q.z).length() - q.y * 1.05) / 1.05 - 0.05)
	if g < 0.25:
		return
	_platten.append(Vector3(o.x, g, o.z))
	var p := PackedVector3Array()
	var n := 5 + wuerfel(3)
	var w0 := f.z(0, TAU)
	var y := f.z(0.012, 0.022)
	for k in n:
		var w := w0 + TAU * (k + f.z(-0.2, 0.2)) / n
		p.append(o + Vector3(cos(w), 0, sin(w)) * g * f.z(0.85, 1.05) + Vector3.UP * y)
	var c := STEIN.lerp(STEIN_OBEN, f.z(0.45, 0.85)).lerp(SAND, 0.15)
	f.platt("matt", p, Vector3.UP, c)
	for k in n:  # dunkler Rand, der im Boden verschwindet
		var a := p[k]
		var b := p[(k + 1) % n]
		var v := (a + b) * 0.5 - o
		v.y = 0.0
		var aus := v.normalized()
		f.platt("matt", PackedVector3Array([a, b, b + aus * 0.03 - Vector3.UP * (y + 0.01), a + aus * 0.03 - Vector3.UP * (y + 0.01)]), (aus + Vector3.UP * 0.4).normalized(), c.darkened(0.22))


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


## Außerhalb der Mauern: Der gerade Weg zur Mitte kreuzt eine Mauer
func _draussen(x: float, w: float) -> bool:
	var s := Vector3(x, 1.0, w)
	for i in karte.fest:
		if karte.arten[i] != "mauer":
			continue
		var t := _ort((karte.kern_von[i] + karte.kern_bis[i]) * 0.5, karte.winkel[i]).affine_inverse()
		var a := t * s
		var b := t * Vector3(clampf(x, -30, 30), 1.0, 0.0)
		var l := (karte.kern_bis[i].x - karte.kern_von[i].x) * 0.5
		if a.z * b.z < 0.0 and absf(lerpf(a.x, b.x, a.z / (a.z - b.z))) < l:
			return true
	return false


## Innen eben, nach hinten (−z) fällt das Land zum Meer, sonst steigen Hügel an
static func hoehe(x: float, w: float) -> float:
	var d := Vector2(maxf(absf(x) - 43.0, 0.0), maxf(absf(w) - 21.0, 0.0)).length()
	if d <= 0.0:
		return 0.0
	var meer := smoothstep(4.0, 46.0, -w - 24.0)
	var berg := smoothstep(0.0, 110.0, d) * (17.0 + 6.0 * sin(x * 0.043 + 1.0) + 5.0 * cos(w * 0.05 + x * 0.02))
	return lerpf(berg, -9.0, meer) + 0.5 * sin(x * 0.21) * sin(w * 0.17) * smoothstep(0.0, 14.0, d)


func _dorf() -> void:
	var toene := [Color("f2dcb8"), Color("f4ecdc"), Color("eec48e"), Color("dfe3e4"), Color("e9b494")]
	var i := 0
	for q: Array in [[-6, 27, 0.2, 4.6], [3, 31, -0.15, 3.6], [11, 26, 0.1, 5.8], [-15, 34, 0.35, 3.8], [20, 32, -0.3, 4.2], [-1, 41, 0.1, 4.2], [9, 43, 0.3, 3.6], [-12, 47, -0.2, 5.5], [28, 27, 0.4, 3.6], [19, 50, 0.0, 4.4], [2, 56, 0.2, 6.5], [-24, 26, 0.5, 3.6], [-33, 40, 0.2, 4.0], [34, 44, -0.2, 4.2],
			[52, 6, 1.4, 4.4], [56, -8, 1.7, 3.6], [64, 14, 1.3, 5.2], [68, -2, 1.5, 3.8], [-54, 4, -1.4, 4.0], [-58, -10, -1.7, 3.6], [-66, 12, -1.3, 5.4], [-72, -3, -1.5, 3.8],
			[-14, -34, 3.0, 3.4], [6, -36, 3.3, 3.8], [24, -37, 3.1, 3.4]]:
		var o := Vector3(q[0], hoehe(q[0], q[1]) - 0.8, q[1])
		_haus_fern(o, q[2] + (PI if q[1] > 20 else 0.0), 5.0 + i % 3, 4.6 + (i + 1) % 2 * 0.8, q[3] + 0.8, toene[i % 5])
		i += 1
	for q: Array in [[-10, 24, 6], [7, 24.5, 7], [16, 28, 8], [-19, 29, 7], [-3, 35, 8], [14, 38, 8], [25, 40, 9], [-27, 33, 8], [6, 50, 9], [-20, 52, 10], [36, 33, 8], [48, 12, 7], [50, -3, 8], [60, 5, 8], [58, 22, 9], [-49, -4, 7], [-50, 11, 8], [-61, 3, 8], [-60, 22, 9], [-22, -30, 5], [15, -33, 5.5], [33, -30, 5], [-32, -32, 5.5]]:
		_baum_spitz(fern, Vector3(q[0], hoehe(q[0], q[1]) - 0.1, q[1]), q[2], true)
	for k in 46:  # Haine auf den Hügeln
		var w := f.z(-0.25, PI + 0.25)
		var r := f.z(62, 135)
		var x := cos(w) * r
		var v := sin(w) * r * 0.85 + 8.0
		_baum_rund(fern, Vector3(x, hoehe(x, v), v), f.z(1.1, 1.7), true)
	for q: Array in [[-70, -150, 16, 7], [40, -190, 22, 10], [110, -140, 14, 6]]:  # Felsinseln
		fern.lage = Transform3D(Basis(Vector3.UP, q[0]), Vector3(q[0], -8.0, q[1]))
		fern.stein("matt", Vector3(-q[2], 0, -q[2] * 0.6), Vector3(q[2], q[3] * 1.8, q[2] * 0.6), STEIN.lerp(SAND, 0.4), Color("b9c25a"), 0.25, 9, 0.2)
	fern.lage = Transform3D.IDENTITY


func _gelaende() -> void:
	var r := FastNoiseLite.new()
	r.seed = 3
	r.frequency = 0.1
	var farbe := func(p: Vector3) -> Color:
		var g := r.get_noise_2d(p.x, p.z) + 0.35 * r.get_noise_2d(p.x * 3.1, p.z * 3.1)
		var hof := Vector2(p.x - 0.6, p.z - 0.2).length()  # Sand auf dem Hof, Wiese in den Gärten
		var c := SAND.lerp(WEG, smoothstep(9.0, 4.0, hof + g * 2.0) * 0.7)
		var garten := smoothstep(6.0, 12.0, hof)
		c.a = clampf(0.5 + (g * 0.9 + garten * 0.4 - 0.22) * 2.0, 0.0, 1.0)
		return c
	for fein in 2:
		var ziel := fern if fein else f
		var s := 6.0 if fein else 1.0
		var x0 := -174.0 if fein else -42.0
		var z0 := -90.0 if fein else -18.0
		var x := x0
		while x < -x0 - 0.01:
			var w := z0
			while w < (150.0 if fein else 18.0) - 0.01:
				if fein == 0 or absf(x + 3.0) > 42.0 or absf(w + 3.0) > 18.0:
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
	_meer(-5.0)
