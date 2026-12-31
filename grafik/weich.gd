class_name Weich
extends RefCounted
## Baut weiche Körper für Hände und Figuren: Schläuche aus Ringen, deren Schnitt zwischen Kreis und Kasten liegt.
## So bleiben klare Flächen, aber ohne harte Kanten. Farbe steckt in den Ecken, Deckkraft 0 heißt Spielerfarbe.

const TON := {
	"a": Color("fdf4e1"), "b": Color("e9dcc5"), "m": Color("dccbab"), "d": Color("2b2a28"), "s": Color("cbb996"),
	"h": Color("f5ecd9"), "t": Color("a3978a"), "x": Color(1, 1, 1, 0), "g": Color("6aa43f"), "k": Color("c98a3c")}

var lage := Transform3D.IDENTITY
var grob := false  # weniger Flächen für Körper, die man nur auf Abstand sieht
var stufen := 1  # Zwischenringe je Abschnitt
var gehauen := false  # versetzte Ringe und leicht verrückte Ecken: klare, unregelmäßige Flächen wie mit dem Meißel gehauen
var relief := Callable()  # (Ort) -> Meter nach außen: meißelt Muskeln, Falten und Mulden in die Haut statt etwas aufzusetzen
var _p := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


## Körper mit harten Kanten aus gleich großen Vielecken, wie gemeißelt. zu0, zu1: Deckel am Anfang und Ende
func block(ton: String, ringe: Array, zu0 := true, zu1 := true) -> void:
	var z: int = ringe[0].size()
	var m := Vector3.ZERO
	for r: Array in ringe:
		for v: Vector3 in r:
			m += v / float(z * ringe.size())
	var drei := []
	for i in ringe.size() - 1:
		for k in z:
			var l := (k + 1) % z
			drei.append([ringe[i][k], ringe[i][l], ringe[i + 1][l]])
			drei.append([ringe[i][k], ringe[i + 1][l], ringe[i + 1][k]])
	for d: Array in [[zu0, 0, 1], [zu1, -1, -1]]:
		if d[0]:
			var r: Array = ringe[d[1]]
			for k in range(1, z - 1):
				drei.append([r[0], r[k + 1], r[k]] if d[2] == 1 else [r[0], r[k], r[k + 1]])
	var volumen := 0.0
	for t: Array in drei:
		volumen += (t[0] - m).dot((t[1] - m).cross(t[2] - m))
	for t: Array in drei:
		var n: Vector3 = lage.basis * (t[1] - t[0]).cross(t[2] - t[0]) * signf(volumen)
		if n.length_squared() > 1e-16:
			flaeche(ton, PackedVector3Array([lage * t[0], lage * t[1], lage * t[2]]), n.normalized())


## Macht aus der glatten Haut gehauenen Stein: jede Fläche fängt das Licht etwas für sich, an ein paar Stellen ist ein Stück abgeplatzt
func meissel(kante: float, platzer: int, tief := 0.006) -> void:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = _p.size()
	var hell := []
	for i in _p.size():
		if _c[i].a > 0.5 and _c[i].r > 0.9:
			hell.append(i)
	var stelle := {}
	for q in (platzer if hell else 0):
		var e: int = hell[zufall.randi_range(0, hell.size() - 1)]
		var o := _p[e]
		var n := (_n[e] + Vector3(zufall.randf_range(-0.5, 0.5), zufall.randf_range(-0.5, 0.5), zufall.randf_range(-0.5, 0.5))).normalized()
		var d := o.dot(n) - tief
		for i in _p.size():
			if _c[i].a > 0.5 and _p[i].distance_to(o) < tief * 7.0 and _p[i].dot(n) > d and _n[i].dot(n) > 0.2:
				_p[i] -= n * (_p[i].dot(n) - d)
				stelle[i] = true
	var p := PackedVector3Array()
	var no := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for i in range(0, _i.size(), 3):
		var g := (_p[_i[i + 2]] - _p[_i[i]]).cross(_p[_i[i + 1]] - _p[_i[i]]).normalized()
		var ab: bool = stelle.has(_i[i]) and stelle.has(_i[i + 1]) and stelle.has(_i[i + 2])
		for k in 3:
			var j := _i[i + k]
			ix.append(p.size())
			p.append(_p[j])
			no.append(_n[j].lerp(g, 1.0 if ab else kante).normalized() if g != Vector3.ZERO else _n[j])
			c.append(TON["m"] if ab else _c[j])
	_p = p
	_n = no
	_c = c
	_i = ix


