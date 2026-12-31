class_name Flagge
extends Node3D
## Flagge zum Erobern und Halten: Tuch an einem Querholz, der Mast steckt in einem Haufen Bruchsteine.
## Alles ist echte Form, auch die Zeichen auf dem Tuch sind aufgenähte Stücke. Keine Bilder, keine Linien.
##   NIEMAND  das Tuch ist eingerollt und ungefärbt
##   ICH      blaugrün mit Lorbeerkranz
##   GEGNER   ziegelrot mit gekreuzten Schwertern
## anteil 0 bis 1: so weit ist das Tuch entrollt, also auch der Stand der Eroberung.

enum {NIEMAND, ICH, GEGNER}

const TUCH: Array[Color] = [Color("d9c6a0"), Color("2f6b75"), Color("9c3f2c")]
const SAUM: Array[Color] = [Color("b79c74"), Color("1f4853"), Color("6c2821")]
const ZEICHEN := Color("ecdfc4")
const HOLZ := Color("6f452c")
const HOLZ_HELL := Color("9a6a44")
const SEIL := Color("c2a273")
const STEINE: Array[Color] = [Color("a9a6ad"), Color("c9b896"), Color("948b92")]
const STEIN_OBEN := Color("e6e0d6")
const HOCH := 3.95  # Höhe des Querholzes
const HALB := 0.78  # halbe Breite des Tuchs
const LANG := 2.05
const STUFEN := 12  # so fein entrollt sich das Tuch im Spiel
const GROESSE := 0.88  # alle Maße hier gelten vor dem Verkleinern
const VORN := 0.13  # Querholz und Tuch hängen vor dem Mast

var f := Form.new()
var _voll := 1.0
var _lang := LANG


var _staende := {}  # Vector2i(wem, Stufe) -> Knoten mit Tuch und Wimpel
var _jetzt: Node3D


## Eine feste Flagge, etwa für Bilder
static func neu(wem: int, anteil := 1.0, saat := 3) -> Node3D:
	var n := new()
	n._gestell(saat)
	n._stand(wem, clampf(anteil, 0.0, 1.0) if wem != NIEMAND else 0.0).visible = true
	n.f = null
	return n


## Flagge fürs Spiel: alle Stände sind vorab gebaut, stelle() blendet nur um. Vor dem Rundenstart erzeugen.
static func fuers_spiel(saat := 3) -> Node3D:
	var n := new()
	n._gestell(saat)
	n._staende[Vector2i(NIEMAND, 0)] = n._stand(NIEMAND, 0.0)
	for wem: int in [ICH, GEGNER]:
		for i in STUFEN + 1:
			n._staende[Vector2i(wem, i)] = n._stand(wem, float(i) / STUFEN)
	n.f = null
	n.stelle(NIEMAND, 0.0)
	return n


## wem: NIEMAND, ICH oder GEGNER, aus Sicht dessen, der zuschaut. anteil: 0 eingerollt, 1 ganz erobert
func stelle(wem: int, anteil: float) -> void:
	var stufe := 0 if wem == NIEMAND else floori(clampf(anteil, 0.0, 1.0) * STUFEN + 0.001)
	var neuer: Node3D = _staende[Vector2i(wem, stufe)]
	if neuer == _jetzt:
		return
	if _jetzt:
		_jetzt.visible = false
	neuer.visible = true
	_jetzt = neuer


func _gestell(saat: int) -> void:
	f.wuerfel.seed = saat
	_sockel()
	_mast()
	_netze(self)


func _stand(wem: int, anteil: float) -> Node3D:
	f = Form.new()
	f.wuerfel.seed = 7
	_voll = anteil
	_lang = lerpf(0.13, LANG, anteil)
	_tuch(wem)
	if anteil < 0.97:
		_rolle(wem)
	_wimpel(wem)
	var k := Node3D.new()
	k.visible = false
	add_child(k)
	_netze(k)
	return k


func _netze(an: Node3D) -> void:
	var n: Dictionary = f.netze()
	for id: String in n:
		var m := MeshInstance3D.new()
		m.name = id
		m.mesh = n[id]
		m.scale = Vector3.ONE * GROESSE
		m.material_override = Neubild.werk(id)
		an.add_child(m)


# --- Sockel ---

