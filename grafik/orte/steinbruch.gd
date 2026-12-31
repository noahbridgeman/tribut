extends "res://grafik/orte/brand.gd"
## Probe: römischer Steinbruch bei Nacht. Fels und Mauern sind einzelne grob gebrochene Steine, dazu viele ruhige Öllampen.

const FELS: Array[Color] = [Color("8f6a50"), Color("c39a70"), Color("5f4a66")]  # dunkel, hell, violett
const FELS_KALT: Array[Color] = [Color("75626a"), Color("a58e86"), Color("57486a")]
const FRISCH: Array[Color] = [Color("c7ac86"), Color("ecd9b4"), Color("a58a78")]  # eben gebrochen
const ALTGOLD: Array[Color] = [Color("c39a70"), Color("e2c9a0"), Color("8f6a50")]
const ZIEGELROT: Array[Color] = [Color("84503f"), Color("ab7257"), Color("5f3c44")]
const PUTZTON: Array[Color] = [Color("e9dfce"), Color("d8c2a0"), Color("c9d0cf")]  # Kalk, Lehm, kühler Kalk
const KRAENE := [[3, 3.4, 3.4], [0, -7.6, 3.0], [2, -8.4, 3.4], [0, 9.6, 3.2], [2, 5.4, 3.2], [1, 9.0, 3.0]]  # Seite, Ort, halbe Breite: hier bleibt die unterste Stufe frei
const FUGE := Color("4a3440")
## Feste Zufallsstände nach den Felswänden: Wer dort etwas ändert, verschiebt damit nicht Türen, Dächer und Bäume
const STAND: Array[int] = [9197253140023066181, 5026408663588093873, 7578202935614294859, -7034193940292673017, 2606858649844873796]
const WALD: Array[Color] = [Color("2a5234"), Color("74a552")]  # nachts, vom Mond gestreift
const LICHT := "ffa24c"
const TON_LAMPE := Color("b9623a")
const DUERR: Array[Color] = [Color("6d6040"), Color("b39a62")]


## Schneidet Risse, Meißelhiebe und Keillöcher als echte Vertiefungen in die Flächen von koerper(). Nichts davon ist aufgemalt.
class Schnitzer extends Form:
	var art := ""  # "fels": nur die Stirn, "block": alles außer unten, "brett": oben längs der Faser
	var loecher := []  # Keillöcher: Punkt nahe der Fläche, Richtung nach außen

	func platt(id: String, q: PackedVector3Array, n: Vector3, c: Color) -> void:
		var hier := {"fels": n.z > 0.9, "block": n.y > -0.5, "brett": n.y > 0.9}.get(art, false) as bool
		if not hier or q.size() < 3:
			super(id, q, n, c)
			return
		var lang := Vector3.ZERO
		var hoch := Vector3.UP if absf(n.y) < 0.8 else Vector3.BACK
		for i in q.size():
			var k := q[(i + 1) % q.size()] - q[i]
			if k.length() > lang.length():
				lang = k
		var u := lang.normalized() if art == "brett" else hoch.cross(n).normalized()
		var v := n.cross(u)
		var flaeche := PackedVector2Array()
		for w in q:
			flaeche.append(Vector2((w - q[0]).dot(u), (w - q[0]).dot(v)))
		var lo := flaeche[0]
		var hi := flaeche[0]
		var inhalt := 0.0
		for i in flaeche.size():
			lo = lo.min(flaeche[i])
			hi = hi.max(flaeche[i])
			inhalt += flaeche[i].cross(flaeche[(i + 1) % flaeche.size()]) * 0.5
		if inhalt < 0.0:
			flaeche.reverse()
		var kerben := []
		if art == "brett":
			if hi.x - lo.x > 0.5 and hi.y - lo.y > 0.1:
				for k in 1 + wuerfel.randi() % 2:
					var l := minf((hi.x - lo.x) * z(0.18, 0.4), 0.9)
					var o := Vector2(z(lo.x + 0.12, hi.x - l - 0.12), z(lerpf(lo.y, hi.y, 0.25), lerpf(lo.y, hi.y, 0.75)))
					_dazu(kerben, flaeche, _riss([o, o + Vector2(l * z(0.3, 0.6), z(-0.012, 0.012)), o + Vector2(l, z(-0.02, 0.02))], z(0.008, 0.013), 0.028), 0.012)
		else:
			for e: Array in loecher:
				var w: Vector3 = e[0]
				if n.dot(e[1]) > 0.9 and absf(n.dot(w - q[0])) < 0.08:
					_dazu(kerben, flaeche, _loch(Vector2((w - q[0]).dot(u), (w - q[0]).dot(v)), 0.03, 0.062, 0.08), 0.015)
			if absf(inhalt) > 0.3 and kerben.is_empty():
				_hiebe(kerben, flaeche, lo, hi)
		if kerben.is_empty():
			super(id, q, n, c)
			return
		_schneide(id, q[0], u, v, n, c, flaeche, kerben)

	func _hiebe(kerben: Array, flaeche: PackedVector2Array, lo: Vector2, hi: Vector2) -> void:
		var kl := minf(minf(hi.x - lo.x, hi.y - lo.y), 1.3)
		var mitte := func() -> Vector2: return Vector2(z(lerpf(lo.x, hi.x, 0.15), lerpf(lo.x, hi.x, 0.85)), z(lerpf(lo.y, hi.y, 0.15), lerpf(lo.y, hi.y, 0.85)))
		if z(0, 1) < 0.8:  # ein Riss, der erste, der auf die Fläche passt
			for k in 8:
				var p: Array = [mitte.call()]
				var d := Vector2.from_angle(z(0, TAU))
				for i in 3 + wuerfel.randi() % 3:
					p.append(p[-1] + d.rotated(z(-0.7, 0.7)) * z(0.14, 0.27) * kl)
				if _dazu(kerben, flaeche, _riss(p, z(0.02, 0.035), z(0.05, 0.08)), 0.03):
					break
		if z(0, 1) < 0.5:  # Hiebe vom Spitzhauer
			var o: Vector2 = mitte.call()
			var d := Vector2.from_angle(z(0.7, 1.25) * (1.0 if wuerfel.randf() < 0.5 else -1.0))
			for i in 3 + wuerfel.randi() % 3:
				var a := o + d.orthogonal() * i * z(0.11, 0.15) + d * z(-0.06, 0.06)
				var l := z(0.2, 0.36) * kl
				_dazu(kerben, flaeche, _riss([a, a + d * l * z(0.35, 0.65), a + d * l], z(0.018, 0.028), z(0.03, 0.05)), 0.03)

	## Kerbe mit V-Querschnitt entlang der Punkte p: Umriss aus gewölbten Stücken, dazu die Wände darin
	func _riss(p: Array, breit: float, tief: float) -> Array:
		var links := []
		var rechts := []
		var grund := []
		for i in p.size():
			var g := sin(PI * i / (p.size() - 1.0))
			var d: Vector2 = (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized().orthogonal()
			links.append(p[i] + d * breit * g)
			rechts.append(p[i] - d * breit * g)
			grund.append(p[i] - d * breit * g * 0.4)
		var stuecke := []
		var waende := []
		var n := p.size() - 1
		for i in n:
			var t0 := tief * sin(PI * i / float(n))
			var t1 := tief * sin(PI * (i + 1) / float(n))
			var um := [links[i], links[i + 1], rechts[i + 1], rechts[i]]
			var gr := [Vector3(grund[i].x, grund[i].y, -t0), Vector3(grund[i + 1].x, grund[i + 1].y, -t1)]
			if i == 0:
				um.remove_at(0)
			elif i == n - 1:
				um.remove_at(1)
			stuecke.append(PackedVector2Array(um))
			for s: Array in [links, rechts]:
				var w := [Vector3(s[i].x, s[i].y, 0), Vector3(s[i + 1].x, s[i + 1].y, 0), gr[1], gr[0]]
				if i == 0:
					w.pop_back()
				elif i == n - 1:
					w.remove_at(2)
				waende.append(w)
		return [stuecke, waende]

	func _loch(m: Vector2, b: float, h: float, tief: float) -> Array:
		var um := PackedVector2Array([m + Vector2(-b, -h), m + Vector2(b, -h), m + Vector2(b * 0.9, h), m + Vector2(-b, h * 0.95)])
		var waende := []
		var boden := []
		for i in 4:
			var a := um[i]
			var e := um[(i + 1) % 4]
			var a1 := m + (a - m) * 0.7
			var e1 := m + (e - m) * 0.7
			waende.append([Vector3(a.x, a.y, 0), Vector3(e.x, e.y, 0), Vector3(e1.x, e1.y, -tief), Vector3(a1.x, a1.y, -tief)])
			boden.append(Vector3(a1.x, a1.y, -tief))
		waende.append(boden)
		return [[um], waende]

	## Nimmt eine Kerbe nur, wenn sie ganz auf der Fläche liegt und keine andere trifft
	func _dazu(kerben: Array, flaeche: PackedVector2Array, neu: Array, rand: float) -> bool:
		for um: PackedVector2Array in neu[0]:
			for a in um:
				for i in flaeche.size():
					var k := flaeche[(i + 1) % flaeche.size()] - flaeche[i]
					if k.length() > 0.0001 and k.normalized().cross(a - flaeche[i]) < rand:
						return false
			for e: Array in kerben:
				for alt: PackedVector2Array in e[0]:
					if not Geometry2D.intersect_polygons(um, alt).is_empty():
						return false
		kerben.append(neu)
		return true

	static func _teil(q: PackedVector2Array, a: Vector2, n: Vector2) -> PackedVector2Array:
		var aus := PackedVector2Array()
		for i in q.size():
			var b := q[(i + 1) % q.size()]
			var d0 := (q[i] - a).dot(n)
			var d1 := (b - a).dot(n)
			if d0 >= -0.00002:
				aus.append(q[i])
			if (d0 > 0.00002 and d1 < -0.00002) or (d0 < -0.00002 and d1 > 0.00002):
				aus.append(q[i].lerp(b, d0 / (d0 - d1)))
		return aus

	static func _gross(q: PackedVector2Array) -> bool:
		var s := 0.0
		for i in range(1, q.size() - 1):
			s += (q[i] - q[0]).cross(q[i + 1] - q[0])
		return absf(s) > 0.000004

	func _schneide(id: String, o: Vector3, u: Vector3, v: Vector3, n: Vector3, c: Color, flaeche: PackedVector2Array, kerben: Array) -> void:
		var stuecke := [flaeche]
		for e: Array in kerben:
			for um: PackedVector2Array in e[0]:
				var dreh := -1.0 if (um[1] - um[0]).cross(um[2] - um[0]) < 0.0 else 1.0
				var neu := []
				for q: PackedVector2Array in stuecke:
					var rest := q
					var weg := []
					for i in um.size():
						var k := um[(i + 1) % um.size()] - um[i]
						var aussen := Vector2(k.y, -k.x).normalized() * dreh
						var t := _teil(rest, um[i], aussen)
						if t.size() > 2 and _gross(t):
							weg.append(t)
						rest = _teil(rest, um[i], -aussen)
						if rest.size() < 3 or not _gross(rest):
							rest = PackedVector2Array()
							break
					if rest.is_empty():
						neu.append(q)  # berührt die Kerbe nicht
					else:
						neu.append_array(weg)
				stuecke = neu
		# Ecken der Nachbarn übernehmen, damit nirgends ein Spalt bleibt
		var ecken := PackedVector2Array()
		for q: PackedVector2Array in stuecke:
			for a in q:
				ecken.append(a)
		for q: PackedVector2Array in stuecke:
			var rund := PackedVector2Array()
			var m := Vector2.ZERO
			for i in q.size():
				rund.append_array(_naht(q[i], q[(i + 1) % q.size()], ecken))
				m += q[i] / q.size()
			var mm := o + u * m.x + v * m.y
			for i in rund.size():
				var a := rund[i]
				var b := rund[(i + 1) % rund.size()]
				tri(id, mm, o + u * a.x + v * a.y, o + u * b.x + v * b.y, n, n, n, c, c, c)
		for e: Array in kerben:
			for w: Array in e[1]:
				var rund := []
				var m := Vector3.ZERO
				for i in w.size():
					var a: Vector3 = w[i]
					var b: Vector3 = w[(i + 1) % w.size()]
					m += a / w.size()
					if a.z == 0.0 and b.z == 0.0:
						for t in _naht(Vector2(a.x, a.y), Vector2(b.x, b.y), ecken):
							rund.append(Vector3(t.x, t.y, 0))
					else:
						rund.append(a)
				var nn: Vector3 = ((w[1] - w[0]) as Vector3).cross(w[2] - w[0]).normalized()
				if nn.z < 0.0:
					nn = -nn
				var nr := (u * nn.x + v * nn.y + n * nn.z).normalized()
				for i in range(1, rund.size() - 1) if rund.size() == w.size() else range(rund.size()):
					var a: Vector3 = rund[0] if rund.size() == w.size() else m
					var b: Vector3 = rund[i]
					var d: Vector3 = rund[(i + 1) % rund.size()]
					tri(id, o + u * a.x + v * a.y + n * a.z, o + u * b.x + v * b.y + n * b.z, o + u * d.x + v * d.y + n * d.z, nr, nr, nr, c, c, c)

	## Von a bis kurz vor b, mit allen Ecken, die dazwischen auf der Kante liegen
	static func _naht(a: Vector2, b: Vector2, ecken: PackedVector2Array) -> PackedVector2Array:
		var l := a.distance_to(b)
		var aus := PackedVector2Array([a])
		if l < 0.0004:
			return aus
		var d := (b - a) / l
		var drauf := []
		for e in ecken:
			var t := (e - a).dot(d)
			if t > 0.0002 and t < l - 0.0002 and absf(d.cross(e - a)) < 0.0001:
				drauf.append(t)
		drauf.sort()
		var zuletzt := 0.0
		for t: float in drauf:
			if t - zuletzt > 0.0002:
				aus.append(a + d * t)
				zuletzt = t
		return aus


var schnitzer: Schnitzer


func _init(k: Karte) -> void:
	schnitzer = Schnitzer.new()
	f = schnitzer
	super(k)


func _stimmung() -> Dictionary:
	return {"hoch": -36.0, "seite": -128.0, "sonne": "a9bcff", "kraft": 0.5, "schatten": "6f74c4", "umlicht": 0.46, "nebel": "3b3763", "nebel_ab": 26.0, "nebel_bis": 170.0}


func _licht(s: Dictionary) -> void:
	super(s)
	var h := ShaderMaterial.new()
	h.shader = load("res://grafik/orte/steinbruch_himmel.gdshader")
	h.set_shader_parameter("mond", _sonne.basis.z)
	h.set_shader_parameter("dampf", _dampf())
	_umwelt.sky.sky_material = h
	_umwelt.sky.process_mode = Sky.PROCESS_MODE_QUALITY  # die Wolken wabern, das Umgebungslicht bleibt billig


## Räumliches Rauschen für die Wolken: runde Ballen, nahtlos in alle Richtungen
func _dampf() -> ImageTexture3D:
	var r := FastNoiseLite.new()
	r.seed = 7
	r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	r.frequency = 0.07
	r.fractal_octaves = 2
	r.fractal_gain = 0.4
	var bilder := r.get_seamless_image_3d(48, 48, 48)
	var t := ImageTexture3D.new()
	t.create(bilder[0].get_format(), 48, 48, 48, false, bilder)
	return t


# --- Steine ---

## Grob behauener Mauerstein, etwas verkantet. z = 0 ist die Wandfläche.
func _buckel(l: float, h: float, mass: float, toene: Array[Color], tief := 0.0) -> void:
	var ton := toene[0].lerp(toene[1], f.z(0.0, 1.0))
	if f.wuerfel.randf() < 0.16:
		ton = ton.lerp(toene[2], f.z(0.4, 0.85))
	ton = ton.lerp(toene[2], tief * 0.4)
	var kl := minf(l, h)
	var o := Vector3(l, h, 0) * 0.5
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.BACK, f.z(-0.035, 0.035)), o)
	f.stein("matt", Vector3(0.008, 0.008, -0.12) - o, Vector3(l - 0.008, h - 0.008, 0.01 + f.z(0.05, 0.22) * mass) - o, ton, ton.lightened(0.14), 0.07, 3 if kl > 0.3 else 1, minf(0.035, kl * 0.12))
	f.lage = alt


