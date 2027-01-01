class_name Stele
extends Control
## Steintafel, auf der alle Menüs stehen. Die Seite wird flach in ein eigenes Bild gezeichnet und auf einen Stein gelegt,
## der in einer kleinen eigenen 3D-Welt steht. So liegt sie im Menü über der Karte und in der Pause über dem Kampf,
## ohne dass etwas aus der Karte hineinragt. Mausklicke rechnet sie vom Bildschirm auf die Seite um.

const LINKS := 56.0  # vom Rand des Steins bis zur Schrift
const RECHTS := 64.0  # hier wächst der Efeu
const OBEN := 46.0
const UNTEN := 16.0  # bis zum unteren Bildrand
const RAND := 24.0  # links neben dem Stein
const DICK := 0.62
const WEIT := 11.0  # Abstand der Kamera, eine Einheit = 100 Punkte
const FERN := Vector3(5000, 0, 0)  # außerhalb jeder Karte, sonst fiele deren Raumlicht auf den Efeu
## Karte: [Farbe des Steins, Licht, Umgebung]. In der Pause und auf allen anderen gilt „sonst“.
const LICHT := {
	"toskana": ["dcd6cb", "ffedd0", "c4cad8"],
	"segelschiff": ["dcd4cb", "ffe0c0", "cabfce"],
	"kolosseum": ["d2ccbf", "ffdcae", "aeabc2"],
	"sonst": ["d8d2c6", "fff0dc", "c2c4cc"],
}

var inhalt: Control  # die Seite
var _blatt := SubViewport.new()  # die Seite als Bild
var _welt := SubViewport.new()
var _schau := TextureRect.new()
var _kamera := Camera3D.new()
var _wurzel := Node3D.new()
var _stein := Node3D.new()
var _vorn := MeshInstance3D.new()
var _koerper := MeshInstance3D.new()
var _efeu := Node3D.new()
var _sonne := DirectionalLight3D.new()
var _lampe := OmniLight3D.new()
var _umwelt := Environment.new()
var _mass := Vector2.ZERO  # des Steins
var _breite := 0.0
var _faktor := 1.0  # Seiten, die zu groß wären, werden etwas kleiner
var _t := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_blatt.transparent_bg = true
	_blatt.disable_3d = true
	_blatt.size_2d_override_stretch = true
	_blatt.gui_embed_subwindows = true
	add_child(_blatt)
	_welt.own_world_3d = true
	_welt.transparent_bg = true
	_welt.msaa_3d = Viewport.MSAA_4X
	_welt.gui_disable_input = true
	add_child(_welt)
	_schau.texture = _welt.get_texture()
	_schau.set_anchors_preset(Control.PRESET_FULL_RECT)
	_schau.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_schau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vor := CanvasItemMaterial.new()
	vor.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_schau.material = vor
	add_child(_schau)
	_welt.add_child(_wurzel)
	_wurzel.position = FERN
	_kamera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_kamera.near = 1.0
	_kamera.far = 40.0
	_wurzel.add_child(_kamera)
	_wurzel.add_child(_stein)
	for n: Node3D in [_vorn, _koerper, _efeu]:
		_stein.add_child(n)
	_umwelt.background_mode = Environment.BG_COLOR
	_umwelt.background_color = Color(0, 0, 0, 0)
	_umwelt.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_umwelt.ambient_light_energy = 0.8
	_umwelt.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_kamera.environment = _umwelt
	_sonne.rotation_degrees = Vector3(-38, -34, 0)  # von links oben, streift die Schrift
	_sonne.light_energy = 0.55
	_sonne.shadow_enabled = true
	_sonne.directional_shadow_max_distance = 20.0
	_wurzel.add_child(_sonne)
	_lampe.position = Vector3(0.3, 0.9, 2.6)  # wärmt die linke obere Ecke, nach unten wird der Stein dunkler
	_lampe.omni_range = 13.0
	_lampe.omni_attenuation = 1.2
	_lampe.light_energy = 2.2
	_wurzel.add_child(_lampe)
	_stoffe()
	_pflanze()
	licht("sonst")
	resized.connect(_passe)
	visibility_changed.connect(_wach)


func _ready() -> void:
	_passe()
	_wach()


## Nur rechnen, was zu sehen ist
func _wach() -> void:
	var an := is_visible_in_tree()
	_blatt.render_target_update_mode = SubViewport.UPDATE_ALWAYS if an else SubViewport.UPDATE_DISABLED
	_welt.render_target_update_mode = SubViewport.UPDATE_ALWAYS if an else SubViewport.UPDATE_DISABLED


func licht(karte: String) -> void:
	var w: Array = LICHT.get(karte, LICHT["sonst"])
	(_vorn.material_override as ShaderMaterial).set_shader_parameter("farbe", Color(w[0]))
	(_koerper.material_override as StandardMaterial3D).albedo_color = Color(w[0])
	_sonne.light_color = Color(w[1])
	_lampe.light_color = Color(w[1])
	_umwelt.ambient_light_color = Color(w[2])


