extends Neubild
## Toskana: zwei Landhäuser an einem Hof, dazwischen ein Lagerhaus und ein Gang aus großen Steinen. Rundherum
## gemauerte Gärten, dahinter Dorf, Hügel und Meer. Die Maße der Häuser stehen in logik/toskana_plan.gd.

const Plan := preload("res://logik/toskana_plan.gd")
const LADEN := [Color("4fa08c"), Color("4d86a8")]
const HAUS := [Color("f4ecdc"), Color("f6dcb0")]
const HAUSTEILE := ["boden", "balkon", "aussentreppe", "schwelle"]

var _hin := Transform3D.IDENTITY  # Lage des Hauses, an dem gerade gebaut wird


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = _b.lage
	if art in HAUSTEILE:
		f.biegen = _krumm(_hauslage(0 if (a.x + b.x) < 0.0 else 1))
	var e := 0.001 + (i % 7) * 0.0012  # nie zwei Flächen genau aufeinander
	match art:
		"mauer":
			_mauerwerk(a, b - Vector3(0, (i * 3 % 11) * 0.003, 0), 0, 0.48, 0.18, 0.85)
		"schwelle":
			_block(a + Vector3(0.01, 0, 0.01), b - Vector3(0.01, 0, 0.0 if b.x - a.x > 1.0 else 0.01), HOLZ, HOLZ.lightened(0.1), 0.015)
		"balkon":
			if a.y < 2.8:
				_decke(a, b)
				_bohlen(a + Vector3.ONE * e, b - Vector3.ONE * e, 0, 0.35, Color("b57c4c"), true)
			else:  # Brüstung: dichte Bretter mit Pfosten und Handlauf
				var l := 0 if b.x - a.x > b.z - a.z else 2
				_bohlen(a + Vector3(e, 0, e), b - Vector3(e, 0.1, e), 1, 0.27, HOLZ.lightened(0.12))
				var p := a
				var q := b
				p[2 - l] -= 0.03
				q[2 - l] += 0.03
				p.y = b.y - 0.1
				_block(p, q, HOLZ.darkened(0.12), HOLZ, 0.025)
		"aussentreppe":  # verputzter Sockel, darauf eine Steinstufe
			var c := HAUS[0 if (a.x + b.x) < 0.0 else 1] as Color
			var ein := Vector3(0, 0.0, 0.025 + e) if b.x - a.x < b.z - a.z else Vector3(0.025 + e, 0.0, 0)  # nur an den Seiten zurückgesetzt, sonst klaffen Fugen
			_glatt("putz", a + ein - Vector3(0, 0.02, 0), b - ein - Vector3(0, 0.1, 0), c.lerp(PUTZ_UNTEN, 0.6), c, 0.0, 1.3)
			_block(Vector3(a.x + e, b.y - 0.13, a.z + e), b - Vector3.ONE * e, STEIN.lerp(SAND, 0.5), STEIN_OBEN, 0.03, 0.08)
		"hecke":
			_hecke(a, b)
			for k in 22:
				var p := Vector3(f.z(a.x + 0.1, b.x - 0.1), b.y + f.z(0.0, 0.07), f.z(a.z + 0.05, b.z - 0.05))
				_bluete(p, 0.065, WEISS[1] if i % 2 else ROT[1])
		"crate":
			_holzkiste(a, b)
		"wagen":
			_heuwagen(a, b)
		"trockenmauer":
			_mauerwerk(a, Vector3(a.x + 0.4, b.y, b.z), 2, 0.42, 0.0, 0.7)
			_mauerwerk(Vector3(b.x - 0.4, a.y, a.z), b, 2, 0.42, 0.0, 0.7)
			_mauerwerk(Vector3(a.x + 0.4, a.y, a.z), Vector3(b.x - 0.4, b.y - 0.01, a.z + 0.35), 0, 0.42, 0.0, 0.5)
			_mauerwerk(Vector3(a.x + 0.4, a.y, b.z - 0.35), Vector3(b.x - 0.4, b.y - 0.01, b.z), 0, 0.42, 0.0, 0.5)
			_glatt("matt", Vector3(a.x + 0.1, 1.0, a.z + 0.1), Vector3(b.x - 0.1, b.y - 0.06, b.z - 0.1), Color("6b4a34"), Color("7a563b"))
			for k in 5:
				_busch(Vector3((a.x + b.x) * 0.5, b.y - 0.14, lerpf(a.z + 0.4, b.z - 0.4, k / 4.0)), 0.42, [ROT[1], WEISS[1], FLIEDER[1]][k % 3])
	f.biegen = Callable()


static func _hauslage(nr: int) -> Transform3D:
	return _lage(Plan.HAEUSER[nr])


static func _lage(h: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(h[2])), Vector3(h[0], 0, h[1]))


## Leicht krumm gebaut: wenige Zentimeter, damit Treffer und Bild zusammenpassen
static func _krumm(hin: Transform3D) -> Callable:
	var inv := hin.affine_inverse()
	return func(v: Vector3) -> Vector3:
		var q := inv * v
		q.x += 0.035 * sin(q.y * 1.15 + q.z * 0.5) * smoothstep(0.0, 1.0, q.y)
		q.z += 0.035 * sin(q.y * 1.3 + q.x * 0.42 + 1.0) * smoothstep(0.0, 1.0, q.y)
		q.y += 0.07 * sin(q.x * 0.75 + hin.origin.x) * cos(q.z * 0.6) * smoothstep(5.0, 6.0, q.y)
		return hin * q


## Lage einer Wand: x läuft an ihr entlang, +z zeigt nach außen
static func _an_wand(w: Array) -> Transform3D:
	var n := Vector3(0, 0, 1) if w[0] == 0 else Vector3(1, 0, 0)
	if w[6] < 0:
		n = -n
	var o := Vector3(0, 0, w[1]) if w[0] == 0 else Vector3(w[1], 0, 0)
	return Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), o)


