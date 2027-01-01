extends "res://grafik/orte/werft.gd"
## Kaiserthermen: ein riesiges, halb verfallenes Bad in den Hügeln. Über der mittleren Halle ist das Gewölbe eingestürzt,
## drumherum Dampfbad mit Kuppel, Kaltbad, Heizräume und Höfe mit Becken. Aus dem Entwurf Ludus entstanden.
## Lagen stehen in Bildpunkten der Layoutkarte, _p rechnet sie in Meter um.

const MASS := 20.6
const OG := 3.2
const GRAU: Array[Color] = [Color("a39c92"), Color("cfc7b8"), Color("eee7d8")]
const WARM: Array[Color] = [Color("bd9f7e"), Color("dcc4a0"), Color("f4e6ca")]
const SALBEI := Color("8fae92")
const PUTZE: Array[Color] = [Color("f3e7d2"), Color("ecc0a4"), Color("f6f0e4"), Color("c4dbd2"), Color("efd9b6")]
const LADEN_: Array[Color] = [Color("3f9a94"), Color("4f8a9a"), Color("5fa58f"), Color("3f86a0")]
const STROH := Color("e2bd62")
const ZIEGELBAND: Array[Color] = [Color("b56648"), Color("d08a66"), Color("e6ab88")]
const MARMOR: Array[Color] = [Color("d6cdc4"), Color("efe8dc"), Color("fbf6ec")]
const NASS: Array[Color] = [Color("3aa6a4"), Color("5cc3b8"), Color("8fdccb")]
const BECKEN := [[842.0, 1006.0, 930.0, 1094.0], [1118.0, 1262.0, 640.0, 742.0], [850.0, 1020.0, 703.0, 812.0], [442.0, 602.0, 1270.0, 1319.0], [1540.0, 1664.0, 780.0, 880.0],
	[1636.0, 1726.0, 1295.0, 1400.0], [1205.0, 1268.0, 1180.0, 1330.0], [1300.0, 1405.0, 1222.0, 1256.0], [535.0, 605.0, 954.0, 984.0], [779.0, 805.0, 1188.0, 1246.0], [1220.0, 1260.0, 922.0, 954.0]]
## Rinnen tragen das Wasser von Becken zu Becken, unter den Mauern hindurch
const RINNEN := [[330.0, 846.0, 984.0, 1000.0], [1002.0, 1642.0, 978.0, 994.0], [1642.0, 1658.0, 978.0, 1064.0], [1658.0, 1716.0, 1048.0, 1064.0], [886.0, 902.0, 810.0, 932.0],
	[1016.0, 1122.0, 710.0, 726.0], [1258.0, 1402.0, 632.0, 648.0], [1504.0, 1562.0, 650.0, 666.0], [1562.0, 1578.0, 650.0, 784.0], [926.0, 942.0, 1090.0, 1276.0], [934.0, 1226.0, 1386.0, 1402.0],
	[1226.0, 1242.0, 1326.0, 1402.0], [1264.0, 1640.0, 1306.0, 1322.0], [1642.0, 1658.0, 1064.0, 1299.0], [362.0, 378.0, 706.0, 984.0], [362.0, 554.0, 690.0, 706.0], [362.0, 378.0, 1000.0, 1292.0],
	[378.0, 444.0, 1276.0, 1292.0], [1232.0, 1248.0, 950.0, 978.0]]

const SPIEGEL := -0.075  # So hoch steht das Wasser in Becken und Rinnen. Nur fürs Auge, gelaufen wird auf Höhe null

var _nr := 0
var _fensterzahl := 0
var _kern := 0.0  # so viel kleiner sind die Kerne der Mauern, damit sich Nachbarn nicht genau decken


## Form, die Flächen mit abgewandter Seite gleich weglässt: Rückseiten von Steinen, die an einer Wand sitzen
class Thermenform extends Form:
	const AUSWEICHEN := {18: 0.0055, 28: 0.004, 33: 0.004, 52: -0.0025, 343: 0.0025, 344: 0.0025, 971: 0.0025, 1856: 0.0025, 2027: 0.0025, 2029: -0.0025, 2031: 0.0025, 2040: 0.0025, 2061: 0.0025, 2090: 0.0025, 2278: 0.0025, 2286: 0.0025, 2297: 0.0025, 2303: 0.0025, 2434: 0.0025, 2446: 0.0025, 2769: 0.0025, 3064: 0.0025, 3217: 0.004, 4000: 0.0025, 4094: 0.0025, 4102: 0.0025, 4106: 0.0025, 4111: 0.0025, 4118: 0.0025, 4136: 0.0025, 5100: 0.0025, 5101: 0.0025, 5176: 0.0025, 5207: 0.0025, 5230: -0.0025, 5245: 0.0025, 5276: 0.0025, 5286: -0.0025, 5441: 0.0025}  # Steine, die trotzdem auf gleicher Höhe wie ein Nachbar landen (tests/test_flimmern.gd)
	var weg := Vector3.ZERO
	var nr := 17
	var relief := false  # liegt auf einer Wand oder dem Boden: eigener Stoff „wand“, der keinen Schatten wirft

	func tri(id: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cc: Color, da := Vector3.ZERO, db := Vector3.ZERO, dc := Vector3.ZERO) -> void:
		if weg != Vector3.ZERO:
			var n := (b - a).cross(c - a)
			if n.dot(na + nb + nc) < 0.0:
				n = -n
			if n.dot(weg) > 0.45 * n.length():
				return
		super("wand" if relief and id == "matt" else id, a, b, c, na, nb, nc, ca, cb, cc, da, db, dc)

	func balken(id: String, a: Vector3, b: Vector3, breit: float, hoch: float, farbe: Color, auf := Vector3.UP, fase := 0.015) -> void:
		var o := _rueck()
		var alt := weg  # der Balken dreht sich seine Lage selbst
		weg = Vector3.ZERO
		super(id, a + o, b + o, breit, hoch, farbe, auf, fase)
		weg = alt

	func stein(id: String, a: Vector3, b: Vector3, farbe: Color, oben: Color, schief := 0.06, schnitte := 4, fase := 0.03) -> void:
		var o := _rueck()
		super(id, a + o, b + o, farbe, oben, schief, schnitte, fase)

	func quader(id: String, a: Vector3, b: Vector3, farbe: Color, oben: Color, schief := 0.02, fase := 0.028) -> void:
		var o := _rueck()
		super(id, a + o, b + o, farbe, oben, schief, fase)

	## Jeder Stein sitzt ein paar Millimeter anders, damit nie zwei Flächen genau aufeinander liegen und flimmern
	func _rueck() -> Vector3:
		nr += 1
		return (Vector3.ONE * AUSWEICHEN.get(nr, 0.0)) + Vector3(nr * 5 % 11 - 5, nr * 7 % 13 - 6, nr * 3 % 11 - 5) * 0.0011


func _form() -> Form:
	return Thermenform.new()


func _init(k: Karte) -> void:
	super(k)
	for m in get_children():
		if m is MeshInstance3D and m.name.begins_with("nass_"):
			m.material_override = _nasser_stoff()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m is MeshInstance3D and m.name.begins_with("wand_"):
			m.material_override = werk("matt")
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Was hierin entsteht, wirft keinen Schatten. Dahinter muss etwas liegen, das es tut
func _als_relief(bauen: Callable) -> void:
	var alt: bool = f.get("relief")
	f.set("relief", true)
	bauen.call()
	f.set("relief", alt)


## Baut etwas ohne Flächen, die nach -z zeigen
func _ohne_ruecken(bauen: Callable, weg := Vector3.FORWARD) -> void:
	var alt: Vector3 = f.get("weg")
	f.set("weg", weg)
	_als_relief(bauen)
	f.set("weg", alt)


func _glatt(id: String, a: Vector3, b: Vector3, unten: Color, oben: Color, y0 := 0.0, y1 := 2.7) -> void:
	super(id, a + Vector3.ONE * _kern, b - Vector3.ONE * _kern, unten, oben, y0, y1)


func _holzkiste(a: Vector3, b: Vector3) -> void:
	_ohne_ruecken(func() -> void: super._holzkiste(a, b))


## Lässt am Ende weg, was niemand sehen kann: unter der Erde und außerhalb des Feldes abgewandt.
## Was zur Sonne zeigt, bleibt, es wirft Schatten.
func _siebe() -> void:
	for id: String in ["matt", "wand"]:
		_siebe_stoff(id)


func _siebe_stoff(id: String) -> void:
	var sonne := Basis.from_euler(Vector3(deg_to_rad(_stimmung().hoch), deg_to_rad(_stimmung().seite), 0)).z
	var p: PackedVector3Array = f._p[id]
	var n: PackedVector3Array = f._n[id]
	var c: PackedColorArray = f._c[id]
	var stueck := 30000
	var teile := ceili(p.size() / float(stueck))
	var neu := []
	neu.resize(teile)
	var x := 41.5
	var z := 23.3
	var eins := func(nr: int) -> void:
		var pp := PackedVector3Array()
		var nn := PackedVector3Array()
		var cc := PackedColorArray()
		var ab := -1
		var ende := mini((nr + 1) * stueck, p.size())
		for i in range(nr * stueck, ende + 1, 3):
			var ja := false
			if i < ende:
				var a := p[i]
				ja = a.y > -0.09 or p[i + 1].y > -0.09 or p[i + 2].y > -0.09 or absf(a.x) > x or absf(a.z) > z
				if ja and (absf(a.x) > x or absf(a.z) > z):
					var v := (p[i + 2] - a).cross(p[i + 1] - a)
					if v.dot(sonne) < 0.0:  # der Punkt des Feldes, der am weitesten vor der Fläche liegt
						ja = v.dot(Vector3(x if v.x > 0.0 else -x, 16.0 if v.y > 0.0 else 0.0, z if v.z > 0.0 else -z) - a) > 0.0
			if ja and ab < 0:
				ab = i
			elif not ja and ab >= 0:
				pp.append_array(p.slice(ab, i))
				nn.append_array(n.slice(ab, i))
				cc.append_array(c.slice(ab, i))
				ab = -1
		neu[nr] = [pp, nn, cc]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(eins, teile, -1, true))
	var ganz := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
	for t: Array in neu:
		for k in 3:
			ganz[k].append_array(t[k])
	f._p[id] = ganz[0]
	f._n[id] = ganz[1]
	f._c[id] = ganz[2]
var _kreise := [[598.0, 648.0, 3.5], [886.0, 1335.0, 3.9], [1455.0, 655.0, 2.8], [1180.0, 1330.0, 0.0], [286.0, 1017.0, 2.35], [1759.0, 1054.0, 2.35]]


static func _p(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3((x - 1025.0) / MASS, y, (z - 1002.5) / MASS)


func _stimmung() -> Dictionary:
	return {"hoch": -18.0, "seite": -28.0, "sonne": "ff842a", "kraft": 2.35, "schatten": "d48ea6", "umlicht": 0.5, "nebel": "f07a34", "nebel_ab": 25.0, "nebel_bis": 420.0}


## Sonnenuntergang. Die Sonne steht quer zu den langen Wegen, damit sie keiner der beiden Seiten in den Augen liegt
func _licht(s: Dictionary) -> void:
	super(s)
	var h := ShaderMaterial.new()
	h.shader = load("res://grafik/orte/thermen_himmel.gdshader")
	h.set_shader_parameter("sonne", _sonne.basis.z)
	_umwelt.sky.sky_material = h
	_nasser_stoff().set_shader_parameter("sonne", _sonne.basis.z)


# --- Kästen, die genau so aussehen, wie sie sind ---

func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = _b.lage
	_ton = GRAU if i % 3 else WARM
	var m := (a + b) * 0.5
	var lang := 0 if b.x - a.x > b.z - a.z else 2
	match art:
		"mauer":
			_mauerwerk(a, b, lang, 0.4, 0.16, 0.75)
		"gitterwand":
			_gitterwand(a, b, lang)
		"ruinenwand":
			_ton = WARM
			_kern = 0.002 * (i % 6)
			_mauerwerk(a - Vector3(1, 0, 1) * (0.036 + 0.005 * (i % 4)), b + Vector3(0.036 + 0.005 * (i % 4), 0.006 * (i % 5), 0.036 + 0.005 * (i % 4)), lang, 0.4, 0.14 if b.y > 3.0 or b.y < 1.0 else 0.0, 0.7)
			_kern = 0.0
		"trog":
			_pflanztrog(a, b, lang)
		"becken":
			_brunnen(a, b)
		"zisterne":
			_zisterne(a, b, i)
		"saeule":
			_freisaeule(a, b)
		"marmor":
			_marmorstapel(a, b, 2)
		"marmorhoch":
			_marmorstapel(a, b, 3)
		"karren":
			_marmorwagen(a, b, i % 3)
		"staemme":
			_stammstapel(a, b)
		"holzkiste":
			_holzkiste(a, b)
		"holzstapel":
			_holzkiste(a, Vector3(b.x, (a.y + b.y) * 0.5 - 0.01, b.z))
			_holzkiste(Vector3(a.x + 0.08, (a.y + b.y) * 0.5, a.z + 0.05), b - Vector3(0.05, 0, 0.09))
		"steinbank":
			_steinbank(a, b, 0.64, false)
		"beetbank":
			_steinbank(a, b, 0.58, true)
		"steinplatte":
			_steinplatten(Vector3(a.x, 0, a.z), b)
		"kuebel":
			_kuebel(a, b)
		"kistenstapel":
			var z := lerpf(a.z, b.z, 0.55)
			_holzkiste(a, Vector3(b.x, b.y, z - 0.02))
			_holzkiste(Vector3(a.x, a.y, z + 0.02), Vector3(b.x, a.y + (b.y - a.y) * 0.62, b.z))
		"fass1":
			var r := minf(b.x - a.x, b.z - a.z) * 0.5
			_holzfass(Transform3D(Basis(Vector3.UP, i).scaled(Vector3(r / 0.45, (b.y - a.y) / 0.96, r / 0.45)), Vector3(m.x, a.y, m.z)))
		"fass4":
			_fassgruppe(a, b)
		"saecke":
			_bohlen(a, Vector3(b.x, a.y + 0.12, b.z), 2, 0.3, BRETT)
			for k in 5:
				var g := (b - a) * Vector3(0.24, 0.45, 0.24)
				var o := Vector3([0.27, 0.73, 0.27, 0.73, 0.5][k], [0, 0, 0, 0, 0.42][k], [0.27, 0.27, 0.73, 0.73, 0.5][k]) * (b - a) + a + Vector3(0, 0.1, 0)
				var c := Color("dcc08c").lerp(Color("b99e74"), f.z(0, 1))
				f.stein("matt", o - Vector3(g.x, 0, g.z), o + Vector3(g.x, g.y, g.z), c, c.lightened(0.2), 0.12, 7, 0.09)
		"brunnenwand":
			_brunnenwand(a, b)
		"sockel":
			_siegerstatue(a, b, m.x < 0.0)
		"puppe":
			_puppenpodest(a, b)
		"terrasse":
			_zwinger(a, b)
		"laube":
			_laube(a, b)
		"tisch":
			_grobtisch(a, b)
			_krug(Vector3(m.x, b.y, m.z + 0.2), 0.4, LEHM)
			_teller(Vector3(m.x + 0.1, b.y, m.z - 0.35))
		"bank":
			_pritsche(a, b, lang)
		"wandschirm":
			_wandschirm(a, b, lang)
		"bord":
			_bord(a, b + Vector3(0, 0.7, 0), 3, 1)
		"dampfbank":
			_dampfbank(a, b)
		"schwitzbank":
			_schwitzbank(a, b, lang)
		"labrum":
			_labrum(Vector3(m.x, 0, m.z), (b.x - a.x) * 0.5, b.y)
		"esse":
			_esse(a, b)
	f.lage = Transform3D.IDENTITY


## Liege mit Beinen, Decke und Kissen
func _pritsche(a: Vector3, b: Vector3, lang: int) -> void:
	var g := b - a
	f.lage = f.lage * Transform3D(Basis(Vector3.UP, 0.0 if lang == 0 else PI * 0.5), Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5))
	var h := Vector3(g[lang] * 0.5, g.y, g[2 - lang] * 0.5)
	for x: float in [-h.x + 0.08, h.x - 0.08]:
		for z: float in [-h.z + 0.08, h.z - 0.08]:
			_balken_grob(Vector3(x, 0, z), Vector3(x, h.y - 0.1, z), 0.13, 0.13, 0.0, Vector3.RIGHT)
	_glatt("matt", Vector3(-h.x + 0.1, 0.05, -h.z + 0.12), Vector3(h.x - 0.1, h.y - 0.2, h.z - 0.12), HOLZ.darkened(0.3), HOLZ.darkened(0.3))
	_bohlen(Vector3(-h.x, h.y - 0.28, -h.z), Vector3(h.x, h.y - 0.1, h.z), 2, 0.3, HONIG.lerp(GRAUHOLZ, 0.4))
	f.stein("matt", Vector3(-h.x + 0.04, h.y - 0.12, -h.z + 0.03), Vector3(h.x - 0.04, h.y - 0.01, h.z - 0.03), Color("e8dcbf"), Color("f3ead2"), 0.04, 6, 0.05)
	f.stein("matt", Vector3(-h.x * 0.35, h.y - 0.22, -h.z - 0.015), Vector3(h.x + 0.01, h.y + 0.012, h.z + 0.015), SALBEI.darkened(0.12), SALBEI.lightened(0.1), 0.04, 6, 0.04)
	f.stein("matt", Vector3(-h.x + 0.08, h.y - 0.04, -h.z + 0.08), Vector3(-h.x * 0.55, h.y + 0.09, h.z - 0.08), Color("c98a70"), Color("e0a88c"), 0.06, 6, 0.07)


## Holzrahmen mit gespanntem Tuch in Bahnen
func _wandschirm(a: Vector3, b: Vector3, lang: int) -> void:
	var g := b - a
	f.lage = f.lage * Transform3D(Basis(Vector3.UP, 0.0 if lang == 0 else PI * 0.5), Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5))
	var l := g[lang] * 0.5
	var t := minf(g[2 - lang] * 0.5, 0.09)
	var n := maxi(1, roundi(l * 2.0 / 0.8))
	for k in n:
		var x0 := lerpf(-l, l, float(k) / n)
		var x1 := lerpf(-l, l, float(k + 1) / n)
		for j in 4:
			var c := (Color("eadcb8") if (j + k) % 2 else Color("b9735c")).darkened(f.z(0, 0.05))
			_block(Vector3(lerpf(x0, x1, j * 0.25), 0.18, -t * 0.35), Vector3(lerpf(x0, x1, (j + 1) * 0.25), g.y - 0.12, t * (0.35 + 0.25 * (j % 2))), c, c.lightened(0.08), 0.02)
	for k in n + 1:
		var x := lerpf(-l + 0.06, l - 0.06, float(k) / n)
		_balken_grob(Vector3(x, 0, 0), Vector3(x, g.y, 0), 0.12, t * 2.0, 0.0, Vector3.RIGHT)
	for y: float in [0.16, g.y - 0.08]:
		_balken_grob(Vector3(-l, y, 0), Vector3(l, y, 0), 0.1, t * 1.8)


func _teller(o: Vector3) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, o)
	f.dreh("matt", [Vector2(0, 0.01), Vector2(0.1, 0.01), Vector2(0.17, 0.06), Vector2(0.15, 0.06), Vector2(0, 0.025)], 12, [LEHM, LEHM, LEHM.lightened(0.2), LEHM_TIEF])
	for k in 5:
		_knolle(Vector3(cos(k * 1.3) * 0.07, 0.07, sin(k * 1.3) * 0.07), 0.05, [Color("b9432f"), Color("8a9c4c"), OCKER][k % 3])
	f.lage = alt


## Runder Holzschild mit Rand und Buckel aus Bronze, liegt auf der Ebene z = 0. Jeder ist anders bemalt.
func _schild(o: Vector3, r: float, nr := 0) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.BACK, f.z(-0.2, 0.2)) * Basis(Vector3.RIGHT, PI * 0.5), o)
	var c: Color = [NASS[0], Color("c9785a"), MARMOR[1], Color("4c86a0"), Color("7fae9a")][nr % 5]
	var d: Color = [MARMOR[2], MARMOR[2], NASS[0], MARMOR[2], MARMOR[2]][nr % 5]
	var bronze := Color("cfc3b2")
	f.dreh("matt", [Vector2(r, 0.0), Vector2(r, 0.05), Vector2(r * 0.9, 0.075), Vector2(r * 0.88, 0.055), Vector2(r * 0.62, 0.075), Vector2(r * 0.5, 0.08), Vector2(r * 0.26, 0.085), Vector2(r * 0.22, 0.14), Vector2(0.0, 0.18)], 18, [bronze.darkened(0.2), bronze, bronze.darkened(0.3), c, d, c, bronze.darkened(0.2), bronze.lightened(0.15)])
	f.lage = alt


func _holzschwert(_t: Transform3D, _eisen := false) -> void:
	pass


## Steintrog voller Kräuter und Blumen
func _pflanztrog(a: Vector3, b: Vector3, lang: int) -> void:
	var rand := b.y - 0.28
	_mauerwerk(a, Vector3(b.x, rand, b.z), lang, 0.34, 0.12, 0.6, 0.0)
	var g := b - a
	var n := maxi(3, roundi(g[lang] / 0.36))
	var bunt: Array = [ROT, WEISS, FLIEDER, EFEU][_nr % 4]
	_nr += 1
	for k in n:
		var o := (a + b) * 0.5
		o[lang] = lerpf(a[lang] + 0.22, b[lang] - 0.22, k / (n - 1.0))
		o.y = rand + 0.1
		var q := minf(g[2 - lang] * 0.5, 0.42)
		f.krone("blatt", o, Vector3(0.3, 0.2, 0.3) if q > 0.3 else Vector3(0.24, 0.18, q), 24, 0.24, bunt[0] if k % 3 == 1 else EFEU[0], bunt[1] if k % 3 == 1 else EFEU[1], 0.5, true)
	for s: float in [-1.0, 1.0]:
		for k in ceili(g[lang] / 1.3):
			var o := (a + b) * 0.5
			o[lang] = f.z(a[lang] + 0.3, b[lang] - 0.3)
			o[2 - lang] += s * g[2 - lang] * 0.5
			o.y = rand - 0.12
			f.krone("blatt", o, Vector3(0.22, 0.22, 0.1) if lang == 0 else Vector3(0.1, 0.22, 0.22), 14, 0.19, EFEU[0], EFEU[1], 0.95, true)


func _brunnen(a: Vector3, b: Vector3) -> void:
	_ton = MARMOR
	var d := 0.36
	for q: Array in [[a, Vector3(b.x, 0.86, a.z + d), 0], [Vector3(a.x, a.y, b.z - d), Vector3(b.x, 0.86, b.z), 0], [Vector3(a.x + 0.004, a.y, a.z + d), Vector3(a.x + d, 0.855, b.z - d), 2], [Vector3(b.x - d, a.y, a.z + d), Vector3(b.x - 0.004, 0.855, b.z - d), 2]]:
		_mauerwerk(q[0], q[1], q[2], 0.34, 0.16, 0.6, 0.03)
	var m := (a + b) * 0.5
	f.platt("nass", PackedVector3Array([Vector3(a.x + d, 0.68, a.z + d), Vector3(b.x - d, 0.68, a.z + d), Vector3(b.x - d, 0.68, b.z - d), Vector3(a.x + d, 0.68, b.z - d)]), Vector3.UP, NASS[0])
	for k in 5:
		var o := Vector3(m.x + f.z(-0.6, 0.6), 0.686, m.z + f.z(-0.6, 0.6))
		f.platt("matt", PackedVector3Array([o + Vector3(-0.3, 0, 0), o + Vector3(0, 0, -0.03), o + Vector3(0.3, 0, 0), o + Vector3(0, 0, 0.03)]), Vector3.UP, NASS[2])
	f.lage = Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
	f.lage = Transform3D.IDENTITY


## Leiterwagen, +x ist die Deichsel. ladung: 0 Heu, 1 Fässer, 2 Schilde und Speere
func _leiterwagen(a: Vector3, b: Vector3, ladung: int) -> void:
	var g := b - a
	var hin := f.lage * Transform3D(Basis(Vector3.UP, 0.0 if g.x > g.z else PI * 0.5), Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5))
	f.lage = hin
	var h := Vector3(maxf(g.x, g.z) * 0.5, g.y, minf(g.x, g.z) * 0.5)
	_glatt("matt", Vector3(-h.x + 0.4, 0.2, -h.z + 0.4), Vector3(h.x - 0.4, 0.6, h.z - 0.4), TEER, TEER)
	_bohlen(Vector3(-h.x, 0.58, -h.z + 0.2), Vector3(h.x, 0.7, h.z - 0.2), 0, 0.28, GRAUHOLZ)
	for s: float in [-1.0, 1.0]:
		for k in 2:
			_block(Vector3(-h.x + f.z(0, 0.08), 0.72 + k * 0.23, s * (h.z - 0.27) - 0.035), Vector3(h.x - f.z(0, 0.08), 0.93 + k * 0.23, s * (h.z - 0.27) + 0.035), LADEN_[ladung].lerp(GRAUHOLZ, 0.35 + 0.2 * k), GRAUHOLZ.lightened(0.15), 0.02)
		for x: float in [-h.x + 0.15, 0.0, h.x - 0.15]:
			_balken_grob(Vector3(x, 0.55, s * (h.z - 0.17)), Vector3(x, 1.28, s * (h.z - 0.14)), 0.1, 0.1, 0.0, Vector3.RIGHT)
		for x: float in [-h.x * 0.56, h.x * 0.56]:
			_rolle(Vector3(x, 0.52, s * (h.z - 0.06)), 0.52, 0.11)
	match ladung:
		0:
			for k in 7:
				var o := Vector3(lerpf(-h.x + 0.55, h.x - 0.55, k / 6.0), 0.95 + 0.12 * (k % 2), f.z(-0.1, 0.1))
				f.stein("matt", o - Vector3(0.5, 0.25, h.z - 0.36), o + Vector3(0.5, h.y - 1.0, h.z - 0.36), STROH.darkened(f.z(0, 0.15)), STROH.lightened(0.14), 0.16, 8, 0.1)
			for k in 110:
				var o := Vector3(f.z(-h.x + 0.1, h.x - 0.1), f.z(0.95, h.y - 0.05), f.z(-1, 1) * (h.z - 0.32))
				f.blatt_klein("blatt", o, Vector3(f.z(-1, 1), f.z(-0.2, 1), f.z(-1, 1)).normalized(), Vector3.UP, f.z(0.2, 0.36), 0.03, STROH.darkened(0.25), STROH.lightened(0.12))
		1:
			for k in 3:
				_holzfass(Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(0.95, 0.95, 1.3)), Vector3(lerpf(-h.x + 0.6, h.x - 0.6, k / 2.0), 1.12, -0.6)))
		2:
			for k in 6:
				_block(Vector3(-h.x + f.z(0, 0.3), 0.71 + (k / 3) * 0.17, -0.42 + (k % 3) * 0.29), Vector3(h.x - f.z(0, 0.3), 0.87 + (k / 3) * 0.17, -0.15 + (k % 3) * 0.29), GRAUHOLZ.lerp(HONIG, f.z(0, 0.8)), HONIG.lightened(0.2), 0.02)
			for k in 3:
				var alt := f.lage
				f.lage = hin * Transform3D(Basis(Vector3.UP, k * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.14), Vector3(lerpf(-h.x + 0.6, h.x - 0.6, k / 2.0), 1.1 + k * 0.03, 0))
				_schild(Vector3.ZERO, 0.45, k)
				f.lage = alt


func _speer(_a: Vector3, _b2: Vector3) -> void:
	pass


## Sieger aus Marmor auf einem hohen, bewachsenen Sockel
func _siegerstatue(a: Vector3, b: Vector3, west: bool) -> void:
	_ton = GRAU
	_block(a, Vector3(b.x, 0.3, b.z), GRAU[0], GRAU[2], 0.05)
	_block(a + Vector3(0.1, 0.28, 0.1), Vector3(b.x - 0.1, 1.68, b.z - 0.1), GRAU[1], GRAU[2], 0.04)
	_block(Vector3(a.x, 1.66, a.z), b, GRAU[1], GRAU[2], 0.05)
	for s in 4:
		var q := _seite(a + Vector3(0.1, 0, 0.1), b - Vector3(0.1, 0, 0.1), s)
		f.lage = q[0]
		_block(Vector3(-q[1] + 0.16, 0.48, -0.02), Vector3(q[1] - 0.16, 1.5, 0.022), GRAU[0].lightened(0.1), GRAU[2], 0.02)
		if s % 2:
			_schild(Vector3(0, 1.0, 0.03), 0.36, 2 if west else 0)
		_ranke([Vector3(q[1] - 0.15, 0, 0), Vector3(q[1] - 0.2, 0.9, 0), Vector3(q[1] - 0.45, 1.6, 0)], 0.16, EFEU, 7.0)
	f.lage = Transform3D.IDENTITY
	var figur := Figur.new(Color("cfc6b4"), false, "caesar" if west else "athene")
	figur.position = Vector3((a.x + b.x) * 0.5, b.y, (a.z + b.z) * 0.5)
	figur.rotation.y = -PI * 0.5 if west else PI * 0.5
	figur.scale = Vector3.ONE * 1.22
	add_child(figur)


