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
const EISEN := Color("33323f")
const EICHE := Color("5c3826")
const EICHE_HELL := Color("946544")
const RISS := Color("241009")
const KACHEL := 9.0  # kleiner heißt: weniger Dreiecke außerhalb des Blicks und im Schatten, dafür mehr Aufrufe

var f := Form.new()  # alles in Reichweite, wirft Schatten
var fern := Form.new()  # Umland, ohne Schatten
var _decken: Array = []  # [Umkehrung der Lage, halbe Größe]: darunter ist es drinnen
var _fach := {}
var _ton: Array[Color] = [STEIN, SAND, STEIN_OBEN]  # Mauerwerk: zwei Töne, dazwischen wechselt es, und die Oberkanten
var _feines: Array[MeshInstance3D] = []  # Blätter, die auf niedrigen Stufen fehlen
var _laubstufe := -1
var _lampennetz: Lampennetz  # die festen Lampen, siehe lampennetz.gd
var _regen: Node3D  # nur auf Karten mit "regen" in der Stimmung
var _tritte: Array[Vector4] = []  # [x, Größe, z, Höhenstufe]
var _eckstein := -INF  # so lang ist der erste Stein einer Reihe mindestens, sonst kann er fehlen und an der Ecke klafft ein Loch
static var _werke := {}
static var _farbrauschen: Texture3DRD


func _stoffe() -> void:
	pass


static func werk(id: String) -> ShaderMaterial:
	if id == "blattfein":
		id = "blatt"
	if not _werke.has(id):
		var m := ShaderMaterial.new()
		m.shader = load({"blatt": "res://grafik/farbe_blatt.gdshader", "glut": "res://grafik/farbe_glut.gdshader", "rauch": "res://grafik/rauch.gdshader", "tuch": "res://grafik/farbe_tuch.gdshader", "vogel": "res://grafik/vogel.gdshader"}.get(id, "res://grafik/farbe.gdshader"))
		if m.shader.resource_path.ends_with("farbe.gdshader"):
			m.set_shader_parameter("rausch", farbrauschen())
		if id in ["matt", "putz", "boden"]:
			m.set_shader_parameter("fleck", 0.14 if id == "boden" else 0.1)
			m.set_shader_parameter("putz", 1.0 if id == "putz" else 0.0)
			m.set_shader_parameter("gras", GRAS)
			m.set_shader_parameter("boden", 1.0 if id == "boden" else 0.0)
		_werke[id] = m
	return _werke[id]


## Zufallswerte für die Farbflecken, einmal auf der Grafikkarte gerechnet. Jede Stelle bekommt denselben Wert wie mit der Formel
## in farbrauschen.glsl, darum sitzen alle Flecken, wo sie immer saßen. Ohne Grafikkarte null.
static func farbrauschen() -> Texture3DRD:
	var rd := RenderingServer.get_rendering_device()
	if _farbrauschen or rd == null:
		return _farbrauschen
	var f := RDTextureFormat.new()
	f.texture_type = RenderingDevice.TEXTURE_TYPE_3D
	f.format = RenderingDevice.DATA_FORMAT_R8_UNORM
	f.width = 512
	f.height = 64
	f.depth = 512
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	var bild := rd.texture_create(f, RDTextureView.new())
	var shader := rd.shader_create_from_spirv((load("res://grafik/farbrauschen.glsl") as RDShaderFile).get_spirv())
	var werk := rd.compute_pipeline_create(shader)
	var u := RDUniform.new()
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	u.add_id(bild)
	var satz := rd.uniform_set_create([u], shader, 0)
	var liste := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(liste, werk)
	rd.compute_list_bind_uniform_set(liste, satz, 0)
	rd.compute_list_dispatch(liste, 64, 8, 64)
	rd.compute_list_end()
	for r: RID in [satz, werk, shader]:
		rd.free_rid(r)
	_farbrauschen = Texture3DRD.new()
	_farbrauschen.texture_rd_rid = bild
	return _farbrauschen


## Beim Beenden, sonst meldet Godot ein vergessenes Bild
static func raeume_auf() -> void:
	if _farbrauschen:
		var bild := _farbrauschen.texture_rd_rid
		_farbrauschen.texture_rd_rid = RID()
		RenderingServer.get_rendering_device().free_rid(bild)
		_farbrauschen = null


## Der Boden kommt zuletzt: Danach werden alle Formen zu Netzen.
func _boden(_g: Dictionary) -> void:
	_gelaende()
	for d: Array in _decken:  # welche Decken in welchem Feld überhaupt in Frage kommen
		var m: Vector3 = (d[0] as Transform3D).affine_inverse().origin
		var r := Vector2(d[1].x, d[1].z).length() + 1.0
		for x in range(floori((m.x - r) / 4.0), floori((m.x + r) / 4.0) + 1):
			for z in range(floori((m.z - r) / 4.0), floori((m.z + r) / 4.0) + 1):
				_fach.get_or_add(Vector2i(x, z), []).append(d)
	if _decken:
		f.daempfe(_unter, Color(0.98, 0.9, 0.82))
	for k in 2:
		var n: Dictionary = (fern if k else f).kacheln(120.0 if k else KACHEL)
		for id: String in n:
			var m := MeshInstance3D.new()
			m.name = ("fern_" if k else "") + id
			m.mesh = n[id]
			m.material_override = werk(id.get_slice("_", 0))
			if k or id.begins_with("boden") or id.begins_with("glut"):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if id.begins_with("glut"):
				m.extra_cull_margin = 200.0  # immer mitzeichnen, dann ist der Shader vor dem ersten Blick fertig
			add_child(m)
			if id.begins_with("blattfein"):
				_feines.append(m)
	f = null
	fern = null


func _gelaende() -> void:
	pass


## 1 mitten unter einer Decke, am Rand weich auf 0
func _unter(p: Vector3) -> float:
	var u := 0.0
	var fach := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
	for d: Array in _fach.get(fach, []):
		var q: Vector3 = d[0] * p
		if q.y < 0.0:
			var g: Vector3 = d[1]
			u = maxf(u, clampf(minf(g.x - absf(q.x), g.z - absf(q.z)) * 1.2 + 0.1, 0.0, 1.0))
	return u