func _baue_haus(nr: int) -> void:
	_hin = _hauslage(nr)
	f.biegen = _krumm(_hin)
	var ton: Color = HAUS[nr]
	for w: Array in Plan.WAENDE:
		var t := _an_wand(w)
		f.lage = _hin * t
		var s := signf(t.basis.x[w[0]])  # läuft die Wand hier rückwärts?
		var loecher: Array = (w[7] as Array).map(func(l: Array) -> Array: return [l[0] * s, l[1], l[2], l[3], l[4], l[5]])
		var x0 := minf(w[2] * s, w[3] * s)
		var x1 := maxf(w[2] * s, w[3] * s)
		var ab: float = 2.69 if w[4] == 2.9 and w[6] != 0 else w[4]  # außen läuft die Wand vor der Decke durch
		_lochwand(x0, x1, ab, w[5], Plan.DICK, loecher, ton.lerp(PUTZ_UNTEN, 0.6), ton, ton.lightened(0.05))
		if w[6] == 0:
			continue
		var fenster := loecher.filter(func(l: Array) -> bool: return l[5] == "fenster")
		for l: Array in loecher:
			match l[5]:
				"tor":
					_steinbogen(l, w[4], Plan.DICK)
				"blind":
					_fenster(l, Plan.DICK, LADEN[nr], 0, true)
				"fenster":  # zwei Fenster nebeneinander: Läden nur außen
					var neben := fenster.filter(func(q: Array) -> bool: return q != l and absf(q[0] - l[0]) < 1.6)
					_fenster(l, Plan.DICK, LADEN[nr], 0 if neben.is_empty() else (1 if neben[0][0] < l[0] else -1))
		if w[4] < 1.0:  # Sockel aus groben Steinen
			var x := x0 + 0.35
			while x < x1 - 0.5:
				var g := f.z(0.4, 0.8)
				if f.wuerfel.randf() < 0.75 and not loecher.any(func(l: Array) -> bool: return l[5] == "tor" and absf(x + g * 0.5 - l[0]) < l[1] * 0.5 + 0.4 + g * 0.5):
					f.stein("matt", Vector3(x, -0.05, 0.02), Vector3(x + g - 0.01, f.z(0.2, 0.42), Plan.DICK * 0.5 + f.z(0.04, 0.09)), STEIN.lerp(SAND, 0.4), STEIN_OBEN, 0.06, 2, 0.025)
				x += g
	f.lage = _hin
	for q: Array in [[6, 4, 1, 1, 0.0, 5.75], [6, -4, 1, -1, 0.0, 5.75], [-6, 4, -1, 1, 0.0, 5.75], [-6, -4, -1, -1, 0.0, 5.75], [5.4, 9.2, 1, 1, 0.0, 2.45], [-2.6, 9.2, -1, 1, 0.0, 2.45]]:
		_ecksteine(Vector3(q[0], 0, q[1]), Vector2(q[2], q[3]), q[4], q[5])
	for k in 8:  # Holzband zwischen den Stockwerken, vorn und an der Gartenseite
		f.balken("matt", Vector3(6.0, 2.8, -4.04 + k * 1.01), Vector3(6.0, 2.8, -4.04 + (k + 1) * 1.01), 0.16, 0.1, HOLZ.lightened(0.16))
		f.balken("matt", Vector3(-6.04 + k * 1.51, 2.796, -4.0), Vector3(-6.04 + (k + 1) * 1.51, 2.796, -4.0), 0.16, 0.1, HOLZ.lightened(0.16))
	# Dächer: unten Decke mit Balken, darüber die schrägen Ziegel
	var d := Plan.DACH
	f.dach(d["x"] * 2.0, d["z"] * 2.0, d["y"] + 0.03, d["hoch"], ZIEGEL, ZIEGEL_TIEF, HOLZ)
	_glatt("matt", Vector3(-5.8, d["y"] - 0.02, -3.8), Vector3(5.8, d["y"] + 0.02, 3.8), Color("a87246"), Color("a87246"))
	_b.lage = _hin
	_decke(Vector3(-6, d["y"], -4), Vector3(6, d["y"] + 0.2, 4))
	for k in 9:
		f.balken("matt", Vector3(-5.2 + k * 1.3, d["y"] - 0.07, -3.78), Vector3(-5.2 + k * 1.3, d["y"] - 0.07, 3.78), 0.16, 0.12, HOLZ.darkened(0.15))
	var p := Plan.PULT
	_pultdach(p["x0"], p["x1"], p["z0"], p["z1"], p["y"] + 0.05, p["hoch"], p["stufen"])
	_decke(Vector3(-2.6, p["y"], 4), Vector3(5.4, p["y"] + 0.1, 9.2))
	_glatt("matt", Vector3(-2.4, p["y"] - 0.02, 4.0), Vector3(5.2, p["y"] + 0.02, 9.0), Color("a87246"), Color("a87246"))
	for x: Array in [[-2.6, -1.0], [5.4, 1.0]]:  # Giebel der Remise
		var hoehe_bei := func(z: float) -> float: return p["y"] + p["hoch"] * (p["z1"] - z) / (p["z1"] - p["z0"])
		f.platt("putz", PackedVector3Array([Vector3(x[0], p["y"] - 0.01, 4.0), Vector3(x[0], p["y"] - 0.01, 9.2), Vector3(x[0], hoehe_bei.call(9.2), 9.2), Vector3(x[0], hoehe_bei.call(4.0), 4.0)]), Vector3(x[1], 0, 0), ton)
	for k in 6:
		f.balken("matt", Vector3(-1.9 + k * 1.3, p["y"] - 0.06, 4.05), Vector3(-1.9 + k * 1.3, p["y"] - 0.06, 9.0), 0.14, 0.12, HOLZ.darkened(0.15))
	_dielen()
	_fliesen(Vector2(-6.0, -4.0), Vector2(6.0, 4.0))
	_fliesen(Vector2(-2.6, 4.0), Vector2(5.4, 9.2))
	for z: float in [-3.35, 0.55]:  # Streben unter dem Balkon, links und rechts der Tür
		f.balken("matt", Vector3(-6.0, 1.95, z), Vector3(-7.6, 2.68, z), 0.13, 0.13, HOLZ.darkened(0.1))
	_schmuck(nr)
	f.biegen = Callable()
	f.lage = Transform3D.IDENTITY
	_b.lage = Transform3D.IDENTITY


## Wand im Haus wählen und dort etwas anbringen: Achse, Ort, Seite nach außen
func _wandlage(achse: int, fest: float, aussen: int) -> void:
	f.lage = _hin * _an_wand([achse, fest, 0, 0, 0, 0, aussen])