func _sockel() -> void:
	for ring: Array in [[8, 0.60, 0.30, 0.44, 0.40], [5, 0.29, 0.56, 0.74, 0.34]]:  # Zahl, Abstand, Höhe von bis, Breite
		var w := f.z(0, 1)
		for k in int(ring[0]):
			var g := f.z(0.84, 1.2)
			w += TAU / ring[0] * f.z(0.93, 1.07)
			var o := Vector3(cos(w), 0, sin(w)) * (ring[1] as float) * f.z(0.93, 1.08)
			var b := Basis(Vector3.UP, -w + PI * 0.5 + f.z(-0.25, 0.25)) * Basis(Vector3.RIGHT, f.z(0.08, 0.26)) * Basis(Vector3.BACK, f.z(-0.12, 0.12))
			f.lage = Transform3D(b, o - Vector3(0, 0.1, 0))
			var h: float = f.z(ring[2], ring[3]) + 0.1
			var t: float = ring[4] * g * 0.5
			f.stein("matt", Vector3(-t * 1.18, 0, -t * 0.8), Vector3(t * 1.18, h, t * 0.8), STEINE[f.wuerfel.randi() % 3].darkened(f.z(0, 0.1)), STEIN_OBEN.darkened(f.z(0.02, 0.12)), 0.16, 6, 0.024)
	for k in 5:  # abgebröckelte Brocken
		var w := k * 1.31 + f.z(0, 0.6)
		var g := f.z(0.06, 0.11)
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), Vector3(cos(w), 0, sin(w)) * f.z(0.86, 1.0) - Vector3(0, 0.03, 0))
		f.stein("matt", Vector3(-g * 1.3, 0, -g), Vector3(g * 1.3, g * 1.5, g), STEINE[k % 3], STEIN_OBEN.darkened(0.08), 0.2, 5, 0.012)
	for k in 9:
		var w := k * 0.72 + f.z(0, 0.4)
		f.lage = Transform3D(Basis.IDENTITY, Vector3(cos(w), 0, sin(w)) * f.z(0.78, 0.92))
		f.grasbueschel("blatt", Vector3.ZERO, 7, f.z(0.16, 0.3), 0.09, Color("6d7f33"), Color("b3bf56"))
	f.lage = Transform3D.IDENTITY
	for k in 3:  # Keile halten den Mast
		var w := k * TAU / 3.0 + 0.5
		var r := Vector3(cos(w), 0, sin(w))
		f.balken("matt", r * 0.12 + Vector3(0, 0.45, 0), r * 0.17 + Vector3(0, f.z(0.82, 0.92), 0), 0.09, 0.05, HOLZ_HELL.darkened(0.1), r)


# --- Holz ---

## Grob behauener Stamm: krumm, mit ungleichen Beilflächen, Trockenrissen und Aststümpfen. Alles ist Form, jede Fläche hat ihre eigene Normale.
func _stamm(a: Vector3, b: Vector3, r0: float, r1: float, krumm: float, aeste: Array, risse: int) -> void:
	var w := RandomNumberGenerator.new()  # eigener Würfel, damit Änderungen am Holz den Sockel nicht verschieben
	w.seed = 40 + risse
	var lang := a.distance_to(b)
	var d := (b - a) / lang
	var x := d.cross(Vector3(0.3, 0.2, 1.0)).normalized()
	var y := d.cross(x)
	var p1 := w.randf() * TAU
	var p2 := w.randf() * TAU
	var spalten := []  # [Winkel, Riss oder -1]
	var spalt := []  # [Winkel, von, bis, Tiefe, halbe Breite als Winkel]
	for i in risse:
		var m := w.randf_range(0.12, 0.88)
		var h := w.randf_range(0.22, 0.55) / lang
		spalt.append([TAU * (i + w.randf_range(0.2, 0.8)) / risse, m - h, m + h, w.randf_range(0.36, 0.5), w.randf_range(0.1, 0.15)])
		for s: float in [-1.0, 0.0, 1.0]:
			spalten.append([spalt[i][0] + s * spalt[i][4], i if s == 0.0 else -1])
	var seiten := 9
	for k in seiten:
		var v := TAU * (k + w.randf_range(-0.28, 0.28)) / seiten
		if spalt.all(func(r: Array) -> bool: return absf(wrapf(v - r[0], -PI, PI)) > r[4] + 0.12):
			spalten.append([fposmod(v, TAU), -1])
	spalten.sort_custom(func(l: Array, r: Array) -> bool: return l[0] < r[0])
	var n := maxi(6, int(lang * 3.8))
	var ringe := []
	var mitte := func(t: float) -> Vector3: return a.lerp(b, t) + (x * (sin(t * 5.1 + p1) + 0.35 * sin(t * 13.0 + p2)) + y * sin(t * 6.7 + p2)) * krumm * sin(PI * t)
	for i in n + 1:
		var ring := []
		for e: Array in spalten:
			var t := clampf((i + (w.randf_range(-0.36, 0.36) if i > 0 and i < n else 0.0)) / n, 0.0, 1.0)
			var v: float = e[0] + t * lang * 0.16  # leichter Drehwuchs
			var r := lerpf(r0, r1, t) * (1.0 + 0.1 * sin(e[0] * 2.0 + p1 + t * 3.0) + 0.05 * sin(t * 15.0 + p2) + w.randf_range(-0.09, 0.09))
			var tief := 0.0
			if e[1] >= 0:
				var q: Array = spalt[e[1]]
				tief = smoothstep(0.0, 0.3, minf(t - q[1], q[2] - t) / (q[2] - q[1]))
				r *= 1.0 - q[3] * tief
			ring.append([mitte.call(t) + (x * cos(v) + y * sin(v)) * r, tief])
		ringe.append(ring)
	var zahl := spalten.size()
	for i in n:
		var c := mitte.call((i + 0.5) / n) as Vector3
		for k in zahl:
			var l := (k + 1) % zahl
			var e := [ringe[i][k], ringe[i][l], ringe[i + 1][l], ringe[i + 1][k]]
			var ton := HOLZ.lerp(HOLZ_HELL, clampf(0.45 + 0.14 * sin(k * 2.4 + p1) + w.randf_range(-0.11, 0.11), 0.0, 1.0))
			for z: Array in ([[0, 1, 2], [0, 2, 3]] if (i + k) % 2 else [[0, 1, 3], [1, 2, 3]]):
				var q := [e[z[0]], e[z[1]], e[z[2]]]
				var nn: Vector3 = (q[1][0] - q[0][0]).cross(q[2][0] - q[0][0]).normalized()
				if nn.dot((q[0][0] + q[1][0] + q[2][0]) / 3.0 - c) < 0.0:
					nn = -nn
				var f3 := []
				for h: Array in q:
					f3.append(ton.lerp(Neubild.RISS, 0.7 * h[1]))
				f.tri("matt", q[0][0], q[1][0], q[2][0], nn, nn, nn, f3[0], f3[1], f3[2])
	for s in 2:  # helle Schnittflächen
		var q := PackedVector3Array([mitte.call(float(s))])
		for k in zahl + 1:
			q.append(ringe[n if s else 0][k % zahl][0])
		f.platt("matt", q, d if s else -d, HOLZ_HELL.lightened(0.25))
	for e: Array in aeste:  # abgesägte Äste: [Stelle, Winkel, Länge, Dicke]
		var r := lerpf(r0, r1, e[0])
		var hin := (x * cos(e[1]) + y * sin(e[1]) + d * 0.55).normalized()
		var o: Vector3 = mitte.call(e[0])
		_stumpf(o + hin * r * 0.35, hin, r + e[2], e[3], w)


