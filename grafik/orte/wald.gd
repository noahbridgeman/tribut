extends Neubild
## Wald: Holzfällerplatz in einem alten etruskischen Hain. Ein Bach mit gedeckter Brücke teilt ihn, zwei Pfade laufen auf
## halber Höhe zu zwei offenen Hütten. Der Grundriss steht in logik/wald_plan.gd, die Kästen entstehen aus denselben Punkten.

const Plan := preload("res://logik/wald_plan.gd")
const Bruchpflaster := preload("res://grafik/bruchpflaster.gd")
const G := Plan.G
const FELS: Array[Color] = [Color("857a70"), Color("b8aa98"), Color("625c74")]
const FELS_KALT: Array[Color] = [Color("76747c"), Color("a5a2a2"), Color("5a586e")]
const FRISCH: Array[Color] = [Color("c7b698"), Color("e2d5ba"), Color("a59a88")]
const FUGE := Color("41384a")
const MOOS := [Color("4f7f36"), Color("9dbb48")]
const TEER := Color("5c3a2a")
const GRAUHOLZ := Color("b09a82")
const HONIG := Color("c99a62")
const MARINE := Color("2b4468")
const ROT_HOLZ := Color("a8492f")
const LEINEN := Color("ead9b4")
const ERDE := Color("b08a5e")
const HALM := [Color("4f7a34"), Color("b5c651")]
const BLICK_VON := Vector3(-28.0, 0.0, -13.0)
const BLICK_BIS := Vector3(28.0, 7.0, 14.0)
## Trampelpfade: Punkte in Metern, Breite
const WEGE := [
	[[-28.5, 0.2], [-23.0, -0.8], [-17.0, -1.2], [-11.0, -2.3], [-6.0, -2.4], [-2.6, -1.4]],
	[[-23.0, -0.8], [-18.0, -4.0], [-13.0, -9.6], [-8.5, -10.6], [-4.0, -11.2]],
	[[-20.0, -1.0], [-17.0, 3.4], [-15.2, 8.2]],
	[[-11.0, -2.3], [-9.6, 5.0], [-5.0, 3.2]],
	[[2.4, 1.6], [6.6, 3.6], [13.0, 1.4], [20.0, 0.4], [28.0, 0.2]],
	[[20.0, 0.4], [18.6, -5.0], [16.0, -7.9]],
	[[15.0, 0.9], [17.4, 6.0], [15.8, 10.6], [9.0, 11.2], [4.6, 12.0]],
	[[6.6, 3.6], [8.0, -3.6], [6.0, -6.0]],
]

var schnitzer: Schnitzer
var _rinde := Color("8f6249")
var _rand := PackedVector2Array(Plan.RAND)


func _init(k: Karte) -> void:
	schnitzer = Schnitzer.new()
	f = schnitzer
	super(k)
	var boden: ShaderMaterial = werk("boden").duplicate()  # satteres, kühleres Grün als auf den sonnigen Karten
	boden.set_shader_parameter("gras", Color("6f8f36"))
	for m in find_children("*boden*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = boden


func _stimmung() -> Dictionary:
	return {"hoch": -27.0, "seite": 150.0, "sonne": "ffd2a0", "kraft": 1.7, "schatten": "9fb6e2", "umlicht": 0.64, "nebel": "c9dce4", "nebel_ab": 12.0, "nebel_bis": 75.0, "nebel_dicht": 0.8,
		"himmel": {"oben": "7fa8cf", "mitte": "c6dce6", "rand": "f4e2cf", "schein": "ffdcae", "bedeckt": 0.2, "wolke_tief": "b4c4d6", "wolke_hell": "fff0e0"}}


static func _v(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _strecke(p: Vector2, a: Vector2, b: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)


static func bach(p: Vector2) -> float:
	var d := INF
	for i in Plan.BACH.size() - 1:
		d = minf(d, _strecke(p, Plan.BACH[i], Plan.BACH[i + 1]))
	return d


func _weg(p: Vector2) -> float:
	var d := INF
	for w: Array in WEGE:
		for i in w.size() - 1:
			d = minf(d, _strecke(p, Vector2(w[i][0], w[i][1]), Vector2(w[i + 1][0], w[i + 1][1])))
	return d


## Abstand zum Rand, innen negativ
func _aussen(p: Vector2) -> float:
	var d := INF
	for i in _rand.size():
		d = minf(d, _strecke(p, _rand[i], _rand[(i + 1) % _rand.size()]))
	return -d if Geometry2D.is_point_in_polygon(p, _rand) else d


## Höhe des Bodens. Draußen steigt er hinter Fels und Zaun an, im Norden bleibt er flach.
func hoehe(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := _aussen(p)
	if d < 0.95:
		return G * smoothstep(0.0, 1.0, (bach(p) - Plan.BETT) / Plan.HANG * 0.8 + 0.1) - 0.03 + 0.022 * sin(x * 1.3) * cos(z * 1.1)
	var nord := smoothstep(-11.0, -12.5, z) * smoothstep(-10.5, -8.5, x) * smoothstep(17.0, 13.2, x)
	var ost := smoothstep(14.8, 17.0, x) * smoothstep(5.0, 3.5, z)
	var stufe := lerpf(lerpf(3.35, 1.9, ost), 0.1, nord)
	var huegel := 0.3 * d * smoothstep(0.0, 9.0, d) * (0.5 + 0.5 * sin(atan2(z, x) * 3.0 + 1.0)) * lerpf(1.0, 0.35, nord)
	return G + stufe + minf(huegel, 14.0) + minf(d, 3.0) * 0.12 + 0.25 * sin(x * 0.4) * cos(z * 0.33) * smoothstep(2.0, 8.0, d)


## Ist hier Waldboden, auf dem etwas wachsen kann?
func _waechst(o: Vector3) -> bool:
	var p := Vector2(o.x, o.z)
	return _weg(p) > 0.8 and bach(p) > 1.2


## Steht hier etwas Festes über dem Waldboden?
func _besetzt(p: Vector2, r := 0.1) -> bool:
	return karte.hoechste(p.x, G + 0.1, p.y, 0.5, r) > G + 0.1


# --- Kästen ---

func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = _b.lage
	var e := 0.001 + (i % 9) * 0.0012
	var g := b - a
	var m := (a + b) * 0.5
	match art:
		"bretterzaun":
			_plankenzaun(a, b)
		"brustwehr":
			_brustwehr(a, b)
		"palisade":
			_sperre(a, b)
		"huettenwand":
			_bruestung(a, b)
		"pfosten":
			_balken_grob(Vector3(m.x, a.y - 0.05, m.z), Vector3(m.x, b.y + 0.03, m.z), g.x * 0.95, g.z * 0.95, 0.01, Vector3.RIGHT)
		"huettenboden":
			_huettensockel(a, b)
		"stufe":
			_bohlen(a + Vector3(0.02, e, 0), b - Vector3(0.02, e, 0), 2, 0.36, GRAUHOLZ.darkened(0.12))
			for s: float in [-1.0, 1.0]:
				_block(Vector3(a.x - 0.02, a.y - 0.16, m.z + s * g.z * 0.36 - 0.05), Vector3(b.x + 0.02, a.y - 0.004, m.z + s * g.z * 0.36 + 0.05), EICHE, EICHE_HELL, 0.015)
		"aussentreppe":
			_glatt("matt", a + Vector3(0.03, 0.0, 0.05), b - Vector3(0.03, 0.1, 0.05), TEER.darkened(0.4), TEER.darkened(0.15), G, b.y)
			_bohlen(Vector3(a.x - 0.03, b.y - 0.09, a.z), b - Vector3(-0.03, e, 0), 2, 0.4, GRAUHOLZ.lerp(HONIG, 0.45))
			for z: float in [a.z + 0.06, b.z - 0.06]:
				_block(Vector3(a.x + 0.02, a.y, z - 0.05), Vector3(b.x - 0.02, b.y - 0.1, z + 0.05), EICHE.lightened(f.z(0, 0.1)), EICHE_HELL, 0.015)
		"stamm":
			_stamm(Vector3(a.x, b.y - 0.23, m.z - 0.2), b.x, 0.225)
			_stamm(Vector3(a.x + 0.1, b.y - 0.22, m.z + 0.21), b.x + 0.12, 0.215)
			for x: float in [a.x + 0.5, b.x - 0.6]:
				f.rohr("matt", [Vector3(x, b.y - 0.2, a.z - 0.06), Vector3(x, b.y + 0.02, m.z - 0.2), Vector3(x, b.y - 0.02, m.z), Vector3(x, b.y + 0.02, m.z + 0.2), Vector3(x, b.y - 0.2, b.z + 0.06)], [0.025, 0.025, 0.025, 0.025, 0.025], 5, HONIG, HONIG)
		"planke":
			_bohlen(a + Vector3(0, e, 0.02), b - Vector3(0, e, 0.02), 2, 0.34, GRAUHOLZ.lerp(HONIG, 0.3))
			for z: float in [-0.75, 0.0, 0.75]:
				_balken_grob(Vector3(a.x + 0.05, a.y - 0.09, m.z + z), Vector3(b.x - 0.05, a.y - 0.09, m.z + z), 0.16, 0.18)
		"schwelle":
			_schwelle(a, b)
		"bruecke":
			_brueckenwand(a, b)
		"brueckentor":
			_torfluegel(a, b)
		"schuppen":
			_schuppen(a, b)
		"wagen":
			_ochsenkarren(a, b, i)
		"altar":
			_altar(a, b)
		"stammstapel":
			_stammstapel(a, b)
		"baum":
			var g0 := g.x / 0.6
			_waldbaum(f, Vector3(m.x, _fuss(m), m.z), g0, i)
		"stumpf":
			_stumpf(m, g.x * 0.5, b.y)
		"crate":
			_kiste_holz(a, b)
		"tisch":
			_werktisch(a, b)
	f.lage = Transform3D.IDENTITY


func _fuss(m: Vector3) -> float:
	for q: Array in [[Plan.PFAD_N, Plan.P], [Plan.PFAD_S, Plan.P]]:
		if Geometry2D.is_point_in_polygon(Vector2(m.x, m.z), PackedVector2Array(q[0])):
			return q[1]
	return G


## Dunkles Brett hinter den Bohlen, damit durch keine Fuge Licht fällt
func _dicht(a: Vector3, b: Vector3, c: Color) -> void:
	_glatt("matt", a, b, c.darkened(0.5), c.darkened(0.45))


## Verwittertes Brett: grau, dazwischen einzelne neuere
func _brettton(neu := 0.22) -> Color:
	var c := GRAUHOLZ.darkened(f.z(0.0, 0.22)).lerp(Color("8d8474"), f.z(0.0, 0.5))
	return c.lerp(HONIG, f.z(0.4, 0.8)) if f.wuerfel.randf() < neu else c


## Stehende, ungleich hohe Bohlen mit Riegeln dahinter. Der Kasten reicht bis zum Boden.
func _plankenzaun(a: Vector3, b: Vector3) -> void:
	_dicht(Vector3(a.x + 0.01, G - 0.15, a.z + 0.165), Vector3(b.x - 0.01, b.y - 0.14, a.z + 0.195), GRAUHOLZ)
	var x := a.x
	while x < b.x - 0.02:
		var w := minf(f.z(0.24, 0.42), b.x - x)
		if b.x - x - w < 0.12:
			w = b.x - x
		var c := _brettton(0.15)
		_block(Vector3(x + 0.006, G - 0.15, a.z + 0.2 + f.z(0, 0.03)), Vector3(x + w - 0.006, b.y + f.z(-0.12, 0.16), b.z - f.z(0.02, 0.06)), c, c.lightened(0.14), 0.018)
		x += w
	for y: float in [G + 0.45, G + 1.6]:
		_balken_grob(Vector3(a.x + 0.05, y, b.z + 0.01), Vector3(b.x - 0.05, y + f.z(-0.05, 0.05), b.z + 0.01), 0.09, 0.15)
	for x1: float in [a.x + 0.15, b.x - 0.15]:
		_balken_grob(Vector3(x1, G - 0.2, b.z + 0.03), Vector3(x1 + f.z(-0.04, 0.04), b.y + 0.18, b.z + 0.03), 0.17, 0.17, 0.0, Vector3.RIGHT)


## Brustwehr am Pfad: drei dicke, liegende Bohlen zwischen Pfosten
func _brustwehr(a: Vector3, b: Vector3) -> void:
	_dicht(Vector3(a.x + 0.02, a.y - 0.14, (a.z + b.z) * 0.5 - 0.012), Vector3(b.x - 0.07, b.y - 0.03, (a.z + b.z) * 0.5 + 0.012), GRAUHOLZ)
	var y := a.y + 0.02
	while y < b.y - 0.05:
		var h := minf(f.z(0.25, 0.34), b.y - y)
		if b.y - y - h < 0.12:
			h = b.y - y
		var c := _brettton()
		_block(Vector3(a.x + f.z(0, 0.06), y, a.z + 0.03), Vector3(b.x - f.z(0, 0.06), y + h - 0.012, b.z - 0.03 + f.z(-0.012, 0.012)), c, c.lightened(0.15), 0.02)
		y += h
	var n := maxi(1, roundi((b.x - a.x) / 1.7))
	for k in n + 1:
		var x := lerpf(a.x + 0.09, b.x - 0.09, float(k) / n)
		for z: float in [a.z - 0.02, b.z + 0.02]:
			_balken_grob(Vector3(x, a.y - 0.5 if z > 0.0 else a.y, z), Vector3(x + f.z(-0.02, 0.02), b.y + f.z(0.0, 0.1), z), 0.13, 0.1, 0.0, Vector3.RIGHT)


func _sperre(a: Vector3, b: Vector3) -> void:
	_brustwehr(Vector3(a.x, a.y - 0.1, a.z + 0.02), Vector3(b.x, b.y, b.z - 0.02))
	f.lage = _b.lage
	for x: float in [a.x + 0.25, b.x - 0.25]:
		_farn(_b.lage * Vector3(x, a.y, b.z + 0.2), 0.42)
	f.lage = _b.lage


func _bruestung(a: Vector3, b: Vector3) -> void:
	var laengs := 0 if b.x - a.x > b.z - a.z else 2
	var alt := f.lage
	if laengs == 2:
		var m := (a + b) * 0.5
		var h := (b - a) * 0.5
		f.lage = alt * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(m.x, 0, m.z))
		a = Vector3(-h.z, a.y, -h.x)
		b = Vector3(h.z, b.y, h.x)
	_dicht(Vector3(a.x + 0.03, a.y, (a.z + b.z) * 0.5 - 0.012), Vector3(b.x - 0.03, b.y - 0.1, (a.z + b.z) * 0.5 + 0.012), GRAUHOLZ)
	var y := a.y
	var hoch := b.y - 0.1
	while y < hoch - 0.03:
		var h := minf(f.z(0.2, 0.3), hoch - y)
		if hoch - y - h < 0.1:
			h = hoch - y
		var c := _brettton(0.35)
		_block(Vector3(a.x + f.z(0, 0.02), y, a.z + 0.03), Vector3(b.x - f.z(0, 0.02), y + h - 0.01, b.z - 0.03 + f.z(-0.012, 0.012)), c, c.lightened(0.14), 0.016)
		y += h
	_balken_grob(Vector3(a.x, b.y - 0.05, 0.5 * (a.z + b.z)), Vector3(b.x, b.y - 0.05, 0.5 * (a.z + b.z)), 0.2, 0.1)
	f.lage = alt


## Unterbau einer Hütte: liegende Stämme an den Ecken verkämmt, darauf Dielen
func _huettensockel(a: Vector3, b: Vector3) -> void:
	_glatt("matt", a + Vector3(0.12, 0, 0.12), b - Vector3(0.12, 0.1, 0.12), TEER.darkened(0.55), TEER.darkened(0.4), 0.0, b.y)
	_dielen(Vector3(a.x, b.y - 0.09, a.z), Vector3(b.x, b.y - 0.002, b.z))
	var ecken := [[Vector3(a.x, 0, b.z), 0.0, b.x - a.x], [Vector3(b.x, 0, b.z), PI * 0.5, b.z - a.z], [Vector3(b.x, 0, a.z), PI, b.x - a.x], [Vector3(a.x, 0, a.z), -PI * 0.5, b.z - a.z]]
	for s in 4:
		if s == (2 if a.z < 0.0 else 0):
			continue  # Rückseite an der Grenze
		var e: Array = ecken[s]
		f.lage = Transform3D(Basis(Vector3.UP, e[1]), e[0])
		var ab := G - 0.1
		var mitte: Vector3 = f.lage * Vector3(float(e[2]) * 0.5, 0, 0.3)
		if bach(Vector2(mitte.x, mitte.z)) < 2.4:
			ab = -0.1
		var y := ab
		while y < b.y - 0.14:
			var h := minf(f.z(0.3, 0.4), b.y - 0.09 - y)
			if b.y - 0.09 - y - h < 0.16:
				h = b.y - 0.09 - y
			var c := EICHE.lerp(GRAUHOLZ, f.z(0.35, 0.75))
			_rundbohle(Vector3(-f.z(0.06, 0.16), y, -0.13), Vector3(float(e[2]) + f.z(0.06, 0.16), y + h - 0.012, 0.0 + f.z(-0.02, 0.015)), c)
			y += h
	f.lage = Transform3D.IDENTITY


## Halbrunder Stamm als Wandbohle: flach nach hinten, gewölbt nach vorn (+z)
func _rundbohle(a: Vector3, b: Vector3, c: Color) -> void:
	var h := b.y - a.y
	var n := maxi(2, roundi((b.x - a.x) / 0.9))
	var profil := [Vector2(0.0, 0.0), Vector2(0.14, 0.7), Vector2(0.38, 1.0), Vector2(0.66, 0.98), Vector2(0.88, 0.62), Vector2(1.0, 0.0)]
	var ph := f.z(0, 6)
	var toene := profil.map(func(_p: Vector2) -> Color: return c.darkened(f.z(0.0, 0.13)))
	for i in n:
		var x0 := lerpf(a.x, b.x, float(i) / n)
		var x1 := lerpf(a.x, b.x, float(i + 1) / n)
		for k in profil.size() - 1:
			var p: Vector2 = profil[k]
			var q: Vector2 = profil[k + 1]
			var s0 := 0.014 * sin(x0 * 2.1 + ph)
			var s1 := 0.014 * sin(x1 * 2.1 + ph)
			var t := b.z - a.z
			var v := [Vector3(x0, a.y + h * p.x, a.z + t * p.y + s0 * p.y), Vector3(x1, a.y + h * p.x, a.z + t * p.y + s1 * p.y), Vector3(x1, a.y + h * q.x, a.z + t * q.y + s1 * q.y), Vector3(x0, a.y + h * q.x, a.z + t * q.y + s0 * q.y)]
			var nn := Vector3(0, -(q.y - p.y) * t, (q.x - p.x) * h).normalized()
			f.platt("matt", PackedVector3Array(v), nn, (toene[k] as Color).lightened(0.12 if nn.y > 0.4 else 0.0))
	for s: float in [-1.0, 1.0]:
		var x := a.x if s < 0.0 else b.x
		f.platt("matt", PackedVector3Array(profil.map(func(p: Vector2) -> Vector3: return Vector3(x, a.y + h * p.x, a.z + (b.z - a.z) * p.y))), Vector3(s, 0, 0), HONIG.lightened(0.1))


func _dielen(a: Vector3, b: Vector3) -> void:
	schnitzer.art = "brett"
	var x := a.x
	while x < b.x - 0.02:
		var w := minf(f.z(0.3, 0.44), b.x - x)
		if b.x - x - w < 0.15:
			w = b.x - x
		var teil := f.z(0.35, 0.65)
		for q: Array in [[0.0, teil], [teil, 1.0]]:
			var c := GRAUHOLZ.lerp(HONIG, f.z(0.15, 0.6)).darkened(f.z(0, 0.12))
			_block(Vector3(x + 0.006, a.y, lerpf(a.z, b.z, q[0]) + 0.005), Vector3(x + w - 0.006, b.y - f.z(0, 0.012), lerpf(a.z, b.z, q[1]) - 0.005), c, c.lightened(0.08), 0.012)
		x += w
	schnitzer.art = ""


# --- Brücke, Schuppen, Karren ---

## Eingang der Brücke: breite Trittsteine auf halber Höhe, dahinter das gemauerte Auflager, auf dem die Balken liegen
func _schwelle(a: Vector3, b: Vector3) -> void:
	var hin := f.lage
	var m := (a + b) * 0.5
	# x zeigt immer von der Brücke weg
	var weg := 1.0 if (hin * m - _brueckenmitte()).dot(hin.basis.x) > 0.0 else -1.0
	f.lage = hin * Transform3D(Basis(Vector3.UP, 0.0 if weg > 0.0 else PI), Vector3(m.x, 0, m.z))
	var h := (b - a) * 0.5
	schnitzer.art = "block"
	for reihe: Array in [[0.35, 0.88, 3], [0.89, 1.44, 4]]:  # Auflager unter dem Brückenende
		var z := -h.z - 0.16
		var ende := h.z + 0.16
		for k in int(reihe[2]):
			var w := (ende - z) / (int(reihe[2]) - k) * (f.z(0.85, 1.15) if k < int(reihe[2]) - 1 else 1.0)
			var c := FELS[1].lerp(FELS[0], f.z(0.1, 0.8))
			f.stein("matt", Vector3(-h.x - 0.36, reihe[0], z + 0.006), Vector3(-h.x - 0.01 + f.z(-0.015, 0.0), reihe[1], z + w - 0.006), c, c.lightened(0.1), 0.02, 2, 0.03)
			z += w
	var z := -h.z
	for k in 3:  # Trittsteine
		var w := (h.z - z) / (3 - k) * (f.z(0.8, 1.2) if k < 2 else 1.0)
		var c := Color("a3968a").lerp(Color("d8c3a0"), f.z(0.3, 0.9))
		f.stein("matt", Vector3(-h.x + 0.004, 0.95, z + 0.008), Vector3(h.x + f.z(-0.05, 0.04), b.y + f.z(-0.008, 0.004), z + w - 0.008), c, c.lerp(MOOS[1], f.z(0.0, 0.25)), 0.02, 3, 0.03)
		z += w
	schnitzer.art = ""
	var welt := f.lage
	f.lage = Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:  # Gras in den Winkeln
		for k in 5:
			var o := welt * Vector3(f.z(-h.x, h.x + 0.1), 0, s * (h.z + f.z(0.06, 0.2)))
			f.grasbueschel("blatt", Vector3(o.x, hoehe(o.x, o.z) - 0.02, o.z), 6, f.z(0.14, 0.26), 0.1, HALM[0], HALM[1])
	# Davor liegen Platten in der Erde, nach außen immer lockerer
	var um := PackedVector2Array([Vector2(h.x + 0.04, -1.0), Vector2(h.x + 0.5, -1.25), Vector2(h.x + 1.3, -1.2), Vector2(h.x + 2.0, -0.7), Vector2(h.x + 2.25, 0.1), Vector2(h.x + 1.9, 0.85), Vector2(h.x + 1.2, 1.25), Vector2(h.x + 0.5, 1.25), Vector2(h.x + 0.04, 1.0)])
	_pflaster(um, G + 0.012, 0.21, false, welt)
	f.lage = hin



## Geschlossene Seitenwand der gedeckten Brücke: rot gestrichene Bohlen im Fachwerk
func _brueckenwand(a: Vector3, b: Vector3) -> void:
	var m := (a.z + b.z) * 0.5
	_dicht(Vector3(a.x + 0.01, a.y - 0.1, m - 0.016), Vector3(b.x - 0.01, b.y, m + 0.016), ROT_HOLZ)
	var x := a.x
	while x < b.x - 0.02:
		var w := minf(f.z(0.26, 0.4), b.x - x)
		if b.x - x - w < 0.13:
			w = b.x - x
		var c := ROT_HOLZ.darkened(f.z(0.0, 0.2)).lerp(GRAUHOLZ, f.z(0.05, 0.35) if f.wuerfel.randf() < 0.75 else f.z(0.45, 0.7))
		_block(Vector3(x + 0.005, a.y - f.z(0.12, 0.26), m - 0.03), Vector3(x + w - 0.005, b.y, m + 0.03 + f.z(-0.008, 0.008)), c, c.lightened(0.12), 0.014)
		x += w
	for s: float in [-1.0, 1.0]:
		var z := m + s * 0.055
		var c0 := 0.09
		for y: float in [a.y + 0.08, b.y - 0.09]:
			_balken_grob(Vector3(a.x, y, z), Vector3(b.x, y, z), c0, 0.17)
		for k in 4:
			var u := lerpf(a.x + 0.08, b.x - 0.08, k / 3.0)
			_balken_grob(Vector3(u, a.y, z), Vector3(u, b.y, z), 0.15, c0 + 0.01, 0.0, Vector3.RIGHT)
			if k < 3:
				var u1 := lerpf(a.x + 0.08, b.x - 0.08, (k + 1) / 3.0)
				var hin := k % 2 == 0
				_balken_grob(Vector3(u + 0.08, a.y + 0.2 if hin else b.y - 0.2, z), Vector3(u1 - 0.08, b.y - 0.2 if hin else a.y + 0.2, z), 0.07, 0.13)


func _brueckenmitte() -> Vector3:
	return Vector3(-0.032, 0, -0.018)


func _torfluegel(a: Vector3, b: Vector3) -> void:
	var c := ROT_HOLZ.lerp(GRAUHOLZ, 0.25)
	var n := 3
	var d := (Vector2(120, 68) / 137.93)
	var br := Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), _brueckenmitte())
	var best := INF
	var luecke := 0.0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var e: Vector3 = f.lage.affine_inverse() * (br * Vector3(sx * 2.5, 0, sz * 1.06))
			var fern_ := maxf(a.x - e.x, e.x - b.x)
			if Vector2(e.x - clampf(e.x, a.x, b.x), e.z - (a.z + b.z) * 0.5).length() < best:
				best = Vector2(e.x - clampf(e.x, a.x, b.x), e.z - (a.z + b.z) * 0.5).length()
				luecke = clampf(fern_, 0.0, 0.4) * (-1.0 if e.x < a.x else 1.0)
	if luecke < 0.0:
		a.x += luecke
	else:
		b.x += luecke
	_dicht(Vector3(a.x + 0.01, a.y + 0.2, (a.z + b.z) * 0.5 - 0.014), Vector3(b.x - 0.01, b.y - 0.1, (a.z + b.z) * 0.5 + 0.014), c)
	for k in n:
		var t := c.darkened(f.z(0, 0.18))
		_block(Vector3(lerpf(a.x, b.x, float(k) / n) + 0.005, a.y + 0.14 + f.z(0, 0.05), a.z + 0.015), Vector3(lerpf(a.x, b.x, (k + 1.0) / n) - 0.005, b.y - f.z(0, 0.08), b.z - 0.015), t, t.lightened(0.12), 0.014)
	for z: float in [a.z - 0.005, b.z + 0.005]:
		for y: float in [a.y + 0.5, b.y - 0.45]:
			_balken_grob(Vector3(a.x + 0.05, y, z), Vector3(b.x - 0.05, y, z), 0.06, 0.15)
		_balken_grob(Vector3(a.x + 0.1, a.y + 0.58, z), Vector3(b.x - 0.1, b.y - 0.53, z), 0.05, 0.12)


