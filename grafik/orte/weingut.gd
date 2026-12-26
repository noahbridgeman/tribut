extends Neubild
## Weingut am Abend vor der Ernte: Feldwege tief zwischen drei Feldern mit Reben, Weizen und Ölbäumen, im Osten das
## Gutshaus mit rundem Säulengang und Kellertor. Alle Maße stehen in logik/weingut_plan.gd.

const Plan := preload("res://logik/weingut_plan.gd")
const FUGE := Color("7d6350")
const BANK := [Color("9c7a5b"), Color("b5946e"), Color("86674e")]  # Erdkante: mittel, hell, dunkel
const MOOS := Color("6f8a3c")
const Pflaster := preload("res://grafik/bruchpflaster.gd")
const ERDE := Color("b98553")
const ERDE_TIEF := Color("8a5a3c")
const ERDE_HELL := Color("d9ad74")
const STROH := Color("e6bd58")
const STROH_TIEF := Color("bb8434")
const AEHRE := Color("f3cf6a")
const TRAUBE := Color("5a2a6e")
const TON := Color("c8673a")
const PUTZTON := [Color("f2dcb8"), Color("f4ecdc"), Color("eec48e"), Color("e9b494"), Color("f6efe0")]
const POMPEJI := Color("a63c2c")
const LADEN := Color("4fa08c")

var _rausch := FastNoiseLite.new()
var _grenze := PackedVector2Array()  # Rand der Karte
var _loch := PackedVector2Array()  # so weit reicht der tiefe Boden, mit Säulengang
var _hohe: Array[PackedVector2Array] = []
var _pfade: Array[PackedVector2Array] = []
var _platz := PackedVector2Array()
var _mauern := 0
var _lagen := 0  # zählt Steine: Nachbarn liegen nie gleich hoch
var _dinge: Array[int] = []  # Kästen, die auf den Feldern stehen


func _stoffe() -> void:
	_rausch.seed = 5
	_rausch.frequency = 0.1
	_grenze = Plan.grenze()
	_hohe = Plan.hohe()
	for l: Array in Plan.PFADE:
		_pfade.append(Plan.linie(l))
	_platz = Geometry2D.intersect_polygons(Plan.linie(Plan.PLATZ), _hohe[2])[0]
	_loch = _grenze
	for l: Array in [Plan.VILLA, Plan.VILLA2]:
		var p := Plan.joche(l)
		for i in p.size() - 1:
			var q := PackedVector2Array([p[i], p[i + 1], p[i + 1] + Plan.aussen(p, i + 1) * (Plan.TIEF + 0.12), p[i] + Plan.aussen(p, i) * (Plan.TIEF + 0.12)])
			_loch = _groesstes(Geometry2D.merge_polygons(_loch, _groesstes(Geometry2D.offset_polygon(q, 0.02))))
	for i in karte.fest:
		if karte.kern_von[i].y > 1.8 and karte.kern_von[i].y < 2.3 and karte.kern_bis[i].y < 4.2 and not karte.arten[i] in ["luft", "gebaelk", "saeule", "bruecke", "dach"]:
			_dinge.append(i)


static func _groesstes(l: Array[PackedVector2Array]) -> PackedVector2Array:
	var r := l[0]
	for p in l:
		if p.size() > 2 and absf(_inhalt(p)) > absf(_inhalt(r)):
			r = p
	return r


static func _inhalt(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return s * 0.5


func _stimmung() -> Dictionary:
	return {"hoch": -36.0, "seite": -52.0, "sonne": "ffd9a0", "kraft": 1.16, "schatten": "a6a4ec", "umlicht": 0.58, "nebel": "f3d9b4", "nebel_ab": 50.0, "nebel_bis": 330.0}


func _licht(s: Dictionary) -> void:
	super(s)
	var h := _umwelt.sky.sky_material as ShaderMaterial
	h.set_shader_parameter("oben", Vector3(0.24, 0.40, 0.66))
	h.set_shader_parameter("mitte", Vector3(0.78, 0.79, 0.80))
	h.set_shader_parameter("rand", Vector3(1.0, 0.77, 0.48))


# --- Hilfen ---

static func _r3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Lage an einer Linie von a nach b: x läuft entlang, +z zeigt nach rechts davon
static func _an(a: Vector2, b: Vector2, y := 0.0) -> Transform3D:
	var d := (b - a).normalized()
	return Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), _r3((a + b) * 0.5, y))


func _in(p: PackedVector2Array, q: Vector2, r := 0.0) -> bool:
	return Geometry2D.is_point_in_polygon(q, p) and (r <= 0.0 or Plan._abstand(p, q) > r)


func _pfadweit(q: Vector2) -> float:
	var r := 99.0
	for l in _pfade:
		for i in l.size() - 1:
			r = minf(r, q.distance_to(Geometry2D.get_closest_point_to_segment(q, l[i], l[i + 1])))
	return r


## Steht auf dem Feld nichts näher als r?
func _frei(q: Vector2, r: float, liste := _dinge) -> bool:
	for i in liste:
		var m := (karte.kern_von[i] + karte.kern_bis[i]) * 0.5
		var v := (Vector2(q.x - m.x, q.y - m.z)).rotated(karte.winkel[i])
		var h := (karte.kern_bis[i] - karte.kern_von[i]) * 0.5
		if absf(v.x) < h.x + r and absf(v.y) < h.z + r:
			return false
	return true


## Kugel aus zwei Ringen, klein: nur ein Ring
func _beere(w: Form, o: Vector3, r: float, c: Color, klein := false) -> void:
	var id := "blatt" if klein else "matt"
	var n := 6 if klein else 5
	var ringe := [0.0] if klein else [0.45, -0.45]
	var alt := []
	for y: float in ringe:
		var neu := []
		for k in n:
			var v := TAU * (k + (0.5 if y < 0.0 else 0.0)) / n
			neu.append(Vector3(cos(v) * sqrt(1.0 - y * y), y, sin(v) * sqrt(1.0 - y * y)))
		for k in n:
			var a: Vector3 = neu[k]
			var b: Vector3 = neu[(k + 1) % n]
			if y == ringe[0]:
				w.tri(id, o + Vector3(0, r, 0), o + a * r, o + b * r, Vector3.UP, a, b, c.lightened(0.25), c.lightened(0.06), c.lightened(0.06))
			else:
				var u: Vector3 = alt[k]
				var v: Vector3 = alt[(k + 1) % n]
				w.tri(id, o + u * r, o + v * r, o + a * r, u, v, a, c.lightened(0.06), c.lightened(0.06), c.darkened(0.2))
				w.tri(id, o + v * r, o + a * r, o + b * r, v, a, b, c.lightened(0.06), c.darkened(0.2), c.darkened(0.2))
			if y == ringe[-1]:
				w.tri(id, o - Vector3(0, r, 0), o + a * r, o + b * r, Vector3.DOWN, a, b, c.darkened(0.35), c.darkened(0.15), c.darkened(0.15))
		alt = neu


# --- Kästen ---

func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = _b.lage
	var m := (a + b) * 0.5
	var fuss := f.lage * Transform3D(Basis.IDENTITY, Vector3(m.x, a.y, m.z))
	var g := b - a
	match art:
		"feldmauer":
			_mauerwerk(a - Vector3(0, 0.04, 0), b, 0, 0.3, 0.15, 0.42)
			if i % 3 == 0:
				_stock(f.lage * Vector3(f.z(a.x, b.x), a.y, b.z + 0.05), 0.4)
		"liegefass":
			f.lage = Transform3D.IDENTITY
			var r := g.y * 0.5
			for s in 2 if g.x > 1.3 else 1:
				var lang := g.x / (2 if g.x > 1.3 else 1)
				var o := Vector3(-g.x * 0.5 + s * lang + 0.01, r, 0)
				_holzfass(fuss * Transform3D(Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK) * Basis(Vector3.UP, f.z(0, 2.0)) * Basis.from_scale(Vector3(r / 0.456, (lang - 0.02) / 0.95, r / 0.456)), o))
			f.lage = fuss
			for s: float in [-1.0, 1.0]:  # Keile
				f.quader("matt", Vector3(-g.x * 0.3, 0, s * 0.3 - 0.07), Vector3(g.x * 0.3, 0.16, s * 0.3 + 0.07), HOLZ, HOLZ.lightened(0.1))
		"ballen", "ballenstapel":
			f.lage = fuss
			_ballen(Vector3(-g.x * 0.5, 0, -g.z * 0.5), Vector3(g.x * 0.5, g.y * 0.5, g.z * 0.5))
			f.lage = fuss * Transform3D(Basis(Vector3.UP, f.z(-0.05, 0.05)), Vector3(f.z(-0.03, 0.03), 0, 0))
			_ballen(Vector3(-g.x * 0.48, g.y * 0.5, -g.z * 0.49), Vector3(g.x * 0.48, g.y, g.z * 0.49))
		"dolien":
			f.lage = fuss
			_dolium(minf(g.x * 0.5, 0.46), g.y)
		"traubenkiste", "olivenkiste":
			_lattenkiste(a, b, true)
			f.lage = fuss
			var c := TRAUBE if art == "traubenkiste" else Color("7d8a3a")
			_glatt("matt", Vector3(-g.x * 0.44, g.y * 0.5, -g.z * 0.44), Vector3(g.x * 0.44, g.y - 0.1, g.z * 0.44), c.darkened(0.4), c.darkened(0.3))
			for k in 130:
				var p := Vector2(f.z(-0.43, 0.43), f.z(-0.43, 0.43))
				_beere(f, Vector3(p.x * g.x, g.y - 0.1 + 0.11 * (1.0 - p.length_squared() * 4.0) + f.z(0, 0.03), p.y * g.z), f.z(0.055, 0.075), c.lerp(Color("9a4a86") if art == "traubenkiste" else Color("4e5a30"), f.z(0, 0.7)))
			for k in 5:
				f.blatt_an("blatt", Vector3(f.z(-0.4, 0.4) * g.x, g.y, f.z(-0.4, 0.4) * g.z), Vector3(f.z(-1, 1), 0.1, f.z(-1, 1)).normalized(), Vector3.UP, 0.24, 0.2, BLATT_T, BLATT_H)
		"garben":
			f.lage = fuss
			for q: Array in [[-0.27, -0.27], [0.27, -0.25], [-0.25, 0.27], [0.27, 0.27], [0.0, 0.0]]:
				_garbe(Vector3(q[0], 0, q[1]), g.y - 0.12)
		"presskorb":
			pass  # gehört zur Presse
		"presse":
			f.lage = fuss
			_presse(g * 0.5)
		"kiste":
			_lattenkiste(a, b, false)
		"fass":
			f.lage = Transform3D.IDENTITY
			_holzfass(fuss * Transform3D(Basis(Vector3.UP, f.z(0, 2)), Vector3.ZERO))
		"schwelle":
			f.lage = fuss
			if m.x < 0.0:  # alter Stamm quer über dem Weg
				f.rohr("matt", [Vector3(0, 0.1, -g.z * 0.5 - 0.1), Vector3(0.04, 0.12, 0), Vector3(-0.03, 0.1, g.z * 0.5 + 0.1)], [0.2, 0.19, 0.17], 9, HOLZ.darkened(0.15), HOLZ.lightened(0.08))
				f.rohr("matt", [Vector3(0.24, 0.02, -g.z * 0.5 - 0.1), Vector3(0.2, 0.05, 0), Vector3(0.24, 0.02, g.z * 0.5 + 0.1)], [0.14, 0.13, 0.12], 8, HOLZ.darkened(0.2), HOLZ)
			else:
				var w := -g.z * 0.5
				while w < g.z * 0.5 - 0.05:
					var l := minf(f.z(0.7, 1.0), g.z * 0.5 - w)
					f.stein("matt", Vector3(-g.x * 0.5, -0.05, w + 0.01), Vector3(g.x * 0.5, g.y, w + l - 0.01), STEIN.lerp(SAND, f.z(0.3, 0.6)), STEIN_OBEN, 0.03, 3, 0.04)
					w += l
		"olive":
			f.lage = Transform3D.IDENTITY
			_olive(f, _b.lage * Vector3(m.x, a.y, m.z), 1.0)
		"bruecke":
			f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
			_steg(g.x * 0.5, a.y, b.y, g.z * 0.5)
		"rampe":  # Knüppel vorn an jeder Stufe, dahinter festgetretene Erde
			f.lage = Transform3D.IDENTITY
			_glatt("matt", Vector3(a.x + 0.05, 0, a.z), Vector3(b.x + 0.06, b.y - 0.004, b.z), ERDE_TIEF, ERDE_HELL.lerp(WEG, f.z(0.2, 0.8)), 0.0, b.y)
			f.rohr("matt", [Vector3(a.x + 0.07, b.y - 0.07, a.z), Vector3(a.x + 0.08 + f.z(-0.02, 0.02), b.y - 0.068, m.z), Vector3(a.x + 0.07, b.y - 0.07, b.z)], [0.08, 0.075, 0.08], 7, HOLZ.darkened(f.z(0, 0.2)), HOLZ.lightened(f.z(0, 0.2)))
		"treppe":
			f.lage = Transform3D.IDENTITY
			var w := a.z
			while w < b.z - 0.05:
				var l := f.z(0.9, 1.7)
				if b.z - w - l < 0.7:
					l = b.z - w
				f.quader("matt", Vector3(a.x - 0.1, maxf(b.y - 0.22, -0.05), w + 0.006), Vector3(b.x + 0.01, b.y - f.z(0, 0.008), w + l - 0.006), STEIN.lerp(SAND, f.z(0.35, 0.6)), STEIN_OBEN, 0.012, 0.03)
				w += l
		"bruestung":
			f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
			var h := g * 0.5
			_mauerwerk(Vector3(-h.x - 0.03, 0, -h.z), Vector3(h.x + 0.03, b.y - 0.16, h.z), 0, 0.3, 0.0, 0.62)
			f.quader("matt", Vector3(-h.x - 0.02, b.y - 0.165, -h.z - 0.05), Vector3(h.x + 0.02, b.y, h.z + 0.07), STEIN.lerp(SAND, 0.35), STEIN_OBEN, 0.012, 0.03)
		"saeule":
			f.lage = fuss
			_gangsaeule(g.y, 0.18)
		"gebaelk":
			f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
			var h := g * 0.5
			h.z += (i / 6 % 3) * 0.004  # Nachbarn in einer Flucht
			_glatt("putz", Vector3(-h.x, a.y + (i / 6 % 3) * 0.004, -h.z), Vector3(h.x, b.y - 0.1, h.z), PUTZ_UNTEN, PUTZ, a.y, b.y)
			_glatt("matt", Vector3(-h.x, a.y + 0.1, h.z), Vector3(h.x, a.y + 0.16, h.z + 0.015), POMPEJI, POMPEJI)
			_block(Vector3(-h.x - 0.01, b.y - 0.11 + (i / 6 % 3) * 0.004, -h.z), Vector3(h.x + 0.01, b.y + (i / 6 % 3) * 0.005, h.z + 0.1), STEIN.lerp(SAND, 0.45), STEIN_OBEN, 0.025)
		"hauswand":
			f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
			_rueckwand(g * 0.5, b.y, i)
		"torpfeiler":
			_mauerwerk(a, b - Vector3(0, 0.02, 0), 0, 0.5, 0.2, 0.95)
	f.lage = Transform3D.IDENTITY