func _stumpf(o: Vector3, d: Vector3, lang: float, dick: float, w: RandomNumberGenerator) -> void:
	const S := 8
	var x := d.cross(Vector3(0.3, 0.9, 0.2)).normalized()
	var y := d.cross(x)
	var ringe := []
	for q: Array in [[0.0, 1.75], [0.55, 1.15], [1.0, 0.92]]:  # unten breit, wächst aus dem Stamm
		var ring := []
		for k in S:
			var v := TAU * (k + w.randf_range(-0.2, 0.2)) / S
			ring.append(o + d * lang * q[0] + (x * cos(v) + y * sin(v)) * dick * q[1] * w.randf_range(0.88, 1.1) + d * (0.16 * dick * cos(v) if q[0] == 1.0 else 0.0))
		ringe.append(ring)
	for i in 2:
		for k in S:
			var l := (k + 1) % S
			var p := [ringe[i][k], ringe[i][l], ringe[i + 1][l], ringe[i + 1][k]]
			var c := HOLZ.lerp(HOLZ_HELL, w.randf_range(0.3, 0.5))
			for z: Array in [[0, 1, 2], [0, 2, 3]]:
				var nn: Vector3 = (p[z[1]] - p[z[0]]).cross(p[z[2]] - p[z[0]]).normalized()
				if nn.dot(p[z[0]] - o - d * d.dot(p[z[0]] - o)) < 0.0:
					nn = -nn
				f.tri("matt", p[z[0]], p[z[1]], p[z[2]], nn, nn, nn, c, c, c)
	f.platt("matt", PackedVector3Array(ringe[2]), d, HOLZ_HELL.lightened(0.28))