## Wand aus Buckelsteinen, x0..x1, y0..y1 bei z = 0. glatt: [x0, x1, bis y], dort stehen Türen und Lampen
func _felswand(t: Transform3D, x0: float, x1: float, y0: float, y1: float, klein: float, gross: float, mass: float, toene: Array[Color], glatt := [], kante := Callable()) -> void:
	f.lage = t
	f.platt("matt", PackedVector3Array([Vector3(x0, y0, -0.05), Vector3(x1, y0, -0.05), Vector3(x1, y1, -0.05), Vector3(x0, y1, -0.05)]), Vector3.BACK, FUGE)
	var y := y0
	while y < y1 - 0.05:
		var h := f.z(klein, gross)
		if y1 - y - h < klein * 0.6:
			h = y1 - y
		var x := x0 - f.z(0.0, h)
		while x < x1:
			var w := h * f.z(0.8, 1.9)
			var a := maxf(x, x0)
			var b := minf(x + w, x1)
			if x1 - b < klein * 0.45:
				b = x1
				w = b - x + 0.01
			if b - a > 0.1:
				var flach := glatt.any(func(q: Array) -> bool: return b > q[0] and a < q[1] and y < q[2] and y + h > (q[3] if q.size() > 3 else -1.0))
				f.lage = t * _ort(Vector3(a, y, 0.0))
				_buckel(b - a, h, 0.0 if flach else mass, toene, clampf(1.0 - (y - y0) / 1.6, 0.0, 1.0) * 0.6)
			x += w
		y += h
	f.lage = Transform3D.IDENTITY


## Roher Fels, z = 0 ist die Kante des Kastens: große, schiefe Brocken in einem verzogenen Netz, jeder an Sprüngen in Stufen
## gebrochen. Die Brüche gehen vor allem nach hinten, nach vorn höchstens um vor. glatt: hier stehen Türen und Lampen.
func _rohfels(t: Transform3D, x0: float, x1: float, y0: float, y1: float, gross: float, vor: float, tief: float, warm := 0.5, glatt := [], zackig := false) -> void:
	f.lage = t
	f.platt("matt", PackedVector3Array([Vector3(x0, y0, -tief - 0.06), Vector3(x1, y0, -tief - 0.06), Vector3(x1, y1, -tief - 0.06), Vector3(x0, y1, -tief - 0.06)]), Vector3.BACK, FUGE)
	var phase := f.z(0, TAU)
	var offen := [PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])]
	while not offen.is_empty():
		var q: PackedVector2Array = offen.pop_back()
		var lo := q[0]
		var hi := q[0]
		for a in q:
			lo = lo.min(a)
			hi = hi.max(a)
		var g := hi - lo
		if _inhalt(q) > gross * gross * f.z(0.55, 1.5) or maxf(g.x, g.y) > gross * 2.1:
			# Klüfte laufen schräg durch den Fels, so gleicht kein Block dem anderen
			var quer := g.x > g.y * f.z(0.8, 1.9)
			var n := (Vector2.RIGHT if quer else Vector2.DOWN).rotated(f.z(-0.2, 0.2))
			var o := lo + g * Vector2(f.z(0.36, 0.64), f.z(0.36, 0.64))
			var teile := [_haelfte(q, o, n), _haelfte(q, o, -n)]
			if teile.any(func(t: PackedVector2Array) -> bool: return _spitz(t)):  # keine Splitter: dann gerade und mittig teilen
				n = Vector2.RIGHT if quer else Vector2.DOWN
				teile = [_haelfte(q, (lo + hi) * 0.5, n), _haelfte(q, (lo + hi) * 0.5, -n)]
			offen.append_array(teile)
			continue
		var m := (lo + hi) * 0.5
		if zackig and hi.y > y1 - 0.01:
			var mehr := f.z(-0.12, 0.5) * minf(gross * 0.6, g.y)
			for i in q.size():
				if q[i].y > y1 - 0.01:
					q[i].y += mehr
		var w := clampf(warm + 0.75 * sin(m.x * 0.42 + phase) * cos(m.y * 0.5 + phase * 2.0) + f.z(-0.25, 0.25), 0.0, 1.0)
		var toene := FELS if w > 0.42 else FELS_KALT
		var ton := toene[0].lerp(toene[1], f.z(0.0, 0.9))
		if wuerfel(7) == 0:
			ton = ton.lerp(toene[2], f.z(0.4, 0.8))
		_felsblock(q, ton, vor, tief, glatt)
	f.lage = Transform3D.IDENTITY


## Hat das Stück eine Kante, die für einen Block zu kurz ist?
func _spitz(q: PackedVector2Array) -> bool:
	for i in q.size():
		if q[i].distance_to(q[(i + 1) % q.size()]) < 0.3:
			return true
	return q.size() < 4


func _inhalt(q: PackedVector2Array) -> float:
	var s := 0.0
	for i in q.size():
		s += q[i].cross(q[(i + 1) % q.size()]) * 0.5
	return absf(s)


## Ein dicker Felsblock: eigener Umriss, schiefe Stirn, abgeschlagene Kanten, dazu Risse, Kratzer und Bruchstellen
func _felsblock(q: PackedVector2Array, ton: Color, vor: float, tief: float, glatt: Array) -> void:
	var lo := q[0]
	var hi := q[0]
	var m := Vector2.ZERO
	for a in q:
		lo = lo.min(a)
		hi = hi.max(a)
		m += a / q.size()
	var kl := minf(hi.x - lo.x, hi.y - lo.y)
	if q.size() < 3 or kl < 0.04:
		return
	var weit := f == fern  # auf den Stufen oben sieht man Kleines nicht mehr
	var flach := glatt.any(func(g: Array) -> bool: return hi.x > g[0] and lo.x < g[1] and lo.y < g[2] and hi.y > (g[3] if g.size() > 3 else -1.0))
	# Ecken aus dem Umriss brechen
	for a in q.duplicate():
		if wuerfel(5) < 3:
			var n := (m - a).normalized().rotated(f.z(-0.45, 0.45))
			var weg := f.z(0.02, 0.07) * minf(kl, 1.5)
			q = _haelfte(q, a + n * weg, n)
			if weg > 0.11 and not flach and not weit:  # kleiner Brocken, der in der Lücke klemmt
				var o := Vector3(a.x + n.x * weg * 0.3, a.y + n.y * weg * 0.3, 0)
				var g := Vector3(weg * f.z(0.8, 1.2), weg * f.z(0.8, 1.2), 0)
				var c := ton.darkened(f.z(0.05, 0.25))
				f.stein("matt", o - g + Vector3(0, 0, -tief - 0.1), o + g + Vector3(0, 0, minf(-tief * f.z(0.2, 0.6), vor)), c, c.lightened(0.12), 0.2, 3, 0.04)
	var kipp := Vector2.ZERO if flach else Vector2(f.z(-0.13, 0.13), f.z(-0.16, 0.08))
	var z0 := -0.03 if flach else vor - f.z(0.0, 0.5) * tief
	for a in q:
		z0 = minf(z0, vor - kipp.dot(a - m))
	var stirn := func(p: Vector2, d: float) -> Vector3: return Vector3(p.x, p.y, z0 + kipp.dot(p - m) + d)
	var nv := Vector3(-kipp.x, -kipp.y, 1).normalized()
	# Abgeplatzt: eine Schicht ist weggebrochen, darunter liegt der Fels tiefer
	var schicht := not flach and kl > 0.75 and wuerfel(5) < (1 if weit else 2)
	var ganz := q
	if schicht:
		var r := Vector2.from_angle(f.z(0, TAU))
		for k in 2:
			q = _haelfte(q, m + r * kl * f.z(0.12, 0.3), -r)
			r = r.rotated(f.z(0.6, 1.1))
	for lage in (2 if schicht else 1):
		var um := ganz if lage else q
		var ab := -f.z(0.07, 0.15) if lage else 0.0
		var fl: Array = f._quader(Vector3(lo.x - 0.1, lo.y - 0.1, -tief - 0.1), Vector3(hi.x + 0.1, hi.y + 0.6, vor + 0.02))
		fl = f._schnitt(fl, nv, nv.dot(stirn.call(m, ab)))
		for i in um.size():
			var a := um[i]
			var b := um[(i + 1) % um.size()]
			if a.distance_to(b) < 0.01:
				continue
			var n2 := (b - a).normalized().orthogonal()
			if n2.dot(a - m) < 0.0:
				n2 = -n2
			var n := Vector3(n2.x, n2.y, f.z(0.0, 0.03)).normalized()
			# Die Fuge wird vorn gemessen: Dort liegen die Blöcke dicht an dicht, und die Seiten stehen fast senkrecht, damit keiner den Nachbarn verschluckt
			var fuge := f.z(0.014, 0.022) + (0.03 if schicht and not lage else 0.0)
			fl = f._schnitt(fl, n, maxf(n.dot(stirn.call(a, ab)), n.dot(stirn.call(b, ab))) - fuge)
			if flach:
				continue
			for p: Vector2 in ([a] if weit else [a, (a + b) * 0.5]):  # Kanten zur Stirn hin abgeschlagen, mal schmal, mal grob
				if wuerfel(2) == 0:
					continue
				var r := (p - m).normalized().rotated(f.z(-0.3, 0.3))
				n = Vector3(r.x, r.y, f.z(0.5, 1.5)).normalized()
				var d: float = n.dot(stirn.call(p, ab)) - minf(kl, 1.6) * (f.z(0.07, 0.12) if wuerfel(5) == 0 else f.z(0.02, 0.055))
				fl = f._schnitt(fl, n, d)
		var c := ton.lerp(FRISCH[0], 0.14) if lage else ton
		fl = fl.filter(func(e: PackedVector3Array) -> bool: return Array(e).any(func(v: Vector3) -> bool: return v.z > -tief - 0.09))  # die Rückseite sieht niemand
		schnitzer.art = "" if flach or kl < 0.6 or lage else "fels"
		f.koerper("matt", fl, minf(0.05, kl * 0.08), c, c.lightened(0.16), 0.07)
		schnitzer.art = ""


## Der Teil des Vielecks auf der Seite von m, in die n zeigt
func _haelfte(q: PackedVector2Array, m: Vector2, n: Vector2) -> PackedVector2Array:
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


## Rundum gemauerter Körper im Kasten, Kanten aus behauenen Ecksteinen, obenauf unregelmäßige Platten
func _felskasten(a: Vector3, b: Vector3, klein: float, gross: float, mass: float, toene: Array[Color], deckel := true, glatt := {}) -> void:
	_glatt("matt", a + Vector3(0.14, 0, 0.14), b - Vector3(0.14, 0.1, 0.14), FUGE, FUGE)
	for s in 4:
		var q := _seite(a, b, s)
		_felswand((q[0] as Transform3D) * _ort(Vector3(0, 0, -0.05)), -q[1] + 0.12, q[1] - 0.12, 0.0, b.y - a.y - (0.12 if deckel else 0.0), klein, gross, mass, toene, glatt.get(s, []))
	for e: Array in [[b.x, b.z, 1, 1], [b.x, a.z, 1, -1], [a.x, b.z, -1, 1], [a.x, a.z, -1, -1]]:
		var y := a.y
		var lang := false
		while y < b.y - 0.13:
			var h := minf(f.z(klein, gross) * 0.8, b.y - (0.12 if deckel else 0.0) - y)
			if h < 0.08:
				break
			var gx := 0.52 if lang else 0.3
			var gz := 0.3 if lang else 0.52
			var p := Vector3(e[0] - e[2] * gx, y + 0.005, e[1] - e[3] * gz)
			var r := Vector3(e[0] + e[2] * 0.02, y + h - 0.006, e[1] + e[3] * 0.02)
			f.stein("matt", p.min(r), p.max(r), toene[0].lerp(toene[1], f.z(0.3, 1.0)), toene[1].lightened(0.1), 0.05, 4, 0.03)
			lang = not lang
			y += h
	if deckel:
		_plattenlage(a - Vector3(0.03, 0, 0.03), b + Vector3(0.03, 0, 0.03), 0.16, toene)


## Obere Lage aus schief gebrochenen Platten, oben eben mit dem Kasten
func _plattenlage(a: Vector3, b: Vector3, dick: float, toene: Array[Color]) -> void:
	var laengs := b.x - a.x > b.z - a.z
	var l := b.x - a.x if laengs else b.z - a.z
	var q := b.z - a.z if laengs else b.x - a.x
	var reihen := maxi(1, roundi(q / 0.85))
	for r in reihen:
		var x := 0.0
		while x < l - 0.01:
			var g := f.z(0.6, 1.3)
			if l - x - g < 0.5:
				g = l - x
			var u := Vector2(x + 0.008, q * r / reihen + 0.008)
			var o := Vector2(x + g - 0.008, q * (r + 1) / reihen - 0.008)
			var p0 := Vector3(a.x + (u.x if laengs else u.y), b.y - dick, a.z + (u.y if laengs else u.x))
			var p1 := Vector3(a.x + (o.x if laengs else o.y), b.y - f.z(0.0, 0.015), a.z + (o.y if laengs else o.x))
			f.stein("matt", p0, p1, toene[0].lerp(toene[1], f.z(0.2, 1.0)), toene[1].lerp(FRISCH[1], f.z(0.0, 0.5)), 0.02, 4, 0.035)
			x += g


## Gebrochene Blöcke, auf Kanthölzern gestapelt, mit Keillöchern in der Bruchkante
func _blockstapel(a: Vector3, b: Vector3, toene: Array[Color] = FRISCH) -> void:
	_glatt("matt", a + Vector3(0.2, 0, 0.2), b - Vector3(0.2, 0.2, 0.2), FUGE, FUGE)
	var g := b - a
	var lagen := maxi(1, roundi(g.y / 0.78))
	var laengs := g.x > g.z
	for r in lagen:
		var u := a.y + g.y * r / lagen
		var o := a.y + g.y * (r + 1) / lagen
		var holz := 0.04 if r else 0.0
		if holz > 0.0:  # Kanthölzer zwischen den Lagen
			for t: float in [0.1, 0.37, 0.63, 0.9]:
				var m := a.lerp(b, t)
				if laengs:
					f.balken("matt", Vector3(m.x, u + 0.02, a.z + 0.02), Vector3(m.x + f.z(-0.05, 0.05), u + 0.02, b.z - 0.02), 0.16, 0.04, HOLZ)
				else:
					f.balken("matt", Vector3(a.x + 0.02, u + 0.02, m.z), Vector3(b.x - 0.02, u + 0.02, m.z + f.z(-0.05, 0.05)), 0.16, 0.04, HOLZ)
		var lang := g.x if laengs else g.z
		var n := maxi(1, roundi(lang / f.z(1.0, 1.7)))
		var schnitt := [0.0]
		for k in n - 1:
			schnitt.append((k + 1.0 + f.z(-0.2, 0.2)) / n)
		schnitt.append(1.0)
		for k in n:
			var p := Vector3(a.x + f.z(0, 0.05), u + holz, a.z + f.z(0, 0.05))
			var q := Vector3(b.x - f.z(0, 0.05), o - (0.0 if r == lagen - 1 else f.z(0.0, 0.03)), b.z - f.z(0, 0.05))
			var i := 0 if laengs else 2
			p[i] = a[i] + schnitt[k] * lang + 0.012
			q[i] = a[i] + schnitt[k + 1] * lang - 0.012
			var ton := toene[0].lerp(toene[1], f.z(0.0, 0.8)).lerp(toene[2], 0.6 if wuerfel(5) == 0 else 0.0)
			var loecher := []
			for s: float in [-1.0, 1.0]:  # Keillöcher an der Oberkante
				if wuerfel(2):
					continue
				var c := 2 - i
				var aussen := Vector3.ZERO
				aussen[c] = s
				for e in int((q[i] - p[i] - 0.3) / 0.19):
					var m := Vector3(0, q.y - 0.2, 0)
					m[i] = p[i] + 0.22 + e * 0.19
					m[c] = q[c] if s > 0.0 else p[c]
					loecher.append([m, aussen])
			_rohblock(p, q, ton, toene[1].lightened(0.12), loecher)


