extends RefCounted
## Deko im Kerker: Gerippe in Ketten, Hängekäfige, Eiserne Jungfrau, Folterwerkzeug, Schilde und Schwerter, Knochen, Spinnweben.
## Alles hängt flach an der Wand, hoch über den Köpfen oder steht in toten Winkeln. Käfige und Jungfrau haben Kästen (werkzeuge/kerker_kaesten.gd).

const KNOCHEN := Color("a88a56")  # alt und gelblich, damit niemand ein Gerippe für eine Spielfigur hält
const HOEHLE := Color("1d1418")
const LUMPEN := Color("5a4030")
const EISEN := Color("3b3a48")
const EISEN_HELL := Color("77788c")
const ROST := Color("7a4630")
const HOLZ := Color("7a4c30")
const BRONZE := Color("c58a3c")
const ROT := Color("a82e28")

var f: Form


func baue(form: Form) -> void:
	f = form
	for s: float in [-1.0, 1.0]:
		# schräge Wände: hier ein Gerippe und leere Ketten, gegenüber das Werkzeug
		var schraeg := _wand(Vector3(s * 21.426, 0, s * 5.503), Vector3(-s * 0.703, 0, -s * 0.711), 0.25)
		_an_ketten(schraeg * Transform3D(Basis.IDENTITY, Vector3(-0.9, 0, -0.09)))
		_leere_ketten(schraeg * Transform3D(Basis.IDENTITY, Vector3(1.1, 0, 0)))
		_werkzeugbrett(_wand(Vector3(s * 21.426, 0, -s * 5.503), Vector3(-s * 0.703, 0, s * 0.711), 0.25))
		_kaefig(Transform3D(Basis(Vector3.UP, 0.4 + s), Vector3(-s * 5.7, 3.25, s * 4.7)))
		_jungfrau(_wand(Vector3(s * 17.95, 0, -s * 9.5), Vector3(0, 0, s), 0.0), s)
		for z: float in [-1.0, 1.0]:
			_schild(_wand(Vector3(s * 4.55, 2.45, z * 9.5), Vector3(0, 0, -z), 0.0), s * z > 0.0)
			_haken(Vector3(s * 12.0, 5.2, z * 2.9))
			_netz(Vector3(s * 19.06, 3.3, z * 9.46), Vector3(-s, 0, 0), Vector3(0, 0, -z))
		_knochen_haufen(_wand(Vector3(s * 15.72, 0, s * 9.5), Vector3(0, 0, -s), 0.0))
		_knochen_haufen(_wand(Vector3(-s * 10.95, 0, s * 9.5), Vector3(0, 0, -s), 0.0))
	f.lage = Transform3D.IDENTITY


static func _wand(o: Vector3, n: Vector3, dick: float) -> Transform3D:
	n = n.normalized()
	return Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), o + n * dick)


func _klotz(a: Vector3, b: Vector3, c: Color, fase := 0.012) -> void:
	f.koerper("matt", Form._quader(a, b), fase, c, c.lightened(0.14), 0.04)


## Knochen mit dicken Enden
func _bein(a: Vector3, b: Vector3, r := 0.024) -> void:
	var v := b - a
	var c := KNOCHEN.darkened(f.z(0.0, 0.18))
	f.rohr("matt", [a, a + v * 0.12, a + v * 0.25, a + v * 0.75, a + v * 0.88, b], [r * 1.2, r * 1.75, r, r, r * 1.75, r * 1.2], 6, c.darkened(0.1), c.lightened(0.08))


