extends "res://grafik/orte/hafen.gd"
## Segelschiff: eine große antike Galeere mit einem mächtigen Mast. Ihre Bordwand ist eine einzige glatte Kurve. Sie ankert
## in einer Bucht mit geschichteten Kalkfelsen, einem verwinkelten Dorf am Hang und einem Strand mit Steg. Links das Heck
## unter dem Sonnensegel, rechts der offene Bug, in der Mitte das erhöhte Deck. An Bord ist alles aus Holz und Tuch.

const DIELE := Color("dcbc88")
const DIELE_TIEF := Color("ab8658")
const DECK := Color("c6a576")  # ein Ton für alle Bohlen, die Bretter weichen nur in der Helligkeit ab
const VERWITTERT := Color("b9a78c")
const RUMPF := Color("6e4430")
const RUMPF_TIEF := Color("452b22")
const KRUG := Color("c8673a")
const LADEN := Color("4fa08c")
const LEINEN := Color("f6ead0")
const SEE := -2.6
const HECK := 1.3
const MITTE := 2.2
const TRAUFE := 4.4  # Wandhöhe der Deckshäuser
const BRONZE := Color("b98a3c")
const LAND_VON := -3.72  # die Küste in Winkeln, dazwischen liegt nach vorn (+z) das offene Meer
const LAND_BIS := 0.62
const TOR := -2.72
const KALKTON := [Color("d9c8aa"), Color("c8b392"), Color("e6d9bf"), Color("bda68a"), Color("d2bf9d")]
const PLATZ := Vector2(-1.5, 43.0)  # im Dorf: Meter am Ufer entlang, Meter landeinwärts
const GASSEN := [
	[Vector2(22, 12), Vector2(15, 18), Vector2(8, 23), Vector2(9.5, 30), Vector2(4, 37), Vector2(-1.5, 43), Vector2(-5, 51), Vector2(-1, 58), Vector2(9, 65)],
	[Vector2(-47, 20), Vector2(-35, 24), Vector2(-24, 22), Vector2(-12, 26), Vector2(-2, 24), Vector2(8, 23), Vector2(20, 27), Vector2(33, 25), Vector2(47, 29)],
	[Vector2(-42, 34), Vector2(-30, 37), Vector2(-20, 35), Vector2(-10, 39), Vector2(-1.5, 43), Vector2(11, 42), Vector2(22, 39), Vector2(34, 42), Vector2(46, 40)],
	[Vector2(-30, 37), Vector2(-28, 46), Vector2(-19, 52), Vector2(-5, 51)], [Vector2(22, 39), Vector2(20, 49), Vector2(24, 57)]]
const ACHTER := 7.4  # Höhe des Achterdecks, nur Kulisse
const VORN := 2.6  # Höhe der kurzen Decks hinter Heck und Bug
const RAH := 44.0
const SEGEL := 27.0
const SEGEL_BREIT := 20.5  # halbe Breite

const SCHWARZ := Color("150d0b")  # ganz unten in den Fugen
const SCHMIEDE := Color("454850")
const ROST := Color("8a5233")
const DICK := 0.115  # Dicke der Deckbohlen

var _luken := [
	[0.0, Vector2(-16.6, 0), Vector2(0.95, 1.5)], [0.0, Vector2(16.6, 0), Vector2(0.95, 1.5)],
	[MITTE, Vector2(-6.4, 2.6), Vector2(1.25, 1.0)], [MITTE, Vector2(6.4, -2.6), Vector2(1.25, 1.0)],
	[0.0, Vector2(-5.2, -10.6), Vector2(1.25, 0.9)], [0.0, Vector2(5.2, 10.6), Vector2(1.25, 0.9)],
	[0.0, Vector2(-5.2, 10.6), Vector2(1.25, 0.9)], [0.0, Vector2(5.2, -10.6), Vector2(1.25, 0.9)],
	[VORN, Vector2(28.6, 0), Vector2(0.8, 1.6)]]  # Öffnungen unter den Gittern: [Höhe, Mitte (x, z), halbe Größe]
var _qualm := 0  # so viele Schornsteine rauchen schon


func _stimmung() -> Dictionary:
	return {"hoch": -20.0, "seite": 207.0, "sonne": "ffb890", "kraft": 1.55, "schatten": "b0b0e4", "umlicht": 0.72, "nebel": "f2c3b8", "nebel_ab": 85.0, "nebel_bis": 480.0,
		"himmel": {"oben": "7da4dc", "mitte": "e6bccb", "rand": "ffc9ae", "schein": "ffb07a", "bedeckt": 0.32, "wolke_tief": "b59ac4", "wolke_hell": "ffd9c4", "scheibe": 0.045, "scheibenfarbe": "fff0d0"},
		"see": {"ton": "e8c4d0", "glanz": "ffa878"}}


## Höhe der Bordwand: in der Mitte niedrig, zu den Enden steigt sie gleichmäßig an
static func rand(x: float) -> float:
	var a := minf(absf(x), 24.4)
	var h := 1.5 + 1.45 * pow(a / 24.4, 2.0)
	if absf(x) > 24.4:
		var d := absf(x) - 24.4
		h += d * 0.12 + pow(d / 10.0, 2.0) * (1.7 if x > 0.0 else 3.0)
	return h


## Halbe Breite des Decks bis zur Bordwand: eine einzige glatte Kurve vom Heck bis zum Bug, der Bug läuft länger aus
static func breite(x: float) -> float:
	if x > 24.4:
		x = 24.4 + (x - 24.4) * 0.72
	return 14.2 * (1.0 - pow(minf(absf(x) / 33.0, 1.0), 4.0))


## Boden des Achterdecks, er steigt zum Steven hin an
static func achter(x: float) -> float:
	return ACHTER + 1.1 * pow(clampf((-24.9 - x) / 7.2, 0.0, 1.0), 1.5)


## An diesen Stellen knickt die Bordwand, im Bild und in den Kartendaten gleich
static func stationen() -> Array:
	return range(23).map(func(i: int) -> float: return lerpf(-24.4, 24.4, i / 22.0))


## So weit wölbt sich das Segel nach vorn. t: 0 oben, 1 unten, u: -1 bis 1 quer
static func bauch(t: float, u: float) -> float:
	return sin(clampf(t, 0.0, 1.0) * PI * 0.86) * 1.5 * (1.0 - 0.55 * u * u)


func _kasten(art: String, a: Vector3, b: Vector3, _i: int) -> void:
	f.lage = _b.lage
	var m := (a + b) * 0.5
	match art:
		"deck":
			_podest(a, b, [0, 1, 2, 3], 0)
		"planke":
			if _b.lage != Transform3D.IDENTITY:
				_tuerblatt(a, b)
			else:
				_stufe(Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, b.z), minf(0.15, b.y + 0.04))
		"tritt":
			_stufe(Vector3(a.x, b.y, a.z + 0.1), Vector3(b.x, b.y, b.z - 0.1), 0.095)
			_glatt("matt", Vector3(a.x + (0.03 if m.x < 0.0 else 0.0), maxf(b.y - 0.21, -0.02), a.z + 0.14), Vector3(b.x - (0.0 if m.x < 0.0 else 0.03), b.y - 0.09, b.z - 0.14), RUMPF_TIEF, RUMPF_TIEF)
		"wand":
			_hauswand(a, b)
		"pfeiler":
			_pfeiler(a, b)
		"reling":
			_gelaender(a, b)
		"aufbau":
			_deckshaus(a, b)
		"ballen":
			_ballen(a, b)
		"querbalken":
			_block(a, b, RUMPF, RUMPF.lightened(0.18), 0.04)
		"faesser":
			a.z -= 0.15
			b.z += 0.15
			var y := (a.y + b.y) * 0.5
			_fassgruppe(a, Vector3(b.x, y, b.z))
			_fassgruppe(Vector3(a.x, y, a.z), b)
			_glatt("matt", Vector3(m.x - 0.55, 0.0, m.z - 0.55), Vector3(m.x + 0.55, b.y - 0.1, m.z + 0.55), RUMPF_TIEF.darkened(0.3), RUMPF_TIEF.darkened(0.3))
		"roof":
			if _b.lage != Transform3D.IDENTITY:
				_hausdach(a, b)
		"mast":
			_mast(a, b)


# --- Holz ---

## Ausgetretenes Trittbrett quer zum Weg, in der Mitte heller. Es reicht von a bis b auf Höhe b.y.
func _stufe(a: Vector3, b: Vector3, tief: float) -> void:
	var ton := _holzton(DECK)
	_glatt("matt", Vector3(a.x + 0.03, b.y - tief - 0.03, a.z + 0.04), Vector3(b.x - 0.03, b.y - tief, b.z - 0.04), RUMPF_TIEF, RUMPF_TIEF)
	_brett(Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.RIGHT), Vector3(0, b.y - 0.008 - f.z(0.0, 0.006), 0)), a.z - 0.01, b.z + 0.01, [a.x - 0.012, a.x - 0.012 + f.z(-0.008, 0.012), b.x + 0.012, b.x + 0.012 + f.z(-0.012, 0.008)], ton, tief, 0.75)


## Ein altes Brett: ausgefranste Kanten, abgebrochene Ecken, Risse von den Enden her, Astlöcher und Nägel. Es liegt in der Ebene
## von t (x längs, z quer, y heraus). ecken: quer unten bei p0 und p1, quer oben bei p0 und p1. tief: so weit reichen die Kanten hinab.
func _brett(t: Transform3D, p0: float, p1: float, ecken: Array, ton: Color, tief: float, rau := 1.0, kappe := Callable()) -> void:
	var l := p1 - p0
	var breit: float = minf(ecken[2] - ecken[0], ecken[3] - ecken[1])
	var m := Vector3((p0 + p1) * 0.5, 0, (ecken[0] + ecken[1] + ecken[2] + ecken[3]) * 0.25)
	t = t * Transform3D(Basis(Vector3.RIGHT, f.z(-0.014, 0.014)) * Basis(Vector3.BACK, f.z(-0.006, 0.006) / maxf(l, 1.0)), m) * Transform3D(Basis.IDENTITY, -m)  # liegt nie ganz eben
	var rand := PackedVector2Array()
	var offen := {}
	for versuch in 6:  # überschneidet sich der Umriss, wird neu gewürfelt, zuletzt ohne Schäden
		var u := _brett_umriss(p0, p1, ecken, rau if versuch < 5 else 0.0)
		rand = u[0]
		offen = u[1]
		if not Geometry2D.triangulate_polygon(rand).is_empty():
			break
	var stuecke: Array[PackedVector2Array] = [rand]
	if kappe.is_valid():  # an der Rundung des Rumpfs abgeschnitten
		var form := PackedVector2Array()
		var u0: float = minf(ecken[0], ecken[1]) - 0.06
		var u1: float = maxf(ecken[2], ecken[3]) + 0.06
		for k in 9:
			var u := lerpf(u0, u1, k / 8.0)
			form.append(Vector2(kappe.call(100.0, u) + 0.001, u))
		for k in 9:
			var u := lerpf(u1, u0, k / 8.0)
			form.append(Vector2(kappe.call(-100.0, u) - 0.001, u))
		if not Array(rand).all(func(q: Vector2) -> bool: return absf(kappe.call(q.x, q.y) - q.x) < 0.001):
			stuecke = Geometry2D.intersect_polygons(rand, form)
			offen = {}
	for q: Array in _luken:
		if absf((t * m).y - q[0]) > 0.06 or t.basis.y.y < 0.9:
			continue
		var loch := _luke_in(t, q)
		var neu: Array[PackedVector2Array] = []
		for w in stuecke:
			if Geometry2D.intersect_polygons(w, loch).is_empty():
				neu.append(w)
			else:
				offen = {}
				neu.append_array(Geometry2D.clip_polygons(w, loch))
		stuecke = neu
	for w in stuecke:
		_brett_stueck(t, w, offen, ton, tief)
	var oben := t.basis * Vector3.UP
	var fleck := func(o: Vector2, g: Vector2, hoch: float, c: Color, seiten: int) -> void:
		if not stuecke.any(func(w: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(o - Vector2(0.03, 0), w) and Geometry2D.is_point_in_polygon(o + Vector2(0.03, 0), w)):
			return
		var q := PackedVector3Array()
		for k in seiten:
			var w := TAU * k / seiten + 0.4
			q.append(t * Vector3(o.x + cos(w) * g.x, hoch, o.y + sin(w) * g.y))
		f.platt("matt", q, oben, c)
	if breit < 0.2:
		return
	if l > 1.0 and f.wuerfel.randf() < 0.55 * rau:
		var v := f.z(0.25, 0.75)
		var o := Vector2(lerpf(p0, p1, v), lerpf(lerpf(ecken[0], ecken[1], v), lerpf(ecken[2], ecken[3], v), f.z(0.32, 0.68)))
		var g := f.z(0.03, 0.05)
		fleck.call(o, Vector2(g * 1.7, g), 0.0035, ton.darkened(0.2), 7)
		fleck.call(o, Vector2(g * 0.9, g * 0.5), 0.007, ton.darkened(0.5), 6)
	if l > 0.5:
		for v: float in [0.0, 1.0]:
			for u: float in [0.22, 0.78]:
				var o := Vector2(lerpf(p0 + 0.11, p1 - 0.11, v) + f.z(-0.015, 0.015), lerpf(lerpf(ecken[0], ecken[1], v), lerpf(ecken[2], ecken[3], v), u + f.z(-0.04, 0.04)))
				fleck.call(o, Vector2(0.017, 0.017), 0.005, Color("3b2a26"), 5)


## Ein Brett weicht vom gemeinsamen Ton nur wenig in der Helligkeit ab
func _holzton(c: Color) -> Color:
	var v := f.z(-0.075, 0.07)
	return c.lightened(v) if v > 0.0 else c.darkened(-v)


## Öffnung unter einem Gitter in den Koordinaten eines Bretts
func _luke_in(t: Transform3D, q: Array) -> PackedVector2Array:
	var um := t.affine_inverse()
	var loch := PackedVector2Array()
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var v := um * Vector3(q[1].x + e.x * q[2].x, q[0], q[1].y + e.y * q[2].y)
		loch.append(Vector2(v.x, v.z))
	return loch


## Ein Stück Brett mit gebrochenen Kanten und dicken Seiten, die nach unten dunkel werden
func _brett_stueck(t: Transform3D, rand: PackedVector2Array, offen: Dictionary, ton: Color, tief: float) -> void:
	var dreiecke := Geometry2D.triangulate_polygon(rand)
	if dreiecke.is_empty():
		return
	var n := rand.size()
	var oben := t.basis * Vector3.UP
	var dreh := -1.0 if Geometry2D.is_polygon_clockwise(rand) else 1.0
	var aussen := []  # je Kante nach außen
	for k in n:
		var d := rand[(k + 1) % n] - rand[k]
		aussen.append(Vector2(d.y, -d.x).normalized() * dreh)
	var farben := []
	var normalen := []
	for k in n:  # die Farbe wechselt weich über das Brett, zum Rand hin wirkt es gewölbt
		var o := t * Vector3(rand[k].x, 0, rand[k].y)
		var hell := 0.06 * sin(o.x * 0.8 + o.y * 1.7) * sin(o.z * 1.1 + 0.6) + f.z(-0.012, 0.012)
		if tief == DICK:  # an Deck in der Mitte hell gelaufen, zur Bordwand hin dunkler
			hell -= 0.13 * (1.0 - smoothstep(0.2, 3.2, breite(o.x) - absf(o.z)))
		farben.append(ton.lightened(hell) if hell > 0.0 else ton.darkened(-hell))
		var a: Vector2 = aussen[k] + aussen[(k + n - 1) % n]
		normalen.append((oben + t.basis * Vector3(a.x, 0, a.y) * 0.13).normalized())
	var ort := func(q: Vector2, y: float) -> Vector3: return t * Vector3(q.x, y, q.y)
	for k in range(0, dreiecke.size(), 3):
		var a := dreiecke[k]
		var b := dreiecke[k + 1]
		var c := dreiecke[k + 2]
		f.tri("matt", ort.call(rand[a], 0.0), ort.call(rand[b], 0.0), ort.call(rand[c], 0.0), normalen[a], normalen[b], normalen[c], farben[a], farben[b], farben[c])
	for k in n:
		var a := rand[k]
		var b := rand[(k + 1) % n]
		if a.distance_to(b) < 0.003:
			continue
		var aus: Vector2 = aussen[k]
		var seite := (t.basis * Vector3(aus.x, 0, aus.y)).normalized()
		var fase := 0.0
		if not offen.has(k):  # gebrochene Kante, hell abgegriffen
			fase = 0.009
			var c := ton.lightened(0.1)
			var nn := (seite + oben).normalized()
			f.platt("matt", PackedVector3Array([ort.call(a, 0.0), ort.call(b, 0.0), ort.call(b + aus * fase, -fase), ort.call(a + aus * fase, -fase)]), nn, c)
		var o0: Vector3 = ort.call(a + aus * fase, -fase)
		var o1: Vector3 = ort.call(b + aus * fase, -fase)
		var u0: Vector3 = ort.call(a + aus * fase, -tief)
		var u1: Vector3 = ort.call(b + aus * fase, -tief)
		var hell := ton.darkened(0.22)
		var dunkel := SCHWARZ.lerp(ton, 0.12)
		f.tri("matt", o0, o1, u1, seite, seite, seite, hell, hell, dunkel)
		f.tri("matt", o0, u1, u0, seite, seite, seite, hell, dunkel, dunkel)


## Dunkler Grund tief unter den Bohlen, mit Öffnungen für die Gitter
func _tiefgrund(ecken: PackedVector2Array, hoehe: float) -> void:
	var stuecke: Array[PackedVector2Array] = [ecken]
	for q: Array in _luken:
		if absf(q[0] - hoehe) > 0.3:
			continue
		var loch := _luke_in(Transform3D(Basis.IDENTITY, Vector3(0, hoehe, 0)), q)
		var neu: Array[PackedVector2Array] = []
		for w in stuecke:
			if Geometry2D.intersect_polygons(w, loch).is_empty():
				neu.append(w)
			else:
				neu.append_array(Geometry2D.clip_polygons(w, loch))
		stuecke = neu
	for w in stuecke:
		if w.size() < 3:
			continue
		var dreiecke := Geometry2D.triangulate_polygon(w)
		for k in range(0, dreiecke.size(), 3):
			f.platt("matt", PackedVector3Array(range(3).map(func(i: int) -> Vector3: return Vector3(w[dreiecke[k + i]].x, hoehe, w[dreiecke[k + i]].y))), Vector3.UP, SCHWARZ)


## Streifen Grund von x0 bis x1, dazu alle anderthalb Meter ein Decksbalken unter den Bohlen
func _grundstreifen(x0: float, x1: float, b0: float, b1: float, hoehe: float, balken := true) -> void:
	for k in 2:
		var u := lerpf(x0, x1, k * 0.5)
		var v := lerpf(x0, x1, k * 0.5 + 0.5)
		var bu := lerpf(b0, b1, k * 0.5)
		var bv := lerpf(b0, b1, k * 0.5 + 0.5)
		_tiefgrund(PackedVector2Array([Vector2(u, -bu), Vector2(v, -bv), Vector2(v, bv), Vector2(u, bu)]), hoehe)
		if balken and not _luken.any(func(q: Array) -> bool: return absf(q[0] - hoehe) < 0.3 and absf(q[1].x - u) < q[2].x + 0.2):
			var b := minf(bu, bv)
			f.platt("matt", PackedVector3Array([Vector3(u + 0.02, hoehe + 0.03, -b), Vector3(u + 0.2, hoehe + 0.03, -b), Vector3(u + 0.2, hoehe + 0.03, b), Vector3(u + 0.02, hoehe + 0.03, b)]), Vector3.UP, RUMPF_TIEF)


func _brett_umriss(p0: float, p1: float, ecken: Array, rau: float) -> Array:
	var l := p1 - p0
	var breit: float = minf(ecken[2] - ecken[0], ecken[3] - ecken[1])
	var rand := PackedVector2Array()
	var offen := {}  # Kanten in einem Riss bleiben ohne Fase
	var luft := 0.0105  # davon 9 mm gebrochene Kante, die Bohlen liegen dicht
	for seite in 2:  # erst die untere Kante hin mit dem Ende p1, dann die obere zurück mit dem Ende p0
		var s := 1.0 if seite == 0 else -1.0
		var quer := func(v: float) -> float: return lerpf(ecken[0], ecken[1], v) if seite == 0 else lerpf(ecken[3], ecken[2], v)
		var laengs := func(v: float) -> float: return lerpf(p0 + luft, p1 - luft, v) if seite == 0 else lerpf(p1 - luft, p0 + luft, v)
		var stellen := []
		if ecken.size() > 4:  # Fuge mit dem Nachbarn geteilt: beide knicken an denselben Stellen
			for k in range(ceili((p0 + 0.1) / 0.5), floori((p1 - 0.1) / 0.5) + 1):
				stellen.append(k * 0.5)
			if seite:
				stellen.reverse()
		else:
			var n := maxi(1, roundi(l / 0.8))
			for k in range(1, n):
				stellen.append(laengs.call((k + f.z(0.2, 0.8)) / n))
		for x: float in stellen:
			var u: float = (ecken[4 + seite].call(x) if ecken.size() > 4 else quer.call((x - p0) / l if seite == 0 else (p1 - x) / l)) + s * luft
			if f.wuerfel.randf() < 0.09 * rau:  # ein Span ist heraus
				var w := f.z(0.05, 0.1)
				rand.append(Vector2(x - s * w, u))
				rand.append(Vector2(x - s * w * 0.5, u + s * f.z(0.008, 0.018) * rau))
				rand.append(Vector2(x + s * w * 0.4, u + s * f.z(0.005, 0.012) * rau))
				rand.append(Vector2(x + s * w * 0.7, u))
			else:
				rand.append(Vector2(x, u))
		var e0: float = quer.call(1.0) + s * luft  # das Ende
		var e1: float = (ecken[3] if seite == 0 else ecken[0]) - s * luft
		var xe: float = laengs.call(1.0)
		for ecke in 2:
			var eu := e0 if ecke == 0 else e1
			var hin := s if ecke == 0 else -s
			if f.wuerfel.randf() < 0.07 * rau:  # Ecke abgebrochen
				var ab := [Vector2(xe - s * f.z(0.03, 0.07), eu), Vector2(xe - s * f.z(0.0, 0.003), eu + hin * breit * f.z(0.05, 0.12))]
				if ecke:
					ab.reverse()
				rand.append_array(PackedVector2Array(ab))
			else:
				rand.append(Vector2(xe - s * f.z(0.0, 0.003) * rau, eu))
			if ecke == 0 and l > 0.9 and f.wuerfel.randf() < 0.55 * rau:  # Riss
				var m := lerpf(e0, e1, f.z(0.35, 0.65))
				var weite := f.z(0.004, 0.008)
				var lang := minf(f.z(0.25, 0.9), l * 0.42)
				offen[rand.size()] = true
				offen[rand.size() + 1] = true
				rand.append(Vector2(xe - s * 0.008, m - s * weite))
				rand.append(Vector2(xe - s * lang, m + f.z(-0.03, 0.03)))
				rand.append(Vector2(xe - s * 0.008, m + s * weite))
	return [rand, offen]


## Brett an einer Wand: x0 bis x1 und y0 bis y1 in der Ebene z = vorn, senkrecht oder liegend
func _wandbrett(x0: float, x1: float, y0: float, y1: float, vorn: float, tief: float, ton: Color, senkrecht: bool) -> void:
	var v := func() -> float: return f.z(-0.001, 0.001)
	if senkrecht:
		_brett(Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), Vector3(0, 0, vorn)), y0, y1, [x0 + v.call(), x0 + v.call(), x1 + v.call(), x1 + v.call()], ton, tief, 0.8)
	else:
		_brett(Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP), Vector3(0, 0, vorn)), x0, x1, [y0 + v.call(), y0 + v.call(), y1 + v.call(), y1 + v.call()], ton, tief, 0.8)