func _brueckendach() -> void:
	var d := (Vector2(120, 68) / 137.93)
	f.lage = Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), _brueckenmitte())
	for x: float in [-2.45, -0.8, 0.8, 2.45]:
		_balken_grob(Vector3(x, 3.93, -1.2), Vector3(x, 3.93, 1.2), 0.15, 0.17)
		for s: float in [-1.0, 1.0]:
			_balken_grob(Vector3(x, 3.95, s * 1.28), Vector3(x, 4.56, 0.0), 0.12, 0.12)
		_balken_grob(Vector3(x, 3.95, 0), Vector3(x, 4.56, 0), 0.12, 0.12, 0.0, Vector3.RIGHT)
	for s: float in [-1.0, 1.0]:
		_schindeln(Vector3(-2.85 * s, 3.92, s * 1.46), Vector3(2.85 * s, 3.92, s * 1.46), Vector3(0, 0.78, -s * 1.46), 0.3)
		# Wand schließt oben bis unter die Schindeln
		var u := -2.58
		while u < 2.57:
			var w := minf(f.z(0.3, 0.46), 2.58 - u)
			if 2.58 - u - w < 0.15:
				w = 2.58 - u
			var c := ROT_HOLZ.darkened(f.z(0.05, 0.22))
			_block(Vector3(u, 3.86, s * 1.06 - 0.028), Vector3(u + w, 4.145, s * 1.06 + 0.028), c, c.lightened(0.1), 0.01)
			u += w
	for s: float in [-1.0, 1.0]:  # Giebel: stehende Bretter bis ins Dach
		var n := 9
		for k in n:
			var z0 := lerpf(-1.22, 1.22, float(k) / n)
			var z1 := lerpf(-1.22, 1.22, (k + 1.0) / n)
			var c := ROT_HOLZ.darkened(f.z(0.0, 0.2))
			var dach := func(z: float) -> float: return 3.925 + 0.78 * (1.0 - absf(z) / 1.46)
			for q: Array in [[2.62, 1.0], [2.585, -1.0]]:
				var um := [Vector3(s * q[0], 3.85, z0), Vector3(s * q[0], 3.85, z1), Vector3(s * q[0], dach.call(z1), z1)]
				if z0 < 0.0 and z1 > 0.0:
					um.append(Vector3(s * q[0], dach.call(0.0), 0.0))
				um.append(Vector3(s * q[0], dach.call(z0), z0))
				f.platt("matt", PackedVector3Array(um), Vector3(s * q[1], 0, 0), c)
		f.platt("matt", PackedVector3Array([Vector3(s * 2.585, 3.85, -1.22), Vector3(s * 2.585, 3.85, 1.22), Vector3(s * 2.62, 3.85, 1.22), Vector3(s * 2.62, 3.85, -1.22)]), Vector3.DOWN, ROT_HOLZ.darkened(0.3))
		_balken_grob(Vector3(s * 2.64, 3.9, -1.24), Vector3(s * 2.64, 3.9, 1.24), 0.09, 0.15)
	f.balken("matt", Vector3(-2.88, 4.75, 0), Vector3(2.88, 4.75, 0), 0.2, 0.1, EICHE_HELL, Vector3.UP, 0.03)
	_b.lage = f.lage
	_decke(Vector3(-2.5, 3.9, -1.1), Vector3(2.5, 4.2, 1.1))
	_haengelampe(Vector3(0.0, 3.86, 0.0), 0.45)
	_b.lage = Transform3D.IDENTITY
	f.lage = Transform3D.IDENTITY