func _schaedel(t: Transform3D, g := 1.0) -> void:
	var alt := f.lage
	f.lage = alt * t * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * g), Vector3.ZERO)
	var c := KNOCHEN.lightened(0.1)
	f.stein("matt", Vector3(-0.105, 0.0, -0.13), Vector3(0.105, 0.2, 0.1), c, c.lightened(0.12), 0.05, 5, 0.045)
	_klotz(Vector3(-0.068, -0.045, -0.02), Vector3(0.068, 0.04, 0.105), c.darkened(0.08), 0.015)
	_klotz(Vector3(-0.062, -0.095, -0.03), Vector3(0.062, -0.055, 0.095), c.darkened(0.18), 0.012)
	for s: float in [-1.0, 1.0]:
		_klotz(Vector3(s * 0.052 - 0.03, 0.055, 0.07), Vector3(s * 0.052 + 0.03, 0.115, 0.112), HOEHLE, 0.012)
	f.platt("matt", PackedVector3Array([Vector3(-0.016, 0.018, 0.1125), Vector3(0.016, 0.018, 0.1125), Vector3(0.0, 0.05, 0.1125)]), Vector3.BACK, HOEHLE)
	for k in 4:
		var x := -0.04 + k * 0.0267
		f.platt("matt", PackedVector3Array([Vector3(x - 0.003, -0.04, 0.1075), Vector3(x + 0.003, -0.04, 0.1075), Vector3(x + 0.003, -0.01, 0.1075), Vector3(x - 0.003, -0.01, 0.1075)]), Vector3.BACK, HOEHLE)
	f.lage = alt


## Gerippe aus seinen Gelenken. g: hals, huefte, dann je links und rechts schulter, ellbogen, hand, becken, knie, fuss
func _gerippe(g: Dictionary, kopf: Transform3D) -> void:
	var hals: Vector3 = g["hals"]
	var huefte: Vector3 = g["huefte"]
	var auf := (hals - huefte).normalized()
	var quer: Vector3 = (g["schulter"][1] - g["schulter"][0]).normalized()
	var vorn := quer.cross(auf).normalized()
	for k in 7:  # Wirbel
		var m := huefte.lerp(hals, (k + 0.5) / 7.0)
		f.rohr("matt", [m - auf * 0.028, m + auf * 0.028], [0.03, 0.03], 6, KNOCHEN.darkened(0.12), KNOCHEN)
	for k in 5:  # Rippen, unten kürzer
		var m := huefte.lerp(hals, 0.5 + 0.1 * k)
		var b: float = [0.115, 0.14, 0.15, 0.145, 0.12][k]
		for s: float in [-1.0, 1.0]:
			f.rohr("matt", [m, m + quer * s * b * 0.8 - vorn * 0.005 - auf * 0.01, m + quer * s * b + vorn * 0.07 - auf * 0.03, m + quer * s * b * 0.6 + vorn * 0.145 - auf * 0.045, m + quer * s * 0.02 + vorn * 0.155 - auf * 0.04],
				[0.013, 0.014, 0.014, 0.013, 0.012], 5, KNOCHEN.darkened(0.15), KNOCHEN.lightened(0.05))
	var brust := huefte.lerp(hals, 0.72) + vorn * 0.155
	f.rohr("matt", [brust - auf * 0.13, brust + auf * 0.1], [0.012, 0.022], 5, KNOCHEN, KNOCHEN)
	for i in 2:
		_bein(hals - auf * 0.03, g["schulter"][i], 0.016)
		_bein(g["schulter"][i], g["ellbogen"][i])
		_bein(g["ellbogen"][i], g["hand"][i], 0.02)
		var unten: Vector3 = (g["hand"][i] - g["ellbogen"][i]).normalized()
		for k in 3:
			f.rohr("matt", [g["hand"][i], g["hand"][i] + unten * 0.11 + quer * (k - 1) * 0.028], [0.012, 0.008], 4, KNOCHEN, KNOCHEN)
		f.rohr("matt", [huefte - auf * 0.02, huefte.lerp(g["becken"][i], 0.8) + auf * 0.06, g["becken"][i]], [0.035, 0.05, 0.035], 6, KNOCHEN.darkened(0.1), KNOCHEN)
		_bein(g["becken"][i], g["knie"][i], 0.029)
		_bein(g["knie"][i], g["fuss"][i], 0.024)
		var zehen: Vector3 = g["zehen"]
		f.rohr("matt", [g["fuss"][i], g["fuss"][i] + zehen * 0.15], [0.028, 0.02], 5, KNOCHEN.darkened(0.1), KNOCHEN)
	_schaedel(Transform3D(Basis.IDENTITY, hals + auf * 0.03) * kopf)