## Fensterladen, der ein wenig schief hängt
func _laden(q: Array, vorn := 0.2) -> void:
	var hin := f.lage
	var m := Vector3(q[0], (q[2] + q[3]) * 0.5, 0)
	f.lage = hin * Transform3D(Basis(Vector3.BACK, f.z(0.012, 0.045) * (1.0 if wuerfel(2) else -1.0)), m) * Transform3D(Basis.IDENTITY, -m)
	_fenster(q, vorn, LADEN.darkened(f.z(0.0, 0.12)), 0, true)
	f.lage = hin


## Behauener Balken: ein Kasten, dem Ecken und Kanten abgeschlagen sind
func _grob(a: Vector3, b: Vector3, c: Color, oben: Color, fase := 0.02, schlag := 0.05) -> void:
	var fl := Form._quader(a, b)
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	for k in 5:
		var e := Vector3([-1.0, 1.0][wuerfel(2)], [-1.0, 1.0][wuerfel(2)], [-1.0, 1.0][wuerfel(2)])
		var n := (e * Vector3(f.z(0.3, 1.0), f.z(0.3, 1.0), f.z(0.3, 1.0))).normalized()
		var tiefe := minf(f.z(0.3, 1.0) * schlag, minf(h.x, minf(h.y, h.z)) * 0.6)
		fl = Form._schnitt(fl, n, n.dot(m + e * h) - tiefe)
	f.koerper("matt", fl, fase, c, oben, 0.07)


## Knorriger runder Pfosten, unten mit einem Keilkranz im Deck, oben abgerundet
func _knorren(fuss: Vector3, hoch: float, dick: float) -> void:
	var c := RUMPF.lerp(DIELE_TIEF, f.z(0.05, 0.35))
	var x := f.z(-0.034, 0.034)
	var z := f.z(-0.02, 0.02)
	hoch += f.z(-0.03, 0.05)
	f.rohr("matt", [fuss, fuss + Vector3(x, hoch * 0.3, z), fuss + Vector3(-x, hoch * 0.65, -z), fuss + Vector3(0, hoch - 0.05, 0), fuss + Vector3(0, hoch, 0), fuss + Vector3(0, hoch + 0.012, 0)], [dick * 1.12, dick * 0.94, dick * 1.04, dick, dick * 0.72, 0.005], 8, c.darkened(0.12), c.lightened(0.1))


## Seilwicklung um einen Pfosten
func _wicklung(m: Vector3, dick: float, gaenge: int) -> void:
	var hin := f.lage
	for k in gaenge:
		f.lage = hin * Transform3D(Basis(Vector3(f.z(-0.1, 0.1), 1, f.z(-0.1, 0.1)).normalized(), f.z(0, 3)).orthonormalized(), m + Vector3(0, (k - gaenge * 0.5) * 0.042, 0))
		f.dreh("matt", [Vector2(dick, -0.02), Vector2(dick + 0.03, -0.012), Vector2(dick + 0.03, 0.012), Vector2(dick, 0.02)], 9, [SEIL.darkened(0.15), SEIL, SEIL.darkened(0.05)])
	f.lage = hin


## Dielen als flache Bretter: nur Oberseite und schmale Fasen. Oben liegt höchstens auf y.
func _dielen_auf(x0: float, x1: float, z0: float, z1: float, y: float, lang: int, frei := Callable(), weit := Callable()) -> void:
	var l0 := x0 if lang == 0 else z0
	var l1 := x1 if lang == 0 else z1
	var q0 := z0 if lang == 0 else x0
	var q1 := z1 if lang == 0 else x1
	var n := maxi(1, roundi((q1 - q0) / 0.5))
	var kante := q0
	var takt := f.z(0.0, 9.0)
	var welle := func(i: int, x: float) -> float:  # die Fugen laufen nicht ganz gerade, Nachbarn teilen sich dieselbe
		return 0.0 if i == 0 or i == n else 0.028 * sin(x * 0.9 + i * 2.4 + takt) + 0.022 * sin(x * 0.37 + i * 4.1)
	for i in n:  # ungleich breite, dicke Bohlen
		var u0 := kante + 0.001
		kante = q1 if i == n - 1 else q0 + (q1 - q0) * (i + 1 + f.z(-0.27, 0.27)) / n
		var u1 := kante - 0.001
		if weit.is_valid():  # so weit reicht diese Reihe zu beiden Seiten
			l1 = weit.call(minf(absf(u0), absf(u1)))
			l0 = -l1
		var s := l0 - f.z(0.0, 1.6)
		while s < l1 - 0.05:
			var e := s + f.z(1.5, 4.4)
			if l1 - e < 0.9:
				e = l1
			var p0 := maxf(s, l0) + 0.001
			var p1 := e - 0.001
			s = e
			var m := Vector2((p0 + p1) * 0.5, (u0 + u1) * 0.5)
			if lang == 2:
				m = Vector2(m.y, m.x)
			if p1 - p0 < 0.05 or (frei.is_valid() and not frei.call(m, (p1 - p0) * 0.5)):
				continue
			var h := y - 0.007 - f.z(0.0, 0.014)
			var ton := _holzton(DECK)
			var ecken := [u0 + welle.call(i, p0), u0 + welle.call(i, p1), u1 + welle.call(i + 1, p0), u1 + welle.call(i + 1, p1),
				func(x: float) -> float: return u0 + welle.call(i, x), func(x: float) -> float: return u1 + welle.call(i + 1, x)]
			var kappe := func(x: float, u: float) -> float:  # an der Schräge schräg abgeschnitten
				var ende: float = weit.call(absf(u))
				return clampf(x, -ende, ende)
			_brett(Transform3D(Basis.IDENTITY if lang == 0 else Basis(Vector3.BACK, Vector3.UP, Vector3.RIGHT), Vector3(0, h, 0)), p0, p1, ecken, ton, DICK, 1.0, kappe if weit.is_valid() else Callable())


## Senkrechte Bretter vor einer Wand, auf der Seite s des Kastens. Nichts ragt hinaus.
func _brettwand(a: Vector3, b: Vector3, s: int, farbe: Color, breit := 0.32, tief := 0.05) -> void:
	var hin := f.lage
	var q := _seite(a, b, s)
	f.lage = hin * q[0]
	var l: float = q[1]
	var n := maxi(1, roundi(l * 2.0 / breit))
	for i in n:
		var ton := _holzton(farbe.darkened(0.08).lerp(VERWITTERT, 0.12))
		_wandbrett(lerpf(-l, l, float(i) / n), lerpf(-l, l, float(i + 1) / n), 0.0, b.y - a.y, -f.z(0.032, 0.045), tief, ton, true)
	f.lage = hin


## Erhöhtes Deck: Dielen oben, an den sichtbaren Seiten Bretter mit Balken davor
func _podest(a: Vector3, b: Vector3, seiten: Array, lang: int) -> void:
	var farbe := RUMPF.lightened(0.06)
	var rein := func(s: int, weg: float) -> float: return weg if s in seiten else -0.05  # ohne Balken bis unter die Bordwand
	var ia := a + Vector3(rein.call(3, 0.09), 0.0, rein.call(2, 0.09))
	var ib := b - Vector3(rein.call(1, 0.09), 0.17, rein.call(0, 0.09))
	for q: Array in [[Vector3(ia.x, ia.y, ia.z), Vector3(ib.x, ib.y, ia.z), Vector3.FORWARD], [Vector3(ia.x, ia.y, ib.z), Vector3(ib.x, ib.y, ib.z), Vector3.BACK], [Vector3(ia.x, ia.y, ia.z), Vector3(ia.x, ib.y, ib.z), Vector3.LEFT], [Vector3(ib.x, ia.y, ia.z), Vector3(ib.x, ib.y, ib.z), Vector3.RIGHT]]:
		var p: Vector3 = q[0]
		var w: Vector3 = q[1]
		f.platt("matt", PackedVector3Array([p, Vector3(w.x, p.y, w.z), w, Vector3(p.x, w.y, p.z)]), q[2], SCHWARZ)
	var teile := maxi(1, ceili((ib.x - ia.x) / 1.1))
	for k in teile:
		var u := lerpf(ia.x, ib.x, float(k) / teile)
		var v := lerpf(ia.x, ib.x, (k + 1.0) / teile)
		_tiefgrund(PackedVector2Array([Vector2(u, ia.z), Vector2(v, ia.z), Vector2(v, ib.z), Vector2(u, ib.z)]), ib.y)
	_dielen_auf(a.x + rein.call(3, 0.13), b.x - rein.call(1, 0.13), a.z + rein.call(2, 0.13), b.z - rein.call(0, 0.13), b.y, lang)
	var hin := f.lage
	for s: int in seiten:
		f.lage = hin
		_brettwand(a, b - Vector3(0, 0.12, 0), s, DIELE_TIEF.lerp(RUMPF, 0.25), 0.36)
		var q := _seite(a, b, s)
		var l: float = q[1]
		var h := b.y - a.y
		f.lage = hin * q[0]
		var v := 0.012 * (s % 2) if seiten.size() > 1 else 0.0  # an den Ecken liegt nichts genau aufeinander
		var lb := l - 0.03 if v > 0.0 else l
		_block(Vector3(-lb, h - 0.2, -0.12), Vector3(lb, h - 0.004 - v, -0.002 - v), farbe, farbe.lightened(0.12), 0.02)
		_block(Vector3(-lb, 0.0, -0.1), Vector3(lb, 0.16 - v, -0.004 - v), RUMPF, RUMPF.lightened(0.12), 0.02)
		var n := roundi(l * 2.0 / 1.75)
		for i in n + 1:
			var x := lerpf(-l + 0.12, l - 0.12, float(i) / n)
			_block(Vector3(x - 0.07, 0.14, -0.1), Vector3(x + 0.07, h - 0.19, -0.018 - v), RUMPF.lightened(0.06), RUMPF.lightened(0.15), 0.016)
	f.lage = hin