func _decke(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	_decken.append([(_b.lage * Transform3D(Basis.IDENTITY, Vector3(m.x, a.y, m.z))).affine_inverse(), (b - a) * 0.5])


## Die Stufe lässt sich jederzeit umstellen, dafür wird nichts neu gebaut
func _process(h: float) -> void:
	super(h)
	if Guete.wert("flaechen") != _laubstufe:
		stelle_laub(Guete.wert("flaechen"))


func stelle_laub(stufe: int) -> void:
	_laubstufe = stufe
	for m in _feines:
		m.visible = stufe >= 2
	if _regen:
		_regen.stelle(stufe)
	werk("blatt").set_shader_parameter("duenn", 0.0 if stufe >= 2 else 1.0)


func _enter_tree() -> void:
	var st := _stimmung()
	if st.has("regen") and _regen == null:
		_regen = load("res://grafik/regen.gd").new(karte, st["regen"])
		add_child(_regen)
	for id: String in ["matt", "putz", "boden"]:  # diese Stoffe teilen sich alle Karten
		werk(id).set_shader_parameter("nass", 1.0 if _regen else 0.0)
		if _regen:
			werk(id).set_shader_parameter("dach", _regen.dach)
			werk(id).set_shader_parameter("lage", _regen.lage)
	if _lampennetz == null:
		_lampennetz = Lampennetz.new(self, _feuer)
	_lampennetz.an()
	stelle_laub(Guete.wert("flaechen"))
	werk("tuch").set_shader_parameter("wind", _stimmung().get("wind", 1.0))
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
	if s.has("himmel"):  # eigene Tageszeit
		hm.shader = load("res://grafik/stimmung_himmel.gdshader")
		for k: String in s["himmel"]:
			hm.set_shader_parameter(k, Color(s["himmel"][k]) if s["himmel"][k] is String else s["himmel"][k])
		hm.set_shader_parameter("sonne", _sonne.basis.z)
	else:
		hm.shader = load("res://grafik/verlauf.gdshader")
	if s.has("leuchten"):
		_wetterleuchten(s["leuchten"])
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
	e.fog_density = w.call("nebel_dicht", 0.75)
	e.fog_sky_affect = 0.0
	e.glow_intensity = 0.25
	e.glow_hdr_threshold = 1.1
	e.volumetric_fog_density = 0.003
	e.volumetric_fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_saturation = w.call("satt", 1.12)
	_umwelt = e
	var u := WorldEnvironment.new()
	u.environment = e
	add_child(u)


## bucht: Halbachsen einer Bucht. Darin ist das Wasser türkis, am Ufer hell, nach vorn (+z) wird es tiefblau.
func _meer(y: float, bucht := Vector2.ZERO) -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(1600, 1600)
	m.mesh = p
	m.position.y = y
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = load("res://grafik/meer.gdshader")
	m.material_override.set_shader_parameter("bucht", bucht)
	var see: Dictionary = _stimmung().get("see", {})
	if see.has("glanz"):
		var zur := Basis.from_euler(Vector3(deg_to_rad(_stimmung()["hoch"]), deg_to_rad(_stimmung()["seite"]), 0)).z
		m.material_override.set_shader_parameter("zur_sonne", Vector2(zur.x, zur.z).normalized())
	for k: String in see:
		m.material_override.set_shader_parameter(k, Color(see[k]) if see[k] is String else see[k])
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


# --- Mauerwerk ---

## Wand aus einzelnen Steinen in Lagen, oben Deckplatten. lang: Achse, an der sie entlangläuft
func _mauerwerk(a: Vector3, b: Vector3, lang: int, lage_h := 0.46, deckel := 0.17, breit := 0.8, ueber := 0.04) -> void:
	var quer := 2 - lang
	var kern_a := a
	var kern_b := b
	kern_a[quer] += 0.07
	kern_b[quer] -= 0.07
	kern_a[lang] += 0.03
	kern_b[lang] -= 0.03
	kern_b.y -= deckel * 0.6
	_glatt("matt", kern_a, kern_b, _ton[0].darkened(0.42), _ton[0].darkened(0.32))
	var hoch := b.y - a.y - deckel
	var lagen := maxi(1, roundi(hoch / lage_h))
	var y := a.y
	for r in lagen + (1 if deckel > 0.0 else 0):
		var kappe := r == lagen
		var h := deckel if kappe else hoch / lagen
		if not kappe and r < lagen - 1:
			h *= f.z(0.88, 1.12)
		if r == lagen - 1:
			h = a.y + hoch - y
		var x := a[lang] - (breit * f.z(0.25, 0.6) if r % 2 and not kappe else 0.0)
		while x < b[lang] - 0.02:
			var l := breit * (f.z(1.1, 1.6) if kappe else f.z(0.65, 1.3))
			var x1 := maxf(x + l, a[lang] + _eckstein)
			if b[lang] - x1 < breit * 0.4:
				x1 = b[lang]
			var p := a
			var q := b
			p.y = y + (0.0 if r else -0.06)
			q.y = y + h - 0.006
			p[lang] = maxf(x, a[lang]) + 0.006
			q[lang] = x1 - 0.006
			var e := ueber if kappe else f.z(-0.022, 0.012)
			p[quer] -= e
			q[quer] += ueber if kappe else f.z(-0.022, 0.012)
			if q[lang] - p[lang] > 0.08:
				var ton := _ton[0].lerp(_ton[1], f.z(0.2, 0.55)).darkened(f.z(0, 0.06))
				if wuerfel(5) == 0:
					f.stein("matt", p, q, ton, _ton[2], 0.03, 2, 0.028)
				else:
					f.quader("matt", p, q, ton, _ton[2])
			x = x1
		y += h


## Unterkante der Öffnung an der Stelle x von ihrer Mitte aus, mit Bogen
static func _bogen(l: Array, x: float) -> float:
	var hb: float = l[1] * 0.5
	return l[3] - l[4] + l[4] * sqrt(maxf(0.0, 1.0 - x * x / (hb * hb)))


## Schmale Seite einer Wand. Knickt in denselben Höhen wie die Wand, sonst klafft an krummen Wänden ein Spalt.
func _stirn(x: float, von: float, bis: float, y0: float, y1: float, d: float, s: float, farbe: Color) -> void:
	var n := maxi(1, ceili((y1 - y0) / 0.9))
	var y := [von]
	for k in range(1, n):
		var h := lerpf(y0, y1, float(k) / n)
		if h > von + 0.01 and h < bis - 0.01:
			y.append(h)
	y.append(bis)
	for k in y.size() - 1:
		f.platt("putz", PackedVector3Array([Vector3(x, y[k], -d), Vector3(x, y[k], d), Vector3(x, y[k + 1], d), Vector3(x, y[k + 1], -d)]), Vector3(s, 0, 0), farbe)


## Verputzte Wand mit Öffnungen entlang x, +z ist außen. Öffnung: [Mitte, Breite, unten, oben, Bogenhöhe, Art]
func _lochwand(x0: float, x1: float, y0: float, y1: float, dick: float, loecher: Array, unten: Color, oben: Color, innen: Color) -> void:
	var us := [x0, x1]
	for l: Array in loecher:
		if l[5] == "blind":
			continue
		var n := 12 if l[4] > 0.0 else 1
		for i in n + 1:
			us.append(l[0] - l[1] * 0.5 * cos(PI * i / n))
	us = Form._dicht(us, 0.8)
	var d := dick * 0.5
	var ton := func(y: float, vorn: bool) -> Color: return (unten.lerp(oben, clampf((y - y0) / 1.3, 0.0, 1.0)) if y0 < 1.0 else oben) if vorn else innen
	# Höhen, in denen eine senkrechte Kante knickt. Nachbarn teilen sie sich, sonst klaffen an krummen Wänden Risse.
	var stufen := maxi(1, ceili((y1 - y0) / 0.9))
	var kante := func(x: float, von: float, bis: float) -> Array:
		var r := [von]
		for k in range(1, stufen):
			r.append(lerpf(y0, y1, float(k) / stufen))
		for l: Array in loecher:
			if l[5] != "blind" and absf(absf(x - l[0]) - l[1] * 0.5) < 0.001:
				r.append_array([l[2], l[3] - l[4]])
		r = r.filter(func(h: float) -> bool: return h == von or (h > von + 0.001 and h < bis - 0.001))
		r.append(bis)
		r.sort()
		return r
	for i in us.size() - 1:
		var u: float = us[i]
		var v: float = us[i + 1]
		var loch := []
		for l: Array in loecher:
			if l[5] != "blind" and absf((u + v) * 0.5 - l[0]) < l[1] * 0.5:
				loch = l
		var teile := [[y0, y0, y1, y1]]
		if loch:
			var ou := _bogen(loch, u - loch[0])
			var ov := _bogen(loch, v - loch[0])
			teile = [[ou, ov, y1, y1]]
			if loch[2] > y0 + 0.01:
				teile.append([y0, y0, loch[2], loch[2]])
				f.platt("putz", PackedVector3Array([Vector3(u, loch[2], -d), Vector3(v, loch[2], -d), Vector3(v, loch[2], d), Vector3(u, loch[2], d)]), Vector3.UP, oben)
			f.platt("putz", PackedVector3Array([Vector3(u, ou, -d), Vector3(v, ov, -d), Vector3(v, ov, d), Vector3(u, ou, d)]), Vector3(ov - ou, -(v - u), 0).normalized(), oben.darkened(0.08))
		for t: Array in teile:
			var links: Array = kante.call(u, t[0], t[2])
			var rechts: Array = kante.call(v, t[1], t[3])
			for vorn: bool in [true, false]:
				var z := d if vorn else -d
				var nn := Vector3(0, 0, 1 if vorn else -1)
				var i0 := 0
				var i1 := 0
				while i0 < links.size() - 1 or i1 < rechts.size() - 1:  # beide Kanten wie eine Leiter hinauf
					var a0: float = links[i0]
					var a1: float = rechts[i1]
					var c := [ton.call(a0, vorn), ton.call(a1, vorn)]
					if i1 == rechts.size() - 1 or (i0 < links.size() - 1 and links[i0 + 1] <= rechts[i1 + 1]):
						i0 += 1
						f.tri("putz", Vector3(u, a0, z), Vector3(v, a1, z), Vector3(u, links[i0], z), nn, nn, nn, c[0], c[1], ton.call(links[i0], vorn))
					else:
						i1 += 1
						f.tri("putz", Vector3(u, a0, z), Vector3(v, a1, z), Vector3(v, rechts[i1], z), nn, nn, nn, c[0], c[1], ton.call(rechts[i1], vorn))
	for l: Array in loecher:  # Laibungen
		if l[5] == "blind":
			continue
		for s: float in [-1.0, 1.0]:
			var x: float = l[0] + s * l[1] * 0.5
			_stirn(x, l[2], l[3] - l[4], y0, y1, d, -s, oben.darkened(0.06))
	for x: float in [x0, x1]:
		_stirn(x, y0, y1, y0, y1, d, -1.0 if x == x0 else 1.0, oben)
	f.platt("putz", PackedVector3Array([Vector3(x0, y1, -d), Vector3(x1, y1, -d), Vector3(x1, y1, d), Vector3(x0, y1, d)]), Vector3.UP, oben)


## Steinbogen um ein Tor, durch die ganze Wand
## Bohlentür, deren Bretter dem Bogen folgen. Der Rand steckt unter den Steinen von _steinbogen, so bleibt kein Spalt.
## vorn = Tiefe der Vorderseite, muss hinter der Vorderseite der Bogensteine liegen
func _bogentuer(l: Array, y0: float, vorn: float, bretter: int, farbe: Color) -> void:
	var ganz: float = l[1] + 0.1
	var groesser := [l[0], ganz, l[2], l[3] + 0.05, l[4] + 0.05, l[5]]  # Rand liegt unter den Bogensteinen
	var breit := ganz / bretter
	for i in bretter:
		var x0 := -ganz * 0.5 + breit * i
		var ton := farbe.darkened(f.z(0, 0.2))
		var z := vorn - 0.004 * (i % 2)
		var teile := 4
		for k in teile:
			var a := x0 + 0.014 + (breit - 0.028) * k / teile
			var b := x0 + 0.014 + (breit - 0.028) * (k + 1) / teile
			f.platt("matt", PackedVector3Array([Vector3(l[0] + a, y0, z), Vector3(l[0] + b, y0, z), Vector3(l[0] + b, _bogen(groesser, b), z), Vector3(l[0] + a, _bogen(groesser, a), z)]), Vector3.BACK, ton)
		for s: float in [-1.0, 1.0]:  # abgeschrägte Kanten bilden die Fuge
			var innen := x0 + breit * 0.5 + s * (breit * 0.5 - 0.014)
			var aussen := x0 + breit * 0.5 + s * breit * 0.5
			f.platt("matt", PackedVector3Array([Vector3(l[0] + innen, y0, z), Vector3(l[0] + aussen, y0, vorn - 0.013), Vector3(l[0] + aussen, _bogen(groesser, aussen), vorn - 0.013), Vector3(l[0] + innen, _bogen(groesser, innen), z)]), Vector3(s, 0, 1).normalized(), ton.lightened(0.12) if s < 0.0 else ton.darkened(0.35))


func _steinbogen(l: Array, y0: float, dick: float, breit := 0.3) -> void:
	var hb: float = l[1] * 0.5
	var fuss: float = l[3] - l[4]
	var d := dick * 0.5
	var ton := func() -> Color: return _ton[0].lerp(_ton[1], f.z(0.4, 0.65))
	var n := maxi(7, roundi(PI * (hb + 0.15) / 0.36)) | 1
	var weit: float = PI * (hb + l[4] + breit) * 0.5 / n
	var alt := f.lage
	for i in n:
		var w := PI * (i + 0.5) / n
		var o := Vector3(l[0] + cos(w) * (hb + breit * 0.5 - 0.02), fuss + sin(w) * (l[4] + breit * 0.5 - 0.02), 0)
		var auf := Vector2(cos(w) / hb, sin(w) / l[4]).normalized()
		f.lage = alt * Transform3D(Basis(Vector3.BACK, atan2(auf.y, auf.x) - PI * 0.5), o)
		f.stein("matt", Vector3(-weit * 0.5, -breit * 0.5, -d - f.z(0.02, 0.04)), Vector3(weit * 0.5, breit * f.z(0.48, 0.58), d + f.z(0.05, 0.085)), ton.call(), _ton[2], 0.07, 1, 0.022)
	f.lage = alt
	for s: float in [-1.0, 1.0]:
		var y := y0
		while y < fuss - 0.1:
			var h := minf(f.z(0.26, 0.4), fuss - y)
			if fuss - y - h < 0.12:
				h = fuss - y
			var innen: float = l[0] + s * (hb - 0.02)
			var aussen := innen + s * f.z(0.27, 0.42)
			f.stein("matt", Vector3(minf(innen, aussen), y - (0.05 if y == y0 and y0 < 1.0 else 0.0), -d - f.z(0.02, 0.04)), Vector3(maxf(innen, aussen), y + h - 0.006, d + f.z(0.05, 0.085)), ton.call(), _ton[2], 0.05, 2, 0.022)
			y += h


## Brett, Sturz und Läden. laden: -1 links, 1 rechts, 0 beide, 2 keine. zu: Läden geschlossen vor der Wand
func _fenster(l: Array, dick: float, farbe: Color, laden := 0, zu := false) -> void:
	var hb: float = l[1] * 0.5
	var u: float = l[2]
	var o: float = l[3]
	var d := dick * 0.5
	var tief := 0.06 if zu else dick + 0.1
	var z := d + 0.03 if zu else 0.025
	f.balken("matt", Vector3(l[0] - hb - 0.12, u - 0.045, z), Vector3(l[0] + hb + 0.12, u - 0.045, z), tief + (0.1 if zu else 0.06), 0.1, HOLZ, Vector3.UP, 0.02)
	if l[4] == 0.0:
		f.balken("matt", Vector3(l[0] - hb - 0.14, o + 0.065, z), Vector3(l[0] + hb + 0.14, o + 0.065, z), tief + 0.02, 0.14, HOLZ.darkened(0.15), Vector3.UP, 0.02)
	var alt := f.lage
	for s: float in [-1.0, 1.0]:
		if laden == 2 or (laden != 0 and float(laden) != s):
			continue
		var ton := farbe.darkened(f.z(0, 0.12))
		var hoch := o - u - 0.04 - float(l[4]) * 0.4
		var weit := minf(hb * 0.96, 0.52)
		if zu:
			f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(l[0], (u + o) * 0.5, d + 0.035))
		else:
			f.lage = alt * Transform3D(Basis(Vector3.UP, -s * f.z(0.12, 0.3)) * Basis(Vector3.BACK, f.z(-0.03, 0.03)), Vector3(l[0] + s * (hb + 0.02), u + 0.02 + hoch * 0.5, d + 0.045))
		for i in 3:
			var x := s * weit * (i + 0.5) / 3.0
			f.balken("matt", Vector3(x, -hoch * 0.5, 0), Vector3(x, hoch * 0.5, 0), weit / 3.0 - 0.008, 0.045, ton.darkened(f.z(0, 0.12)), Vector3.BACK)
		for y: float in [-0.32, 0.32]:
			f.balken("matt", Vector3(s * 0.01, y * hoch, 0.035), Vector3(s * weit * 0.98, y * hoch, 0.035), 0.09, 0.035, ton.darkened(0.2), Vector3.BACK)
		f.lage = alt