## Dachfläche aus ungleichen Holzschindeln. a, b: Traufe, t: Weg bis zum First
func _schindeln(a: Vector3, b: Vector3, t: Vector3, moosig := 0.25, ton := Color("8f6b52")) -> void:
	var alt := f.lage
	var x := (b - a).normalized()
	var auf := t.normalized()
	var n := x.cross(auf).normalized()
	if n.y < 0.0:
		n = -n
		x = -x
		var h := a
		a = b
		b = h
	f.lage = alt * Transform3D(Basis(x, n, x.cross(n)), a)  # y nach oben aus der Fläche, -z zum First
	var l := a.distance_to(b)
	var tief := t.length()
	_glatt("matt", Vector3(0.02, -0.03, -tief), Vector3(l - 0.02, 0.0, 0.0), EICHE.lightened(0.08), EICHE.lightened(0.08))
	var reihen := maxi(2, roundi(tief / 0.42))
	for r in reihen:
		var u := 0.0
		var z0 := -tief * r / reihen + 0.06
		var z1 := -minf(tief * (r + 1.18) / reihen, tief)
		while u < l - 0.02:
			var w := minf(f.z(0.26, 0.52), l - u)
			if l - u - w < 0.16:
				w = l - u
			var c := ton.lerp(GRAUHOLZ, f.z(0.0, 0.45)).darkened(f.z(0, 0.16))
			if f.wuerfel.randf() < moosig:
				c = c.lerp(MOOS[0], f.z(0.3, 0.65))
			var v := f.z(-0.05, 0.06)
			var dick := f.z(0.045, 0.07)
			var p := [Vector3(u + 0.005, 0.03, z0 + v), Vector3(u + w - 0.005, 0.03, z0 + v + f.z(-0.02, 0.02)), Vector3(u + w - 0.005, 0.002, z1), Vector3(u + 0.005, 0.002, z1)]
			var o := p.map(func(q: Vector3) -> Vector3: return q + Vector3(0, dick, 0))
			var fl := [PackedVector3Array(p), PackedVector3Array(o)]
			for k in 4:
				fl.append(PackedVector3Array([p[k], p[(k + 1) % 4], o[(k + 1) % 4], o[k]]))
			f.koerper("matt", fl, 0.012, c, c.lightened(0.08), 0.03)
			u += w
	f.lage = alt


## Geräteschuppen der Holzfäller: marineblaue Bohlen, flaches Schindeldach
func _schuppen(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	var hin := f.lage * Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
	_glatt("matt", a + Vector3(0.085, 0, 0.085), b - Vector3(0.085, 0.13, 0.085), MARINE.darkened(0.6), MARINE.darkened(0.5))
	for s in 4:
		var l := h.x if s % 2 == 0 else h.z
		var t := h.z if s % 2 == 0 else h.x
		f.lage = hin * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3.ZERO)
		var x := -l
		while x < l - 0.02:
			var w := minf(f.z(0.24, 0.4), l - x)
			if l - x - w < 0.12:
				w = l - x
			var c := MARINE.lightened(f.z(0.0, 0.12)).lerp(GRAUHOLZ, f.z(0.0, 0.18) if f.wuerfel.randf() < 0.8 else f.z(0.35, 0.6))
			_block(Vector3(x + 0.005, G - 0.05 + f.z(0, 0.08), t - 0.09), Vector3(x + w - 0.005, b.y - 0.12, t - 0.03 + f.z(-0.01, 0.012)), c, c.lightened(0.14), 0.014)
			x += w
		for y: float in [G + 0.18, b.y - 0.28]:
			_balken_grob(Vector3(-l + 0.05, y, t - 0.02), Vector3(l - 0.05, y, t - 0.02), 0.07, 0.16)
		for x1: float in [-l + 0.06, l - 0.06]:
			_balken_grob(Vector3(x1, G - 0.05, t - 0.04), Vector3(x1, b.y - 0.1, t - 0.04), 0.14, 0.1, 0.0, Vector3.RIGHT)
		if s == 1:  # Tür an der Stirnseite
			for k in 3:
				_block(Vector3(-0.45 + k * 0.3, G + 0.05, t - 0.03), Vector3(-0.155 + k * 0.3, G + 1.95, t + 0.02), MARINE.darkened(0.2), MARINE, 0.015)
			for y: float in [G + 0.4, G + 1.6]:
				_block(Vector3(-0.43, y, t + 0.018), Vector3(0.4, y + 0.09, t + 0.04), EISEN, EISEN.lightened(0.25), 0.012)
	f.lage = hin
	# Zwickel zwischen Wand und schrägem Dach
	var dach := func(z: float) -> float: return b.y - 0.165 + 0.3 * (h.z + 0.14 - z) / (h.z * 2.0 + 0.28)
	for s: float in [-1.0, 1.0]:
		for k in 6:
			var z0 := lerpf(-h.z + 0.03, h.z - 0.03, k / 6.0)
			var z1 := lerpf(-h.z + 0.03, h.z - 0.03, (k + 1) / 6.0)
			var c := MARINE.lightened(f.z(0.0, 0.12))
			var x := s * (h.x - 0.055)
			f.platt("matt", PackedVector3Array([Vector3(x, b.y - 0.3, z0), Vector3(x, b.y - 0.3, z1), Vector3(x, dach.call(z1), z1), Vector3(x, dach.call(z0), z0)]), Vector3(s, 0, 0), c)
	var hz := -h.z + 0.055
	f.platt("matt", PackedVector3Array([Vector3(-h.x + 0.03, b.y - 0.3, hz), Vector3(h.x - 0.03, b.y - 0.3, hz), Vector3(h.x - 0.03, dach.call(hz), hz), Vector3(-h.x + 0.03, dach.call(hz), hz)]), Vector3.FORWARD, MARINE.lightened(0.05))
	_balken_grob(Vector3(-h.x + 0.02, b.y + 0.02, hz - 0.03), Vector3(h.x - 0.02, b.y + 0.02, hz - 0.03), 0.07, 0.13)
	_schindeln(Vector3(-h.x - 0.16, b.y - 0.16, h.z + 0.14), Vector3(h.x + 0.16, b.y - 0.16, h.z + 0.14), Vector3(0, 0.3, -h.z * 2.0 - 0.28), 0.4)
	for x: float in [-h.x * 0.6, h.x * 0.35]:  # Beil und Säge am Holz
		f.balken("matt", Vector3(x, G + 0.95, h.z + 0.02), Vector3(x + 0.12, G + 1.65, h.z + 0.02), 0.045, 0.04, HONIG, Vector3.BACK)
		_block(Vector3(x - 0.02, G + 1.5, h.z), Vector3(x + 0.26, G + 1.64, h.z + 0.035), EISEN.lightened(0.15), EISEN.lightened(0.35), 0.012)


## Ochsenkarren mit gebrochener Achse, halb im Farn
func _ochsenkarren(a: Vector3, b: Vector3, nr: int) -> void:
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	var hin := f.lage
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(m.x, a.y, m.z))
	var oben := b.y - a.y
	var holz := EICHE.lerp(HONIG, 0.3) if nr % 2 else GRAUHOLZ.darkened(0.12)
	_glatt("matt", Vector3(-h.x + 0.12, 0.0, -h.z + 0.14), Vector3(h.x - 0.12, 0.6, h.z - 0.14), TEER.darkened(0.55), TEER.darkened(0.45))
	for s: float in [-1.0, 1.0]:
		var y := 0.13
		for k in 3:
			var c := holz.darkened(f.z(0, 0.16))
			_block(Vector3(-h.x + 0.04, y, s * (h.z - 0.13) - 0.035), Vector3(h.x - 0.04, y + 0.29, s * (h.z - 0.13) + 0.035), c, c.lightened(0.14), 0.016)
			y += 0.3
		for x: float in [-h.x + 0.12, 0.0, h.x - 0.12]:
			_balken_grob(Vector3(x, 0.3, s * (h.z - 0.07)), Vector3(x, 1.12, s * (h.z - 0.07)), 0.11, 0.09, 0.0, Vector3.RIGHT)
		_rolle(Vector3(-h.x * 0.42, 0.5, s * (h.z - 0.03)), 0.55, 0.11)
		if s > 0.0:
			_rolle(Vector3(h.x * 0.5, 0.5, s * (h.z - 0.03)), 0.55, 0.11)
	for s: float in [-1.0, 1.0]:
		var c := holz.darkened(f.z(0, 0.1))
		_block(Vector3(s * (h.x - 0.06) - 0.035, 0.15, -h.z + 0.12), Vector3(s * (h.x - 0.06) + 0.035, 1.0, h.z - 0.12), c, c.lightened(0.14), 0.016)
	f.lage = hin * Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(m.x + h.x * 0.5, a.y + 0.12, m.z - h.z - 0.1))  # das abgefallene Rad
	_rolle(Vector3(0, 0.35, 0), 0.5, 0.11)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(m.x, a.y, m.z))
	if nr % 2:  # Brennholz
		for r in 2:
			for k in 5 - r:
				var z := (k - (4 - r) * 0.5) * 0.24
				_stamm(Vector3(-h.x + 0.15 + f.z(0, 0.15), 1.02 + r * 0.2, z), h.x - 0.15 - f.z(0, 0.2), 0.115)
	else:  # Fässer und Säcke unter Leinen
		for x: float in [-h.x * 0.62, -h.x * 0.05]:
			_holzfass(Transform3D(Basis.IDENTITY, Vector3(x, 0.52, 0)))
		for q: Vector3 in [Vector3(h.x * 0.45, 1.12, -0.22), Vector3(h.x * 0.6, 1.14, 0.25), Vector3(h.x * 0.8, 1.1, -0.1)]:
			_sack(q, 0.3)
		_glatt("matt", Vector3(-h.x + 0.1, 0.55, -h.z + 0.15), Vector3(h.x - 0.1, 0.88, h.z - 0.15), holz.darkened(0.4), holz.darkened(0.3))
	f.lage = hin


func _sack(o: Vector3, g: float) -> void:
	var c := LEINEN.darkened(f.z(0.05, 0.2))
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, f.z(0, TAU)).scaled(Vector3(1.0, 0.85, 0.75)), o)
	f.dreh("matt", [Vector2(0.0, -g), Vector2(g * 0.8, -g * 0.85), Vector2(g * 1.05, -g * 0.2), Vector2(g * 0.85, g * 0.5), Vector2(g * 0.25, g * 0.85), Vector2(g * 0.3, g * 1.1), Vector2(0.0, g * 1.05)], 9, [c.darkened(0.1), c, c, c.lightened(0.06), HONIG, c])
	f.lage = alt


## Bemooster Opferstein: zwei Stufen, ein mächtiger Block, darauf Schale und Zweige
func _altar(a: Vector3, b: Vector3) -> void:
	schnitzer.art = "block"
	var c := FELS[1].lerp(FRISCH[1], 0.35)
	f.stein("matt", Vector3(a.x, a.y - 0.1, a.z), Vector3(b.x, a.y + 0.24, b.z), c.darkened(0.08), MOOS[0].lerp(c, 0.55), 0.03, 4, 0.04)
	f.stein("matt", Vector3(a.x + 0.2, a.y + 0.245, a.z + 0.24), Vector3(b.x - 0.2, a.y + 0.84, lerpf(a.z, b.z, 0.56) - 0.006), c, c.lightened(0.1), 0.02, 2, 0.035)
	f.stein("matt", Vector3(a.x + 0.2, a.y + 0.245, lerpf(a.z, b.z, 0.56) + 0.006), Vector3(b.x - 0.2, a.y + 0.84, b.z - 0.24), c.darkened(0.05), c, 0.02, 2, 0.035)
	f.stein("matt", Vector3(a.x + 0.05, a.y + 0.845, a.z + 0.06), Vector3(b.x - 0.05, b.y + 0.01, b.z - 0.06), c.lightened(0.05), MOOS[0].lerp(c, 0.45), 0.02, 5, 0.04)
	schnitzer.art = ""
	var m := (a + b) * 0.5
	f.lage = Transform3D(Basis.IDENTITY, Vector3(m.x, b.y + 0.005, m.z - 0.9))
	f.dreh("matt", [Vector2(0.09, 0), Vector2(0.07, 0.05), Vector2(0.24, 0.14), Vector2(0.27, 0.18), Vector2(0.22, 0.17), Vector2(0.0, 0.1)], 12, [Color("b06a45")])
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(b.x - 0.02, 0, m.z + 0.7))
	_ranke([Vector3(-0.6, b.y, 0), Vector3(-0.1, b.y - 0.1, 0.02), Vector3(0.1, b.y - 0.6, 0.02)], 0.2, EFEU, 7.0)
	f.lage = Transform3D.IDENTITY


func _stammstapel(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(m.x, a.y, m.z))
	_glatt("matt", Vector3(-h.z + 0.3, 0, -h.x + 0.2), Vector3(h.z - 0.3, h.y * 1.5, h.x - 0.2), TEER.darkened(0.5), TEER.darkened(0.45))
	var r := h.x / 3.0
	for lage_ in 3:
		var n := 3 - lage_ % 2
		for k in n:
			_stamm(Vector3(-h.z + f.z(0, 0.15), r + lage_ * r * 1.74, (k - (n - 1) * 0.5) * r * 2.0), h.z - f.z(0, 0.15), r * 0.99)
	for x: float in [-h.z * 0.6, h.z * 0.6]:
		for z: float in [-h.x - 0.02, h.x + 0.02]:
			_balken_grob(Vector3(x, -0.1, z), Vector3(x, h.y * 2.0 + 0.12, z), 0.1, 0.1, 0.0, Vector3.RIGHT)
	f.lage = Transform3D.IDENTITY


## Baumstumpf mit Wurzeln und Jahresringen
func _stumpf(m: Vector3, r: float, oben: float) -> void:
	var fuss := hoehe(m.x, m.z)
	var h := oben - fuss
	var rinde := Color("8a6148")
	f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), Vector3(m.x, fuss, m.z))
	var n := 14
	var ringe := []
	for q: Array in [[-0.15, 1.12], [0.12, 1.0], [0.45, 0.86], [0.8, 0.84], [1.0, 0.82]]:
		var ring := []
		for k in n:
			var w := TAU * k / n
			var wurzel := 1.0 + maxf(0.0, sin(w * 5.0)) * 0.3 * maxf(0.0, 0.5 - q[0])
			var d := Vector3(cos(w), 0, sin(w))
			ring.append([d * r * float(q[1]) * wurzel * (1.0 + 0.04 * sin(w * 3.0)) + Vector3(0, h * float(q[0]) + (0.05 * sin(w + 1.0) if q[0] == 1.0 else 0.0), 0), d])
		ringe.append(ring)
	var toene := range(n).map(func(_k: int) -> Color: return rinde.darkened(f.z(0, 0.25)))
	for i in ringe.size() - 1:
		for k in n:
			var j := (k + 1) % n
			var c: Color = toene[k]
			f.tri("matt", ringe[i][k][0], ringe[i][j][0], ringe[i + 1][j][0], ringe[i][k][1], ringe[i][j][1], ringe[i + 1][j][1], c, c, c)
			f.tri("matt", ringe[i][k][0], ringe[i + 1][j][0], ringe[i + 1][k][0], ringe[i][k][1], ringe[i + 1][j][1], ringe[i + 1][k][1], c, c, c)
	var holz := Color("d8b080")
	var stufen := [1.0, 0.9, 0.7, 0.66, 0.42, 0.38, 0.14, 0.0]
	var farben := [rinde.darkened(0.2), holz, holz.darkened(0.14), holz.lightened(0.05), holz.darkened(0.1), holz, holz.darkened(0.2)]
	for s in stufen.size() - 1:
		for k in n:
			var p := [ringe[-1][k][0], ringe[-1][(k + 1) % n][0]]
			var mm := Vector3(0.03, h, 0.02)
			var c: Color = farben[s]
			f.platt("matt", PackedVector3Array([mm.lerp(p[0], stufen[s]), mm.lerp(p[1], stufen[s]), mm.lerp(p[1], stufen[s + 1]), mm.lerp(p[0], stufen[s + 1])]), Vector3.UP, c)
	f.lage = Transform3D.IDENTITY