## Dicker Pfosten aus verschraubten Balken mit Tauwerk. Daran sind die Taue des Mastes fest.
func _pfeiler(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var hin := f.lage
	_glatt("matt", a + Vector3(0.24, 0, 0.24), b - Vector3(0.24, 0.1, 0.24), RUMPF_TIEF, RUMPF_TIEF)
	var h := (b - a) * 0.5
	for i in 9:  # acht runde Balken zu einem Bündel verschnürt
		if i == 4:
			continue
		var dick := 0.215 + f.z(-0.008, 0.0)
		var p := Vector3(m.x + (i % 3 - 1) * (h.x - 0.215), 0, m.z + (i / 3 - 1) * (h.z - 0.215))
		var ton := DIELE_TIEF.lerp(RUMPF, f.z(0.25, 0.75))
		f.rohr("matt", [p + Vector3(f.z(-0.012, 0.012), 0, f.z(-0.012, 0.012)), p + Vector3(f.z(-0.012, 0.012), b.y * 0.45, f.z(-0.012, 0.012)), p + Vector3(0, b.y - 0.3, 0)], [dick * f.z(0.97, 1.05), dick * f.z(0.92, 1.0), dick * f.z(0.95, 1.03)], 10, ton.darkened(0.15), ton.lightened(0.06))
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * q[0]
		var w := 0.004 * (s % 2)
		for y: float in [0.95 if absf(m.x) < 10.0 else 1.75, 3.35]:  # Tauwerk, viermal herumgelegt
			for k in 4:
				_block(Vector3(-l - 0.03, y + k * 0.1, -0.1), Vector3(l + 0.03, y + k * 0.1 + 0.094 - w, 0.035 - w), SEIL.darkened(0.12 + 0.06 * (k % 2)), SEIL, 0.03)
		_block(Vector3(-l - 0.05, b.y - 0.62, -0.1), Vector3(l + 0.05, b.y - 0.28 - w, 0.045 - w), RUMPF, RUMPF.lightened(0.1), 0.02)
		for k in 3:  # geschnitzte Scheiben, wenig heller als das Holz
			f.lage = hin * (q[0] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(lerpf(-l + 0.16, l - 0.16, (k + 0.5) / 3.0), b.y - 0.45, 0.03))
			f.dreh("matt", [Vector2(0.1, 0.0), Vector2(0.085, 0.045), Vector2(0.05, 0.03), Vector2(0.0, 0.055)], 10, [DIELE_TIEF.lerp(RUMPF, 0.35)])
	f.lage = hin
	for y: Array in [[0.0, 0.2, 0.07], [0.2, 0.34, 0.03]]:  # Fuß
		_block(Vector3(a.x - y[2], a.y + y[0], a.z - y[2]), Vector3(b.x + y[2], a.y + y[1], b.z + y[2]), RUMPF_TIEF, RUMPF, 0.04)
	_block(Vector3(a.x - 0.03, b.y - 0.3, a.z - 0.03), Vector3(b.x + 0.03, b.y - 0.17, b.z + 0.03), RUMPF, RUMPF.lightened(0.12), 0.03)
	_block(Vector3(a.x - 0.1, b.y - 0.18, a.z - 0.1), Vector3(b.x + 0.1, b.y, b.z + 0.1), RUMPF, RUMPF.lightened(0.2), 0.05)
	if absf(m.x) < 10.0 and m.z * m.x > 0.0 or absf(m.x) > 10.0 and absf(m.z) > 7.0:
		f.lage = _seite(a, b, 0 if m.z > 0.0 else 2)[0]
		_ranke([Vector3(-0.3, 5.1, 0.03), Vector3(-0.1, 4.2, 0.03), Vector3(0.15, 3.5, 0.03)], 0.2, _bluehen(m.x, 0), 9.0, false)
	f.lage = hin


## Am Heck blüht es violett und weiß, am Bug leuchtend rosa. So weiß man immer, wo man ist.
static func _bluehen(x: float, nr: int) -> Array:
	if nr % 2:
		return EFEU
	return FLIEDER if x < 0.0 else ROT


## Handlauf aus einem krummen Rundholz durch alle Punkte, am ersten steht er um ueber hinaus
func _handlauf(punkte: Array, ueber := Vector3.ZERO) -> void:
	var weg := []
	var dick := []
	if ueber != Vector3.ZERO:
		weg.append(punkte[0] + ueber)
		dick.append(0.056)
	for k in punkte.size():
		weg.append(punkte[k])
		dick.append(0.068)
		if k < punkte.size() - 1:
			var m: Vector3 = (punkte[k] as Vector3).lerp(punkte[k + 1], f.z(0.4, 0.6))
			weg.append(m + Vector3(0, f.z(-0.03, 0.006), f.z(-0.008, 0.008)))
			dick.append(f.z(0.058, 0.066))
	var c := DIELE_TIEF.lerp(DIELE, 0.35)
	f.rohr("matt", weg, dick, 8, c, c.lightened(0.06))
	for e: Array in [[weg[0], (weg[0] - weg[1]).normalized(), dick[0]], [weg[-1], (weg[-1] - weg[-2]).normalized(), dick[-1]]]:  # Hirnholz
		var u := (e[1] as Vector3).cross(Vector3.UP).normalized()
		var v := (e[1] as Vector3).cross(u)
		var q := PackedVector3Array()
		for k in 8:
			q.append(e[0] + e[1] * 0.004 + (u * cos(TAU * k / 8.0) + v * sin(TAU * k / 8.0)) * e[2])
		f.platt("matt", q, e[1], DIELE.lightened(0.05))


## Geschlossene Brüstung oder Handlauf, je nach Höhe des Kastens
func _gelaender(a: Vector3, b: Vector3) -> void:
	var lang := 0 if b.x - a.x > b.z - a.z else 2
	var g: float = b[lang] - a[lang]
	var n := maxi(1, roundi(g / 1.7))
	var m := (a + b) * 0.5
	if b.y - a.y > 0.3:
		for i in n:  # zwischen den Pfosten je zwei behauene Bretter, keines ganz gerade
			for k in 2:
				var p := a
				var q := b
				p[lang] = lerpf(a[lang], b[lang], float(i) / n) + 0.02
				q[lang] = lerpf(a[lang], b[lang], (i + 1.0) / n) - 0.02
				p.y = lerpf(a.y + 0.03, b.y - 0.03, k * 0.5) + 0.012
				q.y = lerpf(a.y + 0.03, b.y - 0.03, k * 0.5 + 0.5) - 0.012
				var ton := _holzton(DIELE_TIEF.lerp(RUMPF, 0.17).lerp(VERWITTERT, 0.15))
				var hin := f.lage
				var o := (p + q) * 0.5
				f.lage = hin * Transform3D(Basis(Vector3.BACK if lang == 0 else Vector3.RIGHT, f.z(-0.012, 0.012)), o)
				_grob(p - o, q - o, ton, ton.lightened(0.1), 0.014, 0.05)
				f.lage = hin
		for i in n + 1:  # Pfosten bis über den Handlauf
			var p := Vector3(m.x, a.y - 0.02, m.z)
			p[lang] = lerpf(a[lang] + 0.08, b[lang] - 0.08, float(i) / n)
			_knorren(p, 1.12, 0.08)
			_wicklung(p + Vector3(0, 0.98, 0), 0.08, 5)
	elif g > 0.7:
		var griff := []
		for i in n + 1:
			var p := m
			p[lang] = lerpf(a[lang] + 0.08, b[lang] - 0.08, float(i) / n)
			griff.append(p)
		_handlauf(griff)


## Ladung: Sackleinen mit Tauen verschnürt, jede dritte liegt unter einer Plane
func _ballen(a: Vector3, b: Vector3) -> void:
	if wuerfel(3) == 0 or absf(a.x) > 6.0 and absf(b.x) > 6.0:
		_plane(a, b, [LADEN.lerp(LEINEN, 0.45), OCKER.lerp(LEINEN, 0.45), SEIL.lerp(LEINEN, 0.3)][wuerfel(3)])
		return
	var c := Color("dcb274").lerp(Color("c99557"), f.z(0, 1))
	if wuerfel(4) == 0:
		c = Color("c7b48a")
	var o := Vector3(0.015, 0, 0.015)
	f.stein("matt", a + o, b - o - Vector3(0, 0.02, 0), c, c.lightened(0.16), 0.05, 3, 0.07)
	for u: float in [0.3, 0.7]:
		var x := lerpf(a.x, b.x, u + f.z(-0.05, 0.05))
		_block(Vector3(x - 0.03, 0.0, a.z), Vector3(x + 0.03, b.y, b.z), SEIL.darkened(0.25), SEIL, 0.02)
	_block(Vector3(a.x, b.y * 0.52, a.z + 0.004), Vector3(b.x, b.y * 0.52 + 0.06, b.z - 0.004), SEIL.darkened(0.25), SEIL, 0.02)


# --- Häuser ---

## Hölzernes Deckshaus: hell gestrichene Bretter in einem Rahmen, Rundtüren, Fensterläden. Das Dach ist
## flach und aus Bohlen.
func _deckshaus(a: Vector3, b: Vector3) -> void:
	var hin := f.lage
	var innen := 1 if a.x < 0.0 else 3  # diese Seite schaut zum erhöhten Deck
	_glatt("matt", a + Vector3(0.18, 0, 0.18), b - Vector3(0.18, 0.03, 0.18), SCHWARZ, SCHWARZ)
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * (q[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
		_holzwand(l, 0.0, TRAUFE, s % 2, [0.12, TRAUFE - 0.14] if s % 2 else [0.12, 2.42, TRAUFE - 0.14])
		if s == innen:
			_rundtor(0.0, 1.25, MITTE, MITTE + 1.75)
		elif s % 2:
			_rundtor(0.0, 1.3, 0.0, 2.05)
			for x: float in [-1.35, 1.35]:
				_laden([x, 0.72, 2.75, 3.65, 0.0, "blind"])
		else:  # innen liegt die Treppe vor der Wand, die Tür sitzt weiter außen
			var aussen := signf(a.x) * (1.0 if s == 0 else -1.0)
			_rundtor(aussen * 1.75, 1.25, 0.0, 1.95)
			for x: float in [1.75, -1.75]:
				_laden([aussen * x, 0.85, 2.85, 3.8, 0.0, "blind"])
				_blumenkasten(aussen * x, 2.77, s + (0 if a.x > 0.0 else 1))
			if s == 0:
				_ranke([Vector3(aussen * 2.95, 0.0, 0.1), Vector3(aussen * 2.95, 1.6, 0.1), Vector3(aussen * 2.85, 3.0, 0.1), Vector3(aussen * 1.9, 4.15, 0.1), Vector3(aussen * 0.2, 4.2, 0.1)], 0.2, _bluehen(a.x, 0), 9.0)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, 0, 0))
	# Flaches Dach aus Bohlen auf Balken. Am Bug liegt Ladung unter einer Plane darauf, am Heck spannt ein Sonnentuch.
	var lx := (b.x - a.x) * 0.5 + 0.2
	var lz := (b.z - a.z) * 0.5 + 0.2
	for k in 7:
		var x := lerpf(-lx + 0.2, lx - 0.2, k / 6.0)
		_block(Vector3(x - 0.08, TRAUFE - 0.13, -lz - 0.14), Vector3(x + 0.08, TRAUFE + 0.02, lz + 0.14), RUMPF, RUMPF.lightened(0.12), 0.025)
	var z := -lz
	while z < lz - 0.05:
		var z1 := minf(z + f.z(0.3, 0.46), lz)
		var ton := _holzton(DIELE.lerp(RUMPF, 0.38))
		_block(Vector3(-lx + f.z(-0.12, 0.08), TRAUFE + 0.02, z + 0.008), Vector3(lx + f.z(-0.08, 0.12), TRAUFE + 0.09 + f.z(0.0, 0.03), z1 - 0.008), ton, ton.lightened(0.1), 0.016)
		z = z1
	for sz: float in [-1.0, 1.0]:  # schlichte Borde wie an einer Reling
		_block(Vector3(-lx, TRAUFE - 0.155, sz * lz - 0.065), Vector3(lx, TRAUFE + 0.17, sz * lz + 0.065), RUMPF.lightened(0.05), RUMPF.lightened(0.12), 0.02)
		_block(Vector3(-lx - 0.05, TRAUFE + 0.16, sz * lz - 0.1), Vector3(lx + 0.05, TRAUFE + 0.23, sz * lz + 0.1), RUMPF.lightened(0.12), RUMPF.lightened(0.2), 0.02)
	if a.x > 0.0:
		_plane(Vector3(-2.3, TRAUFE + 0.1, -1.3), Vector3(0.7, TRAUFE + 0.95, 1.2), SEIL.lerp(LEINEN, 0.35))
		_plane(Vector3(1.2, TRAUFE + 0.1, -0.9), Vector3(2.7, TRAUFE + 0.7, 1.3), LADEN.lerp(LEINEN, 0.4))
	else:
		var hoch := [1.35, 1.1, 1.25, 1.0]
		var ecken := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for k in 4:
			var o := Vector3(ecken[k].x * (lx - 0.25), TRAUFE + 0.05, ecken[k].y * (lz - 0.25))
			f.rohr("matt", [o, o + Vector3(ecken[k].x * 0.1, hoch[k] + 0.12, ecken[k].y * 0.06)], [0.07, 0.055], 7, RUMPF, RUMPF.lightened(0.15))
			f.rohr("matt", [o + Vector3(ecken[k].x * 0.1, hoch[k] + 0.02, ecken[k].y * 0.06), Vector3(ecken[k].x * lx, TRAUFE + 0.1, ecken[k].y * (lz - 0.9))], [0.02, 0.02], 4, SEIL.darkened(0.2), SEIL)
		_tuch(func(u: float, v: float) -> Vector3:  # an vier Ecken gespannt, die Ränder ziehen sich ein
			var h := lerpf(lerpf(hoch[0], hoch[1], u * 0.5 + 0.5), lerpf(hoch[3], hoch[2], u * 0.5 + 0.5), v * 0.5 + 0.5)
			var mitte := (1.0 - u * u) * (1.0 - v * v)
			var saum := 0.13 * ((1.0 - u * u) + (1.0 - v * v)) * (1.0 - mitte)
			return Vector3(u * (lx - 0.15) * (1.0 - 0.13 * (1.0 - v * v) * u * u), TRAUFE + h - 0.42 * mitte - saum, v * (lz - 0.15) * (1.0 - 0.16 * (1.0 - u * u) * v * v)), 24, 14, LEINEN, LEINEN.lerp(ZIEGEL, 0.42), 3)
	f.lage = hin


## Bretterwand in f.lage: die Vorderseite liegt bei z = 0,1. l: halbe Länge, riegel: Höhen der waagerechten Balken
func _holzwand(l: float, y0: float, y1: float, knapp: int, riegel: Array) -> void:
	var n := roundi((y1 - y0) / 0.31)
	for k in n:  # liegende Planken wie am Rumpf, an zufälliger Stelle gestoßen
		var u := lerpf(y0, y1, float(k) / n)
		var o := lerpf(y0, y1, (k + 1.0) / n)
		if k == 0:
			f.platt("matt", PackedVector3Array([Vector3(-l + 0.05, y0, -0.065), Vector3(l - 0.05, y0, -0.065), Vector3(l - 0.05, y1, -0.065), Vector3(-l + 0.05, y1, -0.065)]), Vector3.BACK, SCHWARZ)
		var stoss := f.z(-l * 0.6, l * 0.6)
		for q: Array in [[-l + 0.1, stoss], [stoss, l - 0.1]]:
			var ton := _holzton(DIELE_TIEF.lerp(RUMPF, 0.36))
			if y1 - o < 0.75 and o < y1 - 0.02 and y1 - y0 > 2.5:  # unter der Traufe ein heller Streifen, die Farbe ist abgewetzt
				ton = _holzton(LEINEN.lerp(DIELE, 0.45))
			_wandbrett(q[0], q[1], u, o, 0.04 + f.z(0.0, 0.022), 0.1, ton, false)
	for s: float in [-1.0, 1.0]:
		_block(Vector3(minf(s * l, s * (l - 0.2)), y0, -0.1), Vector3(maxf(s * l, s * (l - 0.2)), y1, 0.098 - 0.004 * knapp), RUMPF, RUMPF.lightened(0.18), 0.025)
	for y: float in riegel:
		_block(Vector3(-l + 0.19, y - 0.1, -0.02), Vector3(l - 0.19, y + 0.1, 0.082), RUMPF.lightened(0.05), RUMPF.lightened(0.2), 0.02)


## Runde Bohlentür mit hölzernem Rahmen
func _rundtor(x: float, breit: float, y0: float, y1: float) -> void:
	var r := breit * 0.5
	_bogentuer([x, breit, y0, y1, r * 0.9, "tor"], y0 + 0.01, 0.105, 4, LADEN.darkened(0.08))
	var fuss := y1 - r * 0.9
	var hin := f.lage
	f.lage = hin * Transform3D(Basis(Vector3.BACK, f.z(0.006, 0.014) * (1.0 if wuerfel(2) else -1.0)), Vector3(x, y0, 0)) * Transform3D(Basis.IDENTITY, Vector3(-x, -y0, 0))
	for s: float in [-1.0, 1.0]:
		_block(Vector3(x + s * (r + 0.05) - 0.09, y0, 0.0), Vector3(x + s * (r + 0.05) + 0.09, fuss + 0.02, 0.15), RUMPF, RUMPF.lightened(0.18), 0.022)
	var n := 7
	for i in n:
		var w := PI * i / n
		var v := PI * (i + 1) / n
		f.balken("matt", Vector3(x + cos(w) * (r + 0.05), fuss + sin(w) * (r * 0.9 + 0.05), 0.072), Vector3(x + cos(v) * (r + 0.05), fuss + sin(v) * (r * 0.9 + 0.05), 0.072), 0.17, 0.17, RUMPF, Vector3.BACK, 0.022)
	f.lage = hin


## Bretterwand des schrägen Hauses mit Rahmen, von beiden Seiten zu sehen. Außen sitzen Fenster mit Läden.
func _hauswand(a: Vector3, b: Vector3) -> void:
	var hin := f.lage
	var m := (a + b) * 0.5
	var l := (b.x - a.x) * 0.5
	var aussen := signf(m.z)
	f.lage = hin * Transform3D(Basis(Vector3.UP, 0.0 if aussen > 0.0 else PI), Vector3(m.x, 0, m.z))
	_glatt("matt", Vector3(-l + 0.06, a.y, -0.004), Vector3(l - 0.06, b.y - 0.02, 0.004), SCHWARZ, SCHWARZ)
	for seite: float in [0.0, PI]:
		f.lage = hin * Transform3D(Basis(Vector3.UP, (0.0 if aussen > 0.0 else PI) + seite), Vector3(m.x, 0, m.z))
		var x0 := -l + 0.05
		while x0 < l - 0.1:
			var x1 := x0 + f.z(0.22, 0.42)
			if x1 > l - 0.25:
				x1 = l - 0.05
			_wandbrett(x0, x1, a.y, b.y, 0.036 + f.z(0.0, 0.01), 0.034, _holzton(DIELE_TIEF.lerp(DIELE, 0.35).lerp(VERWITTERT, 0.3)), true)
			x0 = x1
	f.lage = hin * Transform3D(Basis(Vector3.UP, 0.0 if aussen > 0.0 else PI), Vector3(m.x, 0, m.z))
	for x: float in [-l + 0.09, 0.0, l - 0.09]:
		_block(Vector3(x - 0.09, a.y, -0.075), Vector3(x + 0.09, b.y, 0.08), RUMPF, RUMPF.lightened(0.15), 0.02)
	for y: float in [a.y + 0.1, b.y - 0.12]:
		_block(Vector3(-l + 0.1, y - 0.1, -0.062), Vector3(l - 0.1, y + 0.1, 0.066), RUMPF.lightened(0.05), RUMPF.lightened(0.18), 0.02)
	if aussen > 0.0:
		for x: float in [-1.5, 1.5]:
			_laden([x, 0.9, a.y + 0.95, a.y + 1.85, 0.0, "blind"], 0.08)
		_ranke([Vector3(0.1, a.y, 0.09), Vector3(0.0, a.y + 1.2, 0.09), Vector3(0.2, a.y + 2.2, 0.09), Vector3(1.6, a.y + 2.4, 0.09)], 0.18, EFEU, 9.0)
	f.lage = hin


## Offener Türflügel aus Bohlen
func _tuerblatt(a: Vector3, b: Vector3) -> void:
	_bohlen(a + Vector3(0.0, 0.002, 0.012), b - Vector3(0.0, 0.0, 0.012), 1, 0.28, HOLZ)
	for y: float in [0.25, 1.75]:
		_block(Vector3(a.x + 0.02, a.y + y, a.z), Vector3(b.x - 0.02, a.y + y + 0.13, b.z), HOLZ.darkened(0.25), HOLZ, 0.012)


## Loses Segeltuch über den Balken des Unterstands: hängt durch, fällt vorn und hinten über die Kante
func _hausdach(a: Vector3, b: Vector3) -> void:
	_decke(a, b)
	_bohlen(a + Vector3(0, 0.03, 0), b - Vector3(0, 0.02, 0), 2, 0.34, HOLZ)
	for k in 5:
		var x := lerpf(a.x + 0.1, b.x - 0.1, k / 4.0)
		_block(Vector3(x - 0.06, a.y - 0.05, a.z - 0.16), Vector3(x + 0.06, a.y + 0.035, b.z + 0.16), HOLZ.darkened(0.15), HOLZ, 0.015)
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	_tuch(func(u: float, v: float) -> Vector3:
		var rand_z := maxf(maxf(0.0, absf(v) - 0.84) / 0.16, 0.75 * maxf(0.0, absf(u) - 0.92) / 0.08)
		var y := b.y + 0.05 + 0.05 * sin(u * 9.0 + v * 2.0) * (1.0 - rand_z) + 0.03 * cos(v * 6.0)
		return Vector3(m.x + u * (h.x + 0.2 + 0.05 * sin(v * 5.0)), y - rand_z * (0.42 + 0.12 * sin(u * 7.0 + v)), m.z + signf(v) * minf(absf(v) / 0.84, 1.0) * (h.z + 0.14) + v * 0.05 * rand_z), 30, 16, LEINEN.lerp(SAND, 0.25), DIELE.lerp(LEINEN, 0.3))
	for x: float in [-0.62, 0.05, 0.7]:  # darüber gezurrte Taue
		var p := range(7).map(func(k: int) -> Vector3: return Vector3(m.x + x * h.x + 0.05 * sin(k * 2.0), b.y + (0.13 if k in [1, 2, 3, 4, 5] else -0.3), m.z + lerpf(-1.0, 1.0, clampf((k - 1) / 4.0, 0.0, 1.0)) * (h.z + 0.18)))
		f.rohr("matt", p, p.map(func(_v: Vector3) -> float: return 0.022), 5, SEIL.darkened(0.25), SEIL)


## Stoff als Fläche ort(u, v) mit u, v von -1 bis 1, von beiden Seiten sichtbar. Einzelne Bahnen und Flicken sind anders gefärbt.
func _tuch(ort: Callable, nu: int, nv: int, farbe: Color, streif: Color, bahn := 5) -> void:
	var toene := []
	for i in nu:
		toene.append((streif if (i / bahn) % 2 else farbe).darkened(f.z(0.0, 0.025)))
	var flick := []
	for k in 3:
		flick.append(Rect2i(wuerfel(maxi(nu - 3, 1)), wuerfel(maxi(nv - 2, 1)), 2 + wuerfel(2), 2))
	var norm := func(u: float, v: float) -> Vector3:
		return (ort.call(u, v - 0.02) - ort.call(u, v + 0.02)).cross(ort.call(u + 0.02, v) - ort.call(u - 0.02, v)).normalized()
	for i in nu:
		for k in nv:
			var c: Color = toene[i]
			for r: Rect2i in flick:
				if r.has_point(Vector2i(i, k)):
					c = SEIL.lerp(farbe, 0.45)
			var e := [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]].map(func(q: Array) -> Vector2: return Vector2(2.0 * q[0] / nu - 1.0, 2.0 * q[1] / nv - 1.0))
			var p := e.map(func(q: Vector2) -> Vector3: return ort.call(q.x, q.y))
			var n := e.map(func(q: Vector2) -> Vector3: return norm.call(q.x, q.y))
			for s: float in [1.0, -1.0]:
				var d := func(j: int) -> Vector3: return p[j] + n[j] * 0.012 * s
				var cc := c if s * (n[0] as Vector3).y > 0.0 else c.darkened(0.08)
				f.tri("matt", d.call(0), d.call(1), d.call(2), n[0] * s, n[1] * s, n[2] * s, cc, cc, cc)
				f.tri("matt", d.call(0), d.call(2), d.call(3), n[0] * s, n[2] * s, n[3] * s, cc, cc, cc)


## Ladung unter einer Plane im Kasten a bis b, mit Tauen festgezurrt
func _plane(a: Vector3, b: Vector3, farbe: Color) -> void:
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	var phase := f.z(0, 6)
	var ort := func(u: float, v: float, dick := 0.0) -> Vector3:
		var r := maxf(absf(u), absf(v))
		var g := 1.0 - smoothstep(0.7, 1.0, r)  # 1 oben, 0 am Boden
		var weit := 0.86 + 0.13 * smoothstep(0.7, 1.0, r) + 0.02 * sin(u * 11.0 + v * 7.0 + phase)
		var beule := 0.9 + 0.09 * sin(u * 3.2 + phase) * cos(v * 2.6 + phase)
		var rund := func(x: float) -> float: return signf(x) * minf(absf(x) / 0.8, 1.0)
		return Vector3(m.x + rund.call(u) * h.x * weit, a.y + 0.03 + (b.y - a.y) * beule * g + dick, m.z + rund.call(v) * h.z * weit)
	_tuch(ort, 16, 14, farbe, farbe.darkened(0.07), 4)
	for s: float in [-0.45, 0.4]:
		var laengs := h.x > h.z
		var p := range(13).map(func(k: int) -> Vector3:
			var t := 2.0 * k / 12.0 - 1.0
			return ort.call(s, t, 0.03) if laengs else ort.call(t, s, 0.03))
		f.rohr("matt", p, p.map(func(_v: Vector3) -> float: return 0.025), 5, SEIL.darkened(0.3), SEIL.darkened(0.1))


## Sonnensegel über dem ganzen Heck: helle Bahnen auf einem Balkengerüst, vorn hängt ein Saum
func _heckdach() -> void:
	var weit := func(x: float) -> float: return breite(x) + 0.1
	var xs := [-24.45, -23.2, -21.9, -20.6, -19.2]
	var hoch := [4.62, 5.0, 5.2, 5.0, 4.62]
	_decke(Vector3(-24.4, 4.35, -12.0), Vector3(-19.3, 4.6, 12.0))
	var bahnen := 26
	for i in xs.size() - 1:
		for k in bahnen:
			var c := LEINEN if k % 2 else LEINEN.lerp(ZIEGEL, 0.5)
			var u0 := 2.0 * k / bahnen - 1.0
			var u1 := 2.0 * (k + 1) / bahnen - 1.0
			var q := [[xs[i], hoch[i], u0], [xs[i + 1], hoch[i + 1], u0], [xs[i + 1], hoch[i + 1], u1], [xs[i], hoch[i], u1]].map(func(v: Array) -> Vector3: return Vector3(v[0], v[1], v[2] * weit.call(v[0])))
			var n: Vector3 = Vector3(-(hoch[i + 1] - hoch[i]) / (xs[i + 1] - xs[i]), 1, 0).normalized()
			f.platt("matt", PackedVector3Array(q), n, c)
			f.platt("matt", PackedVector3Array(q.map(func(v: Vector3) -> Vector3: return v - n * 0.03)), -n, c.darkened(0.12))
			if i == xs.size() - 2:  # Saum an der Vorderkante, unten spitz
				var o: Vector3 = q[1]
				var p: Vector3 = q[2]
				for s: float in [-1.0, 1.0]:
					f.platt("matt", PackedVector3Array([o, p, p - Vector3(0, 0.2, 0), (o + p) * 0.5 - Vector3(0, 0.36, 0), o - Vector3(0, 0.2, 0)].map(func(v: Vector3) -> Vector3: return v + Vector3(0.012 * s, 0, 0))), Vector3(s, 0, 0), c)
	for k in 9:
		var z := lerpf(-9.6, 9.6, k / 8.0)
		f.balken("matt", Vector3(-24.3, 4.46, z), Vector3(-19.4, 4.46, z), 0.12, 0.13, DIELE_TIEF, Vector3.UP, 0.02)
	for s: float in [-1.0, 1.0]:  # Stützen auf der Bordwand
		for x: float in [-19.4, -21.8, -24.1]:
			f.balken("matt", Vector3(x, rand(x) - 0.2, s * (breite(x) + 0.12)), Vector3(x, 4.5, s * (breite(x) + 0.06)), 0.15, 0.15, RUMPF, Vector3.RIGHT, 0.025)


# --- Mast und Segel ---

