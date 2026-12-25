extends Neubild
## Kerker tief unter der Arena: Wände und Gewölbe aus grobem, warmem Sandstein, dicke Holzbalken, rauer dunkler Boden,
## Zwischenwände in seiner Farbe, Zellen und Bohlentüren in den Wänden. Inseln aus Feuerlicht gegen violettblaue Schatten.

const KALK: Array[Color] = [Color("c9a873"), Color("ead6a2"), Color("fff0cc")]  # Deckungen, Pfeiler und Bögen
const FUGE := Color("3a3046")
const MOERTEL := Color("5e4238")  # zwischen den Steinen von Decke und Wänden
const PLATTE := Color("5e586e")
const PLATTE_HELL := Color("7f7890")
const HINDERNIS: Array[Color] = [Color("6e6468"), Color("8a7e82"), Color("cdbfbd")]  # wie der Boden, mit hellen Oberkanten
const MOOS := Color("5f8a3e")
const DECKE := Color("9a6d48")  # Gewölbe: warmer, dunkler Sandstein
const DECKE_HELL := Color("c79a68")
const DECKE_TIEF := Color("644a62")
const STROH := Color("e8bc4c")
const ROTTUCH := Color("c42f2a")
const TUEREN := [-14.25, -9.6, -6.6, 0.0, 6.6, 9.6, 14.25]
const LICHT := "ffa24a"
const BOEGEN := [-16.6, -12.0, -2.55, 2.55, 12.0, 16.6]  # hier stehen die Wandpfeiler


func _stimmung() -> Dictionary:
	return {"kraft": 0.0, "schatten": "7468c8", "umlicht": 0.5, "nebel": "2f2748", "nebel_ab": 14.0, "nebel_bis": 95.0}


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = _b.lage
	_ton = KALK
	match art:
		"zwand":
			if a.y > 1.0:  # Sturz über dem Gitter
				_ton = [DECKE, DECKE_HELL, DECKE_HELL.lightened(0.15)]
				_mauerwerk(a, b, 2, 0.5, 0.0, 0.85)
			else:
				_aussenwand(a, b)
		"pfeiler":
			if a.y > 1.0:
				return  # Kragstein, zeichnet _joch
			_mauerwerk(a, Vector3(b.x, 6.98, b.z), 0 if b.x - a.x > b.z - a.z else 2, 0.62, 0.0, 1.0)
		"dusche":
			_ton = HINDERNIS
			_mauerwerk(a, b - Vector3(0, (i % 7) * 0.003, 0), 0 if b.x - a.x > b.z - a.z else 2, 0.46, 0.2, 0.85)
		"gitter":
			var m := (a + b) * 0.5
			f.rohr("matt", [Vector3(m.x, a.y - 0.02, m.z), Vector3(m.x, b.y + 0.02, m.z)], [0.032, 0.032], 6, EISEN, EISEN.lightened(0.12))
		"laterne":
			_feuerkorb((a + b) * 0.5, b.y - a.y)


## Innenseite einer Außenwand: Buckelquader, unten groß, oben kleiner. Man sieht immer nur die Seite zur Mitte.
func _aussenwand(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var lang := 0 if b.x - a.x > b.z - a.z else 2
	var n := Vector3.ZERO
	n[2 - lang] = 1.0
	if (_b.lage.basis * n).dot(_b.lage * m) > 0.0:
		n = -n
	var l := (b[lang] - a[lang]) * 0.5
	f.lage = _b.lage * Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), Vector3(m.x, 0, m.z) + n * (b[2 - lang] - a[2 - lang]) * 0.5)
	var o := f.lage
	f.platt("matt", PackedVector3Array([Vector3(-l, -0.1, -0.08), Vector3(l, -0.1, -0.08), Vector3(l, 7, -0.08), Vector3(-l, 7, -0.08)]), Vector3.BACK, MOERTEL)
	var y := -0.04
	while y < 6.9:
		var h := f.z(0.42, 0.8)
		var x := -l - f.z(0.0, 0.6)
		while x < l:
			var w := h * f.z(0.8, 1.9)
			var x0 := maxf(x, -l)
			var x1 := minf(x + w, l)
			if x1 - x0 > 0.12:
				f.lage = o * Transform3D(Basis.IDENTITY, Vector3(x0, y, -0.05))
				var welt := f.lage * Vector3((x1 - x0) * 0.5, h * 0.5, 0)
				var tuer := absf(welt.z) > 9.3 and y < 2.9 and TUEREN.any(func(q: float) -> bool: return absf(welt.x - q) < 1.1 + (x1 - x0) * 0.5)
				# unten dunkler und feucht
				_deckenstein(x1 - x0, h, 0.0 if tuer else 0.5, clampf(1.0 - (y + h * 0.5) / 2.6, 0.0, 1.0))
			x += w
		y += h


