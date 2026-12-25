class_name Neubild
extends Kartenbild
## Karten im neuen Stil: leicht schiefe Formen, klare Farbflächen, warme Sonne und blauviolette Schatten.
## Es gibt keine Bilder und keine Linien, alle Farben stecken in den Ecken der Netze.

const PUTZ := Color("f4ecdc")
const PUTZ_UNTEN := Color("d9c9b4")
const ZIEGEL := Color("dc6434")
const ZIEGEL_TIEF := Color("9c3a26")
const HOLZ := Color("8a5636")
const STEIN := Color("a9a6ad")
const STEIN_OBEN := Color("e6e0d6")
const SAND := Color("ecd9a4")
const WEG := Color("d9b983")
const GRAS := Color("a9b84a")
const BLATT_T := Color("3c7a34")
const BLATT_H := Color("a6d23c")
const TUCH := Color("f0e2c2")
const KACHEL := 18.0

var f := Form.new()  # alles in Reichweite, wirft Schatten
var fern := Form.new()  # Umland, ohne Schatten
var _decken: Array = []  # [Umkehrung der Lage, halbe Größe]: darunter ist es drinnen
static var _werke := {}


func _stoffe() -> void:
	pass


static func werk(id: String) -> ShaderMaterial:
	if not _werke.has(id):
		var m := ShaderMaterial.new()
		m.shader = load("res://grafik/farbe_blatt.gdshader" if id == "blatt" else "res://grafik/farbe.gdshader")
		if id != "blatt":
			m.set_shader_parameter("fleck", 0.14 if id == "boden" else 0.1)
			m.set_shader_parameter("putz", 1.0 if id == "putz" else 0.0)
			m.set_shader_parameter("gras", GRAS)
			m.set_shader_parameter("boden", 1.0 if id == "boden" else 0.0)
		_werke[id] = m
	return _werke[id]


## Der Boden kommt zuletzt: Danach werden alle Formen zu Netzen.
func _boden(_g: Dictionary) -> void:
	_gelaende()
	if _decken:
		f.daempfe(_unter, Color(0.98, 0.9, 0.82))
	for k in 2:
		var n: Dictionary = (fern if k else f).kacheln(120.0 if k else KACHEL)
		for id: String in n:
			var m := MeshInstance3D.new()
			m.name = ("fern_" if k else "") + id
			m.mesh = n[id]
			m.material_override = werk(id.get_slice("_", 0))
			if k or id.begins_with("boden"):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
	f = null
	fern = null


func _gelaende() -> void:
	pass


## 1 mitten unter einer Decke, am Rand weich auf 0
func _unter(p: Vector3) -> float:
	var u := 0.0
	for d: Array in _decken:
		var q: Vector3 = d[0] * p
		if q.y < 0.0:
			var g: Vector3 = d[1]
			u = maxf(u, clampf(minf(g.x - absf(q.x), g.z - absf(q.z)) * 1.2 + 0.1, 0.0, 1.0))
	return u