func _mast(a: Vector3, b: Vector3) -> void:
	var m := Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5)
	var hell := DIELE_TIEF.lerp(RUMPF, 0.3)
	f.rohr("matt", [m + Vector3(0, a.y - 0.1, 0), m + Vector3(0, 16, 0), m + Vector3(0, 34, 0), m + Vector3(0, b.y, 0)], [0.6, 0.58, 0.48, 0.3], 14, hell, hell.lightened(0.1))
	for y: float in [2.9, 4.6, 7.4, 11.0, 15.0, 20.0]:  # Tauwicklungen
		for k in 4:
			f.lage = Transform3D(Basis.IDENTITY, m + Vector3(0, y + k * 0.1, 0))
			f.dreh("matt", [Vector2(0.54, 0), Vector2(0.65, 0.02), Vector2(0.65, 0.08), Vector2(0.54, 0.1)], 14, [SEIL.darkened(0.15), SEIL.darkened(0.08)])
	f.lage = Transform3D(Basis.IDENTITY, m + Vector3(0, 46.2, 0))  # Mastkorb
	f.dreh("matt", [Vector2(0.3, -0.3), Vector2(1.15, 0.0), Vector2(1.35, 1.15), Vector2(1.45, 1.15), Vector2(1.45, 1.3), Vector2(1.25, 1.3), Vector2(1.05, 0.12), Vector2(0.0, 0.12)], 12, [RUMPF, DIELE_TIEF, RUMPF, RUMPF, RUMPF, DIELE_TIEF, DIELE])
	f.lage = Transform3D(Basis.IDENTITY, m + Vector3(0, b.y, 0))
	f.dreh("matt", [Vector2(0.26, -0.2), Vector2(0.42, -0.1), Vector2(0.42, 0.06), Vector2(0.16, 0.14), Vector2(0.3, 0.4), Vector2(0.0, 0.85)], 12, [HOLZ])
	f.lage = Transform3D.IDENTITY
	var rah := m + Vector3(0.75, RAH, 0)
	f.rohr("matt", [rah + Vector3(0, 1.1, -22.4), rah + Vector3(0, 0.25, -11.5), rah, rah + Vector3(0, 0.25, 11.5), rah + Vector3(0, 1.1, 22.4)], [0.18, 0.36, 0.46, 0.36, 0.18], 9, hell, hell)
	_segel(rah, SEGEL_BREIT, SEGEL)
	var tau := func(u: Vector3, o: Vector3, r: float) -> void: f.rohr("matt", [u, o], [r, r], 5, SEIL.darkened(0.2), SEIL)
	for s: float in [-1.0, 1.0]:
		tau.call(rah + Vector3(1.35, -SEGEL + 0.02, s * (SEGEL_BREIT - 0.05)), Vector3(-12.0, rand(-12.0), s * (breite(-12.0) + 0.1)), 0.06)  # Schoten
		tau.call(rah + Vector3(0, 1.1, s * 21.4), m + Vector3(0, 48.6, 0), 0.06)
		var oben := m + Vector3(0, 41.0, s * 0.3)
		var fuss := range(4).map(func(k: int) -> Vector3: return Vector3(-6.0 + k * 1.5, rand(-6.0 + k * 1.5) + 0.05, s * (breite(-6.0 + k * 1.5) + 0.1)))
		for v: Vector3 in fuss:
			tau.call(v, oben, 0.05)
		for k in range(1, 40):  # Webleinen
			var t := k / 46.0
			tau.call(fuss[0].lerp(oben, t), fuss[3].lerp(oben, t), 0.025)
		for x: float in [-7.1, 7.1]:
			tau.call(Vector3(x, 5.1, s * 6.2), m + Vector3(0, 42.4, 0), 0.05)
	tau.call(Vector3(39.4, 21.0, 0), m + Vector3(0, 48.8, 0), 0.07)
	tau.call(Vector3(-32.0, achter(-32.0) + 1.0, 0), m + Vector3(0, 48.8, 0), 0.07)
	var w := m + Vector3(0, b.y + 0.6, 0)  # Wimpel weht nach vorn
	for s: float in [-1.0, 1.0]:
		var alt := [w, w - Vector3(0, 1.8, 0)]
		for k in 8:
			var t := (k + 1) / 8.0
			var o := w + Vector3(8.5 * t, -0.5 * t + 0.2 * sin(t * 7.0), 0.5 * sin(t * 6.0))
			var neu := [o, o - Vector3(0, 1.8 * (1.0 - t * 0.85), 0)]
			f.platt("matt", PackedVector3Array([alt[0], alt[1], neu[1], neu[0]]), Vector3(0, 0, s), ZIEGEL.lerp(LEINEN, 0.15))
			alt = neu


## Großes Rahsegel aus hellem Leinen, die Bahnen sind kaum sichtbar verschieden
func _segel(rah: Vector3, breit: float, hoch: float) -> void:
	var nu := 48 if breit > 10.0 else 24
	var nv := 16 if breit > 10.0 else 8
	var g := hoch / 6.2
	var ort := func(u: float, t: float, vor := 0.0) -> Vector3:
		return rah + Vector3(0.1 + vor + g * (bauch(t, u) + 0.05 * sin(u * 26.0) * t), -0.12 - hoch * t + 0.45 * g * t * (1.0 - u * u), u * breit * (1.0 - 0.07 * sin(t * PI)))
	for seite: float in [0.0, -0.09]:
		for i in nu:
			for k in nv:
				var c := LEINEN if (i / 4) % 2 == 0 else LEINEN.lerp(SAND, 0.45)
				if breit > 10.0 and [Vector2i(9, 9), Vector2i(30, 5), Vector2i(37, 11), Vector2i(20, 12)].any(func(v: Vector2i) -> bool: return i >= v.x and i < v.x + 4 and k >= v.y and k < v.y + 2):
					c = SEIL.lerp(LEINEN, 0.5)  # Flicken
				if breit > 10.0 and k in [2, 3]:
					c = ZIEGEL.lerp(LEINEN, 0.22 if (i / 4) % 2 == 0 else 0.12)  # breiter roter Streifen
				if k == 0 or k == nv - 1:
					c = LEINEN.lerp(SEIL, 0.45)
				var u0 := 2.0 * i / nu - 1.0
				var u1 := 2.0 * (i + 1) / nu - 1.0
				var t0 := float(k) / nv
				var t1 := float(k + 1) / nv
				var ecken := [Vector2(u0, t0), Vector2(u1, t0), Vector2(u1, t1), Vector2(u0, t1)]
				var q := ecken.map(func(e: Vector2) -> Vector3: return ort.call(e.x, e.y, seite))
				var n := ecken.map(func(e: Vector2) -> Vector3:  # weiche Wölbung statt sichtbarer Felder
					var nn := ((ort.call(e.x + 0.02, e.y) - ort.call(e.x - 0.02, e.y)) as Vector3).cross(ort.call(e.x, e.y + 0.03) - ort.call(e.x, e.y - 0.03)).normalized()
					return nn if (nn.x > 0.0) == (seite == 0.0) else -nn)
				f.tri("matt", q[0], q[1], q[2], n[0], n[1], n[2], c, c, c)
				f.tri("matt", q[0], q[2], q[3], n[0], n[2], n[3], c, c, c)


# --- Rumpf und Umgebung ---

func _umgebung() -> void:
	f.lage = Transform3D.IDENTITY
	_hauptdeck()
	_treppenwangen()
	_bordwand()
	_heckwand()
	_heckdach()
	f.lage = Transform3D.IDENTITY
	_rumpf()
	_ruder()
	_vorschiff()
	_heckzier()
	_deko()
	_ferne()


func _hauptdeck() -> void:
	var xs := stationen()
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		var b0 := breite(x0) + 0.12
		var b1 := breite(x1) + 0.12
		_grundstreifen(x0, x1, b0, b1, -0.17)
		if absf(x0 + x1) > 38.0:
			_grundstreifen(x0, x1, b0, b1, HECK - 0.17, false)
	_dielen_auf(-19.0, 19.0, -14.25, 14.25, 0.0, 0, func(m: Vector2, l: float) -> bool:
		return not ((absf(m.x) + l < 8.7 and absf(m.y) < 5.15) or (absf(m.y) < 1.85 and absf(m.x) - l > 8.8 and absf(m.x) + l < 15.2)),
		func(z: float) -> float: return minf(19.0, 33.0 * pow(maxf(0.0, 1.0 - (z - 0.06) / 14.2), 0.25)))
	for s: float in [-1.0, 1.0]:  # Heck und Bug: vorn die Stufe, dahinter Dielen bis in die Rundung
		var h := breite(19.1) + 0.02
		_podest(Vector3(minf(s * 19.1, s * 19.9), 0, -h), Vector3(maxf(s * 19.1, s * 19.9), HECK, h), [3 if s > 0.0 else 1], 2)
		_dielen_auf(minf(s * 19.96, s * 24.4), maxf(s * 19.96, s * 24.4), 0.0, 1.0, HECK, 2, Callable(), func(x: float) -> float: return breite(x) + 0.06)


## Seiten der Treppen und der Laufplanken
func _treppenwangen() -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for z: float in [2.36, 5.49]:
				var u := Vector3(sx * 12.0, 0.1, sz * z)
				var o := Vector3(sx * 8.8, MITTE - 0.0, sz * z)
				f.balken("matt", u + Vector3(sx * 0.12, -0.1, 0), o - Vector3(0, 0.08, 0), 0.13, 0.4, RUMPF.lerp(DIELE_TIEF, 0.12), Vector3.UP, 0.03)
				var griff := []
				for k in 4:  # kräftige Pfosten, durch die Wange ins Deck gezapft
					var p := u.lerp(o, [0.03, 0.34, 0.66, 0.985][k])
					var dick := 0.098 if k == 0 else 0.078
					var y := p.y + 0.95
					_knorren(Vector3(p.x, maxf(0.0, p.y - 0.42), p.z), y + 0.13 - maxf(0.0, p.y - 0.42), dick)
					_wicklung(Vector3(p.x, y - 0.03, p.z), dick * 0.98, 5)
					_grob(Vector3(p.x - 0.13, p.y - 0.09, p.z - 0.085), Vector3(p.x + 0.13, p.y + 0.05, p.z + 0.085), RUMPF_TIEF.lerp(RUMPF, 0.6), RUMPF, 0.015, 0.03)
					griff.append(Vector3(p.x, y, p.z))
				_handlauf(griff, Vector3(sx * 0.22, -0.14, 0))
				for k in 3:  # darunter hängt ein Tau von Pfosten zu Pfosten
					var g0: Vector3 = griff[k] - Vector3(0, 0.45, 0)
					var g1: Vector3 = griff[k + 1] - Vector3(0, 0.45, 0)
					f.rohr("matt", [g0, g0.lerp(g1, 0.3) - Vector3(0, 0.05, 0), g0.lerp(g1, 0.7) - Vector3(0, 0.05, 0), g1], [0.026, 0.026, 0.026, 0.026], 6, SEIL.darkened(0.12), SEIL)
			var aussen := PackedVector3Array([Vector3(sx * 11.95, 0, sz * 5.46), Vector3(sx * 8.74, 0, sz * 5.46), Vector3(sx * 8.74, 2.0, sz * 5.46)])
			f.platt("matt", aussen, Vector3(0, 0, sz), DIELE_TIEF.darkened(0.25))
			for k in 8:  # Bretter unter der Treppe
				var x := lerpf(11.7, 8.95, k / 7.0)
				var h := 2.0 * (12.0 - x) / 3.26 - 0.1
				if h > 0.12:
					_block(Vector3(sx * x - 0.19 + f.z(0, 0.02), 0.0, minf(sz * 5.44, sz * (5.47 + f.z(0, 0.02)))), Vector3(sx * x + 0.19 - f.z(0, 0.02), h, maxf(sz * 5.44, sz * (5.47 + f.z(0, 0.02)))), DIELE_TIEF.darkened(f.z(0.06, 0.12)), DIELE_TIEF, 0.012)
			# Laufplanke: Wange zur Mitte hin
			var a := Vector3(sx * 12.85, 0.0, sz * 9.24)
			var b := Vector3(sx * 19.1, HECK, sz * 9.24)
			f.balken("matt", a - Vector3(0, 0.08, 0), b - Vector3(0, 0.14, 0), 0.06, 0.26, RUMPF, Vector3.UP, 0.015)
			f.platt("matt", PackedVector3Array([a, Vector3(b.x, 0, b.z), b]), Vector3(0, 0, -sz), DIELE_TIEF.darkened(0.2))


## Innenseite der Bordwand: stehende Bretter, Spanten, breite Kappe. Folgt derselben Linie wie die Grenze der Karte.
func _bordwand() -> void:
	var xs := stationen()
	for sz: float in [-1.0, 1.0]:
		for i in xs.size() - 1:
			_wandstueck(Vector3(xs[i], 0, sz * breite(xs[i])), Vector3(xs[i + 1], 0, sz * breite(xs[i + 1])), Vector3(0, 0, -sz))
	# Stufe zum Vorschiff: verkleidete Wand mit Geländer darauf
	f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(24.4, 0, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
	_holzwand(10.0, HECK, VORN - 0.02, 0, [HECK + 0.11])
	_block(Vector3(-10.0, VORN - 0.16, -0.15), Vector3(10.0, VORN, 0.11), RUMPF, RUMPF.lightened(0.18), 0.03)
	for x: float in [-6.0, 6.0]:
		_laden([x, 0.8, HECK + 0.42, HECK + 0.98, 0.0, "blind"])
	f.lage = Transform3D.IDENTITY


func _wandstueck(a: Vector3, b: Vector3, innen: Vector3) -> void:
	var d := (b - a).normalized()
	var n := Vector3.UP.cross(d).normalized()
	if n.dot(innen) < 0.0:
		n = -n
	var vor := 1.0 if d.cross(Vector3.UP).dot(n) > 0.0 else -1.0
	f.lage = Transform3D(Basis(d * vor, Vector3.UP, n), a)
	var l := a.distance_to(b)
	var oben := func(x: float) -> float: return rand((a + d * x).x) - 0.12
	for i in 4:
		var x0 := l * i / 4.0
		var x1 := l * (i + 1) / 4.0
		var p := a + d * (x0 + x1) * 0.5
		var fuss := HECK - 0.1 if absf(p.x) > 19.1 else -0.1
		var h: float = minf(oben.call(x0), oben.call(x1))
		var ton := _holzton(DIELE_TIEF.lerp(RUMPF, 0.35).lerp(VERWITTERT, 0.1))
		_wandbrett(minf(vor * x0, vor * x1), maxf(vor * x0, vor * x1), fuss, h + 0.06, -f.z(0.004, 0.02), 0.085, ton, true)
		f.platt("matt", PackedVector3Array([Vector3(vor * x0, fuss, -0.1), Vector3(vor * x1, fuss, -0.1), Vector3(vor * x1, h, -0.1), Vector3(vor * x0, h, -0.1)]), Vector3.BACK, SCHWARZ)
		if i == 0:  # Spant
			_block(Vector3(vor * x0 - 0.09, fuss, -0.1), Vector3(vor * x0 + 0.09, h + 0.02, 0.035), RUMPF, RUMPF.lightened(0.15), 0.02)
	var u := Vector3(0, oben.call(0.0) + 0.06, -0.15)
	var o := Vector3(vor * l, oben.call(l) + 0.06, -0.15)
	f.balken("matt", u - (o - u).normalized() * 0.03, o + (o - u).normalized() * 0.03, 0.46, 0.13, RUMPF.lightened(0.1), Vector3.UP, 0.03)
	f.balken("matt", u + Vector3(0, -0.28, 0.17), o + Vector3(0, -0.28, 0.17), 0.05, 0.2, RUMPF.lightened(0.05), Vector3.UP, 0.012)
	f.lage = Transform3D.IDENTITY


## Hölzerne Rückwand unter dem Sonnensegel mit runden Türen und Fensterläden
func _heckwand() -> void:
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-24.4, 0, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
	_holzwand(10.05, HECK, 4.4, 0, [HECK + 0.12, 4.26])
	for x: float in [-6.8, 0.0, 6.8]:
		_rundtor(x, 1.35, HECK, HECK + 2.1)
	for x: float in [-3.4, 3.4]:
		for v: float in [-0.75, 0.75]:
			_laden([x + v, 0.9, HECK + 1.15, HECK + 2.1, 0.0, "blind"])
			_blumenkasten(x + v, HECK + 1.06, 1)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[9.4, 0.8], [8.5, 0.7], [-9.3, 0.85], [-1.7, 0.7]]:  # Krüge dicht an der Wand
		_krug(Vector3(-24.1, HECK, q[0]), q[1], KRUG.lerp(Color("d98a4e"), f.z(0, 0.6)))


## Außenseite: Plankengänge vom Rand bis unter die Wasserlinie
func _rumpf() -> void:
	var xs := [-33.0, -32.7, -31.8, -30.2, -28.0, -26.2]
	xs.append_array(stationen())
	xs.append_array([26.8, 29.4, 32.0, 34.2, 35.7, 36.34])
	var reihen := 8
	var pkt := func(i: int, k: int, s: float) -> Vector3:
		var x: float = xs[i]
		var v := float(k) / reihen  # 0 oben, 1 unten
		var h := breite(x) + 0.3 * smoothstep(0.0, 1.0, breite(x))
		var schmal := v * v * v * v  # erst tief unten, sonst ragen Deck und Stufen durch die Bordwand
		return Vector3(x * (1.0 - 0.13 * schmal), lerpf(rand(x), SEE - 0.8, v), s * h * (1.0 - 0.24 * schmal) + s * 0.25 * sin(v * PI))
	var toene := [RUMPF.lightened(0.12), ZIEGEL.lerp(RUMPF, 0.3), LEINEN.lerp(DIELE, 0.4), ZIEGEL.lerp(RUMPF, 0.4), RUMPF, RUMPF_TIEF.lightened(0.05), RUMPF_TIEF, RUMPF_TIEF]
	for s: float in [-1.0, 1.0]:
		for i in xs.size() - 1:
			for k in reihen:
				var q := [pkt.call(i, k, s), pkt.call(i + 1, k, s), pkt.call(i + 1, k + 1, s), pkt.call(i, k + 1, s)]
				var nn: Vector3 = ((q[2] - q[0]) as Vector3).cross(q[3] - q[1]).normalized()
				if nn.dot(((q[0] + q[2]) * 0.5) * Vector3(0.2, 0, 1)) < 0.0:
					nn = -nn
				f.platt("matt", PackedVector3Array(q), nn, (toene[k] as Color).darkened(f.z(0.0, 0.05)))
				var ende := maxf(absf(q[0].x), absf(q[1].x)) > 24.5
				if k < 5 and ende:  # hinter den Enden sieht man auch die Innenseite
					f.platt("matt", PackedVector3Array(q.map(func(p: Vector3) -> Vector3: return p - nn * 0.12)), -nn, DIELE_TIEF)
				if k in [1, 2, 3, 5]:
					f.balken("matt", q[0], q[1], 0.16, 0.18, RUMPF_TIEF.lightened(0.1))
			var q0: Vector3 = pkt.call(i, 0, s)
			var q1: Vector3 = pkt.call(i + 1, 0, s)
			if maxf(absf(q0.x), absf(q1.x)) > 24.5:
				f.balken("matt", q0, q1, 0.46, 0.16, RUMPF.lightened(0.1), Vector3.UP, 0.03)
	f.lage = Transform3D.IDENTITY


## Eine lange Reihe kräftiger Ruder auf jeder Seite, die Blätter stehen im Wasser
func _ruder() -> void:
	for s: float in [-1.0, 1.0]:
		for k in 19:
			var x := -21.0 + k * 2.33
			var o := Vector3(x, 0.35, s * (breite(x) + 0.22))
			var u := Vector3(x - 3.4, SEE - 0.35, s * (breite(x) + 11.0)) + Vector3(f.z(-0.2, 0.2), 0, f.z(-0.3, 0.3))
			f.rohr("matt", [o, u], [0.15, 0.12], 7, DIELE, DIELE)
			f.balken("matt", o.lerp(u, 0.76), u, 0.75, 0.1, ZIEGEL.lerp(RUMPF, 0.35), Vector3.UP, 0.03)
			f.balken("matt", o.lerp(u, 0.035) - Vector3(0.32, 0, 0), o.lerp(u, 0.035) + Vector3(0.32, 0, 0), 0.6, 0.12, RUMPF_TIEF.lightened(0.1), Vector3.BACK, 0.03)