## Ranken, Blumen, Fässer und Krüge am Haus. Alles liegt an der Wand und steht nicht im Weg.
func _schmuck(nr: int) -> void:
	var bunt: Array = [ROT, FLIEDER][nr]
	_wandlage(2, 6.0, 1)  # Vorderseite, x läuft hier von rechts nach links: x = -z
	_ranke([Vector3(3.55, 0, 0), Vector3(3.45, 1.4, 0), Vector3(3.6, 2.9, 0), Vector3(3.35, 4.2, 0), Vector3(3.55, 5.4, 0)], 0.3, bunt, 9.0)
	_ranke([Vector3(3.3, 3.0, 0), Vector3(2.2, 2.75, 0), Vector3(1.0, 2.85, 0), Vector3(0.1, 2.7, 0)], 0.2, bunt, 8.0, false)
	_ranke([Vector3(-3.4, 0, 0), Vector3(-3.3, 1.5, 0), Vector3(-2.9, 2.75, 0), Vector3(-1.7, 2.95, 0), Vector3(-0.6, 2.8, 0)], 0.22, EFEU, 8.0)
	_wandlage(0, -4.0, -1)
	_ranke([Vector3(-5.4, 0, 0), Vector3(-5.2, 1.6, 0), Vector3(-5.5, 3.2, 0), Vector3(-5.0, 4.8, 0)], 0.38, bunt, 10.0)
	_ranke([Vector3(2.2, 0, 0), Vector3(2.1, 1.6, 0), Vector3(2.0, 3.0, 0), Vector3(2.4, 4.6, 0), Vector3(2.0, 5.5, 0)], 0.3, EFEU, 9.0)
	_ranke([Vector3(-1.6, 2.85, 0), Vector3(0.0, 2.75, 0), Vector3(1.8, 2.95, 0)], 0.16, bunt, 7.0, false)
	_wandlage(2, -6.0, -1)
	_ranke([Vector3(3.2, 0, 0), Vector3(3.1, 1.4, 0), Vector3(3.3, 3.2, 0), Vector3(3.0, 5.2, 0)], 0.3, bunt, 9.0)
	_wandlage(0, 9.2, 1)
	_ranke([Vector3(1.4, 0, 0), Vector3(1.3, 1.2, 0), Vector3(1.0, 2.3, 0), Vector3(-0.4, 2.4, 0)], 0.32, WEISS, 9.0)
	_ranke([Vector3(4.7, 0, 0), Vector3(4.8, 1.3, 0), Vector3(4.6, 2.4, 0)], 0.3, bunt, 9.0)
	_wandlage(2, 5.4, 1)
	_ranke([Vector3(-8.85, 0, 0), Vector3(-8.8, 1.4, 0), Vector3(-8.0, 2.45, 0), Vector3(-6.4, 2.5, 0), Vector3(-4.6, 2.55, 0)], 0.2, EFEU, 8.0)
	f.lage = _hin
	for q: Array in [[6.5, -0.05, 0.9], [6.42, 0.45, 0.66], [6.4, 2.95, 0.78], [-5.2, 3.3, 0.8], [-3.6, -3.4, 0.7], [4.9, 8.6, 0.85], [-2.05, 8.6, 0.9], [-1.5, 8.7, 0.6], [5.3, -3.35, 0.75], [-3.0, 9.0, 0.7]]:
		_krug(Vector3(q[0], 0, q[1]), q[2], [Color("c8673a"), Color("b9552f"), Color("d98a4e")][wuerfel(3)])
	for q: Array in [[4.3, -4.5], [5.2, -4.55], [0.5, 8.45], [1.45, 8.5], [-5.3, -3.25]]:
		_holzfass(Transform3D(Basis(Vector3.UP, f.z(0, 3)), Vector3(q[0], 0.0, q[1])))
	for q: Array in [[-1.9, -4.5, 0.5], [2.9, -4.55, 0.55], [2.3, 9.75, 0.6], [6.45, -3.2, 0.5], [-6.5, 2.9, 0.5], [5.95, 9.3, 0.5]]:
		_busch(Vector3(q[0], 0, q[1]), q[2], [Color.TRANSPARENT, WEISS[1], ROT[1]][wuerfel(3)])


## Lagerhaus in der Mitte: geschlossene Tore, Walmdach
func _lager() -> void:
	var q := Plan.LAGER
	f.lage = _lage(q)
	var hin := f.lage
	f.biegen = _krumm(hin)
	var hx: float = q[3]
	var hz: float = q[4]
	for w: Array in [[0, hz, 1, hx], [0, -hz, -1, hx], [2, hx, 1, hz], [2, -hx, -1, hz]]:
		f.lage = hin * _an_wand([w[0], w[1] - w[2] * 0.1, 0, 0, 0, 0, w[2]])
		var l: float = w[3]
		_lochwand(-l, l, 0.0, 2.26, 0.2, [], PUTZ.lerp(PUTZ_UNTEN, 0.6), PUTZ, PUTZ)
		var tore := [[-2.4, 1.3], [1.5, 1.3]] if w[0] == 0 else [[0.0, 1.2]]
		for t: Array in tore:
			var loch := [t[0], t[1], 0.0, 1.8, t[1] * 0.5, "tor"]
			_bogentuer(loch, 0.01, 0.145, 5, HOLZ)
			_steinbogen(loch, 0.0, 0.2, 0.26)
		if w[0] == 0:
			_fenster([-0.45, 0.7, 1.0, 1.75, 0.0, "blind"], 0.2, LADEN[0], 0, true)
			_fenster([3.2, 0.7, 1.0, 1.75, 0.0, "blind"], 0.2, LADEN[0], 0, true)
			_ranke([Vector3(0.45, 0, 0.1), Vector3(0.4, 1.2, 0.1), Vector3(-0.3, 2.0, 0.1), Vector3(-1.5, 2.1, 0.1)], 0.18, ROT if w[2] > 0 else EFEU, 9.0)
	f.lage = hin
	for e: Array in [[hx, hz, 1, 1], [hx, -hz, 1, -1], [-hx, hz, -1, 1], [-hx, -hz, -1, -1]]:
		_ecksteine(Vector3(e[0], 0, e[1]), Vector2(e[2], e[3]), 0.0, 2.2)
	f.dach(hx * 2.0 + 0.7, hz * 2.0 + 0.7, 2.28, 0.95, ZIEGEL, ZIEGEL_TIEF, HOLZ)
	f.biegen = Callable()
	_holzfass(Transform3D(Basis(Vector3.UP, 0.4), Vector3(hx + 0.45, 0, -0.85)))
	_krug(Vector3(hx + 0.35, 0, 0.95), 0.8, Color("c8673a"))
	_krug(Vector3(0.75, 0, hz + 0.3), 0.72, Color("b9552f"))
	_krug(Vector3(-0.9, 0, -hz - 0.3), 0.75, Color("d98a4e"))
	f.lage = Transform3D.IDENTITY


