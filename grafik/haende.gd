class_name Haende
extends RefCounted
## Gemeißelte Fäuste, die wirklich zugreifen. Jede Haltung ist ein fertiges Netz in den Maßen der Waffe (Lauf nach -z, Ursprung oben am Griff):
## ein kantiger Block um den Schnitt des Griffs, die Finger nur durch Rillen getrennt, dazu ein Daumen.
## Dazu gehören das Handgelenk („gelenk") und die Richtung zum Daumen hin („achse"), dort setzt der Unterarm an.

static var _lager := {}


## Haltung der rechten und linken Hand je Waffe
const GRIFF := {
	"wolf": ["pistole", "stuetze_wolf", "mag_wolf"], "luchs": ["pistole", "stuetze_luchs", "mag_luchs"],
	"wiesel": ["pistole", "mag_wiesel", "mag_wiesel"], "keiler": ["pistole", "stuetze_keiler", ""],
	"falke": ["hals_lang", "stuetze_falke", "mag_falke"], "gams": ["hals_lang", "stuetze_gams", ""], "hirsch": ["hals_lang", "stuetze_gams", ""],
	"dachs": ["hals_kurz", "stuetze_dachs", ""], "baer": ["hals_kurz", "stuetze_baer", ""], "uhu": ["hals_uhu", "stuetze_uhu", ""],
	"adler": ["pistole_rund", "", "mag_adler"], "marder": ["stiel", "", ""], "axt": ["stiel", "", ""], "karpfen": ["stiel_duenn", "", ""], "igel": ["", "schild", ""]}


static func haltung(name: String) -> Dictionary:
	if not _lager.has(name):
		_lager[name] = _baue(name)
	return _lager[name]


static func alle() -> Array:
	var r := ["faust", "locker", "granate", "granate_r"]
	for g: Array in GRIFF.values():
		for n: String in g:
			if n and not n in r:
				r.append(n)
	return r


static func _baue(name: String) -> Dictionary:
	match name:
		"pistole": return _pistole(0.0145, 0.024, 0.029)
		"pistole_rund": return _pistole(0.0165, 0.0165, 0.0425)
		"hals_lang": return _hals(0.019, 0.095, 0.039, -0.027, 0.0)
		"hals_kurz": return _hals(0.018, 0.098, 0.037, -0.026, 0.25)
		"hals_uhu": return _hals(0.018, 0.034, 0.0545, 0.0115, 0.06)
		"stuetze_wolf": return _stuetze(0.0215, 0.0375, 0.0375, 0.225)
		"stuetze_luchs": return _stuetze(0.0225, 0.0175, 0.05, 0.285)
		"stuetze_keiler": return _stuetze(0.0265, 0.0185, 0.045, 0.2)
		"stuetze_falke": return _stuetze(0.0195, 0.0195, 0.05, 0.266)
		"stuetze_gams": return _stuetze(0.0195, 0.0185, 0.045, 0.312)
		"stuetze_dachs": return _stuetze(0.0212, 0.0165, 0.041, 0.288)
		"stuetze_baer": return _stuetze(0.0215, 0.022, 0.045, 0.2)
		"stuetze_uhu": return _stuetze(0.0185, 0.022, 0.034, 0.215)
		"mag_wolf": return _magazin(Vector3(0, -0.075, -0.112), 0.012, 0.024, -0.23)
		"mag_wiesel": return _magazin(Vector3(0, -0.012, -0.116), 0.0158, 0.0235, 0.0)
		"mag_falke": return _magazin(Vector3(0, -0.018, -0.11), 0.0125, 0.027, 0.0)
		"mag_adler": return _magazin(Vector3(0, -0.026, -0.085), 0.0115, 0.0185, 0.0)
		"mag_luchs": return _seite()
		"stiel": return _stiel(0.0136, 0.0, false)
		"stiel_duenn": return _stiel(0.0118, 0.012, false)
		"granate": return _stiel(0.0118, 0.072, true)
		"granate_r": return _stiel(0.0118, 0.072, false)
		"schild": return _schildgriff()
		"faust": return _faust()
	return _locker()