## Gedrehte Schnur: drei Stränge winden sich umeinander, mal dicker, mal dünner, am Ende franst sie aus
func _seil(punkte: Array, dick := 0.017, fransen := false) -> void:
	var w := RandomNumberGenerator.new()
	w.seed = hash(punkte[0])
	var weg := []
	for i in punkte.size() - 1:
		var n := maxi(1, roundi((punkte[i] as Vector3).distance_to(punkte[i + 1]) / (dick * 1.3)))
		for k in n:
			weg.append((punkte[i] as Vector3).lerp(punkte[i + 1], float(k) / n))
	weg.append(punkte[-1])
	var x := Vector3.ZERO
	var ringe := []
	for i in weg.size():
		var d: Vector3 = (weg[mini(i + 1, weg.size() - 1)] - weg[maxi(i - 1, 0)]).normalized()
		x = (x - d * x.dot(d)).normalized() if i else d.cross(Vector3(0.31, 0.52, 0.8)).normalized()
		var y := d.cross(x)
		var ring := []
		var g := dick * w.randf_range(0.95, 1.07)
		for k in 6:
			var v := TAU * k / 6.0 + i * 0.42
			ring.append(weg[i] + (x * cos(v) + y * sin(v)) * g * (1.14 if k % 2 else 0.88))
		ringe.append(ring)
	for i in ringe.size() - 1:
		for k in 6:
			var l := (k + 1) % 6
			var e := [ringe[i][k], ringe[i][l], ringe[i + 1][l], ringe[i + 1][k]]
			var t := SEIL
			var tief := t.darkened(0.16)
			var q := [t if k % 2 else tief, tief if k % 2 else t, tief if k % 2 else t, t if k % 2 else tief]
			for z: Array in [[0, 1, 2], [0, 2, 3]]:
				var nn: Vector3 = (e[z[1]] - e[z[0]]).cross(e[z[2]] - e[z[0]]).normalized()
				if nn.dot((e[0] + e[1] + e[2] + e[3]) * 0.25 - (weg[i] + weg[i + 1]) * 0.5) < 0.0:
					nn = -nn
				f.tri("matt", e[z[0]], e[z[1]], e[z[2]], nn, nn, nn, q[z[0]], q[z[1]], q[z[2]])
	for s: int in ([0, 1] if fransen else []):
		var o: Vector3 = weg[-1] if s else weg[0]
		var d: Vector3 = (o - (weg[-2] if s else weg[1])).normalized()
		for k in 3:
			var hin := (d + Vector3(w.randf_range(-0.6, 0.6), w.randf_range(-0.6, 0.3), w.randf_range(-0.6, 0.6))).normalized()
			f.balken("matt", o - d * 0.01, o + hin * w.randf_range(0.03, 0.06), dick * 0.6, dick * 0.6, SEIL.darkened(0.1), Vector3(0.2, 0.3, 0.9), 0.001)


## Seilwicklung um m, Achse d
func _wicklung(m: Vector3, d: Vector3, r: float, runden: float, steig := 0.03) -> void:
	var x := d.cross(Vector3(0.1, 0.3, 1.0)).normalized()
	var y := d.cross(x)
	var p := []
	for i in int(runden * 14) + 1:
		var w := TAU * i / 14.0
		var lose := 1.0 + 0.035 * sin(i * 0.9 + m.x * 9.0) + 0.03 * sin(i * 0.37)
		p.append(m + d * (steig * (i / 14.0 - runden * 0.5) + 0.006 * sin(i * 0.53 + m.y)) + (x * cos(w) + y * sin(w)) * r * lose)
	var raus: Vector3 = (p[-1] - m - d * d.dot(p[-1] - m)).normalized()
	p.append(p[-1] + raus * 0.02 + Vector3(0, -0.03, 0))
	p.append(p[-1] + raus * 0.012 + Vector3(0, -0.06, 0))
	_seil(p, 0.021, true)


func _mast() -> void:
	_stamm(Vector3(0.02, 0.1, 0), Vector3(-0.03, HOCH + 0.36, 0), 0.108, 0.066, 0.05, [[0.33, 0.4, 0.07, 0.034], [0.43, 2.9, 0.05, 0.028], [0.7, 5.2, 0.06, 0.026]], 4)
	_stamm(Vector3(-HALB - 0.2, HOCH - 0.03, VORN), Vector3(HALB + 0.18, HOCH + 0.035, VORN), 0.052, 0.042, 0.014, [], 1)
	# Kreuzbund: hält das Querholz am Mast
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var p := []
			for i in 15:
				var w := TAU * i / 14.0
				var v := (k - 0.5) * 0.046
				p.append(Vector3(cos(w) * 0.105 + v, HOCH + s * cos(w) * 0.105 - s * v, 0.065 + sin(w) * 0.145))
			_seil(p, 0.019)
	_wicklung(Vector3(0.01, 1.02, 0), Vector3.UP, 0.118, 3.0, 0.042)
	_spitze(Vector3(-0.03, HOCH + 0.34, 0))