## Vor der Bugwand das kurze Vorschiff: Vormast mit kleinem Segel, geschwungener Steven und Rammsporn. Hier kommt niemand hin.
func _vorschiff() -> void:
	_enddeck(24.45, 35.6, VORN)
	var hell := DIELE_TIEF.lerp(RUMPF, 0.3)
	f.rohr("matt", [Vector3(31.0, SEE - 0.8, 0), Vector3(34.0, 0.4, 0), Vector3(36.3, 4.6, 0), Vector3(38.0, 8.6, 0), Vector3(38.2, 11.8, 0), Vector3(36.7, 13.8, 0), Vector3(34.8, 13.6, 0), Vector3(34.2, 12.1, 0), Vector3(35.0, 11.4, 0)], [0.85, 0.8, 0.7, 0.62, 0.54, 0.46, 0.4, 0.34, 0.2], 10, RUMPF, RUMPF.lightened(0.2))
	f.rohr("matt", [Vector3(29.5, SEE + 0.1, 0), Vector3(34.5, SEE + 0.2, 0), Vector3(39.4, SEE + 0.5, 0)], [1.6, 1.1, 0.55], 10, RUMPF_TIEF, RUMPF)
	for k: float in [-0.35, 0.15, 0.65]:  # drei Klingen aus Bronze
		f.balken("matt", Vector3(36.6, SEE + 0.35 + k * 0.7, 0), Vector3(41.2, SEE + 0.4 + k * 0.8, 0), 2.0, 0.3, BRONZE, Vector3.UP, 0.06)
	f.balken("matt", Vector3(36.8, SEE + 0.45, 0), Vector3(40.6, SEE + 0.6, 0), 0.5, 1.9, BRONZE.darkened(0.1), Vector3.UP, 0.06)
	f.rohr("matt", [Vector3(27.6, VORN - 0.1, 0), Vector3(39.9, 21.8, 0)], [0.42, 0.24], 10, hell, hell.lightened(0.1))  # Vormast
	var rah := Vector3(39.3, 20.2, 0)
	f.rohr("matt", [rah - Vector3(0, 0, 8.4), rah, rah + Vector3(0, 0, 8.4)], [0.13, 0.22, 0.13], 7, hell, hell)
	_segel(rah, 7.6, 8.0)
	for s: float in [-1.0, 1.0]:
		f.rohr("matt", [rah + Vector3(0.45, -7.98, s * 7.55), Vector3(31.0, rand(31.0), s * (breite(31.0) + 0.1))], [0.04, 0.04], 4, SEIL.darkened(0.2), SEIL)
	for q: Array in [[Vector3(25.0, VORN, 4.4), Vector3(26.8, VORN + 1.5, 6.2)], [Vector3(25.1, VORN, -5.9), Vector3(26.5, VORN + 1.1, -4.5)]]:
		_holzkiste(q[0], q[1])
	for q: Array in [[Vector3(26.0, VORN, 2.2), 1.0], [Vector3(26.2, VORN, -2.4), 1.1]]:
		f.lage = Transform3D(Basis.IDENTITY, q[0])
		for k in 5:  # aufgeschossenes Tau
			var r: float = q[1] * (0.75 - 0.03 * k)
			f.dreh("matt", [Vector2(r - 0.13, 0.13 * k), Vector2(r, 0.13 * k + 0.02), Vector2(r, 0.13 * k + 0.11), Vector2(r - 0.13, 0.13 * k + 0.13)], 16, [SEIL.darkened(0.12), SEIL.darkened(0.06), SEIL])
	f.lage = Transform3D.IDENTITY


## Dielen quer über das spitze Ende von x0 nach x1
func _enddeck(x0: float, x1: float, y: float) -> void:
	var halb := func(x: float) -> float:
		return maxf(0.0, breite(x / (1.0 - 0.13 * pow((rand(x) - y) / (rand(x) - SEE + 0.8), 2.0))) + 0.12)
	var n := roundi((x1 - x0) / 0.42)
	for k in n:
		var a := lerpf(x0, x1, float(k) / n)
		var b := lerpf(x0, x1, float(k + 1) / n)
		var ha: float = halb.call(a)
		var hb: float = halb.call(b)
		var c := _holzton(DECK)
		_tiefgrund(PackedVector2Array([Vector2(a, -ha), Vector2(b, -hb), Vector2(b, hb), Vector2(a, ha)]) if minf(ha, hb) > 0.05 else PackedVector2Array(), y - 0.17)
		var kappe := func(z: float, x: float) -> float:
			var h: float = halb.call(x)
			return clampf(z, -h, h)
		var weit := maxf(ha, hb)
		var stoss := f.z(-0.5, 0.5) * weit
		for q: Array in [[-weit, stoss], [stoss, weit]]:
			_brett(Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.RIGHT), Vector3(0, y - f.z(0.008, 0.014), 0)), q[0], q[1], [a, a, b, b], c, DICK, 1.0, kappe)


## Hinter dem Heck: hoch geschwungener Achtersteven und zwei Steuerruder
## Geschmiedetes Eisengitter über einem Schacht, bündig im Deck
func _gitter(hoehe: float, m: Vector2, g: Vector2) -> void:
	var tief := 0.95
	f.lage = Transform3D(Basis.IDENTITY, Vector3(m.x, hoehe, m.y))
	for s: float in [-1.0, 1.0]:  # Schacht aus Holz, unten im Dunkeln
		for q: Array in [[Vector3(-g.x, 0, s * g.y), Vector3(g.x, 0, s * g.y), Vector3(0, 0, -s)], [Vector3(s * g.x, 0, -g.y), Vector3(s * g.x, 0, g.y), Vector3(-s, 0, 0)]]:
			for k in 3:
				var o0 := RUMPF.lerp(SCHWARZ, 0.3 + 0.22 * k)
				var o1 := RUMPF.lerp(SCHWARZ, 0.45 + 0.22 * k)
				var y0 := -0.03 - tief / 3.0 * k
				var y1 := -0.03 - tief / 3.0 * (k + 1)
				var p: Array = [q[0] + Vector3(0, y0, 0), q[1] + Vector3(0, y0, 0), q[1] + Vector3(0, y1, 0), q[0] + Vector3(0, y1, 0)]
				f.tri("matt", p[0], p[1], p[2], q[2], q[2], q[2], o0, o0, o1)
				f.tri("matt", p[0], p[2], p[3], q[2], q[2], q[2], o0, o1, o1)
	f.platt("matt", PackedVector3Array([Vector3(-g.x, -tief, -g.y), Vector3(g.x, -tief, -g.y), Vector3(g.x, -tief, g.y), Vector3(-g.x, -tief, g.y)]), Vector3.UP, SCHWARZ.lerp(RUMPF, 0.18))
	var eisen := func() -> Color: return SCHMIEDE.lerp(ROST, f.z(0.0, 0.3) if f.wuerfel.randf() < 0.7 else f.z(0.4, 0.75))
	for lang in 2:  # flache Stäbe, die oberen liegen auf den unteren
		var weit := g.x if lang == 0 else g.y
		var halb := g.y if lang == 0 else g.x
		var n := roundi(weit * 2.0 / 0.19)
		for k in range(1, n):
			var x := lerpf(-weit, weit, float(k) / n) + f.z(-0.012, 0.012)
			var c: Color = eisen.call()
			var u := Vector3(x + f.z(-0.012, 0.012), -0.012 - 0.026 * lang, -halb - 0.03)
			var o := Vector3(x + f.z(-0.012, 0.012), -0.012 - 0.026 * lang, halb + 0.03)
			if lang == 1:
				u = Vector3(u.z, u.y, u.x)
				o = Vector3(o.z, o.y, o.x)
			f.balken("matt", u, o, 0.046, 0.034, c, Vector3.UP, 0.007)
	for s: float in [-1.0, 1.0]:  # Rahmen mit Nieten
		f.balken("matt", Vector3(-g.x - 0.13, -0.006, s * (g.y + 0.055)), Vector3(g.x + 0.13, -0.006, s * (g.y + 0.055)), 0.15, 0.05, eisen.call(), Vector3.UP, 0.012)
		f.balken("matt", Vector3(s * (g.x + 0.055), -0.009, -g.y - 0.02), Vector3(s * (g.x + 0.055), -0.009, g.y + 0.02), 0.15, 0.05, eisen.call(), Vector3.UP, 0.012)
	var hin := f.lage
	for s: float in [-1.0, 1.0]:
		for lang in 2:
			var weit := g.x if lang == 0 else g.y
			var n := maxi(2, roundi(weit * 2.0 / 0.38))
			for k in n + 1:
				var x := lerpf(-weit, weit, float(k) / n)
				f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(x, 0.017, s * (g.y + 0.06)) if lang == 0 else Vector3(s * (g.x + 0.06), 0.014, x))
				f.dreh("matt", [Vector2(0.026, 0.0), Vector2(0.02, 0.011), Vector2(0.0, 0.015)], 6, [SCHMIEDE.lightened(0.12).lerp(ROST, f.z(0.0, 0.5))])
	f.lage = Transform3D.IDENTITY


## Belegnägel innen an der Bordwand, wo die Wanten enden, darüber hängen aufgeschossene Taue
func _belegnaegel() -> void:
	for s: float in [-1.0, 1.0]:
		for x: float in [-12.6, -12.0, -11.4, -6.4, -5.4, -4.4, -3.4, -2.4, -1.4, 6.5, 7.1, 7.7]:
			var o := Vector3(x, rand(x) - 0.02, s * (breite(x) - 0.1))
			f.rohr("matt", [o - Vector3(0, 0.5, 0), o - Vector3(0, 0.2, 0), o + Vector3(0, 0.05, 0)], [0.022, 0.035, 0.03], 6, DIELE_TIEF, DIELE)
			if wuerfel(3) == 0:
				continue
			for k in 3:
				var g := f.z(0.8, 1.1)
				var ring := range(13).map(func(i: int) -> Vector3:
					var w := TAU * i / 12.0
					return o + Vector3(sin(w) * 0.13 * g, -0.52 - cos(w) * -0.24 * g - 0.03 * k, -s * (0.03 + 0.03 * k)))
				f.rohr("matt", ring, range(13).map(func(_i: int) -> float: return 0.022), 5, SEIL.darkened(0.15), SEIL)


## Hohes Achterdeck hinter dem Sonnensegel: nur Kulisse. Eine Kajüte mit Läden, darauf Geländer und Hecklaternen.
func _achterdeck() -> void:
	var xs := [-24.9, -26.2, -27.6, -29.0, -30.3, -31.4, -32.1]
	var halb := func(x: float) -> float: return breite(x) + 0.18
	for s: float in [-1.0, 1.0]:
		for i in xs.size() - 1:
			var a := Vector3(xs[i], 0, s * halb.call(xs[i]))
			var b := Vector3(xs[i + 1], 0, s * halb.call(xs[i + 1]))
			_achterwand(a, b, rand(xs[i]) - 0.3, rand(xs[i + 1]) - 0.3, i in [1, 3])
	var h0: float = halb.call(xs[0])
	var h1: float = halb.call(xs[-1])
	_achterwand(Vector3(xs[-1], 0, -h1), Vector3(xs[-1], 0, h1), 4.0, 4.0, false)
	# Vorderwand über dem Sonnensegel
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(xs[0], 0, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
	_holzwand(h0, 4.2, ACHTER - 0.1, 0, [4.5, ACHTER - 0.24])
	for x: float in [-7.2, -4.8, -2.4, 0.0, 2.4, 4.8, 7.2]:
		_laden([x, 0.95, 5.55, 6.75, 0.0, "blind"])
	f.lage = Transform3D.IDENTITY
	for i in xs.size() - 1:  # Boden
		var u: float = halb.call(xs[i])
		var v: float = halb.call(xs[i + 1])
		for y: Array in [[0.0, Vector3.UP, DIELE_TIEF], [-0.12, Vector3.DOWN, RUMPF_TIEF]]:
			f.platt("matt", PackedVector3Array([Vector3(xs[i], achter(xs[i]) + y[0], -u), Vector3(xs[i + 1], achter(xs[i + 1]) + y[0], -v), Vector3(xs[i + 1], achter(xs[i + 1]) + y[0], v), Vector3(xs[i], achter(xs[i]) + y[0], u)]), y[1], y[2])
	# Geländer mit gedrechselten Stäben ringsum
	var rund := []
	for x: float in xs:
		rund.append(Vector3(x, achter(x), halb.call(x) - 0.05))
	for i in xs.size():
		var x: float = xs[xs.size() - 1 - i]
		rund.append(Vector3(x, achter(x), 0.05 - halb.call(x)))
	rund.append(rund[0])
	for i in rund.size() - 1:
		var a: Vector3 = rund[i]
		var b: Vector3 = rund[i + 1]
		var d := (b - a).normalized()
		f.lage = Transform3D.IDENTITY
		f.balken("matt", a - d * 0.05 + Vector3(0, 0.04, 0), b + d * 0.05 + Vector3(0, 0.04, 0), 0.26, 0.16, RUMPF, Vector3.UP, 0.02)
		f.balken("matt", a - d * 0.05 + Vector3(0, 1.0, 0), b + d * 0.05 + Vector3(0, 1.0, 0), 0.22, 0.12, RUMPF.lightened(0.12), Vector3.UP, 0.025)
		var n := maxi(1, roundi(a.distance_to(b) / 0.42))
		for k in n:
			var o := a.lerp(b, float(k) / n)
			f.lage = Transform3D(Basis.IDENTITY, o)
			if k == 0 or (n > 20 and k % 11 == 0):
				_block(Vector3(-0.11, 0.0, -0.11), Vector3(0.11, 1.2, 0.11), RUMPF, RUMPF.lightened(0.18), 0.03)
			else:
				f.dreh("matt", [Vector2(0.05, 0.1), Vector2(0.075, 0.3), Vector2(0.035, 0.52), Vector2(0.06, 0.72), Vector2(0.04, 0.95)], 7, [DIELE_TIEF, DIELE_TIEF, DIELE, DIELE_TIEF])
	for q: Vector3 in [Vector3(-32.0, achter(-32.0) + 1.1, h1 - 0.1), Vector3(-32.0, achter(-32.0) + 1.1, 0.1 - h1), Vector3(-25.0, ACHTER + 1.1, h0 - 0.1), Vector3(-25.0, ACHTER + 1.1, 0.1 - h0)]:  # Hecklaternen
		f.lage = Transform3D(Basis.IDENTITY, q)
		f.rohr("matt", [Vector3.ZERO, Vector3(0, 0.75, 0)], [0.05, 0.04], 6, RUMPF_TIEF, RUMPF)
		f.dreh("matt", [Vector2(0.0, 0.72), Vector2(0.2, 0.78), Vector2(0.22, 0.84), Vector2(0.17, 0.86)], 8, [BRONZE.darkened(0.25)])
		f.dreh("matt", [Vector2(0.17, 0.86), Vector2(0.21, 1.3)], 8, [Color("ffe2a0")])
		f.dreh("matt", [Vector2(0.21, 1.3), Vector2(0.28, 1.32), Vector2(0.12, 1.52), Vector2(0.05, 1.56), Vector2(0.0, 1.68)], 8, [BRONZE.darkened(0.25)])
		for k in 4:
			var w := Vector3(cos(PI * 0.5 * k), 0, sin(PI * 0.5 * k))
			f.rohr("matt", [w * 0.19 + Vector3(0, 0.84, 0), w * 0.23 + Vector3(0, 1.32, 0)], [0.018, 0.018], 4, RUMPF_TIEF, RUMPF_TIEF)
	f.lage = Transform3D.IDENTITY
	_holzkiste(Vector3(-27.2, ACHTER, -4.6), Vector3(-25.8, ACHTER + 1.3, -3.0))
	f.lage = Transform3D.IDENTITY


## Ein Stück der hohen Wand am Achterdeck: liegende Planken, unten der Linie der Bordwand nach
func _achterwand(a: Vector3, b: Vector3, ua: float, ub: float, laden: bool) -> void:
	var aussen := (b - a).cross(Vector3.UP).normalized()
	if aussen.dot((a + b) * 0.5 - Vector3(-27.0, 0, 0)) < 0.0:
		aussen = -aussen
	var n := 9
	for k in n:
		var q := PackedVector3Array()
		for e: Array in [[a, ua, 0], [b, ub, 0], [b, ub, 1], [a, ua, 1]]:
			q.append((e[0] as Vector3) + Vector3(0, lerpf(e[1], achter(e[0].x), float(k + e[2]) / n), 0))
		var ton := _holzton(DIELE_TIEF.lerp(RUMPF, 0.5)) if k < 7 else _holzton(LEINEN.lerp(DIELE, 0.45))
		f.platt("matt", q, aussen, ton)
		f.balken("matt", q[0] + aussen * 0.005, q[1] + aussen * 0.005, 0.03, 0.03, RUMPF_TIEF)
	f.balken("matt", a + Vector3(0, achter(a.x) - 0.1, 0), b + Vector3(0, achter(b.x) - 0.1, 0), 0.24, 0.22, RUMPF.lightened(0.05), Vector3.UP, 0.02)
	f.balken("matt", a + Vector3(0, ua, 0), a + Vector3(0, achter(a.x), 0), 0.2, 0.16, RUMPF, aussen, 0.02)
	if laden:
		f.lage = Transform3D(Basis(Vector3.UP.cross(aussen), Vector3.UP, aussen), (a + b) * 0.5 - aussen * 0.02)
		_laden([0.0, 0.8, 5.3, 6.4, 0.0, "blind"])
		f.lage = Transform3D.IDENTITY


func _heckzier() -> void:
	_achterdeck()
	_belegnaegel()
	for q: Array in _luken:
		_gitter(q[0], q[1], q[2])
	_enddeck(-32.4, -24.5, VORN)
	f.platt("matt", PackedVector3Array([Vector3(-24.62, VORN - 0.1, -9.9), Vector3(-24.62, VORN - 0.1, 9.9), Vector3(-24.62, 4.45, 9.9), Vector3(-24.62, 4.45, -9.9)]), Vector3.LEFT, RUMPF)
	for k in 5:  # fünf Bohlen laufen vom Steven hoch und fächern sich über dem Heck auf
		var v := k - 2.0
		var bogen := [Vector3(-28.4, SEE - 0.4, 0), Vector3(-31.8, 1.8, v * 0.18), Vector3(-34.0, 6.8, v * 0.25), Vector3(-34.9, 12.6, v * 0.28), Vector3(-34.1 + 0.05 * k, 17.6 - 0.05 * k, v * 0.26), Vector3(-31.8 + 0.1 * k, 20.6 - 0.2 * k, v * 0.24), Vector3(-29.4 + 0.1 * k, 21.2 - 0.35 * k, v * 0.22), Vector3(-27.8 + 0.1 * k, 22.8 - 0.6 * k, v * 0.2)]
		f.rohr("matt", bogen, [0.64, 0.58, 0.52, 0.48, 0.45, 0.4, 0.34, 0.12], 8, RUMPF, DIELE_TIEF)
	for s: float in [-1.0, 1.0]:
		var o := Vector3(-26.6, 4.9, s * (breite(26.6) + 0.5))
		var u := Vector3(-30.4, SEE - 1.0, s * (breite(26.6) + 3.0))
		f.rohr("matt", [o, u], [0.22, 0.26], 8, DIELE_TIEF, DIELE_TIEF)
		f.balken("matt", o.lerp(u, 0.5), u, 2.0, 0.2, ZIEGEL.lerp(RUMPF, 0.35), Vector3(0, 0, s), 0.05)


## Alles hängt an Wänden, über den Köpfen oder liegt außerhalb. Nichts ist im Weg.
func _deko() -> void:
	for sz: float in [-1.0, 1.0]:  # über der Kappe der Bordwand
		for q: Array in [[-15.4, 2.6, 0], [2.6, 2.4, 0], [14.6, 3.0, 0], [21.4, 2.4, 1]]:
			f.lage = _an_bord(q[0], sz, rand(q[0]) + 0.04)
			var l: float = q[1]
			_ranke([Vector3(-l * 0.5, 0, -0.03), Vector3(0, -0.12, 0.02), Vector3(l * 0.5, 0, -0.03)], 0.15, _bluehen(q[0], q[2]), 7.0, false)
	f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(24.42, VORN, 0))
	for q: Array in [[8.0, 3.0, 0], [-1.0, 2.6, 1], [-8.0, 2.6, 0]]:  # an der Stufe zum Vorschiff
		var l: float = q[1]
		_ranke([Vector3(q[0] - l * 0.5, 0, 0), Vector3(q[0] - l * 0.1, -0.3, 0.02), Vector3(q[0] + l * 0.5, 0, 0)], 0.17, _bluehen(1.0, q[2]), 8.0, false)
	for q: Array in [[4.6, -1.0], [-0.2, 1.0]]:
		f.lage = _an_bord(q[0], q[1], 1.15)
		_netz(2.0, 0.9)
	for q: Array in [[0.2, -1.0], [-5.6, 1.0], [12.0, 1.0]]:
		f.lage = _an_bord(q[0], q[1], 0.75)
		_tauring(0.3)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[-12.0, 5.52, 0.0, 0.6], [12.6, 5.55, 0.0, 2.4], [0.4, RAH + 0.45, -7.0, 1.2]]:
		_moewe(Vector3(q[0], q[1], q[2]), q[3])


## Lage innen an der Bordwand, z zeigt zum Deck
func _an_bord(x: float, sz: float, y: float) -> Transform3D:
	var d := Vector3(0.2, 0, sz * (breite(x + 0.1) - breite(x - 0.1))).normalized()
	var n := Vector3(-d.z, 0, d.x)
	if n.z * sz > 0.0:
		n = -n
	return Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), Vector3(x, y, sz * (breite(x) - 0.03)))


# --- Die Bucht ---

## 1 am Strand, 0 vor den Felsen
static func strand(a: float) -> float:
	return smoothstep(0.7, 0.5, absf(a + 1.5))