## finger: je vier Punkte (Knöchel, zwei Gelenke, Spitze) vom Zeigefinger an, daumen: Punkte von der Wurzel zur Spitze.
## schnitt: eigenes Sechseck um den Griff statt des aus den Fingern berechneten, um die Mitte des Blocks
static func _hand(gelenk: Vector3, achse: Vector3, finger: Array, daumen: Array, spiegeln := false, schnitt := []) -> Dictionary:
	var w := Weich.new()
	if spiegeln:
		w.lage = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	var glied: Array = finger.duplicate(true)
	for k in 4:  # der Zeigefinger liegt mit im Block
		glied[0][k] = finger[1][k] + (finger[1][k] - finger[2][k]) * 0.9
	var laengs: Vector3 = (glied[0][1] - glied[3][1]).normalized()
	var ringe := []
	for i in 4:
		var c: Vector3 = (glied[i][0] + glied[i][1] + glied[i][2] + glied[i][3]) * 0.25
		var ecken := []
		for k in 4:
			var weg: Vector3 = glied[i][k] - c
			ecken.append(glied[i][k] + (weg - laengs * weg.dot(laengs)).normalized() * 0.0105)
		var hin: Vector3 = c - (glied[i][1] + glied[i][2]) * 0.5
		hin = (hin - laengs * hin.dot(laengs)).normalized()
		ecken.append(ecken[3] + hin * 0.016)
		ecken.append(ecken[0] + hin * 0.02)
		if schnitt:
			ecken = schnitt.map(func(v: Vector3) -> Vector3: return v + laengs * (glied[i][1] - v).dot(laengs))
			c = (ecken[0] + ecken[2] + ecken[3] + ecken[5]) * 0.25
			hin = Vector3.ZERO
		var rund := []
		for k in 6:  # gebrochene Kanten
			var v: Vector3 = ecken[k]
			for l in [ecken[(k + 5) % 6], ecken[(k + 1) % 6]]:
				rund.append(v.lerp(l, minf(0.32, 0.009 / maxf(v.distance_to(l), 0.001))))
		var halb := 0.0098
		var mitte := c + hin * 0.006
		var ring := func(lang: float, eng: float) -> Array:
			var r := []
			for k in 12:
				var e := eng if k < 8 else 1.0 - (1.0 - eng) * (1.0 if absf(lang) > halb * 1.1 else 0.0)
				r.append(mitte + (rund[k] - mitte) * e + laengs * lang)
			return r
		if i == 0:
			ringe.append(ring.call(halb + 0.0045, 0.84))
		ringe.append(ring.call(halb - 0.0014, 1.0))
		ringe.append(ring.call(-halb + 0.0014, 1.0))
		if i < 3:
			ringe.append(ring.call(-halb - 0.0002, 0.915))
		else:
			ringe.append(ring.call(-halb - 0.004, 0.84))
	w.block("a", ringe)
	# Handrücken bis zum Gelenk
	var a: Vector3 = (glied[0][0] + glied[3][0]) * 0.5
	var innen: Vector3 = (a + glied[1][3].lerp(glied[2][3], 0.5)) * 0.5
	var vorn := a.lerp(innen, 0.3)
	var quer := []
	for q: Array in [[vorn, laengs, 0.037, 0.018], [vorn.lerp(gelenk, 0.5), laengs.slerp(achse, 0.6), 0.034, 0.021], [gelenk, achse, 0.0275, 0.0205]]:
		var t := (gelenk - vorn).normalized()
		var u: Vector3 = (q[1] - t * q[1].dot(t)).normalized()
		var v := t.cross(u)
		var r := []
		for e: Array in [[1, 0.5], [0.6, 1], [-0.6, 1], [-1, 0.5], [-1, -0.5], [-0.6, -1], [0.6, -1], [1, -0.5]]:
			r.append(q[0] + u * q[2] * e[0] + v * q[3] * e[1])
		quer.append(r)
	w.block("a", quer)
	# Daumen: zwei Glieder, vier Seiten mit gebrochenen Kanten
	var wurzel: Vector3 = daumen[0].lerp(gelenk, 0.25)
	var weg := [wurzel, daumen[1], (daumen[-2] + daumen[-1]) * 0.5 if daumen.size() > 3 else daumen[-1], daumen[-1]]
	var knick := _beugt(weg)
	var dring := []
	for i in 4:
		var t: Vector3 = (weg[mini(i + 1, 3)] - weg[maxi(i - 1, 0)]).normalized()
		var u := (knick - t * knick.dot(t)).normalized()
		var v := t.cross(u)
		var r := []
		for e: Array in [[1, 0.45], [0.45, 1], [-0.45, 1], [-1, 0.45], [-1, -0.45], [-0.45, -1], [0.45, -1], [1, -0.45]]:
			r.append(weg[i] + u * [0.0165, 0.0155, 0.0135, 0.0105][i] * e[0] + v * [0.015, 0.0135, 0.0115, 0.008][i] * e[1])
		dring.append(r)
	w.block("a", dring)
	var s := Vector3(-1, 1, 1) if spiegeln else Vector3.ONE
	return {"netz": w.netz(), "gelenk": gelenk * s, "achse": achse * s}