## Ecke des Hauses aus großen Steinen, abwechselnd lang und kurz. aussen: Vorzeichen nach x und z
func _ecksteine(o: Vector3, aussen: Vector2, y0: float, y1: float) -> void:
	var y := y0
	var i := wuerfel(2)
	while y < y1 - 0.15:
		var h := minf(f.z(0.28, 0.42), y1 - y)
		if y < 1.0 or f.wuerfel.randf() < 0.78:
			var lx := (0.62 if i % 2 else 0.34) * f.z(0.85, 1.15)
			var lz := (0.34 if i % 2 else 0.62) * f.z(0.85, 1.15)
			var a := o + Vector3(aussen.x * 0.05, y, aussen.y * 0.05)
			var b := o + Vector3(-aussen.x * lx, y + h - 0.008, -aussen.y * lz)
			# hohl im Winkel: zwei Steine, damit innen im Raum nichts herausschaut
			f.quader("matt", Vector3(minf(a.x, b.x), y, minf(a.z, a.z - aussen.y * 0.16)), Vector3(maxf(a.x, b.x), b.y, maxf(a.z, a.z - aussen.y * 0.16)), STEIN.lerp(SAND, f.z(0.35, 0.6)), STEIN_OBEN, 0.02, 0.025)
			f.stein("matt", Vector3(minf(a.x, a.x - aussen.x * 0.16), y + 0.022, minf(a.z - aussen.y * 0.01, b.z)), Vector3(maxf(a.x, a.x - aussen.x * 0.16) - 0.004, b.y - 0.03, maxf(a.z - aussen.y * 0.01, b.z)), STEIN.lerp(SAND, f.z(0.35, 0.6)), STEIN_OBEN, 0.02, 0.025)
		y += h
		i += 1


