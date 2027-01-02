class_name Sicht
extends Camera3D
## Kamera des eigenen Spielers und die Waffe in der Hand.

const HUEFTE := Vector3(0.175, -0.17, -0.4)
const VISIER_Z := -0.27
const HOCH := Vector3(0.27, -0.27, -0.42)  # im taktischen Sprint, der Lauf zeigt zum Himmel
const HOCH_DREH := Vector3(1.12, 0.12, -0.16)
## So viel vom Schwanken der Waffe bleibt angelegt übrig: beim Laufen, beim Nachziehen zur Seite und beim Verdrehen
const RUHE_LAUFEN := 0.05
const RUHE_ZUG := 0.15
const RUHE_DREHUNG := 0.2
const IGEL := Vector3(-0.02, -0.85, -0.5)  # Griff des Gladiatorenschilds: Der Rand bleibt unter der Bildmitte
const IGEL_SEITE := Vector3(-0.54, -0.5, -0.42)  # im Sprint und beim Werfen hängt es links
const SCHILD := Vector3(0.05, -0.44, -0.4)  # Griff der Pfanne, wenn sie schützt
const PFANNE_WEG: Array[Vector3] = [Vector3(0.34, 0.03, -0.42), Vector3(0.1, -0.1, -0.5), Vector3(-0.12, -0.23, -0.5)]  # ausgeholt, Treffer, durchgezogen
const PFANNE_ARM: Array[Vector3] = [Vector3(0.34, -0.5, -0.36), Vector3(0.3, -0.42, -0.12)]  # Ellbogen dazu, am Anfang und am Ende: so bleibt das Handgelenk fast gerade

var sichtfeld := 105.0  # waagerecht bei 16:9
var im_rohr := false
var modell: WaffeModell
var arme := Arme.new()
var _waffen := {}
var _hieb := 9.0
var _wurf := 9.0
var _ellbogen := Arme.ELLBOGEN_HIEB  # rechts, mit Dolch oder Pfanne
var _schlag := 9.0
var _faust_rechts := false  # ohne Pfanne schlagen beide Fäuste im Wechsel
var _wechsel := 1.0
var _wurfding := {}  # Granate und Rauch in der Hand
var _halten := 0.0
var _was := 0
var _blitz := MeshInstance3D.new()
var _blitz_t := 0.0
var _anlegen := 0.0
var _stoss := 0.0
var _stoss_v := 0.0
var _kipp := 0.0
var _zug := Vector2.ZERO
var _wipp := 0.0
var _sprint := 0.0
var _hoch := 0.0
var _wackeln := 0.0
var _klettert := 0.0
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
	var b := v * lerpf(1.0, RUHE_LAUFEN, e)
	var zug := _zug * lerpf(1.0, RUHE_ZUG, e)
	var dreh := _zug * lerpf(1.0, RUHE_DREHUNG, e)
	var rp := 1.0 - s.laden / s.laden_dauer if s.laden > 0.0 else 0.0
	var rl := pow(maxf(0.0, sin(PI * clampf(rp * 1.08, 0.0, 1.0))), 0.6) if s.laden > 0.0 else 0.0
	# Das Raketenrohr geht zum Laden ganz nach unten aus dem Bild und kommt geladen wieder hoch
	var weg := 0.0
	if modell.daten["laden"] == "rakete":
		rl = 0.0
		weg = smoothstep(0.0, 0.2, rp) * (1.0 - smoothstep(0.8, 1.0, rp))
	modell.position = Vector3(
		lerpf(HUEFTE.x, 0.0, e) + sin(_wipp) * 0.011 * b + zug.x,
		lerpf(HUEFTE.y, -modell.visier, e) - (1.0 - _wechsel) * 0.2 - absf(cos(_wipp)) * 0.012 * b + sin(_zeit * 1.1) * 0.0016 * (1.0 - e) + zug.y - rl * 0.05 - _sprint * 0.045 - wende * 0.016 - _halten * 0.13 - weg * 0.55,
		lerpf(HUEFTE.z, VISIER_Z, e) + _stoss * lerpf(0.05, 0.026, e))
	modell.rotation = Vector3(
		_stoss * lerpf(0.085, 0.02, e) - _sprint * 0.22 + rl * 0.34 - weg * 0.6 + wende * 0.045 + dreh.y * 1.4,
		lerpf(0.035, 0.0, e) + _sprint * 0.72 + dreh.x * 1.5 + _stoss * _kipp * 0.012,
		_stoss * _kipp * 0.03 * (1.0 - e) - rl * 0.5 + _sprint * 0.2 - wende * (0.17 if ziel > 0.5 else 0.09) - dreh.x * 1.6)
	_hoch += (smoothstep(0.0, 1.0, s.hoch) - _hoch) * minf(1.0, dt * 30.0)
	if _hoch > 0.001:
		var kurz := 0.09 if modell.id == "adler" else 0.0  # die Pistole wäre sonst kaum im Bild
		modell.position = modell.position.lerp(HOCH + Vector3(sin(_wipp) * 0.02 * v + zug.x, kurz - absf(cos(_wipp)) * 0.024 * v + zug.y, 0), _hoch)
		modell.rotation = modell.rotation.lerp(HOCH_DREH + Vector3(sin(_wipp * 2.0) * 0.03 * v, 0, sin(_wipp) * 0.05 * v), _hoch)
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
	_zug += (Vector2(clampf(maus.x * -1.1, -0.05, 0.05), clampf(maus.y * 1.1, -0.05, 0.05)) - _zug) * minf(1.0, dt * 14.0)
	_sprint += (smoothstep(0.0, 1.0, s.hebt) - _sprint) * minf(1.0, dt * 30.0)
	var v := clampf(s.flach() / 6.0, 0.0, 1.3) if s.boden else 0.0
	if v > 0.05 and s.rutscht <= 0.0:
		_wipp += dt * (5.0 + s.flach() * 1.35)
	var stoss := Figur.stosskurve(_hieb)
	# anlegen fällt auch beim Stoß, dort zählt aber die Stoßbewegung
	var e := maxf(smoothstep(0.0, 1.0, s.anlegen), 1.0 - smoothstep(0.35, 0.6, _hieb))
	modell.position = IGEL_SEITE.lerp(IGEL, e) + Vector3(0.02, 0.16, -0.26) * stoss \
			+ Vector3(sin(_wipp) * 0.008 * v + _zug.x, -absf(cos(_wipp)) * 0.01 * v + _zug.y - (1.0 - _wechsel) * 0.35, 0)
	modell.rotation = Vector3(-0.1 * e - 0.28 * stoss, 1.05 * (1.0 - e) + _zug.x * 0.8, 0.12 * (1.0 - e) + 0.03 * e)
	modell.visible = s.lebt