## Kettenglieder von a nach b, abwechselnd gedreht
func _glieder(a: Vector3, b: Vector3, g := 1.0) -> void:
	var alt := f.lage
	var v := (b - a).normalized()
	var x := (Vector3.RIGHT if absf(v.x) < 0.8 else Vector3.BACK).cross(v).normalized()
	f.lage = alt * Transform3D(Basis(x, v, x.cross(v)), a)
	var l := a.distance_to(b)
	var n := maxi(1, roundi(l / (0.085 * g)))
	for k in n:
		var y := l * k / n
		var h := l / n + 0.018 * g
		var w := 0.026 * g
		var d := 0.009 * g
		for s: float in [-1.0, 1.0]:  # zwei Stege je Glied, dazwischen bleibt es offen
			var p := Vector3(s * w - d, y, -d) if k % 2 else Vector3(-d, y, s * w - d)
			_steg(p, p + Vector3(d * 2, h, d * 2))
		for q: float in [y, y + h - d * 2.0]:
			var m := Vector3(w, 0, d) if k % 2 else Vector3(d, 0, w)
			_steg(Vector3(0, q, 0) - m, Vector3(0, q + d * 2.0, 0) + m)
	f.lage = alt


## Schlichter Stab ohne Fasen, davon gibt es viele
func _steg(a: Vector3, b: Vector3) -> void:
	var e := [a, b]
	for i in 3:
		var j := (i + 1) % 3
		var k := (i + 2) % 3
		for s in 2:
			var p := PackedVector3Array()
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var v := Vector3.ZERO
				v[i] = e[s][i]
				v[j] = e[q[0]][j]
				v[k] = e[q[1]][k]
				p.append(v)
			var n := Vector3.ZERO
			n[i] = s * 2.0 - 1.0
			f.platt("matt", p, n, EISEN.lerp(EISEN_HELL, 0.7 if i == 2 else 0.25))


func _schelle(o: Vector3, achse: Vector3, r := 0.045) -> void:
	f.rohr("matt", [o - achse * 0.03, o + achse * 0.03], [r, r], 8, EISEN, EISEN_HELL)


func _wandring(o: Vector3) -> void:
	_klotz(o + Vector3(-0.07, -0.07, -0.06), o + Vector3(0.07, 0.07, 0.03), EISEN)
	f.rohr("matt", [o + Vector3(0, 0, 0.02), o + Vector3(0, 0, 0.075)], [0.028, 0.02], 6, EISEN_HELL, EISEN_HELL)


func _lumpen(o: Vector3, breit: float, lang: float) -> void:
	for k in 5:
		var x := breit * (k / 5.0 - 0.5)
		var x1 := x + breit / 5.0
		var l := lang * f.z(0.5, 1.0)
		var z0 := 0.02 * sin(k * 2.3)
		var z1 := 0.02 * sin((k + 1) * 2.3)
		f.platt("matt", PackedVector3Array([o + Vector3(x, 0, z0), o + Vector3(x1, 0, z1), o + Vector3(x1 - 0.01, -l, z1 + 0.02), o + Vector3((x + x1) * 0.5, -l - 0.06, z0 + 0.02), o + Vector3(x, -l * 0.8, z0 + 0.02)]), Vector3.BACK, LUMPEN.darkened(0.12 * (k % 2)))