## Pultdach, hoch bei z0 und niedrig bei z1, mit Sparren an der Traufe
func _pultdach(x0: float, x1: float, z0: float, z1: float, y: float, hoch: float, reihen: int) -> void:
	var auf := Vector3(0, hoch, z0 - z1).normalized()
	var n := auf.cross(Vector3.RIGHT).normalized()
	if n.y < 0.0:
		n = -n
	var e := [Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y + hoch, z0), Vector3(x0, y + hoch, z0)]
	f.platt("matt", PackedVector3Array(e), n, ZIEGEL_TIEF)
	f.platt("matt", PackedVector3Array(e.map(func(p: Vector3) -> Vector3: return p - n * 0.05)), -n, HOLZ.darkened(0.25))
	var weit := (z1 - z0) / absf(auf.z)
	for k in reihen:
		var teile := maxi(2, roundi((x1 - x0) / 1.4))
		var alt_x := x0
		for i in teile:
			var neu := x1 if i == teile - 1 else x0 + (x1 - x0) * (i + 1 + f.z(-0.2, 0.2) + (0.22 if k % 2 else -0.12)) / teile
			var s0: float = weit * k / reihen - (0.12 if k == 0 else 0.06) - f.z(0, 0.03)
			var s1 := minf(weit * (k + 1.2) / reihen, weit)
			var q := [Vector3(alt_x, y, z1) + auf * s0, Vector3(neu, y, z1) + auf * s0, Vector3(neu, y, z1) + auf * s1, Vector3(alt_x, y, z1) + auf * s1]
			var o := [q[0] + n * 0.14, q[1] + n * 0.14, q[2] + n * 0.035, q[3] + n * 0.035]
			q = q.map(func(p: Vector3) -> Vector3: return p - n * 0.03)
			var fl := [PackedVector3Array(q), PackedVector3Array(o)]
			for m in 4:
				fl.append(PackedVector3Array([q[m], q[(m + 1) % 4], o[(m + 1) % 4], o[m]]))
			var c := ZIEGEL.lerp(ZIEGEL_TIEF, f.z(0, 0.22)) if f.wuerfel.randf() > 0.3 else ZIEGEL.lightened(f.z(0.03, 0.1))
			f.koerper("matt", fl, 0.025, c, c.lightened(0.06), 0.0)
			alt_x = neu
	for i in ceili((x1 - x0) / 0.75):
		var x := x0 + 0.25 + i * (x1 - x0 - 0.5) / maxf(ceili((x1 - x0) / 0.75) - 1, 1)
		var o := Vector3(x, y, z1) - n * 0.12
		f.balken("matt", o + auf * 0.9, o + auf * 0.06, 0.12, 0.14, HOLZ, n)
	for x: float in [x0, x1]:  # Ortgang
		f.balken("matt", Vector3(x, y, z1) + n * 0.1 - auf * 0.08, Vector3(x, y, z1) + n * 0.1 + auf * weit, 0.2, 0.15, ZIEGEL.darkened(0.08), n, 0.04)