func _ballen(a: Vector3, b: Vector3) -> void:
	f.stein("matt", a + Vector3(0.015, 0, 0.015), b - Vector3(0.015, 0.01, 0.015), STROH.darkened(f.z(0.05, 0.16)), STROH.lightened(0.18), 0.015, 3, 0.07)
	for x: float in [0.26, 0.72]:
		var u := lerpf(a.x, b.x, x)
		_glatt("matt", Vector3(u - 0.02, a.y + 0.02, a.z + 0.01), Vector3(u + 0.02, b.y - 0.004, b.z - 0.01), Color("8d6a45"), Color("a98457"))
	for k in 26:  # Halme stehen ab
		var s := 1.0 if k % 2 else -1.0
		var o := Vector3(f.z(a.x + 0.05, b.x - 0.05), f.z(a.y + 0.04, b.y - 0.03), (b.z - 0.02) if s > 0.0 else (a.z + 0.02))
		if k % 3 == 0:
			o = Vector3(o.x, b.y - 0.02, f.z(a.z, b.z))
		f.blatt_klein("blatt", o, Vector3(f.z(-1, 1), f.z(-0.3, 0.6), s * 0.5).normalized(), Vector3(0, 0.4, s).normalized(), f.z(0.1, 0.22), 0.025, STROH, AEHRE)


## Großes bauchiges Vorratsgefäß
func _dolium(r: float, h: float) -> void:
	var c := TON.lerp(Color("d98a4e"), f.z(0, 0.8))
	var u := c.darkened(0.12)
	f.dreh("matt", [Vector2(r * 0.55, 0), Vector2(r * 0.86, h * 0.2), Vector2(r, h * 0.45), Vector2(r * 0.96, h * 0.65), Vector2(r * 0.72, h * 0.84), Vector2(r * 0.62, h * 0.88), Vector2(r * 0.72, h * 0.93), Vector2(r * 0.72, h), Vector2(r * 0.56, h), Vector2(r * 0.54, h * 0.9)], 14, [u, c, c, c.lightened(0.05), c.lightened(0.1), c, c.lightened(0.15), c.lightened(0.2), u])
	f.dreh("matt", [Vector2(r * 1.02, h * 0.5), Vector2(r * 1.02, h * 0.55)], 14, [Color("f0d9a8")])
	if f.wuerfel.randf() < 0.5:  # Holzdeckel oder Wein darin
		f.dreh("matt", [Vector2(r * 0.7, h), Vector2(r * 0.7, h + 0.035), Vector2(0, h + 0.035)], 12, [HOLZ, HOLZ.lightened(0.15)])
		f.balken("matt", Vector3(-r * 0.6, h + 0.05, 0), Vector3(r * 0.6, h + 0.05, 0), 0.09, 0.05, HOLZ)
	else:
		f.dreh("matt", [Vector2(r * 0.56, h * 0.93), Vector2(0, h * 0.93)], 14, [Color("5c1c34")])


func _lattenkiste(a: Vector3, b: Vector3, offen: bool) -> void:
	var c := Color("b07a4a").lerp(Color("96683f"), f.z(0, 1))
	_glatt("matt", a + Vector3(0.05, 0.0, 0.05), b - Vector3(0.05, 0.45 if offen else 0.05, 0.05), c.darkened(0.4), c.darkened(0.25), a.y, b.y)
	for ax: int in [0, 2]:
		for s in 2:
			var p := a
			var q := b
			p[ax] = a[ax] if s == 0 else b[ax] - 0.045
			q[ax] = a[ax] + 0.045 if s == 0 else b[ax]
			p[2 - ax] += 0.05
			q[2 - ax] -= 0.05
			_bohlen(p + Vector3(0, 0.03, 0), q - Vector3(0, 0.03, 0), 2 - ax, 0.24, c)
			if not offen:  # Strebe quer über die Bretter
				var u := Vector3((p.x + q.x) * 0.5, a.y + 0.08, (p.z + q.z) * 0.5)
				var o := u
				u[2 - ax] = p[2 - ax] + 0.08
				o[2 - ax] = q[2 - ax] - 0.08
				o.y = b.y - 0.1
				var n := Vector3.ZERO
				n[ax] = -1.0 if s == 0 else 1.0
				f.balken("matt", u + n * 0.03, o + n * 0.03, 0.11, 0.03, c.darkened(0.12), n)
	if not offen:
		_bohlen(Vector3(a.x, b.y - 0.05, a.z), b, 0, 0.27, c.lightened(0.08))
	for x: float in [a.x, b.x - 0.11]:
		for z: float in [a.z, b.z - 0.11]:
			_block(Vector3(x - 0.01, a.y, z - 0.01), Vector3(x + 0.12, b.y - (0.0 if offen else 0.052), z + 0.12), HOLZ.darkened(0.12), HOLZ, 0.02)


## Garbe: unten breit, in der Mitte gebunden, oben Ähren
func _garbe(o: Vector3, h: float) -> void:
	var n := 26
	for k in n:
		var w := k * 2.4
		var r := sqrt(float(k) / n) * 0.24
		var d := Vector3(cos(w), 0, sin(w))
		var u := o + d * r * 1.1
		var m := o + d * r * 0.55 + Vector3(0, h * 0.5, 0)
		var p := o + d * r * 1.45 + Vector3(0, h * f.z(0.86, 0.98), 0)
		var c := STROH_TIEF.lerp(STROH, f.z(0.2, 1.0))
		f.rohr("matt", [u, m, p], [0.03, 0.026, 0.022], 3, c.darkened(0.15), c)
		_aehre("matt", p, (d * 0.5 + Vector3.UP).normalized(), 0.17)
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, o)
	f.dreh("matt", [Vector2(0.23, 0.0), Vector2(0.125, h * 0.5), Vector2(0.24, h * 0.88), Vector2(0, h * 0.9)], 8, [STROH_TIEF, STROH_TIEF.lightened(0.1), STROH])
	f.dreh("matt", [Vector2(0.17, h * 0.45), Vector2(0.17, h * 0.55)], 9, [Color("8d6a45")])
	f.lage = alt


func _aehre(id: String, o: Vector3, d: Vector3, l: float) -> void:
	var s := d.cross(Vector3(0.3, 0.2, 0.9)).normalized()
	for q in 2:
		var t := s if q == 0 else d.cross(s)
		f.tri(id, o, o + d * l * 0.45 + t * 0.032, o + d * l, Vector3.UP + t, Vector3.UP + t, Vector3.UP + t, STROH, AEHRE, AEHRE.lightened(0.15))
		f.tri(id, o, o + d * l * 0.45 - t * 0.032, o + d * l, Vector3.UP - t, Vector3.UP - t, Vector3.UP - t, STROH, AEHRE, AEHRE.lightened(0.15))


## Weinpresse: steinernes Becken, darin der Korb aus Latten, darüber der schwere Balken mit Spindel
func _presse(h: Vector3) -> void:
	var y := 0.85
	_mauerwerk(Vector3(-h.x, -0.04, -h.z), Vector3(h.x, y, -h.z + 0.24), 0, 0.3, 0.13, 0.6)
	_mauerwerk(Vector3(-h.x, -0.04, h.z - 0.24), Vector3(h.x, y, h.z), 0, 0.3, 0.13, 0.6)
	_mauerwerk(Vector3(-h.x, -0.04, -h.z + 0.24), Vector3(-h.x + 0.24, y - 0.01, h.z - 0.24), 2, 0.3, 0.13, 0.6)
	_mauerwerk(Vector3(h.x - 0.24, -0.04, -h.z + 0.24), Vector3(h.x, y - 0.01, h.z - 0.24), 2, 0.3, 0.13, 0.6)
	_glatt("matt", Vector3(-h.x + 0.1, 0, -h.z + 0.1), Vector3(h.x - 0.1, y - 0.1, h.z - 0.1), Color("5c1c34"), Color("7a2a4a"))
	var r := 0.61
	var alt := f.lage
	for s: float in [-1.0, 1.0]:
		f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(0, 0, s * (h.z - r - 0.05)))
		for k in 20:
			var w := TAU * k / 20.0
			var d := Vector3(cos(w), 0, sin(w))
			f.balken("matt", d * r + Vector3(0, y - 0.15, 0), d * r + Vector3(0, 1.08 + f.z(-0.01, 0.012), 0), 0.17, 0.05, Color("a8703f").darkened(f.z(0, 0.2)), d)
		f.dreh("matt", [Vector2(r - 0.03, 0.92), Vector2(r + 0.045, 0.92), Vector2(r + 0.045, 0.98), Vector2(r - 0.03, 0.98)], 20, [EISEN.lightened(0.15)])
		f.dreh("matt", [Vector2(r - 0.02, 1.0), Vector2(0, 1.02)], 16, [TRAUBE.darkened(0.2)])
		for k in 46:
			var w := k * 2.4
			_beere(f, Vector3(cos(w), 0, sin(w)) * r * 0.92 * sqrt((k + 0.5) / 46.0) + Vector3(0, 1.03, 0), 0.07, TRAUBE.lerp(Color("9a4a86"), f.z(0, 0.6)))
	f.lage = alt
	_balken_grob(Vector3(0, 1.19, -h.z - 0.02), Vector3(0, 1.19, h.z + 0.02), 0.28, 0.2)


func _gangsaeule(h: float, r: float) -> void:
	var c := Color("f0e6d6")
	var s := c.darkened(0.06)
	_block(Vector3(-r * 1.3, 0, -r * 1.3), Vector3(r * 1.3, 0.09, r * 1.3), s, STEIN_OBEN, 0.02)
	f.dreh("matt", [Vector2(r * 1.25, 0.09), Vector2(r * 1.25, 0.15), Vector2(r * 1.05, 0.18)], 12, [c, s])
	f.dreh("putz", [Vector2(r * 1.02, 0.17), Vector2(r * 1.02, h * 0.38)], 12, [POMPEJI])  # unten rot gestrichen
	f.dreh("matt", [Vector2(r * 1.05, h * 0.38), Vector2(r * 1.05, h * 0.38 + 0.05)], 12, [c])
	f.dreh("putz", [Vector2(r, h * 0.38 + 0.04), Vector2(r * 0.86, h - 0.26)], 12, [c])
	f.dreh("matt", [Vector2(r * 0.95, h - 0.27), Vector2(r * 0.95, h - 0.23), Vector2(r * 0.86, h - 0.22), Vector2(r * 1.2, h - 0.1)], 12, [s, s, c])
	_block(Vector3(-r * 1.25, h - 0.105, -r * 1.25), Vector3(r * 1.25, h + 0.01, r * 1.25), c, STEIN_OBEN, 0.02)


## Wand hinter den Säulen: unten rot, oben hell, dazwischen ein Band. Türen und Fenster wechseln
func _rueckwand(h: Vector3, hoch: float, i: int) -> void:
	h.x += 0.02
	h.z += (i / 6 % 3) * 0.004
	_glatt("putz", Vector3(-h.x, -0.05, -h.z), Vector3(h.x, 1.25 + (i / 6 % 3) * 0.006, h.z), POMPEJI.darkened(0.16), POMPEJI, 0.0, 1.2)
	_glatt("putz", Vector3(-h.x, 1.23 + (i / 6 % 3) * 0.005, -h.z + 0.004), Vector3(h.x, hoch + (i / 6 % 3) * 0.006, h.z - 0.004), Color("f0d6a2"), Color("f6e6c4"), 1.2, 3.0)
	for q: Array in [[1.22, 1.3, STEIN_OBEN], [2.72, 2.78, POMPEJI], [2.86, 2.9, Color("d99a3c")]]:
		_glatt("matt", Vector3(-h.x, q[0], h.z - 0.02), Vector3(h.x, q[1], h.z + 0.012), q[2], q[2])
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(0, 0, h.z - 0.1))
	match i % 4:
		0:
			var loch := [0.0, 0.95, 0.0, 2.15, 0.3, "tor"]
			_bogentuer(loch, 0.01, 0.12, 4, HOLZ)
			_steinbogen(loch, 0.0, 0.14, 0.2)
		2:
			_fenster([0.0, 0.7, 1.5, 2.4, 0.0, "blind"], 0.2, LADEN, 0, true)
			_krug(Vector3(0.65, 0, 0.45), 0.8, TON)
			_krug(Vector3(0.2, 0, 0.4), 0.62, TON.lightened(0.1))
		1:
			_dolium_an(Vector3(-0.45, 0, 0.55))
			_dolium_an(Vector3(0.5, 0, 0.6))
		3:
			_holzfass(Transform3D(Basis.IDENTITY, Vector3(-0.4, 0, 0.55)))
			_holzfass(Transform3D(Basis(Vector3.UP, 1), Vector3(0.52, 0, 0.6)))
	f.lage = alt


func _dolium_an(o: Vector3) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, o)
	_dolium(0.42, 1.0)
	f.lage = alt


## Bohlensteg: krumme Bretter quer auf zwei Balken, an den Enden Pfosten im Erdreich
func _steg(hx: float, y0: float, y1: float, hz: float) -> void:
	for s: float in [-1.0, 0.0, 1.0]:
		_balken_grob(Vector3(-hx + 0.04, y0 - 0.1, s * hz * 0.8), Vector3(hx - 0.04, y0 - 0.1, s * hz * 0.8), 0.16, 0.13)
	var x := -hx
	while x < hx - 0.02:
		var l := f.z(0.2, 0.32)
		if hx - x - l < 0.16:
			l = hx - x
		var c := Color("a97e58").lerp(Color("8d6a4c"), f.z(0, 1)).lightened(f.z(0, 0.08))
		var u := f.z(-0.07, 0.07)
		f.quader("matt", Vector3(x + 0.008, y1 - 0.065 - f.z(0, 0.012), -hz + u), Vector3(x + l - 0.008, y1 - f.z(0.0, 0.014), hz + u * 0.7), c, c.lightened(0.16), 0.008, 0.016)
		x += l
	for s: float in [-1.0, 1.0]:  # Latte längs hält die Bretter
		f.quader("matt", Vector3(-hx + 0.1, y1 - 0.004, s * (hz - 0.14) - 0.05), Vector3(hx - 0.1, y1 + 0.03, s * (hz - 0.14) + 0.05), HOLZ, HOLZ.lightened(0.16), 0.01, 0.012)
		for e: float in [-1.0, 1.0]:
			f.rohr("matt", [Vector3(e * (hx - 0.26), 0, s * (hz + 0.04)), Vector3(e * (hx - 0.28), 1.2, s * (hz + 0.02)), Vector3(e * (hx - 0.25), y1 + f.z(0.02, 0.1), s * (hz + 0.03))], [0.1, 0.09, 0.085], 7, HOLZ.darkened(0.15), HOLZ.lightened(0.12))


# --- Pflanzen ---