## Rundbrunnen: eine große Schale auf einem Sockel
func _puppenpodest(a: Vector3, b: Vector3) -> void:
	_ton = GRAU
	_mauerwerk(a, b, 0, 0.36, 0.14, 0.55)
	f.lage = Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, b.y, (a.z + b.z) * 0.5))
	f.dreh("matt", [Vector2(0.3, 0), Vector2(0.28, 0.1), Vector2(0.15, 0.18), Vector2(0.13, 0.5), Vector2(0.24, 0.58), Vector2(0.6, 0.78), Vector2(0.7, 0.92), Vector2(0.62, 0.93), Vector2(0.0, 0.84)], 16, [MARMOR[0], MARMOR[1], MARMOR[0], MARMOR[1], MARMOR[1], MARMOR[1], MARMOR[2], MARMOR[2], NASS[1]])
	f.dreh("matt", [Vector2(0.09, 0.84), Vector2(0.07, 1.05), Vector2(0.24, 1.14), Vector2(0.27, 1.22), Vector2(0.0, 1.18)], 12, [MARMOR[1], MARMOR[1], MARMOR[1], MARMOR[2], NASS[1]])
	for k in 6:
		var w := TAU * k / 6.0
		var d := Vector3(cos(w), 0, sin(w))
		f.rohr("matt", [d * 0.26 + Vector3(0, 1.2, 0), d * 0.36 + Vector3(0, 1.14, 0), d * 0.42 + Vector3(0, 0.88, 0)], [0.018, 0.022, 0.026], 5, NASS[2], NASS[2])
	f.lage = Transform3D.IDENTITY


func _esse(a: Vector3, b: Vector3) -> void:
	_ton = WARM
	_mauerwerk(a, Vector3(b.x, b.y - 0.12, b.z), 2, 0.3, 0.12, 0.5)
	var m := (a + b) * 0.5
	for k in 2:  # Feuerlöcher zum Raum hin
		var z := m.z + (k - 0.5) * 1.1
		f.platt("matt", PackedVector3Array([Vector3(b.x + 0.05, 0.1, z + 0.26), Vector3(b.x + 0.05, 0.1, z - 0.26), Vector3(b.x + 0.05, 0.42, z - 0.26), Vector3(b.x + 0.05, 0.58, z), Vector3(b.x + 0.05, 0.42, z + 0.26)]), Vector3.RIGHT, Color("3a1c1a"))
		_flamme(Vector3(b.x + 0.09, 0.1, z), 0.26, 4)
		for s: float in [-1.0, 1.0]:
			_block(Vector3(b.x - 0.02, 0.0, z + s * 0.33 - 0.08), Vector3(b.x + 0.12, 0.46, z + s * 0.33 + 0.08), ZIEGELBAND[0], ZIEGELBAND[1], 0.02)
		_block(Vector3(b.x - 0.02, 0.56, z - 0.44), Vector3(b.x + 0.13, 0.7, z + 0.44), MARMOR[0], MARMOR[2], 0.025)
	for k in 46:  # Haufen heißer Steine, unten glühen sie noch
		var g := f.z(0.1, 0.17)
		var hoch := f.z(0.0, 1.0)
		var o := Vector3(m.x + f.z(-0.48, 0.48) * (1.0 - hoch * 0.6), b.y - 0.14 + hoch * 0.3, m.z + f.z(-1.05, 1.05) * (1.0 - hoch * 0.45))
		var c := Color("8a3d2a").lerp(Color("6b6674"), smoothstep(0.0, 0.5, hoch + f.z(-0.1, 0.2)))
		f.stein("matt", o - Vector3(g, g * 0.7, g), o + Vector3(g, g * 0.7, g), c, c.lightened(0.16), 0.05, 5, 0.05)


## Zwei Stufen aus glatten Marmorplatten an der Wand des Dampfbads. Je Kasten eine Stufe
func _dampfbank(a: Vector3, b: Vector3) -> void:
	var x := a.x
	while x < b.x - 0.01:
		var e := minf(x + f.z(0.9, 1.4), b.x)
		if b.x - e < 0.6:
			e = b.x
		var c := MARMOR[0].lerp(MARMOR[1], f.z(0, 1))
		_block(Vector3(x + 0.006, 0, a.z), Vector3(e - 0.006, b.y - 0.1, b.z - 0.05), c.darkened(0.06), c, 0.02)
		f.quader("matt", Vector3(x + 0.004, b.y - 0.11, a.z), Vector3(e - 0.004, b.y, b.z), c, MARMOR[2], 0.012, 0.035)
		var n := roundi((e - x) / 0.2)
		for k in n:  # Mosaikband an der Stirn
			if b.y > 0.4:
				var u := lerpf(x + 0.03, e - 0.03, float(k) / n)
				f.platt("matt", PackedVector3Array([Vector3(u + 0.012, b.y - 0.31, b.z - 0.043), Vector3(u + (e - x - 0.06) / n - 0.012, b.y - 0.31, b.z - 0.043), Vector3(u + (e - x - 0.06) / n - 0.012, b.y - 0.15, b.z - 0.043), Vector3(u + 0.012, b.y - 0.15, b.z - 0.043)]), Vector3.BACK, [Color("2f7f8c"), MARMOR[2], Color("c9785a"), NASS[2]][k % 4])
		x = e


## Saunabank aus hellen Brettern auf kräftigen Balken. lang: Achse, an der sie entlangläuft
func _schwitzbank(a: Vector3, b: Vector3, lang: int) -> void:
	var holz := Color("d9a266").lerp(GRAUHOLZ, 0.15)
	_bohlen(Vector3(a.x, b.y - 0.09, a.z), b, lang, 0.17, holz)
	var g := b - a
	var n := maxi(2, roundi(g[lang] / 1.1) + 1)
	for k in n:
		for s in 2:
			var o := a
			o[lang] = lerpf(a[lang] + 0.1, b[lang] - 0.1, k / (n - 1.0))
			o[2 - lang] = a[2 - lang] + 0.09 if s == 0 else b[2 - lang] - 0.1
			_balken_grob(Vector3(o.x, -0.02, o.z), Vector3(o.x, b.y - 0.08, o.z), 0.13, 0.13, 0.0, Vector3.RIGHT)
	var dunkel := holz.darkened(0.45)
	_glatt("matt", a + Vector3(0.14, 0, 0.14), Vector3(b.x - 0.14, b.y - 0.1, b.z - 0.14), dunkel, dunkel)


## Flaches Waschbecken auf einem Fuß
func _labrum(o: Vector3, r: float, h: float) -> void:
	f.lage = Transform3D(Basis.IDENTITY, o)
	f.dreh("matt", [Vector2(0.34, -0.02), Vector2(0.34, 0.1), Vector2(0.24, 0.16), Vector2(0.17, 0.3), Vector2(0.15, h - 0.36), Vector2(0.24, h - 0.26)], 12, [MARMOR[0], MARMOR[2], MARMOR[1], MARMOR[1], MARMOR[1], MARMOR[0]])
	_brunnenschale(r, h, 0.3)
	f.lage = Transform3D.IDENTITY


## Raum 15 ist das Dampfbad, Raum 16 die Sauna: alles, was nur zum Ansehen ist
func _schwitzraeume() -> void:
	f.lage = Transform3D.IDENTITY
	# Dampfbad: Mosaikfries über den Bänken und Dampf aus dem warmen Becken
	for w: Array in [[Transform3D(Basis.IDENTITY, _p(1362, 1151)), 3.3, []], [Transform3D(Basis(Vector3.UP, -PI * 0.5), _p(1433, 1180)), 1.3, []], [Transform3D(Basis(Vector3.UP, PI * 0.5), _p(1291, 1232)), 1.5, []]]:
		f.lage = w[0]
		var zahl := roundi(w[1] * 2.0 / 0.19)
		for k in zahl:
			for reihe in 4:
				var x := lerpf(-w[1], w[1], float(k) / zahl)
				var c: Color = Color("2f7f8c") if reihe in [0, 3] else [NASS[2], MARMOR[2], Color("c9785a"), NASS[0]][(k + reihe * 2) % 4]
				if f.wuerfel.randf() < 0.93:
					f.quader("matt", Vector3(x + 0.008, 1.35 + reihe * 0.19, 0.0), Vector3(x + w[1] * 2.0 / zahl - 0.008, 1.525 + reihe * 0.19, 0.085 + 0.003 * (k % 3)), c, c.lightened(0.08), 0.01, 0.012)
	f.lage = Transform3D.IDENTITY
	_dampf_im_raum(_p(1352, 1239, 0.05), Vector3(2.4, 0.0, 0.7), 18, 0.055, 1.7)
	_dampf_im_raum(_p(1362, 1200, 0.15), Vector3(2.8, 0.1, 1.2), 7, 0.045, 1.4)
	for q: Array in [[1330, 0.9], [1384, 0.9], [1402, 0.45]]:  # Tücher
		_handtuch(_p(q[0], 1159 if q[1] > 0.6 else 1176, q[1]), [Color("f3ead8"), Color("d98a6a"), Color("7fb8b0")][wuerfel(3)])
	# Sauna: Wand hinter den Bänken mit Holz verkleidet, Eimer und Kelle, Dampf über den heißen Steinen
	var holz := Color("c98f56")
	_bohlen(_p(1478, 1151.5, 0.9), _p(1566, 1154.0, 2.5), 0, 0.2, holz)
	_balken_grob(_p(1477, 1155, 2.55), _p(1567, 1155, 2.55), 0.12, 0.13)
	_rauch(_p(1453, 1177, 1.1), 7)
	_dampf_im_raum(_p(1500, 1205, 1.0), Vector3(2.4, 0.1, 1.8), 7, 0.04, 1.2)
	for q: Array in [[1496, 0.9], [1532, 0.9], [1514, 0.45]]:
		_handtuch(_p(q[0], 1159 if q[1] > 0.6 else 1176, q[1]), [Color("f3ead8"), Color("d98a6a"), Color("7fb8b0")][wuerfel(3)])
	for q: Array in [[1474, 1210, 0.3], [1561, 1176, 0.26]]:  # Holzeimer mit Wasser
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, 3)), _p(q[0], q[1], 0.0 if q[1] > 1200 else 0.45))
		var g: float = q[2]
		f.dreh("matt", [Vector2(g * 0.5, 0.0), Vector2(g * 0.68, g * 1.2), Vector2(g * 0.58, g * 1.2), Vector2(g * 0.56, g * 1.0)], 10, [holz.darkened(0.2), holz, holz.lightened(0.1), holz.darkened(0.3)])
		f.dreh("nass", [Vector2(g * 0.57, g * 1.0), Vector2(0.0, g * 1.0)], 10, [NASS[1], NASS[1]])
		f.rohr("matt", [Vector3(-g * 0.6, g * 1.15, 0), Vector3(-g * 0.35, g * 1.75, 0), Vector3(g * 0.35, g * 1.75, 0), Vector3(g * 0.6, g * 1.15, 0)], [0.016, 0.016, 0.016, 0.016], 5, SEIL, SEIL)
		f.rohr("matt", [Vector3(0, g * 0.9, 0), Vector3(g * 0.9, g * 2.2, g * 0.3)], [0.018, 0.016], 5, holz, holz)
	f.lage = Transform3D.IDENTITY


static func _schwitzraum(x: float, z: float) -> bool:
	var a := _p(1287, 1147)
	var b := _p(1590, 1268)
	return x > a.x and x < b.x and z > a.z and z < b.z


## Geschwungene Dampfschwaden, verteilt in einem ganzen Raum
func _dampf_im_raum(o: Vector3, weit: Vector3, schwaden: int, gross := 0.1, hoch := 1.5) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in schwaden:
		var ort := Color(f.z(0, 1), f.z(0, 1), f.z(0, 1), float(k) / schwaden)
		for u in 24:
			for q: Vector2 in [Vector2(0, -1), Vector2(1, -1), Vector2(1, 1), Vector2(0, -1), Vector2(1, 1), Vector2(0, 1)]:
				st.set_color(ort)
				st.set_uv(Vector2((u + q.x) / 24.0, q.y))
				st.add_vertex(Vector3(u + q.x, q.y + u * 0.3, q.y * 0.5 + k) * 0.01)  # den Platz bestimmt der Shader
	var m := MeshInstance3D.new()
	m.name = "dampf"
	m.mesh = st.commit()
	m.position = o
	var stoff := ShaderMaterial.new()
	stoff.shader = load("res://grafik/orte/thermen_dampf.gdshader")
	stoff.set_shader_parameter("weit", weit)
	stoff.set_shader_parameter("gross", gross)
	stoff.set_shader_parameter("hoch", hoch)
	m.material_override = stoff
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 200.0  # immer mitzeichnen, dann ist der Shader vor dem ersten Blick fertig
	add_child(m)


## Auch der Rauch zieht hier in Bändern
func _rauch(o: Vector3, ballen := 7) -> void:
	_dampf_im_raum(o, Vector3(0.1, 0.0, 0.1), ballen, 0.045, 1.3)


## Böden: im Dampfbad Marmorplatten mit Mosaikfeldern, in der Sauna Dielen
func _schwitzboeden() -> void:
	f.lage = Transform3D.IDENTITY
	var a := _p(1290, 1150)
	var nx := 12
	var nz := 9
	var s := Vector2(_p(1434, 0).x - a.x, _p(0, 1265).z - a.z) / Vector2(nx, nz)
	for i in nx:
		for k in nz:
			var o := a + Vector3(i * s.x, 0, k * s.y)
			var m := o + Vector3(s.x, 0, s.y) * 0.5
			if k > 5 and m.x < _p(1418, 0).x:  # hier liegt das Becken
				continue
			var c: Color = [MARMOR[1], Color("8fb5ae")][(i + k) % 2].darkened(f.z(0, 0.1))
			f.quader("matt", Vector3(o.x + 0.008, -0.05, o.z + 0.008), Vector3(o.x + s.x - 0.008, 0.016 + 0.003 * ((i * 3 + k) % 3), o.z + s.y - 0.008), c, c.lightened(0.08), 0.008, 0.012)
	var x := _p(1439, 0).x
	while x < _p(1586, 0).x - 0.02:
		var e := minf(x + f.z(0.2, 0.3), _p(1586, 0).x)
		var z0 := _p(0, 1151).z
		var z1 := _p(0, 1264).z
		var stoss := lerpf(z0, z1, f.z(0.25, 0.75))
		for q: Array in [[z0, stoss], [stoss, z1]]:
			var c := Color("c08a58").lerp(GRAUHOLZ, f.z(0.1, 0.45)).darkened(f.z(0, 0.14))
			f.quader("matt", Vector3(x + 0.006, -0.05, q[0] + 0.006), Vector3(e - 0.006, 0.018 + f.z(0, 0.01), q[1] - 0.006), c, c.lightened(0.08), 0.004, 0.012)
		x = e


## Zusammengelegtes Tuch auf einer Bank
func _handtuch(o: Vector3, c: Color) -> void:
	for k in 2:
		f.stein("matt", o + Vector3(-0.2 + 0.015 * k, k * 0.055, -0.14), o + Vector3(0.2 - 0.01 * k, 0.06 + k * 0.055, 0.14), c.darkened(0.04 * k), c.lightened(0.08), 0.03, 5, 0.025)


## Untergeschoss der Zwinger: Steinblock mit vergitterten Rundtoren, oben eine Terrasse aus Platten
func _zwinger(a: Vector3, b: Vector3) -> void:
	var hin := f.lage
	_ton = GRAU
	_glatt("matt", a + Vector3(0.3, 0, 0.3), b - Vector3(0.3, 0.12, 0.3), Color("6a3d34"), Color("6a3d34"))
	var nord := b.z < _p(0, 802).z
	for s in 4:
		if (s == 0 and nord) or (s == 2 and not nord):
			continue
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * q[0]
		var tore := []
		if s == 2 or s == 0:
			tore = [-l * 0.5, l * 0.5]
		elif not nord:
			tore = [-l * 0.45, l * 0.45] if s == 3 else []
		var loecher := tore.map(func(x: float) -> Array: return [x, 1.35, -0.2, 2.0, 0.67, "tor"])
		_steinwand(-l, l, -0.1, b.y - 0.02, 0.32, loecher)
		f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.14))
		for t: Array in loecher:
			_ohne_ruecken(_steinbogen.bind(t, 0.0, 0.24, 0.28))
			for k in 7:
				var x: float = t[0] + f.z(-0.45, 0.45)
				f.rohr("matt", [Vector3(x - 0.2, 0.05 + 0.03 * k, -0.22), Vector3(x + 0.2, 0.08 + 0.03 * k, -0.1)], [0.06, 0.05], 6, TEER, HOLZ)
			_flamme(Vector3(t[0], 0.1, -0.12), 0.42, 4)
	f.lage = hin
	var x := a.x - 0.05
	while x < b.x:  # Deckplatten
		var e := minf(x + f.z(0.8, 1.3), b.x + 0.05)
		if b.x - e < 0.4:
			e = b.x + 0.05
		var z := a.z - 0.05
		while z < b.z:
			var e2 := minf(z + f.z(0.8, 1.4), b.z + 0.05)
			if b.z - e2 < 0.4:
				e2 = b.z + 0.05
			f.quader("matt", Vector3(x + 0.006, b.y - 0.18, z + 0.006), Vector3(e - 0.006, b.y + f.z(-0.012, 0.012), e2 - 0.006), GRAU[0].lerp(WARM[1], f.z(0.1, 0.8)).darkened(f.z(0, 0.1)), GRAU[1], 0.012, 0.03)
			z = e2
		x = e


## Balkendecke voller Wein zwischen Zwinger und Waffenmeister
func _laube(a: Vector3, b: Vector3) -> void:
	for x: float in [a.x + 0.15, (a.x + b.x) * 0.5, b.x - 0.15]:
		_balken_grob(Vector3(x, a.y + 0.08, a.z - 0.15), Vector3(x, a.y + 0.08, b.z + 0.15), 0.2, 0.2)
	for k in 8:
		var z := lerpf(a.z + 0.1, b.z - 0.1, k / 7.0)
		_balken_grob(Vector3(a.x - 0.35, b.y - 0.02, z), Vector3(b.x + 0.35, b.y - 0.02, z + f.z(-0.05, 0.05)), 0.12, 0.12)
	for k in 34:
		var o := Vector3(f.z(a.x - 0.2, b.x + 0.2), b.y + 0.1, f.z(a.z + 0.1, b.z - 0.1))
		f.krone("blatt", o, Vector3(0.5, 0.18, 0.5), 22, 0.3, EFEU[0], EFEU[1], 0.55, true)
	for k in 12:
		var o := Vector3([a.x - 0.25, b.x + 0.25][k % 2], b.y - 0.15, f.z(a.z + 0.2, b.z - 0.2))
		f.krone("blatt", o, Vector3(0.16, f.z(0.16, 0.26), 0.22), 16, 0.2, EFEU[0], EFEU[1], 1.0, true)
	for k in 14:  # Trauben
		var o := Vector3(f.z(a.x + 0.2, b.x - 0.2), a.y + 0.02, f.z(a.z + 0.3, b.z - 0.3))
		for j in 7:
			_knolle(o + Vector3(0.05 * sin(j * 2.2), -0.045 * j * 0.6, 0.05 * cos(j * 2.2)), 0.045, Color("6a4a7e").lightened(f.z(0, 0.15)))


# --- Sparen: Was nie jemand sieht, kommt nicht ins Netz ---

## Baut in eine leere Form und übernimmt nur Dreiecke, die bleibt(Mitte, Normale) behält. Beides in der aktuellen Lage gemessen.
func _gestutzt(bauen: Callable, bleibt: Callable) -> void:
	var ziel := f
	f = Thermenform.new()
	f.set("weg", ziel.get("weg"))
	f.set("relief", ziel.get("relief"))
	f.lage = ziel.lage
	f.wuerfel = ziel.wuerfel
	bauen.call()
	var teil := f
	f = ziel
	var hin := f.lage.affine_inverse()
	for id: String in teil._p:
		var p: PackedVector3Array = teil._p[id]
		var c: PackedColorArray = teil._c[id]
		var n: PackedVector3Array = teil._n[id]
		if not f._p.has(id):
			f._p[id] = PackedVector3Array()
			f._n[id] = PackedVector3Array()
			f._c[id] = PackedColorArray()
		var ab := -1  # zusammenhängende Stücke auf einmal übernehmen
		for i in range(0, p.size() + 1, 3):
			var ja := false
			if i < p.size():
				var q := (p[i + 2] - p[i]).cross(p[i + 1] - p[i])
				ja = q.length_squared() > 1e-14 and bleibt.call(hin * ((p[i] + p[i + 1] + p[i + 2]) / 3.0), (hin.basis * q).normalized())
			if ja and ab < 0:
				ab = i
			elif not ja and ab >= 0:
				f._p[id].append_array(p.slice(ab, i))
				f._n[id].append_array(n.slice(ab, i))
				f._c[id].append_array(c.slice(ab, i))
				ab = -1


func _steinlage(x0: float, x1: float, y0: float, y1: float, dick: float, loecher: Array, oben := Callable()) -> void:
	if loecher.is_empty() and not oben.is_valid():
		_gestutzt(_als_relief.bind(func() -> void: super._steinwand(x0, x1, y0, y1, dick, loecher, oben)), func(o: Vector3, n: Vector3) -> bool: return n.z > 0.05 or (n.y > 0.9 and o.y > y1 - 0.1))
		f.platt("matt", PackedVector3Array([Vector3(x0, y0, -0.05), Vector3(x1, y0, -0.05), Vector3(x1, y1, -0.05), Vector3(x0, y1, -0.05)]), Vector3.BACK, _ton[0].darkened(0.15))
	else:
		_gestutzt(_als_relief.bind(func() -> void: super._steinwand(x0, x1, y0, y1, dick, loecher, oben)), func(o: Vector3, n: Vector3) -> bool:
			if n.z > 0.05:
				return true
			if n.z < -0.05:
				return false
			if oben.is_valid() and o.y > oben.call(o.x) - 0.8:
				return true
			return loecher.any(func(q: Array) -> bool: return absf(o.x - q[0]) < q[1] * 0.5 + 0.12 and o.y > q[2] - 0.12 and o.y < q[3] + 0.12))


## Römisches Mauerwerk: je zwei Lagen Stein, dazwischen ein Band aus flachen roten Ziegeln
func _steinwand(x0: float, x1: float, y0: float, y1: float, dick: float, loecher: Array, oben := Callable()) -> void:
	var y := y0
	var ton := _ton
	while y < y1 - 0.02:
		var e := minf(y + 0.86, y1)
		if y1 - e < 0.35:
			e = y1
		_steinlage(x0, x1, y, e, dick, loecher, oben)
		if e < y1:
			_ton = ZIEGELBAND
			_steinlage(x0, x1, e, e + 0.15, dick - 0.01, loecher, oben)
			_ton = ton
			e += 0.15
		y = e
	if not loecher.is_empty() or oben.is_valid():
		_fugengrund(x0, x1, y0, y1, loecher, oben)


## Dünne Rückwand hinter Mauern mit Öffnungen, damit man durch die Fugen nicht hindurchsieht
func _fugengrund(x0: float, x1: float, y0: float, y1: float, loecher: Array, oben: Callable) -> void:
	var kanten := [x0, x1]
	for q: Array in loecher:
		for k in 9:
			kanten.append(clampf(q[0] + q[1] * (k / 8.0 - 0.5), x0, x1))
		kanten.append_array([clampf(q[0] - q[1] * 0.5 - 0.6, x0, x1), clampf(q[0] + q[1] * 0.5 + 0.6, x0, x1)])
	if oben.is_valid():
		for k in range(1, 24):
			kanten.append(lerpf(x0, x1, k / 24.0))
	kanten.sort()
	var c := _ton[0].darkened(0.15)
	for i in kanten.size() - 1:
		var a: float = kanten[i]
		var b: float = kanten[i + 1]
		if b - a < 0.004:
			continue
		var ya := y1
		var yb := ya
		if oben.is_valid():
			ya = minf(ya, oben.call(a) - 0.3)
			yb = minf(yb, oben.call(b) - 0.3)
		var ua := y0
		var ub := y0
		for q: Array in loecher:
			if absf((a + b) * 0.5 - q[0]) < q[1] * 0.5:
				ua = _bogen(q, a - q[0]) + 0.03
				ub = _bogen(q, b - q[0]) + 0.03
				if q[2] > y0 + 0.05:
					f.platt("matt", PackedVector3Array([Vector3(a, y0, -0.05), Vector3(b, y0, -0.05), Vector3(b, q[2], -0.05), Vector3(a, q[2], -0.05)]), Vector3.BACK, c)
		if ya > ua and yb > ub:
			f.platt("matt", PackedVector3Array([Vector3(a, ua, -0.05), Vector3(b, ub, -0.05), Vector3(b, yb, -0.05), Vector3(a, ya, -0.05)]), Vector3.BACK, c)
			if loecher.any(func(q: Array) -> bool: return absf((a + b) * 0.5 - q[0]) < q[1] * 0.5 + 0.6):  # rund um Öffnungen sieht man die Mauer auch von innen
				var weg: Vector3 = f.get("weg")
				f.set("weg", Vector3.ZERO)
				f.platt("matt", PackedVector3Array([Vector3(a, ua, -0.06), Vector3(b, ub, -0.06), Vector3(b, yb, -0.06), Vector3(a, ya, -0.06)]), Vector3.FORWARD, c)
				f.set("weg", weg)


func _mauerwerk(a: Vector3, b: Vector3, lang: int, lage_h := 0.46, deckel := 0.17, breit := 0.8, ueber := 0.04) -> void:
	_gestutzt(func() -> void: super._mauerwerk(a, b, lang, lage_h, deckel, breit, ueber), func(o: Vector3, n: Vector3) -> bool:
		return (n.y > -0.9 or o.y > b.y - deckel - 0.03) and (absf(n[lang]) < 0.9 or o[lang] < a[lang] + 0.15 or o[lang] > b[lang] - 0.15))
	if f.lage.origin.y + a.y > 0.3:  # Sturz über einer Öffnung: Von unten sähe man sonst in die hohle Mauer
		var u := a.y + 0.012
		f.platt("matt", PackedVector3Array([Vector3(a.x, u, a.z), Vector3(b.x, u, a.z), Vector3(b.x, u, b.z), Vector3(a.x, u, b.z)]), Vector3.DOWN, _ton[0].darkened(0.15))