## Pizza auf dem Schieber, sie liegt im Ofenmaul. Der Stiel zeigt nach vorn und endet kurz hinter der Steinplatte.
func _pizza(o: Transform3D) -> void:
	var alt := f.lage
	f.lage = o
	var holz := Color("d9a566")
	var blatt := PackedVector3Array()
	for k in 13:  # rundes Blatt, zum Stiel hin schmaler
		var w := PI + PI * k / 12.0
		blatt.append(Vector3(cos(w) * 0.25, 0.0, sin(w) * 0.25))
	blatt.append_array([Vector3(0.25, 0, 0.12), Vector3(0.05, 0, 0.27), Vector3(-0.05, 0, 0.27), Vector3(-0.25, 0, 0.12)])
	var unten := PackedVector3Array()
	for p in blatt:
		unten.append(p - Vector3(0, 0.022, 0))
	f.platt("matt", blatt, Vector3.UP, holz)
	for i in blatt.size():
		var j := (i + 1) % blatt.size()
		f.platt("matt", PackedVector3Array([unten[i], unten[j], blatt[j], blatt[i]]), (blatt[i] + blatt[j]).normalized(), holz.darkened(0.25))
	f.balken("matt", Vector3(0, -0.005, 0.24), Vector3(0, 0.0, 0.66), 0.05, 0.035, holz.darkened(0.08))
	# Teig mit dickem Rand, Tomate, Käse, Basilikum. Leuchtet leicht im Feuerschein.
	var teig := Color("d08a42", 0.0)
	var n := 16
	for k in n:
		var u0 := TAU * k / n
		var u1 := TAU * (k + 1) / n
		var a := Vector3(cos(u0), 0, sin(u0))
		var b := Vector3(cos(u1), 0, sin(u1))
		var fleck := teig.darkened(f.z(0.0, 0.28))
		var hoch := Vector3(0, 0.042, 0)
		f.platt("glut", PackedVector3Array([a * 0.215, b * 0.215, b * 0.205 + hoch * 0.8, a * 0.205 + hoch * 0.8]), a + b, fleck.darkened(0.25))
		f.platt("glut", PackedVector3Array([a * 0.205 + hoch * 0.8, b * 0.205 + hoch * 0.8, b * 0.185 + hoch, a * 0.185 + hoch]), Vector3.UP, fleck)
		f.platt("glut", PackedVector3Array([a * 0.185 + hoch, b * 0.185 + hoch, b * 0.165 + hoch * 0.5, a * 0.165 + hoch * 0.5]), Vector3.UP, fleck.darkened(0.1))
		f.tri("glut", hoch * 0.5, a * 0.166 + hoch * 0.5, b * 0.166 + hoch * 0.5, Vector3.UP, Vector3.UP, Vector3.UP, Color("c0301a", 0.0), Color("b02814", 0.0), Color("b02814", 0.0))
	for q: Array in [[0.0, 0.01, 0.052], [0.1, 0.03, 0.045], [-0.09, 0.05, 0.048], [0.03, -0.1, 0.046], [-0.08, -0.07, 0.04], [0.02, 0.11, 0.042], [0.1, -0.06, 0.032]]:  # Mozzarella
		var c := Color("f3dc9c", 0.0).darkened(f.z(0.0, 0.08))
		var y := 0.0265 + f.z(0.0, 0.003)
		for k in 7:
			var a := Vector3(q[0] + cos(TAU * k / 7.0) * q[2], y - 0.006, q[1] + sin(TAU * k / 7.0) * q[2] * 0.85)
			var b := Vector3(q[0] + cos(TAU * (k + 1) / 7.0) * q[2], y - 0.006, q[1] + sin(TAU * (k + 1) / 7.0) * q[2] * 0.85)
			f.tri("glut", Vector3(q[0], y + 0.004, q[1]), a, b, Vector3.UP, Vector3.UP, Vector3.UP, c, c.darkened(0.1), c.darkened(0.1))
	for q: Array in [[0.05, 0.05, 0.4], [-0.04, -0.02, 2.2], [0.06, -0.03, 4.0], [-0.03, 0.1, 5.3], [-0.12, -0.01, 1.2]]:  # Basilikum
		var d := Vector3(cos(q[2]), 0.0, sin(q[2])) * 0.045
		var s := Vector3(-d.z, 0, d.x) * 0.45
		var m := Vector3(q[0], 0.041, q[1])
		f.tri("glut", m - d, m + s, m + d + Vector3(0, 0.008, 0), Vector3.UP, Vector3.UP, Vector3.UP, Color("2f7a26", 0.0), Color("4f9e35", 0.0), Color("3f8c2c", 0.0))
		f.tri("glut", m - d, m - s, m + d + Vector3(0, 0.008, 0), Vector3.UP, Vector3.UP, Vector3.UP, Color("266a20", 0.0), Color("3f8c2c", 0.0), Color("357f28", 0.0))
	f.lage = alt


