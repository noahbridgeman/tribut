class_name Effekte
extends Node3D
## Alle Effekte liegen fertig in Vorräten bereit. Im Kampf wird nichts erzeugt und nichts geladen.

const SPUREN := 24
const EINSCHLAEGE := 20
const LOECHER := 60
const HUELSEN := 16
const STUECKE := 70
const GESCHOSSE := 10
const ZEICHEN := 32
const KNALLE := 3  # so viele Explosionen gleichzeitig
const KNALL_BALLEN := 44  # Feuerball
const KNALL_RING := 40  # Staub, der über den Boden läuft
const QUALM_DUNKEL := Color("5c4a3d")
const QUALM_HELL := Color("9c8268")
const STAUB_FARBE := Color("cfa878")

var _spur: Array[MeshInstance3D] = []
var _spur_t: Array[float] = []
var _spur_i := 0
var _staub: Array[GPUParticles3D] = []
var _staub_i := 0
var _splitter := {}  # Stoff: [Teilchen]
var _splitter_i := {}
var _wolke: Array[GPUParticles3D] = []  # weicher Staub, auch beim Laufen
var _wolke_i := 0
var _pulver: Array[GPUParticles3D] = []  # Rauch an der Mündung
var _pulver_i := 0
var _blut: Array[GPUParticles3D] = []
var _blut_i := 0
var _loch := MultiMeshInstance3D.new()
var _loch_i := 0
var _blitz: Array[OmniLight3D] = []
var _blitz_t := [0.0, 0.0]
var _huelsen := MultiMeshInstance3D.new()
var _h := []
var _h_i := 0
var _stuecke := MultiMeshInstance3D.new()
var _s := []
var _s_t := 99.0
var _z := RandomNumberGenerator.new()
var _knall_licht := OmniLight3D.new()
var _knall_t := 0.0
var _knall: Array[MultiMeshInstance3D] = []  # dichte Ballen wie beim Rauch, erst Feuer, dann Qualm
var _knall_alter: Array[float] = []
var _knall_gross: Array[bool] = []
var _knall_i := 0
var _flug := {}  # Art: [Modelle]
var _schweif: Array[GPUParticles3D] = []
var _seil: Array[MeshInstance3D] = []
var _klaue: Array[MeshInstance3D] = []
var _zeichen: Array[MeshInstance3D] = []  # gezeichnete Effekte, nur in diesem Look
var _zeichen_t: Array[Vector2] = []  # Alter, Dauer
var _zeichen_i := 0
var _nebel: Array[MultiMeshInstance3D] = []  # je Wolke dichte Ballen, die man nicht durchschaut