static func _beugt(d: Array) -> Vector3:
	var n: Vector3 = (d[1] - d[0]).cross(d[-1] - d[1])
	return n.normalized() if n.length() > 0.00001 else Vector3.UP


## Rechte Hand am Pistolengriff. hx, hz: halbe Breite und Tiefe, z: Mitte des Griffs in Handhöhe. Der Zeigefinger liegt am Abzug.
static func _pistole(hx: float, hz: float, z: float) -> Dictionary:
	var t := Transform3D(Basis(Vector3.RIGHT, -0.23), Vector3(0, -0.03, z))
	var finger := []
	var x := hx + 0.0095
	var v := hz + 0.0095
	for i in 3:
		var y := 0.0145 - i * 0.0208
		var kurz := [0.0, 0.0015, 0.005][i] as float
		finger.append([t * Vector3(x + 0.0025 - kurz * 0.4, y, 0.014 + i * 0.002), t * Vector3(x, y, -v), t * Vector3(-x, y, -v + kurz * 0.4), t * Vector3(-x + 0.001, y - 0.001, -v + 0.021 - kurz)])
	var knoechel: Vector3 = t * Vector3(x + 0.0015, 0.0355, 0.012)
	finger.push_front([knoechel, Vector3(0.0265, -0.0045, -0.0245), Vector3(0.0125, -0.005, -0.0475), Vector3(-0.0065, -0.005, -0.0475)])
	var daumen := [t * Vector3(0.014, 0.008, hz + 0.026), t * Vector3(-0.004, 0.02, hz + 0.022), t * Vector3(-hx - 0.017, 0.024, 0.004), t * Vector3(-hx - 0.02, 0.021, -0.022)]
	x = hx + 0.019
	v = hz + 0.019
	var schnitt := [Vector3(x, 0, 0.012), Vector3(x - 0.002, 0, -v), Vector3(-x + 0.002, 0, -v), Vector3(-x, 0, 0.006), Vector3(-x + 0.011, 0, hz + 0.018), Vector3(x - 0.008, 0, hz + 0.026)]
	return _hand(t * Vector3(0.017, -0.012, hz + 0.058), t.basis.y, finger, daumen, false, schnitt.map(func(q: Vector3) -> Vector3: return t * q))


## Rechte Hand um den Hals eines Gewehrschafts. Oben bleibt das Holz frei, damit beim Zielen nichts im Weg ist. Der Daumen liegt rechts nach vorn.
## vorn: dort liegt der Zeigefinger, hinter der Waffe positiv.
## oben, unten: Kanten des Holzes in der Mitte der Hand, neigt: so viel fällt das Holz je Meter nach hinten ab
static func _hals(hx: float, vorn: float, oben: float, unten: float, neigt: float) -> Dictionary:
	var x := hx + 0.018
	var o := oben - 0.007
	var u := unten - 0.017
	var finger := []
	for i in 4:
		var h := (1.5 - i) * 0.0208 * neigt
		var z := vorn + i * 0.0208
		finger.append([Vector3(x, (o + u) * 0.5 - 0.004 + h, z), Vector3(x, u + h, z), Vector3(-x, u + h, z), Vector3(-x, o - 0.02 + h, z)])
	var schnitt := [Vector3(x, o - 0.012, 0), Vector3(x - 0.001, u, 0), Vector3(-x + 0.001, u, 0), Vector3(-x, o - 0.012, 0), Vector3(-x + 0.013, o, 0), Vector3(x - 0.013, o, 0)]
	var m := vorn + 0.031
	var mitte := Vector3(0, 0, m)
	var daumen := [Vector3(x + 0.006, o - 0.03, m + 0.026), Vector3(x + 0.006, o - 0.015, m + 0.002), Vector3(x + 0.003, o - 0.012, m - 0.022), Vector3(x + 0.001, o - 0.014, m - 0.04)]
	return _hand(Vector3(hx + 0.029, u - 0.004, m + 0.092), Vector3(0, 0.88, -0.35).normalized(), finger, daumen, false, schnitt.map(func(q: Vector3) -> Vector3: return q + mitte))