func _decke(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	_decken.append([(_b.lage * Transform3D(Basis.IDENTITY, Vector3(m.x, a.y, m.z))).affine_inverse(), (b - a) * 0.5])


func _enter_tree() -> void:
	Lichtraum.aus()  # das Umgebungslicht ist hier überall gleich, dunkler sind nur die Farben unter Dächern
	Guete.karte(_sonne, _umwelt)
	RenderingServer.global_shader_parameter_set(&"mindestlicht", Vector3(0.05, 0.055, 0.07))


func _licht(s: Dictionary) -> void:
	var w: Callable = func(k: String, sonst: Variant) -> Variant: return s.get(k, sonst)
	_sonne = DirectionalLight3D.new()
	_sonne.rotation = Vector3(deg_to_rad(w.call("hoch", -41.0)), deg_to_rad(w.call("seite", 28.0)), 0)
	_sonne.light_color = Color(w.call("sonne", "ffe9c4"))
	_sonne.light_energy = w.call("kraft", 1.05)
	_sonne.shadow_enabled = true
	_sonne.shadow_bias = 0.04
	_sonne.shadow_normal_bias = 1.5
	_sonne.directional_shadow_split_2 = 0.24
	_sonne.directional_shadow_split_3 = 0.52
	add_child(_sonne)
	var e := Environment.new()
	var hm := ShaderMaterial.new()
	hm.shader = load("res://grafik/verlauf.gdshader")
	e.sky = Sky.new()
	e.sky.sky_material = hm
	e.sky.radiance_size = Sky.RADIANCE_SIZE_32
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(w.call("schatten", "a9b4f0"))  # Schatten werden blauviolett statt grau
	e.ambient_light_energy = w.call("umlicht", 0.55)
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.ssao_radius = 0.9
	e.ssao_intensity = 0.8  # mehr sieht schnell nach schwarzen Linien aus
	e.ssao_power = 1.4
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(w.call("nebel", "bcd9ea"))
	e.fog_depth_begin = w.call("nebel_ab", 45.0)
	e.fog_depth_end = w.call("nebel_bis", 260.0)
	e.fog_density = 0.75
	e.fog_sky_affect = 0.0
	e.glow_intensity = 0.25
	e.glow_hdr_threshold = 1.1
	e.volumetric_fog_density = 0.003
	e.volumetric_fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	_umwelt = e
	var u := WorldEnvironment.new()
	u.environment = e
	add_child(u)


## Diese Karten haben nur einen Look
func _stil() -> void:
	pass


func _meer(y: float) -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(1600, 1600)
	m.mesh = p
	m.position.y = y
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = load("res://grafik/meer.gdshader")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


# --- Bausteine. Alle stehen in f.lage ---

## Glatter Kasten ohne Fasen, unten dunkler als oben. y0, y1: Höhen, zwischen denen die Farbe wandert
func _glatt(id: String, a: Vector3, b: Vector3, unten: Color, oben: Color, y0 := 0.0, y1 := 2.7) -> void:
	var c0 := unten.lerp(oben, clampf(inverse_lerp(y0, y1, a.y), 0.0, 1.0))
	var c1 := unten.lerp(oben, clampf(inverse_lerp(y0, y1, b.y), 0.0, 1.0))
	for q: PackedVector3Array in Form._quader(a, b):
		var n := (q[1] - q[0]).cross(q[2] - q[0]).normalized()
		if n.dot(q[0] - (a + b) * 0.5) < 0.0:
			n = -n
		for t: Array in [[0, 1, 2], [0, 2, 3]]:
			var c := t.map(func(i: int) -> Color: return c1 if q[i].y > (a.y + b.y) * 0.5 else c0)
			f.tri(id, q[t[0]], q[t[1]], q[t[2]], n, n, n, c[0], c[1], c[2])


## Kasten mit gebrochenen Kanten
func _block(a: Vector3, b: Vector3, c: Color, oben: Color, fase := 0.025, streu := 0.04) -> void:
	f.koerper("matt", Form._quader(a, b), fase, c, oben, streu)


## Bretter nebeneinander: füllen den Kasten, laufen entlang der Achse lang
func _bohlen(a: Vector3, b: Vector3, lang: int, breit: float, c: Color, einfach := false) -> void:
	var g := b - a
	var quer := -1
	for ax in 3:
		if ax != lang and (quer < 0 or g[ax] > g[quer]):
			quer = ax
	var n := maxi(1, roundi(g[quer] / breit))
	for i in n:
		var p := a
		var q := b
		p[quer] = a[quer] + g[quer] * i / n + 0.004
		q[quer] = a[quer] + g[quer] * (i + 1) / n - 0.004
		var ton := c.darkened(f.z(0, 0.16))
		if einfach:
			_glatt("matt", p, q, ton, ton)
		else:
			_block(p, q, ton, c.lightened(0.1), 0.012)


## Mauer entlang x: heller Putz, unten grobe Steine, oben Deckplatten aus Ton
func _gartenmauer(a: Vector3, b: Vector3) -> void:
	var y := b.y - 0.17
	_glatt("putz", a + Vector3(-0.01, 0, 0.035), Vector3(b.x + 0.01, y, b.z - 0.035), PUTZ_UNTEN, PUTZ, 0.0, y)
	var x := a.x
	while x < b.x - 0.05:
		var l := minf(f.z(0.6, 1.15), b.x - x)
		if b.x - x - l < 0.3:
			l = b.x - x
		f.stein("matt", Vector3(x + 0.006, a.y - 0.05, a.z), Vector3(x + l - 0.006, a.y + f.z(0.3, 0.55), b.z), STEIN.lerp(SAND, f.z(0.3, 0.5)), STEIN_OBEN, 0.03, 2, 0.025)
		x += l
	var n := maxi(1, roundi((b.x - a.x) / 1.3))
	for i in n:
		var c := ZIEGEL.lerp(ZIEGEL_TIEF, f.z(0, 0.25))
		_block(Vector3(a.x + (b.x - a.x) * i / n + 0.005, y - f.z(0, 0.015), a.z - 0.05), Vector3(a.x + (b.x - a.x) * (i + 1) / n - 0.005, b.y, b.z + 0.05), c, c.lightened(0.08), 0.035)
	for i in int((b.x - a.x) / 3.5):  # wo der Putz ab ist, sieht man Steine
		var m := Vector3(f.z(a.x + 0.8, b.x - 0.8), f.z(0.9, 1.9), 0)
		for s: Array in [[a.z + 0.005, a.z + 0.1], [b.z - 0.1, b.z - 0.005]]:
			for k: Array in [[-0.3, 0.0], [0.18, 0.03], [-0.08, 0.27]].slice(0, 2 + wuerfel(2)):
				var w := f.z(0.17, 0.24)
				_block(m + Vector3(k[0] - w, k[1], s[0]), m + Vector3(k[0] + w, k[1] + 0.23, s[1]), STEIN.lerp(SAND, 0.5), STEIN_OBEN, 0.02)


func wuerfel(n: int) -> int:
	return f.wuerfel.randi() % n


## Hecke: dunkler Kern, darauf Blätter bis an den Rand des Kastens
func _hecke(a: Vector3, b: Vector3) -> void:
	_glatt("blatt", a + Vector3(0.05, 0, 0.05), b - Vector3(0.05, 0.05, 0.05), BLATT_T.darkened(0.45), BLATT_T.darkened(0.15), a.y, b.y)
	var g := b - a
	for s: Array in [[2, -1.0], [2, 1.0], [0, -1.0], [0, 1.0], [1, 1.0]]:
		var ax: int = s[0]
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		var nu := maxi(2, roundi(g[u] / 0.3))
		var nv := maxi(2, roundi(g[v] / 0.3))
		for i in nu:
			for k in nv:
				var p := Vector3.ZERO
				p[ax] = (b[ax] if s[1] > 0.0 else a[ax]) - s[1] * 0.05
				p[u] = a[u] + g[u] * (i + f.z(0.2, 0.8)) / nu
				p[v] = a[v] + g[v] * (k + f.z(0.2, 0.8)) / nv
				var n := Vector3.ZERO
				n[ax] = s[1]
				var d := (Vector3.DOWN if ax != 1 else Vector3(f.z(-1, 1), 0, f.z(-1, 1))) + Vector3(f.z(-0.4, 0.4), 0, f.z(-0.4, 0.4))
				d[ax] = s[1] * 0.12
				var c := BLATT_T.lerp(BLATT_H, clampf(smoothstep(a.y, b.y, p.y) * 0.75 + f.z(-0.15, 0.2), 0, 1))
				if ax != 1:
					p.y = minf(p.y + 0.18, b.y)
				f.blatt_an("blatt", p, d.normalized(), n, f.z(0.36, 0.48), 0.32, c.darkened(0.12), c, true)


## Rad an der Außenseite: Mitte, Halbmesser, Dicke. Achse entlang z
func _rolle(m: Vector3, r: float, dick: float) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), m)
	var h := dick * 0.5
	f.dreh("matt", [Vector2(r - 0.09, -h), Vector2(r, -h), Vector2(r, h), Vector2(r - 0.09, h), Vector2(r - 0.09, -h)], 14, [HOLZ.darkened(0.35)])
	f.dreh("matt", [Vector2(0, -h * 0.5), Vector2(r - 0.08, -h * 0.5), Vector2(r - 0.08, h * 0.5), Vector2(0, h * 0.5)], 14, [HOLZ.lightened(0.08)])
	f.dreh("matt", [Vector2(0, -h * 1.1), Vector2(0.1, -h * 1.1), Vector2(0.1, h * 1.1), Vector2(0, h * 1.1)], 8, [HOLZ.darkened(0.3)])
	f.lage = alt