## Speerspitze aus dunkler Bronze, von Hand geschmiedet: Hammerflächen, schiefe Tülle, Scharten in der Schneide
func _spitze(o: Vector3) -> void:
	var w := RandomNumberGenerator.new()
	w.seed = 5
	var br := Color("7d6242")
	f.lage = Transform3D(Basis(Vector3.BACK, 0.035), o)
	var ringe := []
	for q: Vector2 in [Vector2(0.084, 0), Vector2(0.09, 0.045), Vector2(0.076, 0.06), Vector2(0.06, 0.13), Vector2(0.036, 0.22)]:
		var ring := []
		for k in 7:
			var v := TAU * (k + w.randf_range(-0.15, 0.15)) / 7.0
			ring.append(Vector3(cos(v), 0, sin(v)) * q.x * w.randf_range(0.95, 1.05) + Vector3.UP * (q.y + w.randf_range(-0.008, 0.008)))
		ringe.append(ring)
	for i in ringe.size() - 1:
		for k in 7:
			var l := (k + 1) % 7
			_blech([ringe[i][k], ringe[i][l], ringe[i + 1][l]], w, br, Vector3(0, ringe[i][k].y, 0))
			_blech([ringe[i][k], ringe[i + 1][l], ringe[i + 1][k]], w, br, Vector3(0, ringe[i][k].y, 0))
	# Blatt: Schneide links und rechts verschieden, dazwischen Grat und eingedellte Flächen
	var rand := [
		[Vector2(0.03, 0.17), Vector2(0.1, 0.275), Vector2(0.078, 0.31), Vector2(0.09, 0.345), Vector2(0.004, 0.6)],
		[Vector2(0.03, 0.17), Vector2(0.092, 0.25), Vector2(0.1, 0.32), Vector2(0.066, 0.43), Vector2(0.004, 0.6)]]
	for sz: float in [-1.0, 1.0]:
		var grat := []
		for i in 5:
			var y: float = (rand[0][i].y + rand[1][i].y) * 0.5
			grat.append(Vector3(0.006 * sin(i * 2.1), y, sz * lerpf(0.036, 0.004, i / 4.0) * w.randf_range(0.94, 1.06)))
		for h in 2:
			var sx := 1.0 if h else -1.0
			var delle := []
			for i in 5:
				var r2: Vector2 = rand[h][i]
				delle.append(Vector3(sx * r2.x * w.randf_range(0.55, 0.64), r2.y, sz * lerpf(0.021, 0.002, i / 4.0) * w.randf_range(0.85, 1.12)))
			for i in 4:
				var a := Vector3(sx * rand[h][i].x, rand[h][i].y, 0)
				var b := Vector3(sx * rand[h][i + 1].x, rand[h][i + 1].y, 0)
				var innen := Vector3(0, a.y, -sz)
				for q: Array in [[grat[i], grat[i + 1], delle[i + 1]], [grat[i], delle[i + 1], delle[i]]]:
					_blech(q, w, br, innen)
				for q: Array in [[delle[i], delle[i + 1], b], [delle[i], b, a]]:
					_blech(q, w, br.lightened(0.26), innen)
	for v: float in [0.5, 3.4]:  # Nieten
		f.stein("matt", Vector3(cos(v) * 0.08 - 0.014, 0.012, sin(v) * 0.08 - 0.014), Vector3(cos(v) * 0.08 + 0.014, 0.04, sin(v) * 0.08 + 0.014), br.darkened(0.25), br, 0.2, 3, 0.004)
	f.lage = Transform3D.IDENTITY


func _blech(p: Array, w: RandomNumberGenerator, c: Color, innen: Vector3) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if n.dot((p[0] + p[1] + p[2]) / 3.0 - innen) < 0.0:
		n = -n
	var t := c.darkened(w.randf_range(0, 0.035))
	f.tri("matt", p[0], p[1], p[2], n, n, n, t, t, t)


# --- Tuch ---

## Punkt auf dem Tuch: u quer von -1 bis 1, v Meter unter dem Querholz
func _auf(u: float, v: float, vor := 0.0) -> Vector3:
	var t := v / LANG
	var falte := (0.026 + 0.062 * t) * sin(u * 5.4 + 0.7 + t * 1.3) + (0.012 + 0.024 * t) * sin(u * 11.5 + 2.0 - t * 1.8)
	var bauch := 0.17 * sin(t * 2.5) * (1.0 - 0.3 * u * u) + 0.035 * sin(t * 6.0 + u * 1.5) * t
	var p := Vector3(u * HALB * (1.0 - 0.07 * sin(t * PI * 0.85)) + 0.05 * t * sin(t * 3.0) + 0.022 * u * sin(t * 7.0 + u), HOCH - 0.05 - v - 0.022 * cos(u * 12.0) * (1.0 - t) + u * 0.035, VORN + falte + bauch)
	return p + _senk(u, v) * vor if vor != 0.0 else p


func _senk(u: float, v: float) -> Vector3:
	return (_auf(u + 0.01, v) - _auf(u - 0.01, v)).cross(_auf(u, v - 0.01) - _auf(u, v + 0.01)).normalized()


## Untere Kante: ungleiche, ausgefranste Zungen
func _ende(u: float) -> float:
	const K: Array[Vector2] = [Vector2(-1, 0.1), Vector2(-0.78, 0.2), Vector2(-0.52, 0.0), Vector2(-0.46, 0.06), Vector2(-0.2, 0.33), Vector2(0.02, 0.13), Vector2(0.09, -0.12), Vector2(0.3, 0.19), Vector2(0.37, 0.22), Vector2(0.55, 0.05), Vector2(0.8, 0.27), Vector2(1, -0.03)]
	if _voll < 0.97:
		return _lang
	for i in K.size() - 1:
		if u <= K[i + 1].x:
			return _lang + lerpf(K[i].y, K[i + 1].y, (u - K[i].x) / (K[i + 1].x - K[i].x))
	return _lang + K[-1].y