func _init() -> void:
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.albedo_color = Color(1.0, 0.82, 0.5, 0.55)
	sm.disable_receive_shadows = true
	var kiste := BoxMesh.new()
	kiste.size = Vector3(0.014, 0.014, 1)
	kiste.material = sm
	for i in SPUREN:
		var m := MeshInstance3D.new()
		m.mesh = kiste
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_spur.append(m)
		_spur_t.append(0.0)
	for i in EINSCHLAEGE:
		_staub.append(_teilchen(12, Color("e6d6b8"), 0.5, 2.2, 0.035, 5.0))
		_blut.append(_teilchen(12, Color("9c1a14"), 0.45, 2.6, 0.03, 9.0))
	for q: Array in [["holz", Color("a9794a"), 0.55, 2.6, 0.03, 8.0], ["metall", Color("ffc766"), 0.28, 5.5, 0.014, 6.0], ["weich", Color("9aa558"), 0.8, 1.6, 0.035, 3.0]]:
		_splitter[q[0]] = []
		_splitter_i[q[0]] = 0
		for i in 8:
			var e := _teilchen(12, q[1], q[2], q[3], q[4], q[5])
			if q[0] == "metall":  # Funken leuchten
				var fm := StandardMaterial3D.new()
				fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				fm.albedo_color = Color(3.2, 2.0, 0.8)
				(e.draw_pass_1 as BoxMesh).material = fm
			_splitter[q[0]].append(e)
	for i in 14:
		_wolke.append(_ballen(5, [Color(0.86, 0.79, 0.68, 0.0), Color(0.86, 0.79, 0.68, 0.32), Color(0.9, 0.84, 0.74, 0)], 0.75, 0.9, 0.34, true, 0.08))
	for i in 8:
		_pulver.append(_ballen(4, [Color(0.8, 0.78, 0.75, 0.0), Color(0.82, 0.8, 0.77, 0.2), Color(0.85, 0.83, 0.8, 0)], 0.6, 0.7, 0.13, true, 0.02))
	for i in 2:
		var l := OmniLight3D.new()
		l.light_color = Color("ffc070")
		l.omni_range = 7.0
		l.light_energy = 0.0
		add_child(l)
		_blitz.append(l)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color("3a3028")
	lm.roughness = 1.0
	var scheibe := CylinderMesh.new()
	scheibe.top_radius = 0.026
	scheibe.bottom_radius = 0.034
	scheibe.height = 0.006
	scheibe.radial_segments = 7
	scheibe.rings = 1
	scheibe.material = lm
	_vorrat(_loch, scheibe, LOECHER)
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color("d6a548")
	hm.metallic = 0.8
	hm.roughness = 0.3
	var zyl := CylinderMesh.new()
	zyl.top_radius = 0.0045
	zyl.bottom_radius = 0.0055
	zyl.height = 0.032
	zyl.radial_segments = 8
	zyl.rings = 1
	zyl.material = hm
	_vorrat(_huelsen, zyl, HUELSEN)
	for i in HUELSEN:
		_h.append({"p": Vector3.ZERO, "v": Vector3.ZERO, "t": 9.0, "d": Vector3.ONE, "w": 0.0})
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("ece7dc")
	gm.roughness = 0.7
	var stueck := BoxMesh.new()
	stueck.size = Vector3(0.13, 0.09, 0.1)
	stueck.material = gm
	_vorrat(_stuecke, stueck, STUECKE)
	for i in STUECKE:
		_s.append({"p": Vector3.ZERO, "v": Vector3.ZERO, "d": Vector3.UP, "w": 0.0, "g": 1.0, "ruht": true})

	for i in 2:
		var sw := _ballen(28, [Color(2.0, 1.2, 0.5, 0.9), Color(0.6, 0.56, 0.5, 0.5), Color(0.65, 0.62, 0.57, 0)], 0.55, 0.5, 0.3, false)
		sw.local_coords = false
		_schweif.append(sw)
	_knall_licht.light_color = Color("ffb060")
	_knall_licht.omni_range = 15.0
	_knall_licht.light_energy = 0.0
	add_child(_knall_licht)
	_baue_geschosse()
	var nm := StandardMaterial3D.new()
	nm.albedo_color = Color("d3d5d6")
	nm.roughness = 1.0
	nm.emission_enabled = true
	nm.emission = Color("8d9194")
	nm.emission_energy_multiplier = 0.35
	var ballen := SphereMesh.new()
	ballen.radius = 1.0
	ballen.height = 2.0
	ballen.radial_segments = 14
	ballen.rings = 7
	ballen.material = nm
	var bild := QuadMesh.new()
	bild.size = Vector2(2, 2)
	var zm := ShaderMaterial.new()
	zm.shader = preload("res://grafik/zeichen.gdshader")
	bild.material = zm
	for i in ZEICHEN:
		var m := MeshInstance3D.new()
		m.mesh = bild
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_zeichen.append(m)
		_zeichen_t.append(Vector2(9, 1))
	for i in 4:
		var m := MultiMeshInstance3D.new()
		_vorrat(m, ballen, 40)
		m.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
		m.visible = false
		_nebel.append(m)
	var feuer := ballen.duplicate() as SphereMesh
	var fs := ShaderMaterial.new()
	fs.shader = preload("res://grafik/knall.gdshader")
	feuer.material = fs
	for i in KNALLE:
		var m := MultiMeshInstance3D.new()
		_vorrat(m, feuer, KNALL_BALLEN + KNALL_RING, true)
		m.custom_aabb = AABB(Vector3(-9, -9, -9), Vector3(18, 18, 18))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		_knall.append(m)
		_knall_alter.append(99.0)
		_knall_gross.append(false)