## Dachfläche: Traufe bei z = tief auf Höhe y von u0 bis u1, First bei z = 0 von o0 bis o1.
## Flache Ziegel, über jeder Fuge ein gewölbter. Alte, neue und bemooste gemischt.
func _ziegelfeld(u0: float, u1: float, o0: float, o1: float, tief: float, y: float, hoch: float) -> void:
	var auf := Vector3(0, hoch, -tief).normalized()
	var n := Vector3(0, tief, hoch).normalized()
	var weit := Vector2(hoch, tief).length()
	var fuss := Vector3(0, y, tief)
	var viereck := func(ab: float) -> PackedVector3Array: return PackedVector3Array([Vector3(u0, y, tief) + n * ab - auf * 0.1, Vector3(u1, y, tief) + n * ab - auf * 0.1, Vector3(o1, y + hoch, 0) + n * ab, Vector3(o0, y + hoch, 0) + n * ab])
	f.platt("matt", viereck.call(0.0), n, LEHM_TIEF)
	f.platt("matt", viereck.call(-0.05), -n, HOLZ.darkened(0.25))
	var reihen := maxi(2, roundi(weit / 0.62))
	var spalten := maxi(2, roundi((u1 - u0) / 0.56))
	for k in reihen:
		var s0 := weit * k / reihen - (0.12 if k == 0 else 0.07)
		var s1 := minf(weit * (k + 1.1) / reihen, weit)
		var v := (k + 0.5) / reihen
		var l := lerpf(u0, o0, v)
		var r := lerpf(u1, o1, v)
		for i in spalten + 1:
			var x0 := lerpf(u0, u1, float(i) / spalten)
			var x1 := minf(lerpf(u0, u1, (i + 1.0) / spalten), r)
			if x0 > r + 0.01 or x1 < l:
				continue
			var w := f.wuerfel.randf()
			var c := LEHM.lerp(LEHM_TIEF, f.z(0, 0.4))
			if w > 0.86:
				c = Color("e9b083").lerp(LEHM, f.z(0.1, 0.5))
			elif w > 0.72:
				c = LEHM.lerp(Color("9a9a55"), f.z(0.3, 0.6))
			elif w > 0.5:
				c = LEHM.lightened(f.z(0.04, 0.16))
			var schub := f.z(-0.035, 0.03)
			if i < spalten and x1 - maxf(x0, l) > 0.04:
				var a := maxf(x0, l) + 0.004
				var b := x1 - 0.004
				var h := f.z(0.06, 0.08)
				var q := [fuss + Vector3(a, 0, 0) + auf * (s0 + schub) + n * h, fuss + Vector3(b, 0, 0) + auf * (s0 + schub) + n * h, fuss + Vector3(b, 0, 0) + auf * s1 + n * 0.02, fuss + Vector3(a, 0, 0) + auf * s1 + n * 0.02]
				f.platt("matt", PackedVector3Array(q), (n - auf * 0.05).normalized(), c)
				var kante := [q[0] - n * h + auf * 0.01, q[1] - n * h + auf * 0.01]
				f.platt("matt", PackedVector3Array([kante[0], kante[1], q[1], q[0]]), (n * 0.35 - auf).normalized(), c.lightened(0.12))
			if x0 < l - 0.02:
				continue
			# der gewölbte darüber, unten weiter als oben
			var m := fuss + Vector3(clampf(x0, u0 + 0.09, u1 - 0.09), 0, 0)
			var e := c.lerp(LEHM, 0.4).lightened(0.05)
			var alt_n := Vector3.ZERO
			for j in 5:
				var g := PI * j / 4.0
				var d := Vector3(-cos(g), 0, 0) + n * sin(g)
				if j:
					var p0 := m + auf * (s0 + schub - 0.02) + n * 0.045
					var p1 := m + auf * s1 + n * 0.02
					var a := p0 + alt_n * 0.105
					var b := p0 + d * 0.105
					var cc := p1 + d * 0.075
					var dd := p1 + alt_n * 0.075
					f.tri("matt", a, b, cc, alt_n, d, d, e, e, e)
					f.tri("matt", a, cc, dd, alt_n, d, alt_n, e, e, e)
					f.tri("matt", p0, b, a, -auf, -auf, -auf, e.darkened(0.35), e.darkened(0.2), e.darkened(0.2))
				alt_n = d
	for k in maxi(3, roundi((u1 - u0) / 0.95)):  # Sparren unter der Traufe
		var x := lerpf(u0 + 0.2, u1 - 0.2, k / (maxi(3, roundi((u1 - u0) / 0.95)) - 1.0))
		var o := Vector3(x, y, tief) - n * 0.13
		f.balken("matt", o + auf * 0.9, o + auf * 0.05, 0.12, 0.14, HOLZ, n)


func _schraegdach(x0: float, x1: float, tief: float, y: float, hoch: float) -> void:
	_ziegelfeld(x0, x1, x0, x1, tief, y, hoch)
	var auf := Vector3(0, hoch, -tief).normalized()
	var n := Vector3(0, tief, hoch).normalized()
	var weit := Vector2(hoch, tief).length()
	for x: float in [x0, x1]:
		f.balken("matt", Vector3(x, y, tief) + n * 0.06 - auf * 0.08, Vector3(x, y, tief) + n * 0.06 + auf * weit, 0.2, 0.17, LEHM.darkened(0.1), n, 0.04)


func _pultdach(x0: float, x1: float, z0: float, z1: float, y: float, hoch: float, _reihen: int) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(0, 0, z0))
	_schraegdach(x0, x1, z1 - z0, y, hoch)
	f.lage = alt


func _walmdach(m: Vector3, b: float, t: float, hoch: float) -> void:
	var hin := Transform3D(Basis(Vector3.UP, 0.0 if b >= t else PI * 0.5), m)
	var lang := maxf(b, t) * 0.5
	var kurz := minf(b, t) * 0.5
	var first := lang - kurz
	for s in 4:
		f.lage = hin * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3.ZERO)
		if s % 2 == 0:
			_ziegelfeld(-lang, lang, -first, first, kurz, 0.0, hoch)
		else:
			f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, 0, first))
			_ziegelfeld(-kurz, kurz, 0, 0, kurz, 0.0, hoch)
	f.lage = hin
	for e: Array in [[-1, -1], [-1, 1], [1, -1], [1, 1]]:
		f.balken("matt", Vector3(e[0] * (lang + 0.03), 0.05, e[1] * (kurz + 0.03)), Vector3(e[0] * first, hoch + 0.08, 0), 0.24, 0.17, LEHM.darkened(0.06), Vector3.UP, 0.05)
	if first > 0.1:
		f.balken("matt", Vector3(-first - 0.1, hoch + 0.08, 0), Vector3(first + 0.1, hoch + 0.08, 0), 0.28, 0.18, LEHM.darkened(0.03), Vector3.UP, 0.05)
	f.lage = Transform3D.IDENTITY


# --- Bauteile der Thermen ---

## Halbrundes Fenster mit zwei Pfosten und einem Kranz aus Ziegeln, blind
func _thermenfenster(x: float, y: float, r: float) -> void:
	_ohne_ruecken(_thermenfenster_ganz.bind(x, y, r))


func _thermenfenster_ganz(x: float, y: float, r: float) -> void:
	var z := 0.104
	var n := 12
	for i in n:
		var a := PI * i / n
		var b := PI * (i + 1) / n
		f.tri("matt", Vector3(x, y, z), Vector3(x + cos(a) * r, y + sin(a) * r, z), Vector3(x + cos(b) * r, y + sin(b) * r, z), Vector3.BACK, Vector3.BACK, Vector3.BACK, Color("23425a"), Color("2c4f66"), Color("2c4f66"))
	for i in 11:
		var a := PI * i / 11.0
		var b := PI * (i + 1) / 11.0
		var c := ZIEGELBAND[0].lerp(ZIEGELBAND[1], f.z(0, 1))
		if i == 5:
			c = MARMOR[1]
		_keil([Vector2(x + cos(a) * r, y + sin(a) * r), Vector2(x + cos(b) * r, y + sin(b) * r), Vector2(x + cos(b) * (r + 0.24), y + sin(b) * (r + 0.24)), Vector2(x + cos(a) * (r + 0.24), y + sin(a) * (r + 0.24))], 0.04, 0.17, c, c.lightened(0.18))
	for s: float in [-0.34, 0.34]:
		_block(Vector3(x + s * r - 0.05, y, 0.05), Vector3(x + s * r + 0.05, y + r * 0.95, 0.15), MARMOR[0], MARMOR[2], 0.015)
	_block(Vector3(x - r, y + r * 0.42, 0.07), Vector3(x + r, y + r * 0.48, 0.13), Color("4a7d80"), Color("6aa39c"), 0.01)
	_block(Vector3(x - r - 0.3, y - 0.14, 0.02), Vector3(x + r + 0.3, y, 0.24 + 0.004 * _fensterzahl), MARMOR[0], MARMOR[2], 0.02)
	_fensterzahl = (_fensterzahl + 1) % 3  # Bänke nebeneinander überlappen sich


## Prisma aus vier Punkten in der xy-Ebene von z0 bis z1
func _keil(p: Array, z0: float, z1: float, c: Color, hell: Color, fase := 0.02) -> void:
	var v := p.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, z1))
	var h := p.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, z0))
	var fl := [PackedVector3Array(v), PackedVector3Array(h)]
	for i in 4:
		fl.append(PackedVector3Array([v[i], v[(i + 1) % 4], h[(i + 1) % 4], h[i]]))
	f.koerper("matt", fl, fase, c, hell, 0.03)


## Gesims aus Marmorblöcken entlang x
func _gesims(x0: float, x1: float, y: float, h: float, vor: float, tief := 0.3) -> void:
	var x := x0
	while x < x1 - 0.01:
		var e := minf(x + f.z(0.9, 1.6), x1)
		if x1 - e < 0.5:
			e = x1
		f.quader("matt", Vector3(x + 0.005, y, -tief), Vector3(e - 0.005, y + h * 0.5, vor * 0.55), MARMOR[0], MARMOR[1], 0.008, 0.025)
		f.quader("matt", Vector3(x + 0.005, y + h * 0.5 + 0.004, -tief), Vector3(e - 0.005, y + h, vor), MARMOR[0].lerp(MARMOR[1], f.z(0.3, 1)), MARMOR[2], 0.012, 0.035)
		x = e


func _abdeckung(x0: float, x1: float, y: float, tief: float) -> void:
	var x := x0
	while x < x1 - 0.01:
		var e := minf(x + f.z(0.9, 1.5), x1)
		if x1 - e < 0.5:
			e = x1
		f.quader("matt", Vector3(x + 0.006, y, -0.1), Vector3(e - 0.006, y + 0.2 + f.z(-0.02, 0.03), tief), GRAU[1].lerp(MARMOR[1], f.z(0, 0.8)), MARMOR[2], 0.015, 0.04)
		x = e


## Begehbare Terrasse: Gesims rundherum, Platten, ein paar Büsche und Ranken über die Kante
func _flachdach(a: Vector3, b: Vector3) -> void:
	for s in 4:
		var q := _seite(Vector3(a.x, 0, a.z), b, s)
		f.lage = q[0]
		_gesims(-q[1] - 0.14 + 0.002 * s, q[1] + 0.14 - 0.002 * s, b.y - 0.22 + 0.004 * s, 0.4, 0.16)
		if q[1] > 1.5:
			var x := f.z(-q[1] * 0.6, q[1] * 0.6)
			_ranke([Vector3(x - 0.9, b.y + 0.12, 0.12), Vector3(x, b.y + 0.05, 0.17), Vector3(x + 0.9, b.y + 0.12, 0.12)], 0.3, [EFEU, WEISS, EFEU, FLIEDER][(_nr + s) % 4], 8.0, false)
			_ranke([Vector3(x, b.y - 0.1, 0.12), Vector3(x + 0.12, b.y - 1.1, 0.03)], 0.26, [EFEU, WEISS, EFEU, FLIEDER][(_nr + s) % 4], 8.0, false)
	f.lage = Transform3D.IDENTITY
	_nr += 1
	var x := a.x + 0.25
	while x < b.x - 0.25:
		var e := minf(x + f.z(1.1, 1.7), b.x - 0.25)
		var z := a.z + 0.25
		while z < b.z - 0.25:
			var e2 := minf(z + f.z(1.1, 1.7), b.z - 0.25)
			var c := GRAU[1].lerp([WARM[1], ZIEGELBAND[2], MOOS[1]][wuerfel(3)], f.z(0.1, 0.6))
			f.platt("matt", PackedVector3Array([Vector3(x + 0.01, b.y + 0.1, z + 0.01), Vector3(e - 0.01, b.y + 0.1, z + 0.01), Vector3(e - 0.01, b.y + 0.1, e2 - 0.01), Vector3(x + 0.01, b.y + 0.1, e2 - 0.01)]), Vector3.UP, c)
			z = e2
		x = e
	f.platt("matt", PackedVector3Array([Vector3(a.x, b.y + 0.085, a.z), Vector3(b.x, b.y + 0.085, a.z), Vector3(b.x, b.y + 0.085, b.z), Vector3(a.x, b.y + 0.085, b.z)]), Vector3.UP, MOOS[0])


## Schuppen aus Ziegeln auf einer gewölbten Fläche. punkt(u, v) liefert Ort, u quer, v nach oben
func _schuppen(punkt: Callable, mitte: Callable, nu: int, nv: int, fehlt := Callable()) -> void:
	for k in nv:
		for i in nu:
			if fehlt.is_valid() and fehlt.call((i + 0.5) / nu, (k + 0.5) / nv):
				continue
			var schub := f.z(0, 0.012)
			var q := [punkt.call(float(i) / nu, float(k) / nv - schub), punkt.call((i + 1.0) / nu, float(k) / nv - schub), punkt.call((i + 1.0) / nu, (k + 1.0) / nv), punkt.call(float(i) / nu, (k + 1.0) / nv)]
			var m: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
			var n: Vector3 = (m - mitte.call(m)).normalized()
			var w := f.wuerfel.randf()
			var c := Color("d98d68").lerp(LEHM, f.z(0, 0.55))
			if w > 0.8:
				c = Color("e9c3a0")
			elif w > 0.62:
				c = c.lerp(MOOS[0].lerp(MOOS[1], 0.5), f.z(0.3, 0.6))
			var h := n * f.z(0.05, 0.085)
			f.platt("matt", PackedVector3Array([q[0] + h, q[1] + h, q[2], q[3]]), n, c)
			var ab: Vector3 = (q[0] - q[3]).normalized()
			f.platt("matt", PackedVector3Array([q[0], q[1], q[1] + h, q[0] + h]), ab, c.lightened(0.14))


## Flache Kuppel mit Stufenring unten und offenem Auge oben. kaputt: ein Stück ist eingebrochen und zeigt die Rippen
func _kuppel(o: Vector3, r: float, h: float, kaputt: bool) -> void:
	f.lage = Transform3D(Basis.IDENTITY, o)
	var n := 28
	var auge := 0.2
	var punkt := func(u: float, v: float) -> Vector3:
		var w := TAU * u
		var g := lerpf(0.0, acos(auge), v)
		return Vector3(cos(w) * cos(g) * r, sin(g) * h, sin(w) * cos(g) * r)
	var loch := func(u: float, v: float) -> bool: return kaputt and Vector2((u - 0.36) * 9.0, (v - 0.62) * 3.2).length() + 0.25 * sin(u * 90.0 + v * 20.0) < 0.8
	_schuppen(punkt, func(m: Vector3) -> Vector3: return Vector3(0, m.y * 0.15 - 0.4, 0), n, 8, loch)
	# innen, durch das Loch zu sehen
	for k in 8:
		for i in n:
			if loch.call((i + 0.5) / n, (k + 0.5) / 8.0) or not kaputt:
				continue
			var q := [punkt.call(float(i) / n, k / 8.0), punkt.call((i + 1.0) / n, k / 8.0), punkt.call((i + 1.0) / n, (k + 1) / 8.0), punkt.call(float(i) / n, (k + 1) / 8.0)].map(func(v: Vector3) -> Vector3: return v * 0.95)
			f.platt("matt", PackedVector3Array(q), -(q[0] + q[2]).normalized(), Color("c98f78").darkened(0.12 * (i % 2)))
	for s in 3:  # Stufenringe wie am Pantheon
		var rr := r + 0.36 - s * 0.15
		for i in n:
			f.lage = Transform3D(Basis(Vector3.UP, TAU * (i + 0.5 * (s % 2)) / n), o)
			var b := rr * tan(PI / n)
			f.quader("matt", Vector3(rr - 0.3, s * 0.2 - 0.02, -b + 0.006), Vector3(rr, s * 0.2 + 0.18, b - 0.006), GRAU[1].lerp(MARMOR[1], f.z(0, 0.8)), MARMOR[2], 0.01, 0.03)
	for i in 14:
		f.lage = Transform3D(Basis(Vector3.UP, TAU * i / 14.0), o)
		var rr := r * auge + 0.24
		f.quader("matt", Vector3(rr - 0.3, h * 0.96, -rr * 0.215), Vector3(rr, h * 0.96 + 0.24, rr * 0.215), MARMOR[0], MARMOR[2], 0.01, 0.03)
	f.lage = Transform3D(Basis.IDENTITY, o)
	if kaputt:
		for i in 5:  # Ziegelrippen im Loch
			var u := 0.27 + i * 0.045
			f.rohr("matt", range(9).map(func(k: int) -> Vector3: return punkt.call(u, k / 8.0) * 0.97), range(9).map(func(_k: int) -> float: return 0.11), 5, ZIEGELBAND[0], ZIEGELBAND[1])
	for k in 9:
		var p: Vector3 = punkt.call(f.z(0, 1), f.z(0.1, 0.75))
		f.krone("blatt", p, Vector3(0.45, 0.22, 0.45), 16, 0.26, EFEU[0], EFEU[1], 0.6, true)
	f.lage = Transform3D.IDENTITY


## Tonnengewölbe als Dach, Gurte aus Stein, an den Enden halbrunde Wände mit Fenster
func _tonne(a: Vector3, b: Vector3, entlang_x: bool, hoch: float, putz: Color) -> void:
	var m := (a + b) * 0.5
	var g := (b - a) * 0.5
	var hin := Transform3D(Basis(Vector3.UP, 0.0 if entlang_x else PI * 0.5), Vector3(m.x, b.y, m.z))
	var l := g.x if entlang_x else g.z
	var t := (g.z if entlang_x else g.x) + 0.06
	f.lage = hin
	var bogen := func(w: float, r := 0.0) -> Vector2: return Vector2(-cos(w) * (t + r), sin(w) * (hoch + r))
	for halb in 2:
		var punkt := func(u: float, v: float) -> Vector3:
			var q: Vector2 = bogen.call(maxf(v, -0.02) * PI * 0.5)
			return Vector3(lerpf(-l, l, u), q.y, q.x * (1.0 if halb else -1.0))
		_schuppen(punkt, func(p: Vector3) -> Vector3: return Vector3(p.x, -0.3, 0), maxi(3, roundi(l * 2.0 / 0.62)), 7)
	var gurte := maxi(2, roundi(l * 2.0 / 3.6)) + 1
	for k in gurte:
		var x := lerpf(-l + 0.18, l - 0.18, k / (gurte - 1.0))
		for i in 11:
			var w0 := PI * i / 11.0
			var w1 := PI * (i + 1) / 11.0
			f.lage = hin * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0, 0))
			var c := GRAU[1].lerp(MARMOR[1], f.z(0, 1))
			_keil([bogen.call(w0, -0.06), bogen.call(w1, -0.06), bogen.call(w1, 0.15), bogen.call(w0, 0.15)], -0.24, 0.24, c, MARMOR[2], 0.03)
	for s: float in [PI * 0.5, -PI * 0.5]:
		f.lage = hin * Transform3D(Basis(Vector3.UP, s), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, l - 0.12))
		for i in 14:
			var p: Vector2 = bogen.call(PI * i / 14.0, -0.03)
			var q: Vector2 = bogen.call(PI * (i + 1) / 14.0, -0.03)
			f.tri("putz", Vector3(0, -0.02, 0), Vector3(p.x, p.y, 0), Vector3(q.x, q.y, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK, putz.darkened(0.05), putz, putz)
		f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.09))
		if hoch > 1.5:
			_thermenfenster(0, 0.25, hoch * 0.52)
	for s: float in [0.0, PI]:
		f.lage = hin * Transform3D(Basis(Vector3.UP, s), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, t - 0.06))
		_gesims(-l - 0.1, l + 0.1, -0.24, 0.34, 0.2)
	f.lage = hin
	for k in roundi(l * 1.2):
		var w := f.z(0.25, PI - 0.25)
		var p: Vector2 = bogen.call(w)
		f.krone("blatt", Vector3(f.z(-l, l), p.y, p.x), Vector3(0.5, 0.2, 0.5), 16, 0.26, EFEU[0], EFEU[1], 0.6, true)
	f.lage = Transform3D.IDENTITY


const HALLE_X := 932.0
const HALLE_R := 5.1
const HALLE_Y := 5.7
const HALLE_H := 4.4


static func _hallenbogen(w: float, r := 0.0) -> Vector2:
	return Vector2(-cos(w) * (HALLE_R + r), HALLE_Y + sin(w) * (HALLE_H + r))


## Das eingestürzte Gewölbe über der Mitte: vier große Bögen aus Ziegeln, dazwischen Reste der Kassettendecke
func _gewoelbe() -> void:
	var o := _p(HALLE_X, 1002.5)
	for q: Array in [[858, 180.0], [928, 180.0], [1046, 180.0], [1140, 180.0], [770, 52.0], [685, 34.0]]:
		f.lage = Transform3D(Basis.IDENTITY, Vector3(o.x, 0, _p(0, q[0]).z))
		var n := roundi(q[1] / 4.0)
		for i in n:
			var w0 := deg_to_rad(q[1] * i / n)
			var w1 := deg_to_rad(q[1] * (i + 1) / n)
			for ring in 2:
				var c := ZIEGELBAND[0].lerp(ZIEGELBAND[1], f.z(0, 1)) if ring == 0 or i % 5 else MARMOR[1]
				if i % 9 == 4 and ring == 0:
					c = MARMOR[0]
				if q[1] < 90.0 and i > n - 3 and f.wuerfel.randf() < 0.4 * (i - n + 3):
					continue
				_keil([_hallenbogen(w0, 0.3 * ring), _hallenbogen(w1, 0.3 * ring), _hallenbogen(w1, 0.3 * ring + 0.29), _hallenbogen(w0, 0.3 * ring + 0.29)], -0.44 + 0.05 * ring + f.z(0, 0.03), 0.44 - 0.05 * ring - f.z(0, 0.03), c, c.lightened(0.2), 0.025)
		# Kämpfer und Wandpfeiler
		for s: float in [-1.0, 1.0]:
			if s > 0.0 and q[1] < 90.0:
				continue
			_block(Vector3(s * HALLE_R - 0.5, HALLE_Y - 0.36, -0.58), Vector3(s * HALLE_R + 0.5, HALLE_Y - 0.14, 0.58), MARMOR[0], MARMOR[1], 0.03)
			_block(Vector3(s * HALLE_R - 0.62, HALLE_Y - 0.14, -0.66), Vector3(s * HALLE_R + 0.62, HALLE_Y + 0.04, 0.66), MARMOR[1], MARMOR[2], 0.04)
			if s < 0.0:
				var y := 0.0
				while y < HALLE_Y - 0.4:
					var h := minf(f.z(0.5, 0.72), HALLE_Y - 0.36 - y)
					if HALLE_Y - 0.36 - y - h < 0.25:
						h = HALLE_Y - 0.36 - y
					f.quader("matt", Vector3(-HALLE_R - 0.1, y, -0.46), Vector3(-HALLE_R + 0.3, y + h - 0.01, 0.46), MARMOR[0].lerp(GRAU[1], f.z(0, 1)), MARMOR[2], 0.015, 0.035)
					y += h
		for k in 4:
			var w := deg_to_rad(f.z(5.0, q[1] - 5.0))
			var p := _hallenbogen(w, 0.62)
			f.krone("blatt", Vector3(p.x, p.y, f.z(-0.3, 0.3)), Vector3(0.6, 0.24, 0.5), 22, 0.28, EFEU[0], EFEU[1], 0.6, true)
			var u := _hallenbogen(w)
			f.krone("blatt", Vector3(u.x, u.y - 0.45, f.z(-0.4, 0.4)), Vector3(0.14, f.z(0.4, 0.8), 0.14), 20, 0.2, EFEU[0], EFEU[1], 1.0, true)
	for q: Array in [[867.0, 919.0, 0.0, 72.0], [867.0, 919.0, 138.0, 180.0], [1055.0, 1131.0, 0.0, 58.0], [1055.0, 1131.0, 112.0, 180.0]]:
		_kassetten(o.x, _p(0, q[0]).z, _p(0, q[1]).z, q[2], q[3])
	f.lage = Transform3D.IDENTITY


## Stück der Decke zwischen zwei Bögen, unten mit vertieften Feldern, zum Bruch hin ausgefranst
func _kassetten(cx: float, z0: float, z1: float, w0: float, w1: float) -> void:
	f.lage = Transform3D(Basis.IDENTITY, Vector3(cx, 0, 0))
	var nz := maxi(2, roundi((z1 - z0) / 1.15))
	var nw := maxi(3, roundi((w1 - w0) / 11.5))
	var frei := w1 if w0 < 1.0 else w0
	var ort := func(w: float, z: float, r: float) -> Vector3:
		var p := _hallenbogen(deg_to_rad(w), r)
		return Vector3(p.x, p.y, z)
	for i in nw:
		for k in nz:
			var a := lerpf(w0, w1, float(i) / nw)
			var b := lerpf(w0, w1, float(i + 1) / nw)
			var rand := absf((a + b) * 0.5 - frei) < (w1 - w0) / nw
			if rand and (k + i) % 2 == 0:
				continue
			var c := lerpf(z0, z1, float(k) / nz)
			var d := lerpf(z0, z1, float(k + 1) / nz)
			var nn := _hallenbogen(deg_to_rad((a + b) * 0.5)) - Vector2(0, HALLE_Y - 1.0)
			var n := -Vector3(nn.x, nn.y, 0).normalized()
			var ton := MARMOR[1].lerp(WARM[1], f.z(0, 0.4))
			var aussen := [ort.call(a, c, 0.06), ort.call(b, c, 0.06), ort.call(b, d, 0.06), ort.call(a, d, 0.06)]
			var da := (b - a) * 0.17
			var dz := (d - c) * 0.17
			var innen := [ort.call(a + da, c + dz, 0.09), ort.call(b - da, c + dz, 0.09), ort.call(b - da, d - dz, 0.09), ort.call(a + da, d - dz, 0.09)]
			var grund := [ort.call(a + da * 1.5, c + dz * 1.5, 0.27), ort.call(b - da * 1.5, c + dz * 1.5, 0.27), ort.call(b - da * 1.5, d - dz * 1.5, 0.27), ort.call(a + da * 1.5, d - dz * 1.5, 0.27)]
			var feld: Vector3 = (innen[0] + innen[2]) * 0.5
			for j in 4:
				var jj := (j + 1) % 4
				f.platt("matt", PackedVector3Array([aussen[j], aussen[jj], innen[jj], innen[j]]), n, ton)
				f.platt("matt", PackedVector3Array([innen[j], innen[jj], grund[jj], grund[j]]), (feld - (innen[j] + innen[jj]) * 0.5).normalized(), ton.darkened(0.1))
			f.platt("matt", PackedVector3Array(grund), n, NASS[0].lerp(GRAU[1], 0.35))
			var oben := [ort.call(a, c, 0.42), ort.call(b, c, 0.42), ort.call(b, d, 0.42), ort.call(a, d, 0.42)]
			for j in 9:  # oben Ziegel
				var u0 := (j % 3) / 3.0
				var v0 := (j / 3) / 3.0
				var ecke := func(u: float, v: float, hoch: float) -> Vector3: return ort.call(lerpf(a, b, u), lerpf(c, d, v), 0.42 + hoch)
				f.platt("matt", PackedVector3Array([ecke.call(u0, v0, 0.07), ecke.call(u0 + 0.333, v0, 0.0), ecke.call(u0 + 0.333, v0 + 0.333, 0.0), ecke.call(u0, v0 + 0.333, 0.07)]), -n, Color("d98d68").lerp([LEHM, MOOS[0], Color("e9c3a0")][wuerfel(3)], f.z(0.1, 0.6)))
			for j in 4:
				var jj := (j + 1) % 4
				f.platt("matt", PackedVector3Array([aussen[j], aussen[jj], oben[jj], oben[j]]), (((aussen[j] + aussen[jj]) * 0.5) - (aussen[0] + aussen[2]) * 0.5).normalized(), ZIEGELBAND[0].lerp(ZIEGELBAND[1], f.z(0, 1)))