func _kiste_holz(a: Vector3, b: Vector3) -> void:
	_glatt("matt", a + Vector3.ONE * 0.05, b - Vector3.ONE * 0.05, HOLZ.darkened(0.45), HOLZ.darkened(0.35), a.y, b.y)
	_bohlen(Vector3(a.x + 0.02, b.y - 0.06, a.z + 0.02), b - Vector3(0.02, 0.0, 0.02), 0, 0.3, HONIG)
	for s: float in [0.0, 1.0]:
		var z := a.z if s == 0.0 else b.z - 0.05
		_bohlen(Vector3(a.x, a.y, z), Vector3(b.x, b.y - 0.065, z + 0.05), 0, 0.24, HONIG.darkened(0.08))
		var x := a.x if s == 0.0 else b.x - 0.05
		_bohlen(Vector3(x, a.y, a.z + 0.055), Vector3(x + 0.05, b.y - 0.065, b.z - 0.055), 2, 0.24, HONIG.darkened(0.12))


## Tisch der Holzfäller: Bohlenplatte auf Böcken, darauf Brotzeit, Krug und Werkzeug
func _werktisch(a: Vector3, b: Vector3) -> void:
	_bohlen(Vector3(a.x, b.y - 0.08, a.z), Vector3(b.x, b.y - 0.002, b.z), 0, 0.22, HONIG)
	for x: float in [a.x + 0.3, b.x - 0.3]:
		for z: float in [a.z + 0.07, b.z - 0.07]:
			_balken_grob(Vector3(x, a.y, z), Vector3(x, b.y - 0.08, z), 0.1, 0.1, 0.0, Vector3.RIGHT)
		_balken_grob(Vector3(x, a.y + 0.3, a.z + 0.07), Vector3(x, a.y + 0.3, b.z - 0.07), 0.07, 0.08)
	_kiste_holz(Vector3(a.x + 0.5, a.y + 0.002, a.z + 0.06), Vector3(b.x - 0.55, a.y + 0.55, b.z - 0.06))
	var m := (a + b) * 0.5
	_krug(Vector3(a.x + 0.3, b.y, m.z), 0.34, Color("b8643e"))
	_krug(Vector3(b.x - 0.25, b.y, m.z + 0.08), 0.24, Color("4d86a8").lerp(GRAUHOLZ, 0.3))
	f.lage = Transform3D(Basis(Vector3.UP, 0.5), Vector3(m.x + 0.1, b.y + 0.005, m.z))
	f.balken("matt", Vector3(-0.35, 0.03, 0), Vector3(0.3, 0.03, 0.02), 0.045, 0.04, HONIG.darkened(0.2))
	_block(Vector3(0.18, 0.0, -0.12), Vector3(0.3, 0.05, 0.16), EISEN.lightened(0.15), EISEN.lightened(0.35), 0.012)
	f.lage = Transform3D.IDENTITY


func _haengelampe(o: Vector3, seil: float) -> void:
	f.balken("matt", o, o - Vector3(0, seil, 0), 0.02, 0.02, EISEN, Vector3.RIGHT, 0.002)
	var p := o - Vector3(0, seil + 0.1, 0)
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, p)
	f.dreh("matt", [Vector2(0.0, -0.09), Vector2(0.09, -0.06), Vector2(0.13, 0.0), Vector2(0.1, 0.04), Vector2(0.0, 0.03)], 9, [Color("b9623a")])
	f.rohr("glut", [Vector3(0.09, 0.03, 0), Vector3(0.1, 0.08, 0), Vector3(0.1, 0.16, 0)], [0.022, 0.026, 0.0], 5, Color("fff0a0", 0.0), Color("ff9a2e", 0.6))
	f.lage = alt
	_lampe(p + Vector3(0.1, 0.05, 0), "ffb060", 5.0, 1.5)


# --- Hüttendächer ---

func _daecher() -> void:
	for i in karte.fest:  # aus den Kästen lesen, wo Dach und Tuch liegen
		pass
	var n := _umfang("huettendach")
	var a: Vector3 = n[0]
	var b: Vector3 = n[1]
	# Nordhütte: Pultdach, hoch zur Mauer hin
	var t0 := Vector3(0, b.y - a.y + 0.02, a.z - b.z)
	_schindeln(Vector3(a.x, a.y + 0.02, b.z), Vector3(b.x, a.y + 0.02, b.z), t0, 0.3)
	for k in 7:
		var x := lerpf(a.x + 0.35, b.x - 0.35, k / 6.0)
		_balken_grob(Vector3(x, a.y - 0.06, b.z - 0.08), Vector3(x, b.y - 0.13, a.z + 0.05), 0.11, 0.12)
	for q: Array in [[b.z - 0.42, a.y - 0.13], [a.z + 0.36, b.y - 0.28]]:
		_balken_grob(Vector3(a.x + 0.1, q[1], q[0]), Vector3(b.x - 0.1, q[1], q[0]), 0.17, 0.18)
	_decke(Vector3(a.x + 0.3, a.y - 0.1, a.z), Vector3(b.x - 0.3, b.y, b.z - 0.3))
	_haengelampe(Vector3((a.x + b.x) * 0.5 + 0.6, a.y + 0.2, (a.z + b.z) * 0.5), 0.45)
	# Südhütte: Leinenplane über Firststangen, an den Ecken gespannt
	n = _umfang("segel")
	a = n[0]
	b = n[1]
	var teile := 10
	var hoch := func(u: float, v: float) -> float:
		var r := minf(minf(u, 1.0 - u) * 2.6, minf(v, 1.0 - v) * 2.2)
		return lerpf(a.y, b.y - 0.02, sin(minf(r, 1.0) * PI * 0.5)) - 0.05 * sin(u * PI * 4.0) * sin(v * PI)
	var p := func(i: int, k: int) -> Vector3:
		var u := float(i) / teile
		var v := float(k) / teile
		return Vector3(lerpf(a.x, b.x, u), hoch.call(u, v), lerpf(a.z, b.z, v))
	for i in teile:
		for k in teile:
			var q := [p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), p.call(i, k + 1)]
			var nn: Vector3 = (q[3] - q[0]).cross(q[1] - q[0]).normalized()
			if nn.y < 0.0:
				nn = -nn
			var c := LEINEN if (i / 2) % 2 else LEINEN.lerp(Color("7f9a86"), 0.55)
			f.platt("matt", PackedVector3Array(q), nn, c)
			f.platt("matt", PackedVector3Array(q.map(func(x: Vector3) -> Vector3: return x - Vector3(0, 0.012, 0))), -nn, c.darkened(0.12))
	for i in teile:  # hängender Saum
		for e: Array in [[p.call(i, 0), p.call(i + 1, 0), Vector3.FORWARD], [p.call(i, teile), p.call(i + 1, teile), Vector3.BACK], [p.call(0, i), p.call(0, i + 1), Vector3.LEFT], [p.call(teile, i), p.call(teile, i + 1), Vector3.RIGHT]]:
			var s0 := Vector3(0, 0.13 + 0.05 * (i % 2), 0)
			var s1 := Vector3(0, 0.13 + 0.05 * ((i + 1) % 2), 0)
			var c := (LEINEN if (i / 2) % 2 or e[2].x != 0.0 else LEINEN.lerp(Color("7f9a86"), 0.55)).darkened(0.05)
			f.platt("matt", PackedVector3Array([e[0], e[1], e[1] - s1, e[0] - s0]), e[2], c)
			f.platt("matt", PackedVector3Array([e[0] - e[2] * 0.01, e[1] - e[2] * 0.01, e[1] - s1 - e[2] * 0.01, e[0] - s0 - e[2] * 0.01]), -e[2], c.darkened(0.15))
	var mz := (a.z + b.z) * 0.5
	for z: float in [a.z + 0.5, mz, b.z - 0.5]:
		var y := (b.y - 0.1) if z == mz else a.y + 0.05
		_balken_grob(Vector3(a.x + 0.45, y, z), Vector3(b.x - 0.45, y, z), 0.12, 0.12)
	for x: float in [a.x + 0.52, b.x - 0.52]:
		_balken_grob(Vector3(x, a.y + 0.02, a.z + 0.4), Vector3(x, a.y + 0.02, b.z - 0.4), 0.13, 0.13)
		_balken_grob(Vector3(x, a.y, mz), Vector3(x, b.y - 0.1, mz), 0.1, 0.1, 0.0, Vector3.RIGHT)
	_decke(Vector3(a.x + 0.3, a.y, a.z + 0.3), Vector3(b.x - 0.3, b.y, b.z - 0.3))
	_haengelampe(Vector3((a.x + b.x) * 0.5, b.y - 0.12, mz), 0.55)


func _umfang(art: String) -> Array:
	var a := Vector3.ONE * 99.0
	var b := Vector3.ONE * -99.0
	for i in karte.fest:
		if karte.arten[i] == art:
			a = a.min(karte.von[i])
			b = b.max(karte.bis[i])
	return [a, b]


# --- Fels, Mauer, Grab ---

## Einzelner Felsen aus wenigen dicken Blöcken: schräge Seiten, gekippte Köpfe, abgeschlagene Ecken, Risse
func _findling(umriss: Array, h: float, nr: int) -> void:
	f.wuerfel.seed = 4100 + nr * 17
	var ganz := PackedVector2Array(umriss)
	var teile: Array = [ganz]
	if ganz.size() > 9:
		teile = Geometry2D.decompose_polygon_in_convex(ganz)
		var gross := []
		for t: PackedVector2Array in teile:
			if _inhalt(t) > 0.25:
				gross.append(t)
		teile = gross
	var fertig := []
	for t: PackedVector2Array in teile:
		var offen := [t]
		while not offen.is_empty():
			var q: PackedVector2Array = offen.pop_back()
			var lo := q[0]
			var hi := q[0]
			for p in q:
				lo = lo.min(p)
				hi = hi.max(p)
			if maxf(hi.x - lo.x, hi.y - lo.y) > 2.1:
				var n := (Vector2.RIGHT if hi.x - lo.x > hi.y - lo.y else Vector2.DOWN).rotated(f.z(-0.5, 0.5))
				var o := lo.lerp(hi, f.z(0.36, 0.64))
				offen.append_array([_haelfte(q, o, n), _haelfte(q, o, -n)])
			else:
				fertig.append(q)
	var mitte := Vector2.ZERO
	for p in ganz:
		mitte += p / ganz.size()
	for q: PackedVector2Array in fertig:
		if q.size() < 3 or _inhalt(q) < 0.12:
			continue
		var m := Vector2.ZERO
		for p in q:
			m += p / q.size()
		var unten := minf(hoehe(m.x, m.y), G) - 0.35
		var hoch := G + h * f.z(0.76, 1.02) * lerpf(1.0, 0.8, clampf(m.distance_to(mitte) / 3.0, 0.0, 1.0))
		var lo := q[0]
		var hi := q[0]
		for p in q:
			lo = lo.min(p)
			hi = hi.max(p)
		var fl: Array = f._quader(Vector3(lo.x - 0.2, unten, lo.y - 0.2), Vector3(hi.x + 0.2, hoch, hi.y + 0.2))
		for i in q.size():
			var a := q[i]
			var b := q[(i + 1) % q.size()]
			if a.distance_to(b) < 0.02:
				continue
			var n2 := (b - a).normalized().orthogonal()
			if n2.dot(a - m) < 0.0:
				n2 = -n2
			var innen := _aussen_an(ganz, (a + b) * 0.5) > 0.12  # Kluft zwischen zwei Blöcken bleibt schmal
			var n := Vector3(n2.x, f.z(0.0, 0.03) if innen else f.z(0.1, 0.24), n2.y).normalized()
			fl = f._schnitt(fl, n, n.dot(Vector3(a.x, G, a.y)) + (-0.012 if innen else 0.05))
		var kipp := Vector3(f.z(-0.32, 0.32), 1.0, f.z(-0.32, 0.32)).normalized()
		fl = f._schnitt(fl, kipp, kipp.dot(Vector3(m.x, hoch - 0.12, m.y)))
		var r := (hi - lo).length() * 0.5
		for k in 11:
			var w := TAU * (k + f.z(-0.4, 0.4)) / 11.0 * 2.0
			var n := Vector3(cos(w), f.z(0.15, 1.9), sin(w)).normalized()
			var spitze := -INF
			for e: PackedVector3Array in fl:
				for v in e:
					spitze = maxf(spitze, n.dot(v))
			fl = f._schnitt(fl, n, spitze - r * f.z(0.05, 0.26))
		var ton := FELS[0].lerp(FELS[1], f.z(0.35, 0.95))
		if f.wuerfel.randf() < 0.25:
			ton = ton.lerp(FELS[2], 0.35)
		schnitzer.art = "block"
		f.koerper("matt", fl, 0.05, ton, ton.lightened(0.12).lerp(MOOS[0], f.z(0.15, 0.5)), 0.06)
		schnitzer.art = ""
		if _inhalt(q) > 0.8:  # Moospolster und ein paar Halme in der Kopfmulde
			for j in 5:
				var o := Vector3(m.x + f.z(-0.35, 0.35), 0, m.y + f.z(-0.35, 0.35))
				var y := -INF  # Oberfläche des Steins an dieser Stelle
				for e: PackedVector3Array in fl:
					for i in range(1, e.size() - 1):
						var hit: Variant = Geometry3D.ray_intersects_triangle(o + Vector3.UP * 20.0, Vector3.DOWN, e[0], e[i], e[i + 1])
						if hit != null:
							y = maxf(y, (hit as Vector3).y)
				if y > G:
					f.grasbueschel("blatt", Vector3(o.x, y - 0.05, o.z), 6, f.z(0.14, 0.24), 0.07, MOOS[0], MOOS[1])


func _aussen_an(q: PackedVector2Array, p: Vector2) -> float:
	var d := INF
	for i in q.size():
		d = minf(d, _strecke(p, q[i], q[(i + 1) % q.size()]))
	return d