func _tuch(wem: int) -> void:
	var c := TUCH[wem]
	var spalten := [-1.0, -0.78, -0.52, -0.46, -0.2, 0.02, 0.09, 0.3, 0.37, 0.55, 0.8, 1.0, -0.88, 0.88]
	for i in 33:
		var u := -1.0 + i / 16.0
		if spalten.all(func(s: float) -> bool: return absf(s - u) > 0.025):
			spalten.append(u)
	spalten.sort()
	var zeilen := maxi(2, int(_lang * 14))
	const D := 0.011
	for i in spalten.size() - 1:
		var u0: float = spalten[i]
		var u1: float = spalten[i + 1]
		var rand := u1 <= -0.875 or u0 >= 0.875
		for j in zeilen + 1:
			var ecke := []
			for e: Array in [[u0, j], [u1, j], [u1, j + 1], [u0, j + 1]]:
				var l := _ende(e[0])
				var unten := minf(0.1, l * 0.3)
				ecke.append(Vector2(e[0], l if e[1] > zeilen else (l - unten) * e[1] / zeilen))
			var saum := rand or (j == zeilen and _voll >= 0.97)
			for lage: Array in [[1.0, false], [-1.0, false], [1.0, true], [-1.0, true]]:  # der Saum ist über das Tuch genäht
				if lage[1] and not saum:
					continue
				var s: float = lage[0]
				var p := []
				var n := []
				var q := []
				for e: Vector2 in ecke:
					var nn := _senk(e.x, e.y)
					p.append(_auf(e.x, e.y) + nn * s * (D + (0.007 if lage[1] else 0.0)))
					n.append(nn * s)
					var ton := SAUM[wem] if lage[1] else c.lerp(SAUM[wem], 0.32 * smoothstep(0.35, 1.0, e.y / LANG))
					q.append(ton.darkened(0.1) if s < 0.0 else ton)
				f.tri("matt", p[0], p[1], p[2], n[0], n[1], n[2], q[0], q[1], q[2])
				f.tri("matt", p[0], p[2], p[3], n[0], n[2], n[3], q[0], q[2], q[3])
			if j == zeilen:
				_kante(ecke[3], ecke[2], D + 0.007, SAUM[wem], Vector3.DOWN)
			if i == 0:
				_kante(ecke[0], ecke[3], D + 0.007, SAUM[wem], Vector3.LEFT)
			if i == spalten.size() - 2:
				_kante(ecke[1], ecke[2], D + 0.007, SAUM[wem], Vector3.RIGHT)
	for k in 6:  # Laschen um das Querholz
		var u := -0.9 + k * 0.36
		var m := Vector3(u * HALB, HOCH + 0.002 + u * 0.026, VORN)
		var b := f.z(0.05, 0.062)
		for i in 10:
			var w0 := -0.75 + i * (PI + 1.5) / 10.0
			var w1 := -0.75 + (i + 1) * (PI + 1.5) / 10.0
			var n0 := Vector3(0, sin(w0), cos(w0))
			var n1 := Vector3(0, sin(w1), cos(w1))
			var r := 0.074
			var x := Vector3(b, 0, 0)
			var t := SAUM[wem].lerp(c, 0.3)
			f.tri("matt", m + n0 * r - x, m + n0 * r + x, m + n1 * r + x, n0, n0, n1, t, t, t)
			f.tri("matt", m + n0 * r - x, m + n1 * r + x, m + n1 * r - x, n0, n1, n1, t, t, t)
			for s: float in [-1.0, 1.0]:
				f.platt("matt", PackedVector3Array([m + n0 * r + x * s, m + n1 * r + x * s, m + n1 * r * 0.7 + x * s, m + n0 * r * 0.7 + x * s]), Vector3(s, 0, 0), t.darkened(0.15))
	if _voll >= 0.97:
		for s: float in [1.0, -1.0]:
			if wem == ICH:
				_kranz(s)
			elif wem == GEGNER:
				_schwerter(s)


func _kante(a: Vector2, b: Vector2, d: float, c: Color, n: Vector3) -> void:
	var na := _senk(a.x, a.y) * d
	var nb := _senk(b.x, b.y) * d
	var pa := _auf(a.x, a.y)
	var pb := _auf(b.x, b.y)
	f.platt("matt", PackedVector3Array([pa + na, pb + nb, pb - nb, pa - na]), n, c.darkened(0.12))