## Legt eine neue Seite auf den Stein. Der Stein wird so breit, wie sie es braucht, mindestens breite.
func zeige(neu: Control, breite: float) -> void:
	if inhalt:
		inhalt.hide()
		inhalt.queue_free()
	inhalt = neu
	_breite = breite
	_blatt.add_child(neu)
	neu.position = Vector2(LINKS, OBEN)
	neu.custom_minimum_size.x = breite
	neu.minimum_size_changed.connect(_passe)
	_passe()
	show()


func _passe() -> void:
	if inhalt == null or not is_inside_tree() or size.y < 10.0:
		return
	var g := inhalt.get_combined_minimum_size()
	g.x = maxf(g.x, _breite)
	inhalt.size = g
	_faktor = minf(1.0, minf((size.y - OBEN - UNTEN) / g.y, (size.x - LINKS - RECHTS - 2.0 * RAND) / g.x))
	inhalt.scale = Vector2(_faktor, _faktor)
	g *= _faktor
	var oben := clampf(size.y - g.y - OBEN - UNTEN, -14.0, 30.0)
	var m := Vector2(roundf(g.x + LINKS + RECHTS), roundf(size.y - oben + 90.0))
	if m != _mass:
		_mass = m
		_haue()
	# Breite Tafeln stehen gerader, sonst wird die Schrift am Rand ungleich groß
	var dreh := lerpf(7.0, 1.5, clampf((m.x - 450.0) / 500.0, 0.0, 1.0))
	var mitte := Vector3(m.x, -m.y, 0) / 200.0
	_stein.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-1.6), deg_to_rad(dreh), 0)), Vector3(RAND, -oben, 0) / 100.0 + mitte) * Transform3D(Basis.IDENTITY, -mitte)
	_kamera.position = Vector3(size.x, -size.y, WEIT * 200.0) / 200.0
	_kamera.fov = rad_to_deg(2.0 * atan(size.y / 200.0 / WEIT))
	# So viele Bildpunkte, wie auf dem Bildschirm zu sehen sind
	var k := get_global_transform_with_canvas().get_scale().x * get_viewport().get_final_transform().get_scale().x
	_welt.size = Vector2i((size * k).round()).clampi(8, 8192)
	_blatt.size_2d_override = Vector2i(m)
	_blatt.size = Vector2i((m * k * 1.15).round()).clampi(8, 8192)


## Die Tafel steht still, nur ihr Betrachter atmet ein wenig mit
func schwebe(wo: Vector2) -> void:
	_kamera.position = Vector3(size.x, -size.y, WEIT * 200.0) / 200.0 + Vector3(wo.x, wo.y, 0) / 100.0


## Vom Bildschirm (in Punkten dieser Fläche) auf die Seite
func auf_seite(p: Vector2) -> Vector2:
	var hoch := tan(deg_to_rad(_kamera.fov) / 2.0)
	var d := Vector3((p.x / size.x * 2.0 - 1.0) * hoch * size.x / size.y, (1.0 - p.y / size.y * 2.0) * hoch, -1.0)
	var um := _stein.transform.affine_inverse()
	var o := um * _kamera.position
	d = um.basis * d
	var q := o - d * (o.z / d.z)
	return Vector2(q.x, -q.y) * 100.0


## Und zurück: wo eine Stelle der Seite auf dem Bildschirm liegt
func auf_bild(p: Vector2) -> Vector2:
	var q := _stein.transform * (Vector3(p.x, -p.y, 0) / 100.0) - _kamera.position
	var hoch := tan(deg_to_rad(_kamera.fov) / 2.0) * -q.z
	return Vector2((q.x / (hoch * size.x / size.y) + 1.0) * size.x / 2.0, (1.0 - q.y / hoch) * size.y / 2.0)


func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouse:
		return
	var n: InputEventMouse = e.duplicate()
	n.position = auf_seite(e.position)
	n.global_position = n.position
	if e is InputEventMouseMotion:
		n.relative = n.position - auf_seite(e.position - e.relative)
	_blatt.push_input(n, true)
	accept_event()


func _notification(was: int) -> void:
	if was == NOTIFICATION_MOUSE_ENTER:
		_blatt.notification(NOTIFICATION_VP_MOUSE_ENTER)
	elif was == NOTIFICATION_MOUSE_EXIT:
		_blatt.notification(NOTIFICATION_VP_MOUSE_EXIT)


## Tasten für Eingabefelder. Gibt zurück, ob die Seite sie gebraucht hat.
func taste(e: InputEvent) -> bool:
	if not is_visible_in_tree() or _blatt.gui_get_focus_owner() == null:
		return false
	_blatt.push_input(e, true)
	return _blatt.is_input_handled()


func _stoffe() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://oberflaeche/stele.gdshader")
	m.set_shader_parameter("stein_f", preload("res://grafik/stoffe/marmor_f.webp"))
	m.set_shader_parameter("stein_n", preload("res://grafik/stoffe/marmor_n.webp"))
	m.set_shader_parameter("seite", _blatt.get_texture())
	_vorn.material_override = m
	var k := StandardMaterial3D.new()
	k.roughness = 0.85
	_koerper.material_override = k