func _umgebung() -> void:
	f.lage = Transform3D.IDENTITY
	_pflaster()
	_ton = KALK
	_gewoelbe()
	_pfetten()
	for x: float in BOEGEN:
		_joch(x)
	for s: float in [-1.0, 1.0]:
		for x: float in TUEREN:
			_zellentuer(Vector3(x, 0, s * 9.5), s, 2.0 if x == 0.0 else 1.7, absf(x) in [6.6, 14.25])
		for x: float in [-8.1, 8.1]:
			_fahne(Vector3(x, 5.5, s * 9.5), Vector3(0, 0, -s))
		for x: float in [-16.6, -2.55, 2.55, 16.6]:
			_fackel_an(Vector3(x, 2.55, s * (8.6 if absf(x) > 5.0 else 8.2)), Vector3(0, 0, -s))
		_fackel_an(Vector3(s * 26.0, 2.55, 0), Vector3(-s, 0, 0))
		_fahne(Vector3(s * 26.0, 5.4, 2.1), Vector3(-s, 0, 0))
		_fahne(Vector3(s * 26.0, 5.4, -2.1), Vector3(-s, 0, 0))
	_gitterrahmen()
	_kram()
	_saum(["zwand", "dusche", "pfeiler"], [Color("4f5f38"), Color("90a058"), Color("5c7a40")], null, 0.42)


## Alte Platten, grob rechteckig, verschieden groß und eng im wilden Verband verlegt, manche gesprungen. Rau wirken sie durch
## Kanten, kleine Höhenunterschiede und Farben, nicht durch breite Fugen. Gelaufen wird auf der glatten Ebene y = 0.
func _pflaster() -> void:
	f.platt("matt", PackedVector3Array([Vector3(-27, -0.03, -10), Vector3(27, -0.03, -10), Vector3(27, -0.03, 10), Vector3(-27, -0.03, 10)]), Vector3.UP, PLATTE.lerp(FUGE, 0.6))
	var zelle := 0.54
	var nx := 100
	var nz := 38
	var pkt := {}  # verschobenes Raster: Nachbarn teilen sich die Ecken, so bleiben die Fugen überall gleich schmal
	for x in nx + 1:
		for z in nz + 1:
			pkt[Vector2i(x, z)] = Vector2(x - nx * 0.5 + f.z(-0.055, 0.055), z - nz * 0.5 + f.z(-0.055, 0.055)) * zelle
	var belegt := {}
	var formen := [Vector2i(3, 2), Vector2i(2, 3), Vector2i(4, 2), Vector2i(3, 3), Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 4), Vector2i(3, 2)]
	var rest := [Vector2i(2, 2), Vector2i(3, 1), Vector2i(1, 3), Vector2i(2, 1), Vector2i(1, 2), Vector2i(1, 1)]
	for z in nz:
		for x in nx:
			if belegt.has(Vector2i(x, z)):
				continue
			var i := wuerfel(formen.size())
			var liste: Array = [formen[i], formen[(i + 3) % formen.size()], formen[(i + 5) % formen.size()]] + rest
			for g: Vector2i in liste:
				if _platz(belegt, x, z, g, nx, nz):
					_steinplatte(pkt, x, z, g)
					break