## Hängt an beiden Handgelenken an der Wand, der Kopf ist auf die Brust gesunken
func _an_ketten(t: Transform3D) -> void:
	f.lage = t
	_gerippe({"hals": Vector3(0.02, 1.72, 0.23), "huefte": Vector3(0, 1.14, 0.19),
		"schulter": [Vector3(-0.2, 1.72, 0.21), Vector3(0.2, 1.7, 0.21)], "ellbogen": [Vector3(-0.42, 1.92, 0.2), Vector3(0.4, 1.94, 0.2)], "hand": [Vector3(-0.52, 2.18, 0.17), Vector3(0.5, 2.2, 0.17)],
		"becken": [Vector3(-0.1, 1.08, 0.2), Vector3(0.1, 1.08, 0.2)], "knie": [Vector3(-0.14, 0.67, 0.27), Vector3(0.1, 0.66, 0.25)], "fuss": [Vector3(-0.1, 0.27, 0.18), Vector3(0.13, 0.26, 0.17)], "zehen": Vector3(0, -0.75, 0.6)},
		Transform3D(Basis(Vector3.BACK, 0.22) * Basis(Vector3.RIGHT, 0.5), Vector3(0.01, 0.06, 0.07)))
	_lumpen(Vector3(0, 1.17, 0.27), 0.32, 0.36)
	for s: float in [-1.0, 1.0]:
		_schelle(Vector3(s * 0.505, 2.14, 0.175), Vector3(s * 0.35, 0.93, 0).normalized())
		_glieder(Vector3(s * 0.51, 2.18, 0.17), Vector3(s * 0.62, 2.62, 0.2), 1.25)
		_wandring(Vector3(s * 0.62, 2.66, 0.15))


func _leere_ketten(t: Transform3D) -> void:
	f.lage = t
	for s: float in [-1.0, 1.0]:
		_wandring(Vector3(s * 0.45, 2.3, 0.08))
		var u := 1.45 + 0.2 * s
		_glieder(Vector3(s * 0.45, u, 0.15), Vector3(s * 0.45, 2.28, 0.14), 1.25)
		_schelle(Vector3(s * 0.45, u - 0.04, 0.15), Vector3(0.3 * s, 0.95, 0).normalized(), 0.06)


## Eisenkäfig an einer Kette, darin sitzt ein Gerippe
func _kaefig(t: Transform3D) -> void:
	f.lage = t
	var r := 0.4
	var n := 10
	f.dreh("matt", [Vector2(0.02, 0.0), Vector2(r + 0.03, 0.0), Vector2(r + 0.03, 0.06), Vector2(0.02, 0.06)], n, [EISEN.darkened(0.2), EISEN_HELL.darkened(0.2), ROST])
	for k in n:
		var w := TAU * (k + 0.5) / n
		var d := Vector3(cos(w), 0, sin(w))
		f.rohr("matt", [d * r + Vector3(0, 0.03, 0), d * r + Vector3(0, 1.12, 0), d * r * 0.72 + Vector3(0, 1.4, 0), Vector3(0, 1.56, 0)], [0.017, 0.017, 0.017, 0.015], 5, EISEN, EISEN_HELL)
	for y: float in [0.55, 1.12]:
		for k in n:
			var a := Vector3(cos(TAU * k / n), 0, sin(TAU * k / n)) * (r + 0.012) + Vector3(0, y, 0)
			var b := Vector3(cos(TAU * (k + 1) / n), 0, sin(TAU * (k + 1) / n)) * (r + 0.012) + Vector3(0, y, 0)
			f.balken("matt", a, b, 0.018, 0.05, ROST.lerp(EISEN, 0.5), Vector3.UP, 0.004)
	f.rohr("matt", [Vector3(0, 1.5, 0), Vector3(0, 1.62, 0)], [0.05, 0.03], 7, EISEN, EISEN_HELL)
	_glieder(Vector3(0, 1.6, 0), Vector3(0, 2.8, 0), 1.7)
	_gerippe({"hals": Vector3(0.0, 0.72, -0.12), "huefte": Vector3(0, 0.17, -0.19),
		"schulter": [Vector3(-0.19, 0.7, -0.12), Vector3(0.19, 0.7, -0.12)], "ellbogen": [Vector3(-0.27, 0.42, -0.02), Vector3(0.24, 0.4, 0.0)], "hand": [Vector3(-0.18, 0.2, 0.12), Vector3(0.17, 0.42, 0.24)],
		"becken": [Vector3(-0.09, 0.12, -0.14), Vector3(0.09, 0.12, -0.14)], "knie": [Vector3(-0.13, 0.46, 0.14), Vector3(0.12, 0.44, 0.17)], "fuss": [Vector3(-0.13, 0.1, 0.17), Vector3(0.11, 0.1, 0.2)], "zehen": Vector3(0, -0.1, 0.9)},
		Transform3D(Basis(Vector3.BACK, -0.3) * Basis(Vector3.RIGHT, 0.35), Vector3(0.0, 0.06, 0.04)))