## Gewölbtes Verdeck, innen hohl zu denken: füllt den Kasten bis auf runde obere Kanten
func _verdeck(a: Vector3, b: Vector3) -> void:
	var m := (a.z + b.z) * 0.5
	var h := (b.z - a.z) * 0.5
	var g := b.y - a.y
	var rand := PackedVector2Array([Vector2(-h, 0), Vector2(-h, g - 0.55), Vector2(-h + 0.14, g - 0.2), Vector2(-h + 0.45, g - 0.03), Vector2(0, g), Vector2(h - 0.45, g - 0.03), Vector2(h - 0.14, g - 0.2), Vector2(h, g - 0.55), Vector2(h, 0)])
	var teile := maxi(2, roundi((b.x - a.x) / 1.4))
	for i in teile:
		var x0 := a.x + (b.x - a.x) * i / teile
		var x1 := a.x + (b.x - a.x) * (i + 1) / teile
		var xm := (x0 + x1) * 0.5
		for k in rand.size() - 1:
			var p := rand[k]
			var q := rand[k + 1]
			var n := Vector3(0, q.x - p.x, p.y - q.y).normalized()
			if n.dot(Vector3(0, (p.y + q.y) * 0.5 - g * 0.4, (p.x + q.x) * 0.5)) < 0.0:
				n = -n
			for e: Array in [[x0, xm, 0.0, 0.05], [xm, x1, 0.05, 0.0]]:  # zwischen den Bügeln hängt das Tuch leicht durch
				var o := [Vector3(e[0], a.y + p.y, m + p.x) - n * e[2], Vector3(e[1], a.y + p.y, m + p.x) - n * e[3], Vector3(e[1], a.y + q.y, m + q.x) - n * e[3], Vector3(e[0], a.y + q.y, m + q.x) - n * e[2]]
				var nn := (n + Vector3(1.0 if e[2] == 0.0 else -1.0, 0, 0) * -0.12).normalized()
				var c := Color("d9784c") if i % 2 else TUCH
				f.tri("matt", o[0], o[1], o[2], nn, nn, nn, c, c, c)
				f.tri("matt", o[0], o[2], o[3], nn, nn, nn, c, c, c)
	for x: float in [a.x, b.x]:
		var p := PackedVector3Array()
		for q in rand:
			p.append(Vector3(x, a.y + q.y, m + q.x))
		f.platt("matt", p, Vector3(-1 if x == a.x else 1, 0, 0), TUCH.darkened(0.12))