## Passt eine Platte der Größe g hierher? Wenn ja, ist der Platz danach belegt.
func _platz(belegt: Dictionary, x: int, z: int, g: Vector2i, nx: int, nz: int) -> bool:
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
	var ton := PLATTE.lerp(PLATTE_HELL, f.z(0, 1.15)).darkened(f.z(0, 0.2))
	if f.wuerfel.randf() < 0.12:
		ton = ton.lerp(MOOS, f.z(0.2, 0.45))
	var hoehe := f.z(-0.008, 0.014)
	if g.x * g.y < 4 or f.wuerfel.randf() < 0.45:
		_bruchstueck(q, hoehe, ton)
		return
	# Gesprungen: eine Ecke ist abgebrochen oder ein Riss läuft quer zur langen Seite
	var m := (q[0] + q[g.x + g.y]) * 0.5
	var r := Vector2.from_angle(f.z(-0.45, 0.45) + (0.0 if g.x >= g.y else PI * 0.5))
	if f.wuerfel.randf() < 0.55:
		var ecke: Vector2 = q[[0, g.x, g.x + g.y, 2 * g.x + g.y][wuerfel(4)]]
		m = ecke.lerp(m, f.z(0.5, 0.75))
		r = (ecke - m).normalized().rotated(f.z(-0.3, 0.3))
	else:
		m += Vector2(f.z(-0.25, 0.25), f.z(-0.2, 0.2))
	for s: float in [-1.0, 1.0]:
		_bruchstueck(_halb(q, m, r * s), hoehe + f.z(-0.008, 0.006), ton.darkened(f.z(0.0, 0.08)))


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


func _bruchstueck(q: PackedVector2Array, hoch: float, ton: Color) -> void:
	var m := Vector2.ZERO
	var fl := 0.0
	for i in q.size():
		m += q[i] / q.size()
		fl += q[i].cross(q[(i + 1) % q.size()]) * 0.5
	if q.size() < 3 or absf(fl) < 0.02:
		return
	var rand := PackedVector2Array()  # Kanten unterteilt und ausgebrochen
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var n := maxi(1, roundi(a.distance_to(b) / 0.42))
		for k in n:
			var p := a.lerp(b, (k + (f.z(-0.25, 0.25) if k else 0.0)) / n)
			rand.append(p + (m - p).normalized() * f.z(0.006, 0.02 if k == 0 else 0.014))
	var kipp := Vector2(f.z(-0.015, 0.015), f.z(-0.015, 0.015))
	var oben := PackedVector3Array()
	var unten := PackedVector3Array()
	for p in rand:
		var i := p + (m - p).normalized() * f.z(0.014, 0.03)
		oben.append(Vector3(i.x, clampf(hoch + kipp.dot(i - m) + f.z(-0.01, 0.006), -0.018, 0.03), i.y))
		unten.append(Vector3(p.x, -0.034, p.y))
	var g := Vector3(m.x + f.z(-0.1, 0.1), minf(hoch + f.z(-0.006, 0.008), 0.035), m.y + f.z(-0.1, 0.1))
	for i in rand.size():
		var j := (i + 1) % rand.size()
		var n := (oben[i] - g).cross(oben[j] - g).normalized()
		if n.y < 0.0:
			n = -n
		var c := ton.darkened(f.z(0.0, 0.07))
		f.tri("matt", g, oben[i], oben[j], n, n, n, c, c, c)
		var aus := Vector3(rand[i].x + rand[j].x - 2.0 * m.x, 0, rand[i].y + rand[j].y - 2.0 * m.y).normalized()
		f.platt("matt", PackedVector3Array([unten[i], unten[j], oben[j], oben[i]]), (aus + Vector3.UP * 0.8).normalized(), ton.lightened(0.13))


## Unterkante des Gewölbes über z
static func _woelbung(z: float) -> float:
	return 5.0 + 1.96 * sqrt(maxf(0.0, 1.0 - pow(z / 9.72, 2.0)))