## Aufgenähtes Stück entlang einer Achse. punkte: Vector3(x, y, halbe Breite) in Metern, y nach unten
func _stueck(punkte: Array, seite: float, c: Color, hoch := 0.03) -> void:
	var fein := []
	for i in punkte.size() - 1:
		var n := maxi(1, int(Vector2(punkte[i].x - punkte[i + 1].x, punkte[i].y - punkte[i + 1].y).length() / 0.05))
		for k in n:
			fein.append((punkte[i] as Vector3).lerp(punkte[i + 1], float(k) / n))
	fein.append(punkte[-1])
	var reihen := []
	for i in fein.size():
		var a: Vector3 = fein[maxi(i - 1, 0)]
		var b: Vector3 = fein[mini(i + 1, fein.size() - 1)]
		var q := Vector2(b.x - a.x, b.y - a.y).normalized().orthogonal()
		var r := []
		for k in 5:
			var o := Vector2(fein[i].x, fein[i].y) + q * (fein[i].z as float) * (k / 2.0 - 1.0)
			var u := o.x / HALB
			var n := _senk(u, o.y) * seite
			var gewoelbt := hoch if k in [1, 2, 3] else hoch * 0.72
			r.append([_auf(u, o.y) + n * gewoelbt, n, _auf(u, o.y)])
		reihen.append(r)
	for i in reihen.size() - 1:
		for k in 4:
			var e := [reihen[i][k], reihen[i][k + 1], reihen[i + 1][k + 1], reihen[i + 1][k]]
			f.tri("matt", e[0][0], e[1][0], e[2][0], e[0][1], e[1][1], e[2][1], c, c, c)
			f.tri("matt", e[0][0], e[2][0], e[3][0], e[0][1], e[2][1], e[3][1], c, c, c)
		for k: int in [0, 4]:
			var a: Array = reihen[i][k]
			var b: Array = reihen[i + 1][k]
			var raus: Vector3 = (a[0] - reihen[i][2][0]).normalized()
			if raus.length() < 0.5:
				raus = (b[0] - reihen[i + 1][2][0]).normalized()
			f.platt("matt", PackedVector3Array([a[0], b[0], b[2], a[2]]), raus, c.darkened(0.3))


func _kranz(s: float) -> void:
	const M := Vector2(0, 0.98)
	for h: float in [-1.0, 1.0]:
		var zweig := []
		for i in 13:
			var w := lerpf(-0.12, 2.62, i / 12.0)
			zweig.append(Vector3(h * sin(w) * 0.37, M.y + cos(w) * 0.42, 0.017))
		_stueck(zweig, s, ZEICHEN.darkened(0.12), 0.026)
		for i in 8:
			var w := lerpf(0.22, 2.6, i / 7.0)
			var o := Vector2(h * sin(w) * 0.37, M.y + cos(w) * 0.42)
			var lauf := Vector2(h * cos(w) * 0.37, -sin(w) * 0.42).normalized()
			for aussen: float in [-1.0, 1.0]:
				var hin := lauf.rotated(h * aussen * (0.78 + 0.12 * sin(i * 2.3)))
				var l := (0.2 if aussen > 0.0 else 0.155) * (1.0 - 0.035 * i) * (1.0 + 0.1 * sin(i * 3.1 + aussen))
				var p := []
				for q: Vector2 in [Vector2(0, 0.012), Vector2(0.25, 0.04), Vector2(0.5, 0.052), Vector2(0.78, 0.034), Vector2(1, 0.001)]:
					p.append(Vector3(o.x + hin.x * l * q.x, o.y + hin.y * l * q.x, q.y))
				_stueck(p, s, ZEICHEN if aussen > 0.0 else ZEICHEN.darkened(0.07), 0.031 + 0.002 * (i % 2))


func _schwerter(s: float) -> void:
	for h: float in [-1.0, 1.0]:
		var hin := Vector2(h * 0.62, -1.0).normalized()  # vom Knauf zur Spitze
		var o := Vector2(-h * 0.3, 1.48)
		var hoch := 0.03 + (0.012 if h > 0.0 else 0.0)
		var an := func(t: float, b: float) -> Vector3: return Vector3(o.x + hin.x * t, o.y + hin.y * t, b)
		_stueck([an.call(0.25, 0.058), an.call(0.45, 0.05), an.call(0.7, 0.062), an.call(0.88, 0.058), an.call(1.08, 0.001)], s, ZEICHEN.darkened(0.0 if h > 0.0 else 0.13), hoch)
		_stueck([an.call(0.05, 0.03), an.call(0.13, 0.038), an.call(0.22, 0.03)], s, ZEICHEN.darkened(0.16), hoch)
		_stueck([an.call(-0.05, 0.02), an.call(-0.01, 0.055), an.call(0.05, 0.03)], s, ZEICHEN, hoch + 0.003)
		var quer := hin.orthogonal()
		var m := o + hin * 0.24
		_stueck([Vector3(m.x - quer.x * 0.12, m.y - quer.y * 0.12, 0.022), Vector3(m.x, m.y, 0.034), Vector3(m.x + quer.x * 0.12, m.y + quer.y * 0.12, 0.022)], s, ZEICHEN.darkened(0.08), hoch + 0.004)