## Zypresse. weit: wenige große Blätter
func _baum_spitz(w: Form, o: Vector3, h: float, weit := false) -> void:
	w.rohr("matt", [o, o + Vector3.UP * h * 0.2], [h * 0.03, h * 0.025], 5, HOLZ, HOLZ)
	w.krone("blatt", o + Vector3.UP * h * 0.56, Vector3(h * 0.13, h * 0.46, h * 0.13), 34 if weit else 80, h * (0.2 if weit else 0.135), Color("235a3c"), Color("5c9c48"), -0.9, weit)


func _baum_rund(w: Form, o: Vector3, g: float, weit := false) -> void:
	var s := Color("7c5138")
	var h := Color("a87a4e")
	w.rohr("matt", [o - Vector3(0, 0.1, 0), o + Vector3(0.02, 0.5, 0.05) * g, o + Vector3(-0.12, 1.8, 0.1) * g, o + Vector3(-0.3, 3.4, 0) * g, o + Vector3(0.1, 5.6, -0.4) * g], [0.36 * g, 0.23 * g, 0.18 * g, 0.15 * g, 0.09 * g], 5 if weit else 8, s, h)
	w.rohr("matt", [o + Vector3(-0.3, 3.4, 0) * g, o + Vector3(-1.5, 5.2, 0.1) * g], [0.12 * g, 0.05 * g], 5, s, h)
	for q: Array in [[Vector3(0.1, 6.4, -0.4), Vector3(2.1, 1.35, 1.9), 120], [Vector3(-1.75, 5.4, 0.1), Vector3(1.4, 0.95, 1.3), 64], [Vector3(1.75, 5.7, 0.3), Vector3(1.35, 0.9, 1.25), 60]]:
		w.krone("blatt", o + q[0] * g, q[1] * g, q[2] / 4 if weit else q[2], (1.7 if weit else 1.1) * g, BLATT_T, BLATT_H, 0.75, weit)


