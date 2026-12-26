class_name Sicht
extends Camera3D
## Kamera des eigenen Spielers und die Waffe in der Hand.

const HUEFTE := Vector3(0.175, -0.17, -0.4)
const VISIER_Z := -0.27
const IGEL := Vector3(-0.02, -0.85, -0.5)  # Griff des Gladiatorenschilds: Der Rand bleibt unter der Bildmitte
const IGEL_SEITE := Vector3(-0.54, -0.5, -0.42)  # im Sprint und beim Werfen hängt es links
const SCHILD := Vector3(0.05, -0.44, -0.4)  # Griff der Pfanne, wenn sie schützt

var sichtfeld := 105.0  # waagerecht bei 16:9
var im_rohr := false
var modell: WaffeModell
var arme := Arme.new()
var _waffen := {}
var _hieb := 9.0
var _wurf := 9.0
var _schlag := 9.0
var _faust_rechts := false  # ohne Pfanne schlagen beide Fäuste im Wechsel
var _wechsel := 1.0
var _wurfding := {}  # Granate und Rauch in der Hand
var _halten := 0.0
var _was := 0
var _blitz := MeshInstance3D.new()
var _blitz_t := 0.0
var _blitz_gez: StandardMaterial3D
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
	for id: String in Werte.WAFFEN:
		var w := WaffeModell.new(id, true)
		w.visible = false
		add_child(w)
		_waffen[id] = w
	for art: int in [Werte.GRANATE, Werte.RAUCH]:
		var b := Bau.new()
		b.stoffe = WaffeModell.stoffe(true)
		WaffenFormen.stielgranate(b, art == Werte.RAUCH)
		var n := Node3D.new()
		WaffeModell._haenge(b.netze(), n, false)
		n.visible = false
		add_child(n)
		_wurfding[art] = n
	var q := QuadMesh.new()
	q.size = Vector2(0.19, 0.19)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _stern()
	m.albedo_color = Color(1.9, 1.35, 0.75)
	WaffeModell.handsicht(m)
	q.material = m
	_blitz.mesh = q
	_blitz_gez = m.duplicate()
	_blitz_gez.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_blitz_gez.albedo_texture = _stern_gezeichnet()
	_blitz_gez.albedo_color = Color(1.6, 1.6, 1.6)
	_blitz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blitz.visible = false
	add_child(_blitz)
	add_child(arme)
	setze("hoplit", Color.WHITE)
	nimm("wolf")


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


func nimm(id: String) -> void:
	if modell and modell.id == id:
		return
	if modell:
		modell.visible = false
	modell = _waffen[id]
	modell.visible = true
	_blitz.reparent(modell, false)
	_blitz.position = modell.muendung + Vector3(0, 0, -0.03)
	_wechsel = 0.0
	_anlegen = 0.0


## Sofort in die Augen dieses Spielers, mit der Waffe in der Hand und so weit gezoomt wie er gerade ist
func springe(s: Spieler) -> void:
	nimm(s.waffe["id"])
	_wechsel = 1.0
	_anlegen = smoothstep(0.0, 1.0, s.anlegen)
	_schlag = 9.0


## Arme und Gladiatorenschild in der Farbe des Spielers
func setze(gestalt: String, farbe: Color) -> void:
	arme.setze(gestalt, farbe)
	_waffen["igel"].faerbe(arme.stoff)


func alle() -> Array:
	return _waffen.values()


func hieb() -> void:
	_hieb = 0.0


func schlag() -> void:
	_schlag = 0.0
	_faust_rechts = not _faust_rechts


func wirf() -> void:
	_wurf = 0.0


## Wo das Seil des Hakens beginnt
func hand() -> Vector3:
	return global_transform * Vector3(-0.22, -0.2, -0.3)


## Eigene Waffe zeigen oder verstecken. Ein Mündungsfeuer bleibt dabei nie stehen.
func zeige_waffe(an: bool) -> void:
	modell.visible = an
	arme.visible = an
	for art: int in _wurfding:
		_wurfding[art].visible = false
	_blitz_t = 0.0
	_blitz.visible = false