# --- Kleines an den Wänden, ohne Kollision ---

func _holzfass(t: Transform3D) -> void:
	var alt := f.lage
	f.lage = alt * t
	var hoehen := [0.0, 0.16, 0.34, 0.61, 0.79, 0.95]
	var r := [0.35, 0.405, 0.44, 0.44, 0.405, 0.35]
	var zahl := 12
	for k in zahl:  # Dauben Kante an Kante, dazwischen nur ein Farbwechsel
		var c := Color("b8763f").darkened([0.0, 0.12, 0.05][k % 3])
		var a := Vector3(cos(TAU * k / zahl), 0, sin(TAU * k / zahl))
		var b := Vector3(cos(TAU * (k + 1) / zahl), 0, sin(TAU * (k + 1) / zahl))
		var m := (a + b).normalized()
		for i in 5:
			var p := PackedVector3Array([a * r[i] + Vector3.UP * hoehen[i], b * r[i] + Vector3.UP * hoehen[i], b * r[i + 1] + Vector3.UP * hoehen[i + 1], a * r[i + 1] + Vector3.UP * hoehen[i + 1]])
			f.platt("matt", p, (m + Vector3.UP * (r[i] - r[i + 1]) * 2.0).normalized(), c)
	for y: Array in [[0.13, 0.19, 0.405], [0.76, 0.82, 0.405]]:
		f.dreh("matt", [Vector2(y[2] - 0.05, y[0] - 0.015), Vector2(y[2] + 0.016, y[0] - 0.015), Vector2(y[2] + 0.016, y[1] + 0.015), Vector2(y[2] - 0.05, y[1] + 0.015)], zahl, [Color("5f5a68")])
	f.dreh("matt", [Vector2(0.35, 0.95), Vector2(0.3, 0.95)], zahl, [Color("cf9458")])
	f.dreh("matt", [Vector2(0.3, 0.95), Vector2(0.3, 0.915), Vector2(0.0, 0.915)], zahl, [Color("7c4c30"), Color("a86c3c")])
	f.dreh("matt", [Vector2(0.0, 0.004), Vector2(0.35, 0.004)], zahl, [Color("a86c3c")])
	f.lage = alt


func _krug(o: Vector3, g: float, c: Color) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, f.z(0, TAU)).scaled(Vector3.ONE * g), o)
	f.dreh("matt", [Vector2(0.1, 0), Vector2(0.13, 0.03), Vector2(0.24, 0.25), Vector2(0.29, 0.45), Vector2(0.27, 0.6), Vector2(0.15, 0.74), Vector2(0.09, 0.82), Vector2(0.09, 0.95), Vector2(0.14, 0.99), Vector2(0.13, 1.02), Vector2(0.07, 1.0)], 12, [c, c, c, Color("f0d9a8"), c, c, c, c.lightened(0.1)])
	f.dreh("matt", [Vector2(0.09, 0.985), Vector2(0.0, 0.985)], 12, [c.darkened(0.6)])
	for s: float in [-1.0, 1.0]:
		f.rohr("matt", [Vector3(s * 0.09, 0.92, 0), Vector3(s * 0.24, 0.9, 0), Vector3(s * 0.26, 0.76, 0), Vector3(s * 0.21, 0.64, 0)], [0.025, 0.025, 0.025, 0.025], 5, c, c)
	f.lage = alt