## Steingewölbe: Jeder Stein ist einzeln gesetzt, steht anders weit vor und ist etwas verdreht.
func _gewoelbe() -> void:
	var reihen := 23
	var grenzen := [0.0]
	for r in reihen:
		grenzen.append(grenzen[-1] + f.z(0.7, 1.35))
	for r in reihen:
		var w0: float = PI * grenzen[r] / grenzen[-1]
		var w1: float = PI * grenzen[r + 1] / grenzen[-1]
		var a := Vector3(0, 0, -9.72 * cos(w0))
		var b := Vector3(0, 0, -9.72 * cos(w1))
		a.y = _woelbung(a.z)
		b.y = _woelbung(b.z)
		var quer := (b - a).normalized()
		var n := Vector3.RIGHT.cross(quer).normalized()
		if n.y > 0.0:
			n = -n
		var hoch := a.distance_to(b)
		f.lage = Transform3D.IDENTITY
		f.platt("matt", PackedVector3Array([a + Vector3(-26.6, 0, 0) - n * 0.03 - quer * 0.03, a + Vector3(26.6, 0, 0) - n * 0.03 - quer * 0.03, b + Vector3(26.6, 0, 0) - n * 0.03 + quer * 0.03, b + Vector3(-26.6, 0, 0) - n * 0.03 + quer * 0.03]), n, MOERTEL)
		var x := -26.6 - f.z(0, 1.0)
		while x < 26.6:
			var l := hoch * f.z(0.7, 2.0)
			f.lage = Transform3D(Basis(Vector3.RIGHT, quer, n), a + Vector3(x, 0, 0))
			_deckenstein(l, hoch)
			x += l
	f.lage = Transform3D.IDENTITY


func _deckenstein(l: float, h: float, mass := 1.0, feucht := 0.0) -> void:
	var vor := f.z(0.05, 0.24) * mass
	var ton := DECKE.lerp(DECKE_HELL, f.z(0.0, 1.0))
	if f.wuerfel.randf() < 0.16:
		ton = ton.lerp(DECKE_TIEF, f.z(0.5, 0.9))
	ton = ton.lerp(DECKE_TIEF, feucht * 0.55).lerp(MOOS, feucht * f.z(0.0, 0.45) if feucht > 0.45 else 0.0)
	var g := 0.02
	# Umriss mit abgeschlagenen Ecken
	var um := []
	for e: Array in [[0.0, 0.0, 1, 1], [l, 0.0, -1, 1], [l, h, -1, -1], [0.0, h, 1, -1]]:
		var p := Vector3(e[0] + e[2] * g, e[1] + e[3] * g, -0.04)
		var c := f.z(0.03, 0.14) * minf(l, h)
		var q := f.z(0.03, 0.14) * minf(l, h)
		if e[2] * e[3] > 0:
			um.append(p + Vector3(0, e[3] * q, 0))
			um.append(p + Vector3(e[2] * c, 0, 0))
		else:
			um.append(p + Vector3(e[2] * c, 0, 0))
			um.append(p + Vector3(0, e[3] * q, 0))
	var m := Vector3(l * 0.5, h * 0.5, 0)
	var kipp := Vector3(f.z(-0.09, 0.09), f.z(-0.09, 0.09), 0) * mass
	var innen := []
	for p: Vector3 in um:
		var v := m + (Vector3(p.x, p.y, 0) - m) * f.z(0.76, 0.88)
		innen.append(v + Vector3(0, 0, maxf(vor + kipp.dot(v - m), 0.015 * mass)))
	var gipfel := m + Vector3(f.z(-0.15, 0.15) * l, f.z(-0.15, 0.15) * h, vor + f.z(0.015, 0.05) * mass)
	for k in 8:
		var j := (k + 1) % 8
		var s: Vector3 = (innen[j] - innen[k]).cross(gipfel - innen[k])
		if s.z < 0.0:
			s = -s
		var c := ton.darkened(f.z(0.0, 0.09))
		f.tri("matt", innen[k], innen[j], gipfel, s.normalized(), s.normalized(), s.normalized(), c, c, c)
		var n: Vector3 = (um[j] - um[k]).cross(innen[k] - um[k]).normalized()
		if n.dot((um[k] + um[j]) * 0.5 - m) < 0.0:
			n = -n
		f.platt("matt", PackedVector3Array([um[k], um[j], innen[j], innen[k]]), n, ton.darkened(0.1).lerp(MOERTEL, 0.12))