## Linke Hand unter dem Vorderschaft: die Handfläche trägt, die Finger kommen rechts hoch, der Daumen links.
## hx: halbe Breite, y: Unterkante, hoch: Höhe des Schafts, f: Mitte der Hand
static func _stuetze(hx: float, y: float, hoch: float, f: float) -> Dictionary:
	# Gebaut wie eine rechte Hand und dann gespiegelt
	var finger := []
	var x := hx + 0.0095
	for i in 4:
		var z := -f - 0.0325 + i * 0.0212
		var kurz := [0.001, 0.0, 0.001, 0.007][i] as float
		var h := minf(hoch, 0.042)
		finger.append([Vector3(-hx + 0.012 + kurz, y - 0.0125, z + 0.002), Vector3(-x - 0.0015, y - 0.006, z), Vector3(-x, y + h * 0.58 - kurz, z), Vector3(-x + 0.0045, y + h * 0.58 + 0.018 - kurz * 1.4, z + 0.001)])
	var daumen := [Vector3(hx + 0.019, y - 0.024, -f + 0.032), Vector3(hx + 0.0165, y - 0.002, -f - 0.002), Vector3(hx + 0.0125, y + 0.017, -f - 0.027), Vector3(hx + 0.0095, y + 0.024, -f - 0.050)]
	return _hand(Vector3(hx + 0.034, y - 0.047, -f + 0.052), Vector3(0.35, 0.25, -0.9).normalized(), finger, daumen, true, [
		Vector3(-x - 0.002, y + 0.026, 0), Vector3(-x - 0.009, y + 0.012, 0), Vector3(-x - 0.006, y - 0.014, 0), Vector3(-x + 0.012, y - 0.03, 0), Vector3(x - 0.004, y - 0.03, 0), Vector3(x + 0.004, y - 0.004, 0)])


## Linke Hand um ein Magazin oder den Magazinschacht: von hinten links gegriffen
static func _magazin(m: Vector3, hx: float, hz: float, neigt: float) -> Dictionary:
	var t := Transform3D(Basis(Vector3.RIGHT, -neigt), m * Vector3(-1, 1, 1))
	var finger := []
	var x := hx + 0.0095
	var v := hz + 0.0095
	for i in 4:
		var y := 0.031 - i * 0.0208
		var kurz := [0.002, 0.0, 0.0015, 0.006][i] as float
		finger.append([t * Vector3(x + 0.0025, y, 0.012 + i * 0.002), t * Vector3(x, y, -v + kurz * 0.3), t * Vector3(-x, y, -v + kurz * 0.3), t * Vector3(-x + 0.001, y - 0.001, -v + 0.021 - kurz)])
	var daumen := [t * Vector3(0.014, 0.012, hz + 0.020), t * Vector3(-0.002, 0.033, hz + 0.0115), t * Vector3(-hx - 0.006, 0.037, hz + 0.006), t * Vector3(-hx - 0.0105, 0.036, hz - 0.019)]
	return _hand(t * Vector3(0.026, -0.014, hz + 0.054), t.basis.y, finger, daumen, true)