## Trocken aufgeschichteter Bruchstein, füllt seinen Kasten
func _bruchhaufen(a: Vector3, b: Vector3) -> void:
	_glatt("matt", a + Vector3(0.24, 0, 0.24), b - Vector3(0.24, 0.24, 0.24), FUGE, FUGE)
	var g := b - a
	var ny := maxi(2, roundi(g.y / 0.36))
	for r in ny:
		var nx := maxi(2, roundi(g.x / f.z(0.45, 0.7)))
		var nz := maxi(2, roundi(g.z / f.z(0.45, 0.7)))
		for x in nx:
			for z in nz:
				if x > 0 and x < nx - 1 and z > 0 and z < nz - 1 and r < ny - 1:
					continue
				var h := Vector3(g.x / nx, g.y / ny, g.z / nz) * 0.5
				var m := a + Vector3((x * 2 + 1) * h.x, (r * 2 + 1) * h.y, (z * 2 + 1) * h.z)
				f.lage = Transform3D(Basis(Vector3.UP, f.z(-0.16, 0.16)) * Basis(Vector3.RIGHT, f.z(-0.05, 0.05)), m)
				var ton := FELS[0].lerp(FRISCH[1], f.z(0.05, 0.75))
				f.stein("matt", -h * Vector3(1.03, 1.06, 1.03), h * Vector3(1.03, 1.0, 1.03), ton, ton.lightened(0.18), 0.12, 6, 0.04)
	f.lage = Transform3D.IDENTITY


# --- Lampen ---

## Ruhig brennende Flamme, züngelt nicht
func _schein(o: Vector3, g: float) -> void:
	f.rohr("glut", [o, o + Vector3(0, g * 0.45, 0), o + Vector3(0.01, g * 1.1, 0), o + Vector3(0.0, g * 1.9, 0)], [g * 0.22, g * 0.42, g * 0.26, 0.0], 7, Color("fff0b0", 0.0), Color("ffac3c", 0.0))


func _warm(o: Vector3, weit := 6.0, kraft := 1.9) -> void:
	_b.lage = Transform3D.IDENTITY
	_lampe(o, LICHT, weit, kraft)


## Tönerne Öllampe
func _oellampe(o: Vector3, g := 1.0) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, f.z(-0.6, 0.6)).scaled(Vector3.ONE * g), o)
	f.dreh("matt", [Vector2(0.06, 0), Vector2(0.12, 0.03), Vector2(0.13, 0.065), Vector2(0.08, 0.095), Vector2(0.02, 0.085)], 10, [TON_LAMPE.darkened(0.2), TON_LAMPE, TON_LAMPE.lightened(0.1), TON_LAMPE.darkened(0.3)])
	f.rohr("matt", [Vector3(0, 0.055, 0.09), Vector3(0, 0.075, 0.19)], [0.045, 0.03], 6, TON_LAMPE, TON_LAMPE.lightened(0.1))
	_schein(Vector3(0, 0.085, 0.185), 0.085)
	f.lage = alt


## Laterne aus Bronzestäben um einen leuchtenden Kern, hängt an ihrem Haken bei o
func _laterne(o: Vector3, g := 1.0) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, f.z(0, TAU)).scaled(Vector3.ONE * g), o)
	var bronze := Color("8a6238")
	f.rohr("matt", [Vector3(0, 0, 0), Vector3(0, -0.24, 0)], [0.014, 0.014], 5, EISEN, EISEN)
	f.dreh("matt", [Vector2(0.2, -0.42), Vector2(0.16, -0.36), Vector2(0.07, -0.26), Vector2(0.0, -0.23)], 8, [bronze.lightened(0.15), bronze, bronze.darkened(0.1)])
	f.dreh("matt", [Vector2(0.02, -0.86), Vector2(0.15, -0.84), Vector2(0.17, -0.78), Vector2(0.02, -0.78)], 8, [bronze.darkened(0.2), bronze, bronze.lightened(0.2)])
	f.dreh("glut", [Vector2(0.1, -0.78), Vector2(0.125, -0.62), Vector2(0.11, -0.42)], 8, [Color("ffd27a", 0.0), Color("ff9a38", 0.0)])
	for k in 6:
		var w := TAU * k / 6.0
		f.rohr("matt", [Vector3(cos(w) * 0.155, -0.8, sin(w) * 0.155), Vector3(cos(w) * 0.155, -0.4, sin(w) * 0.155)], [0.013, 0.013], 4, bronze, bronze.lightened(0.15))
	f.lage = alt


## Ausgebrochene Lücke im Fels, darin auf einem rohen Block eine einzelne Öllampe. Die Wand liegt bei z = 0.
func _lampennische(t: Transform3D, x: float, y: float) -> void:
	f.lage = t * _ort(Vector3(x, y, 0.0))
	f.stein("matt", Vector3(-0.7, -0.3, -0.3), Vector3(0.7, 1.15, 0.0), FELS[0].darkened(0.1), FELS[1].darkened(0.1), 0.05, 6, 0.05)
	f.stein("matt", Vector3(-0.42, -0.24, -0.05), Vector3(0.36, 0.0, 0.4), FELS[1], FRISCH[0], 0.07, 6, 0.06)
	_oellampe(Vector3(-0.02, 0.0, 0.16), 1.7)
	f.lage = Transform3D.IDENTITY
	_warm(t * Vector3(x, y + 0.5, 0.85), 8.0, 2.1)


## Seil quer über die Grube, daran Laternen
func _lampenseil(a: Vector3, b: Vector3, zahl: int, tief: float) -> void:
	f.lage = Transform3D.IDENTITY
	var p := range(17).map(func(k: int) -> Vector3:
		var t := k / 16.0
		return a.lerp(b, t) - Vector3(0, tief * 4.0 * t * (1.0 - t), 0))
	f.rohr("matt", p, p.map(func(_v: Vector3) -> float: return 0.028), 5, SEIL.darkened(0.45), SEIL.darkened(0.25))
	for k in zahl:
		var t := (k + 0.5) / zahl + f.z(-0.03, 0.03)
		var o := a.lerp(b, t) - Vector3(0, tief * 4.0 * t * (1.0 - t), 0)
		_laterne(o, 1.15)
		_warm(o - Vector3(0, 0.95, 0), 11.0, 3.2)


# --- Kästen ---

var _stand := 0


func _zufall_weiter() -> void:
	f.wuerfel.state = STAND[_stand % STAND.size()]
	_stand += 1


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = Transform3D.IDENTITY
	_ton = [FELS[0], FELS[1], FRISCH[1]]
	match art:
		"crate":
			match i % 3:
				0:
					_balkenstapel(a, b)
				1:
					_blockstapel(a, b)
				_:
					_bruchhaufen(a, b)
		"verschlag":
			_blockstapel(a, b, FRISCH if i % 2 else ALTGOLD)
		"plane":
			_bohlen(a, Vector3(b.x, a.y + 0.16, b.z), 2, 0.3, BRETT.darkened(0.15))
			_glatt("matt", a + Vector3(0.3, 0.1, 0.3), b - Vector3(0.3, 0.45, 0.3), HOLZ, HOLZ)
			_plane(a + Vector3(0, 0.1, 0), b + Vector3(0, 0.1, 0), Color("a4896c"))
		"saecke":
			_bruchhaufen(a, b)
		"schutt":
			_splitterhaufen(Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5), (b.x - a.x) * 0.5, b.y - a.y, 34)
		"planwagen":
			_steinwagen(a, b)
		"laden_dach", "laden_flach", "laden_brand":
			_huette(a, b, "rund" if art == "laden_brand" else "fach", "", PUTZTON[2] if a.z > 0.0 else PUTZTON[0])
		"turmhaus":
			_huette(a, b, "fach" if a.z < 0.0 else "rund", "brett" if a.z < 0.0 else "fach", PUTZTON[1])
		"gangdach":
			_ladengang(Vector3(a.x, WEGHOCH, a.z), b)
		"zisterne":
			_kalkofen(a, b)
		"brunnenpfeiler":
			_holzkasten(a, b)
		"trog":
			for s in 4:
				var q := _seite(a, b, s)
				_felswand((q[0] as Transform3D) * _ort(Vector3(0, 0, -0.04)), -q[1], q[1], 0.0, b.y - 0.14, 0.34, 0.5, 0.3, FELS_KALT)
			_glatt("matt", a + Vector3(0.1, 0, 0.1), Vector3(b.x - 0.1, b.y - 0.28, b.z - 0.1), FUGE, FUGE)
			for q: Array in [[a.x, a.x + 0.3, a.z, b.z], [b.x - 0.3, b.x, a.z, b.z]]:
				_plattenlage(Vector3(q[0], 0, q[2]), Vector3(q[1], b.y, q[3]), 0.2, FRISCH)
			f.platt("matt", PackedVector3Array([Vector3(a.x + 0.2, 0.9, a.z), Vector3(b.x - 0.2, 0.9, a.z), Vector3(b.x - 0.2, 0.9, b.z), Vector3(a.x + 0.2, 0.9, b.z)]), Vector3.UP, Color("41605f"))
		"aquaedukt":
			_felsrippe(a, b)
			_zufall_weiter()
		"laube":
			_bruchwand(a, b)
			_zufall_weiter()
		"stufe":
			f.stein("matt", Vector3(a.x + 0.01, b.y - 0.43, a.z + 0.004), Vector3(b.x - 0.01, b.y, b.z - 0.004), FELS[0].lerp(FELS[1], f.z(0.2, 0.9)), FRISCH[0], 0.012, 4, 0.045)
			if b.y > 0.9:
				var s := 3 if a.x > 0.0 else 1
				var q := _seite(a, b, s)
				_felswand((q[0] as Transform3D) * _ort(Vector3(0, 0, -0.03)), -q[1], q[1], 0.0, b.y - a.y - 0.38, 0.5, 0.9, 0.3, FELS)
		_:
			super(art, a, b, i)


## Schütte aus Bruchsplittern
func _splitterhaufen(o: Vector3, r: float, h: float, n: int) -> void:
	for k in n:
		var w := f.z(0, TAU)
		var weit := sqrt(f.z(0, 1))
		var g := f.z(0.12, 0.42) * (1.25 - weit * 0.6)
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)) * Basis(Vector3.RIGHT, f.z(-0.35, 0.35)), o + Vector3(cos(w) * r * weit * 0.9, (1.0 - weit) * h * 0.5, sin(w) * r * weit * 0.65))
		var c := FELS[0].lerp(FRISCH[1], f.z(0.1, 1.0))
		f.stein("matt", Vector3(-g, -g * 0.4, -g * 0.7), Vector3(g, g * 0.55, g * 0.7), c, c.lightened(0.15), 0.2, 6, 0.03)
	f.lage = Transform3D.IDENTITY


## Schwerer Karren mit festgezurrten Blöcken
func _steinwagen(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var l := (b.z - a.z) * 0.5
	var w := (b.x - a.x) * 0.5
	var h := b.y - a.y
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(m.x, a.y, m.z))
	var hin := f.lage
	_glatt("matt", Vector3(-l + 0.4, 0.05, -w + 0.35), Vector3(l - 0.4, 0.8, w - 0.35), HOLZ.darkened(0.45), HOLZ.darkened(0.3))
	for s: float in [-1.0, 1.0]:
		_balken_grob(Vector3(-l, 0.72, s * (w - 0.42)), Vector3(l, 0.72, s * (w - 0.42)), 0.26, 0.24)
		for x: float in [-l * 0.66, 0.0, l * 0.66]:
			_rolle(Vector3(x, 0.6, s * (w - 0.14)), 0.6, 0.24)
	_bohlen(Vector3(-l, 0.84, -w + 0.06), Vector3(l, 0.98, w - 0.06), 2, 0.34, BRETT.darkened(0.1))
	var x := -l + 0.06
	for g: float in [0.31, 0.4, 0.29]:
		var x1 := x + (l * 2.0 - 0.12) * g
		f.lage = hin
		for q: float in [x + 0.3, x1 - 0.3]:
			f.balken("matt", Vector3(q, 1.03, -w + 0.1), Vector3(q, 1.03, w - 0.1), 0.14, 0.1, HOLZ)
		var o := h - (0.0 if g > 0.35 else 0.06)
		_rohblock(Vector3(x + 0.03, 1.08, -w + 0.05), Vector3(x1 - 0.03, o, w - 0.05), FRISCH[0].lerp(FRISCH[1], f.z(0.1, 0.8)), FRISCH[1].lightened(0.08))
		var mx := (x + x1) * 0.5 + f.z(-0.1, 0.1)
		f.rohr("matt", [Vector3(mx, 0.9, -w + 0.02), Vector3(mx, o - 0.08, -w + 0.02), Vector3(mx, o + 0.02, -w + 0.12), Vector3(mx, o + 0.02, w - 0.12), Vector3(mx, o - 0.08, w - 0.02), Vector3(mx, 0.9, w - 0.02)], [0.03, 0.03, 0.03, 0.03, 0.03, 0.03], 5, SEIL.darkened(0.3), SEIL)
		x = x1
	f.lage = hin
	_laterne(Vector3(-l + 0.02, 1.75, w - 0.02), 0.8)
	f.lage = Transform3D.IDENTITY
	_warm(hin * Vector3(-l - 0.35, 1.3, w + 0.35), 5.5, 1.5)


## Gebäude aus Holz und Lehm, nie aus dem Stein der Wände. unten und oben: fach, rund oder brett. Mit oben hat es ein Dach.
func _huette(a: Vector3, b: Vector3, unten: String, oben: String, putz: Color) -> void:
	var turm := oben != ""
	var wand := b.y - a.y - (0.1 if turm else 0.16)
	var erd := 2.55 if turm else wand
	_glatt("matt", a + Vector3(0.24, 0, 0.24), Vector3(b.x - 0.24, a.y + wand - 0.02, b.z - 0.24), FUGE, FUGE)
	for s in 4:
		var q := _seite(a, b, s)
		var t: Transform3D = q[0]
		var l: float = q[1]
		_bauwand(t, l, 0.0, erd, unten, putz, s)
		var x := -l + 1.0
		var tor := s % 2 == 0
		while x < l - 0.7:
			if tor:
				_holztor(t, x)
			else:
				_warmfenster(t * _ort(Vector3(0, 0, -0.085)), x, 1.0, 1.7, true)
			tor = not tor
			x += f.z(1.7, 2.3)
		if turm:
			_bauwand(t, l, erd + 0.12, wand, oben, putz.lerp(PUTZTON[0], 0.5), s)
			f.lage = t
			var kurz := 0.08 * (s % 2)  # an den Ecken nie bündig
			_balken_grob(Vector3(-l + kurz, erd + 0.06 + kurz * 0.3, -0.09), Vector3(l - kurz, erd + 0.06 + kurz * 0.3, -0.09), 0.24, 0.24)
			for x1: float in ([-l * 0.5, l * 0.5] if l > 1.5 else []):
				_warmfenster(t * _ort(Vector3(0, 0, -0.085)), x1, 3.25, 4.05, true)
				if (s + int(x1 > 0.0)) % 3 == 0:
					_warm(t * Vector3(x1, 3.6, 0.8), 4.5, 1.1)
	f.lage = Transform3D.IDENTITY
	if turm:
		f.lage = _ort(Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5))
		if a.z < 0.0:
			f.dach(b.x - a.x + 0.3, b.z - a.z + 0.3, a.y + wand, 0.5, Color("9a5a44"), Color("6a3c38"), HOLZ)
		else:
			f.dach(b.x - a.x + 0.3, b.z - a.z + 0.3, a.y + wand, 0.5, Color("8c7468"), Color("5c4a4c"), HOLZ)
		f.lage = Transform3D.IDENTITY
	else:
		_bohlen(Vector3(a.x - 0.08, b.y - 0.15, a.z + 0.004), Vector3(b.x + 0.08, b.y, b.z - 0.004), 0 if b.x - a.x < b.z - a.z else 2, 0.34, BRETT.darkened(0.12))