## Tragwerk quer durch die Halle: Ständer auf Kragsteinen, mächtiger Querbalken, krumme Streben
func _joch(x: float) -> void:
	var wand := 8.6 if absf(x) > 5.0 else 8.2
	_balken_grob(Vector3(x, 5.62, -wand - 0.15), Vector3(x, 5.62, wand + 0.15), 0.84, 0.94, 0.05)
	for s: float in [-1.0, 1.0]:
		var z := s * (wand - 0.4)
		_block(Vector3(x - 0.56, 3.5, minf(z - s * 0.44, s * (wand + 0.2))), Vector3(x + 0.56, 3.92, maxf(z - s * 0.44, s * (wand + 0.2))), KALK[1], KALK[2], 0.05)
		_balken_grob(Vector3(x, 3.9, z), Vector3(x, 5.3, z), 0.7, 0.7, 0.0, Vector3.BACK)
		_balken_grob(Vector3(x, 4.1, z - s * 0.12), Vector3(x, 5.42, z - s * 2.35), 0.56, 0.56, -0.2)
		_band(Vector3(x, 4.5, z), Vector3.UP, 0.7, 0.7, Vector3.BACK)
		_band(Vector3(x, 5.63, z - s * 2.75), Vector3.BACK, 0.84, 0.94)
		for q: float in [-0.42, 0.42]:  # Holznägel, wo Strebe und Balken sich treffen
			for v: Vector3 in [Vector3(x + q, 5.5, z - s * 2.1), Vector3(x + q, 5.68, z - s * 2.3), Vector3(x + q, 5.52, z)]:
				f.rohr("matt", [v, v + Vector3(signf(q) * 0.06, 0, 0)], [0.045, 0.036], 6, EICHE_HELL, EICHE_HELL.lightened(0.2))
		_balken_grob(Vector3(x, 5.9, s * 2.3), Vector3(x, 6.62, s * 0.3), 0.42, 0.42, 0.06)
	_balken_grob(Vector3(x, 5.9, 0), Vector3(x, 6.7, 0), 0.48, 0.48, 0.0, Vector3.BACK)
	_band(Vector3(x, 5.67, 0), Vector3.BACK, 0.84, 0.94)


## Drei Pfetten der Länge nach, sie liegen auf den Jochen
func _pfetten() -> void:
	for q: Array in [[-4.7, 6.3], [0.0, 6.74], [4.7, 6.3]]:
		var stuecke := [-26.6, -11.9, 2.55 if q[0] > 0.0 else -2.55, 11.9, 26.6]
		for k in 4:
			_balken_grob(Vector3(stuecke[k], q[1] + f.z(-0.01, 0.01), q[0]), Vector3(stuecke[k + 1], q[1], q[0]), 0.56, 0.56, f.z(-0.05, 0.02))
	for x: float in BOEGEN:
		for s: float in [-1.0, 1.0]:  # Kopfbänder zur Pfette
			for r: float in [-1.0, 1.0]:
				_balken_grob(Vector3(x + r * 0.25, 5.62, s * 4.7), Vector3(x + r * 1.05, 6.12, s * 4.7), 0.34, 0.34, -0.04)