## Linke Hand am seitlichen Magazin des Luchs, von unten um das Ende gelegt
static func _seite() -> Dictionary:
	var finger := []
	for i in 4:
		var x := 0.062 + i * 0.0205
		var kurz := [0.001, 0.0, 0.001, 0.005][i] as float
		finger.append([Vector3(x, 0.030, -0.034), Vector3(x, 0.031, -0.1), Vector3(x, 0.077, -0.1), Vector3(x, 0.0765, -0.080 + kurz)])
	var daumen := [Vector3(0.088, 0.018, 0.010), Vector3(0.066, 0.034, -0.012), Vector3(0.054, 0.058, -0.0195), Vector3(0.05, 0.078, -0.036)]
	return _hand(Vector3(0.108, 0.008, 0.036), Vector3(-1, 0.1, 0).normalized(), finger, daumen, true)


## Hand um einen Stiel, der in der Achse der Waffe liegt (Messer, Pfanne, Granate). Er liegt schräg in der Handfläche, damit das Gelenk gerade bleibt.
static func _stiel(r: float, mitte: float, links: bool) -> Dictionary:
	var finger := []
	var x := r + 0.0092
	for i in 4:
		var z := mitte - 0.033 + i * 0.0205
		var kurz := [0.0, 0.0, 0.001, 0.004][i] as float
		finger.append([Vector3(x + 0.0035, 0.021 - i * 0.0085, z + 0.012), Vector3(x + 0.001, -x - 0.001, z + 0.001), Vector3(-x, -x + 0.0005, z), Vector3(-x + 0.0005, 0.0075 - kurz, z + 0.002)])
	var daumen := [Vector3(0.022, 0.020, mitte + 0.026), Vector3(0.012, r + 0.0135, mitte - 0.004), Vector3(-0.008, r + 0.0105, mitte - 0.024), Vector3(-0.0175, r + 0.002, mitte - 0.044)]
	return _hand(Vector3(0.026, 0.006, mitte + 0.088), Vector3(0, 0.93, -0.36).normalized(), finger, daumen, links)


## Linke Hand am Griff des Gladiatorenschilds, der quer liegt
static func _schildgriff() -> Dictionary:
	var finger := []
	for i in 4:
		var x := -0.032 + i * 0.021
		finger.append([Vector3(x, 0.027, 0.010), Vector3(x, 0.0245, -0.0265), Vector3(x, -0.0245, -0.0265), Vector3(x, -0.0245, -0.002)])
	var daumen := [Vector3(0.012, 0.004, 0.040), Vector3(-0.018, -0.006, 0.0285), Vector3(-0.026, -0.0245, 0.018), Vector3(-0.03, -0.0265, -0.002)]
	return _hand(Vector3(0.018, 0.014, 0.072), Vector3.LEFT, finger, daumen, true)


## Geballte Faust am Ende des Unterarms. Der Arm läuft entlang +y und endet bei 0, der Daumen liegt bei -z.
static func _faust() -> Dictionary:
	var finger := []
	for i in 4:
		var z := -0.031 + i * 0.0207
		var tief := [0.002, 0.0, 0.002, 0.006][i] as float
		finger.append([Vector3(0.013, 0.078 - tief, z), Vector3(-0.026, 0.084 - tief, z), Vector3(-0.0285, 0.048, z), Vector3(-0.006, 0.047, z)])
	var daumen := [Vector3(0.0, 0.026, -0.024), Vector3(-0.012, 0.050, -0.040), Vector3(-0.034, 0.062, -0.034), Vector3(-0.044, 0.063, -0.008)]
	return _hand(Vector3.ZERO, Vector3.FORWARD, finger, daumen)


## Leicht gekrümmte freie Hand, Lage wie bei der Faust
static func _locker() -> Dictionary:
	var finger := []
	for i in 4:
		var z := -0.031 + i * 0.0207
		var l := [0.95, 1.0, 0.96, 0.78][i] as float
		var b := i * 0.004
		finger.append([Vector3(0.002, 0.082 - [0.002, 0.0, 0.002, 0.007][i], z), Vector3(-0.012 - b, 0.082 + 0.040 * l, z * 1.02), Vector3(-0.031 - b, 0.082 + 0.058 * l, z), Vector3(-0.05 - b, 0.082 + 0.064 * l, z * 0.97)])
	var daumen := [Vector3(-0.002, 0.024, -0.022), Vector3(-0.010, 0.052, -0.045), Vector3(-0.021, 0.081, -0.052), Vector3(-0.033, 0.101, -0.047)]
	return _hand(Vector3.ZERO, Vector3.FORWARD, finger, daumen)