## Eine Wandseite in Holzbauweise, z = 0 ist die Außenkante
func _bauwand(t: Transform3D, l: float, y0: float, y1: float, art: String, putz: Color, s: int) -> void:
	f.lage = t
	match art:
		"rund":  # liegende Stämme, an den Ecken verkämmt
			var n := roundi((y1 - y0) / 0.29)
			var h := (y1 - y0) / n
			for k in n:
				var y := y0 + (k + 0.5) * h
				var ende := l + (0.02 if (k + s) % 2 else -0.24)
				_stamm(Vector3(-ende, y, -0.15), Vector3(ende, y + f.z(-0.012, 0.012), -0.15), h * 0.54)
		"brett":
			var x := -l + 0.03
			while x < l - 0.05:
				var g := minf(f.z(0.2, 0.34), l - 0.03 - x)
				if l - 0.03 - x - g < 0.12:
					g = l - 0.03 - x
				f.quader("matt", Vector3(x + 0.006, y0, -0.14), Vector3(x + g - 0.006, y1 - f.z(0.0, 0.05), -0.06 + f.z(-0.014, 0.014)), HOLZ.lerp(EICHE_HELL, f.z(0.0, 0.8)).darkened(f.z(0.0, 0.22)), EICHE_HELL, 0.012, 0.012)
				x += g
			for y: float in [y0 + 0.35, y1 - 0.4]:
				_balken_grob(Vector3(-l + 0.1, y, -0.05), Vector3(l - 0.1, y, -0.05), 0.12, 0.16)
			for e: float in ([-l + 0.09, l - 0.09] if s % 2 == 0 else []):
				_balken_grob(Vector3(e, y0, -0.09), Vector3(e, y1, -0.09), 0.18, 0.18, 0.0, Vector3.BACK)
		_:  # Fachwerk mit Lehmputz, stellenweise bis aufs Flechtwerk abgeplatzt
			var n := maxi(2, roundi(l * 2.0 / 1.35))
			for k in n:
				_lehmfeld(lerpf(-l, l, float(k) / n), lerpf(-l, l, (k + 1.0) / n), y0, y1, putz, wuerfel(5) < 2)
			f.lage = t
			for k in n + 1:
				if s % 2 and k % n == 0:
					continue  # den Eckpfosten stellt die Nachbarseite
				var x := clampf(lerpf(-l, l, float(k) / n), -l + 0.09, l - 0.09)
				_balken_grob(Vector3(x, y0, -0.08), Vector3(x + (f.z(-0.03, 0.03) if k % n else 0.0), y1, -0.08), 0.19, 0.18, f.z(-0.02, 0.02), Vector3.BACK)
			for y: float in [y0 + 0.09, y1 - 0.09]:
				var kurz := 0.06 * (s % 2)
				_balken_grob(Vector3(-l + kurz, y + kurz * 0.3, -0.075), Vector3(l - kurz, y + kurz * 0.3, -0.075), 0.18, 0.2)
			_balken_grob(Vector3(-l + 0.16, y0 + 0.2, -0.085), Vector3(lerpf(-l, l, 1.0 / n) - 0.1, y1 - 0.2, -0.085), 0.13, 0.14, 0.04, Vector3.BACK)
			_balken_grob(Vector3(l - 0.16, y0 + 0.2, -0.085), Vector3(lerpf(-l, l, 1.0 - 1.0 / n) + 0.1, y1 - 0.2, -0.085), 0.13, 0.14, 0.04, Vector3.BACK)
	f.lage = Transform3D.IDENTITY


## Rundholz mit hellen Schnittflächen
func _stamm(a: Vector3, b: Vector3, r: float) -> void:
	var c := HOLZ.lerp(EICHE_HELL, f.z(0.0, 0.7)).darkened(f.z(0.05, 0.25))
	var d := (b - a).normalized()
	var x := Vector3.UP.cross(d).normalized()
	if x.length() < 0.5:
		x = Vector3.RIGHT
	var y := d.cross(x)
	var n := clampi(roundi(a.distance_to(b) / 0.8), 2, 6)
	var grund := []  # Querschnitt: 10 Kanten, zwei davon sind lange Risse in der Rinde
	for k in 10:
		grund.append(f.z(0.93, 1.03))
	var riss := [wuerfel(10), wuerfel(10)]
	var ringe := []
	for i in n + 1:
		var m := a.lerp(b, float(i) / n)
		if i > 0 and i < n:
			m += (x * f.z(-0.05, 0.05) + y * f.z(-0.05, 0.05)) * r
		var ring := []
		for k in 10:
			var w := TAU * k / 10.0
			var g: float = grund[k] * f.z(0.96, 1.03)
			if k in riss and i > 0 and i < n:
				g *= 0.8
			ring.append(m + (x * cos(w) + y * sin(w)) * r * g)
		ringe.append(ring)
	var ast := Vector2i(wuerfel(n), wuerfel(10))
	for i in n:
		for k in 10:
			var j := (k + 1) % 10
			var p := PackedVector3Array([ringe[i][k], ringe[i][j], ringe[i + 1][j], ringe[i + 1][k]])
			var nn := (x * cos(TAU * (k + 0.5) / 10.0) + y * sin(TAU * (k + 0.5) / 10.0)).normalized()
			var hell := clampf((f.lage.basis * nn).normalized().y, 0.0, 1.0)
			var ton := c.lerp(EICHE_HELL.lightened(0.05), hell * 0.45).darkened(f.z(0.0, 0.16))
			if (k in riss or j in riss) and i > 0 and i < n - 1:
				ton = ton.darkened(0.3)
			for e: Array in [[0, 1, 2], [0, 2, 3]]:
				var q := (p[e[1]] - p[e[0]]).cross(p[e[2]] - p[e[0]]).normalized()
				if q.dot(nn) < 0.0:
					q = -q
				f.tri("matt", p[e[0]], p[e[1]], p[e[2]], q, q, q, ton, ton, ton)
			if Vector2i(i, k) == ast and r > 0.1:  # abgesägter Ast
				var m := (p[0] + p[1] + p[2] + p[3]) * 0.25
				f.rohr("matt", [m - nn * 0.05, m + nn * 0.025], [r * 0.34, r * 0.26], 6, ton, ton)
				var o := PackedVector3Array()
				var u := nn.cross(d)
				for t in 6:
					o.append(m + nn * 0.027 + (d * cos(TAU * t / 6.0) + u * sin(TAU * t / 6.0)) * r * 0.25)
				f.platt("matt", o, nn, Color("a8764c"))
	for e: Array in [[ringe[0], a, -1.0], [ringe[n], b, 1.0]]:  # Schnittfläche: Jahresringe als Wülste, dazu ein klaffender Spalt
		var nn: Vector3 = d * e[2]
		var spalt := wuerfel(10)
		var ton := Color("bd8f60").darkened(f.z(0.0, 0.14))
		var kreise := []
		for w: Array in [[1.0, 0.0], [0.62, 0.02], [0.5, 0.0]]:
			var kreis := []
			for k in 10:
				var tief := -r * 0.4 if k == spalt and w[0] < 1.0 else float(w[1])
				kreis.append((e[1] as Vector3).lerp(e[0][k], w[0]) + nn * tief)
			kreise.append(kreis)
		var kern: Vector3 = e[1] + nn * 0.018
		for k in 10:
			var j := (k + 1) % 10
			for t: Array in [[kreise[0][k], kreise[0][j], kreise[1][j]], [kreise[0][k], kreise[1][j], kreise[1][k]], [kreise[1][k], kreise[1][j], kreise[2][j]], [kreise[1][k], kreise[2][j], kreise[2][k]], [kreise[2][k], kreise[2][j], kern]]:
				var q: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
				if q.dot(nn) < 0.0:
					q = -q
				f.tri("matt", t[0], t[1], t[2], q, q, q, ton, ton, ton)


## Bretter wie von Hand gespalten: ungleich breit, versetzt gestoßen, mit Rissen und Nägeln
func _bohlen(a: Vector3, b: Vector3, lang: int, breit: float, c: Color, einfach := false) -> void:
	var g := b - a
	if einfach or g.y > 0.3 or lang == 1:
		super(a, b, lang, breit, c, einfach)
		return
	var quer := 2 - lang
	var n := maxi(1, roundi(g[quer] / breit))
	var kanten := [0.0]
	for i in n - 1:
		kanten.append((i + 1.0 + f.z(-0.22, 0.22)) / n)
	kanten.append(1.0)
	for i in n:
		var stoss := [0.0, 1.0]
		if g[lang] > 2.6:
			stoss = [0.0, f.z(0.28, 0.72), 1.0]
		for k in stoss.size() - 1:
			var p := a
			var q := b
			p[quer] = a[quer] + g[quer] * kanten[i] + f.z(0.004, 0.014)
			q[quer] = a[quer] + g[quer] * kanten[i + 1] - f.z(0.004, 0.014)
			p[lang] = a[lang] + g[lang] * stoss[k] + (f.z(0.0, 0.05) if k == 0 else 0.006)
			q[lang] = a[lang] + g[lang] * stoss[k + 1] - (f.z(0.0, 0.05) if k == stoss.size() - 2 else 0.006)
			q.y -= f.z(0.0, 0.022)
			var ton := c.lerp(EICHE_HELL, f.z(0.0, 0.3)).darkened(f.z(0.0, 0.24))
			schnitzer.art = "brett"
			f.stein("matt", p, q, ton, ton.lightened(0.1), 0.008, 2, 0.014)
			schnitzer.art = ""
			var y := q.y - 0.006
			var l: float = q[lang] - p[lang]
			var w: float = q[quer] - p[quer]
			if w < 0.12 or l < 0.5:
				continue
			for e: float in [0.09, l - 0.09]:  # Nägel
				for h: float in [0.25, 0.75]:
					var m := Vector3(0, y, 0)
					m[lang] = p[lang] + e
					m[quer] = p[quer] + w * h
					var kopf := [m + Vector3(-0.022, 0, -0.018), m + Vector3(0.018, 0, -0.022), m + Vector3(0.022, 0, 0.018), m + Vector3(-0.018, 0, 0.022)]
					for t in 4:
						var spitze := m + Vector3(0, 0.02, 0)
						var nn: Vector3 = (kopf[(t + 1) % 4] - kopf[t]).cross(spitze - kopf[t]).normalized()
						nn = nn if nn.y > 0.0 else -nn
						f.tri("matt", kopf[t], kopf[(t + 1) % 4], spitze, nn, nn, nn, EISEN, EISEN, EISEN)


## Karrenrad aus dicken Bohlen, von Hand rund geschlagen, mit Querhölzern, Nabe und genageltem Eisenreif
func _rolle(m: Vector3, r: float, dick: float) -> void:
	var alt := f.lage
	f.lage = alt * _ort(m)
	var h := dick * 0.5
	var n := 4 if r < 1.0 else 7
	for k in n:
		var u := -r * 0.97 + r * 1.94 * k / n
		var o := u + r * 1.94 / n
		var t := h * f.z(0.55, 0.72)
		var fl: Array = Form._quader(Vector3(u + 0.006, -r, -t), Vector3(o - 0.006, r, t))
		for w in 14:
			var nn := Vector3(cos(TAU * w / 14.0), sin(TAU * w / 14.0), 0)
			fl = Form._schnitt(fl, nn, r * 0.95)
		var ton := HOLZ.lerp(EICHE_HELL, f.z(0.1, 0.8)).darkened(f.z(0.0, 0.2))
		f.koerper("matt", fl, 0.012, ton, ton.lightened(0.1))
	for s: float in [-1.0, 1.0]:
		for y: float in [-r * 0.45, r * 0.45]:
			var l := r * 0.76
			f.stein("matt", Vector3(-l, y - r * 0.09, s * h * 0.8 - h * 0.18), Vector3(l, y + r * 0.09, s * h * 0.8 + h * 0.18), HOLZ.darkened(0.1), EICHE_HELL, 0.03, 3, 0.015)
	for k in 14:
		var w0 := TAU * k / 14.0
		var w1 := TAU * (k + 1) / 14.0
		var i0 := Vector3(cos(w0), sin(w0), 0)
		var i1 := Vector3(cos(w1), sin(w1), 0)
		var mm := (i0 + i1).normalized()
		var c := EISEN.lerp(Color("6e4030"), f.z(0.0, 0.6))
		var z := Vector3(0, 0, h)
		f.platt("matt", PackedVector3Array([i0 * r - z, i1 * r - z, i1 * r + z, i0 * r + z]), mm, c)
		for s: float in [-1.0, 1.0]:
			f.platt("matt", PackedVector3Array([i0 * r + z * s, i1 * r + z * s, i1 * r * 0.93 + z * s, i0 * r * 0.93 + z * s]), Vector3(0, 0, s), c.lightened(0.08))
			f.platt("matt", PackedVector3Array([i0 * r * 0.93 + z * s, i1 * r * 0.93 + z * s, i1 * r * 0.93, i0 * r * 0.93]), -mm, c.darkened(0.15))
	f.stein("matt", Vector3(-r * 0.2, -r * 0.2, -h * 1.15), Vector3(r * 0.2, r * 0.2, h * 1.15), EICHE, EICHE_HELL, 0.04, 6, 0.02)
	f.lage = alt


