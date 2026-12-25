class_name Lichtraum
extends RefCounted
## Umgebungslicht einer Karte, beim Laden auf der Grafikkarte berechnet. Schatten unter Dächern, der Widerschein roter Wände
## und Lampenlicht um die Ecke kosten dadurch im Spiel nur drei Zugriffe je Punkt, auch auf schwachen Geräten.
## Die Rechnung kennt nur die Kästen der Karte. Ändert sich eine Karte, stimmt das Licht von selbst.

const ZELLE := 0.5
const STRAHLEN := 96
const GAENGE := 3
const RAND := 3.0
const LEER := preload("res://grafik/leer3d.res")

static var _gilt := 0
static var _zaehler := 0

var _nr := 0

var _texte: Array[Texture3DRD] = []
var _rids: Array[RID] = []
var _von := Vector3.ZERO
var _mass := Vector3.ONE


## s: Stimmung mit sonne (Richtung zum Licht), sonnenfarbe, oben, mitte, rand, grund (alle linear), umlicht. lampen: [Ort, Reichweite, Farbe]
func rechne(k: Karte, s: Dictionary, lampen: Array) -> void:
	var rd := RenderingServer.get_rendering_device()
	if rd == null:
		return
	_zaehler += 1
	_nr = _zaehler
	var hoch := 5.0
	for i in k.fest:
		if k.arten[i] != "luft":
			hoch = maxf(hoch, k.bis[i].y + 1.0)
	_von = Vector3(-k.halb_x - RAND, -0.25, -k.halb_z - RAND)
	var n := Vector3i(((Vector3(k.halb_x, minf(hoch, 11.0), k.halb_z) + Vector3(RAND, 0.25, RAND) - _von) / ZELLE).ceil())
	_mass = Vector3(n) * ZELLE
	var kaesten := PackedFloat32Array()
	var zahl := 0
	for i in k.arten.size():
		if k.arten[i] == "luft" or k.tempo_von(i) != 0.0:
			continue
		var c := _farbe(k, i, s)
		var rund := 1.0 if k._form[i] == Karte.ZYLINDER_Y else 0.0
		kaesten.append_array([k.kern_von[i].x, k.kern_von[i].y, k.kern_von[i].z, rund, k.kern_bis[i].x, k.kern_bis[i].y, k.kern_bis[i].z, k.winkel[i], c.r, c.g, c.b, 1.0])
		zahl += 1
	var licht := PackedFloat32Array()
	for l: Array in lampen:
		licht.append_array([l[0].x, l[0].y, l[0].z, l[1], l[2].r, l[2].g, l[2].b, 1.0])
	if licht.is_empty():
		licht.resize(8)
	var u := PackedFloat32Array([_von.x, _von.y, _von.z, ZELLE])
	for q: Variant in [s["sonne"], s["sonnenfarbe"], s["oben"], s["mitte"], s["rand"], s["grund"]]:
		u.append_array([q.x, q.y, q.z, s["umlicht"]] if q is Vector3 else [q.r, q.g, q.b, s["umlicht"]])
	u.append_array([zahl, lampen.size(), STRAHLEN, 0.0, _mass.x, _mass.y, _mass.z, 0.0])

	var datei: RDShaderFile = load("res://grafik/lichtraum.glsl")
	var shader := rd.shader_create_from_spirv(datei.get_spirv())
	var werk := rd.compute_pipeline_create(shader)
	var weg: Array[RID] = []
	var bk := rd.storage_buffer_create(kaesten.size() * 4, kaesten.to_byte_array())
	var bl := rd.storage_buffer_create(licht.size() * 4, licht.to_byte_array())
	var bu := rd.uniform_buffer_create(u.size() * 4, u.to_byte_array())
	weg.append_array([bk, bl, bu])
	var f := RDTextureFormat.new()
	f.texture_type = RenderingDevice.TEXTURE_TYPE_3D
	f.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	f.width = n.x
	f.height = n.y
	f.depth = n.z
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	var bilder := []
	for i in 2:
		var drei: Array[RID] = []
		for q in 3:
			var t := rd.texture_create(f, RDTextureView.new())
			rd.texture_clear(t, Color(0, 0, 0, 0), 0, 1, 0, 1)
			drei.append(t)
		bilder.append(drei)
	var sf := RDSamplerState.new()
	sf.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	sf.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	var sampler := rd.sampler_create(sf)
	var saetze: Array[RID] = []
	for i in 2:
		var l: Array[RDUniform] = [_u(0, RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, [bk]), _u(1, RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, [bl]), _u(2, RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER, [bu])]
		for q in 3:
			l.append(_u(3 + q, RenderingDevice.UNIFORM_TYPE_IMAGE, [bilder[i][q]]))
			l.append(_u(6 + q, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [sampler, bilder[1 - i][q]]))
		saetze.append(rd.uniform_set_create(l, shader, 0))
	for gang in GAENGE:
		for schicht in range(0, n.z, 8):  # in Scheiben, damit die Grafikkarte zwischendurch Luft hat
			var liste := rd.compute_list_begin()
			rd.compute_list_bind_compute_pipeline(liste, werk)
			rd.compute_list_bind_uniform_set(liste, saetze[gang % 2], 0)
			var pc := PackedInt32Array([gang, schicht, 0, 0]).to_byte_array()
			rd.compute_list_set_push_constant(liste, pc, pc.size())
			rd.compute_list_dispatch(liste, ceili(n.x / 4.0), ceili(n.y / 4.0), 2)
			rd.compute_list_end()
	var fertig := (GAENGE - 1) % 2
	for q in 3:
		var t := Texture3DRD.new()
		t.texture_rd_rid = bilder[fertig][q]
		_texte.append(t)
		_rids.append(bilder[fertig][q])
		weg.append(bilder[1 - fertig][q])
	for r in saetze:
		rd.free_rid(r)
	for r in weg:
		rd.free_rid(r)
	rd.free_rid(sampler)
	rd.free_rid(werk)
	rd.free_rid(shader)