## Der noch eingerollte Teil: ein faltiger Wulst, von Schnüren zusammengehalten
func _rolle(wem: int) -> void:
	const S := 18
	const N := 40
	var dick := lerpf(0.135, 0.055, _voll)
	var ort := func(i: int, k: int) -> Vector3:
		var u := lerpf(-1.03, 1.03, float(i) / N)
		var w := TAU * k / S
		var eng := 1.0
		for m: float in [-0.68, -0.05, 0.6]:
			eng -= 0.34 * exp(-pow((u - m) * 13.0, 2.0))
		var r := dick * eng * (1.0 + 0.1 * sin(w * 3.0 + u * 5.0) + 0.07 * sin(w * 5.0 - u * 9.0) + 0.06 * sin(u * 11.0)) * (1.0 - 0.25 * pow(absf(u), 9.0))
		var m := _auf(u, _lang)
		m.y -= dick * 0.75 + 0.03 * sin(u * 5.0 + 1.0)
		m.z += 0.03
		return m + Vector3(0, sin(w) * r * 1.08, cos(w) * r)
	for i in N:
		for k in S:
			var e := []
			for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var p: Vector3 = ort.call(q[0], q[1])
				var n: Vector3 = (ort.call(q[0] + 1, q[1]) - ort.call(q[0] - 1, q[1])).cross(ort.call(q[0], q[1] + 1) - ort.call(q[0], q[1] - 1)).normalized()
				var raus := Vector3(0, sin(TAU * q[1] / S), cos(TAU * q[1] / S))
				e.append([p, n if n.dot(raus) > 0.0 else -n, TUCH[wem].lerp(SAUM[wem], 0.35 + 0.35 * sin(TAU * q[1] / S * 3.0 + q[0] * 0.25))])
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				f.tri("matt", e[t[0]][0], e[t[1]][0], e[t[2]][0], e[t[0]][1], e[t[1]][1], e[t[2]][1], e[t[0]][2], e[t[1]][2], e[t[2]][2])
	for i: int in [0, N]:
		var q := PackedVector3Array()
		for k in S:
			q.append(ort.call(i, k))
		f.platt("matt", q, Vector3.RIGHT if i else Vector3.LEFT, SAUM[wem])
	if _voll > 0.02:
		return
	for u: float in [-0.68, -0.05, 0.6]:
		var m := _auf(u, _lang)
		m.y -= dick * 0.75 + 0.03 * sin(u * 5.0 + 1.0)
		m.z += 0.03
		_wicklung(m, Vector3.RIGHT, dick * 0.76, 2.0, 0.034)
		var v := m + Vector3(0.01, -dick * 0.6, dick * 0.5)
		_seil([v, v + Vector3(0.03, -0.1, 0.03), v + Vector3(0.02, -0.24, 0.02)], 0.013, true)
		_seil([v, v + Vector3(-0.04, -0.08, 0.03), v + Vector3(-0.05, -0.18, 0.02)], 0.013, true)


## Schmales Band an der Mastspitze, quer zum Tuch: so sieht man auch von der Seite, wem die Flagge gehört
func _wimpel(wem: int) -> void:
	const N := 16
	const L := 1.05
	var ort := func(t: float, h: float) -> Vector3:
		var hoch := lerpf(0.13, 0.05, t)
		return Vector3(-0.03 + 0.09 * sin(t * 7.0) * t + 0.02, HOCH + 0.27 - 0.34 * t * t + 0.05 * sin(t * 8.0) * t + h * hoch, -0.05 - t * L)
	for i in N:
		var t0 := float(i) / N
		var t1 := float(i + 1) / N
		for s: float in [-1.0, 1.0]:
			var p := []
			var n := []
			for e: Array in [[t0, -1.0], [t1, -1.0], [t1, 1.0], [t0, 1.0]]:
				var q: Vector3 = ort.call(e[0], e[1])
				if i == N - 1 and e[0] == t1:  # gespaltenes Ende
					q = ort.call(t1 + 0.05 * e[1], e[1] * 1.3)
				var nn: Vector3 = (ort.call(e[0] + 0.01, 0.0) - ort.call(e[0] - 0.01, 0.0)).cross(Vector3.UP).normalized() * s
				p.append(q + nn * 0.007)
				n.append(nn)
			var c := TUCH[wem].lerp(SAUM[wem], 0.15 + 0.25 * t0)
			f.tri("matt", p[0], p[1], p[2], n[0], n[1], n[2], c, c, c)
			f.tri("matt", p[0], p[2], p[3], n[0], n[2], n[3], c, c, c)
		for h: float in [-1.0, 1.0]:
			var a: Vector3 = ort.call(t0, h)
			var b: Vector3 = ort.call(t1, h) if i < N - 1 else ort.call(t1 + 0.05 * h, h * 1.3)
			var x := Vector3(0.007, 0, 0)
			f.platt("matt", PackedVector3Array([a - x, b - x, b + x, a + x]), Vector3(0, h, 0), SAUM[wem])
	_wicklung(Vector3(-0.028, HOCH + 0.27, 0), Vector3.UP, 0.082, 2.0, 0.042)