## Freistehende Säule, kurze sind abgebrochen
func _freisaeule(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var h := b.y
	f.lage = Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
	_block(Vector3(-0.4, -0.05, -0.4), Vector3(0.4, 0.16, 0.4), MARMOR[0], MARMOR[2], 0.03)
	var heil := h > 3.0
	var profil := [Vector2(0.36, 0.15), Vector2(0.38, 0.23), Vector2(0.3, 0.3), Vector2(0.31, 0.36), Vector2(0.3, 0.42)]
	var farben := [MARMOR[1], MARMOR[2], MARMOR[0], MARMOR[1], MARMOR[1]]
	var oben := h - 0.55 if heil else h
	for k in range(1, 5):
		profil.append(Vector2(lerpf(0.3, 0.25, k / 4.0 if heil else k * 0.08), lerpf(0.42, oben, k / 4.0)))
		farben.append(MARMOR[1].darkened(0.04 * (k % 2)))
	if heil:
		profil.append_array([Vector2(0.3, h - 0.5), Vector2(0.26, h - 0.44), Vector2(0.28, h - 0.36), Vector2(0.42, h - 0.14)])
		farben.append_array([MARMOR[2], MARMOR[0], MARMOR[1], MARMOR[2]])
	else:
		profil.append(Vector2(0.0, h + 0.08))
		farben.append(MARMOR[0])
	f.dreh("matt", profil, 14, farben)
	if heil:
		for k in 8:  # Blätter am Kapitell
			var w := TAU * k / 8.0
			var d := Vector3(cos(w), 0, sin(w))
			f.rohr("matt", [d * 0.26 + Vector3(0, h - 0.42, 0), d * 0.36 + Vector3(0, h - 0.24, 0), d * 0.44 + Vector3(0, h - 0.24, 0)], [0.05, 0.05, 0.02], 5, MARMOR[1], MARMOR[2])
		_block(Vector3(-0.42, h - 0.15, -0.42), Vector3(0.42, h, 0.42), MARMOR[1], MARMOR[2], 0.03)
	f.lage = Transform3D.IDENTITY


func _saeulengang() -> void:
	for q: Array in [[712, 806], [976, 1063]]:
		var a := _p(q[0], 1401, 4.2)
		var b := _p(q[1], 1423, 4.85)
		var x := a.x
		while x < b.x - 0.05:
			var e := minf(x + f.z(1.3, 2.2), b.x)
			if b.x - e < 0.7:
				e = b.x
			f.quader("matt", Vector3(x + 0.006, a.y, a.z + 0.08), Vector3(e - 0.006, a.y + 0.36, b.z - 0.08), MARMOR[0], MARMOR[2], 0.015, 0.03)
			f.quader("matt", Vector3(x + 0.006, a.y + 0.365, a.z - 0.06), Vector3(e - 0.006, b.y, b.z + 0.06), MARMOR[1], MARMOR[2], 0.02, 0.04)
			x = e
		f.lage = Transform3D(Basis.IDENTITY, Vector3(a.x, 0, a.z - 0.05))
		_ranke([Vector3(0.4, 4.8, 0.0), Vector3(1.6, 4.86, 0.0), Vector3(3.0, 4.75, 0.0)], 0.36, [ROT, FLIEDER][int(q[0] > 900)], 8.0, false)
		_ranke([Vector3(1.4, 4.7, 0.0), Vector3(1.5, 3.4, 0.0)], 0.3, [ROT, FLIEDER][int(q[0] > 900)], 9.0, false)
		f.lage = Transform3D.IDENTITY


## Gemauerte Blöcke auf den Höfen: abwechselnd Wasserkasten mit Nischen und gestapelter Marmor
func _zisterne(a: Vector3, b: Vector3, i: int) -> void:
	if i % 3 == 1:
		_marmorstapel(a, b, 3)
		return
	_ton = WARM if i % 2 else GRAU
	_glatt("matt", a + Vector3(0.36, 0, 0.36), b - Vector3(0.36, 0.3, 0.36), Color("2f7f84"), Color("3c979a"))
	for s in 4:
		var q := _seite(Vector3(a.x, a.y, a.z), b, s)
		var l: float = q[1]
		f.lage = q[0]
		var h := b.y - a.y
		var zahl := maxi(1, roundi(l * 2.0 / 1.9))
		var loecher := range(zahl).map(func(k: int) -> Array: return [lerpf(-l, l, (k + 0.5) / zahl), 1.0, 0.5, h - 0.55, 0.5, "tor"])
		_steinwand(-l, l, -0.05, h - 0.2, 0.32, loecher)
		_gesims(-l - 0.05 + 0.002 * s, l + 0.05 - 0.002 * s, h - 0.24 + 0.004 * s, 0.24, 0.07, 0.35)
		f.lage = q[0] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.14))
		for k in zahl:
			_ohne_ruecken(_steinbogen.bind(loecher[k], 0.5, 0.24, 0.24))
			f.lage = q[0]
			_block(Vector3(loecher[k][0] - 0.5, 0.4, -0.34), Vector3(loecher[k][0] + 0.5, 0.52, 0.06), MARMOR[0], MARMOR[2], 0.02)
			if (k + s) % 2 == 0:
				_krug(Vector3(loecher[k][0], 0.52, -0.18), 0.6, [LEHM, NASS[1].lerp(MARMOR[1], 0.4), MARMOR[1]][(k + s + i) % 3])
			else:  # Handtücher
				for j in 3:
					var c: Color = [MARMOR[2], Color("d98f78"), NASS[1].lerp(MARMOR[2], 0.4)][(j + k) % 3]
					f.stein("matt", Vector3(loecher[k][0] - 0.36, 0.53 + j * 0.15, -0.32), Vector3(loecher[k][0] + 0.36, 0.67 + j * 0.15, 0.0), c, c.lightened(0.1), 0.04, 4, 0.05)
			f.lage = q[0] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.14))
	f.lage = Transform3D.IDENTITY
	f.platt("nass", PackedVector3Array([Vector3(a.x + 0.3, b.y - 0.08, a.z + 0.3), Vector3(b.x - 0.3, b.y - 0.08, a.z + 0.3), Vector3(b.x - 0.3, b.y - 0.08, b.z - 0.3), Vector3(a.x + 0.3, b.y - 0.08, b.z - 0.3)]), Vector3.UP, NASS[1])


## Rohe Marmorblöcke in Lagen, mit Bruchkanten und Seilen
func _marmorstapel(a: Vector3, b: Vector3, lagen: int) -> void:
	var g := b - a
	var lang := 0 if g.x > g.z else 2
	for r in lagen:
		var y0 := lerpf(a.y, b.y, float(r) / lagen)
		var y1 := lerpf(a.y, b.y, float(r + 1) / lagen) - 0.03
		var n := maxi(1, roundi(g[lang] / 1.7) - r % 2)
		for k in n:
			var p := a
			var q := b
			p.y = y0
			q.y = y1
			p[lang] = lerpf(a[lang], b[lang], float(k) / n) + 0.015
			q[lang] = lerpf(a[lang], b[lang], float(k + 1) / n) - 0.015
			p[2 - lang] += f.z(0.0, 0.1)
			q[2 - lang] -= f.z(0.0, 0.1)
			var c: Color = [MARMOR[0], Color("e8c9b4"), Color("b9cfc2"), MARMOR[1]][wuerfel(4)]
			f.stein("matt", p, q, c.darkened(f.z(0, 0.06)), c.lerp(MARMOR[2], 0.6), 0.03, 4, 0.045)


## Gitter aus Marmor auf türkisem Grund, von beiden Seiten
## Grobe Bank: dicke, unbehauene Platten auf Feldsteinen
func _steinplatten(a: Vector3, b: Vector3) -> void:
	_glatt("matt", Vector3(a.x + 0.2, 0, a.z + 0.2), Vector3(b.x - 0.2, b.y - 0.16, b.z - 0.2), Color("8d8172"), Color("9a8e7e"))
	var x := a.x
	var fugen := [a.x + 0.24]
	while x < b.x - 0.01:
		var e := minf(x + f.z(1.2, 2.0), b.x)
		if b.x - e < 0.8:
			e = b.x
		var c := _feldstein()
		f.stein("matt", Vector3(x + 0.012, b.y - f.z(0.19, 0.24), a.z + f.z(-0.04, 0.06)), Vector3(e - 0.012, b.y + f.z(-0.02, 0.02), b.z - f.z(-0.04, 0.06)), c, c.lerp(MARMOR[2], 0.6), 0.075, 5, 0.07)
		fugen.append(e if e < b.x else b.x - 0.24)
		x = e
	for u: float in fugen:
		for s: float in [a.z + 0.24, b.z - 0.24]:
			var g := f.z(0.17, 0.25)
			var c := _feldstein().darkened(0.08)
			f.stein("matt", Vector3(u - g, -0.06, s - 0.19), Vector3(u + g * f.z(0.8, 1.1), b.y - 0.17, s + 0.19), c, c.lightened(0.12), 0.09, 5, 0.09)
	for k in roundi((b.x - a.x) * 1.1):  # Moos und Gras am Fuß
		var o := Vector3(f.z(a.x, b.x), -0.01, [a.z - 0.04, b.z + 0.04][wuerfel(2)])
		f.grasbueschel("blatt", o, 7, f.z(0.14, 0.32), 0.18, MOOS[0], MOOS[1])


func _feldstein() -> Color:
	var c := GRAU[1].lerp(MARMOR[1], f.z(0.1, 0.8)).lerp(WARM[1], f.z(0.0, 0.45))
	return c.lerp(MOOS[1], 0.22) if f.wuerfel.randf() < 0.14 else c


## Bank mit Rückenmauer aus geschichteten Feldsteinen, auf beiden Seiten sitzt man. a, b: Rückenmauer
func _steinbank(a: Vector3, b: Vector3, sitz: float, beet: bool) -> void:
	_steinplatten(Vector3(a.x - 0.07, 0, a.z - sitz), Vector3(b.x + 0.07, 0.48, b.z + sitz))
	_glatt("matt", Vector3(a.x + 0.1, 0.4, a.z + 0.1), Vector3(b.x - 0.1, b.y - 0.14, b.z - 0.1), Color("8d8172"), Color("9a8e7e"))
	var y := 0.45
	var reihe := 0
	while y < b.y - 0.05:
		var h := minf(f.z(0.24, 0.36), b.y - y)
		if b.y - y - h < 0.16:
			h = b.y - y
		var x := a.x
		while x < b.x - 0.01:
			var e := minf(x + f.z(0.4, 0.95), b.x)
			if b.x - e < 0.3:
				e = b.x
			var c := _feldstein()
			f.stein("matt", Vector3(x + 0.008, y - 0.015, a.z + f.z(-0.03, 0.05)), Vector3(e - 0.008, y + h - 0.012 + f.z(-0.03, 0.02), b.z - f.z(-0.03, 0.05)), c, c.lerp(MARMOR[2], 0.6), 0.06, 4, 0.07)
			x = e
		y += h
		reihe += 1
	if beet:
		var zahl := roundi((b.x - a.x) / 0.42)
		for k in zahl:
			var o := Vector3(lerpf(a.x + 0.25, b.x - 0.25, k / (zahl - 1.0)), b.y + 0.03, (a.z + b.z) * 0.5 + f.z(-0.2, 0.2))
			f.krone("blatt", o, Vector3(0.32, 0.15, 0.42), 24, 0.22, EFEU[0], EFEU[1], 0.6, true)
	var alt := f.lage
	for s: float in [0.0, PI]:  # Efeu an einem Ende
		f.lage = alt * Transform3D(Basis(Vector3.UP, s), Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5))
		var l := (b.x - a.x) * 0.5
		var t := (b.z - a.z) * 0.5
		_ranke([Vector3(l - 0.25, 0.55, t), Vector3(l - 0.5, 1.0, t), Vector3(l - 1.1, b.y + 0.02, t)], 0.24, EFEU, 8.0, false)
	f.lage = alt


## Trittsteine dort, wo man am häufigsten durch die Becken läuft (aus 900 berechneten Wegen). Knapp über dem Wasser, ohne Kasten
const TRITT := [[[530, 642], [565, 612], [625, 605], [664, 626]], [[848, 742], [900, 762], [965, 765], [1022, 748]], [[945, 698], [932, 755], [895, 815]], [[500, 1262], [508, 1295], [498, 1326]],
	[[1645, 884], [1602, 838], [1545, 776]], [[1236, 1176], [1242, 1250], [1234, 1332]],
	[[842, 985], [866, 960], [900, 946], [940, 947], [974, 964], [1006, 990]], [[842, 1006], [868, 1034], [905, 1050], [945, 1050], [978, 1036], [1006, 1009]],
	[[911, 906], [936, 920], [964, 946]], [[976, 1056], [970, 1074], [973, 1094]],
	[[1118, 677], [1150, 681], [1190, 675], [1230, 679], [1262, 676]], [[1118, 716], [1160, 720], [1205, 721], [1238, 710], [1262, 694]],
	[[927, 1264], [903, 1291], [883, 1318], [884, 1350], [893, 1382], [892, 1414]], [[824, 1284], [850, 1279], [882, 1284]], [[926, 1285], [950, 1287]], [[1402, 673], [1430, 677], [1462, 673], [1508, 676]]]


func _trittsteine() -> void:
	f.lage = Transform3D.IDENTITY
	var gelegt := []
	for bahn: Array in TRITT:
		var c3 := Curve3D.new()
		var pk := bahn.map(func(q: Array) -> Vector3: return _p(q[0], q[1]))
		for i in pk.size():
			var t: Vector3 = (pk[mini(i + 1, pk.size() - 1)] - pk[maxi(i - 1, 0)]) / 6.0
			c3.add_point(pk[i], -t, t)
		var l := c3.get_baked_length()
		var n := maxi(2, roundi((l - 0.5) / 0.8))
		for k in n + 1:
			var d := lerpf(0.3, l - 0.3, float(k) / n)
			var o := c3.sample_baked(d)
			var vor := (c3.sample_baked(minf(d + 0.1, l)) - c3.sample_baked(maxf(d - 0.1, 0.0))).normalized()
			o += vor.cross(Vector3.UP) * (0.09 if k % 2 else -0.09)
			var nass := BECKEN.any(func(q: Array) -> bool: return Rect2(_p(q[0], 0).x, _p(0, q[2]).z, (q[1] - q[0]) / MASS, (q[3] - q[2]) / MASS).grow(-0.62).has_point(Vector2(o.x, o.z)))
			nass = nass or _kreise.any(func(q: Array) -> bool: return o.distance_to(_p(q[0], q[1])) < q[2] * 0.833 - 0.36)
			if not nass or gelegt.any(func(v: Vector3) -> bool: return v.distance_to(o) < 0.66):
				continue
			gelegt.append(o)
			f.lage = Transform3D(Basis(Vector3.UP, atan2(vor.x, vor.z) + f.z(-0.35, 0.35)), o)
			var gx := f.z(0.34, 0.5)
			var gz := f.z(0.27, 0.35)
			var hoch := f.z(0.035, 0.06)
			var fl := []
			var oben := PackedVector3Array()
			var ecken := 9 + k % 3
			for i in ecken:
				var w := TAU * i / ecken + f.z(-0.1, 0.1)
				oben.append(Vector3(cos(w) * gx * f.z(0.93, 1.05), hoch, sin(w) * gz * f.z(0.93, 1.05)))
			_uferlinie(oben, 0.03, 0.075)
			var umgekehrt := oben.duplicate()
			umgekehrt.reverse()
			fl.append(umgekehrt)
			for i in ecken:
				var a := oben[i]
				var b := oben[(i + 1) % ecken]
				fl.append(PackedVector3Array([a, b, Vector3(b.x * 1.04, -0.16, b.z * 1.04), Vector3(a.x * 1.04, -0.16, a.z * 1.04)]))
			var c := _feldstein().darkened(f.z(0.08, 0.2))
			f.koerper("matt", fl, 0.022, c, c.lightened(0.14), 0.02)
			if wuerfel(4) == 0:
				f.grasbueschel("blatt", Vector3(gx * 0.8, 0.0, gz * 0.5), 6, 0.16, 0.12, MOOS[0], MOOS[1])
	f.lage = Transform3D.IDENTITY


## Steinkübel mit Zypresse und Blumen
func _kuebel(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var r := (b.x - a.x) * 0.5
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(m.x, 0, m.z))
	f.dreh("matt", [Vector2(r * 0.8, 0), Vector2(r * 0.82, 0.1), Vector2(r * 0.6, 0.16), Vector2(r * 0.72, 0.3), Vector2(r * 0.95, 0.62), Vector2(r * 0.98, 0.72), Vector2(r * 1.08, 0.76), Vector2(r * 1.08, 0.85), Vector2(r * 0.85, 0.85), Vector2(0, 0.8)], 14, [MARMOR[0], MARMOR[1], MARMOR[0], LEHM, LEHM.lightened(0.1), MARMOR[1], MARMOR[1], MARMOR[2], Color("6a4a34"), Color("6a4a34")])
	f.lage = alt
	_baum_spitz(f, Vector3(m.x, 0.75, m.z), 2.9)
	for k in 5:
		var w := TAU * k / 5.0
		f.krone("blatt", Vector3(m.x + cos(w) * r * 0.8, 0.87, m.z + sin(w) * r * 0.8), Vector3(0.18, 0.12, 0.18), 12, 0.16, ROT[0] if k % 2 else EFEU[0], ROT[1] if k % 2 else EFEU[1], 0.7, true)


## Wilder Wein, frei durch die Luft gewachsen: verdrehte Ranken, große Blätter, lose Triebe und Trauben
func _wein(p: Vector3, q: Vector3, tief: float) -> void:
	f.lage = Transform3D.IDENTITY
	var l := p.distance_to(q)
	var n := maxi(5, roundi(l / 0.7))
	var quer := (q - p).cross(Vector3.UP).normalized()
	var w0 := f.z(0, TAU)
	var ort := func(u: float) -> Vector3:
		return p.lerp(q, u) + Vector3.DOWN * tief * 4.0 * u * (1.0 - u) * (1.0 + 0.25 * sin(u * 5.0 + w0)) + quer * 0.2 * sin(u * l * 0.9 + w0) * sin(PI * u)
	for s in 2:
		var bahn := []
		var dick := []
		for k in n + 1:
			var u := float(k) / n
			var w := u * l * 2.1 + PI * s
			bahn.append(ort.call(u) + (quer * cos(w) + Vector3.UP * sin(w)) * 0.06)
			dick.append(lerpf(0.055, 0.032, sin(PI * u)) * (1.0 if s == 0 else 0.65))
		f.rohr("matt", bahn, dick, 5, HOLZ.darkened(0.15), HOLZ.lightened(0.05))
	var fuelle := w0
	for k in roundi(l * 15.0):  # in Büscheln, nicht gleichmäßig
		var u := f.z(0.0, 1.0)
		if 0.62 + 0.38 * sin(u * l * 1.5 + fuelle) < f.z(0, 0.9):
			continue
		var o: Vector3 = ort.call(u) + Vector3(f.z(-0.2, 0.2), f.z(-0.22, 0.14), f.z(-0.2, 0.2))
		_weinblatt(o, f.z(0.2, 0.36))
	var x := f.z(0.4, 1.2)
	var nr := 17
	while x < l - 0.4:  # Triebe, verschieden lang
		var o: Vector3 = ort.call(x / l)
		var lang := minf(f.z(0.35, 1.0) if nr % 3 else f.z(1.0, 2.1), o.y - 3.0)
		if lang > 0.25:
			var ende := o + Vector3(f.z(-0.25, 0.25), -lang, f.z(-0.25, 0.25))
			f.rohr("matt", [o, o.lerp(ende, 0.5) + quer * f.z(-0.12, 0.12), ende], [0.02, 0.015, 0.008], 4, Color("6f8a3a"), Color("8aa348"))
			for k in roundi(lang * 9.0):
				var u := f.z(0.05, 1.0)
				_weinblatt(o.lerp(ende, u) + Vector3(f.z(-0.1, 0.1), 0, f.z(-0.1, 0.1)), lerpf(0.28, 0.14, u))
		if nr % 2 and o.y > 3.3:
			_traube(o + Vector3(f.z(-0.12, 0.12), -0.12, f.z(-0.12, 0.12)), Color("6a3f7e") if nr % 4 == 1 else Color("a9b84a"))
		x += f.z(0.55, 1.5)
		nr += 1


## Dreilappiges Blatt, hängt schräg nach unten
func _weinblatt(o: Vector3, g: float) -> void:
	var w := f.z(0, TAU)
	var d := Vector3(cos(w), f.z(-1.1, -0.2), sin(w)).normalized()
	var s := d.cross(Vector3.UP).normalized()
	var nn := s.cross(d).normalized()
	if nn.y < 0.0:
		nn = -nn
	var c := Color("3f7a34").lerp(Color("a5cf45"), f.z(0, 1))
	if f.wuerfel.randf() < 0.07:
		c = c.lerp(Color("d9793f"), 0.6)
	f.blatt_klein("blatt", o, d, nn, g, g * 0.72, c.darkened(0.18), c)
	for v: float in [-1.0, 1.0]:
		f.blatt_klein("blatt", o, (d * 0.55 + s * v).normalized(), nn, g * 0.72, g * 0.5, c.darkened(0.14), c.lightened(0.05))


func _traube(o: Vector3, c: Color) -> void:
	for j in 11:
		var r := 0.085 * (1.0 - j / 13.0)
		_beere(o + Vector3(r * sin(j * 2.4), -0.032 * j, r * cos(j * 2.4)), 0.055, c.lightened(f.z(0, 0.18)))


func _beere(o: Vector3, r: float, c: Color) -> void:
	f.z(0, 1)
	for k in 5:
		var a := Vector3(cos(TAU * k / 5.0), 0.1, sin(TAU * k / 5.0))
		var b := Vector3(cos(TAU * (k + 1) / 5.0), 0.1, sin(TAU * (k + 1) / 5.0))
		f.tri("matt", o + a * r, o + b * r, o + Vector3.UP * r, a, b, Vector3.UP, c, c, c.lightened(0.2))
		f.tri("matt", o + a * r, o + b * r, o + Vector3.DOWN * r, a, b, Vector3.DOWN, c, c, c.darkened(0.2))


func _ueberwuchs() -> void:
	var o := _p(HALLE_X, 0)
	var im_bogen := func(z: float, grad: float) -> Vector3:
		var v := _hallenbogen(deg_to_rad(grad))
		return Vector3(o.x + v.x, v.y - 0.05, _p(0, z).z)
	# von Bogen zu Bogen über der Halle
	for q: Array in [[685, 20, 770, 42, 0.7], [685, 30, 770, 16, 0.5], [770, 48, 858, 72, 0.7], [770, 24, 858, 40, 0.8], [858, 84, 928, 104, 0.6], [858, 122, 928, 96, 0.7], [928, 38, 1046, 60, 0.9], [928, 70, 1046, 44, 0.8], [928, 96, 1046, 118, 1.0], [928, 128, 1046, 140, 0.8], [928, 150, 1046, 128, 0.7], [1046, 72, 1140, 90, 0.7], [1046, 100, 1140, 76, 0.8],
			[858, 18, 858, 158, 0.5], [928, 26, 928, 150, 0.9], [1046, 158, 1046, 30, 0.7], [1140, 20, 1140, 150, 0.6]]:
		_wein(im_bogen.call(q[0], q[1]), im_bogen.call(q[2], q[3]), q[4])
	# unter den Wasserleitungen, zu den Häusern und quer über Höfe
	for q: Array in [[1186, 785, 5.0, 1186, 862, 5.0, 0.4], [1186, 882, 5.0, 1186, 1071, 5.0, 0.7], [1186, 1091, 5.0, 1186, 1196, 5.0, 0.5], [1186, 1216, 5.0, 1186, 1300, 5.0, 0.4], [1186, 1320, 5.0, 1186, 1447, 5.0, 0.6],
			[1190, 775, 6.6, 1290, 745, 4.6, 0.6], [1190, 830, 6.6, 1290, 880, 4.6, 0.5], [1190, 990, 6.8, 1352, 1070, 4.4, 0.9], [1190, 1240, 6.6, 1290, 1200, 3.9, 0.3], [1190, 1400, 6.6, 1348, 1400, 3.9, 0.3], [1186, 640, 6.7, 1290, 600, 4.6, 0.5],
			[765, 1176, 5.0, 765, 1290, 5.0, 0.5], [765, 1310, 5.0, 765, 1457, 5.0, 0.6], [765, 1240, 6.7, 878, 1225, 5.2, 0.6], [765, 1330, 6.8, 976, 1412, 4.9, 0.9], [765, 1300, 6.6, 660, 1330, 4.0, 0.4], [1063, 1412, 4.8, 1120, 1400, 4.3, 0.2], [806, 1412, 4.8, 976, 1412, 4.8, 0.6],
			[1163, 700, 6.4, 1070, 620, 5.2, 0.4], [690, 780, 5.4, 590, 900, 3.9, 0.3], [605, 1060, 5.4, 452, 1100, 4.0, 0.4]]:
		if q[0] == 1163 or q[3] == 452:
			continue
		_wein(_p(q[0], q[1], q[2]), _p(q[3], q[4], q[5]), q[6])
	# Startplätze: von den Säulen zu den Mauern
	for s: float in [-1.0, 1.0]:
		var dz := 36.0 if s > 0.0 else 0.0
		var x := func(v: float) -> float: return 1025.0 + s * (1025.0 - v)
		for q: Array in [[346, 975, 4.5, 346, 1061, 4.5, 0.6], [346, 910, 4.5, 308, 885, 4.1, 0.1], [346, 1126, 4.5, 308, 1155, 4.1, 0.1], [340, 940, 4.6, 180, 990, 3.5, 0.25], [340, 1095, 4.6, 180, 1055, 3.5, 0.25], [250, 896, 4.2, 180, 975, 3.5, 0.15], [252, 1146, 4.2, 180, 1068, 3.5, 0.15]]:
			_wein(_p(x.call(q[0]), q[1] + dz, q[2]), _p(x.call(q[3]), q[4] + dz, q[5]), q[6])


## Startplätze: Gebälk auf den Säulen, Krüge und Büsche an den Mauern
func _startplaetze() -> void:
	for s: float in [-1.0, 1.0]:
		var dz := 36.0 if s > 0.0 else 0.0
		var x := 1025.0 + s * 679.0
		for q: Array in [[905, 981], [1055, 1131]]:
			f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), _p(x, q[0] + dz, 4.0))
			var l: float = (q[1] - q[0]) / MASS
			var u := 0.0
			while u < l - 0.05:
				var v := u + f.z(1.0, 1.7)
				if l - v < 0.7:
					v = l
				f.quader("matt", Vector3(u + 0.006, 0, -0.44), Vector3(v - 0.006, 0.36, 0.44), MARMOR[0], MARMOR[2], 0.015, 0.03)
				f.quader("matt", Vector3(u + 0.006, 0.365, -0.57), Vector3(v - 0.006, 0.65, 0.57), MARMOR[1], MARMOR[2], 0.02, 0.04)
				u = v
			_ranke([Vector3(0.3, 0.6, 0.55), Vector3(1.7, 0.66, 0.55), Vector3(3.3, 0.6, 0.55)], 0.34, FLIEDER if s < 0.0 else ROT, 8.0, false)
			_ranke([Vector3(0.6, 0.6, -0.6), Vector3(2.4, 0.66, -0.6)], 0.3, EFEU, 8.0, false)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[322, 888, 0.75], [322, 1168, 0.0], [298, 897, 0.6], [1734, 916, 0.6], [1757, 1172, 0.7], [298, 1146, 0.55], [184, 933, 0.55], [184, 1112, 0.5], [1866, 952, 0.55], [1866, 1146, 0.5]]:
		if q[2] > 0.0:
			for k in 3:
				_krug(_p(q[0] + [0, 8, -7][k], q[1] + [0, 9, 8][k]), q[2] * [1.0, 0.75, 0.6][k], [LEHM, NASS[1].lerp(MARMOR[1], 0.35), Color("d98f6a")][k])