## Geländer aus krummen Stangen, an die Pfosten gebunden
func _reling(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var n := maxi(1, roundi((b.x - a.x) / 1.7))
	var vor := Vector3.ZERO
	for i in n + 1:
		var x := lerpf(a.x + 0.09, b.x - 0.09, float(i) / n)
		_stamm(Vector3(x, a.y - 0.05, m.z), Vector3(x + f.z(-0.03, 0.03), b.y + f.z(0.02, 0.1), m.z), f.z(0.062, 0.072))
		for y: float in [0.45, 0.88]:
			f.rohr("matt", [Vector3(x, a.y + y - 0.045, m.z), Vector3(x, a.y + y + 0.045, m.z)], [0.085, 0.085], 7, SEIL.darkened(0.35), SEIL.darkened(0.1))
	for y: float in [0.45, 0.88]:
		var x := a.x + 0.02
		while x < b.x - 0.05:
			var g := minf(f.z(2.8, 4.6), b.x - 0.02 - x)
			if b.x - x - g < 1.0:
				g = b.x - 0.02 - x
			_stamm(Vector3(x, a.y + y + f.z(-0.02, 0.02), m.z), Vector3(x + g, a.y + y + f.z(-0.02, 0.02), m.z), 0.046)
			x += g


## Schwerer Rohblock im Kasten a bis b: schiefe Seiten, abgeschlagene Kanten, auf jeder Seite Risse und Hiebspuren
func _rohblock(a: Vector3, b: Vector3, ton: Color, oben: Color, loecher := []) -> void:
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	var kl := minf(h.x, minf(h.y, h.z))
	var fl: Array = Form._quader(a, b)
	for ax in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3(f.z(-0.015, 0.015), f.z(-0.015, 0.015), f.z(-0.015, 0.015))
			n[ax] = s
			if ax == 1:
				n = Vector3(0, s, 0)
			n = n.normalized()
			var e := Vector3(signf(n.x), signf(n.y), signf(n.z)) * h
			var d := n.dot(m + e) - (0.0 if ax == 1 else f.z(0.0, 0.03))
			fl = Form._schnitt(fl, n, d)
	for i in 9:
		var e := Vector3(1 if wuerfel(2) else -1, 1 if wuerfel(4) else -1, 1 if wuerfel(2) else -1)
		var n := e * Vector3(f.z(0.2, 1.0), f.z(0.2, 1.0), f.z(0.2, 1.0))
		if wuerfel(3):
			n[wuerfel(3)] *= 0.12
		n = n.normalized()
		var d := n.dot(m + e * h) - kl * (f.z(0.18, 0.32) if wuerfel(4) == 0 else f.z(0.04, 0.15))
		fl = Form._schnitt(fl, n, d)
	schnitzer.art = "block"
	schnitzer.loecher = loecher
	f.koerper("matt", fl, minf(0.05, kl * 0.16), ton, oben, 0.07)
	schnitzer.art = ""
	schnitzer.loecher = []


## Von Hand verstrichener Lehm: beulige Fläche aus vielen kleinen Facetten
func _lehmfeld(x0: float, x1: float, y0: float, y1: float, putz: Color, kaputt: bool) -> void:
	var nx := maxi(2, roundi((x1 - x0) / 0.42))
	var ny := maxi(3, roundi((y1 - y0) / 0.42))
	var pkt := []
	for j in ny + 1:
		for i in nx + 1:
			var rand := i == 0 or i == nx or j == 0 or j == ny
			pkt.append(Vector3(lerpf(x0, x1, float(i) / nx) + (0.0 if rand else f.z(-0.09, 0.09)), lerpf(y0, y1, float(j) / ny) + (0.0 if rand else f.z(-0.09, 0.09)), -0.1 + (0.0 if rand else f.z(-0.02, 0.05))))
	var loch := Vector2i(wuerfel(nx), 1 + wuerfel(ny - 1)) if kaputt else Vector2i(-9, -9)
	for j in ny:
		for i in nx:
			var q := [pkt[j * (nx + 1) + i], pkt[j * (nx + 1) + i + 1], pkt[(j + 1) * (nx + 1) + i + 1], pkt[(j + 1) * (nx + 1) + i]]
			if Vector2i(i, j) == loch or Vector2i(i, j) == loch + Vector2i(1, 0):
				var u: float = minf(q[0].y, q[1].y)
				var o: float = maxf(q[2].y, q[3].y)
				f.platt("matt", PackedVector3Array([Vector3(q[0].x - 0.05, u, -0.17), Vector3(q[1].x + 0.05, u, -0.17), Vector3(q[1].x + 0.05, o, -0.17), Vector3(q[0].x - 0.05, o, -0.17)]), Vector3.BACK, Color("6a4a3a"))
				for k in 5:
					var y := lerpf(u, o, (k + 0.5) / 5.0)
					f.rohr("matt", [Vector3(q[0].x - 0.05, y, -0.15), Vector3((q[0].x + q[1].x) * 0.5, y + 0.01, -0.125 if k % 2 else -0.15), Vector3(q[1].x + 0.05, y, -0.15)], [0.026, 0.026, 0.026], 5, EICHE, EICHE_HELL)
				continue
			for e: Array in [[0, 1, 2], [0, 2, 3]]:
				var n: Vector3 = (q[e[1]] - q[e[0]]).cross(q[e[2]] - q[e[0]]).normalized()
				var c := putz.lerp(PUTZTON[1].darkened(0.2), 0.55 * smoothstep(y0 + 0.9, y0, (q[e[0]].y + q[e[2]].y) * 0.5)).darkened(f.z(0.0, 0.08))
				f.tri("matt", q[e[0]], q[e[1]], q[e[2]], n, n, n, c, c, c)


## Bohlentür im Balkenrahmen
func _holztor(t: Transform3D, x: float) -> void:
	f.lage = t
	var ton: Color = [Color("7a4c30"), Color("4f7f7c"), Color("8a5636")][wuerfel(3)]
	for k in 4:
		f.quader("matt", Vector3(x - 0.46 + k * 0.23, 0.0, -0.1), Vector3(x - 0.46 + (k + 1) * 0.23 - f.z(0.006, 0.02), 1.88 - f.z(0.0, 0.05), 0.035 + f.z(0.0, 0.024)), ton.darkened(f.z(0.0, 0.3)), ton.lightened(0.1), 0.012, 0.012)
	for y: float in [0.4, 1.45]:
		_block(Vector3(x - 0.44, y - 0.05, 0.03), Vector3(x + 0.44, y + 0.05, 0.075), EISEN, EISEN.lightened(0.25), 0.01)
	for s: float in [-1.0, 1.0]:
		_balken_grob(Vector3(x + s * 0.55, 0, 0.0), Vector3(x + s * 0.54, 1.88, 0.0), 0.18, 0.18, 0.0, Vector3.BACK)
	_balken_grob(Vector3(x - 0.74, 1.99, 0.01), Vector3(x + 0.74, 1.99, 0.01), 0.2, 0.2)
	f.lage = Transform3D.IDENTITY


## Kasten aus gekreuzten Stämmen, mit Bruchstein gefüllt
func _holzkasten(a: Vector3, b: Vector3) -> void:
	_glatt("matt", a + Vector3(0.3, 0, 0.3), b - Vector3(0.3, 0.12, 0.3), FELS[0].darkened(0.35), FELS[0])
	var n := roundi((b.y - a.y - 0.12) / 0.26)
	var h := (b.y - a.y - 0.12) / n
	for k in n:
		var y := a.y + (k + 0.5) * h
		for e in 2:
			if k % 2:
				var z := a.z + 0.15 if e else b.z - 0.15
				_stamm(Vector3(a.x + 0.01, y, z), Vector3(b.x - 0.01, y, z), h * 0.56)
			else:
				var x := a.x + 0.15 if e else b.x - 0.15
				_stamm(Vector3(x, y, a.z + 0.01), Vector3(x, y, b.z - 0.01), h * 0.56)
		for s in 4:  # Füllsteine in den Lücken
			if (s % 2 == 0) == (k % 2 == 1):
				continue
			var q := _seite(a, b, s)
			var l: float = q[1] - 0.3
			var x := -l
			while x < l - 0.1:
				var g := minf(f.z(0.25, 0.5), l - x)
				f.lage = q[0]
				var c := FELS[0].lerp(FRISCH[1], f.z(0.1, 0.8))
				f.stein("matt", Vector3(x, y - a.y - h * 0.5, -0.32), Vector3(x + g - 0.01, y - a.y + h * 0.5, -0.1 + f.z(-0.05, 0.03)), c, c.lightened(0.15), 0.08, 3, 0.025)
				x += g
			f.lage = Transform3D.IDENTITY
	_bohlen(Vector3(a.x, b.y - 0.13, a.z), b, 2, 0.32, BRETT.darkened(0.08))


## Stapel aus Rundholz, füllt seinen Kasten
func _balkenstapel(a: Vector3, b: Vector3) -> void:
	var laengs := b.x - a.x > b.z - a.z
	var breit := b.z - a.z if laengs else b.x - a.x
	var ny := maxi(2, roundi((b.y - a.y) / 0.32))
	var h := (b.y - a.y) / ny
	var nq := maxi(2, roundi(breit / h))
	_glatt("matt", a + Vector3(0.2, 0, 0.2), b - Vector3(0.2, h * 0.6, 0.2), RISS, RISS)
	for r in ny:
		for k in nq:
			var y := a.y + (r + 0.5) * h
			var q := (k + 0.5) / nq * breit
			var e := f.z(0.0, 0.07)
			if laengs:
				_stamm(Vector3(a.x + e, y, a.z + q), Vector3(b.x - f.z(0.0, 0.07), y, a.z + q), minf(h, breit / nq) * 0.52)
			else:
				_stamm(Vector3(a.x + q, y, a.z + e), Vector3(a.x + q, y, b.z - f.z(0.0, 0.07)), minf(h, breit / nq) * 0.52)


## Fenster mit Licht dahinter, Steinrahmen und Eisenstäben
func _warmfenster(t: Transform3D, x: float, u: float, o: float, holz := false) -> void:
	f.lage = t
	var h := 0.32
	f.tri("glut", Vector3(x - h, u, 0.128), Vector3(x + h, u, 0.128), Vector3(x + h, o, 0.128), Vector3.BACK, Vector3.BACK, Vector3.BACK, Color("ffd480", 0.0), Color("ffc468", 0.0), Color("e88434", 0.0))
	f.tri("glut", Vector3(x - h, u, 0.128), Vector3(x + h, o, 0.128), Vector3(x - h, o, 0.128), Vector3.BACK, Vector3.BACK, Vector3.BACK, Color("ffd480", 0.0), Color("e88434", 0.0), Color("d8702c", 0.0))
	for k in 3:
		var q := x - h + 0.16 * (k + 1)
		f.rohr("matt", [Vector3(q, u, 0.14), Vector3(q, o, 0.14)], [0.013, 0.013], 5, EISEN, EISEN)
	for e: Array in [[x - h - 0.16, x - h + 0.01, u, o], [x + h - 0.01, x + h + 0.16, u, o], [x - h - 0.22, x + h + 0.22, u - 0.15, u + 0.01], [x - h - 0.24, x + h + 0.24, o - 0.01, o + 0.19]]:
		f.stein("matt", Vector3(e[0], e[2], 0.0), Vector3(e[1], e[3], 0.165 if holz else 0.19), HOLZ if holz else FRISCH[0], EICHE_HELL if holz else FRISCH[1], 0.07, 5, 0.025)
	f.lage = Transform3D.IDENTITY


## Bretterschuppen zum Durchlaufen, innen 2,2 m hoch
func _ladengang(a: Vector3, b: Vector3) -> void:
	var hoch := 2.2
	var l := (b.x - a.x) * 0.5
	var w := (b.z - a.z) * 0.5
	var m := Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5)
	for s: float in [-1.0, 1.0]:
		f.lage = Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), m)
		var x := -l + 0.1
		while x < l - 0.12:  # Bretter, von beiden Seiten zu sehen
			var g := minf(f.z(0.2, 0.36), l - 0.1 - x)
			f.quader("matt", Vector3(x + 0.006, 0.0, w - 0.15 + f.z(-0.012, 0.012)), Vector3(x + g - 0.006, hoch, w - 0.05 + f.z(-0.012, 0.012)), HOLZ.lerp(EICHE_HELL, f.z(0.0, 0.8)).darkened(f.z(0.0, 0.22)), EICHE_HELL, 0.01, 0.012)
			x += g
		for k in 5:
			var u := lerpf(-l + 0.1, l - 0.1, k / 4.0)
			_balken_grob(Vector3(u, 0, w - 0.1), Vector3(u, hoch, w - 0.1), 0.2, 0.2, 0.0, Vector3.BACK)
		for y: float in [0.5, 1.5]:
			_balken_grob(Vector3(-l + 0.1, y, w - 0.04), Vector3(l - 0.1, y + f.z(-0.05, 0.05), w - 0.04), 0.09, 0.15)
		for e: float in [-1.0, 1.0]:  # Kopfbänder am Eingang
			_balken_grob(Vector3(e * (l - 0.12), 1.75, w - 0.2), Vector3(e * (l - 0.12), 2.18, w - 0.62), 0.13, 0.13)
	f.lage = Transform3D.IDENTITY
	_bohlen(Vector3(a.x + 0.05, a.y + hoch, a.z + 0.05), Vector3(b.x - 0.05, a.y + hoch + 0.06, b.z - 0.05), 2, 0.3, BRETT.darkened(0.15))
	for k in 5:
		var x := lerpf(a.x + 0.12, b.x - 0.12, k / 4.0)
		_balken_grob(Vector3(x, a.y + hoch - 0.03, a.z + 0.02), Vector3(x, a.y + hoch - 0.03, b.z - 0.02), 0.18, 0.16)
	f.lage = _ort(Vector3(m.x, 0, m.z))
	f.dach(b.x - a.x + 0.3, b.z - a.z + 0.3, a.y + hoch + 0.07, 0.45, Color("8c7468"), Color("5c4a4c"), HOLZ)
	f.lage = Transform3D.IDENTITY
	for x: float in [-1.7, 1.7]:  # Lampen auf kleinen Konsolen, dicht an der Wand
		f.lage = _ort(m + Vector3(x, 1.62, -w + 0.2))
		f.stein("matt", Vector3(-0.16, -0.07, -0.03), Vector3(0.16, 0.0, 0.18), EICHE_HELL, EICHE_HELL.lightened(0.15), 0.03, 2, 0.015)
		_oellampe(Vector3(0, 0, 0.06), 0.7)
		_warm(m + Vector3(x, 1.8, -w + 0.7), 4.6, 1.5)
	f.lage = Transform3D.IDENTITY


## Kalkofen: gemauerter Klotz, in den Schürlöchern liegt ruhige Glut
func _kalkofen(a: Vector3, b: Vector3) -> void:
	var glatt := {}
	for s in 4:
		glatt[s] = [[-1.75, -0.45, 1.75], [0.45, 1.75, 1.75]] if s % 2 else [[-0.65, 0.65, 1.75]]
	_felskasten(a, b, 0.17, 0.21, 0.22, ZIEGELROT, true, glatt)
	for s in 4:
		var q := _seite(a, b, s)
		f.lage = (q[0] as Transform3D) * _ort(Vector3(0, 0, -0.1))
		for x: float in ([-1.1, 1.1] if q[1] > 2.0 else [0.0]):
			f.platt("matt", _bogenflaeche(x, 0.42, 1.25, 0.108), Vector3.BACK, Color("4a2420"))
			f.platt("glut", _bogenflaeche(x, 0.34, 0.9, 0.112), Vector3.BACK, Color("a8361c", 0.0))
			f.platt("glut", _bogenflaeche(x, 0.24, 0.55, 0.116), Vector3.BACK, Color("ff9a3c", 0.0))
			_steinbogen([x, 0.84, 0.0, 1.25, 0.42, "tor"], 0.0, 0.22, 0.28)
			for k in 5:
				f.rohr("glut" if k % 2 else "matt", [Vector3(x - 0.3 + k * 0.13, 0.05, 0.13), Vector3(x - 0.24 + k * 0.12, 0.1, 0.13)], [0.05, 0.04], 5, Color("ff7a2c", 0.0) if k % 2 else KOHLE, Color("ffb050", 0.0) if k % 2 else KOHLE_HELL)
		f.lage = Transform3D.IDENTITY
		if s % 2 or s == 2:
			_warm((q[0] as Transform3D) * Vector3(0, 0.8, 1.0), 6.0, 2.0)


func _feuerbecken(o: Vector3) -> void:
	f.lage = _ort(o)
	f.stein("matt", Vector3(-0.45, 0.0, -0.45), Vector3(0.45, 0.13, 0.45), FELS_KALT[0], FELS_KALT[1], 0.04, 6, 0.03)
	for k in 9:  # Ring aus Bruchsteinen, darin Holzkohle und Glut
		var w := TAU * k / 9.0
		f.lage = Transform3D(Basis(Vector3.UP, -w + f.z(-0.15, 0.15)), o + Vector3(cos(w) * 0.345, 0.11, sin(w) * 0.345))
		var c := FELS[0].lerp(FELS_KALT[1], f.z(0.0, 0.8))
		f.stein("matt", Vector3(-0.09, 0.0, -0.13), Vector3(0.09, f.z(0.2, 0.33), 0.13), c, c.lightened(0.15), 0.14, 5, 0.025)
	f.lage = _ort(o)
	var g := PackedVector3Array()
	for k in 9:
		g.append(Vector3(cos(TAU * k / 9.0) * 0.32, 0.24, sin(TAU * k / 9.0) * 0.32))
	f.platt("glut", g, Vector3.UP, Color("e0561c", 0.0))
	for k in 12:
		var w := k * 2.4
		var r := 0.07 + 0.017 * k
		f.lage = Transform3D(Basis(Vector3.UP, w) * Basis(Vector3.BACK, f.z(-0.4, 0.4)), o + Vector3(cos(w) * r, 0.26, sin(w) * r))
		if k % 4 == 1:
			f.stein("glut", Vector3(-0.05, -0.03, -0.05), Vector3(0.05, 0.05, 0.05), Color("ff8a30", 0.0), Color("ffb850", 0.0), 0.2, 3, 0.01)
		else:
			f.stein("matt", Vector3(-0.07, -0.04, -0.055), Vector3(0.07, 0.055, 0.055), KOHLE, KOHLE_HELL, 0.2, 3, 0.01)
	f.lage = _ort(o)
	for w: float in [0.5, 2.5, 4.4]:  # verkohlte Scheite
		f.rohr("matt", [Vector3(cos(w) * 0.27, 0.25, sin(w) * 0.27), Vector3(cos(w + 0.4) * -0.04, 0.5, sin(w) * -0.04)], [0.05, 0.035], 6, HOLZ.darkened(0.4), KOHLE)
	for u: Array in [[0.0, 0.03, 0.17], [0.12, -0.08, 0.11], [-0.13, -0.04, 0.12]]:
		_schein(Vector3(u[0], 0.29, u[1]), u[2])
	f.lage = Transform3D.IDENTITY
	_warm(o + Vector3(0, 1.25, 0), 7.5, 2.4)