## Die Küste im Winkel a vom Wasser ins Land: [Abstand vom Ufer, Höhe über dem Meer]. Hinter dem Strand steigt ein Hang an.
static func schnitt(a: float) -> Array:
	var h := klippe(a)
	var fels := [[-3.0, -3.0], [4.0, -1.5], [8.0, 0.1 * h], [10.0, 0.45 * h], [12.0, 0.8 * h], [15.0, h], [18.0, h + 0.8], [22.0, h + 1.8], [28.0, h + 3.2], [35.0, h + 5.5], [44.0, h + 9.0], [56.0, h + 13.0], [70.0, h + 18.0], [95.0, h + 23.0], [130.0, h + 21.0]]
	var sand := [[-12.0, -3.0], [-4.0, -0.7], [0.0, 0.1], [4.0, 0.7], [10.0, 1.5], [15.0, 2.4], [20.0, 4.2], [27.0, 6.9], [34.0, 9.4], [42.0, 11.6], [50.0, 14.6], [58.0, 18.0], [67.0, 21.5], [95.0, 32.0], [130.0, 38.0]]
	var t := strand(a)
	var ende := smoothstep(0.0, 0.5, minf(a - LAND_VON, LAND_BIS - a))  # die Landzungen laufen flach ins Meer aus
	var r := []
	for j in fels.size():
		var d: float = sand[j][0]
		var welle := 1.1 * sin(a * 11.0 + d * 0.13) * smoothstep(14.0, 30.0, d)
		r.append([lerpf(fels[j][0], d, t), lerpf(lerpf(-3.4, fels[j][1], ende), sand[j][1] + welle, t)])
	return r


static func klippe(a: float) -> float:
	return 14.0 + 4.0 * sin(2.3 * a + 1.0) + 2.5 * sin(5.0 * a) + 1.5 * sin(13.0 * a)


## Ort in Richtung a, d Meter hinter der Uferlinie, auf der Höhe y über dem Meer
static func _ufer(a: float, d: float, y: float) -> Vector3:
	var w := 3.0 * sin(3.0 * a + 0.6) + 2.0 * sin(7.0 * a) + 1.6 * sin(17.0 * a) * (1.0 - strand(a))
	return Vector3(cos(a) * (76.0 + w + d), SEE + y, sin(a) * (56.0 + w + d))


## Meter am Ufer entlang je Winkel
func _strecke(a: float, d: float) -> float:
	return _ufer(a, d, 0.0).distance_to(_ufer(a + 0.02, d, 0.0)) / 0.02


func _am_hang(a: float, d: float) -> Vector3:
	var q := schnitt(a)
	for j in range(1, q.size() - 1):
		if d <= q[j + 1][0]:
			return _ufer(a, d, lerpf(q[j][1], q[j + 1][1], clampf(inverse_lerp(q[j][0], q[j + 1][0], d), 0.0, 1.0)))
	return _ufer(a, d, q[-1][1])


## Lage an der Küste: z zeigt zur Bucht, x am Ufer entlang
func _landlage(a: float, d: float, dreh := 0.0) -> Transform3D:
	var o := _am_hang(a, d)
	var am := _ufer(a + 0.02, d, 0.0) - _ufer(a - 0.02, d, 0.0)
	am.y = 0.0
	am = am.normalized()
	var n := Vector3(-am.z, 0, am.x)
	if n.dot(-o) < 0.0:
		n = -n
	return Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n) * Basis(Vector3.UP, dreh), o)


## Ort im Dorf: u Meter am Ufer entlang von der Mitte des Strands, v Meter landeinwärts
func _im_dorf(u: float, v: float, dreh := 0.0) -> Transform3D:
	return _landlage(-1.5 + u / (78.0 + v), v, dreh)


func _ferne() -> void:
	_felsen()
	_dorf()
	_strandgut()
	for k in 56:  # Zypressen oben auf den Felsen und am Hang
		var a := f.z(LAND_VON + 0.4, LAND_BIS - 0.35)
		_zypresse(_am_hang(a, f.z(74.0, 95.0) if strand(a) > 0.1 else f.z(19.0, 55.0)) - Vector3(0, 0.3, 0), f.z(7.0, 12.0))
	for k in 40:  # Haine aus Pinien und Oliven, dazwischen Buschwerk und Felsbrocken
		var a := f.z(LAND_VON + 0.35, LAND_BIS - 0.3)
		var d := f.z(74.0, 104.0) if strand(a) > 0.1 else f.z(20.0, 85.0)
		for i in 4:
			_baum_fern(_am_hang(a + f.z(-0.05, 0.05), d + f.z(-4.0, 4.0)), f.z(0.8, 1.6))
		for i in 1:
			_polster(_am_hang(a + f.z(-0.07, 0.07), d + f.z(-7.0, 7.0)), f.z(0.9, 1.7))
	for k in 22:  # Felsen, die aus der Wiese schauen
		var a := f.z(LAND_VON + 0.4, LAND_BIS - 0.35)
		var hier := _landlage(a, f.z(76.0, 105.0) if strand(a) > 0.1 else f.z(24.0, 90.0), f.z(-0.8, 0.8))
		var g := f.z(1.5, 4.0)
		_felsmasse(hier, g * 1.4, g, g * f.z(0.4, 0.9), -1.5)
	_tempel(_landlage(-0.5, 24.0) * Transform3D(Basis.IDENTITY, Vector3(0, -1.2, 0)), 1.0, 0.0)
	for q: Array in [[34, 74, 2.7, 16.0], [-66, 46, 0.5, 14.0]]:
		_schiff(fern, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], SEE, q[1])), q[3], HOLZ, OCKER, 1.0)
	_leuchtturm(Vector3(92, SEE, 60))
	fern.lage = Transform3D.IDENTITY


# --- Fels ---

## Ein Stück Kalkfels aus wenigen mächtigen Bänken. Jede Bank ist rundum an eigenen, schrägen Flächen gebrochen, hängt
## mal über und tritt mal zurück. Alle Bänke fallen in dieselbe Richtung ein, so wachsen Nachbarn zu einem Hang zusammen.
func _felsmasse(hier: Transform3D, rx: float, rz: float, h: float, unten := -3.0, gruen := true) -> void:
	fern.lage = hier * Transform3D(Basis(Vector3.BACK, 0.15 + f.z(-0.07, 0.07)) * Basis(Vector3.RIGHT, f.z(-0.09, 0.03)), Vector3.ZERO)
	var ton: Color = KALKTON[wuerfel(5)].lerp(KALKTON[0], 0.5)
	var y := unten
	var mitte := Vector2.ZERO
	var g := 1.0
	var drall := f.z(0, TAU)
	var erste := true
	while y < h - 0.2:
		var duenn := not erste and rx > 3.8 and f.wuerfel.randf() < 0.3  # weiche Schicht, ausgewaschen
		var dick := f.z(0.5, 1.0) if duenn else f.z(0.5, 1.15) * minf(maxf(rx, 2.0) * 1.7, 9.0)
		if h - y - dick < 1.4:
			dick = h - y
			duenn = false
		var o := y + dick
		var weit := g * (f.z(0.8, 0.9) if duenn else f.z(0.92, 1.06))
		var hx := rx * weit
		var hz := rz * weit
		var fl := Form._quader(Vector3(mitte.x - hx * 1.3, y - 0.5, mitte.y - hz * 1.3), Vector3(mitte.x + hx * 1.3, o + 0.6, mitte.y + hz * 1.3))
		var seiten := 7 + wuerfel(4)
		drall += f.z(-0.25, 0.25)
		for i in seiten:  # Bruchflächen ringsum, jede mit eigener Neigung
			var w := drall + TAU * (i + f.z(-0.36, 0.36)) / seiten
			var nn := Vector3(cos(w), f.z(-0.16, 0.3), sin(w)).normalized()
			var r := f.z(0.8, 1.05) / maxf(Vector2(cos(w) / hx, sin(w) / hz).length(), 0.001)
			fl = Form._schnitt(fl, nn, nn.dot(Vector3(mitte.x + cos(w) * r, y + dick * f.z(0.3, 0.7), mitte.y + sin(w) * r)))
		var kippe := Vector3(f.z(-0.14, 0.14), 1.0, f.z(-0.02, 0.2)).normalized()  # die Oberseite fällt zum Wasser hin ab
		fl = Form._schnitt(fl, kippe, kippe.dot(Vector3(mitte.x, o, mitte.y)))
		for i in (1 if duenn else 4):  # abgebrochene Kanten, große und kleine
			var w := f.z(0, TAU)
			var nn := Vector3(cos(w), f.z(0.35, 1.3), sin(w)).normalized()
			var r := 1.0 / Vector2(cos(w) / hx, sin(w) / hz).length()
			fl = Form._schnitt(fl, nn, nn.dot(Vector3(mitte.x + cos(w) * r * 0.92, o, mitte.y + sin(w) * r * 0.92)) - f.z(0.0, 0.32) * minf(dick, minf(rx, rz)))
		var c := ton.lerp(KALKTON[wuerfel(5)], 0.35).lerp(STEIN, f.z(0.0, 0.2))
		if duenn:
			c = c.darkened(0.14).lerp(OCKER, 0.12)
		c = c.darkened(0.3 * smoothstep(1.4, -0.6, y + dick * 0.35))  # unten dunkel vom Wasser
		var decke := c.lightened(0.2)
		if o >= h - 0.01 and gruen:
			decke = GRAS.lerp(SAND, f.z(0.0, 0.4))
		_gespalten(fl, minf(hx, hz), Vector3(mitte.x, (y + o) * 0.5, mitte.y), hx, c, decke)
		if h > 5.0 and o < h - 0.5 and f.wuerfel.randf() < 0.5:  # Bewuchs auf Absätzen und in Spalten
			var w := f.z(0.15, 0.85) * PI
			var lage := fern.lage
			_polster(lage * Vector3(mitte.x + cos(w) * hx * 0.88, o - 0.1, mitte.y + sin(w) * hz * 0.88), f.z(0.5, 1.3))
			fern.lage = lage
		y = o - 0.15
		erste = false
		g *= f.z(0.8, 1.0)  # nach oben schmaler, mal kaum, mal mit breitem Absatz
		mitte += Vector2(f.z(-0.12, 0.12) * rx, f.z(-0.2, 0.04) * rz)
		if o >= h - 0.01:
			break
	if h > 5.0 and gruen:
		var lage := fern.lage
		for i in 2:
			_polster(lage * Vector3(mitte.x + f.z(-0.6, 0.6) * rx * g, h - 0.1, mitte.y + f.z(0.0, 0.6) * rz * g), f.z(0.9, 1.9))
	fern.lage = Transform3D.IDENTITY


## Große Bänke sind von Rissen durchzogen: der Block zerfällt in Stücke, jedes ein wenig verrückt
func _gespalten(fl: Array, klein: float, m: Vector3, halb: float, c: Color, decke: Color, tiefe := 0) -> void:
	if halb < 2.4 or tiefe > 2:
		fern.koerper("matt", fl, clampf(klein * 0.05, 0.04, 0.14), c.lerp(KALKTON[wuerfel(5)], 0.15), decke, 0.06)
		return
	var n := (Vector3(1.0, f.z(-0.35, 0.35), f.z(-0.5, 0.5)) if tiefe % 2 == 0 or f.wuerfel.randf() < 0.6 else Vector3(f.z(-0.4, 0.4), 1.0, f.z(-0.3, 0.3))).normalized()
	var o := m + Vector3(f.z(-0.35, 0.35) * halb, f.z(-0.5, 0.5), 0)
	for s: float in [-1.0, 1.0]:
		var teil: Array = Form._schnitt(fl, n * s, (n * s).dot(o) - f.z(0.02, 0.09))
		if teil.size() < 4:
			continue
		var ruck := Vector3(0, f.z(-0.25, 0.1), f.z(-0.5, 0.35)) * minf(halb * 0.25, 1.0)
		teil = teil.map(func(q: PackedVector3Array) -> PackedVector3Array: return Transform3D(Basis.IDENTITY, ruck) * q)
		_gespalten(teil, klein, m + n * s * halb * 0.5, halb * 0.55, c, decke, tiefe + 1)


func _felsen() -> void:
	var a := LAND_VON + 0.06
	var alt := 0
	while a < LAND_BIS - 0.05:
		# kleine und große Stücke wechseln sich ab, nie zwei gleich breite nebeneinander
		var art := (alt + 1 + wuerfel(3)) % 4
		alt = art
		var rx: float = [f.z(1.3, 2.2), f.z(4.0, 5.6), f.z(6.5, 9.5), f.z(2.6, 3.6)][art]
		var schritt := rx * 1.25 / _strecke(a, 4.0)
		var m := a + schritt * 0.5
		var t := strand(m)
		if t < 0.75:
			var ende := smoothstep(0.0, 0.5, minf(m - LAND_VON, LAND_BIS - m))
			var h := maxf(klippe(m) * ende * (1.0 - 0.75 * t), 1.6)
			var tief := lerpf(5.0, 11.0, t)
			var hier := _landlage(m, tief + f.z(-2.5, 2.5) - (1.5 if art == 2 else 0.0), f.z(-0.3, 0.3))
			hier.origin.y = SEE
			_felsmasse(hier, rx, rx * f.z(0.8, 1.2) + 1.5, h * [f.z(0.4, 1.05), f.z(0.7, 1.05), f.z(0.9, 1.25), f.z(0.5, 0.9)][art])
			# dahinter der eigentliche Hang, er füllt die Lücken
			hier = _landlage(m + f.z(-0.02, 0.02), tief + 8.0, f.z(-0.4, 0.4))
			hier.origin.y = SEE
			_felsmasse(hier, rx * 0.8 + 4.0, 7.0, h * f.z(0.9, 1.15) * (1.0 + 0.9 * t))
			if art != 1:  # vorgelagerte Stufe
				hier = _landlage(m + f.z(-0.04, 0.04), tief - 6.0 + f.z(-1.5, 1.0), f.z(-0.6, 0.6))
				hier.origin.y = SEE
				_felsmasse(hier, f.z(2.0, 4.0), f.z(1.8, 3.0), minf(h * 0.4, f.z(1.2, 5.0)), -3.0, false)
			for i in 7:  # abgebrochene Brocken und Geröll am Wasser
				var g := pow(f.z(0.0, 1.0), 3.0) * 2.0 + 0.35
				hier = _landlage(m + f.z(-0.6, 0.6) * schritt, tief - f.z(6.0, 13.0), f.z(-3, 3))
				hier.origin.y = maxf(hier.origin.y, SEE - 0.25 * g)
				fern.lage = hier * Transform3D(Basis(Vector3.RIGHT, f.z(-0.3, 0.3)), Vector3.ZERO)
				fern.stein("matt", Vector3(-g, -0.8 * g, -g * 0.8), Vector3(g, g * f.z(0.4, 0.9), g * 0.8), KALKTON[wuerfel(5)].darkened(0.08), KALKTON[2].lightened(0.2), 0.3, 5, 0.1 * g)
		a += schritt
	_felsentor()
	fern.lage = Transform3D.IDENTITY


## Natürliches Felsentor vor der Klippe: zwei ausgewaschene Pfeiler, darüber die harten Schichten, daneben eine Felsnadel
func _felsentor() -> void:
	var tor := _landlage(TOR, -15.0, 0.3)
	tor.origin.y = SEE
	for q: Array in [[-8.0, 0.0, 3.2, 3.4, 7.0], [-10.5, -1.5, 3.0, 3.6, 11.0], [7.6, 0.3, 3.0, 3.2, 7.4], [10.6, -1.0, 4.4, 4.2, 13.4]]:
		_felsmasse(tor * Transform3D(Basis.IDENTITY, Vector3(q[0], 0, q[1])), q[2], q[3], q[4], -3.0, q[4] > 10.0)
	for k in 7:  # der Bogen: verkeilte Blöcke rund um die Öffnung
		var w := PI * (k + 0.5) / 7.0
		fern.lage = tor * Transform3D(Basis(Vector3.BACK, w - PI * 0.5), Vector3(0, 4.6, 0)) * Transform3D(Basis(Vector3.UP, f.z(-0.12, 0.12)), Vector3(0, 0, f.z(-0.3, 0.3)))
		fern.stein("matt", Vector3(-1.75, 4.7 + f.z(-0.3, 0.3), -2.9), Vector3(1.75, 7.9 + f.z(-0.6, 0.9), 2.9), KALKTON[wuerfel(5)].lerp(KALKTON[0], 0.4), KALKTON[2], 0.14, 4, 0.14)
	_felsmasse(tor * Transform3D(Basis.IDENTITY, Vector3(0.5, 11.2, -0.3)), 6.8, 3.0, 2.6, -0.8)
	_felsmasse(tor * Transform3D(Basis.IDENTITY, Vector3(-17.5, 0, 3.0)), 2.1, 1.9, 7.4)
	_felsmasse(tor * Transform3D(Basis.IDENTITY, Vector3(-20.5, 0, 1.5)), 1.5, 1.6, 2.6, -3.0, false)


## Grünes Polster auf einem Felsen
func _polster(o: Vector3, g: float) -> void:
	fern.lage = Transform3D.IDENTITY
	fern.krone("blatt", o, Vector3(g * 1.4, g * 0.6, g * 1.2), 36, g * 0.55, BLATT_T, Color("8fbf46"), 0.3, true)


# --- Dorf ---

## Das Dorf wächst an krummen Gassen den Hang hinauf, in der Mitte ein kleiner Platz mit der Kirche. Die Häuser stehen
## Wand an Wand, sind verschieden hoch und folgen der Gasse, nicht einem Raster.
func _dorf() -> void:
	var weg := []
	for g: Array in GASSEN:
		weg.append(PackedVector2Array(g))
	var steht := []  # [Mitte, Halbmesser]
	steht.append([Vector2(8.5, 51.0), 5.0])
	_tempel(_im_dorf(8.5, 51.0, 0.25) * Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)), 0.7, 4.6)
	for nr in weg.size():
		var linie: PackedVector2Array = weg[nr]
		for seite: float in [-1.0, 1.0]:
			var s := f.z(1.0, 3.0)
			while true:
				var b := f.z(4.6, 8.4)
				var t := f.z(4.4, 6.2)
				var p := _auf(linie, s + b * 0.5)
				if p.is_empty():
					break
				var d: Vector2 = p[1]
				var n := Vector2(-d.y, d.x) * seite
				var m: Vector2 = p[0] + n * (1.5 + t * 0.5 + f.z(0.0, 0.9))
				var r := minf(b, t) * 0.5
				var frei: bool = m.y > 17.5 and m.y < 71.0 and absf(m.x) < 47.0 and m.distance_to(PLATZ) > 6.0 + r
				for l: PackedVector2Array in weg:
					frei = frei and _abstand(l, m) > r + 0.9
				for h: Array in steht:
					frei = frei and m.distance_to(h[0]) > r + h[1] + 0.35
				if not frei:
					s += 1.7
					continue
				steht.append([m, r])
				var vorn := -n + d * f.z(-0.16, 0.16)  # die Tür zeigt zur Gasse, z läuft im Dorf zur Bucht hin
				_dorfhaus(_im_dorf(m.x, m.y, atan2(vorn.x, -vorn.y)), b, t, m.y)
				s += b * f.z(0.86, 1.0)
	for l: PackedVector2Array in weg:  # Trittsteine und Kleinigkeiten an den Gassen
		var s := 0.5
		while true:
			var p := _auf(l, s)
			if p.is_empty():
				break
			var q := Vector2(-p[1].y, p[1].x)
			for k: float in [-0.75, 0.75]:
				if f.wuerfel.randf() < 0.75:
					_gassenstein(p[0] + q * (k + f.z(-0.25, 0.25)), f.z(0.45, 0.75))
			if f.wuerfel.randf() < 0.3:
				_kram(p[0] + q * f.z(1.3, 1.6) * (1.0 if f.wuerfel.randf() < 0.5 else -1.0))
			s += f.z(1.2, 1.7)
	for k in 55:
		_gassenstein(PLATZ + Vector2.from_angle(f.z(0, TAU)) * sqrt(f.z(0.0, 1.0)) * 5.6, f.z(0.6, 0.95))
	_marktstand(_im_dorf(PLATZ.x - 3.4, PLATZ.y - 1.5, 0.5), ZIEGEL)
	_marktstand(_im_dorf(PLATZ.x + 2.6, PLATZ.y - 3.4, -0.3), LADEN)
	for q: Array in [[-23, 28.6, 5.2], [-9.5, 32.2, 5.6], [17, 31.6, 5.0], [33, 31.0, 5.4], [-1.2, 54, 5.5]]:
		_waescheleine(_im_dorf(q[0], q[1], f.z(-0.5, 0.5)), q[2])
	var gesetzt := 0
	for k in 260:  # Bäume und Büsche in den Lücken, Trockenmauern an den Rändern
		if gesetzt > 58:
			break
		var m := Vector2(f.z(-50.0, 50.0), f.z(16.0, 72.0))
		if m.distance_to(PLATZ) < 6.0 or steht.any(func(h: Array) -> bool: return m.distance_to(h[0]) < h[1] + 1.7) or weg.any(func(l: PackedVector2Array) -> bool: return _abstand(l, m) < 1.8):
			continue
		gesetzt += 1
		var o := _im_dorf(m.x, m.y).origin
		match gesetzt % 5:
			0:
				_zypresse(o - Vector3(0, 0.2, 0), f.z(6.0, 11.0))
			1, 3:
				_baum_fern(o, f.z(0.8, 1.25))
			2:
				_trockenmauer(m, f.z(4.0, 8.0), f.z(-0.5, 0.5))
			4:
				fern.lage = Transform3D.IDENTITY
				var bunt := f.wuerfel.randf() < 0.5
				var g := f.z(0.8, 1.3)
				fern.krone("blatt", o + Vector3(0, 0.3, 0), Vector3(g * 1.2, g * 0.9, g), 60, g * 0.45, Color("a8264e") if bunt else BLATT_T, Color("e0447a") if bunt else Color("86bf3e"), 0.5, true)
	fern.lage = Transform3D.IDENTITY