## Vergitterte Zelle in der Wand: Steinbogen, dahinter Dunkelheit
func _zellentuer(o: Vector3, s: float, breit: float, holz := false) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, PI if s > 0.0 else 0.0), o)
	var l := [0.0, breit, 0.0, 2.45, breit * 0.5, "tor"]
	var n := 14
	for i in n:  # dunkle Tiefe
		var x0 := -breit * 0.5 * cos(PI * i / n)
		var x1 := -breit * 0.5 * cos(PI * (i + 1) / n)
		f.platt("matt", PackedVector3Array([Vector3(x0, 0.0, 0.058), Vector3(x1, 0.0, 0.058), Vector3(x1, _bogen(l, x1), 0.058), Vector3(x0, _bogen(l, x0), 0.058)]), Vector3.BACK, Color("2a2230"))
	_steinbogen(l, 0.0, 0.16, 0.34)
	if holz:  # Bohlentür mit Eisenbändern
		for i in 5:
			var xx := breit * ((i + 0.5) / 5.0 - 0.5)
			f.balken("matt", Vector3(xx, 0.02, 0.1), Vector3(xx, _bogen(l, absf(xx) + breit * 0.08), 0.1), breit / 5.0 - 0.012, 0.07, Color("9a5a2c").darkened(f.z(0, 0.2)), Vector3.BACK)
		for y: float in [0.45, 1.5]:
			_block(Vector3(-breit * 0.48, y - 0.06, 0.12), Vector3(breit * 0.48, y + 0.06, 0.165), EISEN, EISEN.lightened(0.25), 0.012)
		_block(Vector3(0.38, 1.0, 0.13), Vector3(0.5, 1.2, 0.2), Color("d9a441"), Color("f0c868"), 0.02)
		f.lage = Transform3D.IDENTITY
		return
	var stab := 0
	var x := -breit * 0.5 + 0.2
	while x < breit * 0.5 - 0.1:
		f.rohr("matt", [Vector3(x, 0.0, 0.1), Vector3(x, _bogen(l, x) + 0.02, 0.1)], [0.028, 0.028], 6, EISEN, EISEN.lightened(0.15))
		x += 0.21
		stab += 1
	for y: float in [0.35, 1.3, 2.0]:
		var hb: float = breit * 0.5 if y < 1.6 else breit * 0.42
		_block(Vector3(-hb, y - 0.035, 0.085), Vector3(hb, y + 0.035, 0.145), EISEN.lightened(0.05), EISEN.lightened(0.25), 0.01)
	_block(Vector3(0.12, 1.02, 0.09), Vector3(0.42, 1.36, 0.17), EISEN.lightened(0.1), EISEN.lightened(0.3), 0.015)  # Schloss
	f.lage = Transform3D.IDENTITY


## Querstangen der hohen Gitter zwischen den Pfeilern
func _gitterrahmen() -> void:
	for q: Array in [[-8.35, 2.3, 5.8], [-8.35, -6.0, -2.4], [8.35, -5.8, -2.3], [8.35, 2.4, 6.0]]:
		for y: float in [2.5, 3.15, 3.8]:
			_block(Vector3(q[0] - 0.045, y - 0.03, q[1]), Vector3(q[0] + 0.045, y + 0.03, q[2]), EISEN, EISEN.lightened(0.2), 0.01)


func _fackel_an(o: Vector3, n: Vector3) -> void:
	f.lage = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), o)
	_block(Vector3(-0.09, -0.3, 0.0), Vector3(0.09, 0.12, 0.05), EISEN, EISEN.lightened(0.2), 0.012)
	f.balken("matt", Vector3(0, -0.2, 0.04), Vector3(0, -0.04, 0.24), 0.05, 0.05, EISEN)
	f.rohr("matt", [Vector3(0, -0.42, 0.16), Vector3(0, 0.12, 0.27)], [0.035, 0.055], 7, HOLZ.darkened(0.2), HOLZ)
	f.dreh("matt", [Vector2(0.05, 0.04), Vector2(0.11, 0.1), Vector2(0.12, 0.2), Vector2(0.09, 0.2)], 8, [EISEN.lightened(0.1)])
	f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0.27))
	_flamme(Vector3.ZERO, 0.26)
	var ort := f.lage.origin
	f.lage = Transform3D.IDENTITY
	_b.lage = Transform3D.IDENTITY
	_lampe(ort + n * 0.25 + Vector3(0, 0.25, 0), LICHT, 10.0, 5.5, true)


## Feuerkorb an einer Kette
func _feuerkorb(m: Vector3, h: float) -> void:
	f.lage = _b.lage * Transform3D(Basis.IDENTITY, m)
	var u := -h * 0.5
	f.dreh("matt", [Vector2(0.02, u), Vector2(0.17, u + 0.03), Vector2(0.25, u + 0.2), Vector2(0.26, u + 0.26), Vector2(0.2, u + 0.26), Vector2(0.02, u + 0.12)], 10, [EISEN.darkened(0.1), EISEN, EISEN.lightened(0.15), EISEN.lightened(0.2), Color("7a3a24")])
	_flamme(Vector3(0, u + 0.14, 0), 0.32)
	for k in 3:
		var w := TAU * k / 3.0
		f.rohr("matt", [Vector3(cos(w) * 0.24, u + 0.25, sin(w) * 0.24), Vector3(0, u + 1.05, 0)], [0.013, 0.013], 4, EISEN, EISEN)
	var y := u + 1.05
	var i := 0
	while m.y + y < 6.45:
		var b := Vector3(0.045, 0.09, 0.016) if i % 2 else Vector3(0.016, 0.09, 0.045)
		_block(Vector3(0, y, 0) - Vector3(b.x, 0.01, b.z), Vector3(0, y + 0.13, 0) + Vector3(b.x, 0.01, b.z), EISEN, EISEN.lightened(0.2), 0.008)
		y += 0.13
		i += 1
	_lampe(m + Vector3(0, 0.3, 0), LICHT, 11.5, 10.0, true)