## Rand der Karte, Kante für Kante
func _randstein() -> void:
	for i in _rand.size():
		var a := _rand[i]
		var b := _rand[(i + 1) % _rand.size()]
		var art := _randart(a, b)
		var l := a.distance_to(b)
		var d := (b - a) / l
		# x läuft an der Wand entlang, z zeigt ins Spielfeld
		var hin := Transform3D(Basis(Vector3(-d.x, 0, -d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), _v(b))
		if hin.basis.determinant() < 0.0:
			hin = Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), _v(a))
		var unten := G - 0.25
		for u: float in [0.0, 0.5, 1.0]:
			if bach(a.lerp(b, u)) < 2.6:
				unten = -0.2
		f.wuerfel.seed = 900 + i
		match art:
			"felswand":
				_rohfels(hin, -0.12, l + 0.12, unten, G + 3.6, 1.5, 0.06, 0.42, 0.5, [], true)
			"grenzmauer":
				_grenzmauer(hin, l)
			"grab":
				_grabmauer(hin, l, G + (2.4 if a.y < -8.0 else 3.4))
	# An den Ecken stoßen zwei Mauern schräg aneinander: Dunkler Fels dahinter schließt den Spalt
	f.lage = Transform3D.IDENTITY
	for i in _rand.size():
		var vor := _rand[(i + _rand.size() - 1) % _rand.size()]
		var hier := _rand[i]
		var nach := _rand[(i + 1) % _rand.size()]
		var e := (hier - vor).normalized()
		var g := (nach - hier).normalized()
		var rein := (Vector2(-e.y, e.x) + Vector2(-g.y, g.x)).normalized()
		var hoch := G + (3.3 if _randart(vor, hier) == "felswand" and _randart(hier, nach) == "felswand" else 2.2)
		var fuss := _v(hier - rein * 0.5)
		f.rohr("matt", [Vector3(fuss.x, -0.2, fuss.z), Vector3(fuss.x, hoch, fuss.z)], [0.3, 0.3], 8, FUGE, FUGE)


func _randart(a: Vector2, b: Vector2) -> String:
	var m := (a + b) * 0.5
	for i in karte.fest:
		if karte.arten[i] in ["felswand", "grenzmauer", "grab", "bretterzaun"] and karte.von[i].y == 0.0:
			var k := (karte.kern_von[i] + karte.kern_bis[i]) * 0.5
			if Vector2(k.x, k.z).distance_to(m) < 0.3 and absf((karte.kern_bis[i].x - karte.kern_von[i].x) - a.distance_to(b) - 0.24) < 0.02:
				return karte.arten[i]
	return "felswand"


## Alte Umfassungsmauer im Norden mit Pfeilern, einem verschlossenen Tor und dem Durchlass für den Bach
func _grenzmauer(hin: Transform3D, l: float) -> void:
	f.lage = hin
	_ton = [Color("a99f92"), Color("d8c4a2"), Color("e9dfcc")]
	_mauerwerk(Vector3(0, G - 0.2, -0.5), Vector3(l, G + 3.05, -0.02), 0, 0.5, 0.2, 0.95, 0.06)
	var tor := 2.05
	var bachx := (hin.affine_inverse() * _v(Plan.BACH[1])).x
	for x: float in [tor - 1.75, tor + 1.75, 8.4, 11.6, bachx - 1.45, bachx + 1.45, l - 0.35]:
		_ton = [Color("a39a90"), Color("cfbb9c"), Color("e9dfcc")]
		_mauerwerk(Vector3(x - 0.3, -0.1 if absf(x - bachx) < 2.0 else G - 0.2, -0.45), Vector3(x + 0.3, G + 3.4, 0.09), 0, 0.5, 0.22, 0.62, 0.06)
	# Tor zum Forstweg
	var bogen := [tor, 2.5, G, G + 2.75, 0.75, "tor"]
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.18))
	_steinbogen(bogen, G, 0.36, 0.34)
	_bogentuer(bogen, G, 0.22, 7, EICHE.lerp(GRAUHOLZ, 0.35))
	for y: float in [G + 0.45, G + 1.6]:
		_block(Vector3(tor - 1.2, y, 0.215), Vector3(tor + 1.2, y + 0.11, 0.25), EISEN, EISEN.lightened(0.25), 0.014)
	# Durchlass: das Wasser kommt aus einem dunklen Bogen
	f.lage = hin
	_ton = [Color("8f8a8a"), Color("b8ab98"), Color("a9b088")]
	_mauerwerk(Vector3(bachx - 1.3, -0.15, -0.5), Vector3(bachx + 1.3, G - 0.02, 0.02), 0, 0.42, 0.0, 0.7)
	var loch := [bachx, 1.3, -0.1, 1.12, 0.65, "tor"]
	var n := 10
	var um := PackedVector3Array()
	for k in n + 1:
		var x := -0.65 * cos(PI * k / n)
		um.append(Vector3(bachx + x, _bogen(loch, x), 0.05))
	um.append(Vector3(bachx + 0.65, -0.1, 0.05))
	um.append(Vector3(bachx - 0.65, -0.1, 0.05))
	f.platt("matt", um, Vector3.BACK, Color("1d2430"))
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.06))
	_steinbogen(loch, -0.15, 0.26, 0.24)
	f.lage = hin
	for q: Array in [[4.4, 3.0, 1.9, 0.45], [9.6, 2.9, 1.5, 0.5], [12.9, 3.0, 1.2, 0.4], [bachx + 1.5, 3.3, 2.2, 0.4]]:  # Efeu fällt über die Krone
		_ranke([Vector3(q[0] - 0.9, G + q[1] + 0.12, 0.08), Vector3(q[0], G + q[1] + 0.05, 0.1), Vector3(q[0] + 0.25, G + q[1] - q[2] * 0.5, 0.05), Vector3(q[0] + 0.1, G + q[1] - q[2], 0.04)], q[3], EFEU, 7.0)
	f.lage = Transform3D.IDENTITY


## Wände der Grabkammern: große, fast glatte Tuffblöcke
func _grabmauer(hin: Transform3D, l: float, oben: float) -> void:
	f.lage = hin
	_ton = [Color("a08a78"), Color("cdb394"), Color("b9b48c")]
	_mauerwerk(Vector3(-0.1, G - 0.15, -0.5), Vector3(l + 0.1, oben, -0.01), 0, 0.72, 0.24, 1.25, 0.05)
	f.lage = Transform3D.IDENTITY


## Startplatz West: Vorraum eines etruskischen Hügelgrabs mit verschlossener Tür und gestaffeltem Rahmen
func _grab() -> void:
	var a := _rand[0]
	var b := _rand[_rand.size() - 1]
	var tuerx := a.x
	var mz := (a.y + b.y) * 0.5
	_glatt("matt", Vector3(a.x - 0.3, G + 2.72, a.y - 0.1), Vector3(a.x + 2.1, G + 3.0, b.y + 0.1), Color("8b7868"), Color("8b7868"))
	_ton = [Color("a08a78"), Color("cdb394"), Color("b9b48c")]
	for k in 4:  # Deckenplatten, vorn mit Kante
		var z0 := lerpf(a.y - 0.35, b.y + 0.35, k / 4.0)
		var z1 := lerpf(a.y - 0.35, b.y + 0.35, (k + 1) / 4.0)
		var c := _ton[0].lerp(_ton[1], f.z(0.2, 0.7))
		f.stein("matt", Vector3(a.x + 0.4, G + 2.7, z0 + 0.008), Vector3(a.x + 2.16 + f.z(-0.03, 0.05), G + 3.42, z1 - 0.008), c, c.lerp(MOOS[0], 0.45), 0.03, 3, 0.05)
	# Tür
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(tuerx, G, mz))
	for k in 3:
		var w := 1.15 - k * 0.17
		var h := 2.35 - k * 0.15
		var c := _ton[1].lightened(0.1 - k * 0.05) if k % 2 == 0 else Color("b5553c").lerp(_ton[1], 0.45)
		var z := 0.12 - k * 0.035
		for s: float in [-1.0, 1.0]:
			_block(Vector3(s * w - 0.085, 0, 0.0), Vector3(s * w + 0.083, h, z), c, c.lightened(0.1), 0.018)
		_block(Vector3(-w - 0.085, h, 0.0), Vector3(w + 0.083, h + 0.15, z), c, c.lightened(0.1), 0.018)
	for s: float in [-1.0, 1.0]:
		_block(Vector3(-0.72 if s < 0 else 0.006, 0.0, 0.0), Vector3(-0.006 if s < 0 else 0.72, 2.03, 0.03), Color("3f8578").lerp(GRAUHOLZ, 0.25), Color("5fa394"), 0.018)
		for y: float in [0.35, 1.0, 1.65]:
			for x: float in [0.18, 0.54]:
				_block(Vector3(s * x - 0.035, y - 0.035, 0.03), Vector3(s * x + 0.035, y + 0.035, 0.055), Color("a8763e"), Color("c99a5c"), 0.012)
	f.lage = Transform3D.IDENTITY
	for z: float in [a.y + 0.28, b.y - 0.28]:
		_krug(Vector3(a.x + 0.3, G, z), 0.85, Color("b8643e") if z < mz else Color("a5764f"))
	# Bodenplatten in der Kammer und davor
	_pflaster(PackedVector2Array([Vector2(a.x, a.y), Vector2(-26.0, a.y - 0.1), Vector2(-25.1, 0.2), Vector2(-26.1, b.y + 0.1), Vector2(b.x, b.y)]), G + 0.012, 0.27, false)
	_haengelampe(Vector3(a.x + 1.0, G + 2.71, mz), 0.35)
	# Zweites, kleines Grab im Nordwesten: Nische mit gestaffeltem Rahmen
	var p := _rand[6]
	var q := _rand[7]
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(p.x, G, (p.y + q.y) * 0.5))
	for k in 3:
		var w := 0.78 - k * 0.15
		var c := _ton[1].lightened(0.1 - k * 0.07)
		_block(Vector3(-w, 0.72 + k * 0.13, 0.0), Vector3(w, 0.86 + k * 0.13, 0.12 - k * 0.035), c, c.lightened(0.1), 0.015)
		_block(Vector3(-w, 1.86 - k * 0.13, 0.0), Vector3(w, 2.0 - k * 0.13, 0.12 - k * 0.035), c, c.lightened(0.1), 0.015)
		for s: float in [-1.0, 1.0]:
			_block(Vector3(s * w - 0.07, 0.72 + k * 0.13, 0.0), Vector3(s * w + 0.07, 2.0 - k * 0.13, 0.125 - k * 0.035), c, c.lightened(0.1), 0.015)
	f.platt("matt", PackedVector3Array([Vector3(-0.44, 1.1, 0.012), Vector3(0.44, 1.1, 0.012), Vector3(0.44, 1.62, 0.012), Vector3(-0.44, 1.62, 0.012)]), Vector3.BACK, Color("2a2330"))
	f.lage = Transform3D.IDENTITY


# --- Pfade ---

func _pflaster(umriss: PackedVector2Array, y: float, zelle: float, grund := true, wo := Transform3D.IDENTITY) -> void:
	var lo := umriss[0]
	var hi := umriss[0]
	for p in umriss:
		lo = lo.min(p)
		hi = hi.max(p)
	f.lage = Transform3D(Basis.IDENTITY, Vector3(0, y, 0)) * wo
	var frei := func(v: Vector2) -> bool:
		var o := wo * Vector3(v.x, 0, v.y)
		return grund or karte.hoechste(o.x, G + 0.05, o.z, 0.5, 0.02) <= G + 0.05
	var p := Bruchpflaster.new(f)
	p.zelle = zelle
	p.grund = grund
	p.umriss = umriss
	p.erde = Color("7c7a4c")
	p.waechst = func(_o: Vector3) -> bool: return f.wuerfel.randf() < 0.5
	p.passt = func(e: Array) -> bool: return e.all(func(v: Vector2) -> bool: return Geometry2D.is_point_in_polygon(v, umriss) and frei.call(v)) and f.wuerfel.randf() < 0.93
	p.farbe = func(_o: Vector2) -> Color:
		var c := Color("a39a90").lerp(Color("d9c6a4"), f.z(0.0, 0.9))
		return c.lerp(MOOS[1], f.z(0.12, 0.35)) if f.wuerfel.randf() < 0.25 else c
	p.lege(lo, hi)
	f.lage = Transform3D.IDENTITY


func _pfade() -> void:
	for q: Array in [[Plan.PFAD_N, [[4, 3], [3, 2], [2, 1]]], [Plan.PFAD_S, [[0, 1], [1, 2], [2, 3], [3, 4]]]]:
		var um := PackedVector2Array(q[0])
		_pflaster(um, Plan.P, 0.46)
		var mitte := Vector2.ZERO
		for p in um:
			mitte += p / um.size()
		for e: Array in q[1]:  # Stützmauer aus groben Steinen
			var a := um[e[0]]
			var b := um[e[1]]
			var d := (b - a).normalized()
			var n := d.orthogonal()
			if n.dot(mitte - a) > 0.0:
				var h := a
				a = b
				b = h
				d = -d
				n = -n
			var hin := Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(n.x, 0, n.y)), _v(a))
			if hin.basis.determinant() < 0.0:
				hin = Transform3D(Basis(Vector3(-d.x, 0, -d.y), Vector3.UP, Vector3(n.x, 0, n.y)), _v(b))
			var tief := bach((a + b) * 0.5) < 2.6 or bach(a) < 2.0 or bach(b) < 2.0
			_rohfels(hin, -0.05, a.distance_to(b) + 0.05, -0.2 if tief else G - 0.2, Plan.P - 0.02, 0.62, 0.04, 0.16, 0.6)
	# Rampe Nord: Bohlenweg auf Schwellen
	var g: Array = _umfang_rampe()
	var a: Vector3 = g[0]
	var b: Vector3 = g[1]
	f.platt("matt", PackedVector3Array([Vector3(a.x, G - 0.02, a.z), Vector3(b.x, Plan.P - 0.09, a.z), Vector3(b.x, Plan.P - 0.09, b.z), Vector3(a.x, G - 0.02, b.z)]), Vector3(-0.3, 1, 0).normalized(), ERDE.darkened(0.15))
	var n := 13
	for k in n:
		var x0 := lerpf(a.x, b.x, float(k) / n)
		var x1 := lerpf(a.x, b.x, (k + 1.0) / n)
		var y := lerpf(G, Plan.P, (k + 0.5) / n)
		var c := _brettton(0.3)
		f.lage = Transform3D(Basis(Vector3.BACK, 0.32), Vector3((x0 + x1) * 0.5, y, 0))
		_block(Vector3(-0.108, -0.06, a.z + f.z(0.03, 0.2)), Vector3(0.108, 0.02 + f.z(0, 0.01), b.z - f.z(0.03, 0.2)), c, c.lightened(0.1), 0.014)
	f.lage = Transform3D.IDENTITY
	# Rampe Süd: Trittstufen aus Rundholz im Hang
	var s := PackedVector2Array(Plan.RAMPE_S)
	var x0 := s[0].x
	var x1 := s[3].x
	for k in 6:
		var u0 := k / 6.0
		var u1 := (k + 1) / 6.0
		var xa := lerpf(x1, x0, u0)
		var xb := lerpf(x1, x0, u1)
		var streif := PackedVector2Array([Vector2(xa, 7.0), Vector2(xb, 7.0), Vector2(xb, 15.0), Vector2(xa, 15.0)])
		for t: PackedVector2Array in Geometry2D.intersect_polygons(s, streif):
			var y0 := lerpf(G, Plan.P, u0) + 0.07
			var y1 := lerpf(G, Plan.P, u1) + 0.01
			var ecken := PackedVector3Array()
			var zmin := INF
			var zmax := -INF
			for v in t:
				ecken.append(Vector3(v.x, y1 if absf(v.x - xb) < 0.01 else y0, v.y))
				if absf(v.x - xa) < 0.02:
					zmin = minf(zmin, v.y)
					zmax = maxf(zmax, v.y)
			f.platt("matt", ecken, Vector3.UP, ERDE.lerp(HALM[0], f.z(0.0, 0.25)))
			if zmax > zmin + 0.4:
				f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(xa, y0 - 0.09, zmin))
				_stamm(Vector3(0.05, 0, 0), zmax - zmin - 0.05, 0.1)
				f.lage = Transform3D.IDENTITY