## Eiserne Jungfrau, eine Tür zu, die andere offen: innen sitzen die Stacheln
func _jungfrau(t: Transform3D, s: float) -> void:
	f.lage = t
	var c := Color("5a4a4e")
	_klotz(Vector3(-0.46, 0.0, 0.06), Vector3(0.46, 0.1, 0.72), HOLZ.darkened(0.2), 0.02)
	_klotz(Vector3(-0.42, 0.09, 0.08), Vector3(-0.33, 1.72, 0.62), c)
	_klotz(Vector3(0.33, 0.09, 0.08), Vector3(0.42, 1.72, 0.62), c)
	_klotz(Vector3(-0.34, 0.1, 0.07), Vector3(0.34, 1.72, 0.16), HOEHLE)
	_klotz(Vector3(-0.44, 1.68, 0.08), Vector3(0.44, 1.75, 0.68), ROST, 0.015)
	for k in 4:  # Schultern
		_klotz(Vector3(-0.4 + k * 0.06, 1.74 + k * 0.05, 0.1 + k * 0.012), Vector3(0.4 - k * 0.06, 1.795 + k * 0.05, 0.64 - k * 0.025), c.lightened(0.03 * k), 0.015)
	# Haupt mit eisernem Gesicht
	f.stein("matt", Vector3(-0.19, 1.88, 0.16), Vector3(0.19, 2.32, 0.56), c, c.lightened(0.15), 0.06, 6, 0.07)
	_klotz(Vector3(-0.13, 1.94, 0.5), Vector3(0.13, 2.23, 0.6), EISEN_HELL, 0.04)
	for q: float in [-1.0, 1.0]:
		_klotz(Vector3(q * 0.06 - 0.03, 2.11, 0.585), Vector3(q * 0.06 + 0.03, 2.132, 0.607), HOEHLE, 0.004)
	_klotz(Vector3(-0.035, 2.0, 0.585), Vector3(0.035, 2.015, 0.607), HOEHLE, 0.004)
	_klotz(Vector3(-0.016, 2.035, 0.58), Vector3(0.016, 2.11, 0.622), EISEN_HELL, 0.008)
	# geschlossene Hälfte
	var zu := -s
	var x0 := minf(0.0, zu * 0.4)
	_klotz(Vector3(x0 + 0.005, 0.11, 0.6), Vector3(x0 + 0.395, 1.68, 0.67), c.lightened(0.05), 0.02)
	for y: float in [0.35, 0.95, 1.5]:
		_klotz(Vector3(x0 + 0.0, y - 0.04, 0.63), Vector3(x0 + 0.4, y + 0.04, 0.69), ROST, 0.01)
		for k in 3:
			_klotz(Vector3(x0 + 0.06 + k * 0.13, y - 0.015, 0.68), Vector3(x0 + 0.09 + k * 0.13, y + 0.015, 0.705), EISEN_HELL, 0.006)
	# offene Hälfte, fast bis an die Wand geschwenkt
	var hin := f.lage
	f.lage = hin * Transform3D(Basis(Vector3.UP, s * 0.42), Vector3(s * 0.42, 0, 0.62))
	var a := minf(0.0, s * 0.38)
	_klotz(Vector3(a, 0.11, -0.07), Vector3(a + 0.38, 1.68, 0.0), c.lightened(0.05), 0.02)
	_stacheln(Vector3(a + 0.08, 0.35, -0.004), 0.11)
	f.lage = hin
	_stacheln(Vector3(-0.11, 0.35, 0.155), 0.17)


func _stacheln(o: Vector3, weit: float) -> void:
	for y in 6:
		for x in 3:
			var p := o + Vector3(x * weit, y * 0.23, 0)
			f.rohr("matt", [p, p + Vector3(0, 0, 0.13)], [0.02, 0.002], 5, EISEN, EISEN_HELL.lightened(0.2))