## Wasserleitung auf gemauerten Bögen, läuft von Norden nach Süden. Zwischen bruch_a und bruch_b ist sie eingestürzt,
## aus dem südlichen Stück fällt das Wasser ins Becken.
func _wasserleitung(px: float, pfeiler: Array, bruch_a: float, bruch_b: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(_p(px, 0).x, 0, 0))
	f.lage = t
	var ba := _p(0, bruch_a).z
	var bb := _p(0, bruch_b).z
	var bruch := bruch_b > bruch_a
	var tief := 0.43
	var fuss := 4.6
	var d := 9.5 / MASS
	for q: Array in pfeiler:
		var z := _p(0, q[0]).z
		var y: float = q[1]
		_block(Vector3(z - d - 0.1, y - 0.05, -tief - 0.13), Vector3(z + d + 0.1, y + 0.22, tief + 0.13), MARMOR[0], MARMOR[2], 0.03)
		y += 0.22
		_glatt("matt", Vector3(z - d + 0.06, y - 0.02, -tief + 0.07), Vector3(z + d - 0.06, fuss - 0.1, tief - 0.07), GRAU[0].darkened(0.3), GRAU[0].darkened(0.3))  # Kern hinter den Fugen
		var r := 0
		while y < fuss - 0.3:
			var h := minf(0.14 if r % 4 == 3 else f.z(0.36, 0.46), fuss - 0.24 - y)
			if fuss - 0.24 - y - h < 0.12:
				h = fuss - 0.24 - y
			var c: Color = ZIEGELBAND[wuerfel(2)] if r % 4 == 3 else GRAU[0].lerp([GRAU[1], WARM[1], WARM[0]][wuerfel(3)], f.z(0.4, 1.0))
			if r % 4 == 3 or r % 2 == 0:
				f.quader("matt", Vector3(z - d, y, -tief), Vector3(z + d, y + h - 0.012, tief), c, c.lightened(0.2), 0.015, 0.03)
			else:
				var m := z + f.z(-0.12, 0.12)
				f.quader("matt", Vector3(z - d, y, -tief + 0.02), Vector3(m - 0.006, y + h - 0.012, tief - 0.02), c, c.lightened(0.2), 0.015, 0.03)
				f.quader("matt", Vector3(m + 0.006, y, -tief + 0.02), Vector3(z + d, y + h - 0.012, tief - 0.02), c.darkened(0.06), c.lightened(0.14), 0.015, 0.03)
			y += h
			r += 1
		_block(Vector3(z - d - 0.12, fuss - 0.24, -tief - 0.14), Vector3(z + d + 0.12, fuss, tief + 0.14), MARMOR[1], MARMOR[2], 0.03)
	for i in pfeiler.size() - 1:
		var a := _p(0, pfeiler[i][0]).z + d
		var e := _p(0, pfeiler[i + 1][0]).z - d
		var o := Vector2((a + e) * 0.5, fuss)
		var rx := (e - a) * 0.5
		var ry := minf(rx, 1.85)
		var bogen := func(w: float, plus: float) -> Vector2: return o + Vector2(-cos(w) * (rx + plus), sin(w) * (ry + plus))
		var n := roundi(PI * sqrt((rx * rx + ry * ry) * 0.5) / 0.3)
		for k in n:
			var w0 := PI * k / n
			var w1 := PI * (k + 1) / n
			var mx: float = bogen.call((w0 + w1) * 0.5, 0.0).x
			if bruch and mx > ba and mx < bb:
				continue
			var c := MARMOR[1] if k % 6 == 5 else ZIEGELBAND[0].lerp(ZIEGELBAND[1], f.z(0, 1))
			_keil([bogen.call(w0, 0.0), bogen.call(w1, 0.0), bogen.call(w1, 0.33), bogen.call(w0, 0.33)], -tief - 0.04 - f.z(0, 0.02), tief + 0.04 + f.z(0, 0.02), c, c.lightened(0.2), 0.02)
		# Mauer über dem Bogen
		var mitte_a := a - d
		var mitte_e := e + d
		var zahl := roundi((mitte_e - mitte_a) / 0.62)
		for lage in 5:
			var y0 := fuss + 0.02 + lage * 0.48
			var y1 := minf(y0 + 0.465, 7.0)
			for k in zahl:
				var x0 := lerpf(mitte_a, mitte_e, (k + 0.5 * (lage % 2)) / zahl) + 0.006
				var x1 := minf(lerpf(mitte_a, mitte_e, (k + 1.0 + 0.5 * (lage % 2)) / zahl) - 0.006, mitte_e)
				if k == 0 and lage % 2:
					x0 = mitte_a
				if x1 - x0 < 0.05 or bruch and x1 > ba - f.z(0, 0.5) and x0 < bb + f.z(0, 0.5):
					continue
				var unten := func(x: float) -> float:
					var u := (x - o.x) / (rx + 0.3)
					return fuss if absf(u) >= 1.0 else fuss + (ry + 0.3) * sqrt(1.0 - u * u)
				var u0 := maxf(y0, unten.call(x0))
				var u1 := maxf(y0, unten.call(x1))
				if y1 - minf(u0, u1) < 0.06:
					continue
				var c: Color = ZIEGELBAND[1] if lage == 3 else GRAU[1].lerp([GRAU[0], WARM[1], WARM[0]][wuerfel(3)], f.z(0, 0.8))
				_keil([Vector2(x0, minf(u0, y1 - 0.02)), Vector2(x1, minf(u1, y1 - 0.02)), Vector2(x1, y1), Vector2(x0, y1)], -tief + f.z(0, 0.03), tief - f.z(0, 0.03), c, c.lightened(0.18), 0.015)
	# Rinne mit Wasser
	var za := _p(0, pfeiler[0][0]).z - d
	var ze := _p(0, pfeiler[-1][0]).z + d
	for st: Array in ([[za, ba], [bb, ze]] if bruch else [[za, ze]]):
		var x: float = st[0]
		while x < st[1] - 0.01:
			var e := minf(x + f.z(1.0, 1.7), st[1])
			if st[1] - e < 0.6:
				e = st[1]
			f.quader("matt", Vector3(x + 0.005, 7.0, -0.63), Vector3(e - 0.005, 7.18, 0.63), MARMOR[0], MARMOR[1], 0.015, 0.03)
			for s: float in [-1.0, 1.0]:
				if f.wuerfel.randf() < 0.9:
					f.quader("matt", Vector3(x + 0.005, 7.185, minf(s * 0.55, s * 0.3)), Vector3(e - 0.005, 7.56 + f.z(-0.05, 0.05), maxf(s * 0.55, s * 0.3)), MARMOR[0].lerp(WARM[1], f.z(0, 0.7)), MARMOR[2], 0.015, 0.03)
			f.platt("nass", PackedVector3Array([Vector3(x, 7.38, 0.31), Vector3(e, 7.38, 0.31), Vector3(e, 7.38, -0.31), Vector3(x, 7.38, -0.31)]), Vector3.UP, NASS[wuerfel(2) + 1])
			x = e
		var l: float = st[1] - st[0]
		for k in int(l / 2.6):
			var v: float = lerpf(st[0] + 0.8, st[1] - 0.8, (k + f.z(0.2, 0.8)) / int(l / 2.6))
			var s: float = -1.0 if k % 2 else 1.0
			var farbe: Array = [EFEU, FLIEDER, EFEU, WEISS][k % 4]
			_ranke([Vector3(v - 0.8, 7.55, s * 0.5), Vector3(v, 7.6, s * 0.62), Vector3(v + 0.8, 7.5, s * 0.5)], 0.32, farbe, 8.0, false)
			_ranke([Vector3(v, 7.4, s * 0.64), Vector3(v + 0.1, 7.4 - f.z(0.9, 1.9), s * 0.58)], 0.3, farbe, 8.0, false)
	if bruch:
		f.lage = t * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(bb + 0.12, 0, 0))  # Das Wasser stürzt über die Bruchkante
		_wasserbahn(0.58, 7.385, SPIEGEL, 0.95)
		_aufprall(0.3, 0.95, SPIEGEL, 0.8)
	f.lage = Transform3D.IDENTITY


func _gitterwand(a: Vector3, b: Vector3, lang: int) -> void:
	var g := b - a
	var l := g[lang] * 0.5
	var hin := Transform3D(Basis(Vector3.UP, 0.0 if lang == 0 else PI * 0.5), Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5))
	var n := maxi(1, roundi(l * 2.0 / 1.5))
	for s: float in [0.0, PI]:
		f.lage = hin * Transform3D(Basis(Vector3.UP, s), Vector3.ZERO)
		f.platt("matt", PackedVector3Array([Vector3(-l, 0, 0.03), Vector3(l, 0, 0.03), Vector3(l, g.y - 0.1, 0.03), Vector3(-l, g.y - 0.1, 0.03)]), Vector3.BACK, Color("3f8f92"))
		for k in n:
			var x0 := lerpf(-l, l, float(k) / n) + 0.12
			var x1 := lerpf(-l, l, float(k + 1) / n) - 0.12
			var y0 := 0.42
			var y1 := g.y - 0.24
			var m := Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5)
			var h := Vector2((x1 - x0) * 0.5, (y1 - y0) * 0.5)
			for j in 3:
				var u := j / 3.0
				for e: Array in [[-1, 1], [1, 1], [1, -1], [-1, -1]]:
					f.balken("matt", Vector3(m.x + e[0] * h.x * (1.0 - u), m.y, 0.07), Vector3(m.x, m.y + e[1] * h.y * (1.0 - u), 0.07), 0.07, 0.08, MARMOR[1], Vector3.BACK, 0.012)
			_schild(Vector3(m.x, m.y, 0.08), 0.17, k + int(s > 1.0))
	f.lage = hin
	for k in n + 1:
		var x := lerpf(-l + 0.1, l - 0.1, float(k) / n)
		_block(Vector3(x - 0.13, -0.03, -0.17), Vector3(x + 0.13, g.y - 0.12, 0.17), MARMOR[0], MARMOR[2], 0.025)
	_block(Vector3(-l, 0, -0.15), Vector3(l, 0.4, 0.15), GRAU[1], MARMOR[1], 0.03)
	_block(Vector3(-l - 0.05, g.y - 0.2, -0.2), Vector3(l + 0.05, g.y, 0.2), MARMOR[1], MARMOR[2], 0.035)


## Wasserwand: vier Nischen, aus jeder fällt ein Strahl in ein flaches Becken
func _brunnenwand(a: Vector3, b: Vector3) -> void:
	_ton = GRAU
	var l := (b.x - a.x) * 0.5
	var h := b.y
	f.lage = Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, 0, b.z - 0.05))
	var loecher := range(4).map(func(k: int) -> Array: return [lerpf(-l, l, (k + 0.5) / 4.0), 1.3, 0.35, h - 0.5, 0.65, "tor"])
	_steinwand(-l, l, -0.1, h - 0.2, 0.3, loecher)
	f.platt("matt", PackedVector3Array([Vector3(-l, 0, -0.34), Vector3(l, 0, -0.34), Vector3(l, h - 0.2, -0.34), Vector3(-l, h - 0.2, -0.34)]), Vector3.BACK, NASS[0].darkened(0.12))
	_gesims(-l - 0.1, l + 0.1, h - 0.24, 0.3, 0.14, b.z - a.z)
	for q: Array in loecher:
		f.lage = Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, 0, b.z - 0.17))
		_ohne_ruecken(_steinbogen.bind(q, 0.35, 0.24, 0.26))
		f.lage = Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5 + q[0], 0, b.z - 0.05))
		for r in 6:  # Mosaik aus kleinen Platten
			for k in 6:
				if (r + k) % 2:
					f.platt("matt", PackedVector3Array([Vector3(-0.6 + k * 0.2, 0.5 + r * 0.2, -0.335), Vector3(-0.42 + k * 0.2, 0.5 + r * 0.2, -0.335), Vector3(-0.42 + k * 0.2, 0.68 + r * 0.2, -0.335), Vector3(-0.6 + k * 0.2, 0.68 + r * 0.2, -0.335)]), Vector3.BACK, [NASS[1], NASS[2], MARMOR[1]][(r * 2 + k) % 3])
		var hier := f.lage
		f.lage = hier * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.36, -0.33))  # Scheibe mit Ring, darin die steinerne Rinne
		f.dreh("matt", [Vector2(0.3, 0.0), Vector2(0.3, 0.06), Vector2(0.25, 0.1), Vector2(0.21, 0.07), Vector2(0.17, 0.07), Vector2(0.13, 0.12), Vector2(0.0, 0.13)], 14, [MARMOR[0], MARMOR[2], MARMOR[1], MARMOR[0], MARMOR[1], MARMOR[2], MARMOR[1]])
		f.lage = hier
		_block(Vector3(-0.13, 1.17, -0.28), Vector3(0.13, 1.25, 0.1), MARMOR[0], MARMOR[2], 0.02)
		for s: float in [-1.0, 1.0]:
			_block(Vector3(s * 0.11 - 0.03, 1.24, -0.28), Vector3(s * 0.11 + 0.03, 1.33, 0.08), MARMOR[0], MARMOR[2], 0.015)
		f.lage = hier * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.12))
		_wasserbahn(0.16, 1.285, 0.02, 0.44, 0.045)
		_aufprall(0.05, 0.44, 0.02, 0.26)
	f.lage = Transform3D.IDENTITY
	var von_x := a.x + 0.3
	var bis_x := a.x + 0.3 + l * 2.0 - 0.6
	var vorn := b.z + 0.62
	_wasserflaeche(Rect2(von_x, b.z + 0.03, bis_x - von_x, vorn - b.z - 0.03), 0.012)
	var x := von_x - 0.16
	while x < bis_x + 0.15:  # Randsteine vor der Rinne
		var e := minf(x + f.z(0.5, 0.85), bis_x + 0.16)
		if bis_x + 0.16 - e < 0.3:
			e = bis_x + 0.16
		f.quader("matt", Vector3(x + 0.006, -0.1, vorn - 0.02), Vector3(e - 0.006, 0.065 + f.z(0, 0.01), vorn + 0.2), MARMOR[0].lerp(MARMOR[1], f.z(0, 1)), MARMOR[2], 0.012, 0.02)
		x = e
	for q: float in [von_x - 0.16, bis_x]:
		f.quader("matt", Vector3(q, -0.1, b.z + 0.04), Vector3(q + 0.16, 0.06, vorn - 0.03), MARMOR[0], MARMOR[2], 0.012, 0.02)


func _marmorwagen(a: Vector3, b: Vector3, ladung: int) -> void:
	var alt := f.lage
	_leiterwagen(a, b, 1 if ladung == 1 else 3)
	if ladung == 1:
		return
	var g := b - a
	f.lage = alt * Transform3D(Basis(Vector3.UP, 0.0 if g.x > g.z else PI * 0.5), Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5))
	var h := Vector3(maxf(g.x, g.z) * 0.5, g.y, minf(g.x, g.z) * 0.5)
	if ladung == 0:
		_marmorstapel(Vector3(-h.x + 0.35, 0.7, -h.z + 0.38), Vector3(h.x - 0.35, h.y - 0.05, h.z - 0.38), 1)
	else:
		for k in 5:
			for s: float in [-0.24, 0.24]:
				_krug(Vector3(lerpf(-h.x + 0.4, h.x - 0.4, k / 4.0), 0.7, s), 0.62, [LEHM, Color("d98f6a"), NASS[1].lerp(MARMOR[1], 0.5)][(k + int(s > 0.0)) % 3])
	f.lage = alt


# --- Wasser ---

## Wasserfläche aus vielen schiefen Dreiecken, die der Shader als Wellen bewegt
func _wasserflaeche(r: Rect2, y := SPIEGEL) -> void:
	var nx := maxi(1, roundi(r.size.x / 0.42))
	var nz := maxi(1, roundi(r.size.y / 0.42))
	var ton := func(m: Vector2) -> Color:  # Farbe je Ecke, damit kein Schachbrett entsteht
		var welle := 0.5 + 0.5 * sin(m.x * 1.7 + sin(m.y * 1.3) * 1.4) * cos(m.y * 1.5 + m.x * 0.4)
		var rand := minf(minf(m.x - r.position.x, r.end.x - m.x), minf(m.y - r.position.y, r.end.y - m.y))
		return NASS[1].lerp(NASS[0], clampf(rand * 0.6, 0.0, 1.0)).lerp(NASS[2], welle * 0.35)
	for i in nx:
		for k in nz:
			var p := []
			for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var g := i + e.x
				var h := k + e.y
				var ab := Vector2(sin(g * 12.9 + h * 78.2), sin(g * 39.3 + h * 11.1)) * 0.3  # schiefe Maschen statt Schachbrett
				p.append(r.position + Vector2(r.size.x * (g + (ab.x if g > 0 and g < nx else 0.0)) / nx, r.size.y * (h + (ab.y if h > 0 and h < nz else 0.0)) / nz))
			for d: Array in ([[0, 1, 2], [0, 2, 3]] if (i + k) % 2 else [[0, 1, 3], [1, 2, 3]]):
				var a: Vector2 = p[d[0]]
				var b: Vector2 = p[d[1]]
				var c: Vector2 = p[d[2]]
				f.tri("nass", Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), Vector3.UP, Vector3.UP, Vector3.UP, ton.call(a), ton.call(b), ton.call(c))


func _glitzern(o: Vector3) -> void:
	var l := f.z(0.12, 0.3)
	var w := f.z(-0.5, 0.5)
	var d := Vector3(cos(w), 0, sin(w)) * l
	var q := Vector3(-sin(w), 0, cos(w)) * 0.022
	f.platt("matt", PackedVector3Array([o - d, o + q + d * 0.2, o + d, o - q + d * 0.2]), Vector3.UP, Color("dcf6ea"))


func _seerose(o: Vector3) -> void:
	for k in 3:
		var p := o + Vector3(f.z(-0.4, 0.4), 0.004 * k, f.z(-0.4, 0.4))
		var r := f.z(0.14, 0.24)
		var auf := f.z(0, TAU)
		for i in 9:
			f.tri("matt", p, p + Vector3(cos(auf + i * 0.62) * r, 0, sin(auf + i * 0.62) * r), p + Vector3(cos(auf + (i + 1) * 0.62) * r, 0, sin(auf + (i + 1) * 0.62) * r), Vector3.UP, Vector3.UP, Vector3.UP, MOOS[0], MOOS[1], MOOS[1])
	_blume(o + Vector3(0, -0.06, 0), 0.14, WEISS[1])


func _becken() -> void:
	f.lage = Transform3D.IDENTITY
	for q: Array in BECKEN:
		var a := _p(q[0], q[2])
		var b := _p(q[1], q[3])
		_wasserflaeche(Rect2(a.x, a.z, b.x - a.x, b.z - a.z))
		for s in 4:
			var t := _seite(a, b + Vector3(0, 1, 0), s)
			f.lage = t[0]
			for reihe in 2:  # Mosaikband und Randsteine
				var x: float = -t[1] - 0.45
				while x < t[1] + 0.44 - 0.01:
					var e := minf(x + (f.z(0.7, 1.2) if reihe else 0.22), t[1] + 0.45)
					if reihe:
						var luecke := _luecke(t[0], x, e)
						if luecke.x < e:  # hier läuft eine Rinne hinein
							e = luecke.x
							if e - x < 0.1:
								x = luecke.y
								continue
						f.quader("matt", Vector3(x + 0.006, -0.16, 0.0), Vector3(e - 0.006, 0.06 + 0.004 * s, 0.45), MARMOR[0].lerp(MARMOR[1], f.z(0, 1)), MARMOR[2], 0.008, 0.02)
					elif absf(x + 0.11) < t[1] - 0.2:
						f.platt("nass", PackedVector3Array([Vector3(x, SPIEGEL + 0.024, -0.2), Vector3(e - 0.02, SPIEGEL + 0.024, -0.2), Vector3(e - 0.02, SPIEGEL + 0.024, -0.02), Vector3(x, SPIEGEL + 0.024, -0.02)]), Vector3.UP, _unter_wasser([Color("2f6f88"), MARMOR[2], Color("d08a66")][roundi((x + 50.0) / 0.22) % 3]))
					x = e
		f.lage = Transform3D.IDENTITY
	for q: Array in [[985, 930], [860, 1075], [1140, 660], [1240, 720], [1205, 655]]:
		_seerose(_p(q[0], q[1], SPIEGEL + 0.03))
	for q: Array in [[1105, 1000], [760, 1000]]:
		_rauch(_p(q[0], q[1], 0.4), 6)


func _rundbecken(o: Vector3, r: float) -> void:
	var n := 36
	for ring in 6:
		for k in n:
			var pk := func(kk: int, rr: int) -> Vector3:
				var w := TAU * kk / n
				return o + Vector3(cos(w), 0, sin(w)) * r * rr / 6.0 + Vector3(0, SPIEGEL, 0)
			var c := NASS[0].lerp(NASS[1], ring / 5.0)
			if ring == 5:
				c = _unter_wasser([Color("2f6f88"), MARMOR[2], Color("d08a66"), MARMOR[2]][k % 4])
			var q := [pk.call(k, ring), pk.call(k + 1, ring), pk.call(k + 1, ring + 1), pk.call(k, ring + 1)]
			var d: Color = c if ring == 5 else NASS[0].lerp(NASS[1], (ring + 1) / 5.0)
			f.tri("nass", q[0], q[1], q[2], Vector3.UP, Vector3.UP, Vector3.UP, c, c, d)
			f.tri("nass", q[0], q[2], q[3], Vector3.UP, Vector3.UP, Vector3.UP, c, d, d)
	_seerose(o + Vector3(r * 0.4, SPIEGEL + 0.03, -r * 0.35))
	var zahl := roundi(TAU * (r + 0.2) / 0.8)
	for k in zahl:
		f.lage = Transform3D(Basis(Vector3.UP, -TAU * k / zahl), o)
		if _in_rinne(f.lage * Vector3(r + 0.2, 0, 0), 0.1):
			continue
		f.quader("matt", Vector3(r - 0.02, -0.16, -0.385), Vector3(r + 0.45, 0.06 + 0.006 * (k % 2), 0.385), MARMOR[0].lerp(MARMOR[1], f.z(0, 1)), MARMOR[2], 0.01, 0.02)
	f.lage = Transform3D.IDENTITY


# --- Große Ruinen im Umland ---

## Wand mit riesigen Bögen und ausgebrochener Krone. Alles in einfacher Größe gebaut und mit gross vergrößert.
## boegen: [Mitte, Breite, Höhe]
func _ruine(o: Vector3, dreh: float, gross: float, l: float, boegen: Array, h: float, saat: int) -> void:
	var hin := Transform3D(Basis(Vector3.UP, dreh), o) * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * gross), Vector3.ZERO)
	var krone := func(x: float) -> float: return h * (0.86 + 0.14 * sin(x * 0.9 + saat) - 0.34 * smoothstep(l * 0.55, l, absf(x + sin(saat) * 1.5))) + 0.22 * sin(x * 4.1 + saat * 2.0)
	var loecher := boegen.map(func(q: Array) -> Array: return [q[0], q[1], -0.3, q[2], q[1] * 0.5, "tor"])
	_ton = GRAU if saat % 2 else WARM
	f.lage = hin
	_steinwand(-l, l, -0.2, h * 1.1, 0.4, loecher, krone)
	var tief := 1.5
	# Kern dahinter: schmale Scheiben, damit die Krone gezackt bleibt
	var x := -l + 0.05
	while x < l - 0.05:
		var e := minf(x + 0.42, l - 0.05)
		var m := (x + e) * 0.5
		var unten := -0.2
		for q: Array in loecher:
			if absf(m - q[0]) < q[1] * 0.5:
				unten = _bogen(q, m - q[0]) + 0.05
		var oben: float = krone.call(m) - f.z(0.02, 0.2)
		if oben > unten + 0.1:
			var c := ZIEGELBAND[1].lerp(WARM[1], f.z(0.3, 0.9))
			_glatt("matt", Vector3(x + 0.02, unten, -tief), Vector3(e - 0.02, oben, -0.12), c.darkened(0.1), c.lightened(0.1))
		x = e
	for q: Array in loecher:
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
		var alt := _ton
		_ton = ZIEGELBAND
		_ohne_ruecken(_steinbogen.bind(q, -0.2, 0.3, 0.42))
		_ton = alt
	f.lage = hin
	for k in roundi(l * 1.5):
		var u := f.z(-l, l)
		f.krone("blatt", Vector3(u, krone.call(u) + 0.05, f.z(-1.2, 0.0)), Vector3(0.5, 0.22, 0.45), 20, 0.34, EFEU[0], EFEU[1], 0.6, true)
		if k % 2:
			f.krone("blatt", Vector3(u, krone.call(u) - 0.6, 0.05), Vector3(0.28, 0.7, 0.1), 22, 0.3, EFEU[0], EFEU[1], 1.0, true)
	f.lage = Transform3D.IDENTITY


## Rundbau mit Kuppel: Trommel mit Nischen und Fenstern
func _rundbau(o: Vector3, r: float, h: float, kuppel: float) -> void:
	var n := 12
	_ton = GRAU
	for k in n:
		var b := r * tan(PI / n)
		f.lage = Transform3D(Basis(Vector3.UP, TAU * k / n), o) * Transform3D(Basis.IDENTITY, Vector3(0, 0, r))
		_steinwand(-b, b, -0.1, h, 0.3, [])
		f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.06))
		_thermenfenster(0, h - 1.2, 0.58)
		f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.06))
		_gesims(-b - 0.05, b + 0.05, h - 0.1, 0.35, 0.18)
		_block(Vector3(b - 0.2, -0.05, -0.1), Vector3(b + 0.2, h - 0.1, 0.12), MARMOR[0], MARMOR[2], 0.03)
	_kuppel(o + Vector3(0, h + 0.2, 0), r - 0.25, kuppel, false)


# --- Häuser ---

## Wand eines Hauses in einer Lage: Steine bis stein, darüber Putz, blinde Rundtore und Läden, offene Bögen
func _hauswand(t: Transform3D, l: float, h: float, stein: float, o: Dictionary, s: int) -> void:
	var nr: int = o.nr
	var putz: Color = PUTZE[o.get("putz", nr % 5)]
	var laden: Color = LADEN_[o.get("laden", nr % 4)].lerp(GRAUHOLZ, 0.2)
	var offen: Array = o.get("offen", {}).get(s, [])
	f.lage = t
	_steinwand(-l, l, -0.1, stein, 0.26, offen)
	if h > stein + 0.1:
		f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.13))
		_lochwand(-l + 0.05, l - 0.05, stein - 0.05, h, 0.2, [], putz.darkened(0.06), putz, putz)
	for q: Array in offen:
		if h > stein + 0.1:  # Unterseite der oberen Wand, sonst sähe man vom Durchgang aus hinein
			var u := stein - 0.054
			var x0 := maxf(-l + 0.06, q[0] - q[1] * 0.5 - 0.8)
			var x1 := minf(l - 0.06, q[0] + q[1] * 0.5 + 0.8)
			f.lage = t
			f.platt("matt", PackedVector3Array([Vector3(x0, u, -0.24), Vector3(x1, u, -0.24), Vector3(x1, u, -0.03), Vector3(x0, u, -0.03)]), Vector3.DOWN, putz.darkened(0.35))
		f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.13))
		_steinbogen(q, 0.0, 0.26, 0.34)
	var frei := func(x: float, r: float) -> bool: return not offen.any(func(q: Array) -> bool: return absf(q[0] - x) < q[1] * 0.5 + r)
	var tore: Array = o.get("tore", {}).get(s, [])
	for x: float in tore:
		f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.08))
		_blindtor(x, 1.25, 2.1, laden)
		f.lage = t
		_block(Vector3(x - 0.85, -0.05, -0.05), Vector3(x + 0.85, 0.07, 0.3), GRAU[1], GRAU[2], 0.03)
	var y: float = o.get("fenster", 0.0)
	if y > 0.0:
		var n := maxi(1, roundi(l * 2.0 / 2.5))
		for i in n:
			var x := lerpf(-l, l, (i + 0.5) / n)
			f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.13 if y > stein else -0.09))
			_thermenfenster(x, y, 0.72)
			if (i + nr + s) % 3 == 1:
				_blumenkasten(x, y - 0.12, nr + i)
	if o.get("ranke", true) and (nr + s) % 2 == 0:
		f.lage = t
		var x: float = l - 0.5 if frei.call(l - 0.5, 0.4) else -l + 0.5
		var hin := 1.0 if x < 0.0 else -1.0
		_ranke([Vector3(x, 0, 0), Vector3(x + 0.12, 1.5, 0), Vector3(x - 0.05, h * 0.62, 0), Vector3(x + hin * 0.9, h - 0.45, 0), Vector3(x + hin * 2.0, h - 0.3, 0)], 0.36, [EFEU, ROT, EFEU, WEISS, FLIEDER][nr % 5], 8.0)


## r: [x0, x1, z0, z1] in Bildpunkten. o: nr, putz, laden, stein (Höhe), dach ("x", "z", "walm", ""), hoch, offen, tore, fenster, seiten, y0
func _schulhaus(r: Array, h: float, o: Dictionary) -> void:
	var a := _p(r[0], r[2], o.get("y0", 0.0))
	var b := _p(r[1], r[3], o.get("y0", 0.0) + h)
	var stein: float = o.get("stein", 1.1)
	_ton = GRAU if o.nr % 2 else WARM
	var putz: Color = PUTZE[o.get("putz", o.nr % 5)]
	if not o.has("hohl"):
		f.lage = Transform3D.IDENTITY
		_glatt("putz", a + Vector3(0.21, 0, 0.21), b - Vector3(0.21, 0.03, 0.21), putz.darkened(0.1), putz)
	for s: int in o.get("seiten", [0, 1, 2, 3]):
		var q := _seite(a, b, s)
		_hauswand(q[0], q[1], h, stein, o, s)
	if h > stein + 0.1 and o.get("ecken", true):
		f.lage = Transform3D.IDENTITY
		for e: Array in [[b.x, b.z, 1, 1], [b.x, a.z, 1, -1], [a.x, b.z, -1, 1], [a.x, a.z, -1, -1]]:
			_eckquader(Vector3(e[0], a.y, e[1]), Vector2(e[2], e[3]), stein, h - 0.05)
	_hausdach(a, b, o.get("dach", "walm"), o.get("hoch", 1.4), putz)


func _hausdach(a: Vector3, b: Vector3, art: String, hoch: float, putz: Color) -> void:
	match art:
		"flach":
			_flachdach(a, b)
		"x", "z":
			_tonne(a, b, art == "x", hoch, putz)
	f.lage = Transform3D.IDENTITY