## Niedriger Busch, damit sich niemand dahinter verstecken kann
func _busch(o: Vector3, r: float, bunt := Color.TRANSPARENT) -> void:
	f.krone("blatt", o + Vector3.UP * r * 0.42, Vector3(r, r * 0.62, r), 74, r * 0.66, Color("2f6f3a"), Color("86bf3e"), 0.5, true)
	if bunt.a > 0.0:
		for i in 16:
			var w := i * 2.4
			var y := f.z(0.35, 0.95)
			var n := Vector3(cos(w) * sqrt(1.0 - y * y), y, sin(w) * sqrt(1.0 - y * y))
			_bluete(o + Vector3.UP * r * 0.42 + n * Vector3(r, r * 0.62, r) * 1.08, r * 0.16, bunt)


func _bluete(o: Vector3, g: float, c: Color) -> void:
	for k in 5:
		var r := Vector3(cos(TAU * k / 5.0), 0.35, sin(TAU * k / 5.0))
		f.blatt_klein("blatt", o, r.normalized(), Vector3.UP, g, g * 0.9, c.darkened(0.15), c)


func _blume(o: Vector3, h: float, c: Color) -> void:
	f.blatt_klein("blatt", o, Vector3.UP, Vector3.BACK, h, 0.02, Color("7f9238"), Color("7f9238"))
	_bluete(o + Vector3(0.02, h, 0), 0.06, c)


const ROT := [Color("b01f52"), Color("ff4f86")]
const EFEU := [Color("2d6b34"), Color("8cc43c")]
const FLIEDER := [Color("7a4fb0"), Color("c79cf0")]
const WEISS := [Color("cdbfae"), Color("fff6e6")]


## Üppige Ranke auf einer Wand: folgt den Punkten, +z zeigt von der Wand weg. dicht: Ballen je Meter
func _ranke(punkte: Array, breit: float, farben: Array, dicht := 8.0, stamm := true) -> void:
	if stamm:
		var p := punkte.map(func(v: Vector3) -> Vector3: return v + Vector3(0, 0, 0.05))
		f.rohr("matt", p, punkte.map(func(_v: Vector3) -> float: return 0.045), 5, HOLZ.darkened(0.1), HOLZ)
	var ganz := 0.0
	for i in punkte.size() - 1:
		ganz += (punkte[i] as Vector3).distance_to(punkte[i + 1])
	var zahl := ceili(ganz * dicht)
	for i in zahl:
		var u := (i + f.z(0.0, 0.9)) / zahl * ganz
		var o: Vector3 = punkte[0]
		for k in punkte.size() - 1:
			var l := (punkte[k] as Vector3).distance_to(punkte[k + 1])
			if u <= l or k == punkte.size() - 2:
				o = (punkte[k] as Vector3).lerp(punkte[k + 1], clampf(u / l, 0.0, 1.0))
				break
			u -= l
		var b := breit * (0.45 + 0.55 * sin(PI * (0.12 + 0.8 * i / zahl)))
		o += Vector3(f.z(-b, b), f.z(-b, b) * 0.6, f.z(0.0, 0.07))
		var gruen: bool = i % 4 == 0 and farben != EFEU
		var tief: Color = EFEU[0] if gruen else farben[0]
		var hell: Color = EFEU[1] if gruen else farben[1]
		var r := Vector3(f.z(0.2, 0.34), f.z(0.15, 0.24), f.z(0.12, 0.2))
		for k in 17:
			var y := 1.0 - 1.7 * (k + 0.5) / 17.0
			var w := k * 2.39996 + i
			var n := Vector3(sqrt(1.0 - y * y) * cos(w), y, sqrt(1.0 - y * y) * absf(sin(w)))
			var d := (Vector3.DOWN * 0.6 + n * 0.7 + Vector3(f.z(-0.3, 0.3), 0, f.z(0.0, 0.3))).normalized()
			var c := tief.lerp(hell, clampf(0.45 + y * 0.45 + f.z(-0.15, 0.15), 0, 1))
			f.blatt_klein("blatt", o + n * r * 0.8, d, n, f.z(0.18, 0.25), 0.15, c.darkened(0.16), c.lightened(0.05))


## Baum wie auf der Probeszene, der Stamm hat Kollision
func _baum_nah(o: Vector3, g: float) -> void:
	var s := Color("7c5138")
	var h := Color("a87a4e")
	var p := func(x: float, y: float, w: float) -> Vector3: return o + Vector3(x, y, w) * g
	f.rohr("matt", [p.call(0, -0.1, 0), p.call(0.02, 0.5, 0.03), p.call(-0.05, 1.8, 0.05), p.call(-0.1, 3.4, 0), p.call(-0.02, 4.8, -0.3), p.call(0.2, 6.6, -0.5)], [0.36 * g, 0.24 * g, 0.19 * g, 0.16 * g, 0.13 * g, 0.08 * g], 9, s, h)
	f.rohr("matt", [p.call(-0.1, 3.3, 0), p.call(-1.0, 4.4, 0.2), p.call(-1.7, 5.8, 0.1)], [0.12 * g, 0.09 * g, 0.05 * g], 7, s, h)
	f.rohr("matt", [p.call(-0.05, 4.3, -0.15), p.call(0.8, 5.5, 0.1), p.call(1.6, 6.4, 0.2)], [0.1 * g, 0.08 * g, 0.05 * g], 7, s, h)
	f.krone("blatt", p.call(0.1, 7.5, -0.4), Vector3(2.1, 1.35, 1.9) * g, 150, 1.0 * g, BLATT_T, BLATT_H)
	f.krone("blatt", p.call(-1.75, 6.2, 0.1), Vector3(1.35, 0.9, 1.25) * g, 80, 0.85 * g, BLATT_T, BLATT_H)
	f.krone("blatt", p.call(1.75, 6.75, 0.3), Vector3(1.3, 0.85, 1.2) * g, 76, 0.85 * g, BLATT_T, BLATT_H)
	for i in 3:
		var w := TAU * i / 3.0 + 0.4
		f.rohr("matt", [o + Vector3(cos(w) * 0.1, 0.35, sin(w) * 0.1), o + Vector3(cos(w) * 0.5, -0.06, sin(w) * 0.5)], [0.16 * g, 0.05 * g], 6, s, s)


