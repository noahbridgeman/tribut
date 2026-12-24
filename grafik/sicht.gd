class_name Sicht
extends Camera3D
## Kamera des eigenen Spielers und die Waffe in der Hand.

const HUEFTE := Vector3(0.175, -0.17, -0.4)
const VISIER_Z := -0.27

var sichtfeld := 105.0  # waagerecht bei 16:9
var modell := WaffeModell.new(true)
var _blitz := MeshInstance3D.new()
var _blitz_t := 0.0
var _anlegen := 0.0
var _stoss := 0.0
var _stoss_v := 0.0
var _kipp := 0.0
var _zug := Vector2.ZERO
var _wipp := 0.0
var _sprint := 0.0
var _wackeln := 0.0
var _zeit := 0.0


func _init() -> void:
	near = 0.04
	far = 700.0
	add_child(modell)
	var q := QuadMesh.new()
	q.size = Vector2(0.19, 0.19)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _stern()
	m.albedo_color = Color(1.9, 1.35, 0.75)
	m.use_fov_override = true
	m.fov_override = 58.0
	m.use_z_clip_scale = true
	m.z_clip_scale = 0.12
	q.material = m
	_blitz.mesh = q
	_blitz.position = WaffeModell.MUENDUNG + Vector3(0, 0, -0.03)
	_blitz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blitz.visible = false
	modell.add_child(_blitz)


static func _stern() -> ImageTexture:
	var n := 96
	var bild := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
			var r := p.length()
			var w := p.angle()
			var zacke := 0.42 + 0.34 * pow(absf(cos(w * 2.5 + 0.4)), 6.0) + 0.12 * absf(sin(w * 4.0))
			var a := clampf(1.0 - r / zacke, 0.0, 1.0)
			bild.set_pixel(x, y, Color(1, lerpf(0.55, 1.0, a), lerpf(0.2, 0.9, a * a), pow(a, 0.8)))
	bild.generate_mipmaps()
	return ImageTexture.create_from_image(bild)


func schuss() -> void:
	_stoss_v += 64.0
	_kipp = randf_range(-1, 1)
	_blitz_t = 0.035
	_blitz.rotation.z = randf() * TAU
	_blitz.scale = Vector3.ONE * randf_range(0.8, 1.25) * lerpf(1.0, 0.6, _anlegen)


func getroffen(staerke: float) -> void:
	_wackeln = minf(1.0, _wackeln + staerke / 40.0)


## Ungefähre Lage der Mündung in der Welt, für Leuchtspur und Licht
func muendung() -> Vector3:
	return global_transform * (modell.position + modell.basis * WaffeModell.MUENDUNG * Vector3(1, 1, 1.2))


func zeige(s: Spieler, dt: float, maus: Vector2) -> void:
	_zeit += dt
	# Anlegen: schneller Beginn, weiche Landung, in beide Richtungen
	var ziel := 1.0 if s.will_zielen and s.anlegen > 0.0 and s.laden <= 0.0 and not s.sprintet else 0.0
	_anlegen += (ziel - _anlegen) * (1.0 - exp(-dt * (3.6 if ziel > 0.5 else 4.4) / float(Werte.WOLF["anlegen"])))
	if absf(ziel - _anlegen) < 0.002:
		_anlegen = ziel
	var e := _anlegen
	var wende := 4.0 * e * (1.0 - e)
	var h := minf(dt, 0.05) / 6.0
	for i in 6:
		_stoss_v += (-900.0 * _stoss - 40.0 * _stoss_v) * h
		_stoss = clampf(_stoss + _stoss_v * h, -0.35, 1.5)
	_zug += (Vector2(clampf(maus.x * -1.1, -0.05, 0.05), clampf(maus.y * 1.1, -0.05, 0.05)) - _zug) * minf(1.0, dt * 11.0)
	_sprint += (smoothstep(0.0, 1.0, s.hebt) - _sprint) * minf(1.0, dt * 30.0)
	var v := clampf(s.flach() / 6.0, 0.0, 1.3) if s.boden else 0.0
	if v > 0.05 and s.rutscht <= 0.0:
		_wipp += dt * (5.0 + s.flach() * 1.35)
	var b := v * (1.0 - e * 0.9)
	var rp := 1.0 - s.laden / float(Werte.WOLF["nachladen"]) if s.laden > 0.0 else 0.0
	var rl := pow(maxf(0.0, sin(PI * clampf(rp * 1.08, 0.0, 1.0))), 0.6) if s.laden > 0.0 else 0.0
	modell.position = Vector3(
		lerpf(HUEFTE.x, 0.0, e) + sin(_wipp) * 0.011 * b + _zug.x * (1.0 - e * 0.7),
		lerpf(HUEFTE.y, -WaffeModell.VISIER, e) - absf(cos(_wipp)) * 0.012 * b + sin(_zeit * 1.1) * 0.0016 * (1.0 - e) + _zug.y * (1.0 - e * 0.7) - rl * 0.05 - _sprint * 0.045 - wende * 0.016,
		lerpf(HUEFTE.z, VISIER_Z, e) + _stoss * lerpf(0.05, 0.026, e))
	modell.rotation = Vector3(
		_stoss * lerpf(0.085, 0.02, e) - _sprint * 0.22 + rl * 0.34 + wende * 0.045 + _zug.y * 1.4 * (1.0 - e * 0.6),
		lerpf(0.035, 0.0, e) + _sprint * 0.72 + _zug.x * 1.5 * (1.0 - e * 0.6) + _stoss * _kipp * 0.012,
		_stoss * _kipp * 0.03 * (1.0 - e) - rl * 0.5 + _sprint * 0.2 - wende * (0.17 if ziel > 0.5 else 0.09) - _zug.x * 1.6 * (1.0 - e * 0.6))
	var raus := 0.0
	if s.laden > 0.0:
		raus = clampf((rp - 0.12) / 0.25, 0.0, 1.0) if rp < 0.5 else clampf(1.0 - (rp - 0.5) / 0.22, 0.0, 1.0)
	modell.magazin.position = Vector3(0, -0.3 * raus, 0.05 * raus)
	modell.magazin.rotation.x = raus * 0.5
	_blitz_t -= dt
	_blitz.visible = _blitz_t > 0.0

	_wackeln = maxf(0.0, _wackeln - dt * 3.5)
	var ruettel := _wackeln * _wackeln * 0.02
	position = s.auge() - Vector3(0, s.hub, 0)
	rotation = Vector3(clampf(s.pitch + s.rueck.x, -1.54, 1.54) + sin(_zeit * 47.0) * ruettel, s.yaw + s.rueck.y + sin(_zeit * 39.0) * ruettel, 0)
	var senkrecht := 2.0 * atan(tan(deg_to_rad(sichtfeld) / 2.0) * 9.0 / 16.0)
	fov = rad_to_deg(senkrecht) * lerpf(1.0, float(Werte.WOLF["zoom"]), e) + _sprint * 2.0