## Punkt und Richtung nach s Metern auf einer Linie, leer hinter dem Ende
static func _auf(l: PackedVector2Array, s: float) -> Array:
	for i in l.size() - 1:
		var w := l[i].distance_to(l[i + 1])
		if s <= w:
			return [l[i].lerp(l[i + 1], s / w), (l[i + 1] - l[i]) / w]
		s -= w
	return []


static func _abstand(l: PackedVector2Array, p: Vector2) -> float:
	var r := 1000.0
	for i in l.size() - 1:
		r = minf(r, p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])))
	return r


## Trittstein, der dem Hang folgt
func _gassenstein(m: Vector2, g: float) -> void:
	var t := _im_dorf(m.x, m.y)
	var rechts := _im_dorf(m.x + 0.8, m.y).origin - _im_dorf(m.x - 0.8, m.y).origin
	var hoch := _im_dorf(m.x, m.y - 0.8).origin - _im_dorf(m.x, m.y + 0.8).origin
	var n := hoch.cross(rechts).normalized()
	n = n if n.y > 0.0 else -n
	var x := rechts.normalized()
	fern.lage = Transform3D(Basis(x, n, x.cross(n)) * Basis(Vector3.UP, f.z(0, TAU)), t.origin)
	fern.stein("matt", Vector3(-g, -0.3, -g * 0.8), Vector3(g, f.z(0.07, 0.16), g * 0.8), KALKTON[wuerfel(5)].lerp(STEIN, 0.3), STEIN_OBEN, 0.01, 2, 0.04)


func _dorfhaus(lage: Transform3D, b: float, t: float, v: float) -> void:
	var nah := v < 36.0
	var wurf := f.wuerfel.randf()
	var h := f.z(3.4, 5.2) if wurf < 0.45 else (f.z(5.6, 7.2) if wurf < 0.88 else f.z(7.6, 9.2))
	if h > 7.5:
		b = minf(b, 5.4)
	var farbe: Color = [Color("f2dcb8"), PUTZ, Color("eec48e"), Color("e9b494"), Color("f6efe0"), Color("e8cfa6"), Color("dfa67c"), Color("e6d3bd")][wuerfel(8)]
	lage = lage * Transform3D(Basis(Vector3.BACK, f.z(-0.018, 0.018)), Vector3.ZERO)  # nichts steht ganz gerade
	var form := wuerfel(10)  # 0 bis 4 Satteldach, 5 bis 7 Walmdach, sonst Dachterrasse
	_hauskoerper(lage, b, t, h, farbe, nah)
	fern.lage = lage
	if form < 5:
		var quer := f.wuerfel.randf() < 0.4 and t > 4.8
		if quer:
			fern.lage = lage * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
		_satteldach(t if quer else b, b if quer else t, h, f.z(1.1, 1.6), farbe)
	elif form < 8:
		fern.dach(b + 0.8, t + 0.8, h + 0.02, f.z(1.1, 1.7), ZIEGEL.lerp([ZIEGEL_TIEF, SAND, OCKER][wuerfel(3)], f.z(0.0, 0.28)), ZIEGEL_TIEF, HOLZ, not nah)
	else:
		_dachterrasse(b, t, h, farbe)
	var hin := lage * Transform3D(Basis.IDENTITY, Vector3(0, 0, t * 0.5))
	var alt := f
	f = fern
	fern.wuerfel = alt.wuerfel  # ein Würfel für alles, dann bleibt die Reihenfolge fest
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
	var x := f.z(-0.25, 0.25) * b
	var loch := [x, 1.25, 0.0, 2.3, 0.6, "tor"]
	if nah:
		_steinbogen(loch, 0.0, 0.2, 0.26)
		_bogentuer(loch, 0.01, 0.13, 4, [HOLZ, LADEN.darkened(0.1), Color("4d6f98")][wuerfel(3)])
	else:
		f.lage = hin
		fern.quader("matt", Vector3(x - 0.9, 0, -0.1), Vector3(x + 0.9, 2.6, 0.08), KALKTON[0], STEIN_OBEN, 0.1, 0.06)
		fern.platt("matt", _torform(x, 0.6, 0.0, 2.3, 0.1), Vector3.BACK, HOLZ)
	f.lage = hin
	var bunt: Array = [ROT, FLIEDER, EFEU, EFEU, WEISS][wuerfel(5)]
	var s := -1.0 if x > 0.0 else 1.0
	if f.wuerfel.randf() < 0.55:
		_ranke([Vector3(s * (b * 0.5 - 0.4), 0, 0.02), Vector3(s * (b * 0.5 - 0.5), 1.5, 0.02), Vector3(s * (b * 0.5 - 0.3), h * 0.6, 0.02), Vector3(s * (b * 0.5 - 1.3), h * 0.8, 0.02)], 0.4, bunt, 6.0 if nah else 4.0)
	if h > 3.6 and f.wuerfel.randf() < 0.3:  # Markise über der Tür
		var c: Color = [ZIEGEL, LADEN, OCKER][wuerfel(3)]
		for k in 6:
			var u0 := x - 1.2 + k * 0.4
			for r: float in [1.0, -1.0]:
				f.platt("matt", PackedVector3Array([Vector3(u0, 3.2, 0.03), Vector3(u0 + 0.4, 3.2, 0.03), Vector3(u0 + 0.4, 2.75, 1.3), Vector3(u0, 2.75, 1.3)]), Vector3(0, r, 0.36 * r).normalized(), c if k % 2 else LEINEN)
	f = alt
	fern.lage = lage
	if f.wuerfel.randf() < 0.7 and form < 8:  # Schornstein
		var p := Vector3(b * f.z(0.18, 0.3) * s, h, -t * 0.16)
		fern.quader("matt", p + Vector3(-0.35, 0.1, -0.35), p + Vector3(0.35, 2.0, 0.35), farbe.darkened(0.06), farbe, 0.03, 0.05)
		fern.quader("matt", p + Vector3(-0.45, 2.0, -0.45), p + Vector3(0.45, 2.2, 0.45), ZIEGEL, ZIEGEL, 0.02, 0.05)
		if _qualm < 3 and v > 22.0:
			_qualm += 1
			_rauch(lage * (p + Vector3(0, 2.3, 0)), 8)
	if f.wuerfel.randf() < 0.35:  # Schuppen, der sich anlehnt
		var c := farbe.lerp(KALKTON[1], 0.5)
		var w := f.z(2.0, 3.0)
		var sx := -s
		fern.quader("putz", Vector3(minf(sx * b * 0.5, sx * (b * 0.5 + w)), -3.0, -t * 0.4), Vector3(maxf(sx * b * 0.5, sx * (b * 0.5 + w)), 2.3, t * 0.3), c, c, 0.01, 0.05)
		f = fern
		f.lage = lage * Transform3D(Basis(Vector3.UP, sx * PI * 0.5), Vector3(sx * b * 0.5, 0, 0))
		_pultdach(-t * 0.42, t * 0.42, 0.02, w + 0.35, 2.32, 0.9, 2)
		f = alt
	fern.lage = Transform3D.IDENTITY


static func _torform(x: float, r: float, y0: float, y1: float, z: float) -> PackedVector3Array:
	var p := PackedVector3Array([Vector3(x - r, y0, z), Vector3(x + r, y0, z)])
	for i in 7:
		p.append(Vector3(x + cos(PI * i / 6.0) * r, y1 - r + sin(PI * i / 6.0) * r, z))
	return p


## Verputzte Wände mit Fenstern auf allen Seiten, Eckquadern, Steinsockel und Stellen, an denen der Putz ab ist
func _hauskoerper(lage: Transform3D, b: float, t: float, h: float, farbe: Color, nah: bool) -> void:
	fern.lage = lage
	var u := farbe.lerp(PUTZ_UNTEN, 0.75)
	var laden: Color = [LADEN, LADEN, Color("4d86a8"), Color("8a5a3a")][wuerfel(4)]
	for w in 4:
		var d := Vector3(cos(PI * 0.5 * w), 0, -sin(PI * 0.5 * w))
		var n := Vector3(sin(PI * 0.5 * w), 0, cos(PI * 0.5 * w))
		var hb := (b if w % 2 == 0 else t) * 0.5
		var m := n * (t if w % 2 == 0 else b) * 0.5
		var o := Vector3.UP * h
		var g := Vector3.UP * minf(1.4, h * 0.4)
		var s := Vector3.UP * -4.0
		for q: Array in [[s, Vector3.ZERO, u, u], [Vector3.ZERO, g, u, farbe], [g, o, farbe, farbe]]:
			fern.tri("putz", m - d * hb + q[0], m + d * hb + q[0], m + d * hb + q[1], n, n, n, q[2], q[2], q[3])
			fern.tri("putz", m - d * hb + q[0], m + d * hb + q[1], m - d * hb + q[1], n, n, n, q[2], q[3], q[3])
		var hier := Transform3D(Basis(d, Vector3.UP, n), m)
		fern.lage = lage * hier
		for k in 1 + wuerfel(2):  # abgeplatzter Putz, darunter Steine
			var p := Vector2(f.z(-0.7, 0.7) * hb, f.z(0.3, h * 0.75))
			var gr := f.z(0.45, 0.95)
			var fleck := PackedVector3Array()
			for i in 8:
				var r := gr * f.z(0.65, 1.0)
				fleck.append(Vector3(clampf(p.x + cos(TAU * i / 8.0) * r * 1.3, -hb, hb), p.y + sin(TAU * i / 8.0) * r * 0.8, 0.015))
			fern.platt("matt", fleck, Vector3.BACK, farbe.lerp(u, 0.6).darkened(0.05))
			for i in 4:
				var q := Vector3(clampf(p.x + (i % 2 - 0.5) * gr * 0.95 + f.z(-0.1, 0.1), -hb + 0.4, hb - 0.4), p.y + (i / 2 - 0.5) * 0.42, 0)
				_klotz(q + Vector3(-0.27, -0.16, -0.05), q + Vector3(0.25, 0.16, 0.05), KALKTON[wuerfel(5)], STEIN_OBEN)
		var x := -hb
		while x < hb - 0.2:  # Sockel aus groben Steinen, folgt dem Gefälle nach unten
			var l := minf(f.z(0.5, 1.2), hb - x)
			if hb - x - l < 0.35:
				l = hb - x
			var top := f.z(0.15, 0.6)
			for r in (3 if nah else 2):
				if w == 0 and r == 0 and top > 0.2:
					top = 0.1
				_klotz(Vector3(x + 0.01, top - 0.55 * (r + 1), -0.1), Vector3(x + l - 0.01, top - 0.55 * r - 0.02, f.z(0.05, 0.12)), KALKTON[wuerfel(5)].lerp(STEIN, 0.25), STEIN_OBEN)
			x += l
		if nah or w == 0:  # Eckquader, abwechselnd lang und kurz
			for sx: float in [-1.0, 1.0]:
				var y := 0.6
				var k := 0
				while y < h - 0.5:
					if f.wuerfel.randf() < 0.82:
						var l := 0.62 if (k + w) % 2 else 0.36
						_klotz(Vector3(minf(sx * (hb + 0.045), sx * (hb - l)), y, -0.1), Vector3(maxf(sx * (hb + 0.045), sx * (hb - l)), y + 0.4, 0.05 + 0.004 * (w % 2)), KALKTON[wuerfel(5)].lerp(STEIN, 0.15), STEIN_OBEN)
					y += 0.43
					k += 1
		var stock := maxi(1, floori((h - 0.6) / 2.5))
		for k in stock:
			var spalten := maxi(1, roundi(hb * 2.0 / 2.6))
			for i in spalten:
				if stock > 1 and k == 0 and w == 0 or h < 5.4 and w == 0 or f.wuerfel.randf() < 0.28:
					continue
				var p := Vector3(((i + 0.5) / spalten - 0.5) * hb * 1.75 + f.z(-0.25, 0.25), h - 1.85 - (stock - 1 - k) * 2.5 + f.z(-0.15, 0.1), 0.0)
				var br := f.z(0.32, 0.44)
				var ho := f.z(0.85, 1.2)
				_klotz(p + Vector3(-br - 0.12, -0.16, -0.1), p + Vector3(br + 0.12, -0.02, 0.13), HOLZ, HOLZ.lightened(0.15))
				_klotz(p + Vector3(-br - 0.1, ho, -0.1), p + Vector3(br + 0.1, ho + 0.13, 0.08), HOLZ, HOLZ.lightened(0.15))
				fern.platt("matt", PackedVector3Array([p + Vector3(-br, 0, 0.03), p + Vector3(br, 0, 0.03), p + Vector3(br, ho, 0.03), p + Vector3(-br, ho, 0.03)]), Vector3.BACK, Color("3a3a4c"))
				for sx: float in [-1.0, 1.0]:  # Läden offen, halb offen oder zu
					var auf := wuerfel(4)
					var von := br if auf else 0.02
					var bis := br * 1.95 if auf > 1 else (br * 1.6 if auf else br - 0.01)
					_klotz(p + Vector3(minf(sx * von, sx * bis), -0.01, 0.035), p + Vector3(maxf(sx * von, sx * bis), ho - 0.02, 0.095), laden.darkened(f.z(0.0, 0.12)), laden)
				if nah and f.wuerfel.randf() < 0.3:
					var c: Array = [ROT, WEISS, FLIEDER][wuerfel(3)]
					fern.krone("blatt", p + Vector3(0, -0.05, 0.22), Vector3(br * 1.2, 0.22, 0.18), 26, 0.22, c[0], c[1], 0.8, true)
		fern.lage = lage


## Satteldach mit verputzten Giebeln, First läuft entlang x
func _satteldach(b: float, t: float, y: float, hoch: float, farbe: Color) -> void:
	var ht := t * 0.5 + 0.42
	var lx := b * 0.5 + 0.3
	var fall := hoch / (t * 0.5)
	var first := Vector3(0, y + hoch + 0.03, 0)
	var ton := ZIEGEL.lerp([ZIEGEL_TIEF, SAND, OCKER][wuerfel(3)], f.z(0.0, 0.28))
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, 1, s * fall).normalized()
		var ab := Vector3(0, -fall, s).normalized()
		var lang := ht / absf(ab.z)
		fern.platt("matt", PackedVector3Array([first + Vector3(-lx, 0, 0), first + Vector3(lx, 0, 0), first + Vector3(lx, 0, 0) + ab * lang, first + Vector3(-lx, 0, 0) + ab * lang]), n, ZIEGEL_TIEF)
		fern.platt("matt", PackedVector3Array([first + Vector3(-lx, -0.1, 0), first + Vector3(lx, -0.1, 0), first + Vector3(lx, -0.1, 0) + ab * lang, first + Vector3(-lx, -0.1, 0) + ab * lang]), -n, HOLZ.darkened(0.25))
		var reihen := 4
		for k in reihen:  # Ziegellagen, jede liegt etwas über der nächsten
			var a0 := lang * k / reihen
			var a1 := lang * (k + 1) / reihen + 0.07
			var teile := maxi(3, roundi(b / 1.5))
			var x := -lx
			for i in teile:
				var x1 := lx if i == teile - 1 else -lx + 2.0 * lx * (i + 1 + f.z(-0.25, 0.25)) / teile
				var hebt := 0.13 + f.z(-0.02, 0.03)
				var o := first + n * 0.02
				var q := PackedVector3Array([o + Vector3(x, 0, 0) + ab * a0, o + Vector3(x1, 0, 0) + ab * a0, o + Vector3(x1, 0, 0) + ab * a1 + n * hebt, o + Vector3(x, 0, 0) + ab * a1 + n * hebt])
				var c := ton.lerp(ZIEGEL_TIEF, f.z(0.0, 0.3)) if f.wuerfel.randf() > 0.25 else ton.lightened(f.z(0.03, 0.14))
				fern.platt("matt", q, n, c)
				fern.platt("matt", PackedVector3Array([q[3], q[2], q[2] - n * (hebt + 0.02), q[3] - n * (hebt + 0.02)]), ab, c.darkened(0.3))
				x = x1
		for x: float in [-lx, lx]:
			fern.balken("matt", first + Vector3(x, 0.03, 0), first + Vector3(x, 0.03, 0) + ab * (lang + 0.04), 0.17, 0.22, ton.darkened(0.08), n, 0.04)
		var u0 := farbe.lerp(PUTZ_UNTEN, 0.1)  # Giebel
		fern.tri("putz", Vector3(s * b * 0.5, y, -t * 0.5), Vector3(s * b * 0.5, y, t * 0.5), Vector3(s * b * 0.5, y + hoch, 0), Vector3(s, 0, 0), Vector3(s, 0, 0), Vector3(s, 0, 0), farbe, farbe, u0)
		for k in ceili(b / 0.9):  # Sparrenköpfe
			var x := -b * 0.5 + 0.3 + k * (b - 0.6) / maxf(ceili(b / 0.9) - 1, 1)
			fern.balken("matt", first + Vector3(x, -0.2, 0) + ab * (lang - 0.7), first + Vector3(x, -0.2, 0) + ab * (lang - 0.05), 0.12, 0.13, HOLZ, n)
	fern.balken("matt", first + Vector3(-lx - 0.04, 0.1, 0), first + Vector3(lx + 0.04, 0.1, 0), 0.34, 0.2, ton.darkened(0.05), Vector3.UP, 0.05)


## Flaches Dach mit Brüstung, darauf eine Laube oder Wäsche
func _dachterrasse(b: float, t: float, h: float, farbe: Color) -> void:
	var hin := fern.lage
	fern.platt("matt", PackedVector3Array([Vector3(-b, 2.0 * h, -t) * 0.5, Vector3(b, 2.0 * h, -t) * 0.5, Vector3(b, 2.0 * h, t) * 0.5, Vector3(-b, 2.0 * h, t) * 0.5]), Vector3.UP, WEG)
	for q: Array in [[-b * 0.5 - 0.06, b * 0.5 + 0.06, -t * 0.5 - 0.06, -t * 0.5 + 0.24], [-b * 0.5 - 0.06, b * 0.5 + 0.06, t * 0.5 - 0.24, t * 0.5 + 0.06], [-b * 0.5 - 0.05, -b * 0.5 + 0.25, -t * 0.5 + 0.24, t * 0.5 - 0.24], [b * 0.5 - 0.25, b * 0.5 + 0.05, -t * 0.5 + 0.24, t * 0.5 - 0.24]]:
		fern.quader("matt", Vector3(q[0], h - 0.2, q[2]), Vector3(q[1], h + f.z(0.6, 0.75), q[3]), farbe, farbe.lightened(0.2), 0.01, 0.06)
	if f.wuerfel.randf() < 0.5:
		for x: float in [-b * 0.36, b * 0.36]:
			for z: float in [-t * 0.34, t * 0.34]:
				fern.balken("matt", Vector3(x, h, z), Vector3(x, h + 2.2, z), 0.14, 0.14, HOLZ, Vector3.RIGHT)
		for k in 6:
			var x := lerpf(-b * 0.4, b * 0.4, k / 5.0)
			fern.balken("matt", Vector3(x, h + 2.25, -t * 0.42), Vector3(x, h + 2.25, t * 0.42), 0.1, 0.12, HOLZ)
		fern.krone("blatt", Vector3(-b * 0.1, h + 2.4, 0), Vector3(b * 0.4, 0.4, t * 0.4), 90, 0.45, EFEU[0], EFEU[1], 0.8, true)
	else:
		_waescheleine(hin * Transform3D(Basis.IDENTITY, Vector3(0, h - 1.4, 0)), b * 0.7)
	fern.lage = hin


## Leine mit Wäsche zwischen zwei Haken, 3,6 m über dem Boden
func _waescheleine(lage: Transform3D, lang: float) -> void:
	fern.lage = lage
	var hoch := func(u: float) -> float: return 3.6 - 0.35 * (1.0 - pow(2.0 * u - 1.0, 2.0))
	for k in 8:
		fern.balken("matt", Vector3((k / 8.0 - 0.5) * lang, hoch.call(k / 8.0), 0), Vector3(((k + 1) / 8.0 - 0.5) * lang, hoch.call((k + 1) / 8.0), 0), 0.03, 0.03, SEIL.darkened(0.2))
	for s: float in [-0.5, 0.5]:
		fern.balken("matt", Vector3(s * lang, 0.6, 0), Vector3(s * lang, 3.7, 0), 0.12, 0.12, HOLZ, Vector3.RIGHT)
	var u := 0.08
	while u < 0.86:
		var w := f.z(0.5, 1.0) / lang
		var y0: float = hoch.call(u) - 0.02
		var y1: float = hoch.call(u + w) - 0.02
		var h := f.z(0.6, 1.2)
		var c: Color = [LEINEN, LEINEN, Color("e9b494"), Color("8fb3c0"), ZIEGEL.lerp(LEINEN, 0.3)][wuerfel(5)]
		var q := PackedVector3Array([Vector3((u - 0.5) * lang, y0, 0), Vector3((u + w - 0.5) * lang, y1, 0), Vector3((u + w - 0.5) * lang - 0.04, y1 - h, 0.14), Vector3((u - 0.5) * lang + 0.06, y0 - h * 0.95, 0.1)])
		fern.platt("matt", q, Vector3(0, 0.1, 1).normalized(), c)
		var r := PackedVector3Array()
		for p in q:
			r.append(p - Vector3(0, 0, 0.015))
		fern.platt("matt", r, Vector3(0, -0.1, -1).normalized(), c.darkened(0.06))
		u += w + f.z(0.02, 0.06)
	fern.lage = Transform3D.IDENTITY