func _umfang_rampe() -> Array:
	var a := Vector3(Plan.PFAD_N[0].x - 83.0 * 0.03527, G, Plan.PFAD_N[0].y)
	return [a, Vector3(Plan.PFAD_N[0].x, Plan.P, -9.84)]


# --- Boden, Bach, Umland ---

func _umgebung() -> void:
	f.lage = Transform3D.IDENTITY
	_randstein()
	_grab()
	_pfade()
	for k: String in Plan.FELS:
		_findling(Plan.FELS[k][0], Plan.FELS[k][1], k.unicode_at(1))
	f.wuerfel.seed = 77
	_daecher()
	_brueckendach()
	_bach()
	_bewuchs()
	_dickicht()
	_waldstreu()
	_kronenrand()
	_wald_rundum()
	_morgenstrahlen()


func _farbe_boden(p: Vector2, d: float) -> Color:
	var w := _weg(p) + 0.35 * sin(p.x * 1.9 + p.y) * sin(p.y * 1.4 - p.x * 0.6)
	var c := ERDE.lerp(Color("8d6a48"), 0.5 + 0.5 * sin(p.x * 0.7) * cos(p.y * 0.9))
	var gras := smoothstep(0.75, 1.25, w)
	var b := bach(p)
	if d < 0.4 and b < 2.6:  # Ufer: Kies und nasse Erde
		gras *= smoothstep(1.7, 2.6, b)
		c = c.lerp(Color("8f8676"), smoothstep(2.0, 1.0, b))
	c.a = gras if d < 0.4 else 1.0
	return c


func _gelaende() -> void:
	f.lage = Transform3D.IDENTITY
	var fein := Rect2(-31.0, -16.5, 62.0, 33.0)
	_netz(f, fein, 0.36, Rect2())
	_netz(fern, Rect2(-61.0, -46.5, 122.0, 93.0), 2.5, fein)
	_netz(fern, Rect2(-181.0, -166.5, 362.0, 333.0), 15.0, Rect2(-61.0, -46.5, 122.0, 93.0))


func _netz(w: Form, r: Rect2, z: float, ohne: Rect2) -> void:
	var nx := roundi(r.size.x / z)
	var nz := roundi(r.size.y / z)
	var zx := r.size.x / nx
	var zz := r.size.y / nz
	var h := {}
	for i in nx + 1:
		for k in nz + 1:
			var p := r.position + Vector2(i * zx, k * zz)
			var d := _aussen(p)
			var y := hoehe(p.x, p.y)
			if z < 1.0 and (i == 0 or k == 0 or i == nx or k == nz):
				y -= 0.0
			var e := 0.2
			var n := Vector3(hoehe(p.x - e, p.y) - hoehe(p.x + e, p.y), 2.0 * e, hoehe(p.x, p.y - e) - hoehe(p.x, p.y + e)).normalized()
			if n.y < 0.45:
				n = Vector3.UP
			h[Vector2i(i, k)] = [Vector3(p.x, y, p.y), _farbe_boden(p, d), n]
	for i in nx:
		for k in nz:
			var m := r.position + Vector2((i + 0.5) * zx, (k + 0.5) * zz)
			if ohne.has_area() and ohne.has_point(m):
				continue
			var q := [h[Vector2i(i, k)], h[Vector2i(i + 1, k)], h[Vector2i(i + 1, k + 1)], h[Vector2i(i, k + 1)]]
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if (i + k) % 2 else [[0, 1, 3], [1, 2, 3]]):
				w.tri("boden", q[t[0]][0], q[t[1]][0], q[t[2]][0], q[t[0]][2], q[t[1]][2], q[t[2]][2], q[t[0]][1], q[t[1]][1], q[t[2]][1])


func _bach() -> void:
	# Wasser: ein Band entlang der Mitte. UV-Ersatz in der Farbe: r = quer, g = Weg
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var weg := 0.0
	var alt: Array = []
	var pkt := PackedVector2Array()
	for i in Plan.BACH.size() - 1:
		for k in 5:
			var a := Plan.BACH[maxi(i - 1, 0)]
			var d := Plan.BACH[mini(i + 2, Plan.BACH.size() - 1)]
			pkt.append(Plan.BACH[i].cubic_interpolate(Plan.BACH[i + 1], a, d, k / 5.0))
	pkt.append(Plan.BACH[-1])
	for i in pkt.size():
		var d := (pkt[mini(i + 1, pkt.size() - 1)] - pkt[maxi(i - 1, 0)]).normalized().orthogonal()
		if i > 0:
			weg += pkt[i].distance_to(pkt[i - 1])
		var neu := [pkt[i] - d * 1.5, pkt[i] + d * 1.5, weg]
		if alt:
			for e: Array in [[alt, 0, 0.0], [alt, 1, 1.0], [neu, 1, 1.0], [alt, 0, 0.0], [neu, 1, 1.0], [neu, 0, 0.0]]:
				st.set_uv(Vector2(e[2], e[0][2]))
				st.set_color(Color.WHITE)
				st.set_normal(Vector3.UP)
				st.add_vertex(_v(e[0][e[1]], 0.2))
		alt = neu
	var m := MeshInstance3D.new()
	m.name = "bach"
	m.mesh = st.commit()
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = load("res://grafik/orte/wald_bach.gdshader")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	# Steine am Ufer, ungleich groß, in Gruppen
	f.wuerfel.seed = 51
	for k in 120:
		var i := f.wuerfel.randi() % (pkt.size() - 1)
		var d := (pkt[i + 1] - pkt[i]).normalized().orthogonal()
		var s := 1.0 if f.wuerfel.randf() < 0.5 else -1.0
		if sin(i * 0.8 + s * 2.0) < -0.35:
			continue
		var p := pkt[i].lerp(pkt[i + 1], f.wuerfel.randf()) + d * s * f.z(0.85, 1.75)
		if _aussen(p) > -0.1 or karte.hoechste(p.x, 1.6, p.y, 0.3, 0.1) > 0.0 and absf(p.x) > 4.0:
			continue
		var g := f.z(0.12, 0.34) * (0.7 if k % 3 else 1.1)
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)) * Basis(Vector3.RIGHT, f.z(-0.2, 0.2)), Vector3(p.x, hoehe(p.x, p.y) + g * 0.1, p.y))
		var c := FELS_KALT[0].lerp(FELS[1], f.z(0.1, 1.0))
		f.stein("matt", Vector3(-g, -g * 0.6, -g * 0.8), Vector3(g, g * 0.42, g * 0.8), c, c.lightened(0.1).lerp(MOOS[0], f.z(0, 0.4)), 0.2, 6, 0.035)
	f.lage = Transform3D.IDENTITY


## Kleiner Strauch, halb so teuer wie _busch
func _strauch(o: Vector3, g: float, ton: Array) -> void:
	f.krone("blatt", o + Vector3.UP * g * 0.4, Vector3(g, g * f.z(0.6, 0.85), g * f.z(0.85, 1.1)), 30, g * 0.72, ton[0], ton[1], 0.5, true)


## Dickicht abseits der Wege: Sträucher, junge Bäumchen am Rand, Efeu an den Stämmen und Ranken aus den Kronen.
## Mitten im Feld bleibt alles unter Hüfthöhe, damit sich niemand unsichtbar darin verstecken kann.
func _dickicht() -> void:
	f.wuerfel.seed = 640
	var toene := [[Color("2f6f3a"), Color("86bf3e")], [Color("28604a"), Color("6fae52")], [Color("4a7a30"), Color("b4c94e")]]
	var da: Array[Vector3] = []
	for k in 5000:
		if da.size() > 175:
			break
		var p := Vector2(f.z(-28.0, 28.0), f.z(-14.3, 14.6))
		var d := _aussen(p)
		if d > -0.25 or _weg(p) < 1.3 or bach(p) < 1.5:
			continue
		var am_rand := d > -1.3
		var g := f.z(0.42, 0.72) if am_rand else f.z(0.3, 0.46)
		if _besetzt(p, 0.12) or da.any(func(q: Vector3) -> bool: return Vector2(q.x, q.y).distance_to(p) < (q.z + g) * 0.85):
			continue
		# offen im Feld nur dort, wo ein Baum oder Fels daneben steht
		if not am_rand and not _besetzt(p, 1.1) and f.wuerfel.randf() < 0.45:
			continue
		da.append(Vector3(p.x, p.y, g))
		_strauch(_v(p, hoehe(p.x, p.y)), g, toene[wuerfel(3)])
		if k % 6 == 0:
			for j in 6:
				var w := TAU * j / 6.0 + f.z(-0.3, 0.3)
				_bluete(_v(p, hoehe(p.x, p.y) + g * f.z(0.7, 0.95)) + Vector3(cos(w), 0, sin(w)) * g * 0.7, 0.07, [WEISS[1], FLIEDER[1], ROT[1]][wuerfel(3)])
	# junge Bäumchen dicht vor Fels und Zaun
	var jung: Array[Vector2] = []
	for k in 1500:
		if jung.size() >= 26:
			break
		var p := Vector2(f.z(-28.0, 28.0), f.z(-14.3, 14.6))
		var d := _aussen(p)
		if d > -0.3 or d < -0.75 or _weg(p) < 1.7 or bach(p) < 2.0 or _besetzt(p, 0.15) or jung.any(func(q: Vector2) -> bool: return q.distance_to(p) < 1.9):
			continue
		jung.append(p)
		var h := f.z(1.9, 3.3)
		var o := _v(p, hoehe(p.x, p.y))
		var s := Vector3(f.z(-0.2, 0.2), h, f.z(-0.2, 0.2))
		f.rohr("matt", [o - Vector3(0, 0.1, 0), o + s * 0.5 + Vector3(0.05, 0, 0.03), o + s], [0.05, 0.038, 0.018], 5, Color("7a5040"), Color("9a6d50"))
		var ton: Array = toene[wuerfel(3)]
		for q: Array in [[1.0, 0.62], [0.68, 0.46]]:
			var g: float = f.z(0.85, 1.15) * q[1]
			f.krone("blatt", o + s * q[0] + Vector3(f.z(-0.2, 0.2), 0, f.z(-0.2, 0.2)), Vector3(g, g * 0.6, g), 20, g * 0.72, ton[0], ton[1], 0.6, true)
	# Efeu und Moos an den Stämmen, dazu Ranken aus der Krone
	for i in karte.fest:
		if karte.arten[i] != "baum":
			continue
		var m := (karte.von[i] + karte.bis[i]) * 0.5
		var r := (karte.kern_bis[i].x - karte.kern_von[i].x) * 0.5
		var fuss := _fuss(m)
		if i % 4 != 0:
			var w0 := f.z(0, TAU)
			var hoch := f.z(2.4, 5.2)
			var zahl := int(hoch * 6.5)
			for k in zahl:
				var u := (k + f.wuerfel.randf()) / zahl
				var w := w0 + u * 2.6 * (1.0 if i % 2 else -1.0) + f.z(-0.75, 0.75) * (1.0 - u * 0.6)
				var n := Vector3(cos(w), 0, sin(w))
				var o := Vector3(m.x, fuss + u * hoch, m.z) + n * r * lerpf(1.06, 0.9, u)
				for j in 9:
					var a := TAU * j / 9.0
					var quer := Vector3(-n.z, 0, n.x) * cos(a) + Vector3.UP * sin(a)
					var c: Color = (EFEU[0] as Color).lerp(EFEU[1], f.z(0.1, 0.85))
					f.blatt_klein("blatt", o + quer * f.z(0.03, 0.2) + n * f.z(0.0, 0.05), (Vector3.DOWN * 0.8 + quer * 0.6 + n * 0.15).normalized(), n, f.z(0.15, 0.22), 0.14, c.darkened(0.15), c.lightened(0.05))
		for k in 3:
			var w := f.z(0, TAU)
			var o := Vector3(m.x + cos(w) * f.z(0.9, 2.6), G + f.z(7.8, 8.8), m.z + sin(w) * f.z(0.9, 2.6))
			var lang := f.z(1.6, 3.6)
			f.balken("matt", o, o - Vector3(0, lang, 0), 0.02, 0.02, Color("4d6b34"), Vector3.RIGHT, 0.002)
			for j in int(lang * 7.0):
				var a := f.z(0, TAU)
				var n := Vector3(cos(a), 0, sin(a))
				var c: Color = (EFEU[0] as Color).lerp(EFEU[1], f.z(0.2, 0.9))
				f.blatt_klein("blatt", o - Vector3(0, lang * (j + 0.5) / int(lang * 7.0), 0), (n + Vector3.DOWN * 0.9).normalized(), (n + Vector3.UP * 0.4).normalized(), f.z(0.18, 0.28), 0.15, c.darkened(0.12), c.lightened(0.05))