## Knorriger Ölbaum mit silbrigem Laub. Bis 1.9 m ist nur der Stamm im Weg
func _olive(w: Form, o: Vector3, g: float) -> void:
	var s := Color("6f5a48")
	var h := Color("a48c70")
	var d := f.z(0, TAU)
	var p := func(x: float, y: float, z: float) -> Vector3: return o + Vector3(x, 0, z).rotated(Vector3.UP, d) * g + Vector3(0, y * g, 0)
	var nah := w == f
	w.rohr("matt", [p.call(0, -0.1, 0), p.call(0.05, 0.35, 0.02), p.call(-0.05, 0.8, 0.05), p.call(0.03, 1.3, -0.03), p.call(0.0, 1.75, 0.0)], [0.34 * g, 0.21 * g, 0.18 * g, 0.19 * g, 0.16 * g], 9 if nah else 5, s, h)
	if nah:
		for k in 4:  # Wülste und Wurzeln
			var a := TAU * k / 4.0 + 0.4
			w.rohr("matt", [p.call(cos(a) * 0.42, -0.05, sin(a) * 0.42), p.call(cos(a) * 0.16, 0.25, sin(a) * 0.16), p.call(cos(a + 0.7) * 0.13, 0.9, sin(a + 0.7) * 0.13), p.call(cos(a + 1.3) * 0.1, 1.6, sin(a + 1.3) * 0.1)], [0.04 * g, 0.09 * g, 0.07 * g, 0.05 * g], 6, s, h)
	for q: Array in [[-0.95, 2.95, 0.3, 1.0], [0.9, 2.85, 0.45, 0.95], [0.1, 3.45, -0.65, 1.1]]:
		w.rohr("matt", [p.call(0, 1.65, 0), p.call(q[0] * 0.5, 2.2, q[2] * 0.6), p.call(q[0], q[1], q[2])], [0.12 * g, 0.085 * g, 0.04 * g], 6 if nah else 4, s, h)
		if nah:
			w.krone("blatt", p.call(q[0] * 1.15, q[1] + 0.2, q[2] * 1.15), Vector3(1.0, 0.78, 0.95) * q[3] * g, 100, 0.36 * g, Color("567250"), Color("c0cd8c"), 0.2, true)
		else:
			_laub(w, p.call(q[0] * 1.15, q[1] + 0.2, q[2] * 1.15), Vector3(1.0, 0.7, 0.95) * q[3] * g, 14, 0.7 * g, Color("4c6844"), Color("b3c47c"), 0.4)


## Wenige große Blätter um einen kleinen dunklen Kern
func _laub(w: Form, m: Vector3, r: Vector3, zahl: int, blatt: float, tief: Color, hell: Color, haengen := 0.6) -> void:
	var e := [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]
	for k in 4:
		var a: Vector3 = e[1 + k]
		var b: Vector3 = e[1 + (k + 1) % 4]
		for o: Vector3 in [Vector3.UP, Vector3.DOWN]:
			w.tri("blatt", m + o * r * 0.7, m + a * r * 0.7, m + b * r * 0.7, o, a, b, tief, tief.darkened(0.1), tief.darkened(0.1))
	for i in zahl:
		var y := 1.0 - 1.75 * (i + 0.5) / zahl
		var v := i * 2.39996 + f.z(-0.3, 0.3)
		var n := Vector3(sqrt(1.0 - y * y) * cos(v), y, sqrt(1.0 - y * y) * sin(v))
		var d := ((Vector3.DOWN - n * n.dot(Vector3.DOWN)).normalized() * haengen + n * 0.6 + Vector3(f.z(-0.3, 0.3), f.z(-0.1, 0.2), f.z(-0.3, 0.3))).normalized()
		var g := blatt * f.z(0.85, 1.2)
		var c := tief.lerp(hell, clampf(smoothstep(-0.7, 0.8, y) + f.z(-0.15, 0.15), 0.0, 1.0))
		w.blatt_an("blatt", m + n * r * f.z(0.55, 0.8), d, n, g, g * 0.8, c.darkened(0.12), c.lightened(0.07), true, i % 2 == 0)


## Zypresse: schlank und dicht
func _zypresse_schlank(w: Form, o: Vector3, h: float) -> void:
	var nah := w == f
	w.rohr("matt", [o - Vector3(0, 0.1, 0), o + Vector3.UP * h * 0.16], [h * 0.028, h * 0.022], 5, HOLZ, HOLZ)
	for k in 3 if nah else 2:
		var u := k / (2.0 if nah else 1.0)
		var y: float = lerpf(0.3, 0.74, u)
		var r: float = lerpf(0.115, 0.07, u) * h
		if nah:
			w.krone("blatt", o + Vector3.UP * h * y, Vector3(r, h * 0.25, r), 52, h * 0.085, Color("1f5038"), Color("5c9348"), -0.85, true)
		else:
			_laub(w, o + Vector3.UP * h * y, Vector3(r, h * 0.27, r), 24, h * 0.15, Color("1f5038"), Color("558c46"), -0.9)


## Laubbaum in der Ferne mit runder, dichter Krone
func _baum_fern(o: Vector3, g: float) -> void:
	fern.rohr("matt", [o - Vector3(0, 0.3, 0), o + Vector3(0.1, 1.6, 0) * g, o + Vector3(-0.1, 3.2, 0) * g], [0.3 * g, 0.22 * g, 0.16 * g], 5, HOLZ, HOLZ)
	for q: Array in [[Vector3(-0.9, 4.0, 0.2), 1.0], [Vector3(0.9, 4.3, -0.2), 1.05], [Vector3(0.0, 5.2, 0.1), 0.95]]:
		_laub(fern, o + q[0] * g, Vector3(1.6, 1.25, 1.55) * g * q[1], 22, 1.15 * g, BLATT_T, Color("9dbc48"), 0.35)


## Rebstock am Pfahl, niedrig: Niemand kann sich dahinter verstecken
func _rebe(w: Form, o: Vector3, d: Vector2, h: float) -> void:
	var v := Vector3(d.x, 0, d.y)
	w.rohr("blatt", [o - Vector3(0, 0.03, 0), o + v * 0.05 + Vector3(0.02, h * 0.3, 0.02), o - v * 0.04 + Vector3(0, h * 0.62, 0)], [0.05, 0.04, 0.035], 5, Color("5e4434"), Color("8a6a4e"))
	w.rohr("blatt", [o + v * 0.1, o + v * 0.1 + Vector3(0, h * 1.12, 0)], [0.022, 0.02], 4, HOLZ, HOLZ.lightened(0.15))
	var t := Color("4a7a30").lerp(Color("7a7a2c"), f.z(0, 0.6))
	var e := Color("a8c43e").lerp(Color("d8a83c"), f.z(0, 0.7) * f.z(0, 1))
	_laub(w, o + Vector3(0, h * 0.68, 0), Vector3(0.33, h * 0.38, 0.33) + v.abs() * 0.2, 22 if w == f else 11, 0.27 if w == f else 0.42, t, e)
	for k in 2 if w == f else 0:
		var u := o + v * f.z(-0.35, 0.35) + Vector3(-v.z, 0, v.x) * (0.3 if k else -0.3) + Vector3(0, h * f.z(0.42, 0.55), 0)
		for q: Array in [[0, 0, 0, 0.045], [0.045, -0.045, 0.02, 0.042], [-0.04, -0.05, -0.02, 0.042], [0.0, -0.06, 0.04, 0.042], [0.0, -0.115, 0.01, 0.036]]:
			_beere(w, u + Vector3(q[0], q[1], q[2]), q[3], TRAUBE.lerp(Color("8a4a96"), f.z(0, 0.6)), true)


func _halme(o: Vector3, h: float) -> void:
	for k in 7:
		var w := f.z(0, TAU)
		var d := Vector3(cos(w), 0, sin(w))
		var u := o + d * f.z(0, 0.17)
		var p := u + Vector3(0, h * f.z(0.75, 1.0), 0) + d * 0.05 + Vector3(0.05, 0, -0.03)
		var s := Vector3(-d.z, 0, d.x) * 0.014
		var n := (Vector3.UP + d * 0.5).normalized()
		var id := f._sorte("blatt")
		f.tri(id, u - s, u + s, p, n, n, n, STROH_TIEF.darkened(0.12), STROH_TIEF, STROH, -s, s)
		var a := (Vector3.UP + d * f.z(0.2, 0.9) + Vector3(0.3, 0, -0.2)).normalized()
		var b := s.normalized() * 0.036
		var l := f.z(0.13, 0.19)
		var c := AEHRE.lerp(STROH, f.z(0, 0.6))
		f.tri(id, p - a * 0.02, p + a * l * 0.45 + b, p + a * l, n, n, n, STROH, c, c.lightened(0.12), Vector3.ZERO, b * 0.8)
		f.tri(id, p - a * 0.02, p + a * l * 0.45 - b, p + a * l, n, n, n, STROH, c, c.lightened(0.05), Vector3.ZERO, -b * 0.8)


## Büschel aus Gräsern, ab und zu mit Blüten
func _stock(o: Vector3, g: float) -> void:
	var alt := f.lage
	f.lage = Transform3D.IDENTITY
	match wuerfel(4):
		0, 1:
			f.grasbueschel("blatt", o, 16, g * f.z(0.8, 1.2), g * 0.4, Color("7f9238"), Color("e0cf5e"))
		2:
			f.grasbueschel("blatt", o, 12, g, g * 0.35, Color("6f8a34"), Color("b9c456"))
			for k in 3:
				_blume(o + Vector3(f.z(-0.2, 0.2), 0, f.z(-0.2, 0.2)), g * f.z(0.6, 0.95), [Color("e8452f"), Color("fff4da"), Color("8a5fc4")][wuerfel(3)])
		3:
			for k in 9:
				var w := f.z(0, TAU)
				f.blatt_an("blatt", o, Vector3(cos(w), f.z(0.3, 1.1), sin(w)).normalized(), Vector3.UP, g * f.z(0.6, 0.95), g * 0.34, Color("3f7a36"), Color("9cc24a"), true)
	f.lage = alt


# --- Umgebung ---

func _umgebung() -> void:
	for nr in _hohe.size():
		_boeschung(_hohe[nr], true, nr)
	for l: Array in [Plan.GRENZE, Plan.GRENZE2]:
		_boeschung(Plan.linie(l), false, 10)
	_weinfeld()
	_weizenfeld()
	_olivenhain()
	_wegrand()
	_pflaster()
	_gutshaus()
	_nachbarfelder()
	_landschaft()


## Seitenwand eines Feldes: Erdbank mit Schichten und eingewachsenen Steinen, dazwischen Stücke alter Trockenmauer
## und Bretterwände. Die Fläche wandert höchstens eine Handbreit um den Umriss.
func _boeschung(p: PackedVector2Array, ring: bool, nr: int) -> void:
	if ring:
		if _in(p, (p[0] + p[1]) * 0.5 + (p[1] - p[0]).orthogonal().normalized() * -0.05):
			p = p.duplicate()
			p.reverse()
		p.append(p[0])
	# Punkte entlang der Linie: [Ort, Richtung nach vorn, Ecke]
	var l := []
	var n := p.size()
	for i in n - 1:
		var d := (p[i + 1] - p[i]).normalized()
		var lang := p[i].distance_to(p[i + 1])
		if lang < 0.03:
			continue
		var teile := maxi(1, roundi(lang / 0.36))
		for k in teile:
			var v := Vector2(-d.y, d.x)
			var ecke := false
			if k == 0 and (i > 0 or ring):
				var vor := p[i] - p[i - 1] if i > 0 else p[0] - p[n - 2]
				ecke = absf(vor.angle_to(d)) > 0.45
				v = (v + Vector2(-vor.y, vor.x).normalized())
				v = v.normalized() / maxf(v.normalized().dot(Vector2(-d.y, d.x)), 0.6)
			l.append([p[i].lerp(p[i + 1], float(k) / teile), v, ecke, i])
	if ring:
		l.append(l[0])
	else:
		var d := (p[-1] - p[-2]).normalized()
		l.append([p[-1], Vector2(-d.y, d.x), true, n - 2])
	var roh := func(k: int) -> int:  # 0 Erde, 1 Trockenmauer, 2 Bretter
		var q: Vector2 = l[k][0]
		if nr == 2 and (q.x > 15.0 or q.y < -10.4) or nr in [5, 6]:
			return 1
		if nr < 3 and _rausch.get_noise_2d(q.x * 2.0 + 90.0, q.y * 2.0) > 0.27:
			return 2
		return 1 if _rausch.get_noise_2d(q.x * 1.3, q.y * 1.3 + 40.0) > -0.13 else 0
	var arten := []  # kurze Stücke gehen im Nachbarn auf
	var seit := 0
	for k in l.size():
		var art: int = roh.call(k)
		if k > 0 and art != arten[-1] and k - seit < 6:
			art = arten[-1]
		elif k > 0 and art != arten[-1]:
			seit = k
		arten.append(art)
	var stil := func(k: int) -> int: return arten[k]
	var hoch := func(k: int) -> float: return Plan.HOCH if ring else Plan.krone(l[k][3])
	# Dunkler Grund, davor stehen Steine, Bretter und Schollen
	var kante := []
	for k in l.size():
		var h: float = hoch.call(k)
		if k > 0 and not ring:
			h = (h + hoch.call(k - 1)) * 0.5
		var q: Vector2 = l[k][0]
		var v: Vector2 = l[k][1]
		kante.append([_r3(q - v * 0.09, -0.06), _r3(q - v * 0.09, h - 0.01), _r3(q - v * 0.09, h)])
	for k in l.size() - 1:
		var nn := _r3(((l[k][1] as Vector2) + l[k + 1][1]).normalized(), 0.0)
		f.platt("matt", PackedVector3Array([kante[k][0], kante[k + 1][0], kante[k + 1][1], kante[k][1]]), nn, FUGE)
	# Kante aus Grasnarbe, bei der Grenze dahinter hinab ins Land
	for k in l.size() - 1:
		var v0 := _r3(l[k][1], 0.0)
		var v1 := _r3(l[k + 1][1], 0.0)
		var o0: Vector3 = kante[k][2]
		var o1: Vector3 = kante[k + 1][2]
		var art: int = stil.call(k)
		# Bei nackter Erde hängt die Narbe unregelmäßig über
		var u0 := 0.17 + 0.05 * _rausch.get_noise_2d(o0.x * 9.0, o0.z * 9.0)
		var u1 := 0.17 + 0.05 * _rausch.get_noise_2d(o1.x * 9.0, o1.z * 9.0)
		if art == 0:
			var e := [o0 - Vector3(0, 0.05, 0), o1 - Vector3(0, 0.05, 0), o1 + v1 * u1 - Vector3(0, 0.07, 0), o0 + v0 * u0 - Vector3(0, 0.07, 0)]
			f.platt("matt", PackedVector3Array(e), Vector3.DOWN, ERDE)
			o0 = e[3]
			o1 = e[2]
		var profil := [[0.02, 0.05], [-0.06, 0.09], [-0.42, 0.05]] if ring else [[0.02, 0.05], [-0.1, 0.17], [-0.5, 0.12], [-1.2, -0.45]]
		if art == 2:
			profil = [[0.13, -0.03], [0.1, 0.03], [-0.22, -0.01]] if ring else [[0.13, -0.03], [0.02, 0.12], [-0.35, 0.06], [-1.0, -0.5]]
		elif art == 1:
			profil = [[0.1, -0.02], [-0.08, 0.04], [-0.24, 0.0]] if ring and nr < 5 else [[0.1, -0.02], [0.0, 0.035], [-0.06, -0.04]] if ring else [[0.1, -0.02], [-0.2, 0.0], [-0.32, 0.0], [-1.0, -0.5]]
		var letzt := [o0, o1]
		for q: Array in profil:
			var y0: float = q[1]
			var neu := [o0 + v0 * q[0] + Vector3(0, y0, 0), o1 + v1 * q[0] + Vector3(0, y0, 0)]
			var nn: Vector3 = ((letzt[1] as Vector3) - letzt[0]).cross(neu[0] - letzt[0]).normalized()
			if nn.y < 0.0:
				nn = -nn
			nn = (nn + Vector3.UP).normalized()
			var c := [letzt[0], letzt[1], neu[1], neu[0]].map(func(w: Vector3) -> Color:
				if ring:
					return _farbe_oben(nr, Vector2(w.x, w.z))
				var x := ERDE
				x.a = clampf(0.86 + _rausch.get_noise_2d(w.x * 4.0, w.z * 4.0) * 0.4, 0.0, 1.0)
				return x)
			f.tri("boden", letzt[0], letzt[1], neu[1], nn, nn, nn, c[0], c[1], c[2])
			f.tri("boden", letzt[0], neu[1], neu[0], nn, nn, nn, c[0], c[2], c[3])
			letzt = neu
	# Strecken gleicher Art
	var ab := 0
	for k in range(1, l.size()):
		if k == l.size() - 1 or stil.call(k) != stil.call(ab) or l[k][2] or l[k][3] != l[k - 1][3] and not ring:
			var q := PackedVector2Array()
			for i in range(ab, k + 1):
				q.append(l[i][0])
			var h: float = hoch.call(ab)
			match stil.call(ab):
				0:  # läuft unter das ausgebröckelte Ende der Nachbarmauer
					if ab > 0 and not l[ab][2] and stil.call(ab - 1) == 1:
						q.insert(0, l[ab - 1][0])
					if k < l.size() - 1 and not l[k][2] and stil.call(k) == 1:
						q.append(l[k + 1][0])
					_erdbank(q, h)
				1: _trockenmauer(q, h, nr in [2, 5, 6], ring, ab > 0 and not l[ab][2] and stil.call(ab - 1) == 0, k < l.size() - 1 and not l[k][2] and stil.call(k) == 0)
				2: _bretterwand(q, h)
			ab = k