## Stehen gebliebene Felsrippe: mächtige Bänke, Abbauspuren und eine Öllampe
func _felsrippe(a: Vector3, b: Vector3) -> void:
	_glatt("matt", a + Vector3(0.5, 0, 0.5), b - Vector3(0.5, 0.2, 0.5), FUGE, FUGE)
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		_rohfels((q[0] as Transform3D) * _ort(Vector3(0, 0, -0.02)), -l, l, 0.0, b.y - a.y - 0.14, 1.6, 0.1, 0.38, 0.6, [[2.9, 3.9, 3.95, 2.8]] if s == 2 else [])
		if l > 2.0 and s == 2:
			_lampennische(q[0], 3.4, 3.0)
	# Kanten aus großen, ungleichen Brocken, sonst sähe man die offenen Enden der Wandflächen
	for e: Array in [[b.x, b.z, 1, 1], [b.x, a.z, 1, -1], [a.x, b.z, -1, 1], [a.x, a.z, -1, -1]]:
		var y := a.y
		while y < b.y - 0.2:
			var h := f.z(0.9, 1.7)
			if b.y - 0.16 - y - h < 0.6:
				h = b.y - 0.16 - y
			var p := Vector3(e[0] - e[2] * f.z(0.6, 1.0), y, e[1] - e[3] * f.z(0.6, 1.0))
			var r := Vector3(e[0] + e[2] * f.z(0.03, 0.1), y + h - 0.02, e[1] + e[3] * f.z(0.03, 0.1))
			f.stein("matt", p.min(r), p.max(r), FELS[0].lerp(FELS[1], f.z(0.1, 1.0)), FELS[1].lightened(0.06), 0.07, 6, 0.06)
			y += h
	_plattenlage(a, b, 0.18, FELS)
	f.lage = _seite(a, b, 2)[0]
	_ranke([Vector3(5.2, 5.0, 0.04), Vector3(5.3, 3.8, 0.1), Vector3(5.0, 2.6, 0.1), Vector3(5.2, 1.7, 0.1)], 0.34, EFEU, 9.0, false)
	f.lage = Transform3D.IDENTITY


# --- Rand ---

## Untere Abbauwand. Kein Abschnitt gleicht dem nächsten: Bänke, Mauerwerk, vergitterte und verstürzte Stollen
func _bruchwand(a: Vector3, b: Vector3) -> void:
	var s := 0 if a.z < 0.0 else 2
	var q := _seite(a, b, s)
	var l: float = q[1]
	var t := (q[0] as Transform3D) * _ort(Vector3(0, 0, -0.05))
	var plan := [[2.9, "stein"], [4.6, "stollen"], [3.4, "bank"], [4.2, "gitter"], [2.4, "roh"], [4.4, "holz"], [3.6, "bank"], [4.8, "versturz"], [3.0, "roh"], [9.0, "stein"]]
	if s == 2:
		plan = [[3.2, "roh"], [4.4, "versturz"], [5.2, "bank"], [3.8, "holz"], [3.0, "stein"], [4.2, "stollen"], [4.0, "roh"], [4.4, "gitter"], [2.6, "bank"], [9.0, "stein"]]
	var x := -l
	var frei := []
	for e: Array in plan:
		var x1 := minf(x + e[0], l)
		if x1 - x < 0.2:
			break
		var m := (x + x1) * 0.5
		var tor: bool = e[1] in ["stollen", "gitter", "versturz"]
		if tor:
			frei.append([m - 1.45, m + 1.45, 3.05])
		elif e[1] == "holz":
			frei.append([x, x1, G])
		x = x1
	_rohfels(t, -l, l, 0.0, G - 0.2, 1.75, 0.2, 0.42, 0.5, frei)
	x = -l
	for e: Array in plan:
		var x1 := minf(x + e[0], l)
		if x1 - x < 0.2:
			break
		var m := (x + x1) * 0.5
		var tor: bool = e[1] in ["stollen", "gitter", "versturz"]
		if tor:
			_stollen(q[0], m, e[1])
		elif e[1] == "holz":  # Verbau: Balken stützen den mürben Fels
			f.lage = q[0]
			for k in 3:
				var u := lerpf(x + 0.4, x1 - 0.4, k / 2.0)
				_balken_grob(Vector3(u, WEGHOCH, 0.08), Vector3(u + f.z(-0.12, 0.12), G - 0.35, 0.06), 0.26, 0.24, f.z(-0.05, 0.05), Vector3.BACK)
			for y: float in [1.5, 3.1]:
				_balken_grob(Vector3(x + 0.1, y, 0.1), Vector3(x1 - 0.1, y + f.z(-0.15, 0.15), 0.1), 0.2, 0.22, 0.04)
		x = x1
	# Laufkante: Platten, wo der Fels trägt, sonst Bohlen
	f.lage = q[0]
	var hin := f.lage
	x = -l
	var brett := false
	while x < l - 0.05:
		var g := f.z(4.0, 7.0)
		if l - x - g < 2.5:
			g = l - x
		f.lage = hin
		if brett:
			_bohlen(Vector3(x, G - 0.17, -1.99), Vector3(x + g, G, 0.04), 2, 0.34, BRETT.darkened(0.1))
			for k in int(g / 1.3):
				_balken_grob(Vector3(x + 0.6 + k * 1.3, G - 0.29, -0.6), Vector3(x + 0.6 + k * 1.3, G - 0.29, 0.26), 0.2, 0.22)
		else:
			_plattenlage(Vector3(x, 0, -1.99), Vector3(x + g, G, 0.05), 0.22, FELS)
		brett = not brett
		x += g
	f.lage = Transform3D.IDENTITY


func _stollen(t: Transform3D, m: float, art: String) -> void:
	f.lage = t * _ort(Vector3(m, WEGHOCH, 0.0))
	var hin := f.lage
	if art == "gitter":
		f.lage = hin * _ort(Vector3(0, 0, -0.1))
		f.platt("matt", _bogenflaeche(0.0, 0.85, 2.3, 0.108), Vector3.BACK, Color("33283c"))
		f.platt("matt", _bogenflaeche(0.0, 0.6, 1.8, 0.111), Vector3.BACK, Color("5a3830"))
		f.platt("glut", _bogenflaeche(0.0, 0.3, 1.0, 0.114), Vector3.BACK, Color("8a4426", 0.0))
		_steinbogen([0.0, 1.7, 0.0, 2.3, 0.85, "tor"], 0.0, 0.26, 0.36)
		for k in 7:
			var x := -0.66 + k * 0.22
			f.rohr("matt", [Vector3(x, 0, 0.16), Vector3(x, _bogen([0.0, 1.7, 0.0, 2.3, 0.85, "tor"], x) + 0.02, 0.16)], [0.028, 0.028], 6, EISEN, EISEN.lightened(0.15))
		for y: float in [0.4, 1.3]:
			_block(Vector3(-0.85, y - 0.035, 0.15), Vector3(0.85, y + 0.035, 0.2), EISEN.lightened(0.05), EISEN.lightened(0.25), 0.01)
	else:
		f.platt("matt", PackedVector3Array([Vector3(-0.95, 0, 0.012), Vector3(0.95, 0, 0.012), Vector3(0.95, 2.45, 0.012), Vector3(-0.95, 2.45, 0.012)]), Vector3.BACK, Color("2c2234"))
		if art == "versturz":  # eingebrochen, Brocken füllen die Öffnung
			for k in 30:
				var y := f.z(0.0, 1.0)
				y = y * y * 2.2
				var g := f.z(0.16, 0.34)
				f.lage = hin * Transform3D(Basis(Vector3.BACK, f.z(-0.6, 0.6)) * Basis(Vector3.RIGHT, f.z(-0.12, 0.12)), Vector3(f.z(-0.72, 0.72), y + 0.1, 0.0))
				var c := FELS[0].lerp(FELS[1], f.z(0, 1))
				f.stein("matt", Vector3(-g, -g * 0.7, -0.05), Vector3(g, g * 0.7, f.z(0.06, 0.13)), c, c.lightened(0.15), 0.12, 5, 0.03)
			f.lage = hin
			f.balken("matt", Vector3(-0.8, 0.2, 0.17), Vector3(0.5, 1.9, 0.14), 0.18, 0.08, HOLZ.darkened(0.2), Vector3.BACK)
		else:  # mit Bohlen verschlossen
			for k in 6:
				var x := -0.88 + k * 0.295
				f.quader("matt", Vector3(x, 0.0, 0.0), Vector3(x + 0.28, 2.4 - f.z(0.0, 0.25), 0.07 + f.z(0.0, 0.03)), HOLZ.lerp(EICHE_HELL, f.z(0, 0.6)).darkened(f.z(0.0, 0.2)), EICHE_HELL, 0.015, 0.012)
			for y: float in [0.5, 1.7]:
				f.balken("matt", Vector3(-0.85, y, 0.12), Vector3(0.85, y + 0.08, 0.12), 0.18, 0.06, HOLZ, Vector3.UP)
		for s: float in [-1.0, 1.0]:
			_balken_grob(Vector3(s * 1.06, 0, 0.06), Vector3(s * 0.98, 2.5, 0.06), 0.3, 0.28, 0.0, Vector3.BACK)
		_balken_grob(Vector3(-1.4, 2.6, 0.08), Vector3(1.4, 2.66, 0.08), 0.32, 0.3)
	f.lage = hin
	f.rohr("matt", [Vector3(1.45, 2.42, 0.0), Vector3(1.45, 2.5, 0.2), Vector3(1.45, 2.42, 0.26)], [0.025, 0.022, 0.018], 5, EISEN, EISEN)
	_laterne(Vector3(1.45, 2.43, 0.25), 0.85)
	f.lage = Transform3D.IDENTITY
	_warm(hin * Vector3(1.3, 1.95, 0.75), 7.0, 2.1)


func _umgebung() -> void:
	f.lage = Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:  # hinter den Felsbrocken darf man nicht ins Leere sehen
		f.platt("matt", PackedVector3Array([Vector3(-19.9, G - 0.03, s * 13.0), Vector3(19.9, G - 0.03, s * 13.0), Vector3(19.9, G - 0.03, s * 13.8), Vector3(-19.9, G - 0.03, s * 13.8)]), Vector3.UP, FELS[0].darkened(0.25))
		f.platt("matt", PackedVector3Array([Vector3(s * 19.1, WEGHOCH - 0.03, -13.4), Vector3(s * 19.1, WEGHOCH - 0.03, 13.4), Vector3(s * 19.95, WEGHOCH - 0.03, 13.4), Vector3(s * 19.95, WEGHOCH - 0.03, -13.4)]), Vector3.UP, FELS[0].darkened(0.25))
	_boden_platten()
	_oberwand()
	_zufall_weiter()
	_stirnwand()
	_zufall_weiter()
	_haengender_block()
	_kraene()
	_werkplatz()
	for q: Array in [[-13.5, 9.3, 9.6, 3], [-3.2, 9.5, 9.2, 3], [5.6, 9.2, 9.5, 3], [13.2, 9.6, 9.3, 3]]:
		_lampenseil(Vector3(q[0] - 0.8, q[1], -13.0), Vector3(q[0] + 0.9, q[2], 13.0), q[3], 0.65)
		_balken_grob(Vector3(q[0] - 0.8, 7.4, -13.25), Vector3(q[0] - 0.8, q[1] + 0.3, -13.1), 0.24, 0.24, 0.0, Vector3.BACK)
		_balken_grob(Vector3(q[0] + 0.9, 7.4, 13.25), Vector3(q[0] + 0.9, q[2] + 0.3, 13.1), 0.24, 0.24, 0.0, Vector3.BACK)
	_terrassen()


func _boden_platten() -> void:
	var lagen := [[-0.03, Vector2(-15.7, -3.35), Vector2(15.3, 3.42)], [WEGHOCH - 0.03, Vector2(-19.24, -11.15), Vector2(19.24, -3.42)], [WEGHOCH - 0.03, Vector2(-19.24, 3.48), Vector2(19.24, 11.15)], [WEGHOCH - 0.035, Vector2(-19.24, -3.4), Vector2(-15.7, 3.46)], [WEGHOCH - 0.035, Vector2(15.3, -3.4), Vector2(19.24, 3.46)]]
	for nr in lagen.size():
		var q: Array = lagen[nr]
		f.lage = _ort(Vector3(0, q[0], 0))
		var p := Bruchpflaster.new(f)
		p.erde = Color("5a4650")
		p.luecken = 0.8
		p.zelle = 0.72 if nr else 0.58
		p.gras = DUERR
		p.waechst = func(_o: Vector3) -> bool: return wuerfel(4) == 0
		p.farbe = func(_o: Vector2) -> Color:
			var ton := (Color("766a7c") if nr == 0 else Color("85727a")).lerp(Color("b59c8c"), f.z(0.0, 0.7))
			return ton.darkened(f.z(0, 0.14))
		p.lege(q[1], q[2])
	f.lage = Transform3D.IDENTITY
	for s: float in [-3.41, 3.48]:  # gebrochene Kante zur tieferen Sohle
		var x := -15.7
		while x < 15.3:
			var g := minf(f.z(0.5, 1.6), 15.3 - x)
			f.stein("matt", Vector3(x + 0.006, -0.05, s - f.z(0.12, 0.2)), Vector3(x + g - 0.006, WEGHOCH + 0.012, s + f.z(0.12, 0.2)), FELS[0].lerp(FELS[1], f.z(0.2, 1.0)), FRISCH[0], 0.05, 5, 0.05)
			x += g
	for x: float in [-15.7, 15.3]:
		for k in 7:
			f.stein("matt", Vector3(x - 0.16, -0.05, -3.4 + k * 0.98), Vector3(x + 0.16, WEGHOCH + 0.01, -3.4 + (k + 1) * 0.98 - 0.01), FELS[0].lerp(FELS[1], f.z(0.2, 1.0)), FRISCH[0], 0.05, 5, 0.05)


## Fels hinter dem Umgang, 4,4 bis 8 m und darüber hinaus
func _oberwand() -> void:
	for s: float in [-1.0, 1.0]:
		var hin := Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(0, G, s * 13.14))
		var x := -19.24
		var nr := 0
		var felder := []
		while x < 19.2:
			var g := f.z(2.8, 4.8)
			if 19.24 - x - g < 2.0:
				g = 19.24 - x
			felder.append([x, g])
			x += g
		var frei := []
		for k in range(2, felder.size(), 4):
			var m: float = felder[k][0] + felder[k][1] * 0.5
			frei.append([m - 0.5, m + 0.5, 2.3, 1.15])
		_rohfels(hin, -19.24, 19.24, 0.0, 4.0, 1.85, 0.2, 0.5, 0.55, frei, true)
		for e: Array in felder:
			x = e[0]
			var g: float = e[1]
			var m := x + g * 0.5
			if nr % 4 == 2:
				_lampennische(hin, m, 1.35)
			elif nr % 4 == 1:  # Kragbalken mit Laterne
				f.lage = hin
				_balken_grob(Vector3(m, 2.75, -0.2), Vector3(m, 2.8, 1.0), 0.2, 0.22)
				_balken_grob(Vector3(m, 2.1, 0.02), Vector3(m, 2.72, 0.62), 0.14, 0.14)
				_laterne(Vector3(m, 2.68, 0.85), 0.8)
				_warm(hin * Vector3(m, 2.0, 0.9), 6.0, 1.8)
			elif nr % 4 == 3:
				f.lage = hin
				_ranke([Vector3(m - 0.6, 3.9, 0.08), Vector3(m - 0.3, 2.9, 0.12), Vector3(m - 0.7, 1.9, 0.12)], 0.36, EFEU if s > 0.0 else DUERR, 8.0, false)
			x += g
			nr += 1
	f.lage = Transform3D.IDENTITY