## Pizzaofen: gemauerter Sockel, verputzter Aufbau mit rundem Maul, Kuppel aus Ziegelringen und Schornstein mit Rauch
func _ofen(hin: Transform3D) -> void:
	var mund := [0.0, 1.14, 0.8, 1.56, 0.5, "tor"]
	var c := Vector3(5.6, 0, 0)
	f.lage = hin
	var a := Vector3(4.5, 0, -1.15)
	var b := Vector3(6.7, 0.74, 1.15)
	_mauerwerk(a, Vector3(b.x, b.y, a.z + 0.4), 0, 0.36, 0.0, 0.62)
	_mauerwerk(Vector3(a.x, 0, b.z - 0.4), b, 0, 0.36, 0.0, 0.62)
	_mauerwerk(Vector3(a.x, 0, a.z + 0.4), Vector3(a.x + 0.4, b.y - 0.01, b.z - 0.4), 2, 0.36, 0.0, 0.62)
	_mauerwerk(Vector3(b.x - 0.4, 0, a.z + 0.4), Vector3(b.x, b.y - 0.01, b.z - 0.4), 2, 0.36, 0.0, 0.62)
	# Aufbau: drei geschlossene Seiten, vorn bleibt das Maul offen
	_glatt("putz", Vector3(4.53, 0.7, -1.12), Vector3(6.642, 1.88, -0.62), PUTZ_UNTEN, PUTZ)
	_glatt("putz", Vector3(4.53, 0.7, 0.62), Vector3(6.642, 1.88, 1.12), PUTZ_UNTEN, PUTZ)
	_glatt("putz", Vector3(4.53, 0.7, -0.63), Vector3(5.0, 1.88, 0.63), PUTZ_UNTEN, PUTZ)
	for q: Array in [[4.44, 4.95, -1.2, 1.2], [6.2, 6.76, -1.2, 1.2], [4.95, 6.2, -1.2, -0.75], [4.95, 6.2, 0.75, 1.2]]:  # Gesims
		_block(Vector3(q[0], 1.84, q[2]), Vector3(q[1], 1.98, q[3]), STEIN.lerp(SAND, 0.4), STEIN_OBEN, 0.03)
	# Kuppel: versetzte Ziegelringe
	var ringe := 6
	for r in ringe:
		var w0 := PI * 0.5 * r / ringe
		var w1 := PI * 0.5 * (r + 1) / ringe
		var n: int = [17, 17, 15, 12, 9, 5][r]
		for k in n:
			var ton := ZIEGEL.lerp(ZIEGEL_TIEF, f.z(0.0, 0.7)).lerp(SAND, f.z(0.0, 0.2))
			var u0: float = TAU * (k + 0.5 * (r % 2)) / n + 0.02
			var u1: float = TAU * (k + 1 + 0.5 * (r % 2)) / n - 0.02
			var aus := f.z(1.0, 1.02)
			var pkt := func(u: float, w: float, g: float) -> Vector3: return c + Vector3(cos(u) * cos(w) * 1.1 * g, 1.95 + sin(w) * 0.72 * g, sin(u) * cos(w) * 1.1 * g)
			var e := [pkt.call(u0, w0 + 0.012, aus), pkt.call(u1, w0 + 0.012, aus), pkt.call(u1, w1 - 0.012, aus), pkt.call(u0, w1 - 0.012, aus)]
			var t := [pkt.call(u0 - 0.02, w0, 0.965), pkt.call(u1 + 0.02, w0, 0.965), pkt.call(u1 + 0.02, w1, 0.965), pkt.call(u0 - 0.02, w1, 0.965)]
			var m: Vector3 = (e[0] + e[1] + e[2] + e[3]) * 0.25 - c - Vector3(0, 1.7, 0)
			f.platt("matt", PackedVector3Array(e), m.normalized(), ton)
			for i in 4:
				var j := (i + 1) % 4
				f.platt("matt", PackedVector3Array([t[i], t[j], e[j], e[i]]), (m.normalized() + ((e[i] + e[j]) * 0.5 - (e[0] + e[2]) * 0.5).normalized()).normalized(), ton.darkened(0.12))
	# Schornstein
	_mauerwerk(Vector3(4.56, 1.9, -0.21), Vector3(4.98, 3.46, 0.21), 0, 0.22, 0.0, 0.42)
	for q: Array in [[4.5, 4.6, -0.27, 0.27], [4.94, 5.04, -0.27, 0.27], [4.6, 4.94, -0.27, -0.17], [4.6, 4.94, 0.17, 0.27]]:
		_block(Vector3(q[0], 3.44, q[2]), Vector3(q[1], 3.62, q[3]), ZIEGEL, ZIEGEL.lightened(0.15), 0.02)
	f.platt("matt", PackedVector3Array([Vector3(4.6, 3.5, -0.17), Vector3(4.94, 3.5, -0.17), Vector3(4.94, 3.5, 0.17), Vector3(4.6, 3.5, 0.17)]), Vector3.UP, Color("2a1c22"))
	# Vorderseite mit rundem Maul
	f.lage = hin * _an_wand([2, 6.6, 0, 0, 0, 0, 1])
	var n := 16
	for i in n:
		var x0: float = -mund[1] * 0.5 * cos(PI * i / n)
		var x1: float = -mund[1] * 0.5 * cos(PI * (i + 1) / n)
		var y0 := _bogen(mund, x0)
		var y1 := _bogen(mund, x1)
		f.platt("putz", PackedVector3Array([Vector3(x0, y0, 0.05), Vector3(x1, y1, 0.05), Vector3(x1, 1.88, 0.05), Vector3(x0, 1.88, 0.05)]), Vector3.BACK, PUTZ)
		# innen: vorn rußig, hinten glüht der Stein
		var inn := Vector3(-(x0 + x1), 1.0 - (y0 + y1) * 0.5, 0).normalized()
		var h := [Vector3(x0, y0, 0.05), Vector3(x1, y1, 0.05), Vector3(x1, y1, -0.95), Vector3(x0, y0, -0.95)]
		var vorn := Color("33201c", 0.0)
		var tief := Color("a8481a", 0.0)
		f.tri("glut", h[0], h[1], h[2], inn, inn, inn, vorn, vorn, tief)
		f.tri("glut", h[0], h[2], h[3], inn, inn, inn, vorn, tief, tief)
		f.platt("glut", PackedVector3Array([Vector3(x0, 0.76, -0.94), Vector3(x1, 0.76, -0.94), h[2] + Vector3(0, 0.01, 0.01), h[3] + Vector3(0, 0.01, 0.01)]), Vector3.BACK, Color("d06a24", 0.0).lerp(tief, absf(x0 + x1)))
	var br: float = mund[1] * 0.5
	for s: float in [-1.0, 1.0]:
		f.platt("putz", PackedVector3Array([Vector3(s * br, 0.7, 0.05), Vector3(s * 1.12, 0.7, 0.05), Vector3(s * 1.12, 1.88, 0.05), Vector3(s * br, 1.88, 0.05)]), Vector3.BACK, PUTZ)
		f.platt("glut", PackedVector3Array([Vector3(s * br, 0.78, 0.05), Vector3(s * br, 0.78, -0.95), Vector3(s * br, _bogen(mund, s * br), -0.95), Vector3(s * br, _bogen(mund, s * br), 0.05)]), Vector3(-s, 0, 0), Color("5c2c1c", 0.0))
	var bv := Color("6e3a22", 0.0)
	var bh := Color("ffa038", 0.0)
	f.tri("glut", Vector3(-br, 0.8, 0.05), Vector3(br, 0.8, 0.05), Vector3(br, 0.8, -0.95), Vector3.UP, Vector3.UP, Vector3.UP, bv, bv, bh)
	f.tri("glut", Vector3(-br, 0.8, 0.05), Vector3(br, 0.8, -0.95), Vector3(-br, 0.8, -0.95), Vector3.UP, Vector3.UP, Vector3.UP, bv, bh, bh)
	_ton = [ZIEGEL_TIEF, ZIEGEL, ZIEGEL.lightened(0.2)]
	_steinbogen(mund, 0.8, 0.2, 0.2)
	_ton = [STEIN, SAND, STEIN_OBEN]
	f.stein("matt", Vector3(-0.82, 0.66, 0.0), Vector3(0.82, 0.805, 0.3), STEIN.lerp(SAND, 0.4), STEIN_OBEN, 0.02, 2, 0.03)
	for q: Array in [[-0.46, -0.52, -0.02, -0.72], [-0.4, -0.8, 0.08, -0.6], [-0.28, -0.46, -0.16, -0.88]]:  # Scheite
		f.rohr("matt", [Vector3(q[0], 0.86, q[1]), Vector3(q[2], 0.9, q[3])], [0.055, 0.05], 6, Color("4a2a1c"), Color("7a4426"))
	for k in 14:  # Glut
		var o := Vector3(f.z(-0.46, 0.12), 0.8, f.z(-0.86, -0.45))
		f.rohr("glut", [o, o + Vector3(f.z(-0.02, 0.02), f.z(0.04, 0.08), 0)], [0.05, 0.02], 5, Color("e8481a", 0.0), Color("ffc04a", 0.0))
	_flamme(Vector3(-0.34, 0.86, -0.68), 0.2)
	_flamme(Vector3(-0.1, 0.86, -0.72), 0.25)
	_flamme(Vector3(-0.2, 0.85, -0.5), 0.13, 3)
	_pizza(f.lage * Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.RIGHT, 0.1), Vector3(0.13, 0.85, -0.14)))
	_rauch(hin * Vector3(4.77, 3.55, 0))