func _fahne(o: Vector3, n: Vector3) -> void:
	f.lage = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), o)
	f.balken("matt", Vector3(-0.62, 0, 0.1), Vector3(0.62, 0, 0.1), 0.06, 0.06, HOLZ)
	var rot := ROTTUCH
	for k in 6:
		var x0 := -0.5 + k / 6.0
		var x1 := x0 + 1.0 / 6.0
		var t0 := 0.07 + 0.035 * sin(k * 2.1)
		var t1 := 0.07 + 0.035 * sin((k + 1) * 2.1)
		var u0 := -2.5 - 0.3 * (1.0 - absf(x0) * 2.0)
		var u1 := -2.5 - 0.3 * (1.0 - absf(x1) * 2.0)
		var nn := Vector3(t0 - t1, 0, 1.0 / 6.0).normalized()
		f.platt("matt", PackedVector3Array([Vector3(x0, u0, t0), Vector3(x1, u1, t1), Vector3(x1, 0, t1), Vector3(x0, 0, t0)]), nn, rot.darkened(0.1 * (k % 2)))
	_block(Vector3(-0.52, -2.2, 0.1), Vector3(0.52, -2.05, 0.13), Color("d9a441"), Color("f0c868"), 0.01)
	f.lage = Transform3D.IDENTITY


## Krüge und Fässer in den Winkeln neben den Wandpfeilern, wo niemand läuft
func _kram() -> void:
	for s: float in [-1.0, 1.0]:
		for q: Array in [[14.25, 8.6, 0.9], [6.4, 8.5, 1.0], [-9.9, 8.7, 0.8], [23.6, 1.9, 1.0], [-22.0, -4.2, 0.9], [-5.7, 4.2, 0.9], [10.6, 4.4, 0.8]]:
			_stroh(Vector3(q[0] * s, 0, q[1] * s), q[2])
		_holzfass(Transform3D(Basis(Vector3.UP, 0.4), Vector3(s * 17.45, 0, s * 9.05)))
		_krug(Vector3(s * 3.25, 0, s * 9.15), 0.8, Color("b9552f"))
		_krug(Vector3(s * 3.7, 0, s * 9.2), 0.6, Color("d98a4e"))
		_krug(Vector3(s * 12.65, 0, -s * 9.15), 0.75, Color("c8673a"))
		_krug(Vector3(s * 25.6, 0, s * 2.85), 0.85, Color("b9552f"))
		_krug(Vector3(s * 25.65, 0, -s * 2.8), 0.7, Color("c8673a"))


## Aufgeschüttetes Stroh, flach am Boden
func _stroh(o: Vector3, r: float) -> void:
	for k in int(110 * r):
		var w := f.z(0, TAU)
		var d := r * sqrt(f.wuerfel.randf())
		var p := o + Vector3(cos(w) * d, 0.02 + (1.0 - d / r) * 0.14 * f.wuerfel.randf(), sin(w) * d * 0.7)
		var v := Vector3(cos(w * 3.7 + k), f.z(-0.02, 0.22), sin(w * 3.7 + k)).normalized()
		var c := STROH.darkened(f.z(0.0, 0.28))
		f.blatt_klein("blatt", p, v, Vector3.UP, f.z(0.25, 0.45), 0.045, c, c.lightened(0.15))


func _waechst(o: Vector3) -> bool:
	return absf(o.x) < 25.9 and absf(o.z) < 9.45