## Stirnwände: hohe Bänke mit Vorsprüngen, in der Mitte das Tor zur Schleiframpe
func _stirnwand() -> void:
	f.lage = Transform3D.IDENTITY
	for x: float in [-1.0, 1.0]:  # dunkler Fels hinter den Ecken, sonst klafft dort ein Spalt
		for z: float in [-1.0, 1.0]:
			var a := Vector3(x * 19.38, 0.0, z * 13.28)
			var b := Vector3(x * 20.1, 7.7, z * 14.0)
			_glatt("matt", a.min(b), a.max(b), FUGE, FUGE)
	for s: float in [-1.0, 1.0]:
		var hin := Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * 19.27, 0, 0))
		var frei := [[-1.7, 1.7, 4.3]]
		var lampen := []
		for u: float in ([-6.0] if s < 0.0 else [5.4]):
			lampen.append(u + f.z(-0.7, 0.7))
			frei.append([lampen[-1] - 0.5, lampen[-1] + 0.5, 3.0, 1.9])
		_rohfels(hin, -13.3, 13.3, 0.0, 8.3, 2.05, 0.2, 0.55, 0.5, frei, true)
		for u: float in lampen:
			_lampennische(hin, u, 2.1)
		for u: float in [-11.2, -3.4, 2.9, 6.5, 11.0]:
			f.lage = hin
			_ranke([Vector3(u, 7.8, 0.14), Vector3(u + 0.3, 6.3, 0.2), Vector3(u - 0.2, 5.0, 0.18), Vector3(u + 0.2, 3.9, 0.18)], 0.42, EFEU, 7.0, false)
		f.lage = hin * _ort(Vector3(0, WEGHOCH, 0.0))
		_blindtor(0.0, 2.3, 3.4, Color("7a4c30"))
		for k: float in [-1.55, 1.55]:
			f.lage = hin * _ort(Vector3(k, WEGHOCH, 0.0))
			_laterne(Vector3(0, 2.75, 0.26), 1.0)
			f.rohr("matt", [Vector3(0, 2.7, -0.02), Vector3(0, 2.8, 0.2), Vector3(0, 2.73, 0.27)], [0.026, 0.024, 0.018], 5, EISEN, EISEN)
		_warm(hin * Vector3(0, 2.8, 1.1), 8.0, 2.4)
	f.lage = Transform3D.IDENTITY


## Kleines am Fuß der Wände: Werkzeug, Seile, Krüge, dürres Gras, Splitter
func _werkplatz() -> void:
	for s: float in [-1.0, 1.0]:
		var hin := Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(0, WEGHOCH, s * 11.15))
		for x: float in [-13.4, -5.2, 3.6, 12.2]:
			f.lage = hin * Transform3D(Basis(Vector3.RIGHT, 0.16) * Basis(Vector3.BACK, f.z(-0.2, 0.2)), Vector3(x + f.z(-0.4, 0.4), 0, 0.27))
			_hacke()
			f.lage = hin * Transform3D(Basis(Vector3.RIGHT, 0.17) * Basis(Vector3.BACK, f.z(-0.3, 0.3)), Vector3(x + 0.55, 0, 0.27))
			_brechstange()
		for x: float in [-9.4, 8.0]:
			f.lage = Transform3D.IDENTITY
			_krug(hin * Vector3(x, 0, 0.2), 0.62, KRUG)
			_krug(hin * Vector3(x + 0.38, 0, 0.18), 0.5, Color("b9552f"))
		for k in 34:
			var x := f.z(-16.5, 16.5)
			f.lage = Transform3D.IDENTITY
			var o := hin * Vector3(x, 0, f.z(0.06, 0.24))
			if _frei_oben(o):
				f.grasbueschel("blatt", o, 7, f.z(0.2, 0.42), 0.12, DUERR[0], DUERR[1])
	for k in 90:  # helle Splitter auf der Sohle, flach
		var o := Vector3(f.z(-15, 15), 0.0, f.z(-10.6, 10.6))
		o.y = WEGHOCH if absf(o.z) > 3.7 else 0.0
		if absf(absf(o.z) - 3.45) < 0.35 or not _frei_oben(o):
			continue
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), o)
		var g := f.z(0.05, 0.16)
		var c := FELS[1].lerp(FRISCH[1], f.z(0, 1))
		f.stein("matt", Vector3(-g, -0.02, -g * 0.7), Vector3(g, g * 0.6, g * 0.7), c, c.lightened(0.12), 0.15, 3, 0.02)
	f.lage = Transform3D.IDENTITY


func _hacke() -> void:
	f.rohr("matt", [Vector3(0, 0, 0), Vector3(0.01, 0.6, 0), Vector3(0, 1.15, 0)], [0.03, 0.026, 0.032], 6, EICHE_HELL, EICHE_HELL.lightened(0.15))
	f.rohr("matt", [Vector3(-0.36, 0.98, 0), Vector3(-0.18, 1.08, 0), Vector3(0, 1.11, 0), Vector3(0.18, 1.08, 0), Vector3(0.33, 1.0, 0)], [0.006, 0.03, 0.045, 0.034, 0.02], 6, SCHMIEDE, SCHMIEDE.lightened(0.3))


func _brechstange() -> void:
	f.rohr("matt", [Vector3(0, 0, 0), Vector3(0, 1.3, 0), Vector3(0.04, 1.4, 0)], [0.022, 0.022, 0.012], 6, SCHMIEDE, SCHMIEDE.lightened(0.25))


## Abbaustufen über der Grube: jede Stufe springt zurück, jeder Klotz ist anders hoch, dazwischen ferne Lampen
func _terrassen() -> void:
	var alt := f
	fern.wuerfel = f.wuerfel
	f = fern
	f.lage = Transform3D.IDENTITY
	for q: Array in [[-24, 24, -19, -13.2], [-24, 24, 13.2, 19], [-25, -19.4, -13.2, 13.2], [19.4, 25, -13.2, 13.2]]:
		f.platt("matt", PackedVector3Array([Vector3(q[0], 7.75, q[2]), Vector3(q[1], 7.75, q[2]), Vector3(q[1], 7.75, q[3]), Vector3(q[0], 7.75, q[3])]), Vector3.UP, FELS[0].darkened(0.1))
	for r in 3:
		var hx := 19.6 + r * 6.5
		var hz := 13.5 + r * 6.0
		var fuss := [7.6, 9.4, 13.0][r] as float
		for s in 4:
			var lang := hx if s % 2 == 0 else hz
			var quer := hz if s % 2 == 0 else hx
			var t := Transform3D(Basis(Vector3.UP, [0.0, -PI * 0.5, PI, PI * 0.5][s]), Vector3.ZERO)
			var x := -lang - 6.0
			while x < lang + 6.0:
				var g := f.z(3.0, 7.5)
				var tief := quer + f.z(0.0, 2.6)
				var hoch: float = fuss + [f.z(0.6, 3.2), f.z(2.0, 5.5), f.z(3.0, 9.0)][r]
				if s == 1:  # nach Osten offener, dort steigt der Mond über die Kante
					hoch = fuss + (hoch - fuss) * 0.45
				var platz := r == 0 and KRAENE.any(func(q: Array) -> bool: return q[0] == s and x < q[1] + q[2] and x + g > q[1] - q[2])
				if platz:
					hoch = 8.1
				var hin := t * _ort(Vector3(0, 0, -tief))
				var toene := FELS if wuerfel(2) else FELS_KALT
				_rohfels(hin, x, x + g, fuss - 2.6, hoch, 2.0 + r * 0.7, 0.5 + r * 0.25, 0.8 + r * 0.3, 0.75 if toene == FELS else 0.2, [], true)
				f.lage = hin
				for e: float in [x, x + g]:
					f.platt("matt", PackedVector3Array([Vector3(e, fuss - 2.6, 0), Vector3(e, hoch, 0), Vector3(e, hoch, -9), Vector3(e, fuss - 2.6, -9)]), Vector3.RIGHT * (1.0 if e > x else -1.0), toene[0].darkened(0.15))
				f.platt("matt", PackedVector3Array([Vector3(x, hoch, 0), Vector3(x + g, hoch, 0), Vector3(x + g, hoch, -9), Vector3(x, hoch, -9)]), Vector3.UP, toene[1])
				var m := x + g * f.z(0.3, 0.7)
				match wuerfel(6) if not platz else 9:
					0, 1:  # Lampe auf der Kante
						f.lage = hin
						f.stein("matt", Vector3(m - 0.45, hoch - 0.05, -1.1), Vector3(m + 0.45, hoch + 0.55, -0.2), toene[0], toene[1], 0.1, 5, 0.06)
						f.lage = hin * _ort(Vector3(m, hoch + 0.5, -0.65))
						f.dreh("matt", [Vector2(0.1, 0), Vector2(0.34, 0.2), Vector2(0.4, 0.34), Vector2(0.3, 0.32)], 9, [EISEN, EISEN.lightened(0.15), EISEN.lightened(0.3)])
						for u: Array in [[0.0, 0.0, 0.36], [0.16, 0.05, 0.24], [-0.15, 0.06, 0.27], [0.02, -0.15, 0.22]]:
							_schein(Vector3(u[0], 0.26, u[1]), u[2])
					2:
						f.lage = Transform3D.IDENTITY
						_kiefer(hin * Vector3(m, hoch - 0.1, -2.5), f.z(3.5, 6.5))
					3:
						f.lage = hin
						for k in 3:
							var b := f.z(0.5, 1.0)
							var u := x + 0.15 + k * (g - 1.2) / 2.0
							f.stein("matt", Vector3(u, hoch - 0.03, -1.8), Vector3(u + b * 0.95, hoch + b * 0.8, -0.6), FRISCH[0], FRISCH[1], 0.08, 5, 0.08)
					4:  # Holzstapel und rohe Blöcke
						f.lage = hin
						for q: Array in [[0.0, 0], [0.42, 0], [0.84, 0], [0.21, 1], [0.63, 1], [0.42, 2]]:
							_stamm(Vector3(x + 0.5 + f.z(-0.2, 0.2), hoch + 0.2 + q[1] * 0.36, -1.9 + q[0]), Vector3(x + maxf(g - 1.9, 2.4) + f.z(-0.2, 0.2), hoch + 0.2 + q[1] * 0.36, -1.9 + q[0]), 0.21)
						if g > 4.6:
							f.stein("matt", Vector3(x + g - 1.5, hoch - 0.05, -2.0), Vector3(x + g - 0.2, hoch + 0.8, -0.9), FRISCH[0], FRISCH[1], 0.05, 5, 0.08)
					5:  # Leiter an der Wand zur nächsten Stufe
						if r > 0:
							f.lage = hin
							for e: float in [-0.3, 0.3]:
								f.balken("matt", Vector3(m + e, fuss - 1.5, 1.5), Vector3(m + e, hoch + 0.5, 0.45), 0.1, 0.1, HOLZ)
							for k in int((hoch - fuss + 1.6) / 0.45):
								var v := (k + 0.5) * 0.45 / (hoch - fuss + 2.0)
								f.balken("matt", Vector3(m - 0.36, lerpf(fuss - 1.5, hoch + 0.5, v), lerpf(1.5, 0.45, v)), Vector3(m + 0.36, lerpf(fuss - 1.5, hoch + 0.5, v), lerpf(1.5, 0.45, v)), 0.07, 0.07, HOLZ, Vector3.BACK)
				if r == 2:  # ganz oben holt sich der Wald den Steinbruch zurück
					f.lage = hin
					_wildwuchs(x, x + g, hoch)
					if wuerfel(10) < (4 if s == 1 else 8):
						f.lage = Transform3D.IDENTITY
						_alter_baum(hin * Vector3(x + g * f.z(0.25, 0.75), hoch - 0.15, f.z(-3.4, -1.9)), f.z(4.5, 6.0) if s == 1 else f.z(5.5, 9.0))
				x += g
	f.lage = Transform3D.IDENTITY
	f = alt
	for q: Array in [[Vector3(-11, 8.6, -14.6), 10.0], [Vector3(9, 8.8, 14.6), 10.0], [Vector3(-20.6, 9.6, 4), 10.0]]:
		_warm(q[0], q[1], 2.0)


## Gestrüpp auf der obersten Kante, das in Strähnen über den Fels hängt
func _wildwuchs(x0: float, x1: float, y: float) -> void:
	var x := x0 + f.z(0.2, 0.7)
	while x < x1:
		var b := f.z(0.75, 1.35)
		var tief := WALD[0].lerp(Color("2c4a2a"), f.z(0.0, 1.0))
		var hell := WALD[1].lerp(Color("7d9a48"), f.z(0.0, 0.7))
		f.krone("blatt", Vector3(x, y + 0.35, f.z(0.0, 0.5)), Vector3(b, b * f.z(0.5, 0.8), b * 0.85), 20, b * 0.62, tief, hell, 0.7, true)
		for k in 2 + wuerfel(2):  # Strähnen, mal kurz, mal weit hinunter
			var l := f.z(1.0, 2.2) if wuerfel(3) else f.z(2.6, 4.6)
			var u := x + f.z(-0.6, 0.6)
			var zug := f.z(-0.25, 0.25)
			var n := int(l * 7.0)
			for i in n:
				var t := (i + f.z(0.0, 0.8)) / n
				var breit := lerpf(0.55, 0.12, t)
				var o := Vector3(u + zug * t * l + f.z(-breit, breit), y + 0.35 - t * l, f.z(0.85, 1.2))
				var d := Vector3(f.z(-0.45, 0.45), -1.0, f.z(0.0, 0.35)).normalized()
				var c := tief.lerp(hell, clampf(0.75 - t * 0.5 + f.z(-0.2, 0.2), 0.0, 1.0))
				f.blatt_an("blatt", o, d, Vector3(f.z(-0.3, 0.3), 0.35, 1.0).normalized(), f.z(0.42, 0.62), 0.4, c.darkened(0.15), c, true)
		x += b * f.z(0.95, 1.5)


## Dicker alter Baum: knorriger Stamm mit Wurzeln, schwere Äste, breite Krone aus mehreren Ballen
func _alter_baum(o: Vector3, h: float) -> void:
	var schief := Vector3(f.z(-0.1, 0.1), 0, f.z(-0.06, 0.1)) * h
	var gabel := o + schief + Vector3.UP * h * 0.42
	var rinde := HOLZ.darkened(0.25)
	f.rohr("matt", [o - Vector3.UP * 0.3, o + Vector3.UP * h * 0.07, o + schief * 0.35 + Vector3.UP * h * 0.2, gabel, gabel + Vector3.UP * h * 0.12], [h * 0.15, h * 0.1, h * 0.078, h * 0.085, h * 0.05], 9, rinde, HOLZ)
	for k in 5:  # Wurzeln greifen auf den Fels
		var w := TAU * k / 5.0 + f.z(-0.3, 0.3)
		var d := Vector3(cos(w), 0, sin(w)) * h
		f.rohr("matt", [o + Vector3.UP * h * 0.09 + d * 0.05, o + Vector3.UP * h * 0.035 + d * 0.13, o - Vector3.UP * 0.1 + d * f.z(0.2, 0.28)], [h * 0.045, h * 0.035, h * 0.012], 6, rinde, rinde)
	var dreh := f.z(0, TAU)
	for k in 5:
		var w := dreh + TAU * k / 5.0 + f.z(-0.25, 0.25)
		var weit := h * f.z(0.24, 0.36)
		var ende := gabel + Vector3(cos(w) * weit, h * f.z(0.14, 0.3), sin(w) * weit)
		f.rohr("matt", [gabel - Vector3.UP * h * 0.04, gabel.lerp(ende, 0.5) - Vector3.UP * h * 0.02, ende], [h * 0.055, h * 0.038, h * 0.018], 6, rinde, HOLZ)
		var g := h * f.z(0.2, 0.26)
		f.krone("blatt", ende + Vector3.UP * g * 0.35, Vector3(g, g * 0.72, g), 32, g * 0.6, WALD[0], WALD[1], 0.65, true)
	var g := h * 0.27
	f.krone("blatt", gabel + Vector3.UP * h * 0.42, Vector3(g, g * 0.75, g), 36, g * 0.58, WALD[0], WALD[1].lightened(0.06), 0.65, true)