func netz() -> ArrayMesh:
	var f := []
	f.resize(Mesh.ARRAY_MAX)
	f[Mesh.ARRAY_VERTEX] = _p
	f[Mesh.ARRAY_NORMAL] = _n
	f[Mesh.ARRAY_COLOR] = _c
	f[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f)
	return m


## Ein Ring ist [Mitte, Halbachse, Halbachse, kantig, Falten, Tiefe]. kantig: 2 = Ellipse, 4 = fast Kasten.
## Falten sind freiwillig: so viele Stofffalten laufen um den Ring, so tief im Verhältnis zum Halbmesser.
## Haut über alle Ringe. rund0, rund1: Kuppe am Anfang und Ende, so hoch in Metern (0 = flacher Deckel, < 0 = offen)
func schlauch(ton: String, ringe: Array, seiten := 12, rund0 := 0.0, rund1 := 0.0) -> void:
	if gehauen:
		ringe = _dichter(ringe)
	elif grob and ringe[0].size() < 6:  # Falten brauchen ihre Ecken
		seiten = maxi(6, roundi(seiten * 0.36) * 2)
	var kuppe := [0.3, 0.8] if grob else [0.12, 0.45, 0.8]
	if gehauen:
		kuppe = [0.12, 0.35, 0.6, 0.82, 0.95]
	var alle := []
	if rund0 > 0.0:
		var r: Array = ringe[0]
		var d: Vector3 = (r[0] - ringe[1][0]).normalized()
		for w: float in kuppe:
			alle.append([r[0] + d * rund0 * sqrt(1.0 - w * w), r[1] * w, r[2] * w, r[3]])
	alle.append_array(ringe)
	if rund1 > 0.0:
		var r: Array = ringe[-1]
		var d: Vector3 = (r[0] - ringe[-2][0]).normalized()
		kuppe.reverse()
		for w: float in kuppe:
			alle.append([r[0] + d * rund1 * sqrt(1.0 - w * w), r[1] * w, r[2] * w, r[3]])
	var start := _p.size()
	var p := PackedVector3Array()
	var reihe := -1
	for r: Array in alle:
		reihe += 1
		var e: float = 2.0 / r[3]
		for k in seiten:
			var w := TAU * (k + (0.5 * (reihe % 2) if gehauen else 0.0)) / seiten
			var c := cos(w)
			var s := sin(w)
			if gehauen:  # gleichmäßig um den Schnitt verteilt, sonst liegen vorn in der Mitte zu wenige Ecken
				var weit: float = pow(pow(absf(c), r[3]) + pow(absf(s), r[3]), -1.0 / r[3])
				var tief: float = 1.0 + r[5] * cos(w * r[4]) if r.size() > 5 else 1.0
				p.append(lage * (r[0] + (r[1] * c + r[2] * s) * weit * tief))
				continue
			var f: float = 1.0 + r[5] * cos(w * r[4]) if r.size() > 5 else 1.0
			p.append(lage * (r[0] + r[1] * f * signf(c) * pow(absf(c), e) + r[2] * f * signf(s) * pow(absf(s), e)))
	if gehauen:
		p = _gemeisselt(p, seiten)
	var n := PackedVector3Array()
	n.resize(p.size())
	var ix := PackedInt32Array()
	# Dreht sich selbst nach außen: dafür zählt das Volumen
	for i in alle.size() - 1:
		for k in seiten:
			var l := (k + 1) % seiten
			var ecken := [[i * seiten + k, i * seiten + l, (i + 1) * seiten + l], [i * seiten + k, (i + 1) * seiten + l, (i + 1) * seiten + k]]
			if gehauen and i % 2 == 0:  # die Diagonale folgt dem Versatz
				ecken = [[i * seiten + k, i * seiten + l, (i + 1) * seiten + k], [i * seiten + l, (i + 1) * seiten + l, (i + 1) * seiten + k]]
			for q: Array in ecken:
				ix.append_array(PackedInt32Array(q))
	var volumen := 0.0
	var m := p[0]
	for i in range(0, ix.size(), 3):
		volumen += (p[ix[i]] - m).dot((p[ix[i + 1]] - m).cross(p[ix[i + 2]] - m))
	var innen := volumen > 0.0  # Godot zeichnet im Uhrzeigersinn
	for i in range(0, ix.size(), 3):
		if innen:
			var t := ix[i + 1]
			ix[i + 1] = ix[i + 2]
			ix[i + 2] = t
		var g := (p[ix[i + 2]] - p[ix[i]]).cross(p[ix[i + 1]] - p[ix[i]])
		for k in 3:
			n[ix[i + k]] += g
	for i in n.size():
		n[i] = n[i].normalized()
	_p.append_array(p)
	_n.append_array(n)
	for i in p.size():
		_c.append(TON[ton])
	for i in ix:
		_i.append(start + i)
	for z: Array in [[0, rund0, 1], [alle.size() - 1, rund1, -1]]:
		if z[1] < 0.0:
			continue
		var r: Array = alle[z[0]]
		var nach: Vector3 = ((r[0] - alle[z[0] + z[2]][0]) as Vector3).normalized()
		var rand := PackedVector3Array()
		for k in seiten:
			rand.append(p[z[0] * seiten + k])
		flaeche(ton, rand, (lage.basis * nach).normalized())