func schuss(blitzt := true) -> void:
	_stoss_v += 64.0 * minf(1.5, sqrt(modell.wucht))
	_kipp = randf_range(-1, 1)
	_blitz_t = 0.035 if blitzt else 0.0
	_blitz.rotation.z = randf() * TAU
	_blitz.material_override = _blitz_gez if Guete.look == 1 else null
	_blitz.scale = Vector3.ONE * randf_range(0.8, 1.25) * lerpf(1.0, 0.6, _anlegen) * sqrt(modell.wucht)


func getroffen(staerke: float) -> void:
	_wackeln = minf(1.0, _wackeln + staerke / 40.0)


## Ungefähre Lage der Mündung in der Welt, für Leuchtspur und Licht
func muendung() -> Vector3:
	return global_transform * (modell.position + modell.basis * modell.muendung * Vector3(1, 1, 1.2))


func zeige(s: Spieler, dt: float, maus: Vector2) -> void:
	_zeit += dt
	maus *= 1.0 / 120.0 / maxf(dt, 0.001)  # Die Waffe zieht bei jeder Bildrate gleich weit nach
	nimm(s.waffe["id"])
	_hieb += dt
	_wurf += dt
	_schlag += dt
	_wechsel = minf(1.0, _wechsel + dt / 0.35)
	_zeige_wurfding(s, dt)
	if s.hat_schild():
		_zeige_schild(s, dt, maus)
		_kamera(s, dt, 0.0)
		return
	if s.waffe["nahkampf"]:
		_zeige_nahkampf(s, dt, maus)
		_kamera(s, dt, 0.0)
		return
	# Anlegen: schneller Beginn, weiche Landung, in beide Richtungen
	var ziel := 1.0 if s.will_zielen and s.anlegen > 0.0 and s.laden <= 0.0 and not s.sprintet else 0.0
	_anlegen += (ziel - _anlegen) * (1.0 - exp(-dt * (3.6 if ziel > 0.5 else 4.4) / float(s.waffe["anlegen"]) * s.tempo_wert()))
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
	var rp := 1.0 - s.laden / s.laden_dauer if s.laden > 0.0 else 0.0
	var rl := pow(maxf(0.0, sin(PI * clampf(rp * 1.08, 0.0, 1.0))), 0.6) if s.laden > 0.0 else 0.0
	# Das Raketenrohr geht zum Laden ganz nach unten aus dem Bild und kommt geladen wieder hoch
	var weg := 0.0
	if modell.daten["laden"] == "rakete":
		rl = 0.0
		weg = smoothstep(0.0, 0.2, rp) * (1.0 - smoothstep(0.8, 1.0, rp))
	modell.position = Vector3(
		lerpf(HUEFTE.x, 0.0, e) + sin(_wipp) * 0.011 * b + _zug.x * (1.0 - e * 0.7),
		lerpf(HUEFTE.y, -modell.visier, e) - (1.0 - _wechsel) * 0.2 - absf(cos(_wipp)) * 0.012 * b + sin(_zeit * 1.1) * 0.0016 * (1.0 - e) + _zug.y * (1.0 - e * 0.7) - rl * 0.05 - _sprint * 0.045 - wende * 0.016 - _halten * 0.13 - weg * 0.55,
		lerpf(HUEFTE.z, VISIER_Z, e) + _stoss * lerpf(0.05, 0.026, e))
	modell.rotation = Vector3(
		_stoss * lerpf(0.085, 0.02, e) - _sprint * 0.22 + rl * 0.34 - weg * 0.6 + wende * 0.045 + _zug.y * 1.4 * (1.0 - e * 0.6),
		lerpf(0.035, 0.0, e) + _sprint * 0.72 + _zug.x * 1.5 * (1.0 - e * 0.6) + _stoss * _kipp * 0.012,
		_stoss * _kipp * 0.03 * (1.0 - e) - rl * 0.5 + _sprint * 0.2 - wende * (0.17 if ziel > 0.5 else 0.09) - _zug.x * 1.6 * (1.0 - e * 0.6))
	modell.bewege(s, rp if s.laden > 0.0 else -1.0)
	# Mit Zielfernrohr verschwindet die Waffe hinter dem Rohrbild
	im_rohr = bool(s.waffe["fernrohr"]) and e > 0.86
	modell.visible = s.lebt and not im_rohr
	_kamera(s, dt, e)