static func _laenge(q: PackedVector2Array) -> float:
	var r := 0.0
	for i in q.size() - 1:
		r += q[i].distance_to(q[i + 1])
	return r


## Verfallene Mauer: unten stehen die Steine noch, darüber kommt die Erde durch, einzelne Steine stecken darin fest.
## Die Erde ist in flachen Absätzen abgerutscht, jede Fläche hat eine feste Farbe, dazu kommen die Flecken vom Putz.
func _erdbank(q: PackedVector2Array, h: float) -> void:
	var lang := _laenge(q)
	var teile := maxi(1, roundi(lang / 0.2))
	var netz := []
	for k in teile + 1:
		var s := clampf(lang * k / teile + (f.z(-0.08, 0.08) if k > 0 and k < teile else 0.0), 0.0, lang)
		var o := Plan.auf(q, s)
		var d := (Plan.auf(q, minf(s + 0.15, lang)) - Plan.auf(q, maxf(s - 0.15, 0.0))).normalized()
		var g := _rausch.get_noise_2d(o.x * 7.0, o.y * 7.0)
		var g2 := _rausch.get_noise_2d(o.x * 7.0 + 60.0, o.y * 7.0)
		var a := h * clampf(0.33 + 0.32 * g, 0.2, 0.46)
		var b := h * clampf(0.68 + 0.3 * g2, 0.56, 0.82)
		var t1 := clampf(0.085 + 0.1 * g2, 0.04, 0.13)  # Tiefe der Absätze
		var t2 := clampf(0.075 + 0.1 * g, 0.03, 0.11)
		var spalte := []
		for v: Array in [[-0.06, 0.03], [a * 0.5, 0.02], [a, t1 - 0.03], [a + 0.05, -0.02], [(a + b) * 0.5, 0.0], [b, t2 - 0.03], [b + 0.05, -0.03], [(b + h) * 0.5 + 0.02, 0.0], [h - 0.02, 0.0]]:
			var vor: float = v[1] + f.z(-0.02, 0.02)
			if k == 0 or k == teile:
				vor = minf(vor, 0.0)
			spalte.append(_r3(o + Vector2(-d.y, d.x) * maxf(vor, -0.05), v[0] + (f.z(-0.06, 0.06) if v[0] > 0.0 and v[0] < h - 0.1 else 0.0)))
		netz.append(spalte)
	f.lage = Transform3D.IDENTITY
	for k in teile:
		var d := Plan.auf(q, lang * (k + 1) / teile) - Plan.auf(q, lang * k / teile)
		var aus := Vector3(-d.y, 0, d.x).normalized()
		for r in 8:
			var e := [netz[k][r], netz[k + 1][r], netz[k + 1][r + 1], netz[k][r + 1]]
			# Beide Hälften gleich hell, so liest man Flächen und keine Dreiecke
			var n: Vector3 = ((e[2] as Vector3) - e[0]).cross(e[3] - e[1]).normalized()
			if n.dot(aus + Vector3(0, 0.2, 0)) < 0.0:
				n = -n
			var m: Vector3 = (e[0] + e[2]) * 0.5
			var z := _rausch.get_noise_3d(m.x * 5.0, m.y * 9.0, m.z * 5.0)
			var c: Color = BANK[1] if r in [2, 5] else BANK[2] if z < -0.12 else (BANK[0] as Color).lerp(BANK[1], 0.4 * smoothstep(0.0, 0.2, z))
			c = c.darkened(f.z(0.0, 0.07))
			f.tri("putz", e[0], e[1], e[2], n, n, n, c, c, c)
			f.tri("putz", e[0], e[2], e[3], n, n, n, c, c, c)
	_trockenmauer(q, h, false, true, false, false, true)
	for k in int(lang * 1.3):  # Wurzeln
		var x := f.z(0.15, maxf(lang - 0.15, 0.16))
		f.lage = _an(Plan.auf(q, maxf(x - 0.1, 0.0)), Plan.auf(q, minf(x + 0.1, lang)), h - 0.06)
		var l := f.z(0.25, 0.75)
		var w := f.z(-0.25, 0.25)
		f.rohr("matt", [Vector3(0, 0, -0.06), Vector3(w * 0.3, -l * 0.35, 0.09), Vector3(w, -l * 0.7, 0.07), Vector3(w * 0.7, -l, 0.0)], [0.017, 0.014, 0.009, 0.003], 4, Color("a07c5a"), Color("c9a57c"))
	for k in int(lang * 1.4):  # Büschel wurzeln in den Absätzen
		var x := f.z(0.1, maxf(lang - 0.1, 0.11))
		f.lage = _an(Plan.auf(q, maxf(x - 0.1, 0.0)), Plan.auf(q, minf(x + 0.1, lang)), h * ([0.36, 0.7][wuerfel(2)] + f.z(-0.12, 0.12)))
		for i in 7:
			f.blatt_klein("blatt", Vector3(f.z(-0.07, 0.07), 0, 0.05), Vector3(f.z(-0.8, 0.8), f.z(-0.5, 0.9), f.z(0.3, 0.8)).normalized(), Vector3(0, 0.6, 1).normalized(), f.z(0.1, 0.24), 0.03, MOOS, Color("b4c052"))
	_ueberhang(q, h, 2.3)
	f.lage = Transform3D.IDENTITY


## Halme, die aus der Grasnarbe über die Kante hängen
func _ueberhang(q: PackedVector2Array, h: float, dicht: float) -> void:
	var lang := _laenge(q)
	for k in int(lang * dicht):
		var s := f.z(0.05, lang)
		var a := Plan.auf(q, maxf(s - 0.1, 0.0))
		var b := Plan.auf(q, minf(s + 0.1, lang))
		if a.distance_to(b) < 0.05:
			continue
		f.lage = _an(a, b, h)
		for i in 9:
			var n := Vector3(f.z(-0.3, 0.3), 0.5, 1).normalized()
			f.blatt_klein("blatt", Vector3(f.z(-0.25, 0.25), f.z(-0.03, 0.03), f.z(-0.02, 0.06)), Vector3(f.z(-0.5, 0.5), f.z(-1.0, 0.1), f.z(0.25, 0.6)).normalized(), n, f.z(0.16, 0.36), 0.032, Color("6f8a34"), Color("c9c256").lerp(Color("98b43e"), f.z(0, 1)))


## Warm und kühl gemischt, unten und in feuchten Ecken bemoost
func _steinton(y: float) -> Color:
	var c: Color = [STEIN.lerp(SAND, 0.45), STEIN.lerp(SAND, 0.75), Color("cdb489"), STEIN.lerp(SAND, 0.6).darkened(0.12), Color("c3a98e")][wuerfel(5)]
	if f.wuerfel.randf() < (0.35 if y < 0.35 else 0.07):
		c = c.lerp(MOOS, f.z(0.15, 0.35))
	return c.darkened(f.z(0.0, 0.1))


## Bruchstein wie im Kerker: Ecken abgeschlagen, vorn in Facetten gebrochen, jeder steht anders vor.
## e: vier Ecken in der Wand, unten links beginnend gegen den Uhrzeigersinn
func _bruchstein(e: Array, vor: float, ton: Color, schlag := 0.12) -> void:
	var m: Vector2 = (e[0] + e[1] + e[2] + e[3]) * 0.25
	var um := []
	for k in 4:
		var p: Vector2 = e[k]
		for n: int in [(k + 3) % 4, (k + 1) % 4]:
			var x := p.lerp(e[n], f.z(0.03, schlag))
			um.append(x + (m - x).normalized() * f.z(0.002, 0.007))
	var kipp := Vector2(f.z(-0.12, 0.12), f.z(-0.12, 0.12))
	var innen := []
	for x: Vector2 in um:
		var v := x + (m - x).normalized() * minf(f.z(0.012, 0.036), (m - x).length() * 0.4)
		innen.append(Vector3(v.x, v.y, clampf(vor + kipp.dot(v - m), -0.03, 0.115)))
	var gipfel := Vector3(m.x + (e[1].x - e[0].x) * f.z(-0.2, 0.2), m.y + (e[3].y - e[0].y) * f.z(-0.2, 0.2), minf(vor + f.z(0.008, 0.03), 0.125))  # weiter vorn hielte der Stein keine Kugel auf
	for k in 8:
		var j := (k + 1) % 8
		var s: Vector3 = (innen[j] - innen[k]).cross(gipfel - innen[k]).normalized()
		if s.z < 0.0:
			s = -s
		var c := ton.darkened(f.z(0.0, 0.08))
		f.tri("matt", innen[k], innen[j], gipfel, s, s, s, c, c, c)
		var u0 := Vector3(um[k].x, um[k].y, -0.1)
		var u1 := Vector3(um[j].x, um[j].y, -0.1)
		var n := (u1 - u0).cross(innen[k] - u0).normalized()
		if n.dot((u0 + u1) * 0.5 - Vector3(m.x, m.y, -0.1)) < 0.0:
			n = -n
		f.platt("matt", PackedVector3Array([u0, u1, innen[j], innen[k]]), n, ton.darkened(0.1))


## Trockenmauer: dicht gefügte Bruchsteine in krummen Lagen. Nachbarn teilen sich die Ecken, darum bleiben die Fugen schmal.
## fein: gleichmäßiger, mit Deckplatten. verfallen: nur unten geschlossen, darüber stecken einzelne Steine in der Erde.
## links, rechts: bröckelt dort aus
func _trockenmauer(q: PackedVector2Array, h: float, fein: bool, ring: bool, links: bool, rechts: bool, verfallen := false) -> void:
	var lang := _laenge(q)
	_mauern += 1
	var tiefer := (_mauern % 3) * 0.0017  # Mauern, die sich an Ecken treffen
	var deckel := 0.15 if fein or not ring else 0.0
	var oben := h - deckel - tiefer - 0.015 * float(deckel == 0.0)
	var lagen := [-0.05]
	while lagen[-1] < oben - 0.01:
		var hoch := f.z(0.26, 0.38) if fein else f.z(0.2, 0.36)
		if oben - lagen[-1] - hoch < 0.17:
			hoch = oben - lagen[-1]
		lagen.append(lagen[-1] + hoch)
	var welle := f.z(0, 90)
	var alt := _verfall(Plan.auf(q, lang * 0.5).x)
	var bett := func(r: int, s: float) -> float:
		return lagen[r] + (0.0 if r == 0 or r == lagen.size() - 1 else (0.03 if fein else 0.055) * _rausch.get_noise_2d(s * 6.0 + welle, r * 31.0) * 2.0)
	for r in lagen.size() - 1:
		var y: float = lagen[r]
		var vorn := (_mauern % 4) * 0.0023
		var s := -0.05 if not links else f.z(0.0, 0.1) + y * f.z(0.05, 0.16)
		var ende := lang + 0.05 if not rechts else lang - f.z(0.0, 0.1) - y * f.z(0.05, 0.16)
		var fuge := Vector2(s, s)  # unten, oben
		while s < ende - 0.05:
			var weit := f.z(0.36, 0.8) if fein else f.z(0.24, 0.72)
			if ende - s - weit < 0.2:
				weit = ende - s
			s += weit
			var neu := Vector2(s, s)
			if s < ende - 0.01:
				neu += Vector2(f.z(-0.06, 0.06), f.z(-0.06, 0.06))
			var e := [Vector2(fuge.x, bett.call(r, fuge.x)), Vector2(neu.x, bett.call(r, neu.x)), Vector2(neu.y, bett.call(r + 1, neu.y)), Vector2(fuge.y, bett.call(r + 1, fuge.y))]
			fuge = neu
			var von := clampf(e[0].x, 0.0, lang)
			var bis := clampf(e[1].x, 0.0, lang)
			if bis - von < 0.03:
				continue
			if verfallen:
				var o := Plan.auf(q, (von + bis) * 0.5)
				var rest := h * (0.42 + 0.9 * _rausch.get_noise_2d(o.x * 5.0, o.y * 5.0))
				if (y + lagen[r + 1]) * 0.5 > rest and f.wuerfel.randf() > 0.16:
					continue
			f.lage = _an(Plan.auf(q, von), Plan.auf(q, bis))
			for k in 4:
				e[k].x -= (von + bis) * 0.5
			var ton := _steinton(y)
			var art := f.wuerfel.randf()
			if art < 0.17 and lagen[r + 1] - y > 0.27 and not fein:  # zwei flache übereinander
				var t := f.z(0.38, 0.62)
				var l: Vector2 = e[0].lerp(e[3], t)
				var m: Vector2 = e[1].lerp(e[2], t + f.z(-0.08, 0.08))
				_bruchstein([e[0], e[1], m, l], f.z(0.0, 0.07) + vorn, ton)
				_bruchstein([l, m, e[2], e[3]], f.z(0.0, 0.07) + vorn, _steinton(y))
			elif not verfallen and art > lerpf(0.985, 0.925, alt) and r > 0:  # ausgebrochen: tief sitzender Rest, darin wächst etwas
				_bruchstein([e[0], e[1], e[1].lerp(e[2], 0.45), e[0].lerp(e[3], 0.55)], -0.05, ton.darkened(0.25), 0.3)
				for i in 8:
					f.blatt_klein("blatt", Vector3(f.z(-0.1, 0.1), y + 0.1, -0.03), Vector3(f.z(-0.8, 0.8), f.z(-0.7, 0.7), 0.6).normalized(), Vector3(0, 0.5, 1).normalized(), f.z(0.12, 0.24), 0.07, Color("4f8436"), Color("a4c64a"))
			else:
				_bruchstein(e, vorn + (0.012 if verfallen else 0.0) + (f.z(0.005, 0.04) if fein else f.z(0.0, 0.055 if verfallen else lerpf(0.05, 0.1, alt))), ton, lerpf(0.09, 0.17, alt))
	if deckel > 0.0:
		var s := 0.0
		while s < lang - 0.05:
			var weit := f.z(0.6, 1.2)
			if lang - s - weit < 0.4:
				weit = lang - s
			f.lage = _an(Plan.auf(q, s), Plan.auf(q, s + weit), oben)
			var g := Plan.auf(q, s).distance_to(Plan.auf(q, s + weit)) * 0.5 - 0.004 - 0.0027 * (_lagen % 5)
			_lagen += 1
			f.stein("matt", Vector3(-g, 0, -0.42), Vector3(g, deckel + 0.01 + 0.006 * (_lagen % 5), f.z(0.07, 0.11)), STEIN.lerp(SAND, f.z(0.3, 0.55)), STEIN_OBEN, 0.03, 2, 0.03)
			s += weit
	elif ring and not verfallen:
		_ueberhang(q, h, 0.8)
	f.lage = Transform3D.IDENTITY