## Weiche Zwischenringe (Catmull-Rom über Mitte und beide Halbachsen)
func _dichter(ringe: Array) -> Array:
	var aus := []
	for i in ringe.size() - 1:
		var q := [ringe[maxi(i - 1, 0)], ringe[i], ringe[i + 1], ringe[mini(i + 2, ringe.size() - 1)]]
		for k in stufen:
			var u := float(k) / stufen
			var r: Array = (q[1] as Array).duplicate()
			for e in 3:
				r[e] = (q[1][e] as Vector3).cubic_interpolate(q[2][e], q[0][e], q[3][e], u)
			for e in range(3, r.size()):
				r[e] = q[1][e] if e == 4 else lerpf(q[1][e], q[2][e], u)
			aus.append(r)
	aus.append(ringe[-1])
	return aus


## Schiebt jede Ecke entlang der Richtung vom Kern der Form weg
func _gemeisselt(p: PackedVector3Array, seiten: int) -> PackedVector3Array:
	var aus := p.duplicate()
	for i in p.size() / seiten:
		var m := Vector3.ZERO
		for k in seiten:
			m += p[i * seiten + k] / seiten
		for k in seiten:
			var e := i * seiten + k
			var quer := p[i * seiten + (k + 1) % seiten] - p[i * seiten + (k + seiten - 1) % seiten]
			var laengs := p[mini(i + 1, p.size() / seiten - 1) * seiten + k] - p[maxi(i - 1, 0) * seiten + k]
			var n := quer.cross(laengs).normalized()
			if n.dot(p[e] - m) < 0.0:
				n = -n
			var ruck := 0.09 if i > 0 and i < p.size() / seiten - 1 else 0.0
			var h := sin(e * 12.9898 + p.size()) * 43758.5453
			var g := sin(e * 78.233 + p.size()) * 24634.6345
			aus[e] += quer * ruck * (h - floorf(h) - 0.5) + laengs * ruck * (g - floorf(g) - 0.5)
			if relief.is_valid():
				aus[e] += n * float(relief.call(p[e]))
	return aus


## Ebenes Vieleck, schon in der richtigen Lage
func flaeche(ton: String, rand: PackedVector3Array, n: Vector3) -> void:
	var start := _p.size()
	for v in rand:
		_p.append(v)
		_n.append(n)
		_c.append(TON[ton])
	var links := (rand[2] - rand[0]).cross(rand[1] - rand[0]).dot(n) < 0.0
	for k in range(1, rand.size() - 1):
		_i.append_array(PackedInt32Array([start, start + k + 1, start + k] if links else [start, start + k, start + k + 1]))