## Weiche Ballen aus groben Kugeln für Feuer, Rauch und Raketenschweif
func _ballen(n: int, farben: Array, dauer: float, tempo: float, groesse: float, einmal: bool, streuung := 0.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = tempo * 0.25
	pm.initial_velocity_max = tempo
	pm.damping_min = tempo * 1.2
	pm.damping_max = tempo * 2.0
	if streuung > 0.0:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = streuung
	pm.gravity = Vector3(0, 0.8, 0)
	pm.scale_min = 0.35
	pm.scale_max = 1.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray(farben)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	gt.use_hdr = true
	pm.color_ramp = gt
	p.process_material = pm
	var form := SphereMesh.new()
	form.radius = groesse * 0.5
	form.height = groesse
	form.radial_segments = 8
	form.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.35
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.4
	m.distance_fade_max_distance = 1.6
	form.material = m
	p.draw_pass_1 = form
	p.amount = n
	p.lifetime = dauer
	p.one_shot = einmal
	p.explosiveness = 0.94 if einmal else 0.0
	p.emitting = false
	p.fixed_fps = 0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-8, -8, -8), Vector3(16, 16, 16))
	add_child(p)
	return p


func _baue_geschosse() -> void:
	var bolzen := Bau.new()
	bolzen.stoffe = WaffeModell.stoffe(false)
	WaffenFormen.r(bolzen, "birke", 0.006, -0.17, 0.15, 0.0)
	WaffenFormen.r(bolzen, "hell", 0.01, 0.15, 0.2, 0.0, 0.0, 0.001)
	for w in 3:
		bolzen.kasten("ziegel", Vector3(-0.001, 0.005, 0.1), Vector3(0.001, 0.02, 0.165), Transform3D(Basis(Vector3.FORWARD, w * TAU / 3.0), Vector3.ZERO), 0.0)
	var rakete := Bau.new()
	rakete.stoffe = bolzen.stoffe
	WaffenFormen.r(rakete, "sand", 0.026, -0.3, 0.0, 0.0)
	WaffenFormen.r(rakete, "sand", 0.026, 0.0, 0.06, 0.0, 0.0, 0.056)
	WaffenFormen.r(rakete, "sand", 0.056, 0.06, 0.11, 0.0)
	WaffenFormen.r(rakete, "sand", 0.056, 0.11, 0.22, 0.0, 0.0, 0.012)
	for w in 4:
		rakete.kasten("schwarz", Vector3(-0.002, 0.02, 0.2), Vector3(0.002, 0.075, 0.3), Transform3D(Basis(Vector3.FORWARD, w * TAU / 4.0), Vector3.ZERO), 0.0)
	var stiel := {}
	for q: Array in [[Werte.GRANATE, false], [Werte.RAUCH, true]]:
		var b := Bau.new()
		b.stoffe = bolzen.stoffe
		WaffenFormen.stielgranate(b, q[1])
		stiel[q[0]] = b.netze()
	var netze := {Werte.GRANATE: stiel[Werte.GRANATE], Werte.RAUCH: stiel[Werte.RAUCH], Werte.BOLZEN: bolzen.netze(), Werte.RAKETE: rakete.netze()}
	for art: int in Werte.FLUG:
		_flug[art] = []
		for i in (2 if art >= Werte.RAKETE else GESCHOSSE):
			var n: Node3D = WaffeModell.new("marder", false) if art == Werte.MESSER else Node3D.new()
			if art == Werte.PFANNE:
				var pfanne := WaffeModell.new("karpfen", false)
				pfanne.scale = Vector3.ONE * Figur.PFANNE_GROSS
				pfanne.position = Vector3(0, 0.02, 0.24)  # dreht sich um die Platte, nicht um den Griff
				n.add_child(pfanne)
			elif art != Werte.MESSER:
				WaffeModell._haenge(netze[art], n, true)
			n.visible = false
			add_child(n)
			_flug[art].append(n)
	var hanf := StandardMaterial3D.new()
	hanf.albedo_color = Color("b79c68")
	hanf.roughness = 1.0
	var seil := CylinderMesh.new()
	seil.top_radius = 0.012
	seil.bottom_radius = 0.012
	seil.height = 1.0
	seil.radial_segments = 6
	seil.rings = 1
	seil.material = hanf
	var spitze := PrismMesh.new()
	spitze.size = Vector3(0.16, 0.16, 0.05)
	spitze.material = WaffeModell.stoffe(false)["eisen"]
	for i in 2:
		for q: Array in [[seil, _seil], [spitze, _klaue]]:
			var m := MeshInstance3D.new()
			m.mesh = q[0]
			m.visible = false
			add_child(m)
			q[1].append(m)