## Gang aus aufrechten Steinen mit Decksteinen, wie ein altes Großsteingrab. Am Ende steht ein Pizzaofen.
func _gang() -> void:
	f.lage = _lage(Plan.GANG)
	_b.lage = f.lage
	_decke(Vector3(-4.2, 2.9, -1.4), Vector3(4.2, 3.2, 1.4))
	_glatt("matt", Vector3(-4.12, 0, -1.3), Vector3(4.12, 0.33, 1.3), STEIN.darkened(0.4), STEIN.darkened(0.35))
	var x := -4.2
	while x < 4.15:  # Boden
		var l := minf(f.z(1.0, 1.5), 4.2 - x)
		if 4.2 - x - l < 0.5:
			l = 4.2 - x
		var m := f.z(-0.4, 0.4)
		f.stein("matt", Vector3(x + 0.008, -0.05, -1.4), Vector3(x + l - 0.008, 0.4, m - 0.008), STEIN.lerp(SAND, 0.35), STEIN_OBEN, 0.012, 2, 0.035)
		f.stein("matt", Vector3(x + 0.008, -0.05, m + 0.008), Vector3(x + l - 0.008, 0.4, 1.4), STEIN.lerp(SAND, 0.45), STEIN_OBEN, 0.012, 2, 0.035)
		x += l
	for s: float in [-1.0, 1.0]:
		_glatt("matt", Vector3(-4.05, 0.3, s * 1.23 - 0.05), Vector3(4.1, 2.95, s * 1.23 + 0.05), STEIN.darkened(0.45), STEIN.darkened(0.4))
		x = -4.2
		while x < 4.15:
			var l := minf(f.z(0.95, 1.45), 4.2 - x)
			if 4.2 - x - l < 0.6:
				l = 4.2 - x
			var aus := f.z(1.33, 1.52)
			f.lage = _lage(Plan.GANG) * Transform3D(Basis(Vector3.BACK, f.z(-0.012, 0.012)) * Basis(Vector3.RIGHT, s * f.z(-0.012, 0.012)), Vector3.ZERO)
			f.stein("matt", Vector3(x + 0.01, -0.05, minf(s * 1.07, s * aus)), Vector3(x + l - 0.01, 2.98, maxf(s * 1.07, s * aus)), STEIN.lerp(SAND, f.z(0.05, 0.5)).lightened(f.z(0, 0.14)), STEIN_OBEN, 0.05, 8, 0.07)
			f.lage = _lage(Plan.GANG)
			for k in 2:
				f.grasbueschel("blatt", Vector3(x + f.z(0, l), 0, s * f.z(1.55, 1.75)), 22, f.z(0.3, 0.55), 0.18, Color("7f9238"), Color("d8d058"))
			x += l
	f.stein("matt", Vector3(3.86, 0.3, -1.08), Vector3(4.2, 2.95, 0.05), STEIN, STEIN_OBEN, 0.02, 3, 0.045)
	f.stein("matt", Vector3(3.86, 0.3, 0.05), Vector3(4.2, 2.95, 1.08), STEIN.darkened(0.04), STEIN_OBEN, 0.02, 3, 0.045)
	_glatt("matt", Vector3(-4.1, 2.93, -1.3), Vector3(4.1, 3.05, 1.3), STEIN.darkened(0.4), STEIN.darkened(0.4))
	x = -4.42
	while x < 4.4:
		var l := minf(f.z(1.35, 1.9), 4.42 - x)
		if 4.42 - x - l < 0.8:
			l = 4.42 - x
		f.stein("matt", Vector3(x + 0.01, 2.89, -1.56 - f.z(0, 0.08)), Vector3(x + l - 0.01, 3.36 + f.z(-0.1, 0.08), 1.56 + f.z(0, 0.08)), STEIN.lerp(SAND, 0.2).lightened(f.z(0.0, 0.1)), STEIN_OBEN, 0.06, 7, 0.06)
		x += l
	var hin := f.lage
	for s: int in [-1, 1]:
		f.lage = hin * _an_wand([0, s * 1.42, 0, 0, 0, 0, s])
		_ranke([Vector3(-2.9, 0, 0), Vector3(-2.7, 1.3, 0), Vector3(-3.1, 2.6, 0), Vector3(-2.2, 3.1, 0.1), Vector3(-0.8, 3.15, 0.1)], 0.28, EFEU, 9.0)
		_ranke([Vector3(2.5, 0, 0), Vector3(2.4, 1.5, 0), Vector3(2.7, 2.9, 0)], 0.28, ROT if s > 0 else EFEU, 9.0)
	_ofen(hin)
	f.lage = Transform3D.IDENTITY
	_b.lage = Transform3D.IDENTITY


## Kleines Haus im Garten, geschlossen
func _haeuschen(q: Array, nr: int) -> void:
	var hin := _lage(q)
	f.biegen = _krumm(hin)
	var ton: Color = [Color("f4ecdc"), Color("f6dcb0"), Color("eec8a4"), Color("f4ecdc")][nr]
	for w: Array in [[0, q[4], 1, q[3]], [0, -q[4], -1, q[3]], [2, q[3], 1, q[4]], [2, -q[3], -1, q[4]]]:
		f.lage = hin * _an_wand([w[0], w[1] - w[2] * 0.1, 0, 0, 0, 0, w[2]])
		_lochwand(-w[3], w[3], 0.0, 1.92, 0.2, [], ton.lerp(PUTZ_UNTEN, 0.6), ton, ton)
		if w[0] == 0:
			var loch := [0.0, 0.85, 0.0, 1.5, 0.42, "tor"]
			_bogentuer(loch, 0.01, 0.145, 4, HOLZ)
			_steinbogen(loch, 0.0, 0.2, 0.24)
		else:
			_fenster([0.0, 0.62, 0.85, 1.55, 0.0, "blind"], 0.2, LADEN[nr % 2], 0, true)
			_ranke([Vector3(-w[3] + 0.25, 0, 0.1), Vector3(-w[3] + 0.3, 1.0, 0.1), Vector3(-w[3] + 0.6, 1.8, 0.1)], 0.18, [ROT, EFEU, FLIEDER, WEISS][nr], 9.0)
	f.lage = hin
	f.dach(q[3] * 2.0 + 0.5, q[4] * 2.0 + 0.5, 1.93, 0.75, ZIEGEL, ZIEGEL_TIEF, HOLZ)
	f.biegen = Callable()
	f.lage = Transform3D.IDENTITY