## Der Stein: vorn die Seite, ringsum gebrochene Kanten, oben rechts fehlt eine Ecke
func _haue() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var w := _mass.x / 100.0
	var h := _mass.y / 100.0
	var p := PackedVector2Array([Vector2(0, -h), Vector2(w, -h)])
	for i in 9:
		p.append(Vector2(w - r.randf_range(0.0, 0.05), lerpf(-h + 0.5, -1.25, i / 8.0)))
	p.append_array([Vector2(w - 0.16, -1.0), Vector2(w - 0.28, -0.78), Vector2(w - 0.62, -0.55), Vector2(w - 0.79, -0.24), Vector2(w - 1.18, -0.14)])
	var n := maxi(4, roundi((w - 2.0) / 0.45))
	for i in n + 1:
		p.append(Vector2(lerpf(w - 1.48, 0.52, float(i) / n), -r.randf_range(0.0, 0.07)))
	p.append_array([Vector2(0.23, -0.1), Vector2(0.1, -0.3)])
	for i in 9:
		p.append(Vector2(r.randf_range(0.0, 0.05), lerpf(-0.65, -h + 0.5, i / 8.0)))
	var innen := PackedVector2Array()
	for i in p.size():
		var e := (p[(i + 1) % p.size()] - p[i - 1]).normalized()
		innen.append(p[i] + Vector2(-e.y, e.x) * 0.07 * r.randf_range(0.7, 1.5))
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ecken := Geometry2D.triangulate_polygon(innen)
	for k in range(0, ecken.size(), 3):
		var d := [innen[ecken[k]], innen[ecken[k + 1]], innen[ecken[k + 2]]]
		if (d[1] - d[0]).cross(d[2] - d[0]) > 0.0:
			d.reverse()
		for q: Vector2 in d:
			s.set_normal(Vector3.BACK)
			s.set_tangent(Plane(1, 0, 0, 1))
			s.set_uv(Vector2(q.x / w, -q.y / h))
			s.add_vertex(Vector3(q.x, q.y, 0))
	_vorn.mesh = s.commit()
	(_vorn.material_override as ShaderMaterial).set_shader_parameter("mass", _mass)
	s = SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Array in [[innen, 0.0, p, -0.07], [p, -0.07, p, -DICK]]:
		for i in p.size():
			var j := (i + 1) % p.size()
			var a := Vector3(ring[0][i].x, ring[0][i].y, ring[1])
			var b := Vector3(ring[0][j].x, ring[0][j].y, ring[1])
			var c := Vector3(ring[2][j].x, ring[2][j].y, ring[3])
			var d := Vector3(ring[2][i].x, ring[2][i].y, ring[3])
			var nn := (b - a).cross(c - a).normalized()  # der Umriss läuft gegen den Uhrzeiger, das zeigt nach innen
			for q: Vector3 in [a, b, c, a, c, d]:
				s.set_normal(-nn)
				s.add_vertex(q)
	_koerper.mesh = s.commit()
	_efeu.position.x = w


## Efeu, der rechts hochklettert und die gebrochene Ecke überwächst. x = 0 ist der rechte Rand.
func _pflanze() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var b := Bau.new()
	b.stoff("blatt", Gruen.stoff())
	b.stoff("stamm", Kartenbild.glatt(Color("6e523c"), 0.95, 0.0, "rinde", 1.4, 1.2))
	for zweig: Array in [  # [Punkte, Blätter je Länge am Anfang und am Ende, Streuung]
			[[Vector2(0.12, -9.0), Vector2(-0.1, -7.2), Vector2(0.03, -5.7), Vector2(-0.2, -4.2)], 24.0, 4.0, 0.11],
			[[Vector2(-2.0, 0.0), Vector2(-1.0, -0.1), Vector2(-0.43, -0.62), Vector2(-0.07, -1.18)], 15.0, 25.0, 0.1],
			[[Vector2(-0.07, -1.18), Vector2(-0.13, -2.0), Vector2(0.0, -3.1)], 20.0, 4.0, 0.07]]:
		var wege: Array = zweig[0]
		for i in wege.size() - 1:
			var von: Vector2 = wege[i]
			var bis: Vector2 = wege[i + 1]
			b.stab("stamm", Vector3(von.x, von.y, 0.02), Vector3(bis.x, bis.y, 0.02), 0.02, 0.016, 5)
			for k in int(von.distance_to(bis) * lerpf(zweig[1], zweig[2], (i + 0.5) / (wege.size() - 1))):
				var q := von.lerp(bis, r.randf()) + Vector2(r.randfn(0, zweig[3]), r.randfn(0, zweig[3]))
				var n := Vector3(r.randf_range(-0.5, 0.6), r.randf_range(-0.1, 0.7), 1).normalized()
				var x := n.cross(Vector3.UP).normalized().rotated(n, r.randf_range(-0.9, 0.9)) * -r.randf_range(0.14, 0.28)
				Gruen.karte(b, Gruen.EFEU, Vector3(q.x, q.y, r.randf_range(0.04, 0.18)), x, n.cross(x), n, Color("7fae4a").lerp(Color("4f7f3a"), r.randf()).srgb_to_linear() * r.randf_range(0.45, 0.8), 0.3)
	b.fertig(_efeu)