## Was auf dem Waldboden liegt: Platten im Weg, Laub, Kiesel, Wurzeln am Stammfuß
func _waldstreu() -> void:
	f.wuerfel.seed = 88
	f.lage = Transform3D.IDENTITY
	var platten := []
	for k in 2600:  # gesprungene Platten, in den Weg gesunken, am Rand dichter
		var p := Vector2(f.z(-28.0, 28.0), f.z(-13.5, 13.5))
		var w := _weg(p)
		if w > 1.15 or _aussen(p) > -0.4 or bach(p) < 4.2 or p.x < -24.9 or _besetzt(p, 0.3) or sin(p.x * 0.75 + p.y * 0.4) < f.z(-0.8, 0.5):
			continue
		var g := f.z(0.17, 0.44)
		if platten.any(func(q: Vector3) -> bool: return Vector2(q.x, q.y).distance_to(p) < (q.z + g) * 0.93):
			continue
		platten.append(Vector3(p.x, p.y, g))
		var n := 5 + wuerfel(3)
		var um := []
		for i in n:
			var a := TAU * (i + f.z(-0.28, 0.28)) / n
			um.append(p + Vector2(cos(a), sin(a)) * g * f.z(0.82, 1.08))
		var y := hoehe(p.x, p.y) + 0.035 + 0.004 * (platten.size() % 5)
		var c := Color("a3968a").lerp(Color("d8c3a0"), f.z(0.0, 0.8)).lerp(MOOS[0], f.z(0.0, 0.25))
		var mm := Vector3(p.x, y, p.y)
		var deckel := PackedVector3Array(um.map(func(v: Vector2) -> Vector3: return Vector3(v.x, y, v.y).lerp(mm, 0.1)))
		f.platt("matt", deckel, Vector3.UP, c)
		for i in n:
			var a: Vector3 = deckel[i]
			var b: Vector3 = deckel[(i + 1) % n]
			var a2 := Vector3(um[i].x, y - 0.06, um[i].y)
			var b2 := Vector3(um[(i + 1) % n].x, y - 0.06, um[(i + 1) % n].y)
			f.platt("matt", PackedVector3Array([a, b, b2, a2]), ((a + b) * 0.5 - mm + Vector3.UP * g * 0.5).normalized(), c.lightened(0.18))
	var toene := [Color("c98a35"), Color("a85f30"), Color("d9b04a"), Color("7f9a3c"), Color("8a5a3a")]
	for k in 1500:  # Laub, in Nestern
		var p := Vector2(f.z(-28.0, 28.0), f.z(-13.8, 13.8))
		if sin(p.x * 1.1 + 2.0) * cos(p.y * 1.3 + p.x * 0.3) < f.z(-0.4, 0.6) or _aussen(p) > -0.2 or bach(p) < 1.8 or _besetzt(p, 0.05):
			continue
		var a := f.z(0, TAU)
		var d := Vector3(cos(a), 0, sin(a)) * f.z(0.07, 0.13)
		var s := Vector3(-d.z, 0, d.x) * 0.5
		var o := _v(p, hoehe(p.x, p.y) + f.z(0.05, 0.07))
		var c: Color = toene[wuerfel(5)]
		f.platt("matt", PackedVector3Array([o - d, o + s + Vector3(0, 0.02, 0), o + d]), Vector3.UP, c)
		f.platt("matt", PackedVector3Array([o - d, o + d, o - s + Vector3(0, 0.02, 0)]), Vector3.UP, c.lightened(0.12))
	for k in 260:  # Kiesel
		var p := Vector2(f.z(-28.0, 28.0), f.z(-13.8, 13.8))
		var w := _weg(p)
		if absf(w - 1.0) > 0.55 or _aussen(p) > -0.2 or bach(p) < 1.5 or _besetzt(p, 0.1):
			continue
		var g := f.z(0.05, 0.12)
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), _v(p, hoehe(p.x, p.y)))
		var c := FELS[1].lerp(FELS_KALT[0], f.z(0, 0.8))
		f.stein("matt", Vector3(-g, -g, -g * 0.7), Vector3(g, g * 0.55, g * 0.7), c, c.lightened(0.12), 0.2, 5, g * 0.3)
	f.lage = Transform3D.IDENTITY
	for i in karte.fest:  # Wurzeln laufen flach aus
		if karte.arten[i] != "baum":
			continue
		var m := (karte.von[i] + karte.bis[i]) * 0.5
		var r := karte.kern_bis[i].x - karte.kern_von[i].x
		if _fuss(m) > G:
			continue
		var w0 := f.z(0, TAU)
		for k in 5:
			var a := w0 + TAU * (k + f.z(-0.25, 0.25)) / 5.0
			var l := r * f.z(1.5, 2.6)
			var d := Vector3(cos(a), 0, sin(a))
			if absf(hoehe(m.x + d.x * l, m.z + d.z * l) - hoehe(m.x, m.z)) > 0.2:
				continue
			var q := Vector3(-d.z, 0, d.x) * f.z(-0.35, 0.35)
			var pk := []
			for h: Array in [[0.3, 0.2], [0.75, 0.06], [1.3, 0.0], [1.0, -0.12]]:
				var u: float = h[0]
				var o := Vector3(m.x, 0, m.z) + (d * r * u if pk.size() < 2 else d * l * (0.65 if pk.size() == 2 else 1.0) + q * (pk.size() - 1.0) * 0.5)
				pk.append(Vector3(o.x, hoehe(o.x, o.z) + float(h[1]), o.z))
			f.rohr("matt", pk, [r * 0.24, r * 0.17, r * 0.11, r * 0.05], 6, Color("6d4b3c"), Color("8a6450"))


## Bewachsene Kante hinter Fels und Zaun
func _kronenrand() -> void:
	for i in _rand.size():
		var a := _rand[i]
		var b := _rand[(i + 1) % _rand.size()]
		var art := _randart(a, b)
		if art == "grenzmauer":
			continue
		var n := (b - a).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + n * 0.2, _rand):
			n = -n
		var y := {"felswand": G + 3.42, "grab": G + 3.3, "bretterzaun": G + 1.85}[art] as float
		if art == "grab" and a.y < -8.0:
			y = G + 2.3
		y -= 0.007 * (i % 7)  # Nachbarn überlappen an den Ecken und liegen deshalb nie gleich hoch
		var t := (b - a).normalized() * 0.5
		var p := [a + n * 0.22 - t * 0.3, b + n * 0.22 + t * 0.3, b + n * 1.7 + t, a + n * 1.7 - t]
		var c := Color("8d6a48", 1.0)
		var e := p.map(func(v: Vector2) -> Vector3: return _v(v, y))
		f.tri("boden", e[0], e[1], e[2], Vector3.UP, Vector3.UP, Vector3.UP, c, c, c)
		f.tri("boden", e[0], e[2], e[3], Vector3.UP, Vector3.UP, Vector3.UP, c, c, c)
		for k in int(a.distance_to(b) * 1.6):
			var o := a.lerp(b, f.wuerfel.randf()) + n * f.z(0.35, 1.2)
			if k % 3 == 0:
				_farn(_v(o, y), f.z(0.4, 0.65))
			else:
				f.grasbueschel("blatt", _v(o, y), 7, f.z(0.3, 0.5), 0.16, HALM[0], HALM[1])


## Farn: gebogene Wedel aus zwei Reihen Blättchen
func _farn(o: Vector3, g: float) -> void:
	var alt := f.lage
	f.lage = Transform3D.IDENTITY
	var n := 6 + wuerfel(3)
	var dreh := f.z(0, TAU)
	var ton: Color = Color("3f7f3c").lerp(Color("86b545"), f.z(0.0, 0.5))
	for k in n:
		var w := dreh + TAU * (k + f.z(-0.25, 0.25)) / n
		var r := Vector3(cos(w), 0, sin(w))
		var s := Vector3(-r.z, 0, r.x)
		var l := g * f.z(0.8, 1.25)
		var pkt := []
		for i in 5:
			var u := i / 4.0
			pkt.append(o + r * l * (u * 0.95) + Vector3.UP * l * (1.25 * u - 1.05 * u * u) * 0.95)
		for i in 4:
			var b0: float = l * [0.05, 0.24, 0.2, 0.12, 0.0][i]
			var b1: float = l * [0.05, 0.24, 0.2, 0.12, 0.0][i + 1]
			var nn := (Vector3.UP * 1.3 + r * 0.3).normalized()
			var c0 := ton.darkened(0.28 - 0.07 * i)
			var c1 := ton.lightened(0.05 * i)
			for v: float in [-1.0, 1.0]:  # jede Fieder steht leicht nach vorn ab, dazwischen Lücken
				var vor: Vector3 = (pkt[i + 1] - pkt[i]) * 0.4
				f.tri("blatt", pkt[i], pkt[i + 1], pkt[i] + s * v * b0 * 1.1 + vor - Vector3(0, b0 * 0.3, 0), nn, nn, nn, c0, c1, c1)
				if i < 3:
					f.tri("blatt", pkt[i].lerp(pkt[i + 1], 0.45), pkt[i + 1], pkt[i].lerp(pkt[i + 1], 0.5) + s * v * (b0 + b1) * 0.55 + vor - Vector3(0, b1 * 0.3, 0), nn, nn, nn, c0, c1, c1)
	f.lage = alt


func _bewuchs() -> void:
	f.wuerfel.seed = 321
	f.lage = Transform3D.IDENTITY
	var rausch := FastNoiseLite.new()
	rausch.seed = 5
	rausch.frequency = 0.16
	for k in 17000:
		var p := Vector2(f.z(-28.5, 28.5), f.z(-14.5, 14.8))
		var d := _aussen(p)
		if d > -0.12:
			continue
		var b := bach(p)
		var w := _weg(p)
		var dicht := 0.12 + rausch.get_noise_2d(p.x, p.y) + 0.25 * smoothstep(0.8, 2.6, w) + 0.2 * smoothstep(-1.4, -0.2, d) - 0.5 * smoothstep(1.1, 0.5, w)
		if b < 1.35 or dicht < f.z(-0.25, 0.45) or _besetzt(p, 0.08):
			continue
		var o := _v(p, hoehe(p.x, p.y) - 0.02)
		var los := f.wuerfel.randf()
		if los < 0.13 and w > 1.0:
			_farn(o, f.z(0.36, 0.6) * (1.25 if d > -1.6 else 1.0))
		elif los < 0.19:
			for i in 3:
				_blume(o + Vector3(f.z(-0.2, 0.2), 0, f.z(-0.2, 0.2)), f.z(0.12, 0.24), [WEISS[1], FLIEDER[1], Color("f2cf5b")][wuerfel(3)])
		else:
			f.grasbueschel("blatt", o, 6 + wuerfel(4), f.z(0.2, 0.36) + 0.16 * smoothstep(1.5, 3.0, w) * f.wuerfel.randf(), 0.16, HALM[0], (HALM[1] as Color).lerp(Color("7fae44"), f.z(0, 0.8)))
	# Grün wuchert über Felskanten und Mauerfuß
	for k in 2000:  # Schilf und Farn am Ufer, in Gruppen, höchstens hüfthoch
		var p := Vector2(f.z(-9.0, 9.0), f.z(-13.0, 14.0))
		var b := bach(p)
		if b < 0.95 or b > 2.3 or _aussen(p) > -0.15 or _besetzt(p, 0.05) or sin(p.x * 1.7 + p.y * 1.1) < f.z(-0.7, 0.8):
			continue
		var o := _v(p, hoehe(p.x, p.y) - 0.02)
		if b > 1.5 and k % 3 == 0:
			_farn(o, f.z(0.35, 0.55))
		else:
			f.grasbueschel("blatt", o, 8, f.z(0.35, 0.62) if b < 1.4 else f.z(0.2, 0.4), 0.13, Color("3f7a44"), Color("a9c456"))
	for k: String in Plan.FELS:  # Gras und Farn drängen sich um die Findlinge
		var um := PackedVector2Array(Plan.FELS[k][0])
		for i in um.size():
			var a := um[i]
			var b := um[(i + 1) % um.size()]
			var n := (b - a).normalized().orthogonal()
			if Geometry2D.is_point_in_polygon((a + b) * 0.5 + n * 0.1, um):
				n = -n
			for j in int(a.distance_to(b) * 2.6):
				var p := a.lerp(b, f.wuerfel.randf()) + n * f.z(0.03, 0.25)
				if bach(p) < 1.5 or _besetzt(p, 0.02) or _aussen(p) > -0.1:
					continue
				if j % 3 == 1:
					_farn(_v(p, hoehe(p.x, p.y)), f.z(0.3, 0.5))
				else:
					f.grasbueschel("blatt", _v(p, hoehe(p.x, p.y) - 0.02), 8, f.z(0.2, 0.42), 0.15, HALM[0], HALM[1])
	for i in _rand.size():
		var a := _rand[i]
		var b := _rand[(i + 1) % _rand.size()]
		var art := _randart(a, b)
		if art == "grenzmauer":
			continue
		var l := a.distance_to(b)
		var dd := (b - a) / l
		var nn := Vector2(-dd.y, dd.x)
		if not Geometry2D.is_point_in_polygon((a + b) * 0.5 + nn * 0.2, _rand):
			nn = -nn
		f.lage = Transform3D(Basis(Vector3.UP.cross(_v(nn)), Vector3.UP, _v(nn)), _v((a + b) * 0.5))
		var oben := {"felswand": G + 3.65, "grab": G + 3.4, "bretterzaun": G + 2.2}[art] as float
		if art == "grab" and a.y < -8.0:
			oben = G + 2.4
		var x := -l * 0.5 + f.z(0.2, 0.9)
		while x < l * 0.5 - 0.1:
			var h := f.z(0.7, 1.6) if wuerfel(3) else f.z(1.8, 2.8)
			if art != "felswand":
				h *= 0.45
			if a.x > -26.6 or art != "grab":
				_ranke([Vector3(x - 0.3, oben + 0.1, -0.25), Vector3(x, oben, 0.08), Vector3(x + f.z(-0.15, 0.15), oben - h * 0.5, 0.1), Vector3(x + f.z(-0.25, 0.25), oben - h, 0.06)], f.z(0.24, 0.4), EFEU, 5.5, false)
			x += f.z(1.1, 3.0)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[-26.0, -2.6], [-26.2, 2.7], [-22.9, -9.6], [-16.0, -11.0], [-13.3, 9.0], [-9.6, -10.6], [16.5, 9.9], [22.0, 6.6], [21.6, -5.4], [16.0, -7.6], [6.4, 13.3], [11.0, 13.2]]:  # Büsche am Rand
		var o := Vector2(q[0], q[1])
		if not _besetzt(o, 0.05) and _aussen(o) < 0.0:
			_busch(_v(o, G), f.z(0.45, 0.62), ROT[1] if wuerfel(4) == 0 else Color.TRANSPARENT)


# --- Bäume, nach denen am Hafen: tragender Stamm, wenige ungleiche Äste, breite Krone ---

const LAUB := [
	[Color("2f6b48"), Color("8fb84a")],  # Pinie wie am Hafen
	[Color("356e3a"), Color("a3c645")],  # Eiche
	[Color("9a7a2c"), Color("e6c04e")],  # die gelbe Buche
]