func _umgebung() -> void:
	f.biegen = Callable()
	f.lage = Transform3D.IDENTITY
	for i in 2:
		_baue_haus(i)
	_lager()
	_gang()
	for i in Plan.HAEUSCHEN.size():
		_haeuschen(Plan.HAEUSCHEN[i], i)
	for q: Array in Plan.BAEUME:
		_baum_nah(Vector3(q[0], 0, q[1]), q[2])
		for k in 3:
			_busch(Vector3(q[0], 0, q[1]) + Vector3(0.75, 0, 0).rotated(Vector3.UP, k * 2.1 + q[0]), f.z(0.38, 0.5), [Color.TRANSPARENT, WEISS[1], ROT[1]][k])
		for k in 6:
			f.grasbueschel("blatt", Vector3(q[0] + f.z(-0.9, 0.9), 0, q[1] + f.z(-0.9, 0.9)), 22, f.z(0.3, 0.5), 0.2, Color("7f9238"), Color("d8d058"))
	_an_mauern()
	_wiese()
	_saum(["mauer", "haus", "haeuschen", "lager", "gang", "trockenmauer", "aussentreppe"], [Color("77883a"), Color("c9c862"), Color("5f9440")], WEISS[1])
	for q: Array in [[-24, -17.5, 6.5], [-17.5, -17.6, 7.5], [-37.5, 6.0, 7.0], [-22.5, 11.5, 6.0], [-15.5, 12.4, 7.2], [17, 12.6, 7.4], [24.5, 9.8, 6.2], [37.5, -9.8, 7.0], [15.5, -18.4, 6.8], [36, 6.5, 6.4]]:
		if _draussen(q[0], q[1]):
			_baum_spitz(f, Vector3(q[0], hoehe(q[0], q[1]), q[1]), q[2])
	for q: Array in [[-10.2, -15.6, 0.95], [-29, 11.5, 1.05], [10.8, 13.2, 1.0], [31.5, 9.2, 0.9], [4.6, -18.6, 1.05], [-39.6, -11.5, 1.0], [27.5, -19.5, 1.0]]:
		if _draussen(q[0], q[1]):
			_baum_rund(f, Vector3(q[0], hoehe(q[0], q[1]), q[1]), q[2])
	_dorf()


## Innen am Fuß der Mauern: Ranken, Büsche, Gräser, Blumen und Steine
func _an_mauern() -> void:
	var nr := 0
	for i in karte.fest:
		if karte.arten[i] != "mauer":
			continue
		var t := _ort((karte.kern_von[i] + karte.kern_bis[i]) * 0.5, karte.winkel[i])
		t.origin.y = 0.0
		var l := (karte.kern_bis[i].x - karte.kern_von[i].x) * 0.5
		if t.basis.z.dot(Vector3(t.origin.x * 0.4, 0, t.origin.z)) > 0.0:
			t = t * Transform3D(Basis(Vector3.UP, PI))
		t = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.2))
		var x := -l + f.z(0.4, 1.0)
		while x < l - 0.3:
			var o := t * Vector3(x, 0, 0)
			if _frei(t * Vector3(x, 0, 0.75), 0.3):
				match nr % 6:
					0, 3:
						f.lage = t
						var r := func(u: float, y: float) -> Vector3: return Vector3(clampf(x + u, 0.45 - l, l - 0.45), y, 0)  # nie über das Mauerende hinaus
						var farben: Array = [ROT, EFEU, FLIEDER, EFEU, WEISS, ROT][nr / 3 % 6]
						if nr % 4 < 2:  # klettert hinauf
							_ranke([r.call(0, 0), r.call(0.15, 1.1), r.call(-0.1, 2.2), r.call(0.9, 2.55)], 0.32, farben, 8.0)
						else:  # hängt über die Mauer
							_ranke([r.call(-0.9, 2.55), r.call(0, 2.5), r.call(0.7, 2.5)], 0.3, farben, 7.0, false)
							_ranke([r.call(0, 2.4), r.call(0.1, 1.5)], 0.25, farben, 9.0, false)
						f.lage = Transform3D.IDENTITY
					1, 4:
						_busch(t * Vector3(x, 0, 0.42), f.z(0.45, 0.6), [Color.TRANSPARENT, ROT[1], WEISS[1], Color.TRANSPARENT][nr / 2 % 4])
					2:
						for k in 3:
							var g := 0.12 + k * 0.06 + f.z(0, 0.04)  # nie gleich hoch
							f.lage = t * Transform3D(Basis(Vector3.UP, f.z(0, TAU)), Vector3(x + f.z(-0.5, 0.5), 0, f.z(0.2, 0.35)))
							f.stein("matt", Vector3(-g, -0.05, -g), Vector3(g, g * 1.1, g), STEIN.lerp(SAND, 0.3), STEIN_OBEN, 0.18, 4, 0.03)
						f.lage = Transform3D.IDENTITY
				for k in 2:
					o = t * Vector3(x + f.z(-0.9, 0.9), 0, f.z(0.2, 0.55))
					f.grasbueschel("blatt", o, 24, f.z(0.32, 0.55), 0.22, Color("7f9238"), Color("d8d058"))
				o = t * Vector3(x + f.z(-0.8, 0.8), 0, f.z(0.5, 1.1))
				_blume(o, f.z(0.16, 0.3), [Color("e8452f"), Color("fff4da"), Color("f2a53a")][wuerfel(3)])
			nr += 1
			x += f.z(1.1, 1.8)


## Pflaster im Hof, Wege, niedrige Gräser und Blumen auf der Wiese
func _wiese() -> void:
	var orte := []
	for r in 5:
		var n := 6 + r * 7
		for k in n:
			var w := TAU * (k + 0.5 * (r % 2)) / n
			orte.append([Vector3(0.6 + cos(w) * (0.9 + r * 1.45), 0, 0.2 + sin(w) * (0.9 + r * 1.45)), 0.5])
	for w: Array in [[Vector3(7.5, 0, 0.5), Vector3(10.0, 0, 0.6)], [Vector3(-6.4, 0, -1.2), Vector3(-9.6, 0, -1.6)], [Vector3(25.5, 0, 3.5), Vector3(30, 0, -3)], [Vector3(-23.5, 0, -7.5), Vector3(-29.5, 0, -3.2)], [Vector3(0.4, 0, 7.5), Vector3(0, 0, 13)], [Vector3(-1, 0, -7.4), Vector3(-1.5, 0, -11)], [Vector3(-14, 0, -11), Vector3(-26, 0, -9)], [Vector3(14, 0, 5.8), Vector3(26, 0, 2.5)]]:
		var n := int(w[0].distance_to(w[1]) / 0.75)
		for k in n + 1:
			orte.append([w[0].lerp(w[1], float(k) / n) + Vector3(f.z(-0.4, 0.4), 0, f.z(-0.4, 0.4)), 0.36])
	for q: Array in orte:
		var o: Vector3 = q[0] + Vector3(f.z(-0.15, 0.15), 0, f.z(-0.15, 0.15))
		if _frei(o, 0.45):
			_trittstein(o, q[1] * f.z(0.8, 1.2))
	for i in 720:
		var o := Vector3(f.z(-36, 36), 0, f.z(-14, 14))
		if Vector2(o.x - 0.6, o.z - 0.2).length() < 7.5 or not _frei(o, 0.35) or _draussen(o.x, o.z):
			continue
		if i % 3 == 0:
			for k in 3:
				_blume(o + Vector3(f.z(-0.5, 0.5), 0, f.z(-0.5, 0.5)), f.z(0.14, 0.28), Color("e8452f") if i % 2 else Color("fff4da"))
		else:
			if i % 7 == 0:
				var g := f.z(0.05, 0.14)
				f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), o + Vector3(0.4, 0, 0.1))
				f.quader("matt", Vector3(-g, -g * 0.4, -g), Vector3(g, g, g), STEIN.lerp(SAND, 0.3), STEIN_OBEN, g * 0.5, 0.02)
				f.lage = Transform3D.IDENTITY
			f.grasbueschel("blatt", o, 18, f.z(0.24, 0.5), 0.24, Color("8f9a3a"), Color("e6d264"))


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