## Pinie auf der Kante, dunkel gegen den Himmel
func _kiefer(o: Vector3, h: float) -> void:
	var schief := Vector3(f.z(-0.12, 0.12), 0, f.z(-0.12, 0.12)) * h
	f.rohr("matt", [o, o + schief * 0.5 + Vector3.UP * h * 0.45, o + schief + Vector3.UP * h * 0.85], [h * 0.035, h * 0.025, h * 0.014], 6, HOLZ.darkened(0.3), HOLZ)
	for k in 3:
		var m := o + schief + Vector3(f.z(-0.2, 0.2) * h, h * f.z(0.8, 0.98), f.z(-0.2, 0.2) * h)
		f.krone("blatt", m, Vector3(h * 0.27, h * 0.1, h * 0.25), 34, h * 0.13, Color("22402f"), Color("4d7448"), 0.5, true)


func _gelaende() -> void:
	for x in 24:
		for z in 24:
			var a := Vector3(-168 + x * 14.0, 0, -168 + z * 14.0)
			var y := func(v: Vector3) -> float:
				var d := Vector2(v.x * 0.8, v.z).length()
				return -0.8 + smoothstep(22.0, 42.0, d) * 11.0 + smoothstep(50.0, 150.0, d) * (12.0 + 9.0 * sin(v.x * 0.05) * cos(v.z * 0.043))
			var q := [a, a + Vector3(14, 0, 0), a + Vector3(14, 0, 14), a + Vector3(0, 0, 14)]
			for i in 4:
				q[i].y = y.call(q[i])
			for e: Array in [[0, 1, 2], [0, 2, 3]]:
				var n: Vector3 = (q[e[2]] - q[e[0]]).cross(q[e[1]] - q[e[0]]).normalized()
				if n.y < 0.0:
					n = -n
				fern.platt("matt", PackedVector3Array([q[e[0]], q[e[1]], q[e[2]]]), n, Color("5f6a5c").darkened(fern.z(0.0, 0.12)))


## Block am Kran über der Ostwand, in Seilen
func _haengender_block() -> void:
	f.lage = _ort(Vector3(19.9, 6.2, -2.6))
	for s: float in [-1.0, 1.0]:
		_balken_grob(Vector3(1.4, 0, s * 1.5), Vector3(-6.6, 9.0, s * 0.18), 0.42, 0.42)
	for k in 5:
		var t := 0.12 + k * 0.17
		f.balken("matt", Vector3(1.4, 0, -1.5).lerp(Vector3(-6.6, 9.0, -0.18), t), Vector3(1.4, 0, 1.5).lerp(Vector3(-6.6, 9.0, 0.18), t), 0.2, 0.2, HOLZ)
	_balken_grob(Vector3(4.2, 0, 0), Vector3(-1.0, 3.4, 0), 0.3, 0.3)
	_rolle(Vector3(1.6, 2.3, 1.9), 2.2, 0.7)
	var haken := Vector3(-6.6, 8.8, 0)
	var last := Vector3(-6.7, 3.9, 0)
	f.rohr("matt", [haken, last + Vector3(0, 1.4, 0)], [0.05, 0.05], 6, SEIL, SEIL)
	f.rohr("matt", [haken, Vector3(1.0, 2.6, 1.4)], [0.04, 0.04], 6, SEIL, SEIL)
	f.lage = f.lage * Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 0.07), last)
	_rohblock(Vector3(-1.1, -2.1, -1.9), Vector3(1.1, 0, 1.9), FRISCH[0], FRISCH[1])
	for z: float in [-1.1, 1.1]:
		var p := [Vector3(0, 1.4, 0), Vector3(-1.08, 0.03, z), Vector3(-1.13, -0.1, z), Vector3(-1.13, -2.05, z), Vector3(-1.0, -2.14, z), Vector3(1.0, -2.14, z), Vector3(1.13, -2.05, z), Vector3(1.13, -0.1, z), Vector3(1.08, 0.03, z), Vector3(0, 1.4, 0)]
		f.rohr("matt", p, p.map(func(_v: Vector3) -> float: return 0.04), 6, SEIL.darkened(0.25), SEIL)
	f.lage = Transform3D.IDENTITY


# --- Kräne und Gerüste auf der untersten Stufe ---

## Lage auf einer Seite: x läuft an der Kante entlang, +z zeigt in die Grube
func _kante(s: int, x: float, zurueck: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, [0.0, -PI * 0.5, PI, PI * 0.5][s]), Vector3.ZERO) * _ort(Vector3(x, 8.1, -(13.5 if s % 2 == 0 else 19.6) - zurueck))


func _kraene() -> void:
	_tretkran(_kante(3, 3.4, 2.4), 1.0)
	_tretkran(_kante(2, -8.4, 2.4), 0.86)
	_dreibein(_kante(0, -7.6, 1.2))
	_geruest(_kante(0, 9.6, 1.1), 5.4, 3)
	_geruest(_kante(2, 5.4, 1.1), 5.0, 2)
	_geruest(_kante(1, 9.0, 1.1), 4.6, 3)


## Römischer Tretradkran: Ausleger aus zwei Masten, Laufrad, Rollenzug und Abspannseile. Die Last hängt hoch über allen Köpfen.
func _tretkran(t: Transform3D, g: float) -> void:
	var hin := t * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * g), Vector3.ZERO)
	f.lage = hin
	for s: float in [-1.0, 1.0]:  # Schwellen
		_balken_grob(Vector3(s * 1.7, 0.16, -3.4), Vector3(s * 1.7, 0.16, 1.5), 0.36, 0.36)
		_balken_grob(Vector3(s * 1.6, 0.2, 0.9), Vector3(s * 0.16, 8.6, 5.6), 0.36, 0.36)  # Ausleger
		_balken_grob(Vector3(s * 1.7, 0.3, -2.9), Vector3(s * 1.15, 3.0, 2.4), 0.26, 0.26)
		_balken_grob(Vector3(s * 0.95, 0.3, -1.2), Vector3(s * 0.95, 2.4, -1.2), 0.26, 0.26, 0.0, Vector3.BACK)
	for z: float in [-3.1, 1.2]:
		_balken_grob(Vector3(-2.1, 0.42, z), Vector3(2.1, 0.42, z), 0.3, 0.3)
	for k in 5:
		var v := 0.16 + k * 0.17
		var b := lerpf(1.6, 0.16, v)
		var m := Vector3(0, lerpf(0.2, 8.6, v), lerpf(0.9, 5.6, v))
		_stamm(m + Vector3(-b - 0.2, 0, 0), m + Vector3(b + 0.2, 0, 0), 0.09)
	# Laufrad
	var nabe := Vector3(0, 2.4, -1.2)
	var r := 2.0
	for s: float in [-0.62, 0.62]:
		for k in 14:
			var u := TAU * k / 14.0
			var v := TAU * (k + 1) / 14.0
			f.balken("matt", nabe + Vector3(s, sin(u) * r, cos(u) * r), nabe + Vector3(s, sin(v) * r, cos(v) * r), 0.12, 0.24, HOLZ.darkened(0.05 * (k % 3)), Vector3.RIGHT)
		for k in 4:
			var u := PI * k / 4.0 + 0.2
			f.balken("matt", nabe + Vector3(s, sin(u) * r, cos(u) * r), nabe - Vector3(-s, sin(u) * r, cos(u) * r), 0.1, 0.15, EICHE_HELL, Vector3.RIGHT)
	for k in 28:
		var u := TAU * k / 28.0
		f.balken("matt", nabe + Vector3(-0.62, sin(u) * (r - 0.1), cos(u) * (r - 0.1)), nabe + Vector3(0.62, sin(u) * (r - 0.1), cos(u) * (r - 0.1)), 0.3, 0.05, BRETT.darkened(0.06 * (k % 3)), Vector3(0, sin(u), cos(u)))
	_stamm(nabe + Vector3(-1.5, 0, 0), nabe + Vector3(1.5, 0, 0), 0.15)
	# Seile
	var spitze := Vector3(0, 8.45, 5.5)
	var last := Vector3(0, 2.7, 5.5)
	f.rohr("matt", [nabe + Vector3(0.85, 0.15, 0), spitze + Vector3(0.1, 0, 0)], [0.04, 0.04], 5, SEIL.darkened(0.3), SEIL)
	for s: float in [-1.0, 1.0]:
		f.rohr("matt", [spitze + Vector3(s * 0.1, 0.1, 0), Vector3(s * 1.9, 0.4, -3.3)], [0.032, 0.032], 5, SEIL.darkened(0.35), SEIL.darkened(0.1))
		f.rohr("matt", [spitze + Vector3(s * 0.1, 0, 0), last + Vector3(s * 0.1, 1.1, 0)], [0.028, 0.028], 5, SEIL.darkened(0.3), SEIL)
	for y: Vector3 in [spitze, last + Vector3(0, 1.1, 0)]:
		_block(y - Vector3(0.2, 0.28, 0.12), y + Vector3(0.2, 0.2, 0.12), HOLZ, EICHE_HELL, 0.04)
	f.lage = hin * Transform3D(Basis(Vector3.UP, 0.5), last)
	f.stein("matt", Vector3(-0.95, -1.5, -0.75), Vector3(0.95, 0, 0.75), FRISCH[0], FRISCH[1], 0.02, 3, 0.06)
	for z: float in [-0.5, 0.5]:
		var p := [Vector3(0, 0.85, 0), Vector3(-0.98, 0.04, z), Vector3(-0.98, -1.54, z), Vector3(0.98, -1.54, z), Vector3(0.98, 0.04, z), Vector3(0, 0.85, 0)]
		f.rohr("matt", p, p.map(func(_v: Vector3) -> float: return 0.035), 5, SEIL.darkened(0.25), SEIL)
	f.lage = hin
	_laterne(Vector3(1.0, 5.3, 3.75), 1.1)
	f.lage = Transform3D.IDENTITY
	_warm(hin * Vector3(1.2, 3.6, 1.8), 9.0, 2.6)


## Dreibein mit Winde und einem halb gehobenen Block
func _dreibein(t: Transform3D) -> void:
	f.lage = t
	var spitze := Vector3(0, 6.4, 2.6)
	for p: Vector3 in [Vector3(-2.1, 0, 0.7), Vector3(2.1, 0, 0.7), Vector3(0, 0, -3.0)]:
		_balken_grob(p, spitze + (spitze - p).normalized() * 0.5, 0.3, 0.3, 0.03)
	for v: float in [0.22, 0.4]:
		var a := Vector3(-2.1, 0, 0.7).lerp(spitze, v)
		var b := Vector3(2.1, 0, 0.7).lerp(spitze, v)
		_stamm(a, b, 0.1)
	_stamm(Vector3(-1.75, 1.05, 0.95), Vector3(1.75, 1.05, 0.95), 0.17)
	for k in 4:
		var u := PI * k / 4.0
		f.balken("matt", Vector3(1.9, 1.05 + sin(u) * 0.8, 0.95 + cos(u) * 0.8), Vector3(1.9, 1.05 - sin(u) * 0.8, 0.95 - cos(u) * 0.8), 0.07, 0.07, EICHE_HELL, Vector3.RIGHT)
	for k in 3:
		f.lage = t * _ort(spitze)
		_wicklung(Vector3.ZERO, 0.2, 3)
		f.lage = t
	f.rohr("matt", [Vector3(0.3, 1.2, 0.95), spitze, Vector3(0, 2.6, 2.6)], [0.035, 0.035, 0.035], 5, SEIL.darkened(0.3), SEIL)
	f.lage = t * Transform3D(Basis(Vector3.UP, -0.4) * Basis(Vector3.BACK, 0.1), Vector3(0, 1.9, 2.6))
	f.stein("matt", Vector3(-0.7, -1.0, -0.6), Vector3(0.7, 0, 0.6), FRISCH[0], FRISCH[1], 0.03, 4, 0.06)
	for z: float in [-0.35, 0.35]:
		var p := [Vector3(0, 0.75, 0), Vector3(-0.73, 0.03, z), Vector3(-0.73, -1.03, z), Vector3(0.73, -1.03, z), Vector3(0.73, 0.03, z), Vector3(0, 0.75, 0)]
		f.rohr("matt", p, p.map(func(_v: Vector3) -> float: return 0.03), 5, SEIL.darkened(0.25), SEIL)
	f.lage = Transform3D.IDENTITY


## Arbeitsgerüst aus Rundholz und Bohlen vor der nächsten Felsstufe
func _geruest(t: Transform3D, breit: float, stockwerke: int) -> void:
	f.lage = t
	var n := roundi(breit / 1.7)
	var hoch := stockwerke * 1.9
	for k in n + 1:
		var x := lerpf(-breit * 0.5, breit * 0.5, float(k) / n)
		for z: float in [-1.0, 0.5]:
			_stamm(Vector3(x, -0.3, z), Vector3(x + f.z(-0.08, 0.08), hoch + f.z(0.3, 0.9), z + f.z(-0.05, 0.05)), 0.085)
	for r in stockwerke:
		var y := (r + 1) * 1.9
		for z: float in [-1.0, 0.5]:
			_stamm(Vector3(-breit * 0.5 - 0.35, y - 0.1, z + 0.12), Vector3(breit * 0.5 + 0.35, y - 0.1 + f.z(-0.05, 0.05), z + 0.12), 0.07)
		var von := -breit * 0.5 - (0.2 if r % 2 else 0.0)
		var bis := breit * (0.5 if r % 2 == 0 else 0.15)
		for k in 4:
			var z := -0.95 + k * 0.38
			f.quader("matt", Vector3(von - f.z(0.0, 0.25), y, z), Vector3(bis + f.z(0.0, 0.3), y + 0.07, z + 0.34), BRETT.darkened(f.z(0.05, 0.3)), BRETT.lightened(0.05), 0.01, 0.015)
		var s := 1.0 if r % 2 else -1.0
		_stamm(Vector3(-s * breit * 0.5, y - 1.85, 0.62), Vector3(s * breit * 0.5, y - 0.05, 0.62), 0.06)
		var lx := breit * (0.3 if r % 2 == 0 else -0.3)  # Leiter
		for e: float in [-0.2, 0.2]:
			f.balken("matt", Vector3(lx + e, y - 1.9, 0.85), Vector3(lx + e, y + 0.7, 0.42), 0.06, 0.06, EICHE_HELL)
		for k in 6:
			var v := (k + 0.5) / 6.0
			f.balken("matt", Vector3(lx - 0.24, y - 1.9 + v * 2.6, lerpf(0.85, 0.42, v)), Vector3(lx + 0.24, y - 1.9 + v * 2.6, lerpf(0.85, 0.42, v)), 0.045, 0.045, EICHE_HELL, Vector3.BACK)
	_laterne(Vector3(-breit * 0.22, hoch - 0.12, 0.62), 1.0)
	f.lage = Transform3D.IDENTITY
	_warm(t * Vector3(-breit * 0.22, hoch - 0.8, 1.4), 8.0, 2.2)
