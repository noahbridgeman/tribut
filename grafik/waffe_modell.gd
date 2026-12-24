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
var teil := Node3D.new()  # Magazin, Verschluss, Läufe, Bolzen
var _teil_ort := Vector3.ZERO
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
	_haenge(l["teil"], teil, not in_hand)
	teil.position = _teil_ort
	add_child(teil)
	if daten.has("sehne"):
		_sehne = Node3D.new()
		_haenge(l["sehne"], _sehne, not in_hand)
		_sehne.visible = false
		add_child(_sehne)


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
			"gun": Bau.matt(Color("5b6770"), 0.42, 0.55), "schwarz": Bau.matt(Color("2b3035"), 0.55, 0.25), "eisen": Bau.matt(Color("454b50"), 0.5, 0.5),
			"hell": Bau.matt(Color("98a2a9"), 0.3, 0.8), "messing": Bau.matt(Color("d6a548"), 0.3, 0.85), "loch": Bau.matt(Color("08090a"), 1.0),
			"holz": Bau.matt(Color("7a4b2c"), 0.5), "dunkel": Bau.matt(Color("4a2f20"), 0.5), "birke": Bau.matt(Color("c9a068"), 0.55),
			"oliv": Bau.matt(Color("69704a"), 0.6, 0.15), "sand": Bau.matt(Color("b39a63"), 0.6, 0.1), "ziegel": Bau.matt(Color("a8412c"), 0.7),
			"seil": Bau.matt(Color("cdb98c"), 0.95), "weiss": Bau.matt(Color("efece4"), 0.6), "glas": Bau.matt(Color("28435c"), 0.08, 0.6),
		}
		if in_hand:
			for m: StandardMaterial3D in s.values():
				handsicht(m)
		_stoffe[in_hand] = s
	return _stoffe[in_hand]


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
			da = s.munition > 0 or rp > 0.35
			if rp > 0.35:
				o.z -= (1.0 - smoothstep(0.35, 0.8, rp)) * 0.3
		"bolzen":
			da = s.munition > 0 or rp > 0.7
			_sehne.visible = not da
	teil.position = o
	teil.rotation = dreh
	teil.visible = da