func _waldbaum(w: Form, o: Vector3, g: float, nr: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = nr * 7919 + 13
	var r := func(a: float, b: float) -> float: return z.randf_range(a, b)
	var stand := w.wuerfel.state
	w.wuerfel.seed = nr * 101 + 7
	w.lage = Transform3D(Basis(Vector3.UP, r.call(0.0, TAU)), o)
	var hoch: float = G + r.call(7.6, 9.6) - o.y  # Ansatz der Krone
	var gabel: float = hoch * r.call(0.56, 0.68)
	var art := 2 if nr % 9 == 4 else (1 if nr % 3 == 1 else 0)
	_rinde = [Color("8f6249"), Color("8a7461"), Color("a2917c")][art]
	# Unten steht der Stamm lotrecht im Trefferkasten, erst über den Köpfen schwingt er leicht
	var s := Vector3(r.call(0.18, 0.42), 0, r.call(-0.25, 0.25))
	_rindenstamm(w, [Vector3(0, -0.3, 0), Vector3(0.0, 0.7, 0.0), Vector3(0.02, 2.4, 0.02), s * 0.45 + Vector3(0, gabel * 0.8, 0), s * 0.7 + Vector3(0, gabel, 0), s + Vector3(-0.15, hoch, 0.1)],
		[0.42 * g, 0.3 * g, 0.26 * g, 0.23 * g, 0.2 * g, 0.08 * g], 9)
	var farben: Array = LAUB[art]
	var ballen := [[s + Vector3(0, hoch + 0.55, 0), 2.1 * g]]
	var w0: float = r.call(0.0, TAU)
	var zahl := 3 + z.randi() % 2
	for k in zahl:  # jeder Ast setzt woanders an, ist anders dick und anders lang
		var wi: float = w0 + TAU * k / zahl + r.call(-0.55, 0.55)
		var ab: float = lerpf(gabel * 0.86, hoch * 0.9, k / float(zahl)) + r.call(-0.25, 0.25)
		var weit: float = r.call(1.9, 3.3) * g
		var d := Vector3(cos(wi), 0, sin(wi))
		var quer: Vector3 = Vector3(-d.z, 0, d.x) * r.call(-0.5, 0.5)
		var start := s * smoothstep(0.0, hoch, ab) + Vector3(0, ab, 0)
		var ende := s + d * weit + Vector3(0, hoch + r.call(-0.35, 0.55), 0)
		var knie: Vector3 = start.lerp(ende, r.call(0.38, 0.55)) + quer + Vector3(0, r.call(-0.45, 0.1), 0)
		var dick: float = r.call(0.1, 0.17) * g
		_rindenstamm(w, [start - d * 0.05, knie, ende], [dick, dick * 0.72, dick * 0.3], 6)
		ballen.append([ende + Vector3(0, 0.15, 0), r.call(1.25, 1.9) * g])
		if k % 2 == 0:  # Nebenast
			var e2: Vector3 = knie + d.rotated(Vector3.UP, r.call(0.6, 1.1)) * weit * 0.55 + Vector3(0, hoch - knie.y + r.call(0.0, 0.5), 0)
			_rindenstamm(w, [knie, knie.lerp(e2, 0.55) + Vector3(0, -0.15, 0), e2], [dick * 0.6, dick * 0.42, dick * 0.2], 5)
			ballen.append([e2, r.call(1.0, 1.45) * g])
	if nr % 2:  # abgebrochener Ast
		var v := Vector3(0.05, gabel * 0.62, 0.03)
		var d: Vector3 = Vector3(cos(w0 + 2.0), 0.4, sin(w0 + 2.0)) * 0.6 * g
		_rindenstamm(w, [v, v + d * 0.6, v + d + Vector3(0, 0.1, 0)], [0.08 * g, 0.06 * g, 0.045 * g], 5)
	for k in 2:  # Lücken im Blätterdach schließen
		var wi := w0 + PI * k + 0.9
		ballen.append([s + Vector3(cos(wi) * 2.3 * g, hoch + 1.2 + 0.4 * k, sin(wi) * 2.3 * g), r.call(1.5, 1.95) * g])
	for b: Array in ballen:
		var gr: float = b[1]
		w.krone("blatt", b[0], Vector3(gr, gr * r.call(0.36, 0.48), gr * r.call(0.88, 1.08)), int(34 + gr * 18), 0.82, farben[0], (farben[1] as Color).darkened(r.call(0.0, 0.1)), 0.5, true)
	w.lage = Transform3D.IDENTITY
	w.wuerfel.state = stand


## Einfacher Baum für den Wald ringsum
func _fernbaum(o: Vector3, g: float, nr: int) -> void:
	var farben: Array = LAUB[2] if nr % 13 == 5 else LAUB[nr % 2]
	var tief: Color = (farben[0] as Color).lerp(Color("5f8f86"), 0.15)
	if nr % 5 == 0:
		_baum_spitz(fern, o, 8.5 * g, true)
		return
	var h := (5.8 + 2.4 * absf(sin(nr * 1.7))) * g
	fern.rohr("matt", [o - Vector3(0, 0.4, 0), o + Vector3(0.1, h * 0.5, 0), o + Vector3(sin(nr) * 0.4, h, cos(nr) * 0.4)], [0.36 * g, 0.24 * g, 0.12 * g], 6, Color("7a5040"), Color("a87356"))
	var m := o + Vector3(sin(nr) * 0.4, h, cos(nr) * 0.4)
	fern.rohr("matt", [o + Vector3(0.1, h * 0.55, 0), m + Vector3(cos(nr * 2.0) * 1.7, 0.1, sin(nr * 2.0) * 1.7) * g], [0.14 * g, 0.05 * g], 5, Color("7a5040"), Color("a87356"))
	for k in 3:
		var w := nr * 2.0 + k * 2.2
		var r := (2.3 if k == 0 else 1.6 + 0.3 * sin(nr + k)) * g
		fern.krone("blatt", m + (Vector3.UP * 0.7 if k == 0 else Vector3(cos(w) * 1.8, 0.1 * k, sin(w) * 1.8)) * g, Vector3(r, r * 0.5, r), 26 if k == 0 else 16, 1.45 * g, tief, farben[1], 0.55, true)


## Schräge Sonnenstrahlen zwischen den Bäumen: ein paar durchsichtige Bahnen, zum Rand hin weich. Dünn genug, dass
## man jeden Gegner dahinter sieht.
func _morgenstrahlen() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zur := Basis.from_euler(Vector3(deg_to_rad(_stimmung()["hoch"]), deg_to_rad(_stimmung()["seite"]), 0)).z
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for k in 22:
		var fuss := Vector3(-25.0 + (k % 11) * 5.0 + r.randf_range(-1.5, 1.5), 0.3, (-6.5 if k < 11 else 5.5) + r.randf_range(-3.5, 3.5))
		var breit := r.randf_range(0.35, 0.95)
		var stark := r.randf_range(0.07, 0.14)
		var kopf := fuss + zur * r.randf_range(12.0, 16.0)
		var quer := zur.cross(Vector3.UP).normalized()
		for d: Vector3 in [quer, zur.cross(quer).normalized()]:
			for s: float in [-1.0, 1.0]:
				var ecken := [[fuss, 0.0], [kopf, stark], [kopf + d * s * breit * 0.7, 0.0], [fuss, 0.0], [kopf + d * s * breit * 0.7, 0.0], [fuss + d * s * breit * 1.4, 0.0]]
				var m := fuss.lerp(kopf, 0.35)
				ecken = [[fuss, 0.0], [m, stark], [m + d * s * breit * 1.2, 0.0], [fuss, 0.0], [m + d * s * breit * 1.2, 0.0], [fuss + d * s * breit * 1.4, 0.0],
					[m, stark], [kopf, 0.0], [m + d * s * breit * 1.2, 0.0]]
				for e: Array in ecken:
					st.set_color(Color(1.0, 0.86, 0.62, e[1]))
					st.add_vertex(e[0])
	var n := MeshInstance3D.new()
	n.name = "strahlen"
	n.mesh = st.commit()
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
	stoff.vertex_color_use_as_albedo = true
	stoff.disable_fog = true
	n.material_override = stoff
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _wald_rundum() -> void:
	fern.wuerfel.seed = 19
	var orte: Array[Vector2] = []
	var versuche := 0
	while orte.size() < 235 and versuche < 9000:
		versuche += 1
		var w := fern.z(0, TAU)
		var weit := 2.2 + 42.0 * pow(fern.z(0, 1), 1.5)
		var p := Vector2(cos(w) * (27.0 + weit), sin(w) * (13.0 + weit))
		var d := _aussen(p)
		if d < 1.5 or (p.y < -12.0 and p.x > -9.0 and p.x < 14.0 and d < 2.6):
			continue
		var eng := 2.15 + d * 0.06
		if orte.any(func(q: Vector2) -> bool: return q.distance_to(p) < eng):
			continue
		orte.append(p)
	for i in orte.size():
		var p := orte[i]
		_fernbaum(_v(p, hoehe(p.x, p.y)), fern.z(0.85, 1.3), i)
	# Dichtes Blattwerk zwischen den Stämmen: der Wald hört nicht auf
	for k in 230:
		var w := fern.z(0, TAU)
		var weit := 7.0 + 55.0 * fern.z(0, 1)
		var p := Vector2(cos(w) * (27.0 + weit), sin(w) * (13.0 + weit))
		if _aussen(p) < 5.0:
			continue
		var r := fern.z(1.6, 3.4) + weit * 0.03
		fern.krone("blatt", _v(p, hoehe(p.x, p.y) + r * 0.25), Vector3(r, r * fern.z(0.6, 0.95), r), 24, r * 0.7, Color("2b6448").lerp(Color("4f8478"), weit / 90.0), Color("7faa44").lerp(Color("a8bf6a"), fern.z(0, 0.7)), 0.5, true)
	# Unterholz gleich hinter der Kante
	for k in 150:
		var i := fern.wuerfel.randi() % _rand.size()
		var a := _rand[i].lerp(_rand[(i + 1) % _rand.size()], fern.z(0, 1))
		var p := a + (a * Vector2(0.4, 1.0)).normalized() * fern.z(1.0, 3.6)
		if _aussen(p) < 0.8:
			continue
		var r := fern.z(0.5, 1.0)
		fern.krone("blatt", _v(p, hoehe(p.x, p.y) + r * 0.3), Vector3(r, r * 0.65, r), 26, r * 0.75, Color("2f6f3a"), Color("86bf3e"), 0.5, true)


func _abstand(p: Vector3) -> float:
	return p.distance_to(p.clamp(BLICK_VON, BLICK_BIS))


func _kante_moos(c: Color) -> Color:
	return c.lightened(0.14).lerp(MOOS[0], f.z(0.05, 0.45))


# --- Aus Steinbruch und Werft übernommen ---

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
		_felsblock(q, ton, vor, tief, glatt, zackig)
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
func _felsblock(q: PackedVector2Array, ton: Color, vor: float, tief: float, glatt: Array, hinten := false) -> void:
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
		var vorn := func(e: PackedVector3Array) -> bool: return Array(e).any(func(v: Vector3) -> bool: return v.z > -tief - 0.09)
		if hinten and lage == int(schicht):  # am Rand sieht man über Ecken von der Seite auf die Blöcke, ohne Rückseite wären sie hohl
			for e: PackedVector3Array in fl:
				if not vorn.call(e):
					var tiefer := Vector3(0, 0, -0.004 - fposmod(m.x * 3.7 + m.y * 6.1, 1.0) * 0.03)  # jeder etwas anders, Nachbarn überlappen sich hier
					e = PackedVector3Array(Array(e).map(func(v: Vector3) -> Vector3: return v + tiefer))
					f.platt("matt", e, Vector3.FORWARD, ton.darkened(0.2))
					var kante := Vector3(0, 0, minf(0.05, kl * 0.08) + 0.002) - tiefer
					for k in e.size():
						var p: Vector3 = e[k]
						var w: Vector3 = e[(k + 1) % e.size()]
						var aus := (w - p).cross(Vector3.BACK).normalized()
						aus = aus if aus.dot((p + w) * 0.5 - Vector3(m.x, m.y, p.z)) > 0.0 else -aus
						var ein := aus * -0.004
						f.platt("matt", PackedVector3Array([p, w, w + kante + ein, p + kante + ein]), aus, ton.darkened(0.1))
		fl = fl.filter(vorn)  # die Rückseite sieht sonst niemand
		schnitzer.art = "" if flach or kl < 0.6 or lage else "fels"
		f.koerper("matt", fl, minf(0.05, kl * 0.08), c, _kante_moos(c), 0.07)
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


## Gefällter Stamm: rund, leicht krumm und verjüngt, mit rissiger Rinde, Aststümpfen und Jahresringen
func _stamm(o: Vector3, bis_x: float, r: float) -> void:
	var weit := _abstand(f.lage * o) > 8.0
	var n := 9 if weit else 18
	var teile := maxi(6, roundi((bis_x - o.x) / 0.3)) if not weit else 4
	var ph := f.z(0, 6.0)
	var dick := f.z(0.9, 0.99)
	var dreht := 1.0 if wuerfel(2) == 0 else -1.0  # das dicke Ende liegt mal hier, mal dort
	var rinde: Color = [Color("8f6f54"), Color("a1825f"), Color("7f6a57"), Color("947a60"), Color("86684c")][wuerfel(5)]
	var tief := rinde.darkened(0.42)
	var kahl := f.z(0.15, 0.85)  # um diese Stelle ist die Rinde ab
	var hat := wuerfel(3) > 0
	var holz := Color("cfa878").lerp(GRAUHOLZ, 0.3)
	var mitte := func(i: int) -> Vector3:
		var u := float(i) / teile
		return Vector3(lerpf(o.x, bis_x, u), o.y + 0.012 * sin(u * 5.0 + ph), o.z + 0.016 * sin(u * 3.7 + ph * 1.7))
	var streif := range(n).map(func(k: int) -> float: return (0.85 if k % 2 else 0.12) * f.z(0.75, 1.15))  # Furchen laufen durch
	var ringe := []
	for i in teile + 1:
		var u := float(i) / teile
		var ring := []
		for k in n:
			var w := TAU * k / n
			var furche := 0.5 + 0.5 * sin(w * 9.0 + 1.3 * sin(u * 9.0 + ph) + ph * 2.0)
			var g := r * dick * (1.0 - 0.09 * (u if dreht > 0.0 else 1.0 - u))
			g *= 1.0 + 0.035 * sin(w * 2.0 + ph) + 0.022 * sin(w * 3.0 - u * 4.0 + ph) - 0.03 * furche
			var nn := Vector3(0, cos(w), sin(w))
			var c := rinde.lerp(tief, clampf(float(streif[k]) + 0.18 * sin(u * 14.0 + k * 1.7 + ph), 0.0, 1.0))
			if hat and absf(u - kahl) < 0.13 + 0.05 * sin(k * 2.1) and cos(w - ph) > 0.2:
				c = holz.darkened(f.z(0.0, 0.1))
			ring.append([(mitte.call(i) as Vector3) + nn * g, nn, c])
		ringe.append(ring)
	for i in teile:
		for k in n:
			var j := (k + 1) % n
			var q := [ringe[i][k], ringe[i + 1][k], ringe[i + 1][j], ringe[i][j]]
			f.tri("matt", q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], q[0][2], q[1][2], q[2][2])
			f.tri("matt", q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], q[0][2], q[2][2], q[3][2])
	for e: Array in [[0, -1.0], [teile, 1.0]]:
		var m: Vector3 = mitte.call(e[0])
		var kern := Vector3(0, f.z(-0.12, 0.12), f.z(-0.12, 0.12)) * r
		var nn := Vector3(e[1], 0, 0)
		var stufen := [1.0, 0.9, 0.86, 0.68, 0.64, 0.46, 0.42, 0.22, 0.17, 0.0]
		var farben := [tief, rinde, holz.lightened(0.1), holz, holz.darkened(0.2), holz.lightened(0.05), holz.darkened(0.18), holz, holz.darkened(0.25), holz.darkened(0.3)]
		if weit:
			stufen = [1.0, 0.86, 0.46, 0.0]
			farben = [rinde, holz.lightened(0.05), holz.darkened(0.12), holz.darkened(0.3)]
		for h in stufen.size() - 1:
			for k in n:
				var pk := func(kk: int, hh: int) -> Vector3:
					var v: Vector3 = ringe[e[0]][kk % n][0] - m
					return m + v * float(stufen[hh]) * (1.0 + (0.03 * sin(kk * 2.3 + hh) if hh > 0 else 0.0)) + kern * (1.0 - float(stufen[hh]))
				var q := [pk.call(k, h), pk.call(k + 1, h), pk.call(k + 1, h + 1), pk.call(k, h + 1)]
				var c0: Color = farben[h]
				var c1: Color = farben[h + 1]
				f.tri("matt", q[0], q[1], q[2], nn, nn, nn, c0, c0, c1)
				if h < stufen.size() - 2:
					f.tri("matt", q[0], q[2], q[3], nn, nn, nn, c0, c1, c1)
	for k in 2:  # Aststümpfe
		var i := 1 + wuerfel(teile - 1)
		var w := f.z(-0.9, 0.9) + (PI if k else 0.0)
		var nn := Vector3(0, cos(w), sin(w))
		var m: Vector3 = mitte.call(i)
		f.rohr("matt", [m + nn * r * 0.7, m + nn * r * 0.96 + Vector3(0.02, 0, 0), m + nn * r * 1.03 + Vector3(0.03, 0, 0), m + nn * r * 1.03 + Vector3(0.03, 0, 0)], [r * 0.3, r * 0.24, r * 0.18, 0.0], 9, tief, holz)


## Stamm oder Ast entlang einer weichen Kurve: leicht knollig, in ruhigen Farbflächen, dazu wenige flache Rindenplatten
func _rindenstamm(w: Form, punkte: Array, radien: Array, n: int) -> void:
	var grund := Color("8a5b45")
	var bahn := range(n).map(func(_k: int) -> Color: return grund.darkened(w.z(0.0, 0.14)))  # breite Bahnen den Stamm hinauf
	var fern_ := _abstand(w.lage * (punkte[0] as Vector3)) > 2.5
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
