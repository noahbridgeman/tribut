class_name WaffeModell
extends Node3D
## Modell einer Waffe. Die Netze werden einmal je Waffe gebaut und von allen Modellen geteilt.
## Lauf nach -z, Ursprung oben am Griff.

static var _lager := {}
static var _stoffe := {}

var id: String
var daten: Dictionary
var muendung: Vector3
var huelse := Vector3.INF  # Auswurf, INF = keine Hülse
var visier := 0.1
var wucht := 1.0
const SCHILD_GROSS := Vector3(1.5, 1.5, 1.3)
const SCHILD_VOR := 0.1  # so weit liegt es vor dem Griff

var teil := Node3D.new()  # Magazin, Verschluss, Läufe, Bolzen
var _teil_ort := Vector3.ZERO
var _platte: MeshInstance3D  # das Gladiatorenschild trägt die Spielerfarbe
var _sehne: Node3D  # entspannte Sehne der Armbrust


## in_hand: Waffe der eigenen Sicht. Sie bekommt ein eigenes Sichtfeld und ragt nie in Wände.
func _init(waffe: String, in_hand: bool) -> void:
	id = waffe
	var key := id + ("1" if in_hand else "0")
	if not _lager.has(key):
		_lager[key] = _bauen(id, in_hand)
	var l: Dictionary = _lager[key]
	daten = l["daten"]
	visier = daten["visier"]
	wucht = daten.get("wucht", 1.0)
	muendung = Vector3(0, daten["mund"][1], -daten["mund"][0])
	if daten.has("huelse"):
		var h: Array = daten["huelse"]
		huelse = Vector3(h[0], h[1], -h[2])
	if daten.has("teil"):
		_teil_ort = Vector3(0, daten["teil"][1], -daten["teil"][0])
	_haenge(l["fest"], self, not in_hand)
	if daten.has("schild"):
		_platte = get_child(0)
	_haenge(l["teil"], teil, not in_hand)
	teil.position = _teil_ort
	add_child(teil)
	if daten.has("sehne"):
		_sehne = Node3D.new()
		_haenge(l["sehne"], _sehne, not in_hand)
		_sehne.visible = false
		add_child(_sehne)


## Was Magazin, Vorderschaft oder Läufe gerade tun, für die Hand daran
func mitnahme() -> Transform3D:
	return teil.transform * Transform3D(Basis.IDENTITY, -_teil_ort)


## Stoff mit der Spielerfarbe, wie an der Figur
func faerbe(m: Material) -> void:
	if _platte:
		_platte.material_override = m


static func _haenge(netze: Array, an: Node3D, schatten: bool) -> void:
	for n: Array in netze:
		var m := MeshInstance3D.new()
		m.mesh = n[0]
		m.material_override = n[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if schatten else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		an.add_child(m)


static func stoffe(in_hand: bool) -> Dictionary:
	if not _stoffe.has(in_hand):
		var s := {
			"gun": _stoff("5c6379"), "schwarz": _stoff("3d4358"), "eisen": _stoff("515870"), "hell": _stoff("8d97ad"), "messing": _stoff("e6a93a"), "loch": _stoff("10121c"),
			"holz": _stoff("9a5532"), "dunkel": _stoff("753e2a"), "birke": _stoff("c98d54"), "oliv": _stoff("6f7a4a"), "sand": _stoff("c2a468"),
			"ziegel": _stoff("b9472e"), "seil": _stoff("d3bd8b"), "weiss": _stoff("efe8da"), "glas": _stoff("2b5a78"),
		}
		if in_hand:
			for m: ShaderMaterial in s.values():
				m.set_shader_parameter("in_hand", true)
		_stoffe[in_hand] = s
	return _stoffe[in_hand]


## Schlichte Farbflächen, nur die Kanten sind heller
static func _stoff(farbe: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://grafik/waffe.gdshader")
	m.set_shader_parameter("farbe", Color(farbe))
	return m


## Dasselbe für fertige Stoffe von Godot, etwa das Mündungsfeuer
static func handsicht(m: StandardMaterial3D) -> void:
	m.use_fov_override = true
	m.fov_override = 58.0
	m.use_z_clip_scale = true
	m.z_clip_scale = 0.12


static func _bauen(waffe: String, in_hand: bool) -> Dictionary:
	var b := Bau.new()
	var m := Bau.new()
	b.stoffe = stoffe(in_hand)
	m.stoffe = b.stoffe
	var l := {"daten": WaffenFormen.baue(waffe, b, m)}
	l["fest"] = b.netze()
	if l["daten"].has("schild"):
		var netz := SurfaceTool.new()
		netz.append_from(Statue.netze("hoplit")["schild"], 0, Transform3D(Basis.from_scale(SCHILD_GROSS), Vector3(0, -0.48 * SCHILD_GROSS.y, -SCHILD_VOR)))
		var farbig := Figur.stoff(Figur.FARBEN["rot"])
		farbig.set_shader_parameter("in_hand", in_hand)
		(l["fest"] as Array).push_front([netz.commit(), farbig])
	l["teil"] = m.netze()
	if l["daten"].has("sehne"):
		WaffenFormen.s(b, "seil", [-0.272, 0.046, 0.215], [0.272, 0.046, 0.215], 0.0024, 0.0024, 6)
		l["sehne"] = b.netze()
	return l


static func _hin_her(p: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, p) * (1.0 - smoothstep(c, d, p))


## Bewegt Magazin, Verschluss oder Läufe. rp = Fortschritt des Nachladens (0 bis 1, -1 = lädt nicht)
func bewege(s: Spieler, rp: float) -> void:
	var o := _teil_ort
	var dreh := Vector3.ZERO
	var da := true
	match daten["laden"]:
		"magazin":
			var raus := _hin_her(rp, 0.12, 0.37, 0.5, 0.72)
			o += Vector3(0, -0.3, 0.05) * raus
			dreh.x = raus * 0.5
		"seite":
			var raus := _hin_her(rp, 0.12, 0.37, 0.5, 0.72)
			o += Vector3(-0.2, -0.42, 0.06) * raus
			dreh.z = raus * 0.5
		"kammer":  # Hebel hoch, zurück, vor, wieder zu
			var zug := 0.0
			var hoch := 0.0
			if rp >= 0.0:
				hoch = _hin_her(rp, 0.06, 0.14, 0.84, 0.94)
				zug = _hin_her(rp, 0.14, 0.26, 0.72, 0.84)
			elif s.munition > 0 or s.schuss_t < 0.3:
				hoch = _hin_her(s.schuss_t, 0.24, 0.34, 0.74, 0.84)
				zug = _hin_her(s.schuss_t, 0.34, 0.48, 0.56, 0.72)
			o.z += zug * 0.085
			dreh.z = hoch * 1.1
		"pumpe":
			var zug := _hin_her(s.schuss_t, 0.2, 0.32, 0.38, 0.52)
			if rp >= 0.0:
				zug = _hin_her(rp, 0.82, 0.89, 0.91, 0.99)
			o.z += zug * 0.095
		"knick":
			dreh.x = -_hin_her(rp, 0.06, 0.24, 0.74, 0.92) * 0.62
		"rakete":
			da = rp > 0.5 if rp >= 0.0 else s.munition > 0 and s.laden <= 0.0  # erscheint, während das Rohr unter dem Bild ist
		"bolzen":
			da = s.munition > 0 or rp > 0.7
			_sehne.visible = not da
	teil.position = o
	teil.rotation = dreh
	teil.visible = da