## Finger oder anderes Glied durch die Punkte, an jedem Gelenk weich gebogen.
## seite: Achse, um die es sich beugt. radien je Punkt, flach: Dicke zur Breite
func glied(ton: String, punkte: Array, radien: Array, seite: Vector3, seiten := 10, flach := 0.95, kantig := 2.6) -> void:
	var weg := [punkte[0]]
	var dick := [radien[0]]
	for i in range(1, punkte.size() - 1):
		var a: Vector3 = punkte[i - 1]
		var b: Vector3 = punkte[i]
		var c: Vector3 = punkte[i + 1]
		var z := minf(a.distance_to(b), b.distance_to(c)) * 0.42
		var ab := b + (a - b).normalized() * z
		var bc := b + (c - b).normalized() * z
		for u: float in ([0.15, 0.85] if grob else [0.0, 0.5, 1.0]):
			weg.append(ab.lerp(b, u).lerp(b.lerp(bc, u), u))
			dick.append(radien[i] * (0.96 if u != 0.5 else 1.05))
	weg.append(punkte[-1])
	dick.append(radien[-1])
	var ringe := []
	for i in weg.size():
		var t: Vector3 = (weg[mini(i + 1, weg.size() - 1)] - weg[maxi(i - 1, 0)]).normalized()
		var u := (seite - t * seite.dot(t)).normalized()
		ringe.append([weg[i], u * dick[i], t.cross(u) * dick[i] * flach, kantig])
	schlauch(ton, ringe, seiten, dick[0] * 0.8, dick[-1] * 0.85)


## Rundes Teil von a nach b, etwa Arm oder Stab. profil: [Lage 0 bis 1, Halbmesser quer, Halbmesser längs der Achse vorn]
func strang(ton: String, a: Vector3, b: Vector3, profil: Array, vorn: Vector3, seiten := 12, kantig := 2.3, rund0 := 0.0, rund1 := 0.0) -> void:
	var t := (b - a).normalized()
	var v := (vorn - t * vorn.dot(t)).normalized()
	var u := t.cross(v)
	var ringe := []
	for q: Array in profil:
		ringe.append([a.lerp(b, q[0]) + (v * q[3] if q.size() > 3 else Vector3.ZERO), u * q[1], v * q[2], kantig])
	schlauch(ton, ringe, seiten, rund0, rund1)


## Band um eine Ellipse, etwa Gürtel, Schärpe oder Saum. b: Lage, x und z sind die Halbmesser, y zeigt in die Breite
func reif(ton: String, b: Transform3D, rx: float, rz: float, breit: float, dick: float, teile := 20, kantig := 3.0, weiter := 0.0) -> void:
	if grob:
		teile = maxi(10, roundi(teile * 0.36) * 2)
	var ringe := []
	for i in teile + 1:
		var w := TAU * i / teile
		var r := Vector3(cos(w) * rx, 0, sin(w) * rz)
		var n := Vector3(cos(w) * rz, 0, sin(w) * rx).normalized()
		ringe.append([b * r, b.basis * (Vector3.UP - n * weiter).normalized() * breit, b.basis * n * dick, kantig])
	schlauch(ton, ringe, 8, -1.0, -1.0)


## Ellipsoid, halb: 0 = ganz, sonst ab dieser Höhe (-1 bis 1)
func kugel(ton: String, m: Vector3, r: Vector3, seiten := 14, kantig := 2.0, ab := -1.0, basis := Basis.IDENTITY) -> void:
	var ringe := []
	var n := 5 if grob else 7
	for i in n:
		var y := sin(lerpf(asin(maxf(ab, -0.985)), asin(0.985), i / float(n - 1)))
		var w := sqrt(1.0 - y * y)
		ringe.append([m + basis * Vector3(0, y * r.y, 0), basis * Vector3(r.x * w, 0, 0), basis * Vector3(0, 0, r.z * w), kantig])
	schlauch(ton, ringe, seiten)