## Halbe Säulen vor einer Wand mit Balken darüber
func _halbsaeulen(t: Transform3D, stellen: Array, hoch: float) -> void:
	for x: float in stellen:
		f.lage = t * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.0))
		_block(Vector3(-0.3, -0.05, -0.1), Vector3(0.3, 0.22, 0.27), GRAU[1], GRAU[2], 0.03)
		var c := Color("e9dcc4")
		f.dreh("matt", [Vector2(0.25, 0.2), Vector2(0.26, 0.3), Vector2(0.2, 0.36), Vector2(0.21, hoch * 0.5), Vector2(0.17, hoch - 0.34), Vector2(0.21, hoch - 0.3), Vector2(0.18, hoch - 0.24), Vector2(0.27, hoch - 0.13)], 10, [GRAU[1], GRAU[2], c.darkened(0.12), c, c, GRAU[2], GRAU[1], GRAU[2]])
		_block(Vector3(-0.3, hoch - 0.14, -0.1), Vector3(0.3, hoch, 0.29), GRAU[1], GRAU[2], 0.02)
	f.lage = t
	_balken_grob(Vector3(stellen[0] - 0.4, hoch + 0.1, 0.12), Vector3(stellen[-1] + 0.4, hoch + 0.1, 0.12), 0.26, 0.2)
	f.lage = Transform3D.IDENTITY


## Gemauerter Durchgang: Laibung aus Stein und Balken unter der Decke. za..zb in Bildpunkten, er läuft entlang x
func _durchgang(x0: float, x1: float, za: float, zb: float, y: float) -> void:
	var a := _p(x0, za)
	var b := _p(x1, zb)
	var l := (b.x - a.x) * 0.5
	f.lage = Transform3D(Basis.IDENTITY, Vector3(a.x + l, 0, a.z))
	_steinwand(-l + 0.2, l - 0.2, -0.1, y, 0.2, [])
	f.lage = Transform3D(Basis(Vector3.UP, PI), Vector3(a.x + l, 0, b.z))
	_steinwand(-l + 0.2, l - 0.2, -0.1, y, 0.2, [])
	f.lage = Transform3D.IDENTITY
	_glatt("matt", Vector3(a.x + 0.2, y, a.z - 0.1), Vector3(b.x - 0.2, y + 0.2, b.z + 0.1), GRAUHOLZ.darkened(0.25), GRAUHOLZ.darkened(0.25))
	var n := maxi(2, roundi(l * 2.0 / 1.1))
	for k in n:
		var x := lerpf(a.x + 0.6, b.x - 0.6, k / (n - 1.0))
		_balken_grob(Vector3(x, y - 0.07, a.z), Vector3(x, y - 0.07, b.z), 0.2, 0.2)
	_decke(Vector3(a.x, y, a.z), Vector3(b.x, y + 0.2, b.z))


func _mitte_z(z0: float, z1: float, za: float, zb: float) -> float:
	return ((za + zb) - (z0 + z1)) * 0.5 / MASS


func _westhaus() -> void:
	var putz := PUTZE[0]
	_ton = WARM
	var F := OG - 0.3
	f.lage = Transform3D.IDENTITY
	# Kerne im Erdgeschoss
	for q: Array in [[704, 823, 652, 943], [609, 823, 1034, 1102], [704, 823, 1106, 1153], [704, 738, 532, 578]]:
		_glatt("putz", _p(q[0], q[2]) + Vector3(0.1, 0, 0.1), _p(q[1], q[3], F) - Vector3(0.1, 0, 0.1), putz, putz)
	_durchgang(700, 827, 580, 650, F)
	_durchgang(605, 827, 950, 1032, F)
	# Rückseite der Durchgangswand an der Nordtreppe und Schluss zwischen Kern und Dielen an der Südtreppe
	var zufall := f.wuerfel.state
	f.lage = Transform3D(Basis(Vector3.UP, PI), _p(783, 578.4))
	_steinwand(_p(741, 0).x - _p(783, 0).x, _p(825, 0).x - _p(783, 0).x, -0.1, OG - 0.02, 0.1, [])
	f.lage = Transform3D.IDENTITY
	f.wuerfel.state = zufall
	_glatt("putz", _p(609, 1099, F - 0.03), _p(823, 1102.6, OG - 0.095), putz, putz)
	_glatt("putz", _p(609, 1102.6, F - 0.03), _p(823, 1105.8, OG - 0.03), putz, putz)
	# Außenwände: unten Stein, oben Putz
	var o := {"nr": 0, "putz": 0, "laden": 0}
	var tor := func(m: float, b: float) -> Array: return [m, b, -0.2, F - 0.05, 1.0, "tor"]
	for w: Array in [  # von, bis (in Laufrichtung, außen rechts davon gesehen), Öffnungen, Tore, Fenster
		[_p(700, 528), _p(700, 945), [[_mitte_z(528, 945, 580, 650), 3.4]], [], [-4.0, 8.0], 0.0],
		[_p(605, 945), _p(605, 1104), [[_mitte_z(945, 1104, 950, 1032), 3.98]], [], [-1.6, 2.2], 0.0],
		[_p(700, 1157), _p(827, 1157), [], [], [-1.6, 1.4], 0.0],
		[_p(827, 1157), _p(827, 578), [[-_mitte_z(578, 1157, 950, 1032), 3.98], [-_mitte_z(578, 1157, 580, 650), 3.4]], [1.6, 7.2], [-12.0, -9.0, -6.4, -2.0, 1.2, 4.5, 9.6], 0.0]]:
		var a: Vector3 = w[0]
		var b: Vector3 = w[1]
		var d := (b - a).normalized()
		var t := Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), (a + b) * 0.5)
		var l := a.distance_to(b) * 0.5
		var offen: Array = w[2].map(func(q: Array) -> Array: return tor.call(q[0], q[1]))
		f.lage = t
		_steinwand(-l, l, -0.1, OG - 0.05, 0.28, offen)
		for q: Array in offen:
			f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.14))
			_steinbogen(q, 0.0, 0.28, 0.34)
		for x: float in w[3]:
			f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.08))
			_blindtor(x, 1.3, 2.15, LADEN_[0].darkened(0.1))
		f.lage = t  # Gesims zwischen den Geschossen
		var x := -l - 0.05
		while x < l:
			var g := minf(f.z(0.8, 1.3), l + 0.05 - x)
			if l + 0.05 - x - g < 0.4:
				g = l + 0.05 - x
			f.quader("matt", Vector3(x + 0.004, OG - 0.12, -0.2), Vector3(x + g - 0.004, OG + 0.1, 0.09), GRAU[1], GRAU[2], 0.01, 0.035)
			x += g
		# Obergeschoss, von beiden Seiten zu sehen
		var ost := a.x > _p(820, 0).x and b.z < a.z
		var echt := [[-(_p(0, 737.5).z - (a.z + b.z) * 0.5), 1.2, OG + 0.95, OG + 2.0, 0.0, "fenster"]] if ost else []
		f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.14))
		_lochwand(-l, l, OG - 0.05, 5.72, 0.2, echt, putz.darkened(0.05), putz, Color("fbe3b8"))
		for q: Array in echt:
			_fenster(q, 0.24, LADEN_[0])
		for u: float in w[4]:
			if echt.any(func(q: Array) -> bool: return absf(q[0] - u) < 1.4):
				continue
			f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.14))
			_thermenfenster(u, OG + 0.75, 0.86)
	# Ranken am ganzen Haus
	for q: Array in [[Transform3D(Basis(Vector3.UP, PI * 0.5), _p(827, 1002.5)), [[-_p(0, 700).z, 0], [-_p(0, 880).z, 1], [-_p(0, 1090).z, 0], [-_p(0, 800).z, 0]]], [Transform3D(Basis(Vector3.UP, -PI * 0.5), _p(700, 1002.5)), [[_p(0, 700).z, 3], [_p(0, 740).z, 0]]]]:
		f.lage = q[0]
		for u: Array in q[1]:
			var x: float = u[0]
			var farbe: Array = [EFEU, ROT, FLIEDER, WEISS][u[1]]
			_ranke([Vector3(x, 0, 0), Vector3(x + 0.15, 1.4, 0), Vector3(x - 0.2, 2.9, 0.05), Vector3(x + 0.3, 4.2, 0), Vector3(x + 1.3, 5.3, 0)], 0.42, farbe, 8.0)
	# Nordwand oben, Trennwände und Wände der Treppen
	for w: Array in [[703, 827, 526, 526, []], [605, 827, 947.5, 947.5, [[803.5, 1.4]]], [605, 827, 1104.5, 1104.5, [[803.5, 1.4]]]]:
		var a := _p(w[0], w[2])
		var b := _p(w[1], w[3])
		var l := (b.x - a.x) * 0.5
		f.lage = Transform3D(Basis.IDENTITY, (a + b) * 0.5)
		var loch: Array = w[4].map(func(q: Array) -> Array: return [_p(q[0], 0).x - (a.x + l), q[1], OG - 0.2, OG + 2.2, 0.7, "tor"])
		_lochwand(-l, l, OG - 0.05, 5.7, 0.2, loch, Color("fbe3b8"), Color("fbe3b8"), Color("fbe3b8"))
		for q: Array in loch:
			q[2] = OG
			_steinbogen(q, OG, 0.2, 0.2)
	f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), _p(700.5, 1131.5))  # Tür über der Westtreppe
	_lochwand(-1.25, 1.25, OG - 0.05, 5.7, 0.22, [[0.0, 1.42, OG - 0.2, OG + 2.2, 0.7, "tor"]], putz, putz, Color("fbe3b8"))
	_steinbogen([0.0, 1.42, OG, OG + 2.2, 0.7, "tor"], OG, 0.24, 0.24)
	f.lage = Transform3D.IDENTITY
	_glatt("putz", _p(740, 580, OG), _p(824, 626, 5.7), Color("fbe3b8"), Color("fbe3b8"))
	# Dielen und Decken
	for q: Array in [[703, 740, 528, 578], [703, 824, 578, 945], [608, 824, 950, 1102], [703, 824, 1107, 1154], [788, 820, 944, 951], [788, 820, 1101, 1108]]:
		var a := _p(q[0], q[2], OG - 0.09)
		var b := _p(q[1], q[3], OG + (0.018 if q[0] == 788 else 0.0))  # Schwellen liegen etwas höher als die Dielen
		var n := maxi(1, roundi((b.z - a.z) / 0.36))
		for k in n:
			var c := GRAUHOLZ.lerp(HONIG, f.z(0, 0.8)).darkened(f.z(0, 0.12))
			_block(Vector3(a.x, a.y, lerpf(a.z, b.z, float(k) / n) + 0.005), Vector3(b.x, b.y + f.z(-0.006, 0.01), lerpf(a.z, b.z, float(k + 1) / n) - 0.005), c, c.lightened(0.1), 0.01)
	for q: Array in [[700, 827, 524, 945], [605, 827, 945, 1105], [700, 827, 1105, 1157]]:
		var a := _p(q[0], q[2], 5.6)
		var b := _p(q[1], q[3], 5.8)
		_glatt("matt", a + Vector3(0.1, 0.02, 0.03), b - Vector3(0.1, 0.02, 0.03), GRAUHOLZ, GRAUHOLZ)
		_decke(a, b)
		var n := maxi(2, roundi((b.z - a.z) / 1.6))
		for k in n:
			var z := lerpf(a.z + 0.4, b.z - 0.4, k / (n - 1.0))
			_balken_grob(Vector3(a.x + 0.15, 5.53, z), Vector3(b.x - 0.15, 5.53, z), 0.2, 0.2)
	_teppich(_p(745, 870, OG + 0.01), 3.0, 1.5, 0.1, Color("7d9b84"))
	_teppich(_p(770, 1075, OG + 0.01), 2.4, 1.3, -0.06, Color("a8705a"))
	for q: Array in [[745, 720], [745, 860], [780, 1030], [640, 1030], [760, 1130]]:
		_haengelampe(_p(q[0], q[1], OG + 1.62), 0.7)
	# Waffen und Nischen an den Innenwänden
	for q: Array in [[704, 660, 1], [704, 800, 1], [823, 680, -1], [823, 850, -1], [609, 1010, 1], [823, 1050, -1]]:
		f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5 * q[2]), _p(q[0], q[1], OG) + Vector3(0.1 * q[2], 0, 0))
		_schild(Vector3(0, 1.45, 0.02), 0.42, _nr)
		_speer(Vector3(-0.85, 0.02, 0.12), Vector3(-0.8, 1.95, 0.03))
		_speer(Vector3(0.8, 0.02, 0.12), Vector3(0.86, 1.9, 0.03))
		_nr += 1
	f.lage = Transform3D.IDENTITY
	# Dächer
	_hausdach(_p(700, 524, 0), _p(827, 942, 5.8), "z", 2.2, putz)
	_flachdach(_p(605, 942, 0), _p(827, 1104, 5.85))
	_kuppel(_p(716, 1025, 5.95), 3.6, 3.0, true)
	f.lage = Transform3D.IDENTITY
	_pultdach(_p(698, 0).x, _p(829, 0).x, _p(0, 1104).z, _p(0, 1160).z, 5.45, 0.8, 5)
	# Treppen
	_ton = WARM
	for i in karte.fest:
		if karte.arten[i] == "treppe":
			var a := karte.von[i]
			var b := karte.bis[i]
			if b.y < 0.2:
				b.y = 0.12
			_glatt("matt", a + Vector3(0, 0, 0.02), b - Vector3(0, 0.1, 0.02), WARM[0], WARM[0])
			for k in 2:
				f.stein("matt", Vector3(a.x - 0.03, b.y - 0.17, lerpf(a.z, b.z, k * 0.5) + 0.004), Vector3(b.x + 0.03, b.y, lerpf(a.z, b.z, (k + 1) * 0.5) - 0.004), WARM[1].lerp(GRAU[1], f.z(0, 0.8)), WARM[2], 0.012, 2, 0.03)


# --- Bewachsene Mauerblöcke ---

## punkte in Bildpunkten, offen: Kanten ohne Wand (Nummern)
func _bastion(punkte: Array, h: float, ohne: Array = [], ton := GRAU, tiefer := 0.16) -> void:
	var poly := PackedVector2Array(punkte.map(func(q: Array) -> Vector2: return Vector2(_p(q[0], 0).x, _p(0, q[1]).z)))
	var fl := 0.0
	for k in poly.size():
		fl += poly[k].cross(poly[(k + 1) % poly.size()])
	var n := poly.size()
	_ton = ton
	for k in n:
		if k in ohne:
			continue
		var a := poly[k]
		var b := poly[(k + 1) % n]
		if fl > 0.0:  # außen liegt immer rechts von +x aus gesehen bei +z
			var c := a
			a = b
			b = c
		var d := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
		var l := a.distance_to(b)
		f.lage = Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), Vector3(a.x, 0, a.y))
		_steinwand(0, l, -0.1, h - 0.12, 0.35, [])
		# In einspringenden Ecken reicht die Rückwand etwas weiter, sonst blitzt dort das Gras durch
		var vor := poly[(k - 1 + n) % n]
		var danach := poly[(k + 2) % n]
		var links := (poly[(k + 1) % n] - poly[k]).cross(danach - poly[(k + 1) % n]) * fl < 0.0
		var rechts := (poly[k] - vor).cross(poly[(k + 1) % n] - poly[k]) * fl < 0.0
		var u0 := -0.08 if (links if fl > 0.0 else rechts) else 0.0
		var u1 := l + (0.08 if (rechts if fl > 0.0 else links) else 0.0)
		f.platt("matt", PackedVector3Array([Vector3(u0, -0.1, -0.046), Vector3(u1, -0.1, -0.046), Vector3(u1, h - 0.13, -0.046), Vector3(u0, h - 0.13, -0.046)]), Vector3.BACK, ton[0].darkened(0.12))
		var x := -0.04
		while x < l:
			var g := minf(f.z(0.8, 1.5), l + 0.04 - x)
			if l + 0.04 - x - g < 0.45:
				g = l + 0.04 - x
			f.quader("matt", Vector3(x + 0.005, h - 0.14, -0.42), Vector3(x + g - 0.005, h + 0.02 + f.z(-0.01, 0.01), 0.07), ton[1].lerp(ton[2], f.z(0, 0.4)), ton[2], 0.015, 0.035)
			x += g
		if l > 2.2:
			var zahl := maxi(1, roundi(l / 3.4))
			for i in zahl:
				var u := l * (i + 0.5) / zahl + f.z(-0.6, 0.6)
				var farbe: Array = [EFEU, EFEU, ROT, EFEU, WEISS, FLIEDER][(_nr + i) % 6]
				if (i + _nr) % 2 == 0:  # hängt herab
					_ranke([Vector3(maxf(u - 1.1, 0.3), h - 0.02, 0), Vector3(u, h - 0.1, 0), Vector3(minf(u + 1.0, l - 0.3), h - 0.05, 0)], 0.34, farbe, 8.0, false)
					_ranke([Vector3(u, h - 0.2, 0), Vector3(u + 0.15, h * 0.55, 0)], 0.3, farbe, 9.0, false)
				else:
					_ranke([Vector3(u, 0, 0), Vector3(u + 0.2, h * 0.4, 0), Vector3(u - 0.1, h * 0.75, 0), Vector3(minf(u + 0.8, l - 0.3), h, 0)], 0.36, farbe, 8.0)
	_nr += 1
	f.lage = Transform3D.IDENTITY
	var i3 := Geometry2D.triangulate_polygon(poly)
	var gruen := Color("e3cf98", 1.0)
	for k in i3.size() / 3:
		var q := [poly[i3[k * 3]], poly[i3[k * 3 + 1]], poly[i3[k * 3 + 2]]].map(func(v: Vector2) -> Vector3: return Vector3(v.x, h - tiefer, v.y))
		f.tri("boden", q[0], q[1], q[2], Vector3.UP, Vector3.UP, Vector3.UP, gruen, gruen, gruen)
	var r := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		r = r.expand(v)
	for k in int(minf(absf(fl) * 0.5 * 2.6, 150.0)):
		var v := Vector2(f.z(r.position.x, r.end.x), f.z(r.position.y, r.end.y))
		if Geometry2D.is_point_in_polygon(v, poly):
			if k % 7 == 0:
				_blume(Vector3(v.x, h - tiefer, v.y), f.z(0.2, 0.34), [WEISS[1], Color("ffd84a"), ROT[1], FLIEDER[1]][wuerfel(4)])
			else:
				f.grasbueschel("blatt", Vector3(v.x, h - tiefer - 0.02, v.y), 8, f.z(0.2, 0.45), 0.2, MOOS[0], MOOS[1])


# --- Übungsschiff am Kran ---

func _wanne_am_kran() -> void:
	var a := _p(1013, 1197)
	var b := _p(1078, 1265, 5.0)
	_ton = GRAU
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = q[0]
		_steinwand(-l, l, -0.1, 4.95, 0.3, [])
		if s != 3:
			f.lage = q[0] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.08))
			_blindtor(0.0, 1.2, 2.05, LADEN_[s]) if s != 2 else null
			f.lage = q[0]
			_schild(Vector3(0, 3.5, 0.03), 0.55, s * 3)
	_flachdach(a, b)
	var z := _p(0, 1231.5).z
	var x0 := _p(880, 0).x
	for s: float in [-0.75, 0.75]:
		_balken_grob(Vector3(a.x + 0.9, 5.15, z + s), Vector3(x0 + 0.4, 6.0, z + s * 0.75), 0.28, 0.34, 0.04)
		_balken_grob(Vector3(a.x + 0.05, 3.2, z + s * 1.25), Vector3(a.x - 2.5, 5.5, z + s * 0.9), 0.2, 0.22)
	for k in 4:
		var x := lerpf(a.x - 0.6, x0 + 0.6, k / 3.0)
		_balken_grob(Vector3(x, 5.6 + 0.12 * k, z - 1.05), Vector3(x, 5.6 + 0.12 * k, z + 1.05), 0.17, 0.17)
	var mx := _p(945.5, 0).x
	for x: float in [mx - 1.9, mx + 1.9]:
		for s: float in [-1.0, 1.0]:
			f.rohr("matt", [Vector3(x, 5.85, z + s * 0.72), Vector3(x + 0.04, 4.3, z + s * 1.06), Vector3(x, 3.2, z + s * 0.92), Vector3(x, 2.46, z + s * 0.3), Vector3(x, 2.44, z)], [0.045, 0.045, 0.045, 0.045, 0.045], 6, SEIL.darkened(0.1), SEIL)
	_wanne(Vector3(mx, 2.5, z), 3.25, 1.0, 1.7)


## Große Badewanne aus grünem Marmor mit geriffeltem Bauch und Ringen, wie sie in den Caracalla-Thermen standen
func _wanne(o: Vector3, l: float, b: float, h: float) -> void:
	f.lage = Transform3D(Basis.IDENTITY, o)
	var n := 56
	var stein := [Color("5f8f80"), Color("7fae9a"), Color("a9cdb8")]
	# [Größe, Höhe, Farbe]
	var profil := [[0.62, 0.0, 0], [0.7, 0.06, 0], [0.74, 0.12, 1], [0.86, 0.34, 0], [0.95, 0.62, 1], [0.98, 0.86, 1], [0.95, 0.9, 2], [1.0, 0.95, 2], [1.0, 1.0, 2], [0.9, 1.0, 2], [0.86, 0.9, 0], [0.8, 0.88, 3]]
	var punkt := func(i: int, k: int) -> Vector3:
		var w := TAU * i / n
		var g: float = profil[k][0]
		if k in [3, 4] and i % 2:
			g -= 0.025
		var c := cos(w)
		var s := sin(w)
		return Vector3(signf(c) * pow(absf(c), 0.55) * (l - (1.0 - g) * b * 1.6), profil[k][1] * h, signf(s) * pow(absf(s), 0.75) * b * g)
	for k in profil.size() - 1:
		for i in n:
			var q := [punkt.call(i, k), punkt.call(i + 1, k), punkt.call(i + 1, k + 1), punkt.call(i, k + 1)]
			var c: Color = NASS[1] if profil[k][2] == 3 else stein[profil[k][2]].darkened(0.06 if i % 2 else 0.0)
			var nn: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			if k < 8 and nn.dot(q[0] - Vector3(0, h * 0.5, 0)) < 0.0 or k == 8 and nn.y < 0.0 or k > 8 and nn.dot(q[0] - Vector3(0, h, 0)) > 0.0:
				nn = -nn
			f.platt("matt", PackedVector3Array(q), nn, c)
	for i in n:
		f.tri("matt", punkt.call(i, 11), punkt.call(i + 1, 11), Vector3(0, 0.88 * h, 0), Vector3.UP, Vector3.UP, Vector3.UP, NASS[1], NASS[1], NASS[2])
		f.tri("matt", punkt.call(i, 0), punkt.call(i + 1, 0), Vector3.ZERO, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, stein[0], stein[0], stein[0])
	for s: float in [-1.0, 1.0]:
		for x: float in [-1.5, 1.5]:
			_knolle(Vector3(x, h * 0.8, s * b * 0.98), 0.14, stein[2])
			f.rohr("matt", range(11).map(func(k: int) -> Vector3: return Vector3(x + cos(TAU * k / 10.0) * 0.19, h * 0.62 + sin(TAU * k / 10.0) * 0.19, s * (b * 0.99 + 0.03))), range(11).map(func(_k: int) -> float: return 0.035), 6, stein[1], stein[2])
	f.lage = Transform3D.IDENTITY


# --- Alles zusammen ---

func _umgebung() -> void:
	f.lage = Transform3D.IDENTITY
	_westhaus()
	# Bastionen mit Gärten
	_bastion([[518, 885], [590, 885], [697, 770], [697, 942], [518, 942]], 3.6, [2])
	_bastion([[660, 1158], [755, 1158], [660, 1250]], 3.0, [0, 2], WARM)
	_bastion([[1536, 1005], [1565, 1005], [1565, 1068], [1536, 1068]], 3.4, [2], WARM)
	_bastion([[1262, 1098], [1352, 1098], [1352, 1146], [1262, 1146]], 3.4, [1], GRAU)
	_bastion([[990, 1088], [1037, 1088], [1037, 1115], [990, 1115]], 2.6, [1], WARM)
	_bastion([[613, 1435], [668, 1435], [668, 1477], [613, 1477]], 3.6, [2], WARM)
	# Häuser
	_schulhaus([613, 660, 1158, 1363], 3.6, {"nr": 1, "stein": 1.2, "dach": "flach", "tore": {1: [-3.4], 3: [3.6]}, "seiten": [0, 1, 3], "putz": 1})
	_schulhaus([1037, 1163, 845, 940], 3.3, {"nr": 3, "y0": 2.6, "stein": 0.7, "dach": "flach", "fenster": 1.35, "putz": 3, "ranke": false})
	_schulhaus([1037, 1174, 1031, 1156], 5.9, {"nr": 5, "stein": 3.0, "dach": "flach", "fenster": 3.95, "tore": {1: [0.9], 3: [1.6], 0: [-1.4]}, "putz": 2})
	# Kammern im langen Flügel mit Durchgang
	var mz := _mitte_z(1156, 1477, 1356, 1437)
	_schulhaus([1120, 1174, 1156, 1477], 4.2, {"nr": 6, "stein": 3.4, "dach": "z", "hoch": 1.1, "hohl": true, "putz": 4, "laden": 2, "seiten": [1, 3], "ecken": false,
		"offen": {3: [[mz, 3.92, -0.2, 3.1, 1.1, "tor"]], 1: [[-mz, 3.92, -0.2, 3.1, 1.1, "tor"]]}, "tore": {3: [-6.2, -3.7, -1.2], 1: [6.2, 3.7, 1.2]}})
	f.lage = Transform3D.IDENTITY
	_glatt("putz", _p(1123, 1158), _p(1171, 1354, 4.18), PUTZE[4], PUTZE[4])
	_glatt("putz", _p(1123, 1439), _p(1171, 1477, 4.18), PUTZE[4], PUTZE[4])
	_glatt("putz", _p(1124, 1354, 3.35), _p(1170, 1439, 4.16), PUTZE[4], PUTZE[4])
	_durchgang(1120, 1174, 1356, 1437, 3.15)
	# Osthaus
	mz = _mitte_z(586, 970, 586, 698)
	_schulhaus([1290, 1384, 586, 970], 4.7, {"nr": 7, "stein": 3.4, "dach": "z", "hoch": 1.9, "hohl": true, "putz": 1, "laden": 3, "seiten": [0, 1, 3],
		"offen": {3: [[mz, 5.2, -0.2, 3.3, 1.2, "tor"]], 1: [[-mz, 5.2, -0.2, 3.3, 1.2, "tor"]]}, "tore": {3: [-1.6, 7.6], 1: [0.4, -2.6, -7.0], 0: [0.0]}})
	f.lage = Transform3D.IDENTITY
	_glatt("putz", _p(1293, 701), _p(1381, 967, 4.68), PUTZE[1], PUTZE[1])
	_glatt("putz", _p(1294, 588, 3.6), _p(1380, 700, 4.66), PUTZE[1], PUTZE[1])
	_durchgang(1290, 1384, 588, 698, 3.4)
	_schulhaus([1352, 1565, 1068, 1146], 4.4, {"nr": 8, "stein": 1.3, "dach": "flach", "tore": {2: [-3.4, 0.0, 3.4], 1: [0.4]}, "fenster": 2.75, "putz": 2, "laden": 1, "seiten": [0, 1, 2, 3]})
	var ost := Basis(Vector3.UP, PI * 0.5)
	var west := Basis(Vector3.UP, -PI * 0.5)
	_halbsaeulen(Transform3D(ost, _p(1384, 1002.5)), [748.0, 798.0, 895.0, 945.0].map(func(z: float) -> float: return -_p(0, z).z), 3.25)
	_halbsaeulen(Transform3D(west, _p(700, 1002.5)), [676.0, 716.0, 752.0].map(func(z: float) -> float: return _p(0, z).z), 2.95)
	_halbsaeulen(Transform3D(west, _p(1120, 1002.5)), [1270.0, 1322.0].map(func(z: float) -> float: return _p(0, z).z), 3.2)
	_halbsaeulen(Transform3D(ost, _p(1174, 1002.5)), [1180.0, 1232.0, 1284.0, 1336.0].map(func(z: float) -> float: return -_p(0, z).z), 3.2)
	_schulhaus([1348, 1514, 1374, 1477], 3.1, {"nr": 4, "stein": 1.1, "dach": "flach", "tore": {2: [-2.6, 0.0, 2.6]}, "putz": 1, "seiten": [1, 2, 3]})
	_kuppel(_p(1106, 1093, 5.95), 2.7, 2.3, false)
	_gewoelbe()
	_saeulengang()
	_wasserleitung(1186, [[538, 0.0], [602, 2.6], [775, 0.0], [872, 2.6], [1081, 0.0], [1206, 0.0], [1310, 0.0], [1457, 0.0]], 640, 712)
	_wasserleitung(765, [[1166, 3.2], [1300, 0.0], [1467, 0.0]], 0, 0)
	_startplaetze()
	_als_relief(_trittsteine)
	_ueberwuchs()
	_wanne_am_kran()
	_ruinenbalken()
	_schwitzraeume()
	_rand()
	_markisen()
	_als_relief(_boden_belag)
	_als_relief(_schwitzboeden)
	_bewuchs()
	_als_relief(_becken)
	_als_relief(_rinnen)
	_als_relief(_ufer)
	_wasserspiele()
	_landschaft_rund()
	_siebe()