## Brett mit Haken: Zange, Säge, Brandeisen, Morgenstern
func _werkzeugbrett(t: Transform3D) -> void:
	f.lage = t
	_klotz(Vector3(-1.35, 1.92, 0.04), Vector3(1.35, 2.1, 0.13), HOLZ, 0.02)
	for x: float in [-1.2, 1.2]:
		_klotz(Vector3(x - 0.05, 1.86, 0.1), Vector3(x + 0.05, 2.16, 0.15), EISEN)
	for x: float in [-0.95, -0.35, 0.25, 0.85]:
		f.rohr("matt", [Vector3(x, 1.98, 0.12), Vector3(x, 1.97, 0.185), Vector3(x, 2.03, 0.2)], [0.014, 0.014, 0.01], 5, EISEN_HELL, EISEN_HELL)
	var z := 0.15
	for s: float in [-1.0, 1.0]:  # Zange
		var o := Vector3(-0.95, 1.95, z)
		f.rohr("matt", [o + Vector3(s * 0.05, 0.02, 0), o + Vector3(s * 0.07, -0.3, 0), o + Vector3(s * 0.008, -0.5, 0.012 * s), o + Vector3(-s * 0.075, -0.6, 0), o + Vector3(-s * 0.012, -0.72, 0)], [0.016, 0.016, 0.022, 0.02, 0.012], 5, EISEN_HELL, EISEN)
	var o := Vector3(-0.35, 1.95, z)  # Säge
	_klotz(o + Vector3(-0.05, -0.2, -0.025), o + Vector3(0.05, 0.03, 0.025), HOLZ.lightened(0.15), 0.015)
	_klotz(o + Vector3(-0.06, -0.85, -0.007), o + Vector3(0.05, -0.19, 0.007), EISEN_HELL, 0.003)
	for k in 9:
		var y := -0.24 - k * 0.067
		f.platt("matt", PackedVector3Array([o + Vector3(0.049, y, 0.004), o + Vector3(0.049, y - 0.06, 0.004), o + Vector3(0.085, y - 0.03, 0.004)]), Vector3.BACK, EISEN_HELL.lightened(0.1))
	o = Vector3(0.25, 1.95, z)  # Brandeisen
	f.rohr("matt", [o + Vector3(0, 0.03, 0), o + Vector3(0, -0.2, 0)], [0.026, 0.026], 6, HOLZ.lightened(0.15), HOLZ)
	f.rohr("matt", [o + Vector3(0, -0.2, 0), o + Vector3(0, -0.78, 0)], [0.012, 0.012], 5, EISEN, EISEN_HELL)
	_klotz(o + Vector3(-0.08, -0.84, -0.03), o + Vector3(0.08, -0.78, 0.03), Color("d8542a"), 0.01)
	o = Vector3(0.85, 1.95, z)  # Morgenstern
	f.rohr("matt", [o + Vector3(0, 0.03, 0), o + Vector3(0, -0.4, 0)], [0.022, 0.026], 6, HOLZ.lightened(0.15), HOLZ)
	_glieder(o + Vector3(0, -0.62, 0), o + Vector3(0, -0.4, 0))
	var m := o + Vector3(0, -0.71, 0.0)
	f.stein("matt", m - Vector3.ONE * 0.085, m + Vector3.ONE * 0.085, EISEN, EISEN_HELL, 0.0, 6, 0.045)
	for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.DOWN, Vector3(0.7, -0.7, 0), Vector3(-0.7, -0.7, 0), Vector3(0.7, 0.7, 0), Vector3(-0.7, 0.7, 0)]:
		f.rohr("matt", [m + d * 0.06, m + d * 0.15], [0.022, 0.002], 5, EISEN_HELL, EISEN_HELL.lightened(0.2))