func _bretterwand(q: PackedVector2Array, h: float) -> void:
	var lang := _laenge(q)
	_mauern += 1
	h -= 0.01 + 0.002 * (_mauern % 3)
	var y := 0.0
	while y < h - 0.12:
		var hoch := f.z(0.2, 0.3)
		var s := 0.0
		while s < lang - 0.02:
			var weit := minf(f.z(1.2, 2.2), lang - s)
			if lang - s - weit < 0.4:
				weit = lang - s
			var teile := maxi(1, roundi(weit / 0.7))
			var vor := f.z(-0.045, -0.02)
			var ton := Color("9a714e").lerp(Color("7c5c44"), f.z(0, 1))
			for k in teile:
				var a := Plan.auf(q, s + weit * k / teile)
				var b := Plan.auf(q, s + weit * (k + 1) / teile)
				f.lage = _an(a, b, y)
				var g := a.distance_to(b) * 0.5
				_glatt("matt", Vector3(-g + (0.012 if k == 0 else 0.0), 0.01, -0.16), Vector3(g - (0.012 if k == teile - 1 else 0.0), minf(hoch, h - y) - 0.01, vor), ton.darkened(0.1), ton.lightened(0.06), y, y + hoch)
			s += weit
		y += hoch
	for k in maxi(2, roundi(lang / 1.3) + 1):
		var s := clampf(lang * k / maxi(1, roundi(lang / 1.3)), 0.1, lang - 0.1)
		var o := Plan.auf(q, s)
		f.lage = _an(Plan.auf(q, maxf(s - 0.1, 0)), Plan.auf(q, minf(s + 0.1, lang)))
		f.lage.origin = _r3(o, 0.0)
		f.rohr("matt", [Vector3(f.z(-0.04, 0.04), -0.05, 0.0), Vector3(0, 1.0, -0.02), Vector3(f.z(-0.05, 0.05), h + f.z(0.02, 0.22), -0.03)], [0.09, 0.08, 0.07], 7, HOLZ.darkened(0.2), HOLZ.lightened(0.15))
	f.lage = Transform3D.IDENTITY


func _weinfeld() -> void:
	var p := _hohe[0]
	var d := Vector2(1, 0.16).normalized()
	var s := Vector2(-d.y, d.x)
	for r in range(-12, 13):
		var letzt := Vector2.INF
		for k in range(-24, 25):
			var q := Vector2(-15.2, 0.4) + s * (r * 1.32 + 0.1 * sin(k * 0.7)) + d * (k * 0.86 + 0.43 * (r & 1))
			if not _in(p, q, 0.62) or _pfadweit(q) < 0.85 or not _frei(q, 0.42) or absf(q.y - 8.1) < 1.0 and q.x < -16.5:
				letzt = Vector2.INF
				continue
			if letzt != Vector2.INF:  # aufgeworfene Erde unter der Reihe
				_wall(letzt, q)
			letzt = q
			if f.wuerfel.randf() < 0.93:
				_rebe(f, _r3(q, Plan.HOCH), d, f.z(0.52, 0.68))
	_streue(0, 90, 0.6)


## Flacher Erdwall
func _wall(a: Vector2, b: Vector2) -> void:
	f.lage = _an(a, b, Plan.HOCH)
	var l := a.distance_to(b) * 0.5 + 0.02
	var c := ERDE_TIEF.lerp(ERDE, f.z(0.2, 0.7))
	var h := f.z(0.05, 0.08)
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, 1, s * 0.3).normalized()
		f.platt("matt", PackedVector3Array([Vector3(-l, h, 0), Vector3(l, h, 0), Vector3(l, -0.02, s * 0.3), Vector3(-l, -0.02, s * 0.3)]), n, c)
	f.lage = Transform3D.IDENTITY


func _weizenfeld() -> void:
	var garben := Plan.ort(["R", 102, 432])
	for x in range(-32, 50):
		for z in range(-56, 60):
			var q := Vector2(x + 0.5 * (z & 1), z) * 0.21 + Vector2(f.z(-0.06, 0.06), f.z(-0.06, 0.06))
			if not _in(_hohe[1], q, 0.42) or _pfadweit(q) < 0.62 + 0.12 * sin(q.x * 3.0) or not _frei(q, 0.24):
				continue
			var w := q.distance_to(garben)
			if w < 2.1 + 0.3 * sin(q.x * 4.0 + q.y * 3.0):  # hier wurde schon gemäht: Stoppeln in Reihen
				if z % 2 == 0:
					var h := f.z(0.05, 0.09)
					f.rohr("matt", [_r3(q, Plan.HOCH), _r3(q, Plan.HOCH + h)], [0.018, 0.016], 3, STROH_TIEF, STROH)
				continue
			_halme(_r3(q, Plan.HOCH), 0.5 + 0.07 * _rausch.get_noise_2d(q.x * 6.0, q.y * 6.0))
			if f.wuerfel.randf() < 0.012:
				_blume(_r3(q, Plan.HOCH), 0.5, [Color("e8452f"), Color("4a6fd0")][wuerfel(2)])
	_streue(1, 60, 0.35)


func _olivenhain() -> void:
	for q: Array in Plan.BAEUME:
		var o := Plan.ort(q)
		for k in 8:
			var v := o + Vector2(f.z(0.4, 1.0), 0).rotated(f.z(0, TAU))
			_stock(_r3(v, Plan.HOCH), f.z(0.24, 0.4))
	_streue(2, 210, 0.3)
	for nr in [3, 4]:
		_streue(nr, 26, 0.2)


## Gräser, Blumen, Steine und Trittsteine auf einem Feld, abseits der Wege dichter
func _streue(nr: int, zahl: int, rand: float) -> void:
	var p := _hohe[nr]
	var e := Rect2(p[0], Vector2.ZERO)
	for v in p:
		e = e.expand(v)
	for k in zahl:
		var q := e.position + Vector2(f.z(0, 1), f.z(0, 1)) * e.size
		if not _in(p, q, 0.12) or nr == 2 and _in(_platz, q) or not _frei(q, 0.2):
			continue
		var w := _pfadweit(q)
		if nr == 1 and Plan._abstand(p, q) > 0.6 and w > 0.7:
			continue
		if w < 0.45:
			if k % 3 == 0:
				_kiesel(_r3(q, Plan.HOCH), f.z(0.03, 0.09))
			continue
		_stock(_r3(q, Plan.HOCH), f.z(0.2, 0.42) if nr != 0 else f.z(0.16, 0.3))
		if k % 4 == 0:
			_kiesel(_r3(q + Vector2(0.3, 0.1), Plan.HOCH), f.z(0.05, 0.13))
	for i in p.size():  # am Rand entlang
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		for k in int(a.distance_to(b) / 0.42) + 1:
			var q := a.lerp(b, f.z(0, 1))
			var v := (b - a).orthogonal().normalized() * f.z(0.1, 0.3)
			q = q + v if _in(p, q + v) else q - v
			if _in(p, q) and _pfadweit(q) > 0.8 and _frei(q, 0.1) and not (nr == 2 and _in(_platz, q)) and f.wuerfel.randf() < 0.72:
				_stock(_r3(q, Plan.HOCH), f.z(0.2, 0.42))


func _kiesel(o: Vector3, g: float) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), o)
	f.quader("matt", Vector3(-g, -g * 0.4, -g * 0.8), Vector3(g, g * 0.7, g * 0.8), STEIN.lerp(SAND, f.z(0.2, 0.6)), STEIN_OBEN, g * 0.5, g * 0.2)
	f.lage = Transform3D.IDENTITY


## Unten in den Wegen: Bewuchs am Fuß der Wände, herabgefallene Steine, Fahrspuren bleiben frei
func _wegrand() -> void:
	var boden: Array[int] = []
	for i in karte.fest:
		if karte.kern_von[i].y < 0.1 and not karte.arten[i] in ["luft", "erde", "mauer"]:
			boden.append(i)
	for k in 5200:
		var q := Vector2(f.z(-25.6, 25.4), f.z(-16, 16))
		if q.x > 19.4 or not _in(_grenze, q, 0.06) or not _frei(q, 0.12, boden):
			continue
		var w := Plan._abstand(_grenze, q)
		var drin := false
		for p in _hohe:
			w = minf(w, Plan._abstand(p, q))
			drin = drin or _in(p, q)
		if drin or w < 0.05:
			continue
		var n := _rausch.get_noise_2d(q.x * 3.0, q.y * 3.0)
		if w < 0.38 and n > -0.12:
			_stock(_r3(q, 0.0), f.z(0.2, 0.46))
		elif w < 0.6 and k % 3 == 0:
			_kiesel(_r3(q, 0.0), f.z(0.05, 0.16))
		elif w > 0.6 and k % 9 == 0:
			if n > 0.15:
				_stock(_r3(q, 0.0), f.z(0.14, 0.24))
			else:
				_kiesel(_r3(q, 0.0), f.z(0.03, 0.07))
	# Ranken an Mauern: [Ort an der Wand, Richtung der Wand, Farben]
	for q: Array in [[Vector2(14.2, -11.17), Vector2(-1, 0), WEISS], [Vector2(11.9, -10.8), Vector2(-1, 0.45), EFEU], [Vector2(19.6, -4.0), Vector2(0, -1), ROT], [Vector2(19.6, 5.2), Vector2(0, -1), EFEU], [Vector2(19.0, 11.6), Vector2(-1, 0), ROT]]:
		f.lage = _an(q[0], q[0] + q[1])
		f.lage.origin = _r3(q[0], 0.0)
		_ranke([Vector3(-0.9, 1.95, 0), Vector3(-0.1, 2.0, 0), Vector3(0.7, 1.95, 0)], 0.2, q[2], 8.0, false)
		_ranke([Vector3(0.1, 1.9, 0), Vector3(0.2, 1.2, 0), Vector3(0.1, 0.6, 0)], 0.2, q[2], 8.0, false)
	f.lage = Transform3D.IDENTITY


func _pflaster() -> void:
	var p := Pflaster.new(f)
	p.farbe = func(m: Vector2) -> Color: return STEIN.lerp(SAND, 0.42 + 0.3 * _rausch.get_noise_2d(m.x * 5.0, m.y * 5.0)).lightened(0.1)
	p.waechst = func(o: Vector3) -> bool: return _rausch.get_noise_2d(o.x * 3.0, o.z * 3.0) > -0.05
	p.zelle = 0.5
	f.lage = Transform3D(Basis.IDENTITY, Vector3(0, Plan.HOCH + 0.004, 0))
	p.erde = Color("b49a68")
	p.umriss = _platz
	var feld := _groesstes(Geometry2D.offset_polygon(_hohe[2], 0.03))
	p.passt = func(e: Array) -> bool: return _in(_platz, (e[0] + e[2]) * 0.5) and e.all(func(v: Vector2) -> bool: return _in(feld, v))
	p.lege(Vector2(13.6, -3.6), Vector2(19.6, 12.0))
	f.lage = Transform3D.IDENTITY
	var hof := _vorhof()
	p.umriss = _groesstes(Geometry2D.offset_polygon(hof, 0.12))
	p.passt = func(e: Array) -> bool: return _in(hof, (e[0] + e[2]) * 0.5) and e.any(func(v: Vector2) -> bool: return not _in(_hohe[2], v))
	p.lege(Vector2(18.6, -14.2), Vector2(27.6, 14.8))


## Gepflasterter Hof vor dem Gutshaus samt Säulengang
func _vorhof() -> PackedVector2Array:
	return _groesstes(Geometry2D.intersect_polygons(_loch, PackedVector2Array([Vector2(19.0, -13.4), Vector2(27.7, -14.3), Vector2(27.7, 14.8), Vector2(20.4, 14.6), Vector2(19.2, 11.6)])))


## Feld aus Ziegelplatten auf einem beliebigen Viereck: a, b an der Traufe, c, d am First
func _ziegelfeld(w: Form, a: Vector3, b: Vector3, c: Vector3, d: Vector3, reihen: int, teile: int) -> void:
	var auf := ((c + d) - (a + b)).normalized()
	var n := (b - a).cross(d - a).normalized()
	if n.y < 0.0:
		n = -n
	w.platt("matt", PackedVector3Array([a, b, c, d]), n, ZIEGEL_TIEF)
	w.platt("matt", PackedVector3Array([a - n * 0.06, b - n * 0.06, c - n * 0.06, d - n * 0.06]), -n, HOLZ.darkened(0.2))
	for k in reihen:
		var u := 0.0
		for i in teile:
			var u1 := 1.0 if i == teile - 1 else (i + 1 + f.z(-0.2, 0.2) + (0.2 if k % 2 else -0.15)) / teile
			var v0 := float(k) / reihen
			var v1 := minf((k + 1.2) / reihen, 1.0)
			var tief := auf * (0.07 + f.z(0, 0.03))
			var q := [a.lerp(d, v0).lerp(b.lerp(c, v0), u) - tief, a.lerp(d, v0).lerp(b.lerp(c, v0), u1) - tief, a.lerp(d, v1).lerp(b.lerp(c, v1), u1), a.lerp(d, v1).lerp(b.lerp(c, v1), u)]
			var o := [q[0] + n * 0.13, q[1] + n * 0.13, q[2] + n * 0.035, q[3] + n * 0.035]
			q = q.map(func(x: Vector3) -> Vector3: return x - n * 0.03)
			var fl := [PackedVector3Array(q), PackedVector3Array(o)]
			for m in 4:
				fl.append(PackedVector3Array([q[m], q[(m + 1) % 4], o[(m + 1) % 4], o[m]]))
			var ton := ZIEGEL.lerp(ZIEGEL_TIEF, f.z(0, 0.28)) if f.wuerfel.randf() > 0.3 else ZIEGEL.lightened(f.z(0.03, 0.12))
			w.koerper("matt", fl, 0.022, ton, ton.lightened(0.06), 0.0)
			u = u1