func _waechst(o: Vector3) -> bool:
	return _frei(o, 0.0) and not _draussen(o.x, o.z)


## Terrakotta: ein durchgehendes Raster aus gleich großen Fliesen mit schmaler, heller Fuge
func _fliesen(a: Vector2, b: Vector2) -> void:
	f.platt("matt", PackedVector3Array([Vector3(a.x, 0.008, a.y), Vector3(b.x, 0.008, a.y), Vector3(b.x, 0.008, b.y), Vector3(a.x, 0.008, b.y)]), Vector3.UP, Color("b48662"))
	var nx := roundi((b.x - a.x) / 0.5)
	var nz := roundi((b.y - a.y) / 0.5)
	var g := Vector2((b.x - a.x) / nx, (b.y - a.y) / nz)
	for i in nx:
		for k in nz:
			var p := a + Vector2(i, k) * g + Vector2(0.006, 0.006)
			var q := a + Vector2(i + 1, k + 1) * g - Vector2(0.006, 0.006)
			f.platt("matt", PackedVector3Array([Vector3(p.x, 0.018, p.y), Vector3(q.x, 0.018, p.y), Vector3(q.x, 0.018, q.y), Vector3(p.x, 0.018, q.y)]), Vector3.UP, Color("c97f56").lerp(Color("bd7048"), f.z(0.0, 1.0)))


## Holzboden im Obergeschoss: die Dielen laufen über alle Teile der Decke durch, an der Treppe sitzt ein Rahmen
func _dielen() -> void:
	var n := 20
	var breit := 8.0 / n
	for t: Array in Plan.TEILE:
		if t[0] != "boden":
			continue
		_decke(Vector3(t[1], t[3], t[5]), Vector3(t[2], t[4], t[6]))
		if t[6] - t[5] < 0.5:  # steckt in der Wand
			continue
		for k in n:
			var z0 := maxf(maxf(-4.0 + k * breit, t[5]), -3.85)
			var z1 := minf(minf(-4.0 + (k + 1) * breit, t[6]), 3.85)
			if z1 - z0 < 0.02:
				continue
			var x := -6.0 - fposmod(k * 1.37, 3.4)
			while x < 6.0:
				var x0 := maxf(maxf(x, t[1]), -5.85)
				var x1 := minf(minf(x + 3.4, t[2]), 5.85)
				if x1 - x0 > 0.02:
					var ton := Color("c48a58").darkened(fposmod(sin(k * 12.9 + roundf(x * 10.0) * 7.3) * 43.7, 1.0) * 0.13)
					_glatt("matt", Vector3(x0 + 0.003, t[3] + 0.004, z0 + 0.004), Vector3(x1 - 0.003, t[4] - 0.004, z1 - 0.004), ton, ton)
				x += 3.4
		for k in 8:  # Balken unter der Decke
			var x := -5.25 + k * 1.5
			if x > t[1] + 0.1 and x < t[2] - 0.1:
				_glatt("matt", Vector3(x - 0.07, t[3] - 0.07, maxf(t[5], -3.85)), Vector3(x + 0.07, t[3] + 0.02, minf(t[6], 3.85)), HOLZ.darkened(0.2), HOLZ.darkened(0.2))
	_block(Vector3(-2.45, 2.66, 1.76), Vector3(2.45, 2.88, 1.875), HOLZ, HOLZ.lightened(0.1), 0.015)
	_block(Vector3(2.375, 2.66, 1.87), Vector3(2.5, 2.88, 3.75), HOLZ, HOLZ.lightened(0.1), 0.015)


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
	for h: Array in Plan.HAEUSER:  # nichts wächst im Haus
		var q := _lage(h).affine_inverse() * o
		if (absf(q.x) < 6.0 and absf(q.z) < 4.0) or (absf(q.x - 1.4) < 4.1 and q.z > 3.0 and q.z < 9.3):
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
	for q: Array in [[-70, -150, 16, 7], [40, -190, 22, 10], [110, -140, 14, 6]]:
		_felsinsel(Vector3(q[0], -8.6, q[1]), q[2], q[3] * 1.9)
	fern.lage = Transform3D.IDENTITY


## Felsige Insel am Horizont: unten steil, oben ein schiefer, bewachsener Buckel
func _felsinsel(o: Vector3, r: float, hoch: float) -> void:
	const SEITEN := 18
	var ringe := [[1.0, 0.0], [0.93, 0.3], [0.78, 0.52], [0.5, 0.76], [0.24, 0.93], [0.0, 1.0]]  # Weite und Höhe
	var gipfel := f.z(-0.3, 0.3)
	var netz := []
	for k in ringe.size():
		var reihe := []
		for i in SEITEN:
			var w := TAU * i / SEITEN
			var weit: float = ringe[k][0] * r * (1.0 + 0.16 * sin(w * 2.0 + o.x) + 0.08 * sin(w * 5.0 + o.z) + f.z(-0.05, 0.05))
			var y: float = ringe[k][1] * hoch * (1.0 + 0.3 * cos(w + o.x) * (1.0 - ringe[k][1]) + (f.z(-0.07, 0.07) if k < ringe.size() - 1 else 0.0))
			reihe.append(o + Vector3(cos(w) * weit + gipfel * r * ringe[k][1], y if k else 0.0, sin(w) * weit * 0.6))
		netz.append(reihe)
	for k in ringe.size() - 1:
		for i in SEITEN:
			var j := (i + 1) % SEITEN
			for d: Array in [[netz[k][i], netz[k][j], netz[k + 1][j]], [netz[k][i], netz[k + 1][j], netz[k + 1][i]]]:
				var n: Vector3 = (d[1] - d[0]).cross(d[2] - d[0])
				if n.length() < 0.001:
					continue
				n = n.normalized() * (1.0 if n.y >= 0.0 else -1.0)
				var c := STEIN.lerp(SAND, 0.4) if n.y < 0.72 else Color("b9c25a")
				fern.platt("matt", PackedVector3Array(d), n, c.darkened(f.z(0.0, 0.1)))


func _gelaende() -> void:
	var r := FastNoiseLite.new()
	r.seed = 3
	r.frequency = 0.1
	var farbe := func(p: Vector3) -> Color:
		var g := r.get_noise_2d(p.x, p.z) + 0.35 * r.get_noise_2d(p.x * 3.1, p.z * 3.1)
		var hof := Vector2(p.x - 0.6, p.z - 0.2).length()  # Sand auf dem Hof, Wiese in den Gärten
		var c := SAND.lerp(WEG, smoothstep(9.0, 4.0, hof + g * 2.0) * 0.7)
		var garten := smoothstep(6.0, 12.0, hof)
		c.a = clampf(0.5 + (g * 0.9 + garten * 0.42 - 0.22) * 1.25, 0.0, 1.0)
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