## Runder Schild vor zwei gekreuzten Schwertern
func _schild(t: Transform3D, rot: bool) -> void:
	for s: float in [-1.0, 1.0]:
		f.lage = t * Transform3D(Basis(Vector3.BACK, s * 0.85), Vector3(0, 0, 0.08 + s * 0.012))
		_klotz(Vector3(-0.045, -0.42, -0.008), Vector3(0.045, 0.62, 0.008), EISEN_HELL.lightened(0.15), 0.004)
		f.platt("matt", PackedVector3Array([Vector3(-0.045, 0.615, 0.0), Vector3(0.045, 0.615, 0.0), Vector3(0, 0.75, 0.0)]), Vector3.BACK, EISEN_HELL.lightened(0.15))
		_klotz(Vector3(-0.12, -0.47, -0.022), Vector3(0.12, -0.42, 0.022), BRONZE, 0.01)
		_klotz(Vector3(-0.024, -0.64, -0.02), Vector3(0.024, -0.47, 0.02), HOLZ, 0.01)
		f.stein("matt", Vector3(-0.042, -0.72, -0.035), Vector3(0.042, -0.63, 0.035), BRONZE, BRONZE.lightened(0.2), 0.0, 4, 0.02)
	f.lage = t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.105))
	var c := ROT if rot else Color("35568a")
	f.dreh("matt", [Vector2(0.43, 0.0), Vector2(0.44, 0.035), Vector2(0.37, 0.045), Vector2(0.36, 0.04), Vector2(0.13, 0.065), Vector2(0.125, 0.075), Vector2(0.09, 0.11), Vector2(0.0, 0.125)], 14, [BRONZE.darkened(0.2), BRONZE, c.darkened(0.25), c, c.lightened(0.06), BRONZE, BRONZE.lightened(0.15)])
	f.lage = t


## Kette mit Fleischerhaken, endet hoch über den Köpfen
func _haken(o: Vector3) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), o)
	_glieder(Vector3(0, -1.35, 0), Vector3.ZERO, 1.6)
	f.rohr("matt", [Vector3(0, -1.33, 0), Vector3(0, -1.55, 0), Vector3(0.05, -1.68, 0), Vector3(0.14, -1.7, 0), Vector3(0.2, -1.62, 0), Vector3(0.19, -1.52, 0)], [0.02, 0.022, 0.024, 0.022, 0.016, 0.002], 6, EISEN_HELL, EISEN_HELL)


func _knochen_haufen(t: Transform3D) -> void:
	f.lage = t
	for q: Array in [[-0.2, 0.03, 0.14, 0.24, 0.05, 0.22], [-0.1, 0.07, 0.24, 0.18, 0.04, 0.08], [0.02, 0.03, 0.27, 0.3, 0.03, 0.16]]:
		_bein(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), 0.021)
	_schaedel(Transform3D(Basis(Vector3.UP, f.z(-0.5, 0.5)) * Basis(Vector3.RIGHT, -0.12), Vector3(0.0, 0.14, 0.17)), 1.05)
	_schaedel(Transform3D(Basis(Vector3.UP, f.z(0.4, 1.0)) * Basis(Vector3.BACK, 0.5), Vector3(-0.24, 0.09, 0.15)), 0.95)


## Spinnennetz quer in einer Ecke. a und b zeigen von der Ecke an den Wänden entlang.
func _netz(o: Vector3, a: Vector3, b: Vector3) -> void:
	f.lage = Transform3D.IDENTITY
	var c := Color("b9b2c4")
	var strahl := []
	for k in 6:
		var t := k / 5.0
		var d := (a * (1.0 - t) + b * t).normalized() * lerpf(0.85, 0.62, sin(PI * t)) - Vector3(0, 0.32 + 0.12 * sin(PI * t), 0)
		strahl.append(d)
		_faden(o, o + d, 0.006, c)
	for r: float in [0.35, 0.6, 0.85]:
		for k in 5:
			var p: Vector3 = o + strahl[k] * r
			var q: Vector3 = o + strahl[k + 1] * r
			var m: Vector3 = (p + q) * 0.5 + (o - (p + q) * 0.5) * 0.1
			_faden(p, m, 0.004, c)
			_faden(m, q, 0.004, c)


func _faden(a: Vector3, b: Vector3, r: float, c: Color) -> void:
	f.rohr("matt", [a, b], [r, r], 3, c, c)