## Granate oder Rauch: heben, solange die Taste gehalten wird, beim Loslassen nach vorn schwingen
func _zeige_wurfding(s: Spieler, dt: float) -> void:
	if s.holt_aus > 0:
		_was = s.holt_aus
	_halten += ((1.0 if s.holt_aus > 0 else 0.0) - _halten) * minf(1.0, dt * 14.0)
	var schwung := clampf(_wurf / 0.3, 0.0, 1.0)
	for art: int in _wurfding:
		var n: Node3D = _wurfding[art]
		n.visible = s.lebt and art == _was and (s.holt_aus == art or _wurf < 0.07)
		n.position = Vector3(0.2, -0.36 + 0.24 * _halten, -0.46 - 0.25 * (1.0 - schwung if s.holt_aus == 0 else 0.0))
		n.rotation = Vector3(0.9 + 0.35 * _halten, -0.25, 0.15)


## Vor dem Körper, im Sprint links daneben, beim Stoß nach vorn oben
func _zeige_schild(s: Spieler, dt: float, maus: Vector2) -> void:
	im_rohr = false
	_blitz.visible = false
	_zug += (Vector2(clampf(maus.x * -1.1, -0.05, 0.05), clampf(maus.y * 1.1, -0.05, 0.05)) - _zug) * minf(1.0, dt * 9.0)
	_sprint += (smoothstep(0.0, 1.0, s.hebt) - _sprint) * minf(1.0, dt * 30.0)
	var v := clampf(s.flach() / 6.0, 0.0, 1.3) if s.boden else 0.0
	if v > 0.05 and s.rutscht <= 0.0:
		_wipp += dt * (5.0 + s.flach() * 1.35)
	var stoss := Figur.stosskurve(_hieb)
	# anlegen fällt auch beim Stoß, dort zählt aber die Stoßbewegung
	var e := maxf(smoothstep(0.0, 1.0, s.anlegen), 1.0 - smoothstep(0.35, 0.6, _hieb))
	modell.position = IGEL_SEITE.lerp(IGEL, e) + Vector3(0.02, 0.16, -0.26) * stoss \
			+ Vector3(sin(_wipp) * 0.012 * v + _zug.x, -absf(cos(_wipp)) * 0.016 * v + _zug.y - (1.0 - _wechsel) * 0.35, 0)
	modell.rotation = Vector3(-0.1 * e - 0.28 * stoss, 1.05 * (1.0 - e) + _zug.x * 0.8, 0.12 * (1.0 - e) + 0.03 * e)
	modell.visible = s.lebt


func _zeige_nahkampf(s: Spieler, dt: float, maus: Vector2) -> void:
	im_rohr = false
	_zug += (Vector2(clampf(maus.x * -1.1, -0.05, 0.05), clampf(maus.y * 1.1, -0.05, 0.05)) - _zug) * minf(1.0, dt * 11.0)
	_sprint += (smoothstep(0.0, 1.0, s.hebt) - _sprint) * minf(1.0, dt * 30.0)
	var v := clampf(s.flach() / 6.0, 0.0, 1.3) if s.boden else 0.0
	if v > 0.05 and s.rutscht <= 0.0:
		_wipp += dt * (5.0 + s.flach() * 1.35)
	var pfanne := modell.id == "karpfen"
	var dauer := 60.0 / float(s.waffe["rpm"]) * 0.85
	var u := clampf(_hieb / dauer, 0.0, 1.0)
	var aus := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.34, 1.0, u))  # schnell hin, langsam zurück
	var hol := smoothstep(0.0, 0.25, clampf(_wurf / 0.45, 0.0, 1.0)) * (1.0 - smoothstep(0.5, 1.0, clampf(_wurf / 0.45, 0.0, 1.0)))
	var o := Vector3(0.2, -0.17, -0.42) + Vector3(sin(_wipp) * 0.014 * v, -absf(cos(_wipp)) * 0.014 * v - _sprint * 0.05 - (1.0 - _wechsel) * 0.2, 0)
	o += Vector3(_zug.x, _zug.y, 0)
	if pfanne:
		o += Vector3(-0.17, 0.1, -0.16) * aus
		modell.rotation = Vector3(1.05 - aus * 1.35 + _sprint * 0.2, 0.25 + aus * 0.55, -0.35 + aus * 0.9)
	else:
		o += Vector3(-0.13, 0.05, -0.22) * aus + Vector3(-0.06, 0.06, -0.2) * hol
		modell.rotation = Vector3(0.55 - aus * 0.6 - hol * 0.9 + _sprint * 0.25, 0.42 - aus * 0.3, -0.3 + aus * 0.5)
	if pfanne and s.anlegen > 0.0:  # als Schild vor dem Oberkörper, der Blick darüber bleibt frei
		var e := smoothstep(0.0, 1.0, s.anlegen)
		o = o.lerp(SCHILD + Vector3(sin(_wipp) * 0.008 * v + _zug.x, -absf(cos(_wipp)) * 0.01 * v + _zug.y, 0), e)
		modell.rotation = modell.rotation.lerp(Vector3(PI / 2.0 - 0.12, 0.0, 0.08), e)
	modell.position = o
	modell.visible = s.lebt and (s.messer > 0 or not pfanne and _wurf < 0.12)
	if s.holt_aus in [Werte.MESSER, Werte.PFANNE]:  # ausholen
		modell.position += Vector3(0.05, 0.08, 0.08) * _halten
		modell.rotation.x += 0.8 * _halten
	elif s.holt_aus == Werte.RAUCH:
		modell.position.y -= 0.13 * _halten
	_blitz.visible = false