func _zeige_nahkampf(s: Spieler, dt: float, maus: Vector2) -> void:
	im_rohr = false
	_ellbogen = Arme.ELLBOGEN_HIEB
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
	var holt := _halten if s.holt_aus in [Werte.MESSER, Werte.PFANNE] else 0.0  # zum Werfen
	var o := Vector3(0.2, -0.17, -0.42) + Vector3(sin(_wipp) * 0.014 * v, -absf(cos(_wipp)) * 0.014 * v - _sprint * 0.05 - (1.0 - _wechsel) * 0.2, 0)
	o += Vector3(_zug.x, _zug.y, 0)
	if pfanne:
		var lage := Figur.pfannenhieb(_hieb, Transform3D(Basis.from_euler(Vector3(1.05 + _sprint * 0.2 + 0.8 * holt, 0.25, -0.35)), o), PFANNE_WEG, Vector2(130, 80))
		var e := smoothstep(0.0, 1.0, s.anlegen)  # als Schild vor dem Oberkörper, der Blick darüber bleibt frei
		o = lage.origin.lerp(SCHILD + Vector3(sin(_wipp) * 0.008 * v + _zug.x, -absf(cos(_wipp)) * 0.01 * v + _zug.y, 0), e)
		modell.quaternion = lage.basis.get_rotation_quaternion().slerp(Quaternion.from_euler(Vector3(PI / 2.0 - 0.12, 0.0, 0.08)), e)
		var k := Figur.hiebkurve(_hieb)
		_ellbogen = Arme.ELLBOGEN_HIEB.lerp(PFANNE_ARM[0].lerp(PFANNE_ARM[1], k.x * k.x), k.y * (1.0 - e))
	else:
		o += Vector3(-0.13, 0.05, -0.22) * aus + Vector3(-0.06, 0.06, -0.2) * hol
		modell.rotation = Vector3(0.55 - aus * 0.6 - hol * 0.9 + _sprint * 0.25 + 0.8 * holt, 0.42 - aus * 0.3, -0.3 + aus * 0.5)
	modell.position = o
	modell.visible = s.lebt and (s.messer > 0 or not pfanne and _wurf < 0.12)
	modell.position += Vector3(0.05, 0.08, 0.08) * holt
	if s.holt_aus == Werte.RAUCH:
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
	_klettert += ((1.0 if s.klettert and s.lebt else 0.0) - _klettert) * minf(1.0, dt * 16.0)
	modell.position.y -= 0.3 * _klettert
	arme.folge(modell, 1.0 - s.laden / s.laden_dauer if s.laden > 0.0 else 0.0, ding, faust, s.lebt and s.nur_faeuste(), _faust_rechts, _ellbogen)
	if _klettert > 0.02 and not s.hat_schild():
		arme.stuetze(_klettert)
	_blitz_t -= dt
	_blitz.visible = _blitz_t > 0.0
	_wackeln = maxf(0.0, _wackeln - dt * 3.5)
	var ruettel := _wackeln * _wackeln * 0.02
	position = s.auge() - Vector3(0, s.hub, 0)
	rotation = Vector3(clampf(s.pitch + s.rueck.x, -1.54, 1.54) + sin(_zeit * 47.0) * ruettel, s.yaw + s.rueck.y + sin(_zeit * 39.0) * ruettel, 0.07 * _klettert if s.durch else 0.0)
	var senkrecht := 2.0 * atan(tan(deg_to_rad(sichtfeld) / 2.0) * 9.0 / 16.0)
	fov = rad_to_deg(senkrecht) * lerpf(1.0, float(s.waffe["zoom"]), e) + _sprint * 2.0