## Offene Balken über Waffenkammer und Schmiede, von Wein überwachsen
func _ruinenbalken() -> void:
	f.lage = Transform3D.IDENTITY
	for k in 9:
		var x := _p(lerpf(1300, 1577, k / 8.0), 0).x
		_balken_grob(Vector3(x, 3.28, _p(0, 1144).z), Vector3(x + f.z(-0.1, 0.1), 3.28, _p(0, 1272).z), 0.16, 0.2, 0.03)
	for z: float in [1180, 1225]:
		_balken_grob(_p(1280, z, 3.44), _p(1597, z + 3, 3.44), 0.13, 0.14, 0.02)
	for q: Array in [[1310, 1260], [1345, 1235], [1330, 1262], [1290, 1240], [1575, 1160], [1560, 1190], [1585, 1175]]:
		f.krone("blatt", _p(q[0], q[1], 3.5), Vector3(0.75, 0.22, 0.75), 40, 0.32, EFEU[0], EFEU[1], 0.6, true)
	for q: Array in [[Transform3D(Basis.IDENTITY, _p(1285, 1270)), [1.0, 5.9, 12.4], 1], [Transform3D(Basis(Vector3.UP, -PI * 0.5), _p(1285, 1146)), [0.5, 4.8], 0], [Transform3D(Basis(Vector3.UP, PI * 0.5), _p(1592, 1270)), [1.0, 5.5], 3]]:
		f.lage = q[0]
		for k in q[1].size():
			var u: float = q[1][k]
			_ranke([Vector3(u, 0, 0), Vector3(u + 0.2, 1.4, 0), Vector3(u - 0.1, 2.5, 0), Vector3(u + 0.8, 3.15, 0)], 0.4, [EFEU, ROT, FLIEDER, WEISS][(k + q[2]) % 4], 9.0)
	# Fenster und Türen sind mit Steinen gefasst
	f.lage = Transform3D.IDENTITY


## Rand: Terrassen mit Gärten in den Ecken, dazwischen hohe Mauern mit Toren
func _rand() -> void:
	_bastion([[166, 520], [441, 520], [441, 556], [346, 687], [306, 687], [306, 777], [328, 777], [328, 837], [308, 837], [308, 873], [166, 917]], 4.0, [0, 10], WARM)
	_bastion([[1290, 520], [1884, 520], [1884, 936], [1758, 901], [1675, 901], [1675, 725], [1538, 586], [1290, 586]], 4.0, [0, 1], GRAU)
	_bastion([[166, 1125], [308, 1164], [308, 1484], [166, 1484]], 4.0, [2, 3], GRAU)
	_bastion([[1738, 1189], [1884, 1161], [1884, 1484], [1738, 1484]], 4.0, [1, 2], WARM)
	_rundbau(_p(222, 1335, 3.85), 3.7, 3.0, 3.4)
	_ruine(_p(1822, 1330, 3.4), -PI * 0.5, 1.5, 5.2, [[-2.6, 3.4, 5.0], [2.0, 3.4, 5.0]], 6.6, 3)
	_ruine(_p(1790, 640, 3.4), -PI * 0.25, 1.9, 5.6, [[-3.0, 3.6, 5.2], [1.6, 3.6, 5.2]], 7.2, 5)
	_ton = GRAU
	for w: Array in [[_p(441, 528), _p(1290, 528), []], [_p(1740, 1477), _p(306, 1477), []], [_p(174, 1130), _p(174, 912), [0.0]], [_p(1876, 930), _p(1876, 1168), [0.0]]]:
		var a: Vector3 = w[0]
		var b: Vector3 = w[1]
		var d := (b - a).normalized()
		var l := a.distance_to(b)
		var t := Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), a)
		f.lage = t
		_steinwand(0, l, -0.1, 3.05, 0.35, [])
		f.lage = t
		var n := maxi(2, roundi(l / 5.2))
		for k in n + 1:  # Strebepfeiler
			var x := clampf(l * k / n, 0.35, l - 0.35)
			for r in 7:
				f.set("weg", Vector3.FORWARD)
				f.stein("matt", Vector3(x - 0.32 + f.z(0, 0.03), r * 0.45 - 0.03, -0.2), Vector3(x + 0.32 - f.z(0, 0.03), r * 0.45 + 0.415, 0.09), GRAU[0].lerp(GRAU[1], f.z(0.1, 0.8)), GRAU[2], 0.03, 2, 0.03)
			f.set("weg", Vector3.ZERO)
			f.stein("matt", Vector3(x - 0.42, 3.12, -0.5), Vector3(x + 0.42, 3.34, 0.14), GRAU[1], GRAU[2], 0.02, 2, 0.04)
		f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.55))
		_abdeckung(0, l, 3.02, 0.72)
		f.lage = t
		if w[2]:  # das große Tor hinter dem Startplatz
			f.lage = t * Transform3D(Basis.IDENTITY, Vector3(l * 0.5, 0, -0.085))
			_blindtor(0.0, 3.4, 2.9, Color("7f6a50"))
			f.lage = t
			for s: float in [-1.0, 1.0]:
				_schild(Vector3(l * 0.5 + s * 2.7, 1.7, 0.04), 0.55, 1 if s > 0.0 else 3)
		else:
			for k in n:
				var x := l * (k + 0.5) / n
				var farbe: Array = [EFEU, WEISS, EFEU, ROT, EFEU, FLIEDER][k % 6]
				match k % 3:
					0:
						_ranke([Vector3(x - 1.4, 3.1, 0), Vector3(x, 3.15, 0), Vector3(x + 1.5, 3.1, 0)], 0.32, farbe, 8.0, false)
						_ranke([Vector3(x + 0.3, 2.9, 0), Vector3(x + 0.4, 1.4, 0)], 0.3, farbe, 9.0, false)
					1:
						_ranke([Vector3(x, 0, 0), Vector3(x + 0.2, 1.5, 0), Vector3(x - 0.3, 2.6, 0), Vector3(x + 1.0, 3.2, 0)], 0.36, farbe, 8.0)
					2:
						_schild(Vector3(x, 1.75, 0.04), 0.48, k)


func _markisen() -> void:
	for q: Array in [[Transform3D(Basis(Vector3.UP, PI * 0.5), _p(827, 868)), 0.0, 2.95, 3.0, 1.5, SALBEI], [Transform3D(Basis(Vector3.UP, -PI * 0.5), _p(1290, 866)), 0.0, 3.2, 0.0, 0.0, SALBEI],
			[Transform3D(Basis(Vector3.UP, PI * 0.5), _p(1384, 868)), 0.0, 3.1, 3.2, 1.5, Color("c9866a")], [Transform3D(Basis(Vector3.UP, PI * 0.5), _p(660, 1332)), 0.0, 3.15, 2.8, 1.4, Color("c9866a")], [Transform3D(Basis(Vector3.UP, -PI * 0.5), _p(1738, 1276)), 0.0, 3.0, 3.0, 1.4, SALBEI]]:
		if q[3] > 0.0:
			f.lage = q[0]
			_markise(q[1], q[2], q[3], q[4], q[5])
	f.lage = Transform3D.IDENTITY
	# Sonnensegel hoch über der mittleren Gasse
	for q: Array in [[_p(1174, 1050, 5.0), _p(1290, 905, 4.4), 2.2, Color("dcae90")]]:
		_sonnensegel(q[0], q[1], q[2], q[3])


## Tuch zwischen zwei Wänden, durchhängend, an vier Seilen
func _sonnensegel(a: Vector3, b: Vector3, breit: float, c: Color) -> void:
	var d := b - a
	var quer := Vector3(-d.z, 0, d.x).normalized()
	var p := func(i: int, k: int) -> Vector3:
		var u := lerpf(0.13, 0.87, i / 12.0)
		var v := (k / 6.0 - 0.5) * 2.0
		var schmal := 1.0 - 0.22 * sin(PI * i / 12.0)
		return a.lerp(b, u) + quer * v * breit * 0.5 * schmal - Vector3(0, 0.75 * sin(PI * i / 12.0) * (1.0 - 0.35 * v * v), 0)
	for i in 12:
		for k in 6:
			var q := [p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), p.call(i, k + 1)]
			var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			n = n if n.y > 0.0 else -n
			var ton := c.darkened(0.05 * (k % 2) + f.z(0, 0.03))
			f.platt("matt", PackedVector3Array(q), n, ton)
			f.platt("matt", PackedVector3Array(q.map(func(v: Vector3) -> Vector3: return v - Vector3(0, 0.015, 0))), -n, ton.darkened(0.08))
	for e: Array in [[0, a], [12, b]]:
		for k: int in [0, 6]:
			var o: Vector3 = p.call(e[0], k)
			f.rohr("matt", [o, (e[1] as Vector3) + quer * (k / 3.0 - 1.0) * breit * 0.62 + Vector3(0, 0.15, 0)], [0.024, 0.024], 5, SEIL, SEIL)


# --- Boden und Grün ---

const WEGE := [[[215, 1010], [330, 1010], [450, 1140], [520, 1100], [500, 1000], [600, 990], [827, 990], [905, 1080], [1000, 985], [1200, 985], [1440, 975], [1520, 890], [1640, 960], [1830, 1050]],
	[[230, 940], [380, 760], [480, 600], [700, 615], [890, 730], [1000, 680], [1280, 650], [1400, 640], [1600, 820], [1700, 960]], [[260, 1090], [370, 1250], [560, 1400], [700, 1390], [900, 1290], [1140, 1397], [1240, 1310], [1600, 1310], [1690, 1180], [1700, 1050]]]


## 0 = festgetretener Sand, 1 = Gras
static func _gruen(x: float, z: float) -> float:
	if _schwitzraum(x, z):
		return 0.0
	var q := Vector2(x, z)
	var weg := 99.0
	for w: Array in WEGE:
		for k in w.size() - 1:
			var a := _p(w[k][0], w[k][1])
			var b := _p(w[k + 1][0], w[k + 1][1])
			weg = minf(weg, q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(a.x, a.z), Vector2(b.x, b.z))))
	return clampf(smoothstep(0.7, 3.0, weg + 0.7 * sin(x * 0.9 + 1.0) * cos(z * 0.8)) * 0.85 + 0.2 * sin(x * 0.37 + 2.0) * cos(z * 0.43) + 0.05, 0.0, 1.0)


func _boden_belag() -> void:
	f.lage = Transform3D.IDENTITY
	for q: Array in [[829, 1036, 575, 1130, 0.7], [460, 827, 948, 1102, 0.8], [1175, 1560, 940, 1066, 0.72], [1037, 1290, 590, 750, 0.5], [1290, 1440, 588, 696, 0.62], [176, 440, 925, 1110, 0.8], [1600, 1874, 930, 1165, 0.8], [662, 1120, 1300, 1475, 0.3], [1120, 1345, 1270, 1475, 0.5], [700, 827, 580, 650, 0.9], [1174, 1284, 1104, 1270, 0.4]]:
		var p := Bruchpflaster.new(f)
		p.zelle = 0.62
		p.grund = false
		p.waechst = func(_o: Vector3) -> bool: return f.wuerfel.randf() < 0.45
		p.farbe = func(_o: Vector2) -> Color:
			var ton := Color("cdb592").lerp(Color("efdcb6"), f.z(0.0, 1.0))
			var los := f.wuerfel.randf()
			if los < 0.42:
				ton = Color("b4aea4").lerp(Color("ded8ca"), f.z(0.0, 0.9))
			elif los < 0.5:
				ton = ton.lerp(PLATTE_ROT, 0.35)
			elif los < 0.62:
				ton = ton.lerp(MOOS[0].lerp(MOOS[1], 0.4), f.z(0.15, 0.35))
			return ton.darkened(f.z(0, 0.08))
		var dichte: float = q[4]
		p.passt = func(e: Array) -> bool:
			var m: Vector2 = (e[0] + e[2]) * 0.5
			var w := 0.5 + 0.5 * sin(m.x * 0.8 + 1.3) * cos(m.y * 0.7 - 0.4) * 0.8 + 0.2 * sin(m.x * 2.1 + m.y * 1.7)
			return w < dichte + 0.12 and not _im_kreis(m, 0.9) and _leer(m.x, m.y, -0.35)
		p.lege(Vector2(_p(q[0], 0).x, _p(0, q[2]).z), Vector2(_p(q[1], 0).x, _p(0, q[3]).z))
	for q: Array in [_kreise[0], _kreise[1], _kreise[2], _kreise[4], _kreise[5]]:
		_rundbecken(_p(q[0], q[1]), q[2])


func _im_kreis(m: Vector2, r: float) -> bool:
	for q: Array in BECKEN:
		if m.x > _p(q[0], 0).x - r and m.x < _p(q[1], 0).x + r and m.y > _p(0, q[2]).z - r and m.y < _p(0, q[3]).z + r:
			return true
	for q: Array in RINNEN:
		var weit := minf(r, 0.3)
		if m.x > _p(q[0], 0).x - weit and m.x < _p(q[1], 0).x + weit and m.y > _p(0, q[2]).z - weit and m.y < _p(0, q[3]).z + weit:
			return true
	return _kreise.any(func(q: Array) -> bool: return q[2] > 0.0 and m.distance_to(Vector2(_p(q[0], 0).x, _p(0, q[1]).z)) < q[2] + r)


## Kampfkreis: heller, geharkter Sand in einem Ring aus flachen Steinen, bündig mit dem Boden
func _uebungsring(o: Vector3, r: float) -> void:
	var n := 40
	var sand := Color("f0dcae")
	for ring in 5:
		for k in n:
			var pk := func(kk: int, rr: int) -> Vector3:
				var w := TAU * kk / n
				return o + Vector3(cos(w), 0, sin(w)) * r * rr / 5.0 + Vector3(0, 0.012, 0)
			var c := sand.darkened(0.05 if ring % 2 else 0.0)
			var q := [pk.call(k, ring), pk.call(k + 1, ring), pk.call(k + 1, ring + 1), pk.call(k, ring + 1)]
			f.tri("matt", q[0], q[1], q[2], Vector3.UP, Vector3.UP, Vector3.UP, c, c, c)
			f.tri("matt", q[0], q[2], q[3], Vector3.UP, Vector3.UP, Vector3.UP, c, c, c)
	var zahl := roundi(TAU * (r + 0.2) / 0.62)
	for k in zahl:
		var w := TAU * k / zahl
		if not _leer(o.x + cos(w) * (r + 0.2), o.z + sin(w) * (r + 0.2), 0.0):
			continue
		f.lage = Transform3D(Basis(Vector3.UP, -w), o)
		f.stein("matt", Vector3(r - 0.02, -0.1, -0.295), Vector3(r + 0.4 + f.z(-0.04, 0.05), 0.026 + 0.004 * (k % 2), 0.295), GRAU[0].lerp(GRAU[1], f.z(0.2, 1.0)), GRAU[2], 0.015, 2, 0.02)
	f.lage = Transform3D.IDENTITY


func _leer(x: float, z: float, r: float) -> bool:
	if absf(x) > 41.3 - r or absf(z) > 23.0 - r:
		return false
	for i in karte.fest:
		if karte.von[i].y > 0.5 or karte.arten[i] == "luft" or x < karte.von[i].x - r or x > karte.bis[i].x + r or z < karte.von[i].z - r or z > karte.bis[i].z + r:
			continue
		if karte.winkel[i] == 0.0:
			return false
		var m := (karte.kern_von[i] + karte.kern_bis[i]) * 0.5
		var q := _ort(m, karte.winkel[i]).affine_inverse() * Vector3(x, m.y, z)
		var h := (karte.kern_bis[i] - karte.kern_von[i]) * 0.5
		if absf(q.x) < h.x + r and absf(q.z) < h.z + r:
			return false
	return true


func _waechst(o: Vector3) -> bool:
	return absf(o.x) < 41.2 and absf(o.z) < 22.9 and not _schwitzraum(o.x, o.z) and not _im_kreis(Vector2(o.x, o.z), 0.1)


func _bewuchs() -> void:
	f.lage = Transform3D.IDENTITY
	_saum(["zu", "mauer", "gitterwand", "ruinenwand", "terrasse", "trog", "sockel", "zisterne", "brunnenwand", "marmor", "steinbank"], [Color("5f8a38"), Color("bcd058"), Color("5f9440")], WEISS[1], 0.5)
	for k in 6000:
		var x := f.z(-41, 41)
		var z := f.z(-22.8, 22.8)
		if _gruen(x, z) < 0.62 + f.z(0, 0.25) or _im_kreis(Vector2(x, z), 0.5) or not _leer(x, z, 0.12):
			continue
		if k % 8 == 0:
			_blume(Vector3(x, 0, z), f.z(0.14, 0.28), [WEISS[1], Color("ffd84a"), ROT[1], FLIEDER[1]][wuerfel(4)])
		else:
			f.grasbueschel("blatt", Vector3(x, -0.01, z), 7, f.z(0.12, 0.36), 0.18, MOOS[0], MOOS[1])
	# Büsche in Ecken, in denen niemand läuft
	for q: Array in [[455, 545, 0.6, 1], [690, 566, 0.45, 0], [1278, 540, 0.65, 2], [840, 1165, 0.5, 1], [1185, 1465, 0.6, 0], [1335, 1465, 0.55, 2], [1525, 1465, 0.6, 1], [320, 1465, 0.6, 2], [600, 1465, 0.5, 0], [1725, 1200, 0.5, 0], [1395, 895, 0.45, 1], [1660, 893, 0.55, 2], [320, 1150, 0.4, 1], [505, 873, 0.5, 2], [1107, 1168, 0.45, 1], [1728, 1465, 0.55, 0], [1110, 1465, 0.4, 2], [682, 1462, 0.0, 0]]:
		if q[2] > 0.0:
			_busch(_p(q[0], q[1]), q[2], [ROT[1], WEISS[1], FLIEDER[1]][q[3]])
	# Bäume auf den Terrassen
	for q: Array in [[230, 580, 4, 1.0], [300, 720, 4, 0.75], [1480, 548, 4, 0.7], [1800, 800, 4, 1.0], [640, 900, 3.6, 0.55], [1700, 690, 4, 0.0], [232, 1160, 4, 0.7]]:
		if q[3] > 0.0:
			_baum_rund(f, _p(q[0], q[1], q[2] - 0.2), q[3])
	for q: Array in [[395, 540, 4, 6.5], [350, 640, 4, 5.4], [215, 860, 4, 7.0], [190, 700, 4, 8.0], [1400, 550, 4, 6.0], [1560, 560, 4, 7.4], [1700, 840, 4, 6.6], [1745, 885, 4, 5.4], [1860, 880, 4, 7.6], [560, 915, 3.6, 4.6], [675, 840, 3.6, 4.2], [680, 1178, 3.0, 4.0], [1812, 1188, 4, 6.0], [1328, 1122, 3.4, 3.4], [640, 1456, 3.6, 3.8]]:
		_baum_spitz(f, _p(q[0], q[1], q[2] - 0.2), q[3])


static func hoehe(x: float, z: float) -> float:
	var d := Vector2(maxf(absf(x) - 43.0, 0.0), maxf(absf(z) - 24.5, 0.0)).length()
	return smoothstep(0.0, 120.0, d) * (12.0 + 5.0 * sin(x * 0.041 + 1.0) + 4.0 * cos(z * 0.047 + x * 0.018)) + 0.7 * sin(x * 0.19) * sin(z * 0.16) * smoothstep(0.0, 14.0, d) - 0.15


## Gipfel rundum: [x, z, Höhe, Halbmesser des Fußes, Drehung der Grate]. Zur Sonne hin liegt ein tiefer Sattel, sonst stünde sie hinter dem Berg.
static var _gipfel := []


static func _setze_gipfel() -> void:
	var w := RandomNumberGenerator.new()
	w.seed = 11
	for reihe in 2:
		var n: int = [15, 13][reihe]
		for i in n:
			var a := TAU * (i + 0.5 * reihe + w.randf_range(-0.22, 0.22)) / n
			var weit: float = [82.0, 142.0][reihe] + w.randf_range(-9.0, 9.0)
			var o := Vector2(cos(a) * (43.0 + weit), sin(a) * (27.0 + weit))
			var satt := smoothstep(0.16, 0.62, absf(o.angle_to(Vector2(-0.47, 0.88))))
			var h: float = [w.randf_range(56.0, 88.0), w.randf_range(104.0, 138.0)][reihe] * lerpf(0.36, 1.0, satt)
			_gipfel.append([o.x, o.y, h, h * w.randf_range(0.66, 0.82), w.randf() * TAU])


## Höhe der Berge: jeder Gipfel fällt mit Graten und Rinnen ab, der höchste an einer Stelle gilt
static func berg(x: float, z: float) -> float:
	if _gipfel.is_empty():
		_setze_gipfel()
	var h := -30.0
	for g: Array in _gipfel:
		var v := Vector2(x - g[0], z - g[1])
		var weit := v.length()
		if weit > g[3] * 1.9:
			continue
		var a: float = v.angle() + g[4]
		var fuss: float = g[3] * (1.0 + 0.24 * sin(a * 5.0) + 0.13 * sin(a * 9.0 + g[4] * 3.0) * minf(weit / 20.0, 1.0))
		var t: float = weit / fuss
		h = maxf(h, g[2] * (1.0 - t) + g[2] * 0.12 * t * (t - 1.0))
	var ab := Vector2(maxf(absf(x) - 43.0, 0.0), maxf(absf(z) - 27.0, 0.0)).length()
	return h - 40.0 * (1.0 - smoothstep(20.0, 46.0, ab))  # um die Thermen herum bleibt das Tal frei


## Hohe Berge ringsum, kantig wie behauen, mit Schnee auf den Kuppen
func _berge() -> void:
	var w := RandomNumberGenerator.new()
	w.seed = 5
	const RUND := 124
	const TIEF := 34
	var netz := []
	for k in TIEF:
		var zeile := PackedVector3Array()
		for i in RUND:
			var a := TAU * (i + w.randf_range(-0.3, 0.3) + 0.5 * (k % 2)) / RUND
			var d := 24.0 + 134.0 * pow(k / float(TIEF - 1), 1.25) + w.randf_range(-1.6, 1.6)
			var x := cos(a) * (43.0 + d)
			var z := sin(a) * (27.0 + d)
			var h := berg(x, z)
			zeile.append(Vector3(x, h + w.randf_range(-1.4, 1.4) * smoothstep(0.0, 14.0, h), z))
		netz.append(zeile)
	for k in TIEF - 1:
		for i in RUND:
			var j := (i + 1) % RUND
			var p: Array = [netz[k][i], netz[k][j], netz[k + 1][j], netz[k + 1][i]]
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if k % 2 else [[0, 1, 3], [1, 2, 3]]):
				_bergflaeche(p[t[0]], p[t[1]], p[t[2]], w.randf_range(-1.0, 1.0))


func _bergflaeche(a: Vector3, b: Vector3, c: Vector3, zufall: float) -> void:
	var m := (a + b + c) / 3.0
	if m.y < hoehe(m.x, m.z) - 2.5:
		return
	var n := (b - a).cross(c - a).normalized()
	if n.y < 0.0:
		n = -n
	if n.dot(Vector3(-signf(m.x) * 45.0, 34.0, -signf(m.z) * 27.0) - m) < 0.0 and n.dot(Vector3(signf(m.x) * 45.0, 34.0, signf(m.z) * 27.0) - m) < 0.0:
		return  # Rückseite, vom Spielfeld aus nie zu sehen
	var schnee := m.y + zufall * 5.0 + 7.0 * sin(m.x * 0.09) * cos(m.z * 0.08) + 22.0 * (n.y - 0.62)
	var farbe: Color
	if schnee > 41.0:
		farbe = Color("ffffff").darkened(0.02 + 0.02 * zufall)
	elif m.y + zufall * 4.0 < 13.0:
		farbe = Color("6f7f48").lerp(Color("55683f"), 0.5 + 0.5 * zufall)
	else:
		farbe = Color("747694").lerp(Color("585a7c"), 0.5 + 0.5 * zufall).lerp(Color("5f7455"), 0.6 * (1.0 - smoothstep(12.0, 28.0, m.y)))
	fern.tri("matt", a, b, c, n, n, n, farbe, farbe, farbe)


func _landschaft_rund() -> void:
	_berge()
	# Riesige Reste der großen Säle, dahinter Berge
	_ruine(Vector3(1.0, -0.5, -31.0), 0.0, 2.5, 9.0, [[-6.0, 4.4, 6.0], [0.0, 4.8, 6.6], [6.0, 4.4, 6.0]], 8.4, 1)
	_ruine(Vector3(-52.0, 0.0, 6.0), PI * 0.5, 2.3, 6.0, [[-2.8, 3.8, 5.4], [2.8, 3.8, 5.4]], 7.2, 2)
	_ruine(Vector3(53.0, 0.0, -2.0), -PI * 0.5, 2.3, 6.4, [[-3.0, 4.0, 5.6], [2.6, 3.6, 5.2]], 7.4, 4)
	_ruine(Vector3(-8.0, -0.4, 33.0), PI, 1.9, 5.4, [[-2.4, 3.4, 4.6], [2.4, 3.4, 4.6]], 6.0, 6)
	for i in 50:
		var w := TAU * i / 50.0 + f.z(-0.03, 0.03)
		var r := f.z(1.0, 2.1)
		var o := Vector3(cos(w) * 57.0 * r, 0, sin(w) * 37.0 * r)
		if berg(o.x, o.z) > 14.0:  # am steilen Fels wächst nichts
			continue
		o.y = maxf(hoehe(o.x, o.z), berg(o.x, o.z)) - 0.4
		if i % 2:
			_baum_spitz(fern, o, f.z(7, 11), true)
		else:
			_baum_rund(fern, o, f.z(1.0, 1.7), true)
	for q: Array in [[-30, -28.5, 8], [-24, -29.5, 7], [-25, 28, 8], [-10, 28.5, 7], [3, 28, 8], [18, 28.6, 7.4], [30, 28, 8.4], [-46.5, -3, 8], [-46.8, 2.4, 7], [46.6, -2.6, 7.4], [46.8, 5, 8]]:
		_baum_spitz(f, Vector3(q[0], hoehe(q[0], q[1]) - 0.1, q[1]), q[2])
	for q: Array in [[-19, -29.5, 1.25], [27, -30, 1.25], [-18, 29.5, 1.1], [10, 30, 1.25], [24, 29.5, 1.1], [-48.5, 0, 1.2], [48.6, 1, 1.2]]:
		_baum_rund(f, Vector3(q[0], hoehe(q[0], q[1]) - 0.1, q[1]), q[2])
	_aquaedukt()


## Ein Aquädukt zieht hinter dem Norden durch die Hügel
func _aquaedukt() -> void:
	var hell := Color("dccbab")
	var tief := Color("b7a48c")
	for k in 10:
		var x := -140.0 + k * 12.0
		fern.lage = Transform3D(Basis.IDENTITY, Vector3(x, 0, -78.0 - 6.0 * sin(k * 0.3)))
		var u := hoehe(x, -78.0) - 2.0
		for y: Array in [[u, 15.0, 2.0], [15.0, 25.0, 1.6]]:
			fern.stein("matt", Vector3(-y[2], y[0], -1.8), Vector3(y[2], y[1], 1.8), tief, hell, 0.05, 1, 0.12)
			var hb: float = 6.0 - y[2]
			for i in 10:  # Zwickel über dem Bogen
				var a0 := PI * i / 10.0
				var a1 := PI * (i + 1) / 10.0
				var c := Vector3(6.0, y[1] - hb * 0.95, 1.6)
				var p := c + Vector3(-cos(a0) * hb, sin(a0) * hb * 0.9, 0)
				var q := c + Vector3(-cos(a1) * hb, sin(a1) * hb * 0.9, 0)
				fern.platt("matt", PackedVector3Array([p, q, Vector3(q.x, y[1], 1.6), Vector3(p.x, y[1], 1.6)]), Vector3.BACK, hell.darkened(0.04))
				fern.platt("matt", PackedVector3Array([p, q, q - Vector3(0, 0, 3.2), p - Vector3(0, 0, 3.2)]), Vector3.DOWN, tief.darkened(0.15))
			fern.stein("matt", Vector3(-6.2, y[1], -2.1), Vector3(6.2, y[1] + 0.9, 2.1), hell, hell.lightened(0.15), 0.02, 0, 0.1)
	fern.lage = Transform3D.IDENTITY