## Zeigt alle fliegenden und steckenden Geschosse des Duells
func zeige_geschosse(liste: Array[Geschoss]) -> void:
	var n := {}
	for art: int in _flug:
		n[art] = 0
	for g in liste:
		var i: int = n[g.art]
		var l: Array = _flug[g.art]
		if i >= l.size():
			continue
		n[g.art] = i + 1
		var m: Node3D = l[i]
		m.visible = true
		var r := g.tempo.normalized() if g.tempo.length() > 0.01 else Vector3.FORWARD
		m.basis = Basis.looking_at(r, Vector3.UP if absf(r.y) < 0.98 else Vector3.RIGHT)
		m.position = g.ort - r * (0.12 if g.art != Werte.RAKETE else 0.0)
		if g.art == Werte.MESSER:
			m.position -= r * 0.1
			if not g.steckt:
				m.rotate_object_local(Vector3.RIGHT, -g.t * 19.0)
		elif g.art == Werte.PFANNE:  # überschlägt sich im Flug, liegt danach flach
			var gier := Basis(Vector3.UP, atan2(-r.x, -r.z) if Vector2(r.x, r.z).length() > 0.05 else 0.0)
			m.basis = gier if g.steckt else gier * Basis(Vector3.RIGHT, -g.t * 15.0)
			m.position = g.ort + Vector3(0, 0.02 if g.steckt else 0.0, 0)
		elif g.art == Werte.GRANATE or g.art == Werte.RAUCH:  # trudelt im Flug, liegt am Boden
			var dreh := minf(g.t, 1.4) * 9.0
			m.basis = Basis(Vector3.UP, atan2(-r.x, -r.z) if Vector2(r.x, r.z).length() > 0.1 else 0.0) * Basis(Vector3.RIGHT, -dreh * clampf(g.tempo.length() / 4.0, 0.0, 1.0))
			m.position = g.ort
			if g.art == Werte.RAUCH and g.t > 0.8 and fmod(g.t, 0.12) < 0.02:
				pulverdampf(g.ort + Vector3(0, 0.1, 0))
		elif g.art == Werte.RAKETE:
			_schweif[i].position = g.ort - r * 0.35
	for art: int in _flug:
		for i in range(n[art], _flug[art].size()):
			_flug[art][i].visible = false
	for i in 2:
		_schweif[i].emitting = i < n[Werte.RAKETE]