## Darf hier etwas aus dem Boden wachsen? Jede Karte sagt selbst, wo Erde ist.
func _waechst(_o: Vector3) -> bool:
	return true


## Bewuchs am Fuß aller Wände dieser Arten: Halme, kleine Blätter, ab und zu eine Blüte. In Büscheln mit Lücken,
## nie höher als ein Knie, nur Zierde. farben: [Halm unten, Halm oben, Blatt], bluete: Farbe oder null
func _saum(arten: Array, farben: Array, bluete: Variant = null, dicht := 1.0) -> void:
	var alt := f.lage
	f.lage = Transform3D.IDENTITY
	for i in karte.fest:
		if not karte.arten[i] in arten or karte.kern_von[i].y > 0.15 or karte.kern_bis[i].y < 0.5:
			continue
		var h := (karte.kern_bis[i] - karte.kern_von[i]) * 0.5
		var t := _ort((karte.kern_von[i] + karte.kern_bis[i]) * 0.5, karte.winkel[i])
		t.origin.y = 0.0
		for seite: Array in [[Vector3.RIGHT, Vector3.BACK, h.x, h.z], [Vector3.RIGHT, Vector3.FORWARD, h.x, h.z], [Vector3.BACK, Vector3.RIGHT, h.z, h.x], [Vector3.BACK, Vector3.LEFT, h.z, h.x]]:
			var x: float = -seite[2] + f.z(0.0, 0.3)
			var welle := f.z(0, TAU)
			while x < seite[2]:
				var stark := 0.55 + 0.45 * sin(x * 1.7 + welle) * cos(x * 0.6 + welle * 2.0)
				var n: Vector3 = t.basis * seite[1]
				var o: Vector3 = t * (seite[0] * x + seite[1] * (seite[3] + f.z(0.03, 0.1)))
				x += f.z(0.16, 0.36) / dicht * (1.6 - stark * 0.8)
				if f.wuerfel.randf() > stark + 0.45 or not _waechst(o + n * 0.12):
					continue
				var quer := Vector3.UP.cross(n)
				if f.wuerfel.randf() < 0.55:  # Halme
					for k in 5 + int(stark * 3.0):
						var d := (Vector3.UP + n * f.z(0.1, 0.7) + quer * f.z(-0.5, 0.5)).normalized()
						var ton: Color = (farben[0] as Color).lerp(farben[1], f.z(0.2, 1.0))
						f.blatt_klein("blatt", o + quer * f.z(-0.1, 0.1) + n * f.z(0, 0.08) - Vector3(0, 0.02, 0), d, (Vector3.UP + n).normalized(), f.z(0.18, 0.28) + maxf(stark, 0.0) * f.z(0.05, 0.24), 0.06, farben[0], ton)
				else:  # kleine Blätter, flach und nach außen
					for k in 5 + int(stark * 4.0):
						var d := (n * f.z(0.3, 1.0) + quer * f.z(-1.0, 1.0) + Vector3.UP * f.z(0.15, 0.9)).normalized()
						var ton: Color = (farben[2] as Color).lerp(farben[1], f.z(0.0, 0.35))
						f.blatt_klein("blatt", o + Vector3(0, f.z(-0.01, 0.05), 0), d, (Vector3.UP * 1.4 + n * 0.5).normalized(), f.z(0.15, 0.24) + maxf(stark, 0.0) * 0.1, f.z(0.11, 0.17), ton.darkened(0.25), ton)
					if bluete != null and f.wuerfel.randf() < 0.14:
						_bluete(o + n * 0.12 + Vector3(0, f.z(0.1, 0.18), 0), 0.045, bluete)
	f.lage = alt


## Trittstein, der kaum aus dem Boden schaut
func _trittstein(o: Vector3, g: float) -> void:
	var stufe := 0
	for q: Vector4 in _tritte:  # kaum aufeinander, und Nachbarn sind nie gleich hoch, sonst flimmern sie
		var w := Vector2(q.x - o.x, q.z - o.z).length()
		if w < (q.y + g) * 0.85:
			return
		if w < (q.y + g) * 1.4:
			stufe |= 1 << int(q.w)
	var frei := 0
	while stufe & (1 << frei):
		frei += 1
	_tritte.append(Vector4(o.x, g, o.z, frei))
	var alt := f.lage
	f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), o)
	f.stein("matt", Vector3(-g, -0.08, -g * 0.8), Vector3(g, 0.028 + frei * 0.006, g * 0.8), STEIN.lerp(SAND, 0.5), STEIN_OBEN, 0.004, 4, 0.02)
	f.lage = alt


## Flamme aus drei bis fünf Zungen, unten gelb, an den Spitzen rot. g = ungefähre halbe Höhe
func _flamme(o: Vector3, g: float, zungen := 4) -> void:
	for k in zungen + 1:
		var mitte := k == zungen
		var w := TAU * k / zungen + f.z(-0.4, 0.4)
		var r := Vector3.ZERO if mitte else Vector3(cos(w), 0, sin(w)) * g * 0.32
		var h := g * (1.9 if mitte else f.z(0.9, 1.4))
		var d := g * (0.36 if mitte else f.z(0.2, 0.27))
		var neig := Vector3(f.z(-0.12, 0.12), 0, f.z(-0.12, 0.12)) * g - r * 0.35
		var punkte := []
		var radien := []
		for i in 6:
			var t := i / 5.0
			punkte.append(o + r + neig * t * t + Vector3(0, h * t, 0))
			radien.append(d * [0.55, 1.0, 0.86, 0.55, 0.26, 0.0][i])
		f.rohr("glut", punkte, radien, 7, Color("fff0a0", 0.0) if mitte else Color("ffcf52", 0.0), Color("ff8a1e", 1.0) if mitte else Color("f0521a", 1.0))