func _gutshaus() -> void:
	# Pultdach über dem Säulengang, Fach für Fach der Rundung nach
	for l: Array in [Plan.VILLA, Plan.VILLA2]:
		var p := Plan.joche(l)
		var y0 := Plan.TRAUFE + 0.47
		var y1 := Plan.TRAUFE + 1.3
		for i in p.size() - 1:
			var n0 := Plan.aussen(p, i)
			var n1 := Plan.aussen(p, i + 1)
			var a := _r3(p[i] - n0 * 0.32, y0)
			var b := _r3(p[i + 1] - n1 * 0.32, y0)
			var c := _r3(p[i + 1] + n1 * (Plan.TIEF + 0.2), y1)
			var d := _r3(p[i] + n0 * (Plan.TIEF + 0.2), y1)
			_ziegelfeld(f, a, b, c, d, 5, 3)
			f.balken("matt", a + Vector3(0, 0.1, 0), d + Vector3(0, 0.12, 0), 0.16, 0.12, ZIEGEL.darkened(0.08), Vector3.UP, 0.04)
			for k in 4:  # Sparrenköpfe
				var u := (k + 0.5) / 4.0
				f.balken("matt", a.lerp(b, u) - Vector3(0, 0.1, 0), a.lerp(b, u).lerp(d.lerp(c, u), 0.3) - Vector3(0, 0.1, 0), 0.1, 0.12, HOLZ)
			var hin := _an(p[i], p[i + 1])
			_b.lage = hin
			var lang := p[i].distance_to(p[i + 1])
			_decke(Vector3(-lang * 0.5 - 0.5, y0 - 0.1, -Plan.TIEF - 0.3), Vector3(lang * 0.5 + 0.5, y0, 0.0))
			f.lage = hin
			if i % 3 == 1:  # Ranken an Säulen und Dachkante
				var bunt: Array = [ROT, EFEU, FLIEDER][i / 3 % 3]
				_ranke([Vector3(-lang * 0.5, 0, 0.02), Vector3(-lang * 0.5 + 0.1, 1.5, 0.08), Vector3(-lang * 0.5, 2.8, 0.02), Vector3(-lang * 0.5 + 0.5, 3.6, 0.12), Vector3(lang * 0.4, 3.7, 0.12)], 0.22, bunt, 8.0)
			elif i % 3 == 2:
				for k in 3:
					_busch(Vector3(lerpf(-0.6, 0.6, k / 2.0), Plan.BRUESTUNG - 0.02, -0.2), 0.24, [ROT[1], WEISS[1], Color.TRANSPARENT][k])
			f.lage = Transform3D.IDENTITY
		_b.lage = Transform3D.IDENTITY
		for i in p.size() - 1:  # Boden im Gang
			f.platt("matt", PackedVector3Array([_r3(p[i], -0.03), _r3(p[i + 1], -0.03), _r3(p[i + 1] + Plan.aussen(p, i + 1) * (Plan.TIEF + 0.2), -0.03), _r3(p[i] + Plan.aussen(p, i) * (Plan.TIEF + 0.2), -0.03)]), Vector3.UP, STEIN.lerp(SAND, 0.6))
		for q: Array in [[0, l], [p.size() - 1, l]]:  # Stirnseiten des Ganges
			var i: int = q[0]
			var n := Plan.aussen(p, i)
			f.lage = _an(p[i], p[i] + n * (Plan.TIEF + 0.3))
			_glatt("putz", Vector3(-1.15, -0.05, -0.12), Vector3(1.15, Plan.TRAUFE + 0.46, 0.12), PUTZ_UNTEN, PUTZ)
			for s: float in [-0.12, 0.12]:  # Giebel unter der Dachschräge
				f.platt("putz", PackedVector3Array([Vector3(-1.15, Plan.TRAUFE + 0.46, s), Vector3(1.15, Plan.TRAUFE + 0.46, s), Vector3(1.15, Plan.TRAUFE + 1.22, s)]), Vector3(0, 0, signf(s)), PUTZ)
			# Steinsockel außen, schließt ans Gelände an
			var hin := p[i] - p[1 if i == 0 else i - 1]
			var aussen_ := signf(f.lage.basis.z.dot(_r3(hin, 0.0)))
			var hoch := 0.0
			for x: float in [-0.8, 0.0, 0.8, 1.6]:
				var w: Vector3 = f.lage * Vector3(x, 0, aussen_ * 0.6)
				hoch = maxf(hoch, hoehe(w.x, w.z))
			var z0 := 0.05 if aussen_ > 0.0 else -0.5
			_mauerwerk(Vector3(-0.9, 0, z0), Vector3(1.6, hoch + 0.3, z0 + 0.45), 0, 0.3, 0.0, 0.62)
			f.quader("matt", Vector3(-0.92, hoch + 0.29, z0 - 0.04), Vector3(1.66, hoch + 0.41, z0 + 0.49), STEIN.lerp(SAND, 0.35), STEIN_OBEN, 0.012, 0.03)
			f.lage = Transform3D.IDENTITY
	_kellertor()
	# Haupthaus, Turm und Flügel dahinter, alle verschieden
	_fluegel(Vector2(32.6, 0.4), 90.0, 15.0, 8.4, 8.3, PUTZTON[1], 5)
	_fluegel(Vector2(30.4, -8.6), 96.0, 5.4, 5.2, 11.6, PUTZTON[2], 2)
	_fluegel(Vector2(28.6, -14.6), 78.0, 8.5, 5.6, 6.2, PUTZTON[0], 3)
	_fluegel(Vector2(30.2, 11.2), 80.0, 8.0, 6.4, 7.0, PUTZTON[3], 3)
	_fluegel(Vector2(27.6, 17.6), 62.0, 6.0, 4.8, 5.4, PUTZTON[4], 2)


func _kellertor() -> void:
	var a := Plan.ort(["R", 1270, 690])
	var b := Plan.ort(["R", 1270, 960])
	var m := (a + b) * 0.5
	var breit := b.y - a.y
	f.lage = Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(a.x + 0.05, 0, m.y))  # +z zeigt in den Hof
	var hb := breit * 0.5 - 0.85
	var loch := [0.0, hb * 2.0 - 0.5, -0.03, 3.75, 1.1, "tor"]
	_lochwand(-hb - 0.02, hb + 0.02, -0.05, 4.98, 0.5, [loch], PUTZ_UNTEN, Color("f0d6a2"), PUTZ_UNTEN)
	_bogentuer(loch, 0.01, -0.16, 9, HOLZ.darkened(0.1))
	_steinbogen(loch, 0.0, 0.5, 0.34)
	for y: float in [0.7, 2.2]:
		for s: float in [-1.0, 1.0]:
			_block(Vector3(minf(s * 0.05, s * (hb - 0.3)), y, -0.17), Vector3(maxf(s * 0.05, s * (hb - 0.3)), y + 0.14, -0.1), EISEN, EISEN.lightened(0.2), 0.02)
			for k in 5:
				_block(Vector3(s * (0.2 + k * 0.24) - 0.03, y + 0.04, -0.11), Vector3(s * (0.2 + k * 0.24) + 0.03, y + 0.1, -0.07), EISEN.lightened(0.15), EISEN.lightened(0.3), 0.01)
	_glatt("matt", Vector3(-0.03, 0, -0.17), Vector3(0.03, 3.72, -0.13), HOLZ.darkened(0.4), HOLZ.darkened(0.4))
	# Weintraube aus Stein über dem Tor
	var o := Vector3(0, 4.42, 0.28)
	for r in 4:
		for k in 4 - r:
			_beere(f, o + Vector3((k - (3 - r) * 0.5) * 0.15, -r * 0.13 + 0.12, 0), 0.09, STEIN_OBEN)
	for s: float in [-1.0, 1.0]:
		f.blatt_an("matt", o + Vector3(s * 0.12, 0.24, 0), Vector3(s, 0.15, 0.1).normalized(), Vector3.BACK, 0.42, 0.4, STEIN_OBEN.darkened(0.1), STEIN_OBEN, false, true)
		_ranke([Vector3(s * (hb + 0.45), 0, 0.42), Vector3(s * (hb + 0.35), 1.6, 0.42), Vector3(s * (hb + 0.5), 3.4, 0.42), Vector3(s * (hb - 0.2), 4.75, 0.3), Vector3(s * 0.7, 4.95, 0.25)], 0.3, ROT if s > 0.0 else EFEU, 8.0)
	f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(a.x + 1.0, 0, m.y))
	f.dach(breit + 0.7, 3.4, 4.97, 0.95, ZIEGEL, ZIEGEL_TIEF, HOLZ)
	f.lage = Transform3D.IDENTITY


## Verputztes Haus mit eigenem Dach, Ecksteinen und Fenstern. dreh in Grad, die Vorderseite zeigt nach Westen (bei 90)
func _fluegel(o: Vector2, dreh: float, b: float, t: float, h: float, ton: Color, spalten: int) -> void:
	var hin := Transform3D(Basis(Vector3.UP, deg_to_rad(-dreh)), _r3(o, 0.0))
	for w in 4:
		var hb := (b if w % 2 == 0 else t) * 0.5
		f.lage = hin * Transform3D(Basis(Vector3.UP, PI * 0.5 * w), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, (t if w % 2 == 0 else b) * 0.5))
		_glatt("putz", Vector3(-hb, 0, -0.2), Vector3(hb, h + 0.05 + w * 0.004, 0), ton.lerp(PUTZ_UNTEN, 0.7), ton, 0.0, h)
		if w == 1 and b > 14.0:
			continue
		var zahl := spalten if w % 2 == 0 else 2
		for k in zahl:
			var x := ((k + 0.5) / zahl - 0.5) * hb * 1.75 + f.z(-0.15, 0.15)
			for y: float in [h - 1.9, h - 4.6]:
				if y < 4.6 and w == 0 or y < 2.6 or f.wuerfel.randf() < 0.14:
					continue
				var hoch := f.z(0.95, 1.2)
				f.platt("matt", PackedVector3Array([Vector3(x - 0.38, y, 0.012), Vector3(x + 0.38, y, 0.012), Vector3(x + 0.38, y + hoch, 0.012), Vector3(x - 0.38, y + hoch, 0.012)]), Vector3.BACK, Color("3a3a4c"))
				_fenster([x, 0.76, y, y + hoch, 0.0, "fenster"], 0.0, [LADEN, Color("4d86a8"), Color("8a9a5c")][spalten % 3], 0, f.wuerfel.randf() < 0.3)
		if w % 2 == 0 and h < 9.0:
			_ranke([Vector3(-hb + 0.5, 3.0, 0), Vector3(-hb + 0.6, h - 2.0, 0), Vector3(-hb + 1.4, h - 0.5, 0)], 0.35, [EFEU, ROT, FLIEDER][w / 2 + spalten % 2], 7.0)
	f.lage = hin
	for e: Array in [[1, 1], [1, -1], [-1, 1], [-1, -1]]:
		_ecksteine(Vector3(e[0] * b * 0.5, 0, e[1] * t * 0.5), Vector2(e[0], e[1]), 2.0, h - 0.1)
	f.dach(b + 1.0, t + 1.0, h + 0.02, 0.9 + t * 0.14, ZIEGEL, ZIEGEL_TIEF, HOLZ)
	if spalten > 2:  # Schornstein
		_mauerwerk(Vector3(b * 0.24, h + 0.2, -t * 0.22), Vector3(b * 0.24 + 0.7, h + 2.2, -t * 0.22 + 0.7), 0, 0.3, 0.12, 0.4)
	f.lage = Transform3D.IDENTITY


# --- Umland ---

## Abstand vom Rand der Karte
func _weit(x: float, z: float) -> float:
	var q := Vector2(x, z)
	if absf(x) > 34.0 or absf(z) > 24.0:
		return Vector2(maxf(absf(x) - 26.0, 0.0), maxf(absf(z) - 16.0, 0.0)).length()
	return Plan._abstand(_loch, q)


## Hügelland: rundherum erst eben, dann sanfte Kuppen, im Westen ein Tal
func hoehe(x: float, z: float) -> float:
	var d := _weit(x, z)
	var h := Plan.RAND - 0.12 * smoothstep(0.0, 1.0, d)
	var berg := smoothstep(10.0, 95.0, d)
	h += berg * (9.0 + 7.0 * sin(x * 0.037 + 0.6) * cos(z * 0.031 - 0.4) + 5.0 * sin(z * 0.052 + x * 0.018) + 3.0 * sin(x * 0.083 - z * 0.06))
	h += smoothstep(80.0, 210.0, d) * (14.0 + 12.0 * sin(x * 0.021 + z * 0.013))
	return h + 0.3 * sin(x * 0.34) * sin(z * 0.27) * smoothstep(2.0, 12.0, d)


func _auf_land(x: float, z: float) -> Vector3:
	return Vector3(x, hoehe(x, z), z)


## Straße vom Westen über die Hügel, dazu die Zufahrt zum Gut
const STRASSE := [Vector2(-29, -12), Vector2(-34, -16), Vector2(-44, -18), Vector2(-54, -26), Vector2(-60, -38), Vector2(-54, -50), Vector2(-42, -58), Vector2(-34, -70), Vector2(-38, -86), Vector2(-52, -98)]
const ZUFAHRT := [Vector2(-29, -14), Vector2(-14, -20.5), Vector2(4, -21), Vector2(18, -21), Vector2(26, -24), Vector2(40, -26), Vector2(60, -36), Vector2(76, -34), Vector2(96, -46)]


static func _linienweit(l: Array, q: Vector2) -> float:
	var r := 999.0
	for i in l.size() - 1:
		r = minf(r, q.distance_to(Geometry2D.get_closest_point_to_segment(q, l[i], l[i + 1])))
	return r


static func _strassenweit(q: Vector2) -> float:
	return minf(_linienweit(STRASSE, q), _linienweit(ZUFAHRT, q))


## Nahe Felder gleich hinter dem Rand, damit das Land nicht leer wirkt
func _nachbarfelder() -> void:
	for r in 6:  # Reben im Norden
		for k in 40:
			var q := Vector2(-24.0 + k * 1.05 + r * 0.3, -23.4 - r * 1.7)
			if _strassenweit(q) > 1.8 and f.wuerfel.randf() < 0.94:
				_rebe(fern, _auf_land(q.x, q.y), Vector2(1, 0), f.z(0.9, 1.15))
	for r in 9:  # Reben im Südwesten
		for k in 22:
			var q := Vector2(-29.0 - r * 1.8, -9.0 + k * 1.1)
			if _strassenweit(q) > 2.0 and f.wuerfel.randf() < 0.94:
				_rebe(fern, _auf_land(q.x, q.y), Vector2(0, 1), f.z(0.9, 1.2))
	for q: Array in [[-20, 19.6, 1.3], [-15.2, 22.6, 1.45], [-9.0, 19.2, 1.2], [-3.8, 23.4, 1.4], [8.6, 20.4, 1.35], [14.5, 24.0, 1.5], [-17, 27.5, 1.4], [-10.5, 26.6, 1.3], [2.8, 27.6, 1.45], [9.5, 28.2, 1.3]]:  # Ölbäume im Süden
		_olive(f, _auf_land(q[0], q[1]), q[2])
	for q: Array in [[1.5, 19.6, 1.0], [20.4, 19.6, 1.1], [-25.4, -18.4, 1.05], [-28.4, 14.6, 1.15], [17.4, -18.2, 1.0]]:  # Linden
		_baum_nah(_auf_land(q[0], q[1]), q[2])
	for q: Array in [[-22.4, -17.2, 7.0], [-6.0, -17.6, 8.2], [-3.9, -18.0, 7.0], [9.6, -17.9, 8.8], [22.2, -17.8, 9.4], [24.6, -19.0, 8.2], [-28.6, -4.8, 8.4], [-28.9, 3.6, 7.4], [-24.4, 18.0, 8.6], [23.4, 21.0, 9.2], [26.2, 23.0, 8.0]]:
		_zypresse_schlank(f, _auf_land(q[0], q[1]), q[2])
	# Heuwagen neben der Zufahrt, Fässer und Krüge am Rand
	f.lage = Transform3D(Basis(Vector3.UP, 0.25), _auf_land(4.6, -18.6))
	_heuwagen(1.9, 0.85)
	f.lage = Transform3D(Basis(Vector3.UP, -0.5), _auf_land(-12.6, 18.4))
	_heuwagen(1.7, 0.8)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[-1.6, -16.8], [-0.7, -17.0], [-18.4, -15.4], [6.6, 18.0]]:
		_holzfass(Transform3D(Basis(Vector3.UP, q[0]), _auf_land(q[0], q[1])))
	for k in 460:
		var q := Vector2(f.z(-36, 24), f.z(-30, 32))
		if _in(_loch, q) or _weit(q.x, q.y) < 0.8 or _weit(q.x, q.y) > 13.0 or _strassenweit(q) < 1.4:
			continue
		var nah := f
		if _weit(q.x, q.y) > 5.0:
			f = fern  # ohne Schatten
		if k % 6 == 0:
			_busch(_auf_land(q.x, q.y), f.z(0.4, 0.8), [Color.TRANSPARENT, Color.TRANSPARENT, ROT[1], WEISS[1]][k / 6 % 4])
		else:
			_stock(_auf_land(q.x, q.y), f.z(0.35, 0.7))
			if k % 5 == 0:
				_kiesel(_auf_land(q.x + 0.5, q.y), f.z(0.1, 0.35))
		f = nah