## Rauch als dichter Haufen aus Ballen. Form und Größe passen zu Duell.dicht.
func zeige_wolken(liste: Array[Array]) -> void:
	for i in _nebel.size():
		var m := _nebel[i]
		m.visible = i < liste.size()
		if not m.visible:
			continue
		var w: Array = liste[i]
		var r := Duell.wolken_radius(w)
		m.position = w[0] + Vector3(0, 1, 0)
		var n := m.multimesh.instance_count
		for k in n:
			var y := 1.0 - 2.0 * (k + 0.5) / n
			var q := sqrt(1.0 - y * y)
			var a := k * 2.39996 + float(w[1]) * 0.05
			var puls := 1.0 + 0.07 * sin(float(w[1]) * 1.3 + k * 2.1)
			var weit := 0.74 if k % 3 else 0.5
			var g := r * (0.33 + 0.07 * sin(k * 5.3)) * puls
			m.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(g, g * 0.92, g)), Vector3(cos(a) * q, y, sin(a) * q) * r * weit))


## 0 = klare Sicht, 1 = mitten im Rauch
static func im_nebel(p: Vector3, liste: Array[Array]) -> float:
	var x := 0.0
	for w in liste:
		var r := Duell.wolken_radius(w)
		x = maxf(x, clampf((r * 1.04 - p.distance_to(w[0] + Vector3(0, 1, 0))) / 0.35, 0.0, 1.0))
	return x


## Seil des Enterhakens von der Hand zum Haken. an = false blendet es aus.
func seil(nr: int, an: bool, von := Vector3.ZERO, bis := Vector3.ZERO) -> void:
	var l := von.distance_to(bis)
	an = an and l > 0.2
	_seil[nr].visible = an
	_klaue[nr].visible = an
	if not an:
		return
	var r := (bis - von) / l
	var b := _richte(r)
	_seil[nr].transform = Transform3D(b * Basis.from_scale(Vector3(1, l, 1)), (von + bis) * 0.5)
	_klaue[nr].transform = Transform3D(b, bis - r * 0.05)


## gross: Granate. Der Feuerball füllt etwa den tödlichen Bereich, der Staubring läuft bis an den Rand der Wirkung.
func knall(p: Vector3, n: Vector3, gross := false) -> void:
	var o := p + (Vector3(0, 0.6, 0) if gross else n * 0.25)
	_knall[_knall_i].position = o
	_knall_alter[_knall_i] = 0.0
	_knall_gross[_knall_i] = gross
	_zeige_knall(_knall_i)
	_knall_i = (_knall_i + 1) % KNALLE
	_knall_licht.omni_range = 24.0 if gross else 15.0
	_knall_licht.position = o + (Vector3(0, 0.6, 0) if gross else n * 0.4)
	_knall_t = 0.42 if gross else 0.3
	var weit := 1.2 if gross else 0.4
	for k in 5 if gross else 3:
		einschlag(p + _richte(n) * Vector3(_z.randf_range(-weit, weit), 0, _z.randf_range(-weit, weit)), n, false)