## Tisch mit Ware unter einem gestreiften Tuch
func _marktstand(lage: Transform3D, streif: Color) -> void:
	var alt := f
	f = fern
	f.lage = lage
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.9, 0.9]:
			f.balken("matt", Vector3(x, -0.4, z), Vector3(x, 2.5 + 0.35 * signf(-z), z), 0.1, 0.1, HOLZ, Vector3.RIGHT)
	_tuch(func(u: float, v: float) -> Vector3: return Vector3(u * 1.75, 2.5 - 0.38 * v - 0.16 * (1.0 - u * u) * (1.0 - v * v), v * 1.15), 12, 4, LEINEN, streif, 2)
	f.quader("matt", Vector3(-1.4, 0.75, 0.0), Vector3(1.4, 0.88, 0.8), DIELE_TIEF, DIELE)
	for k in 9:
		var c: Color = [ZIEGEL, OCKER, Color("86bf3e")][k / 3]
		f.krone("blatt", Vector3(-1.1 + k * 0.28, 0.95, 0.4), Vector3(0.14, 0.12, 0.26), 8, 0.18, c.darkened(0.15), c, 0.3, true)
	_holzfass(Transform3D(Basis.IDENTITY, Vector3(1.9, 0, 0.4)))
	_krug(Vector3(-1.9, 0, 0.5), 0.9, KRUG)
	f = alt


## Was an einer Gasse so herumsteht
func _kram(m: Vector2) -> void:
	var alt := f
	f = fern
	f.lage = _im_dorf(m.x, m.y, alt.z(-0.6, 0.6))
	match alt.wuerfel.randi() % 6:
		0, 1:
			for k in 3:
				_krug(Vector3(k * 0.5 - 0.5, -0.05, alt.z(-0.15, 0.15)), alt.z(0.7, 1.1), KRUG.lerp(Color("d98a4e"), alt.z(0, 1)))
		2:
			_holzfass(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.15), Vector3.ZERO))
			_holzfass(Transform3D(Basis.IDENTITY, Vector3(0.95, 0, 0.1)))
		3:
			f.quader("matt", Vector3(-0.5, -0.2, -0.4), Vector3(0.5, 0.7, 0.4), DIELE_TIEF, DIELE, 0.02, 0.03)
			f.quader("matt", Vector3(-0.35, 0.7, -0.3), Vector3(0.4, 1.3, 0.3), DIELE_TIEF.darkened(0.1), DIELE, 0.02, 0.03)
		4:
			fern.krone("blatt", Vector3(0, 0.5, 0), Vector3(0.7, 0.6, 0.6), 50, 0.36, ROT[0], ROT[1], 0.6, true)
		5:
			fern.grasbueschel("blatt", Vector3.ZERO, 10, 0.9, 0.4, Color("6f8a34"), Color("c4c95a"))
	f.lage = Transform3D.IDENTITY
	f = alt


## Alte Mauer aus losen Steinen, folgt dem Hang und ist oben ungleich
func _trockenmauer(m: Vector2, lang: float, dreh: float) -> void:
	var d := Vector2.from_angle(dreh)
	var s := 0.0
	while s < lang:
		var l := f.z(0.7, 1.4)
		var p := m + d * (s + l * 0.5)
		fern.lage = _im_dorf(p.x, p.y, dreh + f.z(-0.06, 0.06))
		var y := -0.7
		for k in 2 + wuerfel(2):
			var h := f.z(0.45, 0.65)
			fern.stein("matt", Vector3(-l * 0.5 + f.z(-0.1, 0.05), y, -0.35), Vector3(l * 0.5 + f.z(-0.05, 0.1), y + h, 0.35 + f.z(-0.08, 0.08)), KALKTON[wuerfel(5)].lerp(STEIN, 0.3), STEIN_OBEN, 0.05, 2, 0.05)
			y += h - 0.02
		s += l


## Strand: nasser Saum und Schaum am Wasser, Steine, Gras, Ruderboote und ein Steg
func _strandgut() -> void:
	for reihe: Array in [[-0.9, 0.55, 0.0, 0.8], [-3.4, 0.35, 2.0, 0.45]]:  # Schaumlinien
		var alt := []
		for i in 141:
			var a := -1.5 + lerpf(-0.66, 0.66, i / 140.0)
			var welle: float = reihe[0] + 0.7 * sin(a * 47.0 + reihe[2]) + 0.4 * sin(a * 83.0)
			var dick: float = reihe[1] * (0.6 + 0.4 * sin(a * 61.0 + reihe[2]))
			var neu := [_ufer(a, welle, 0.05), _ufer(a, welle + dick, 0.05)]
			if i:
				fern.platt("matt", PackedVector3Array([alt[0], neu[0], neu[1], alt[1]]), Vector3.UP, Color("dff2ee"))
			alt = neu
	for k in 34:  # Steine, zu den Felsen hin mehr und größer
		var v := pow(fern.z(0.0, 1.0), 0.5) * (1.0 if k % 2 else -1.0)
		var g := fern.z(0.3, 0.7) + 1.3 * pow(absf(v), 4.0)
		fern.lage = _landlage(-1.5 + v * 0.5, fern.z(-1.0, 14.0), fern.z(-1.5, 1.5))
		fern.stein("matt", Vector3(-g, -0.4 * g, -g * 0.8), Vector3(g, g * fern.z(0.5, 0.9), g * 0.8), KALKTON[wuerfel(5)], KALKTON[2].lightened(0.2), 0.25, 4, 0.1 * g)
	for k in 70:
		var a := -1.5 + fern.z(-0.6, 0.6)
		fern.lage = Transform3D.IDENTITY
		fern.grasbueschel("blatt", _am_hang(a, fern.z(10.5, 16.0)), 9, fern.z(0.7, 1.3), 0.5, Color("6f8a34"), Color("c4c95a"))
	for q: Array in [[-1.78, 4.5, 0.5, ZIEGEL], [-1.71, 5.5, 0.9, LADEN], [-1.08, 4.0, -0.6, LEINEN]]:
		_kahn(_landlage(q[0], q[1], q[2]), 5.6, q[3])
	var alt_g := f  # Netze trocknen auf Gestellen, daneben Krüge, Fässer und ein Karren
	f = fern
	for q: Array in [[-24, 9.5, 0.3], [-18.5, 10.5, -0.2], [30, 10.0, 0.4]]:
		var hier := _im_dorf(q[0], q[1], q[2])
		f.lage = hier
		for x: float in [-1.6, 1.6]:
			f.balken("matt", Vector3(x, -0.4, 0), Vector3(x, 2.0, 0), 0.12, 0.12, HOLZ, Vector3.RIGHT)
		f.balken("matt", Vector3(-1.9, 1.95, 0), Vector3(1.9, 2.0, 0), 0.09, 0.09, DIELE_TIEF)
		f.lage = hier * Transform3D(Basis.IDENTITY, Vector3(0, 1.95, 0.08))
		_netz(3.0, 1.5)
	f.lage = _im_dorf(5.0, 12.5, 0.4)
	_fasskarren(Vector3(-1.6, 0, -0.8), Vector3(1.6, 1.4, 0.8))
	f = alt_g
	for q: Array in [[-13, 13], [-28, 14], [12, 13.5], [27, 14.5], [36, 13], [-36, 13.5], [-6, 14]]:
		_kram(Vector2(q[0], q[1]))
	# Steg mit Pfählen, Fässern und Kisten
	var steg := _landlage(-1.28, 5.0)
	steg.origin.y = SEE + 1.15
	fern.lage = steg
	for k in 44:
		var c := DIELE.lerp(DIELE_TIEF, fern.z(0.0, 0.8))
		var z := -3.0 + k * 0.6
		fern.koerper("matt", Form._quader(Vector3(-1.7 + fern.z(-0.1, 0.1), -0.14, z), Vector3(1.7 + fern.z(-0.1, 0.1), 0.0, z + 0.55)), 0.03, c, c.lightened(0.1))
	for k in 7:
		for s: float in [-1.0, 1.0]:
			fern.rohr("matt", [Vector3(s * 1.55, -5.0, -1.0 + k * 3.9), Vector3(s * 1.55, 0.9, -1.0 + k * 3.9)], [0.2, 0.18], 8, RUMPF_TIEF, RUMPF)
	var alt_f := f
	f = fern
	_holzkiste(Vector3(-1.4, 0, 18.0), Vector3(-0.3, 1.0, 19.1))
	_holzfass(steg * Transform3D(Basis.IDENTITY, Vector3(1.0, 0, 20.6)))
	_holzfass(steg * Transform3D(Basis.IDENTITY, Vector3(0.95, 0, 14.6)))
	f = alt_f
	_kahn(steg * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(3.4, -1.0, 12.0)), 5.6, ZIEGEL)
	fern.lage = Transform3D.IDENTITY


## Kleines Ruderboot
func _kahn(lage: Transform3D, lang: float, streif: Color) -> void:
	fern.lage = lage
	var n := 10
	var pkt := func(i: int, k: int, s: float) -> Vector3:
		var u := 2.0 * i / n - 1.0
		var v := k / 3.0
		return Vector3(u * lang * (0.42 + 0.08 * v), -0.1 + v * (0.75 + 0.35 * u * u), s * lang * 0.17 * (1.0 - pow(absf(u), 2.6)) * (0.45 + 0.55 * sqrt(v)))
	for s: float in [-1.0, 1.0]:
		for i in n:
			for k in 3:
				var q := [pkt.call(i, k, s), pkt.call(i + 1, k, s), pkt.call(i + 1, k + 1, s), pkt.call(i, k + 1, s)]
				var nn := Vector3(0.0, -0.3, s).normalized()
				var c: Color = [RUMPF, DIELE_TIEF, streif][k]
				fern.platt("matt", PackedVector3Array(q), nn, c)
				fern.platt("matt", PackedVector3Array(q.map(func(p: Vector3) -> Vector3: return p - nn * 0.07)), -nn, DIELE_TIEF)
			fern.balken("matt", pkt.call(i, 3, s), pkt.call(i + 1, 3, s), 0.14, 0.1, RUMPF)
	for x: float in [-0.2, 0.18]:
		fern.balken("matt", Vector3(x * lang, 0.42, -lang * 0.15), Vector3(x * lang, 0.42, lang * 0.15), 0.34, 0.07, DIELE)
	fern.platt("matt", PackedVector3Array([Vector3(-lang * 0.36, 0.1, -0.35), Vector3(lang * 0.36, 0.1, -0.35), Vector3(lang * 0.36, 0.1, 0.35), Vector3(-lang * 0.36, 0.1, 0.35)]), Vector3.UP, DIELE_TIEF)


## Kleiner heller Tempel mit rotem Dach auf den Felsen
func _tempel(hier: Transform3D, g: float, sockel: float) -> void:
	if sockel > 0.0:  # Unterbau aus großen Quadern, damit er über den Dächern steht
		fern.lage = hier
		for k in 4:
			var y0 := -2.0 + k * (sockel + 2.0) / 4.0
			var y1 := -2.0 + (k + 1) * (sockel + 2.0) / 4.0
			for x in 3:
				var v := (0.5 if k % 2 else 0.0) * 2.4
				fern.stein("matt", Vector3(maxf(-4.0, -4.0 + x * 2.67 - v), y0, -5.3), Vector3(minf(4.0, -4.0 + (x + 1) * 2.67 - (v if x < 2 else 0.0)), y1 - 0.02, 5.3), KALKTON[wuerfel(5)], KALKTON[2], 0.03, 0, 0.06)
		for k in 8:
			fern.quader("matt", Vector3(-1.7, -1.0, 5.2), Vector3(1.7, sockel * (8 - k) / 8.0, 5.55 + 0.34 * k), KALKTON[2], PUTZ, 0.02, 0.03)
	fern.lage = hier * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * g), Vector3(0, sockel, 0))
	for k in 3:
		fern.quader("matt", Vector3(-5.6 + 0.4 * k, 0.6 * k, -7.6 + 0.4 * k), Vector3(5.6 - 0.4 * k, 0.6 * k + 0.6, 7.6 - 0.4 * k), KALK[1].lerp(PUTZ, 0.6), PUTZ, 0.02, 0.05)
	fern.quader("matt", Vector3(-2.8, 1.8, -5.2), Vector3(2.8, 7.4, 4.0), KALK[1].lerp(PUTZ, 0.4), PUTZ, 0.02, 0.05)
	for x in 4:
		for z in 6:
			if x in [0, 3] or z in [0, 5]:
				var p := Vector3(-4.2 + x * 2.8, 1.8, -6.2 + z * 2.48)
				fern.rohr("matt", [p, p + Vector3(0, 5.6, 0)], [0.5, 0.4], 8, PUTZ, PUTZ)
	fern.quader("matt", Vector3(-4.9, 7.4, -6.9), Vector3(4.9, 8.4, 6.9), KALK[1].lerp(PUTZ, 0.6), PUTZ, 0.02, 0.05)
	fern.platt("matt", PackedVector3Array([Vector3(-5.1, 8.4, 6.8), Vector3(5.1, 8.4, 6.8), Vector3(0, 10.8, 6.8)]), Vector3.BACK, PUTZ)
	for s: float in [-1.0, 1.0]:
		fern.platt("matt", PackedVector3Array([Vector3(s * 5.4, 8.35, -7.2), Vector3(s * 5.4, 8.35, 7.2), Vector3(0, 11.0, 7.2), Vector3(0, 11.0, -7.2)]), Vector3(s * 0.45, 1, 0).normalized(), ZIEGEL)
	fern.lage = Transform3D.IDENTITY


## Baum am Hang mit runder, dichter Krone
func _baum_fern(o: Vector3, g: float) -> void:
	fern.lage = Transform3D.IDENTITY
	if wuerfel(5) < 2:  # Ölbaum: kurzer krummer Stamm, silbrige runde Krone
		var s := f.z(-0.5, 0.5) * g
		fern.rohr("matt", [o - Vector3(0, 0.3, 0), o + Vector3(s, 0.9 * g, 0.1), o + Vector3(-s * 0.4, 1.9 * g, 0)], [0.36 * g, 0.24 * g, 0.18 * g], 5, HOLZ, HOLZ)
		fern.krone("blatt", o + Vector3(-s * 0.6, 2.7 * g, 0), Vector3(1.9, 1.3, 1.8) * g, 66, 0.62 * g, Color("5d7a4c"), Color("b3bf8a"), -0.35, true)
		return
	var neigung := Vector3(f.z(-0.7, 0.7), 0, f.z(-0.5, 0.5)) * g  # Schirmpinie: hoher Stamm, flacher Schirm
	var h := f.z(4.6, 6.2) * g
	fern.rohr("matt", [o - Vector3(0, 0.3, 0), o + neigung * 0.3 + Vector3(0, h * 0.5, 0), o + neigung + Vector3(0, h, 0)], [0.26 * g, 0.2 * g, 0.14 * g], 5, Color("8a5a3c"), Color("a8714a"))
	fern.krone("blatt", o + neigung + Vector3(0, h + 0.35 * g, 0), Vector3(3.0, 0.95, 2.8) * g, 72, 0.92 * g, Color("2f6a3a"), Color("86ad4a"), -0.1, true)


func _zypresse(o: Vector3, h: float) -> void:
	fern.lage = Transform3D.IDENTITY
	fern.rohr("matt", [o - Vector3(0, 0.4, 0), o + Vector3.UP * h * 0.2], [h * 0.025, h * 0.02], 5, HOLZ, HOLZ)
	fern.krone("blatt", o + Vector3.UP * h * 0.54, Vector3(h * 0.085, h * 0.47, h * 0.085), 42, h * 0.13, Color("20523a"), Color("4f8a48"), -1.6, true)


## Land in Ringen um die Bucht: Sand mit nassem Saum, dahinter Wiese mit Sandflecken, unter den Felsen dunkler Stein
func _gelaende() -> void:
	var r := FastNoiseLite.new()
	r.seed = 3
	r.frequency = 0.05
	var n := 260
	var m := 50
	var wege := GASSEN.map(func(g: Array) -> PackedVector2Array: return PackedVector2Array(g))
	var netz := []
	var weite := []
	for i in n + 1:
		var a := lerpf(LAND_VON, LAND_BIS, float(i) / n)
		var q := schnitt(a)
		var reihe := []
		var weiten := []
		for j in m:  # die 15 Punkte des Schnitts, dazwischen je nach Abstand weitere
			var v := float(j) / (m - 1) * (q.size() - 1)
			var k := mini(int(v), q.size() - 2)
			var d := lerpf(q[k][0], q[k + 1][0], v - k)
			weiten.append(d)
			reihe.append(_ufer(a, d, lerpf(q[k][1], q[k + 1][1], v - k) + (1.4 * r.get_noise_2d(a * 300.0, d * 2.0) * smoothstep(60.0, 90.0, d))))
		netz.append(reihe)
		weite.append(weiten)
	var senk := func(i: int, j: int) -> Vector3:
		var d1: Vector3 = netz[mini(i + 1, n)][j] - netz[maxi(i - 1, 0)][j]
		var d2: Vector3 = netz[i][mini(j + 1, m - 1)] - netz[i][maxi(j - 1, 0)]
		var v := d1.cross(d2).normalized()
		return v if v.y > 0.0 else -v
	var farbe := func(i: int, j: int) -> Color:
		var p: Vector3 = netz[i][j]
		var t := strand(lerpf(LAND_VON, LAND_BIS, float(i) / n))
		var g := r.get_noise_2d(p.x, p.z) + 0.4 * r.get_noise_2d(p.x * 3.1, p.z * 3.1)
		var c := SAND.lerp(WEG, 0.35)
		c = c.lerp(Color("b08d62"), smoothstep(0.55, 0.1, p.y - SEE) * t)  # nasser Sand
		var v := float(j) / (m - 1) * 14.0
		if t > 0.5:  # ausgetretene Gassen und der Platz sind sandig
			var d: float = weite[i][j]
			var hier := Vector2((lerpf(LAND_VON, LAND_BIS, float(i) / n) + 1.5) * (78.0 + d), d)
			var weg := hier.distance_to(PLATZ) - 4.0
			for l: PackedVector2Array in wege:
				weg = minf(weg, _abstand(l, hier))
			g -= 1.1 * smoothstep(3.4, 1.2, weg)
		c.a = clampf(0.5 + lerpf(0.4, lerpf(-0.45, 0.12, smoothstep(4.2, 6.2, v)) + 0.1 * smoothstep(12.0, 13.5, v), t) + g * 1.1, 0.0, 1.0)
		return c
	for i in n:
		var t := strand(lerpf(LAND_VON, LAND_BIS, (i + 0.5) / n))
		for j in m - 1:
			var q := [netz[i][j], netz[i + 1][j], netz[i + 1][j + 1], netz[i][j + 1]]
			if q.all(func(v: Vector3) -> bool: return v.y < SEE - 2.0):
				continue
			var ec := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			var no := ec.map(func(v: Array) -> Vector3: return senk.call(v[0], v[1]))
			if t < 0.02 and j < 16:  # hinter den Blöcken
				fern.tri("matt", q[0], q[1], q[2], no[0], no[1], no[2], KALKTON[3], KALKTON[3], KALKTON[3])
				fern.tri("matt", q[0], q[2], q[3], no[0], no[2], no[3], KALKTON[3], KALKTON[3], KALKTON[3])
				continue
			var fa := ec.map(func(v: Array) -> Color: return farbe.call(v[0], v[1]))
			fern.tri("boden", q[0], q[1], q[2], no[0], no[1], no[2], fa[0], fa[1], fa[2])
			fern.tri("boden", q[0], q[2], q[3], no[0], no[2], no[3], fa[0], fa[2], fa[3])
	_meer(SEE, Vector2(78, 58))



## Schlichter Klotz für die Ferne: fünf Flächen ohne Fasen, oben heller
func _klotz(a: Vector3, b: Vector3, c: Color, oben: Color) -> void:
	var c0 := c.darkened(f.z(0.0, 0.07))
	fern.platt("matt", PackedVector3Array([Vector3(a.x, a.y, b.z), b - Vector3(0, b.y - a.y, 0), b, Vector3(a.x, b.y, b.z)]), Vector3.BACK, c0)
	fern.platt("matt", PackedVector3Array([Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), b, Vector3(a.x, b.y, b.z)]), Vector3.UP, oben)
	for x: Array in [[a.x, -1.0], [b.x, 1.0]]:
		fern.platt("matt", PackedVector3Array([Vector3(x[0], a.y, a.z), Vector3(x[0], a.y, b.z), Vector3(x[0], b.y, b.z), Vector3(x[0], b.y, a.z)]), Vector3(x[1], 0, 0), c0)