func _heuwagen(hx: float, hz: float) -> void:
	_bohlen(Vector3(-hx, 0.62, -hz), Vector3(hx, 0.74, hz), 0, 0.26, HOLZ)
	for s: float in [-1.0, 1.0]:
		_bohlen(Vector3(-hx, 0.74, s * hz - 0.03), Vector3(hx, 1.1, s * hz + 0.03), 0, 0.17, HOLZ.lightened(0.1))
		_rolle(Vector3(0.1, 0.62, s * (hz + 0.12)), 0.62, 0.1)
		f.balken("matt", Vector3(hx, 0.68, s * 0.4), Vector3(hx + 1.7, 0.2, s * 0.32), 0.1, 0.1, HOLZ)
	f.stein("matt", Vector3(-hx + 0.05, 0.74, -hz + 0.05), Vector3(hx - 0.05, 1.4, hz - 0.05), STROH.darkened(0.12), STROH.lightened(0.1), 0.05, 2, 0.14)
	f.stein("matt", Vector3(-hx + 0.3, 1.3, -hz + 0.12), Vector3(hx - 0.25, 1.8, hz - 0.12), STROH.darkened(0.08), STROH.lightened(0.15), 0.08, 3, 0.2)
	for k in 90:
		var o := Vector3(f.z(-hx, hx) * 0.95, f.z(0.95, 1.7), 0)
		var s := 1.0 if k % 2 else -1.0
		o.z = s * (hz - 0.05 - (o.y - 1.0) * 0.12)
		f.blatt_klein("blatt", o, Vector3(f.z(-1, 1), f.z(-0.8, 0.3), s * 0.6).normalized(), Vector3(0, 0.5, s), f.z(0.2, 0.4), 0.04, STROH, AEHRE)


func _landschaft() -> void:
	# Zypressen an der Straße
	for l: Array in [STRASSE, ZUFAHRT]:
		var w := PackedVector2Array(l)
		var lang := _laenge(w)
		for v: float in [-2.9, 2.9]:  # jede Seite für sich: Lücken, kleine Gruppen, verschieden hoch
			var s := 12.0 + f.z(0, 6)
			while s < lang:
				var b := Plan.auf(w, s)
				var q := b + (b - Plan.auf(w, s - 0.5)).orthogonal().normalized() * (v * f.z(0.85, 1.7))
				if _weit(q.x, q.y) > 7.0:
					_zypresse_schlank(fern, _auf_land(q.x, q.y) - Vector3(0, 0.2, 0), f.z(4.5, 10.5))
				s += f.z(2.2, 4.0) if f.wuerfel.randf() < 0.4 else f.z(6.5, 17.0)
	# Feldstücke auf den Hügeln: [Mitte, halbe Größe, Drehung, Art]
	for q: Array in [[Vector2(-20, -52), Vector2(12, 9), 0.3, 0], [Vector2(6, -48), Vector2(10, 11), -0.2, 1], [Vector2(-78, -22), Vector2(12, 15), 0.5, 0], [Vector2(-66, 14), Vector2(14, 11), -0.3, 1], [Vector2(-48, 38), Vector2(13, 10), 0.6, 0], [Vector2(-16, 48), Vector2(14, 9), 0.1, 1], [Vector2(16, 52), Vector2(11, 12), -0.4, 0],
			[Vector2(44, 46), Vector2(12, 10), 0.4, 1], [Vector2(-90, 52), Vector2(18, 14), 0.2, 0], [Vector2(-30, 86), Vector2(20, 14), -0.2, 0], [Vector2(34, -72), Vector2(16, 11), 0.3, 0], [Vector2(-86, -70), Vector2(18, 14), -0.5, 1], [Vector2(12, -98), Vector2(20, 14), 0.1, 1], [Vector2(-122, 6), Vector2(18, 20), 0.2, 0]]:
		_feldstueck(q[0], q[1], q[2], q[3])
	# Weiler auf der Kuppe im Nordwesten, einzelne Höfe, ein kleiner Tempel
	for q: Array in [[-62, -58, 0.5, 7.5, 5.4, 5.0, 1], [-70, -62, -0.3, 6.0, 5.0, 7.2, 2], [-64, -66, 1.2, 5.0, 4.8, 11.5, 0], [-76, -56, 0.9, 8.6, 5.6, 4.4, 3], [-56, -65, 0.1, 6.4, 5.0, 6.0, 4], [-72, -71, 0.2, 9.0, 6.0, 5.6, 1], [-60, -74, -0.5, 6.2, 5.4, 4.2, 2],
			[-98, 26, 1.3, 9.0, 6.0, 5.4, 0], [-104, 33, 1.0, 5.0, 5.0, 8.6, 1], [-91, 33, 1.7, 6.0, 4.6, 3.8, 3], [-34, 64, 2.9, 9.5, 6.0, 5.6, 2], [-43, 67, 3.3, 5.6, 5.0, 4.0, 4], [22, -62, 0.2, 8.4, 5.6, 5.2, 4], [30, -58, -0.4, 5.0, 5.0, 7.6, 0], [30, 72, 3.0, 8.0, 6.0, 5.0, 1], [68, 30, -1.4, 9.0, 6.0, 6.0, 3]]:
		_hof(Transform3D(Basis(Vector3.UP, q[2]), _auf_land(q[0], q[1]) - Vector3(0, 0.5, 0)), q[3], q[4], q[5], PUTZTON[q[6]])
	_tempel(_auf_land(-118, -34) - Vector3(0, 0.8, 0))
	for k in 170:  # Haine, Hecken und einzelne Bäume
		var w := f.z(0, TAU)
		var r := f.z(38, 165)
		var q := Vector2(cos(w) * r * 1.1, sin(w) * r)
		if _rausch.get_noise_2d(q.x * 0.35, q.y * 0.35) < -0.02 or _strassenweit(q) < 4.0:
			continue
		match k % 5:
			0: _zypresse_schlank(fern, _auf_land(q.x, q.y) - Vector3(0, 0.2, 0), f.z(7, 11))
			1, 2: _olive(fern, _auf_land(q.x, q.y), f.z(1.5, 2.2))
			_: _baum_fern(_auf_land(q.x, q.y), f.z(0.9, 1.5))


## Feld auf einem Hügel: Rebzeilen oder goldener Weizen, folgt dem Gelände
func _feldstueck(m: Vector2, h: Vector2, dreh: float, art: int) -> void:
	if art == 1:
		_kornfeld(m, h, dreh)
		return
	var u := Vector2.RIGHT.rotated(dreh)
	var v := u.orthogonal()
	var weit := 2.2
	var zeilen := int(h.y * 2.0 / weit)
	for r in zeilen:
		var y := -h.y + (r + 0.5) * weit
		var l := h.x * (1.0 - 0.25 * absf(sin(r * 1.9 + m.x)) * 0.6)
		var teile := int(l * 2.0 / 2.4)
		for k in teile:
			var a := m + u * (-l + k * 2.4) + v * y
			var b := a + u * 2.44
			if _strassenweit(a) < 3.0 or _strassenweit(b) < 3.0 or f.wuerfel.randf() < 0.05:
				continue
			var d := v * 0.55
			var hoch := f.z(1.0, 1.35)
			var c := Color("4f7f34").lerp(Color("a3a83c"), f.z(0, 0.7))
			var p := [_auf_land(a.x + d.x, a.y + d.y), _auf_land(b.x + d.x, b.y + d.y), _auf_land(b.x - d.x, b.y - d.y), _auf_land(a.x - d.x, a.y - d.y)]
			var o := p.map(func(x: Vector3) -> Vector3: return x.lerp(_r3((a + b) * 0.5, x.y), 0.12) + Vector3(0, hoch, 0))
			fern.platt("matt", PackedVector3Array(o), Vector3.UP, c.lightened(0.08))
			for i in 4:
				var j := (i + 1) % 4
				var n: Vector3 = ((p[i] + p[j]) * 0.5 - (p[0] + p[2]) * 0.5).normalized()
				fern.platt("matt", PackedVector3Array([p[i] - Vector3(0, 0.3, 0), p[j] - Vector3(0, 0.3, 0), o[j], o[i]]), (n + Vector3.UP * 0.3).normalized(), c.darkened(0.12))
			_laub(fern, _r3((a + b) * 0.5, p[0].y + hoch * 0.8), Vector3(0.9, 0.5, 0.9), 6, 0.9, c.darkened(0.15), c.lightened(0.18), 0.4)


## Weizen in der Ferne: eine wogende Fläche mit unruhigem Rand, darauf Büschel von Ähren
func _kornfeld(m: Vector2, h: Vector2, dreh: float) -> void:
	const ZELLE := 1.3
	var ort := func(i: int, k: int) -> Vector2: return m + (Vector2(i, k) * ZELLE).rotated(dreh)
	var drin := func(i: int, k: int) -> bool:
		var q := Vector2(i + 0.5, k + 0.5) * ZELLE
		var w: Vector2 = ort.call(i, k)
		return pow(absf(q.x / h.x), 3.0) + pow(absf(q.y / h.y), 3.0) < 0.85 + 0.5 * _rausch.get_noise_2d(w.x * 1.5, w.y * 1.5) and _strassenweit(w) > 3.5
	var hoch := func(q: Vector2) -> Vector3: return _auf_land(q.x, q.y) + Vector3(0, 0.55 + 0.3 * _rausch.get_noise_2d(q.x * 3.0, q.y * 3.0), 0)
	var farbe := func(q: Vector2) -> Color: return STROH.lerp(STROH_TIEF, clampf(0.3 + 0.7 * _rausch.get_noise_2d(q.x * 1.3 + 40.0, q.y * 1.3), 0.0, 0.8))
	var auf := Vector3.UP
	for i in range(-int(h.x / ZELLE) - 2, int(h.x / ZELLE) + 2):
		for k in range(-int(h.y / ZELLE) - 2, int(h.y / ZELLE) + 2):
			if not drin.call(i, k):
				continue
			var e: Array = [ort.call(i, k), ort.call(i + 1, k), ort.call(i + 1, k + 1), ort.call(i, k + 1)]
			var o: Array = e.map(hoch)
			var c: Array = e.map(farbe)
			fern.tri("matt", o[0], o[1], o[2], auf, auf, auf, c[0], c[1], c[2])
			fern.tri("matt", o[0], o[2], o[3], auf, auf, auf, c[0], c[2], c[3])
			for j in 4:  # Rand bis in den Boden
				var n: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][j]
				if not drin.call(i + n.x, k + n.y):
					var l := (j + 1) % 4
					var v := Vector2(n).rotated(dreh)
					fern.platt("matt", PackedVector3Array([o[j] - Vector3(0, 1.2, 0), o[l] - Vector3(0, 1.2, 0), o[l], o[j]]), (_r3(v, 0.6)).normalized(), STROH_TIEF)
			for j in 3:
				var q: Vector2 = ort.call(i, k) + (Vector2(f.z(0, 1), f.z(0, 1)) * ZELLE).rotated(dreh)
				var fuss: Vector3 = hoch.call(q) - Vector3(0, 0.12, 0)
				var x := Vector3.RIGHT.rotated(auf, f.z(0, TAU)) * f.z(0.18, 0.34)
				var t: Color = farbe.call(q)
				fern.tri("blatt", fuss - x, fuss + x, fuss + x * f.z(-0.8, 0.8) + Vector3(0, f.z(0.35, 0.6), 0), auf, auf, auf, t.darkened(0.08), t.darkened(0.08), t.lightened(0.16))