## Dünner Rauch über einem Schornstein. Er beginnt erst an der Mündung und verdeckt niemanden.
func _rauch(o: Vector3, ballen := 7) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in ballen:
		for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_color(Color(1, 1, 1, float(k) / ballen))
			st.set_uv(e)
			st.add_vertex(Vector3(e.x - 0.5, e.y - 0.5, k * 0.2) * 0.1)
	var m := MeshInstance3D.new()
	m.name = "rauch"
	m.mesh = st.commit()
	m.position = o
	m.material_override = werk("rauch")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 200.0  # immer mitzeichnen, dann ist der Shader vor dem ersten Blick fertig
	add_child(m)


## Grob behauener Balken von a nach b: leicht krumm, unregelmäßige Fasen vom Beil, Risse als echte Rillen
func _balken_grob(a: Vector3, b: Vector3, breit: float, hoch: float, krumm := 0.0, auf := Vector3.UP) -> void:
	var alt := f.lage
	var d := (b - a).normalized()
	var x := auf.cross(d).normalized()
	var y := d.cross(x)
	f.lage = alt * Transform3D(Basis(x, y, d), a)
	var l := a.distance_to(b)
	var n := maxi(3, roundi(l / 0.62))
	var ton := EICHE.lerp(EICHE_HELL, f.z(0.0, 0.45))
	var risse := []  # je Seite: wo der Riss liegt, Anfang, Ende, Tiefe
	for s in 4:
		var von := f.z(-0.1, 0.5)
		risse.append([f.z(-0.45, 0.45), von, von + f.z(0.3, 0.7), f.z(0.03, 0.06)])
	var ringe := []
	for i in n + 1:
		var t := float(i) / n
		var m := Vector2(f.z(-0.018, 0.018), f.z(-0.018, 0.018) + krumm * sin(PI * t))
		var h := Vector2(breit, hoch) * 0.5 * f.z(0.94, 1.04)
		var ring := []
		for s in 4:
			var hu := h.x if s % 2 == 0 else h.y  # halbe Länge dieser Seite
			var hv := h.y if s % 2 == 0 else h.x  # Abstand von der Mitte
			var f0 := f.z(0.14, 0.34) * minf(h.x, h.y)
			var f1 := f.z(0.14, 0.34) * minf(h.x, h.y)
			var r: Array = risse[s]
			var tief: float = r[3] * maxf(0.0, sin(PI * clampf((t - r[1]) / (r[2] - r[1]), 0.0, 1.0)))
			var g: float = r[0] * hu + f.z(-0.015, 0.015)
			var w := 0.004 + tief * 0.35
			for p: Vector3 in [Vector3(-hu + f0, -hv, 0), Vector3(g - w, -hv, 0), Vector3(g, -hv + tief, 1), Vector3(g + w, -hv, 0), Vector3(hu - f1, -hv, 0)]:
				var q := Vector2(p.x, p.y).rotated(s * PI * 0.5) + m
				ring.append([Vector3(q.x, q.y, l * t), RISS if p.z > 0.0 and tief > 0.004 else ton])
		ringe.append(ring)
	for i in n:
		var u: Array = ringe[i]
		var o: Array = ringe[i + 1]
		for k in 20:
			var j := (k + 1) % 20
			var nn: Vector3 = (u[j][0] - u[k][0]).cross(o[k][0] - u[k][0])
			if nn.length() < 0.000001:
				nn = (o[j][0] - o[k][0]).cross(o[k][0] - u[k][0])
			nn = nn.normalized()
			var kante := k % 5 == 4
			var hell := f.z(-0.07, 0.07)
			var fa := func(c: Color) -> Color:
				if c == RISS:
					return c
				c = c.lerp(EICHE_HELL, 0.75) if kante else c
				return c.lightened(hell) if hell > 0.0 else c.darkened(-hell)
			f.tri("matt", u[k][0], u[j][0], o[j][0], nn, nn, nn, fa.call(u[k][1]), fa.call(u[j][1]), fa.call(o[j][1]))
			f.tri("matt", u[k][0], o[j][0], o[k][0], nn, nn, nn, fa.call(u[k][1]), fa.call(o[j][1]), fa.call(o[k][1]))
	for e: int in [0, n]:  # Stirnholz
		var nn := Vector3(0, 0, -1 if e == 0 else 1)
		var m := Vector3(0, 0, ringe[e][0][0].z)
		for k in 20:
			f.tri("matt", m, ringe[e][k][0], ringe[e][(k + 1) % 20][0], nn, nn, nn, EICHE_HELL.lightened(0.15), EICHE_HELL, EICHE_HELL)
	f.lage = alt


## Eisenband mit Nägeln um einen Balken, der entlang d läuft
func _band(o: Vector3, d: Vector3, breit: float, hoch: float, auf := Vector3.UP) -> void:
	var alt := f.lage
	var x := auf.cross(d).normalized()
	f.lage = alt * Transform3D(Basis(x, d.cross(x), d), o)
	var h := Vector2(breit, hoch) * 0.5 + Vector2(0.035, 0.035)
	_block(Vector3(-h.x, -h.y, -0.075), Vector3(h.x, h.y, 0.075), EISEN, EISEN.lightened(0.2), 0.025)
	for s: float in [-1.0, 1.0]:
		for q: float in [-0.5, 0.5]:
			_block(Vector3(s * h.x - 0.03, q * h.y - 0.035, -0.035), Vector3(s * h.x + 0.03, q * h.y + 0.035, 0.035), EISEN.lightened(0.12), EISEN.lightened(0.3), 0.012)
			_block(Vector3(q * h.x - 0.035, s * h.y - 0.03, -0.035), Vector3(q * h.x + 0.035, s * h.y + 0.03, 0.035), EISEN.lightened(0.12), EISEN.lightened(0.3), 0.012)
	f.lage = alt


## Haube am Himmel, auf der die Wolken von innen aufleuchten
func _wetterleuchten(werte: Dictionary) -> void:
	var m := MeshInstance3D.new()
	m.name = "wetterleuchten"
	var k := SphereMesh.new()
	k.radius = 1.0
	k.height = 2.0  # ganze Kugel: der Boden einer Halbkugel läge genau in der Kamera
	k.radial_segments = 24
	k.rings = 12
	m.mesh = k
	var w := ShaderMaterial.new()
	w.shader = load("res://grafik/wetterleuchten.gdshader")
	for n: String in werte:
		w.set_shader_parameter(n, Color(werte[n]) if werte[n] is String else werte[n])
	m.material_override = w
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(m)