static func _u(stelle: int, art: RenderingDevice.UniformType, ids: Array) -> RDUniform:
	var u := RDUniform.new()
	u.binding = stelle
	u.uniform_type = art
	for i: RID in ids:
		u.add_id(i)
	return u


## Mittlere Farbe eines Kastens, für den Widerschein
static func _farbe(k: Karte, i: int, s: Dictionary) -> Color:
	var art := k.arten[i]
	if s["toene"].has(art):
		return Color(s["toene"][art]).srgb_to_linear()
	var ton := "cdb893"
	if art in Karte.HOLZ:
		ton = "8a6242"
	elif art in Karte.METALL:
		ton = "5a5148"
	elif art in Karte.WEICH:
		ton = "7d8a50"
	return Color(ton).srgb_to_linear()


## Gilt ab jetzt für alle Oberflächen
func an() -> void:
	if _texte.is_empty():
		aus()
		return
	_gilt = _nr
	RenderingServer.global_shader_parameter_set(&"lr_r", _texte[0])
	RenderingServer.global_shader_parameter_set(&"lr_g", _texte[1])
	RenderingServer.global_shader_parameter_set(&"lr_b", _texte[2])
	RenderingServer.global_shader_parameter_set(&"lr_von", _von)
	RenderingServer.global_shader_parameter_set(&"lr_mass", _mass)
	RenderingServer.global_shader_parameter_set(&"lr_an", 1.0)


## Die Bilder gehören der Karte und verschwinden mit ihr. Danach muss ein leeres da sein.
static func aus() -> void:
	_gilt = 0
	for n: StringName in [&"lr_r", &"lr_g", &"lr_b"]:
		RenderingServer.global_shader_parameter_set(n, LEER)
	RenderingServer.global_shader_parameter_set(&"lr_an", 0.0)


func _notification(was: int) -> void:
	if was == NOTIFICATION_PREDELETE and _rids:
		if _gilt == _nr:
			Lichtraum.aus()
		var rd := RenderingServer.get_rendering_device()
		for t in _texte:
			t.texture_rd_rid = RID()
		for r in _rids:
			rd.free_rid(r)