func _kamera(s: Spieler, dt: float, e: float) -> void:
	var ding: Node3D = null
	for n: Node3D in _wurfding.values():
		if n.visible:
			ding = n
	var faust := Figur.schlagkurve(_schlag) if s.lebt else 0.0
	modell.position += Vector3(0.05, -0.035, 0.05) * faust  # die Waffe macht der Faust Platz
	modell.rotation.z -= 0.18 * faust
	if Haende.art == "ohne":  # ohne Arm stößt die Waffe selbst zu
		modell.position += Vector3(-0.16, 0.05, -0.2) * faust
		modell.rotation.y += 0.5 * faust
	arme.folge(modell, 1.0 - s.laden / s.laden_dauer if s.laden > 0.0 else 0.0, ding, faust, s.lebt and s.nur_faeuste(), _faust_rechts)
	_blitz_t -= dt
	_blitz.visible = _blitz_t > 0.0
	_wackeln = maxf(0.0, _wackeln - dt * 3.5)
	var ruettel := _wackeln * _wackeln * 0.02
	position = s.auge() - Vector3(0, s.hub, 0)
	rotation = Vector3(clampf(s.pitch + s.rueck.x, -1.54, 1.54) + sin(_zeit * 47.0) * ruettel, s.yaw + s.rueck.y + sin(_zeit * 39.0) * ruettel, 0)
	var senkrecht := 2.0 * atan(tan(deg_to_rad(sichtfeld) / 2.0) * 9.0 / 16.0)
	fov = rad_to_deg(senkrecht) * lerpf(1.0, float(s.waffe["zoom"]), e) + _sprint * 2.0


## Mündungsstern in drei Farben mit Tuscherand
static func _stern_gezeichnet() -> ImageTexture:
	var n := 192
	var b := Image.create(n, n, true, Image.FORMAT_RGBA8)
	var lang := [1.0, 0.62, 0.86, 0.55, 0.95, 0.66, 0.8, 0.58, 0.9]
	for y in n:
		for x in n:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / n * 2.0 - Vector2.ONE
			var w := fposmod(p.angle() / TAU, 1.0) * 9.0
			var k := int(w)
			var r: float = lang[k] * (1.0 - 0.66 * absf(fposmod(w, 1.0) - 0.5) * 2.0)
			var d := r - p.length()
			var f := Color(0.02, 0.01, 0.03) if d < 0.05 else (Color(1.0, 0.36, 0.04) if d < 0.2 else (Color(1.0, 0.8, 0.2) if d < 0.34 else Color(1.0, 0.98, 0.86)))
			f.a = clampf(d * n * 0.4 + 0.5, 0.0, 1.0)
			b.set_pixel(x, y, f)
	b.generate_mipmaps()
	return ImageTexture.create_from_image(b)