func _gelaende() -> void:
	var farbe := func(p: Vector3, innen: bool) -> Color:
		var c := Color("ead3a0")
		c.a = _gruen(p.x, p.z) if innen else clampf(0.86 + 0.25 * sin(p.x * 0.07) * cos(p.z * 0.06), 0.0, 1.0)
		if innen and _im_kreis(Vector2(p.x, p.z), 0.9):
			c.a = 0.1
		return c
	for fein in 2:
		var ziel := fern if fein else f
		var s := 6.0 if fein else 1.0
		var x := -204.0 if fein else -48.0
		var x1 := -x
		while x < x1 - 0.01:
			var z := -186.0 if fein else -30.0
			var z1 := -z
			while z < z1 - 0.01:
				if fein == 0 and _gelaende_mit_loch(x, z, farbe):
					z += s
					continue
				if fein == 0 or absf(x + 3.0) > 48.0 or absf(z + 3.0) > 30.0:
					var q := []
					for e: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
						var a: float = x + e[0] * s
						var b: float = z + e[1] * s
						var y := hoehe(a, b) if fein or absf(a) > 43.0 or absf(b) > 24.5 else -0.02
						q.append([Vector3(a, y, b), Vector3(hoehe(a - 0.5, b) - hoehe(a + 0.5, b), 1.0, hoehe(a, b - 0.5) - hoehe(a, b + 0.5)).normalized() if fein else Vector3.UP])
					var c := q.map(func(v: Array) -> Color: return farbe.call(v[0], fein == 0))
					ziel.tri("boden", q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], c[0], c[1], c[2])
					ziel.tri("boden", q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], c[0], c[2], c[3])
				z += s
			x += s


func _blindtor(x: float, breit: float, hoch: float, farbe: Color) -> void:
	_ohne_ruecken(func() -> void: super._blindtor(x, breit, hoch, farbe))


static var _nass: ShaderMaterial


static func _nasser_stoff() -> ShaderMaterial:
	if _nass == null:
		_nass = ShaderMaterial.new()
		_nass.shader = load("res://grafik/orte/thermen_wasser.gdshader")
	return _nass


## Schneidet Becken und Rinnen aus einem Meter Boden heraus. false: hier ist kein Wasser
func _gelaende_mit_loch(x: float, z: float, farbe: Callable) -> bool:
	if _loecher.is_empty():
		for q: Array in BECKEN + RINNEN:
			var a := _p(q[0], q[2])
			var b := _p(q[1], q[3])
			_loecher.append(PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, a.z), Vector2(b.x, b.z), Vector2(a.x, b.z)]))
		for q: Array in _kreise:
			if q[2] > 0.0:
				var o := _p(q[0], q[1])
				var rund := PackedVector2Array()
				for k in 36:
					rund.append(Vector2(o.x + cos(TAU * k / 36.0) * (q[2] + 0.02), o.z + sin(TAU * k / 36.0) * (q[2] + 0.02)))
				_loecher.append(rund)
	var teile: Array[PackedVector2Array] = [PackedVector2Array([Vector2(x, z), Vector2(x + 1.0, z), Vector2(x + 1.0, z + 1.0), Vector2(x, z + 1.0)])]
	var nass := false
	for l: PackedVector2Array in _loecher:
		var neu: Array[PackedVector2Array] = []
		for t in teile:
			if Geometry2D.intersect_polygons(t, l).is_empty():
				neu.append(t)
			else:
				nass = true
				neu.append_array(Geometry2D.clip_polygons(t, l))
		teile = neu
	if not nass:
		return false
	for t in teile:
		var ecken := Geometry2D.triangulate_polygon(t)
		for i in range(0, ecken.size(), 3):
			var p := []
			for k in 3:
				p.append(Vector3(t[ecken[i + k]].x, -0.02, t[ecken[i + k]].y))
			f.tri("boden", p[0], p[1], p[2], Vector3.UP, Vector3.UP, Vector3.UP, farbe.call(p[0], true), farbe.call(p[1], true), farbe.call(p[2], true))
	return true


var _loecher: Array[PackedVector2Array] = []


## Farbe, wie sie durch flaches Wasser scheint
static func _unter_wasser(c: Color) -> Color:
	return c.lerp(NASS[1], 0.12 if c.r > c.b + 0.2 else 0.35)


func _in_rinne(o: Vector3, weit := 0.0) -> bool:
	return RINNEN.any(func(q: Array) -> bool: return o.x > _p(q[0], 0).x - weit and o.x < _p(q[1], 0).x + weit and o.z > _p(0, q[2]).z - weit and o.z < _p(0, q[3]).z + weit)


## Sucht am Beckenrand zwischen x und e die erste Stelle, an der eine Rinne mündet: Anfang und Ende
func _luecke(t: Transform3D, x: float, e: float) -> Vector2:
	var u := x
	while u < e:
		if _in_rinne(t * Vector3(u, 0, 0.2)):
			var bis := u
			while _in_rinne(t * Vector3(bis, 0, 0.2)):
				bis += 0.02
			return Vector2(u, bis)
		u += 0.02
	return Vector2(INF, INF)


## Heller Saum, wo etwas aus dem Wasser ragt. rand läuft um die Mitte, innen und aussen sind Abstände davon
func _uferlinie(rand: PackedVector3Array, innen: float, aussen: float) -> void:
	var n := rand.size()
	var mitte := Vector3.ZERO
	for v in rand:
		mitte += v / n
	var punkt := func(i: int, ab: float) -> Vector3:
		var v := rand[i % n] - mitte
		v.y = 0.0
		var o := mitte + v + v.normalized() * ab
		return Vector3(o.x, SPIEGEL + 0.0045, o.z)
	var breit := []
	for i in n:
		breit.append(aussen * f.z(0.75, 1.3))
	for i in n:
		var c := Color("c4f0e4")
		f.platt("matt", PackedVector3Array([punkt.call(i, -innen), punkt.call(i + 1, -innen), punkt.call(i + 1, breit[(i + 1) % n]), punkt.call(i, breit[i])]), Vector3.UP, c)


## Saum um alles, was in einem Becken steht: Brunnen, Bänke, Säulen
func _ufer() -> void:
	for i in karte.fest:
		if karte.von[i].y > 0.05 or karte.bis[i].y < 0.15 or karte.arten[i] == "luft":
			continue
		var m := (karte.kern_von[i] + karte.kern_bis[i]) * 0.5
		var h := (karte.kern_bis[i] - karte.kern_von[i]) * 0.5
		if maxf(h.x, h.z) > 6.0:
			continue
		var t := _ort(Vector3(m.x, 0, m.z), karte.winkel[i])
		if not range(9).any(func(k: int) -> bool: return _im_becken(t * Vector3(h.x * (k % 3 - 1), 0, h.z * (k / 3 - 1)))):
			continue
		f.lage = t
		if karte.bis[i].y > 0.2 and karte.arten[i] != "zu":
			f.quader("matt", Vector3(-h.x - 0.03, -0.16, -h.z - 0.03), Vector3(h.x + 0.03, 0.035, h.z + 0.03), MARMOR[0], MARMOR[1], 0.01, 0.025)
		for s in 4:
			var quer := s % 2 == 1
			var l := h.z if quer else h.x
			var ab := h.x if quer else h.z
			var n := maxi(1, roundi(l * 2.0 / 0.35))
			var w0 := f.z(0.05, 0.11)
			for k in n:
				var w1 := f.z(0.05, 0.11)
				var a := lerpf(-l, l, float(k) / n)
				var b := lerpf(-l, l, float(k + 1) / n)
				f.lage = t * Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3.ZERO)
				if _im_becken(f.lage * Vector3((a + b) * 0.5, 0, ab + 0.1)):
					f.platt("matt", PackedVector3Array([Vector3(a, SPIEGEL + 0.0055, ab - 0.08), Vector3(b, SPIEGEL + 0.0055, ab - 0.08), Vector3(b, SPIEGEL + 0.0055, ab + w1), Vector3(a, SPIEGEL + 0.0055, ab + w0)]), Vector3.UP, Color("c4f0e4"))
				w0 = w1
	f.lage = Transform3D.IDENTITY


func _im_becken(o: Vector3) -> bool:
	return BECKEN.any(func(q: Array) -> bool: return o.x > _p(q[0], 0).x and o.x < _p(q[1], 0).x and o.z > _p(0, q[2]).z and o.z < _p(0, q[3]).z) 		or _kreise.any(func(q: Array) -> bool: return q[2] > 0.0 and o.distance_to(_p(q[0], q[1])) < q[2])


## Liegt der Punkt im Wasser eines Beckens oder einer anderen Rinne?
func _im_nassen(o: Vector3, ohne: int) -> bool:
	for q: Array in BECKEN:
		if o.x > _p(q[0], 0).x - 0.4 and o.x < _p(q[1], 0).x + 0.4 and o.z > _p(0, q[2]).z - 0.4 and o.z < _p(0, q[3]).z + 0.4:
			return true
	for i in RINNEN.size():
		var q: Array = RINNEN[i]
		if i != ohne and o.x > _p(q[0], 0).x and o.x < _p(q[1], 0).x and o.z > _p(0, q[2]).z and o.z < _p(0, q[3]).z:
			return true
	return _kreise.any(func(q: Array) -> bool: return q[2] > 0.0 and o.distance_to(_p(q[0], q[1])) < q[2] + 0.4)


## Schmale Wasserläufe mit Randsteinen. Sie liegen etwas höher als die Becken und laufen über deren Rand hinein
func _rinnen() -> void:
	f.lage = Transform3D.IDENTITY
	for i in RINNEN.size():
		var q: Array = RINNEN[i]
		var a := _p(q[0], q[2])
		var b := _p(q[1], q[3])
		f.lage = Transform3D.IDENTITY
		_wasserflaeche(Rect2(a.x, a.z, b.x - a.x, b.z - a.z), SPIEGEL + 0.02 + 0.002 * (i % 3))
		for s in 4:
			var t := _seite(a, b + Vector3(0, 1, 0), s)
			f.lage = t[0]
			var x: float = -t[1]
			while x < t[1] - 0.05:
				var e := minf(x + f.z(0.4, 0.75), t[1])
				if t[1] - e < 0.25:
					e = t[1]
				var frei := true
				for u: float in [x + 0.05, (x + e) * 0.5, e - 0.05]:
					frei = frei and not _im_nassen(t[0] * Vector3(u, 0, 0.1), i)
				if frei:
					var c := MARMOR[0].lerp([MARMOR[1], WARM[1], GRAU[1]][wuerfel(3)], f.z(0.2, 1))
					f.quader("matt", Vector3(x + 0.006, -0.08, -0.02), Vector3(e - 0.006, 0.062 + f.z(0, 0.014), 0.2 + f.z(0, 0.05)), c, c.lightened(0.15), 0.012, 0.02)
				x = e
	f.lage = Transform3D.IDENTITY


## Wasser stürzt von o in Richtung hin herunter bis auf die Höhe unten
func _wasserfall(o: Vector3, hin: Vector3, breit: float, weit: float, unten := SPIEGEL) -> void:
	f.lage = Transform3D(Basis(Vector3.UP.cross(hin), Vector3.UP, hin), Vector3(o.x, 0, o.z))
	var h := breit * 0.5
	# Steinerner Auslauf: Boden, Wangen und ein Sturz dahinter, aus dessen dunkler Öffnung das Wasser kommt
	_block(Vector3(-h - 0.24, o.y - 0.24, -0.3), Vector3(h + 0.24, o.y - 0.05, 0.24), MARMOR[0], MARMOR[2], 0.04)
	for s: float in [-1.0, 1.0]:
		_block(Vector3(s * (h + 0.13) - 0.12, o.y - 0.06, -0.29), Vector3(s * (h + 0.13) + 0.12, o.y + 0.2, 0.2), MARMOR[0], MARMOR[2], 0.04)
		_block(Vector3(s * h * 0.72 - 0.1, o.y - 0.5, -0.2), Vector3(s * h * 0.72 + 0.1, o.y - 0.23, 0.14), MARMOR[0].darkened(0.06), MARMOR[1], 0.05)
	_wasserbahn(breit, o.y, unten, weit)
	_aufprall(h, weit, unten)
	f.lage = Transform3D.IDENTITY


## Eine zusammenhängende Wasserbahn: ruhig auf dem Auslauf, rund über die Kante, dann im Bogen hinunter.
## Die Farbe trägt für den Stoff: r wie weit gefallen, g quer, b Breite, a 0.4 als Kennung
## Viele einzelne Stränge nebeneinander: oben liegen sie dicht an dicht, weiter unten reißen sie auseinander
func _wasserbahn(breit: float, oben: float, unten: float, weit: float, bauch := 0.05) -> void:
	var tief := oben - unten
	var zahl := maxi(3, roundi(breit / 0.105))
	var teile := clampi(roundi(tief / 0.2), 7, 30)
	for i in zahl:
		var u := (2.0 * (i + 0.5) / zahl - 1.0)
		var vor := bauch * (1.0 - u * u) + f.z(-0.03, 0.03) * minf(breit, 1.0)
		var ende := 1.0 if i % 3 != 1 or zahl < 5 else f.z(0.55, 0.95)
		var dick := breit / zahl * f.z(0.95, 1.75)
		var schwung := f.z(0, TAU)
		var punkte := PackedVector3Array()
		var dicken := PackedFloat32Array()
		for q: Vector2 in [Vector2(-0.28, oben - 0.03), Vector2(0.06, oben - 0.03), Vector2(0.17, oben - 0.045)]:
			punkte.append(Vector3(u * breit * 0.5, q.y, q.x))
			dicken.append(breit / zahl * 0.72)
		for k in teile + 1:
			var t := float(k) / teile * ende
			var z := lerpf(0.235, weit, sqrt(t)) if weit > 0.25 else 0.235 + (weit - 0.235) * t
			punkte.append(Vector3(u * breit * 0.5 * (1.0 + 0.12 * t) + 0.02 * minf(breit, 1.0) * sin(t * 7.0 + schwung), lerpf(oben - 0.09, unten - 0.02, t * t * 0.45 + t * 0.55), z + vor * minf(t * 5.0, 1.0)))
			dicken.append(lerpf(breit / zahl * 0.72, dick * 0.56, minf(t * 3.0, 1.0)) * (1.0 if ende == 1.0 else sqrt(1.0 - 0.96 * t / ende)))
		_wasserstrang(punkte, dicken, Vector3.RIGHT, [0.08, 0.34, 0.2, 0.52, 0.14][(i * 3 + zahl) % 5], oben, tief, 0.4 if breit > 0.3 else 0.0)


## Ein Strang mit fünf Kanten, flach in Richtung quer
func _wasserstrang(punkte: PackedVector3Array, dicken: PackedFloat32Array, quer: Vector3, ton: float, oben: float, tief: float, art: float) -> void:
	var phase := f.z(0, 1)
	var ringe := []
	var aussen := []
	var farben := []
	for k in punkte.size():
		var lauf := (punkte[mini(k + 1, punkte.size() - 1)] - punkte[maxi(k - 1, 0)]).normalized()
		var n := quer.cross(lauf).normalized()
		var ring := []
		var aus := []
		for e in 5:
			var w := TAU * e / 5.0 + 0.3
			aus.append((quer * cos(w) + n * sin(w)).normalized())
			ring.append(punkte[k] + (quer * cos(w) + n * sin(w) * 0.62) * dicken[k])
		ringe.append(ring)
		aussen.append(aus)
		farben.append(Color(clampf((oben - punkte[k].y) / tief, 0.0, 1.0), phase, ton, art))
	for k in punkte.size() - 1:
		for e in 5:
			var g := (e + 1) % 5
			f.tri("nass", ringe[k][e], ringe[k][g], ringe[k + 1][g], aussen[k][e], aussen[k][g], aussen[k + 1][g], farben[k], farben[k], farben[k + 1])
			f.tri("nass", ringe[k][e], ringe[k + 1][g], ringe[k + 1][e], aussen[k][e], aussen[k + 1][g], aussen[k + 1][e], farben[k], farben[k + 1], farben[k + 1])


## Wo das Wasser aufschlägt: Schaum und Ringe, die nach außen laufen, dazu springende Tropfen. Alles bewegt erst der Stoff.
## h ist die halbe Breite des Strahls, weit sein Abstand
func _aufprall(h: float, weit: float, y: float, gross := 0.7) -> void:
	var klein := gross < 0.5
	for k in (6 if klein else maxi(9, roundi(h * 26.0))):
		_schaumknolle(Vector3(f.z(-1.0, 1.0) * h, y, weit + f.z(-0.1, 0.1) * gross), f.z(0.03, 0.06) if klein else f.z(0.06, 0.15))
	_ringe(Vector3(0, y, weit), h, klein)
	for k in maxi(5, roundi(h * 30.0)):
		_tropfen(Vector3(f.z(-1.0, 1.0) * h, y, weit + f.z(-0.08, 0.08)))


## Kantige Knolle aus Schaum
func _schaumknolle(o: Vector3, r: float) -> void:
	var c := Color(f.z(0, 1), f.z(0, 1), r / 0.25, 0.2)
	for d: Array in _zwanziger():
		f.tri("nass", o + d[0] * r, o + d[1] * r, o + d[2] * r, d[0], d[1], d[2], c, c, c)


## Die zwanzig Dreiecke einer groben Kugel mit Halbmesser eins
static func _zwanziger() -> Array:
	var oben := []
	var unten := []
	for k in 5:
		oben.append(Vector3(cos(TAU * k / 5.0) * 0.894, 0.447, sin(TAU * k / 5.0) * 0.894))
		unten.append(Vector3(cos(TAU * (k + 0.5) / 5.0) * 0.894, -0.447, sin(TAU * (k + 0.5) / 5.0) * 0.894))
	var alle := []
	for k in 5:
		var g := (k + 1) % 5
		alle.append_array([[Vector3.UP, oben[g], oben[k]], [oben[k], oben[g], unten[k]], [oben[g], unten[g], unten[k]], [Vector3.DOWN, unten[k], unten[g]]])
	return alle


## Drei erhabene Ringe, die vom Aufprall weglaufen. h: halbe Breite des Strahls
func _ringe(o: Vector3, h: float, klein: bool) -> void:
	for r in 3:
		for k in 24:
			var ecke := func(kk: int) -> Vector3: return o + Vector3((signf(cos(TAU * kk / 24.0)) if absf(cos(TAU * kk / 24.0)) > 0.01 else 0.0) * h, 0, 0)
			var ton := func(kk: int, quer: int) -> Color: return Color(r / 3.0, kk / 24.0, (0.0 if klein else 0.5) + quer * 0.2, 0.8)
			for q in 2:
				f.tri("nass", ecke.call(k), ecke.call(k + 1), ecke.call(k + 1), Vector3.UP, Vector3.UP, Vector3.UP, ton.call(k, q), ton.call(k + 1, q), ton.call(k + 1, q + 1))
				f.tri("nass", ecke.call(k), ecke.call(k + 1), ecke.call(k), Vector3.UP, Vector3.UP, Vector3.UP, ton.call(k, q), ton.call(k + 1, q + 1), ton.call(k, q + 1))


## Ein Tropfen, der immer wieder aus dem Wasser springt. Er ruht knapp darunter; r Zeitversatz, g Richtung, b Höhe, a 0.6 als Kennung
func _tropfen(o: Vector3, kraft := 1.0) -> void:
	var r := f.z(0.013, 0.03)
	var c := Color(f.z(0, 1), f.z(0, 1), f.z(0.1, 1.0) * kraft, 0.6)
	o.y -= 0.045
	var e := [Vector3(r, 0, 0), Vector3(0, 0, r), Vector3(-r, 0, 0), Vector3(0, 0, -r)]
	for k in 4:
		for s: float in [-1.5, 1.5]:
			var n: Vector3 = (e[k] + e[(k + 1) % 4] + Vector3(0, s * r, 0)).normalized()
			f.tri("nass", o + e[k], o + e[(k + 1) % 4], o + Vector3(0, s * r, 0), n, n, n, c, c, c)


## Wasser läuft als Schleier über den Rand einer Schale: von Radius r auf Höhe y hinunter bis auf unten.
## Der Schleier hat Deckkraft null in der Farbe, daran erkennt ihn der Stoff und reißt ihn in Strähnen auf
func _ueberlauf(r: float, y: float, unten: float) -> void:
	var tief := y - unten
	var weit := tief * 0.1
	var zahl := roundi(TAU * r / 0.17)
	var teile := clampi(roundi(tief / 0.12), 5, 12)
	for i in zahl * 2:  # außen Stränge, dahinter ein zweiter Kranz auf Lücke
		var innen := i % 2
		var w := TAU * (i * 0.5 + f.z(-0.2, 0.2)) / zahl
		var aus := Vector3(cos(w), 0, sin(w))
		var ende := f.z(0.45, 0.85) if innen else (1.0 if i % 3 else f.z(0.6, 0.95))
		var halb := PI * r / zahl
		var punkte := PackedVector3Array([aus * (r - 0.12) + Vector3(0, y - 0.025, 0), aus * (r - 0.03) + Vector3(0, y - 0.008, 0), aus * (r + 0.02) + Vector3(0, y - 0.012, 0)])
		var dicken := PackedFloat32Array([halb * 1.1, halb * 1.15, halb * 1.1])
		var dick := halb * f.z(0.8, 1.7)
		for k in teile + 1:
			var t := float(k) / teile * ende
			punkte.append(aus * (r + 0.04 - 0.03 * innen + weit * sqrt(t) * (1.0 - 0.3 * innen)) + Vector3(0, lerpf(y - 0.05, unten - 0.02, t), 0))
			dicken.append(lerpf(halb, dick * 0.8, minf(t * 2.5, 1.0)) * (1.0 if ende == 1.0 else sqrt(1.0 - 0.96 * t / ende)))
		_wasserstrang(punkte, dicken, Vector3(-aus.z, 0, aus.x), (0.05 if innen else [0.16, 0.38, 0.24, 0.5, 0.3][i * 3 % 5]), y, tief, 0.0)
	var r0 := r + 0.04 + weit
	for k in roundi(r * 18.0):
		var w := f.z(0, TAU)
		_schaumknolle(Vector3(cos(w) * r0, unten, sin(w) * r0), f.z(0.035, 0.075))
	for k in roundi(r * 26.0):
		var w := f.z(0, TAU)
		_tropfen(Vector3(cos(w) * r0, unten, sin(w) * r0), 0.5)


## Schale aus Marmor mit geripptem Bauch, gefüllt mit Wasser. y ist die Höhe des Randes
func _brunnenschale(r: float, y: float, tief: float) -> void:
	f.dreh("matt", [Vector2(r * 0.16, y - tief), Vector2(r * 0.42, y - tief * 0.86), Vector2(r * 0.74, y - tief * 0.55), Vector2(r * 0.93, y - tief * 0.2), Vector2(r, y - 0.05), Vector2(r, y), Vector2(r - 0.09, y + 0.004), Vector2(r - 0.13, y - 0.05)], 20,
		[MARMOR[0].darkened(0.12), MARMOR[0], MARMOR[0], MARMOR[1], MARMOR[1], MARMOR[2], MARMOR[2], MARMOR[0]])
	var kreis := PackedVector3Array()
	for k in 20:
		kreis.append(Vector3(cos(-TAU * k / 20.0) * (r - 0.1), y - 0.012, sin(-TAU * k / 20.0) * (r - 0.1)))
	f.platt("nass", kreis, Vector3.UP, NASS[1])
	for k in 12:  # Rippen am Bauch
		var w := TAU * (k + 0.5) / 12.0
		var d := Vector3(cos(w), 0, sin(w))
		f.rohr("matt", [d * r * 0.36 + Vector3(0, y - tief * 0.9, 0), d * r * 0.76 + Vector3(0, y - tief * 0.55, 0), d * r * 0.95 + Vector3(0, y - tief * 0.2, 0)], [r * 0.03, r * 0.06, r * 0.04], 5, MARMOR[0], MARMOR[2])


## Pinienzapfen aus Stein, wie auf römischen Brunnen. Aus der Spitze quillt Wasser
func _zapfen(y: float, r: float) -> void:
	f.dreh("matt", [Vector2(r * 0.7, y - 0.03), Vector2(r * 1.05, y + 0.02), Vector2(r * 0.6, y + 0.07), Vector2(r * 0.85, y + r * 0.9), Vector2(r * 0.7, y + r * 1.9), Vector2(0.0, y + r * 2.7)], 10, [MARMOR[0], MARMOR[2], MARMOR[0], WARM[0], WARM[1], WARM[2]])
	for reihe in 4:
		for k in 8:
			var w := TAU * (k + 0.5 * (reihe % 2)) / 8.0
			var u := (reihe + 0.6) / 4.3
			var rr: float = r * [0.86, 0.86, 0.7, 0.42][reihe]
			_knolle(Vector3(cos(w) * rr, y + 0.06 + u * r * 2.3, sin(w) * rr), r * 0.27, WARM[0].lerp(WARM[2], f.z(0.1, 0.8)))


## Freistehender Brunnen mit zwei Schalen in einem Becken
func _schalenbrunnen(o: Vector3) -> void:
	f.lage = Transform3D(Basis.IDENTITY, o)
	f.dreh("matt", [Vector2(0.72, -0.14), Vector2(0.72, 0.16), Vector2(0.6, 0.2), Vector2(0.56, 0.32), Vector2(0.34, 0.4), Vector2(0.24, 0.56), Vector2(0.26, 0.7), Vector2(0.4, 0.8)], 8, [MARMOR[0], MARMOR[1], MARMOR[2], MARMOR[1], MARMOR[1], MARMOR[1], MARMOR[0], MARMOR[1]])
	_brunnenschale(1.15, 1.1, 0.42)
	f.dreh("matt", [Vector2(0.3, 1.02), Vector2(0.28, 1.16), Vector2(0.16, 1.24), Vector2(0.13, 1.5), Vector2(0.2, 1.62)], 12, [MARMOR[1], MARMOR[2], MARMOR[1], MARMOR[1], MARMOR[1]])
	_brunnenschale(0.58, 1.84, 0.26)
	_zapfen(1.83, 0.15)
	_ueberlauf(0.58, 1.84, 1.1)
	_ueberlauf(1.15, 1.1, SPIEGEL)
	f.lage = Transform3D.IDENTITY


func _wasserspiele() -> void:
	_ton = GRAU  # Mauer unter der Treppe zur Anhöhe
	for r in 7:
		_mauerwerk(_p(1206.0 + r * 12.0, 790, r * 0.3714) - Vector3(0, 0, 0.05), _p(1291, 791.6, (r + 1) * 0.3714 - (0.17 if r == 6 else 0.0)), 0, 0.37, 0.0, 0.8, 0.0)
	for q: Array in [[_p(1199, 1258, 7.3), Vector3.RIGHT, 1.2, 1.15], [_p(778, 1217, 7.3), Vector3.RIGHT, 0.9, 0.7], [_p(945, 692, 2.6), Vector3.BACK, 1.3, 0.95], [_p(1150, 627, 2.6), Vector3.BACK, 1.5, 1.0],
			[_p(1675, 830, 3.75), Vector3.LEFT, 1.6, 1.0], [_p(1738, 1345, 3.75), Vector3.LEFT, 1.6, 1.0], [_p(613, 1288, 3.4), Vector3.LEFT, 1.2, 1.0], [_p(570, 942, 3.4), Vector3.BACK, 1.3, 1.1],
			[_p(1186, 892, 4.65), Vector3.BACK, 0.9, 0.5, 2.55], [_p(1240, 911, 2.6), Vector3.BACK, 1.1, 0.85]]:
		_wasserfall(q[0], q[1], q[2], q[3], q[4] if q.size() > 4 else SPIEGEL)
	_schalenbrunnen(_p(598, 648))
	f.lage = Transform3D(Basis.IDENTITY, _p(922, 999))  # Schale im gemauerten Becken der großen Halle
	for s in 4:
		f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5 * s), _p(922, 999))
		for k in 3:
			f.quader("matt", Vector3(-1.4 + k * 0.89, -0.14, 1.1), Vector3(-1.4 + k * 0.89 + 0.88, 0.17, 1.4 + 0.004 * s), MARMOR[0], MARMOR[2], 0.012, 0.035)
	f.lage = Transform3D(Basis.IDENTITY, _p(922, 999))
	f.dreh("matt", [Vector2(0.36, 0.6), Vector2(0.34, 0.76), Vector2(0.2, 0.84), Vector2(0.17, 0.98), Vector2(0.26, 1.08)], 12, [MARMOR[1], MARMOR[2], MARMOR[1], MARMOR[1]])
	_brunnenschale(0.72, 1.34, 0.3)
	_zapfen(1.33, 0.17)
	_ueberlauf(0.72, 1.34, 0.7)
	f.lage = Transform3D.IDENTITY