## Haus in der Ferne mit Fenstern je Stockwerk, Tür, Anbau und Ziegeldach
func _hof(lage: Transform3D, b: float, t: float, h: float, ton: Color) -> void:
	for teil: Array in [[Vector3.ZERO, b, t, h], [Vector3(b * 0.5 + 1.3, 0, 0.5), 3.4, t * 0.75, h * 0.55]]:
		if teil[1] < 3.5 and b < 6.1:
			continue
		var hin: Transform3D = lage * Transform3D(Basis.IDENTITY, teil[0])
		for w in 4:
			var hb: float = (teil[1] if w % 2 == 0 else teil[2]) * 0.5
			fern.lage = hin * Transform3D(Basis(Vector3.UP, PI * 0.5 * w), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, (teil[2] if w % 2 == 0 else teil[1]) * 0.5))
			var o: float = teil[3]
			var u := ton.lerp(PUTZ_UNTEN, 0.6)
			fern.tri("putz", Vector3(-hb, -1.5, 0), Vector3(hb, -1.5, 0), Vector3(hb, o, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK, u, u, ton)
			fern.tri("putz", Vector3(-hb, -1.5, 0), Vector3(hb, o, 0), Vector3(-hb, o, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK, u, ton, ton)
			var viereck := func(x: float, y: float, bx: float, by: float, z: float, c: Color) -> void:
				fern.platt("matt", PackedVector3Array([Vector3(x - bx, y, z), Vector3(x + bx, y, z), Vector3(x + bx, y + by, z), Vector3(x - bx, y + by, z)]), Vector3.BACK, c)
			for i in maxi(1, roundi(hb * 0.75)):
				var x := ((i + 0.5) / maxi(1, roundi(hb * 0.75)) - 0.5) * hb * 1.8
				var y := o - 1.75
				while y > 0.9:
					if fern.wuerfel.randf() > 0.15:
						viereck.call(x, y, 0.38, 1.05, 0.03, Color("3a3a4c"))
						viereck.call(x - 0.56, y, 0.17, 1.05, 0.05, LADEN)
						viereck.call(x + 0.56, y, 0.17, 1.05, 0.05, LADEN)
						viereck.call(x, y - 0.14, 0.6, 0.13, 0.06, HOLZ)
					y -= 2.6
			if w == 0:
				viereck.call(hb * 0.4, -0.1, 0.75, 2.6, 0.04, STEIN_OBEN)
				viereck.call(hb * 0.4, -0.1, 0.52, 2.35, 0.07, HOLZ)
		fern.lage = hin
		fern.dach(teil[1] + 0.9, teil[2] + 0.9, teil[3] + 0.03, 1.0 + teil[2] * 0.12, ZIEGEL.lerp(ZIEGEL_TIEF, fern.z(0, 0.25)), ZIEGEL_TIEF, HOLZ, true)
	fern.lage = lage
	fern.quader("matt", Vector3(b * 0.2, h + 0.2, -0.9), Vector3(b * 0.2 + 0.7, h + 2.0, -0.2), ton, STEIN_OBEN, 0.03, 0.05)
	fern.krone("blatt", Vector3(-b * 0.5, 0.8, t * 0.5), Vector3(1.0, 1.2, 0.8), 30, 0.7, BLATT_T, Color("86bf3e"), 0.5, true)
	fern.krone("blatt", Vector3(b * 0.1, 0.5, t * 0.5 + 0.3), Vector3(0.9, 0.7, 0.6), 24, 0.55, Color("a8264e"), Color("e0447a"), 0.6, true)
	fern.lage = Transform3D.IDENTITY


func _tempel(o: Vector3) -> void:
	fern.lage = Transform3D(Basis(Vector3.UP, 1.2), o)
	for k in 3:
		fern.quader("matt", Vector3(-4.6 + 0.4 * k, 0.5 * k, -6.4 + 0.4 * k), Vector3(4.6 - 0.4 * k, 0.5 * k + 0.5, 6.4 - 0.4 * k), PUTZ_UNTEN, PUTZ, 0.02, 0.05)
	fern.quader("matt", Vector3(-2.2, 1.5, -4.4), Vector3(2.2, 6.4, 3.4), PUTZ_UNTEN, PUTZ, 0.02, 0.05)
	for x in 4:
		for z in 6:
			if x in [0, 3] or z in [0, 5]:
				var p := Vector3(-3.3 + x * 2.2, 1.5, -5.1 + z * 2.04)
				fern.rohr("matt", [p, p + Vector3(0, 4.9, 0)], [0.42, 0.34], 8, PUTZ, PUTZ)
	fern.quader("matt", Vector3(-3.9, 6.4, -5.7), Vector3(3.9, 7.2, 5.7), PUTZ_UNTEN, PUTZ, 0.02, 0.05)
	for s: float in [-1.0, 1.0]:
		fern.platt("matt", PackedVector3Array([Vector3(-4.0, 7.2, s * 5.6), Vector3(4.0, 7.2, s * 5.6), Vector3(0, 9.1, s * 5.6)]), Vector3(0, 0, s), PUTZ)
		fern.platt("matt", PackedVector3Array([Vector3(s * 4.3, 7.15, -6.0), Vector3(s * 4.3, 7.15, 6.0), Vector3(0, 9.3, 6.0), Vector3(0, 9.3, -6.0)]), Vector3(s * 0.45, 1, 0).normalized(), ZIEGEL)
	fern.lage = Transform3D.IDENTITY


# --- Boden ---

func _farbe_oben(nr: int, q: Vector2) -> Color:
	var g := _rausch.get_noise_2d(q.x, q.y) + 0.4 * _rausch.get_noise_2d(q.x * 3.1, q.y * 3.1)
	var rand := Plan._abstand(_hohe[nr], q)
	var c: Color = [ERDE.lerp(ERDE_TIEF, 0.25), Color("d3a552"), Color("d6b277"), ERDE, ERDE, WEG, WEG][nr]
	var gruen: float = [0.24, 0.12, 0.74, 0.7, 0.7, 0.4, 0.4][nr]
	c.a = clampf(maxf(gruen, 0.66 * smoothstep(0.7, 0.2, rand)) + g * 0.9, 0.0, 1.0)
	var w := _pfadweit(q)
	var weg := WEG.lerp(ERDE_HELL, 0.4)
	weg.a = clampf(0.08 + 0.3 * smoothstep(0.25, 0.0, w) * (0.5 + g), 0.0, 1.0)  # in der Mitte zwischen den Spuren wächst etwas
	return c.lerp(weg, smoothstep(0.95, 0.45, w + g * 0.35))


## Abstand zur nächsten Grabenwand
func _wandweit(q: Vector2) -> float:
	var w := Plan._abstand(_grenze, q)
	for p in _hohe:
		w = minf(w, Plan._abstand(p, q))
	return w


## 0 am Gutshaus, 1 auf der anderen Seite: So weit sind Pflaster und Mauern verfallen
static func _verfall(x: float) -> float:
	return smoothstep(17.0, -17.0, x)


## Boden der Feldwege: festgetretene Erde, darauf alte Platten und Gras. Am Haus liegt das Pflaster fast geschlossen, mit dem
## Abstand kommen Risse, Lücken und Gras dazu, gegenüber sind nur noch brüchige Reste übrig.
## Alles bleibt unter 3,5 cm, gelaufen wird auf der glatten Ebene y = 0.
func _wegboden() -> void:
	var hof := _vorhof()
	var ohne := _groesstes(Geometry2D.offset_polygon(hof, 0.1))
	var grund := ERDE.lerp(WEG, 0.55)
	var e := Rect2(_grenze[0], Vector2.ZERO)
	for v in _grenze:
		e = e.expand(v)
	_raster(f, _groesstes(Geometry2D.offset_polygon(_grenze, 0.15)), 1.0, func(_v: Vector2) -> float: return -0.043, func(_v: Vector2) -> Color: return grund, ohne, "putz")
	# Wo Gras wächst: negativ, je kleiner, desto weiter drin
	var gras := func(q: Vector2) -> float:
		var v := _verfall(q.x)
		var g := _rausch.get_noise_2d(q.x * 2.0, q.y * 2.0)
		var fein := _rausch.get_noise_2d(q.x * 9.0 + 30.0, q.y * 9.0)
		var d := _wandweit(q) - (lerpf(0.1, 0.92, v) + lerpf(0.25, 0.5, v) * g + 0.3 * fein)
		d = minf(d, (lerpf(0.75, 0.2, v) - _rausch.get_noise_2d(q.x * 3.0 + 70.0, q.y * 3.0) - 0.35 * fein) * 0.9)
		return maxf(d, 0.2 - Plan._abstand(hof, q) * (-1.0 if _in(hof, q) else 1.0))
	var fugen := []
	var fehlt := []  # Orte, an denen eine Platte fehlt: dort ist Gras nachgewachsen
	var p := Pflaster.new(f)
	p.grund = false
	p.zelle = 0.46
	p.farbe = func(m: Vector2) -> Color:
		var v := _verfall(m.x)
		var c := STEIN.lerp(SAND, 0.42 + 0.35 * _rausch.get_noise_2d(m.x * 5.0, m.y * 5.0)).lightened(f.z(0.02, 0.1) * (1.4 - v))
		return c.lerp(MOOS, f.z(0.15, 0.35)) if f.wuerfel.randf() < 0.3 * v else c.darkened(f.z(0.0, 0.03 + 0.09 * v))
	p.waechst = func(o: Vector3) -> bool: return f.wuerfel.randf() < 0.2 + 0.8 * _verfall(o.x)
	p.passt = func(l: Array) -> bool:
		var m: Vector2 = (l[0] + l[2]) * 0.5
		if not _in(_grenze, m) or l.any(func(v: Vector2) -> bool: return _in(hof, v)) or _hohe.any(func(h: PackedVector2Array) -> bool: return _in(h, m)):
			return false
		var v := _verfall(m.x)
		if gras.call(m) < -0.12:
			return false
		if f.wuerfel.randf() < 0.3 * v * v:
			fehlt.append(m)
			return false
		p.risse = lerpf(0.25, 1.0, v)
		p.luecken = lerpf(0.1, 0.8, v)
		fugen.append(l[0])
		return true
	f.lage = Transform3D(Basis.IDENTITY, Vector3(0, -0.01, 0))  # immer unter der Grasnarbe
	p.lege(e.position, e.end)
	f.lage = Transform3D.IDENTITY
	p.passt = Callable()
	# Grasnarbe: Dreiecke, an der Grenze genau beschnitten. Zum Rand hin läuft sie flach unter die Platten aus.
	const ZELLE := 0.27
	var x0 := floori(e.position.x / ZELLE)
	var z0 := floori(e.position.y / ZELLE)
	var ecke := {}
	for x in ceili(e.size.x / ZELLE) + 2:
		for z in ceili(e.size.y / ZELLE) + 2:
			var q := (Vector2(x0 + x, z0 + z) + Vector2(f.z(-0.3, 0.3), f.z(-0.3, 0.3))) * ZELLE
			if not _in(_grenze, q) and Plan._abstand(_grenze, q) > 0.3 or _hohe.any(func(h: PackedVector2Array) -> bool: return _in(h, q, 0.3)):
				continue
			var d: float = gras.call(q)
			for m: Vector2 in fehlt:
				d = minf(d, m.distance_to(q) - 0.55 - 0.5 * _rausch.get_noise_2d(q.x * 9.0, q.y * 9.0))
			ecke[Vector2i(x, z)] = [_r3(q, lerpf(-0.03, 0.022 + 0.011 * f.wuerfel.randf(), smoothstep(0.0, -0.17, d))), d]
	var gruen: Array[Color] = [Color("7d9440"), Color("8fa246"), Color("6f8a3c")]
	for i: Vector2i in ecke:
		var o := [ecke[i], ecke.get(i + Vector2i(1, 0)), ecke.get(i + Vector2i(1, 1)), ecke.get(i + Vector2i(0, 1))]
		if o.has(null):
			continue
		for t: Array in ([[0, 1, 2], [0, 2, 3]] if (i.x + i.y) % 2 else [[0, 1, 3], [1, 2, 3]]):
			var teil := []
			var rand := []
			for k in 3:
				var a: Array = o[t[k]]
				var b: Array = o[t[(k + 1) % 3]]
				if a[1] < 0.0:
					teil.append(a[0])
				if (a[1] < 0.0) != (b[1] < 0.0):
					var s: Vector3 = (a[0] as Vector3).lerp(b[0], a[1] / (a[1] - b[1]))
					s.y = -0.03
					teil.append(s)
					rand.append(s)
			if teil.size() < 3:
				continue
			var m: Vector3 = (teil[0] + teil[1] + teil[2]) / 3.0
			var c := gruen[0].lerp(gruen[1], smoothstep(-0.1, 0.15, _rausch.get_noise_2d(m.x * 1.7 + 20.0, m.z * 1.7))).lerp(gruen[2], f.z(0.0, 0.3))
			for k in teil.size() - 2:
				f.tri("matt", teil[0], teil[k + 1], teil[k + 2], Vector3.UP, Vector3.UP, Vector3.UP, c, c, c)
			if rand.size() == 2:  # Halme verdecken den Rand
				var quer: Vector3 = (rand[1] - rand[0]).cross(Vector3.UP).normalized()
				if quer.dot(m - rand[0]) > 0.0:
					quer = -quer
				for j in ceili(rand[0].distance_to(rand[1]) * 9.0):
					var w: Vector3 = (rand[0] as Vector3).lerp(rand[1], f.z(0, 1)) - quer * f.z(0.02, 0.12)
					w.y = 0.0
					f.blatt_klein("blatt", w, (quer * f.z(0.1, 1.0) + Vector3(f.z(-0.7, 0.7), f.z(0.35, 1.2), f.z(-0.7, 0.7))).normalized(), Vector3.UP, f.z(0.08, 0.2), 0.03, gruen[2], gruen[1].lightened(f.z(0.05, 0.25)))
			elif f.wuerfel.randf() < 0.13:
				f.grasbueschel("blatt", m, 7, f.z(0.08, 0.17), 0.15, gruen[2], Color("b9c456"))
	for q: Vector2 in fugen:  # einzelne Büschel in den Fugen
		if f.wuerfel.randf() < 0.1 + 0.5 * _verfall(q.x) and gras.call(q) > 0.0 and _wandweit(q) > 0.1:
			f.grasbueschel("blatt", _r3(q, 0.0), 6, f.z(0.06, 0.13), 0.07, gruen[2], Color("b9c456"))


func _farbe_land(q: Vector2) -> Color:
	var g := _rausch.get_noise_2d(q.x * 0.5, q.y * 0.5) + 0.45 * _rausch.get_noise_2d(q.x * 2.1, q.y * 2.1)
	var c := SAND.lerp(ERDE_HELL, 0.4)
	c.a = clampf(0.62 + g * 1.0, 0.0, 1.0)
	var w := _strassenweit(q)
	var weg := WEG
	weg.a = 0.05
	return c.lerp(weg, smoothstep(2.0, 1.0, w + g * 0.5))


## Raster über einem Umriss, an den Rändern genau beschnitten
func _raster(w: Form, p: PackedVector2Array, s: float, hoch: Callable, farbe: Callable, ohne := PackedVector2Array(), stoff := "boden") -> void:
	var e := Rect2(p[0], Vector2.ZERO)
	for v in p:
		e = e.expand(v)
	for i in range(floori(e.position.x / s), ceili(e.end.x / s)):
		for k in range(floori(e.position.y / s), ceili(e.end.y / s)):
			var o := Vector2(i, k) * s
			var zelle := PackedVector2Array([o, o + Vector2(s, 0), o + Vector2(s, s), o + Vector2(0, s)])
			var stuecke: Array[PackedVector2Array] = Geometry2D.intersect_polygons(zelle, p)
			if ohne:
				var neu: Array[PackedVector2Array] = []
				for q in stuecke:
					neu.append_array(Geometry2D.clip_polygons(q, ohne))
				stuecke = neu
			for q in stuecke:
				if Geometry2D.is_polygon_clockwise(q) and stuecke.size() > 1:
					continue
				var ecken := Geometry2D.triangulate_polygon(q)
				for t in range(0, ecken.size(), 3):
					var d := [q[ecken[t]], q[ecken[t + 1]], q[ecken[t + 2]]]
					var y := d.map(func(v: Vector2) -> Vector3: return Vector3(v.x, hoch.call(v), v.y))
					var n := d.map(func(v: Vector2) -> Vector3: return Vector3(hoch.call(v - Vector2(0.4, 0)) - hoch.call(v + Vector2(0.4, 0)), 0.8, hoch.call(v - Vector2(0, 0.4)) - hoch.call(v + Vector2(0, 0.4))).normalized())
					w.tri(stoff, y[0], y[1], y[2], n[0], n[1], n[2], farbe.call(d[0]), farbe.call(d[1]), farbe.call(d[2]))


func _gelaende() -> void:
	f.lage = Transform3D.IDENTITY
	for nr in _hohe.size():
		var p := _hohe[nr]
		_raster(f, p, 0.5, func(v: Vector2) -> float: return Plan.HOCH - (0.006 if nr > 4 else 0.0) - (0.03 * smoothstep(0.9, 0.6, Plan._abstand(_platz, v)) if nr == 2 else 0.0), func(v: Vector2) -> Color: return _farbe_oben(nr, v), _platz if nr == 2 else PackedVector2Array())
		var ecken := Geometry2D.triangulate_polygon(p)  # darunter eine Platte, sie wirft den Schatten in die Wege
		for t in range(0, ecken.size(), 3):
			f.platt("matt", PackedVector3Array([_r3(p[ecken[t]], Plan.HOCH - 0.06), _r3(p[ecken[t + 1]], Plan.HOCH - 0.06), _r3(p[ecken[t + 2]], Plan.HOCH - 0.06)]), Vector3.UP, ERDE)
	_wegboden()
	var nah := PackedVector2Array([Vector2(-48, -36), Vector2(48, -36), Vector2(48, 36), Vector2(-48, 36)])
	var land := func(v: Vector2) -> float: return hoehe(v.x, v.y)
	var genau := func(v: Vector2) -> float:  # am Übergang zum groben Raster liegen alle Punkte auf dessen Kanten
		if absf(v.y) == 36.0:
			var x := floorf(v.x / 6.0) * 6.0
			return lerpf(hoehe(x, v.y), hoehe(x + 6.0, v.y), (v.x - x) / 6.0)
		if absf(v.x) == 48.0:
			var z := floorf(v.y / 6.0) * 6.0
			return lerpf(hoehe(v.x, z), hoehe(v.x, z + 6.0), (v.y - z) / 6.0)
		return hoehe(v.x, v.y)
	_raster(f, nah, 1.5, genau, _farbe_land, _groesstes(Geometry2D.offset_polygon(_loch, 0.35)))
	_raster(fern, PackedVector2Array([Vector2(-240, -240), Vector2(240, -240), Vector2(240, 240), Vector2(-240, 240)]), 6.0, land, _farbe_land, nah)