## Ein Haufen dichter Ballen wie beim Rauch: platzt auf, glüht aus, steigt als Qualm und schrumpft weg
func _zeige_knall(i: int) -> void:
	var gross := _knall_gross[i]
	var dauer := 1.25 if gross else 0.85
	var t := _knall_alter[i] / dauer
	_knall[i].visible = t < 1.0
	if t >= 1.0:
		return
	var mm := _knall[i].multimesh
	var r := Werte.GRANATE_TOD * 0.9 if gross else 1.7
	var auf := 1.0 - pow(1.0 - minf(1.0, t / 0.3), 3.0)
	for k in KNALL_BALLEN:
		var y := 1.0 - 1.45 * (k + 0.5) / KNALL_BALLEN  # unten flacher, da ist meist Boden
		var q := sqrt(1.0 - y * y)
		var a := k * 2.39996 + i * 1.7
		var z := fposmod(k * 0.61803, 1.0)
		var weit := (0.68 + 0.16 * z) if k % 3 else 0.36
		var klein := 1.0 - smoothstep(0.42 + 0.2 * z, 0.78 + 0.22 * z, t)
		var g := r * (0.24 + 0.13 * z) * (0.35 + 0.65 * auf) * klein
		var ort := Vector3(cos(a) * q, y * 0.95, sin(a) * q) * r * weit * auf + Vector3(0, r * 0.4 * t * t, 0)
		var glut := (1.0 - 0.4 * fposmod(k * 0.381, 1.0)) * (1.0 - smoothstep(0.06 + 0.1 * z, 0.32 + 0.2 * z, t))
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(g, 0.001)), ort))
		mm.set_instance_color(k, Color(QUALM_DUNKEL.lerp(QUALM_HELL, clampf(y * 0.5 + 0.3 + 0.3 * z, 0.0, 1.0)), glut))
	for k in KNALL_RING:
		var z := fposmod(k * 0.61803, 1.0)
		var a := (k + z * 0.6) * TAU / KNALL_RING
		var lauf := (1.0 - pow(1.0 - t, 2.5)) * (Werte.GRANATE_WEIT - 0.5) * (0.72 + 0.28 * fposmod(k * 0.381, 1.0))
		var g := (0.22 + 0.24 * z) * (1.0 - smoothstep(0.15 + 0.2 * z, 0.6 + 0.3 * z, t)) if gross else 0.0
		mm.set_instance_transform(KNALL_BALLEN + k, Transform3D(Basis.from_scale(Vector3(1.0, 0.7, 1.0) * maxf(g, 0.001)), Vector3(cos(a) * lauf, -0.5, sin(a) * lauf)))
		mm.set_instance_color(KNALL_BALLEN + k, Color(STAUB_FARBE, 0.0))


func _vorrat(m: MultiMeshInstance3D, form: Mesh, n: int, farbig := false) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = farbig
	mm.mesh = form
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -5, 0)))
	m.multimesh = mm
	m.custom_aabb = AABB(Vector3(-30, -6, -30), Vector3(60, 30, 60))
	add_child(m)


func _teilchen(n: int, farbe: Color, dauer: float, tempo: float, groesse: float, fall: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 48.0
	pm.initial_velocity_min = tempo * 0.3
	pm.initial_velocity_max = tempo
	pm.gravity = Vector3(0, -fall, 0)
	pm.damping_min = 1.0
	pm.damping_max = 3.0
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.particle_flag_rotate_y = true
	var kurve := Curve.new()
	kurve.add_point(Vector2(0, 1))
	kurve.add_point(Vector2(0.6, 0.8))
	kurve.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = kurve
	pm.scale_curve = ct
	p.process_material = pm
	var form := BoxMesh.new()
	form.size = Vector3.ONE * groesse
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.roughness = 1.0
	form.material = m
	p.draw_pass_1 = form
	p.amount = n
	p.lifetime = dauer
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	p.fixed_fps = 0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	add_child(p)
	return p


static func _richte(n: Vector3) -> Basis:
	var x := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.FORWARD).normalized()
	return Basis(x, n, x.cross(n))


## Gezeichneter Effekt, art siehe zeichen.gdshader. Im realistischen Look passiert nichts.
func zeichne(art: int, p: Vector3, groesse: float, dauer: float, farbe := Color.WHITE) -> bool:
	if Guete.look != 1:
		return false
	var m := _zeichen[_zeichen_i]
	_zeichen_t[_zeichen_i] = Vector2(0, dauer)
	_zeichen_i = (_zeichen_i + 1) % ZEICHEN
	m.position = p
	m.scale = Vector3.ONE * groesse
	m.set_instance_shader_parameter(&"art", art)
	m.set_instance_shader_parameter(&"saat", _z.randf())
	m.set_instance_shader_parameter(&"farbe", farbe)
	m.set_instance_shader_parameter(&"t", 0.0)
	m.visible = true
	return true