## Haus im Umland, nur zum Ansehen
func _haus_fern(o: Vector3, dreh: float, b: float, t: float, h: float, putz: Color) -> void:
	fern.lage = Transform3D(Basis(Vector3.UP, dreh), o)
	var l := [[0, -b * 0.24, h - 1.7, 0.8, 1.0], [0, b * 0.24, h - 1.7, 0.8, 1.0], [1, 0.0, h - 1.7, 0.8, 1.0], [3, 0.0, h - 1.7, 0.8, 1.0]]
	for w in 4:
		var d := Vector3(cos(PI * 0.5 * w), 0, -sin(PI * 0.5 * w))
		var n := Vector3(sin(PI * 0.5 * w), 0, cos(PI * 0.5 * w))
		var hb := (b if w % 2 == 0 else t) * 0.5
		var m := n * (t if w % 2 == 0 else b) * 0.5
		var u := putz.lerp(PUTZ_UNTEN, 0.6)
		fern.tri("putz", m - d * hb, m + d * hb, m + d * hb + Vector3.UP * h, n, n, n, u, u, putz)
		fern.tri("putz", m - d * hb, m + d * hb + Vector3.UP * h, m - d * hb + Vector3.UP * h, n, n, n, u, putz, putz)
		for q: Array in l:
			if q[0] == w:
				var p: Vector3 = m + d * q[1] + Vector3.UP * q[2] + n * 0.03
				fern.platt("matt", PackedVector3Array([p - d * 0.4, p + d * 0.4, p + d * 0.4 + Vector3.UP, p - d * 0.4 + Vector3.UP]), n, Color("3a3a4c"))
				for s: float in [-1.0, 1.0]:
					var e: Vector3 = p + d * s * 0.62 + n * 0.02
					fern.platt("matt", PackedVector3Array([e - d * 0.2, e + d * 0.2, e + d * 0.2 + Vector3.UP, e - d * 0.2 + Vector3.UP]), n, Color("4fa08c"))
	fern.dach(b + 0.9, t + 0.9, h + 0.03, 1.2 + b * 0.05, ZIEGEL, ZIEGEL_TIEF, HOLZ, true)
	fern.lage = Transform3D.IDENTITY