func leuchte(nr: int, wo: Vector3) -> void:
	if nr == 1:  # die eigene Waffe hat ihr Mündungsfeuer in der Hand
		zeichne(0, wo, 0.42, 0.07)
	_blitz[nr].position = wo
	_blitz_t[nr] = 0.05


func spur(von: Vector3, bis: Vector3) -> void:
	var l := von.distance_to(bis)
	if l < 1.5:
		return
	var m := _spur[_spur_i]
	_spur_t[_spur_i] = 0.06
	_spur_i = (_spur_i + 1) % SPUREN
	var r := (bis - von) / l
	m.basis = Basis.looking_at(r, Vector3.UP if absf(r.y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, l * 0.75))
	m.position = von + r * l * 0.6
	m.visible = true


## stoff: stein, holz, metall oder weich, siehe Karte.stoff_bei
func einschlag(p: Vector3, n: Vector3, loch := true, stoff := "stein") -> void:
	if n.length_squared() < 0.5:
		return
	n = n.normalized()
	var e: GPUParticles3D
	if stoff == "stein":
		e = _staub[_staub_i]
		_staub_i = (_staub_i + 1) % EINSCHLAEGE
	else:
		e = _splitter[stoff][_splitter_i[stoff]]
		_splitter_i[stoff] = (_splitter_i[stoff] + 1) % 8
	e.transform = Transform3D(_richte(n), p + n * 0.02)
	e.restart()
	if stoff == "metall":
		zeichne(2, p + n * 0.05, 0.45, 0.22, Color("ffc24a"))
	else:
		zeichne(1, p + n * 0.12, 0.3, 0.42, {"holz": Color("c08a50"), "weich": Color("9cc04a")}.get(stoff, Color("e8d9bd")))
	if stoff == "stein" and Guete.look == 0:
		staub(p + n * 0.1)
	if not loch:
		return
	_loch.multimesh.set_instance_transform(_loch_i, Transform3D(_richte(n), p + n * 0.001))
	_loch_i = (_loch_i + 1) % LOECHER


## Weiche Staubwolke: Einschläge in Stein, Laufen, Landen, Rutschen
func staub(p: Vector3) -> void:
	_wolke[_wolke_i].position = p
	_wolke[_wolke_i].restart()
	_wolke_i = (_wolke_i + 1) % _wolke.size()


func pulverdampf(p: Vector3) -> void:
	_pulver[_pulver_i].position = p
	_pulver[_pulver_i].restart()
	_pulver_i = (_pulver_i + 1) % _pulver.size()


func blut(p: Vector3, n: Vector3) -> void:
	var e := _blut[_blut_i]
	_blut_i = (_blut_i + 1) % EINSCHLAEGE
	e.transform = Transform3D(_richte(n.normalized()), p)
	zeichne(3, p, 0.5, 0.34, Color("e01438"))
	e.restart()


func huelse(p: Vector3, b: Basis, tempo: Vector3) -> void:
	var h: Dictionary = _h[_h_i]
	_h_i = (_h_i + 1) % HUELSEN
	h["p"] = p
	h["v"] = tempo + b * Vector3(_z.randf_range(1.2, 1.9), _z.randf_range(0.9, 1.6), _z.randf_range(-0.2, 0.4))
	h["t"] = 0.0
	h["d"] = Vector3(_z.randfn(), _z.randfn(), 1).normalized()


func zerspringe(s: Spieler) -> void:
	_s_t = 0.0
	var mitte := s.ort + Vector3(0, s.hoehe() * 0.55, 0)
	zeichne(5, mitte, 2.4, 0.5, Color("fff0c0"))
	zeichne(1, mitte, 1.3, 0.8, Color("efe6d4"))
	for i in STUECKE:
		var q: Dictionary = _s[i]
		var y := _z.randf() * s.hoehe()
		var w := _z.randf() * TAU
		var r := Vector3(cos(w), 0, sin(w))
		q["p"] = s.ort + r * _z.randf_range(0.02, 0.22) + Vector3(0, y, 0)
		q["v"] = r * _z.randf_range(0.4, 2.2) + Vector3(s.tempo.x * 0.4, _z.randf_range(0.2, 2.8), s.tempo.z * 0.4)
		q["d"] = Vector3(_z.randfn(), _z.randfn(), _z.randfn()).normalized()
		q["w"] = _z.randf_range(-9, 9)
		q["a"] = _z.randf() * TAU
		q["g"] = _z.randf_range(0.45, 1.5)
		q["y"] = s.ort.y
		q["ruht"] = false


func raeume_auf() -> void:
	zeige_geschosse([] as Array[Geschoss])
	zeige_wolken([] as Array[Array])
	seil(0, false)
	seil(1, false)
	for i in KNALLE:
		_knall_alter[i] = 99.0
		_knall[i].visible = false
	for i in LOECHER:
		_loch.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -5, 0)))
	_s_t = 99.0
	for i in STUECKE:
		_s[i]["ruht"] = true
		_stuecke.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -5, 0)))


## Nach dem Aufwärmen hinter der Ladedecke: Staub und Dampf bleiben unsichtbar, bis sie verflogen sind.
## Vor dem ersten Schuss (Countdown 2,6 s) sind sie wieder da.
func verstecke_reste() -> void:
	_reste_t = 2.2
	for e: Node3D in find_children("*", "GPUParticles3D", true, false):
		e.visible = false


var _reste_t := 0.0


func _process(dt: float) -> void:
	if _reste_t > 0.0:
		_reste_t -= dt
		if _reste_t <= 0.0:
			for e: Node3D in find_children("*", "GPUParticles3D", true, false):
				e.visible = true
	for i in KNALLE:
		if _knall[i].visible:
			_knall_alter[i] += dt
			_zeige_knall(i)
	_knall_t = maxf(0.0, _knall_t - dt)
	_knall_licht.light_energy = 9.0 * pow(_knall_t / 0.3, 2.0)
	for i in ZEICHEN:
		var z := _zeichen_t[i]
		if z.x < z.y:
			z.x += dt
			_zeichen_t[i] = z
			_zeichen[i].visible = z.x < z.y
			_zeichen[i].set_instance_shader_parameter(&"t", clampf(z.x / z.y, 0.0, 1.0))
	for i in SPUREN:
		if _spur_t[i] > 0.0:
			_spur_t[i] -= dt
			if _spur_t[i] <= 0.0:
				_spur[i].visible = false
	for i in 2:
		_blitz_t[i] = maxf(0.0, _blitz_t[i] - dt)
		_blitz[i].light_energy = 2.6 * _blitz_t[i] / 0.05
	for i in HUELSEN:
		var h: Dictionary = _h[i]
		if h["t"] > 0.8:
			continue
		h["t"] += dt
		h["v"] += Vector3(0, -9.8 * dt, 0)
		h["p"] += h["v"] * dt
		var g := 1.0 if h["t"] < 0.8 else 0.001
		_huelsen.multimesh.set_instance_transform(i, Transform3D(Basis(h["d"], h["t"] * 22.0) * Basis.from_scale(Vector3.ONE * g), h["p"]))
	if _s_t < 6.0:
		_s_t += dt
		for i in STUECKE:
			var q: Dictionary = _s[i]
			if q["ruht"]:
				continue
			q["v"] += Vector3(0, -11.0 * dt, 0)
			q["p"] += q["v"] * dt
			q["a"] += q["w"] * dt
			if q["p"].y < q["y"] + 0.04:
				q["p"].y = q["y"] + 0.04
				if absf(q["v"].y) < 0.8:
					q["ruht"] = true
				q["v"] *= Vector3(0.55, -0.32, 0.55)
				q["w"] *= 0.5
			_stuecke.multimesh.set_instance_transform(i, Transform3D(Basis(q["d"], q["a"]) * Basis.from_scale(Vector3.ONE * q["g"]), q["p"]))
