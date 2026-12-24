class_name WaffeModell
extends Node3D
## Das Modell der Waffe Wolf: Blechgehäuse, Bananenmagazin, Holzschaft.
## Maße in Metern, Lauf nach -z, Ursprung oben am Griff.

const MUENDUNG := Vector3(0, 0.056, -0.58)
const HUELSE := Vector3(0.024, 0.062, -0.02)
const VISIER := 0.104

var magazin := Node3D.new()


## in_hand: Waffe der eigenen Sicht. Sie bekommt ein eigenes Sichtfeld und ragt nie in Wände.
func _init(in_hand: bool) -> void:
	var stoffe := {
		"gun": Bau.matt(Color("5b6770"), 0.42, 0.55), "schwarz": Bau.matt(Color("2b3035"), 0.55, 0.25),
		"holz": Bau.matt(Color("7a4b2c"), 0.5), "hell": Bau.matt(Color("98a2a9"), 0.3, 0.8),
		"eisen": Bau.matt(Color("454b50"), 0.5, 0.5), "messing": Bau.matt(Color("d6a548"), 0.3, 0.85), "loch": Bau.matt(Color("08090a"), 1.0),
	}
	if in_hand:
		for m: StandardMaterial3D in stoffe.values():
			m.use_fov_override = true
			m.fov_override = 58.0
			m.use_z_clip_scale = true
			m.z_clip_scale = 0.12
	var neu := func() -> Bau:
		var x := Bau.new()
		x.stoffe = stoffe
		return x
	var b: Bau = neu.call()
	b.profil("gun", [[-0.115, 0.034], [0.13, 0.034], [0.142, 0.044], [0.142, 0.072], [0.1, 0.079], [-0.07, 0.079], [-0.115, 0.068]], 0.038, Transform3D.IDENTITY, 0.005)
	b.profil("gun", [[-0.075, 0.038], [0.128, 0.038], [0.126, 0.018], [0.066, 0.018], [0.058, 0.01], [-0.062, 0.008]], 0.031, Transform3D.IDENTITY, 0.003)
	b.profil("schwarz", [[0.064, 0.03], [0.13, 0.03], [0.129, 0.012], [0.067, 0.012]], 0.034, Transform3D.IDENTITY, 0.002)
	_kiste(b, "schwarz", 0.0392, 0.013, 0.06, 0, 0.06, 0.02)
	b.profil("holz", [[0.14, 0.036], [0.3, 0.04], [0.315, 0.05], [0.315, 0.066], [0.3, 0.073], [0.14, 0.075]], 0.043, Transform3D.IDENTITY, 0.007)
	_rohr(b, "gun", 0.0072, 0.14, 0.45, 0.081)
	_rohr(b, "gun", 0.0085, 0.3, 0.57, 0.056)
	_rohr(b, "schwarz", 0.0125, 0.535, 0.575, 0.056)
	_rohr(b, "loch", 0.0056, 0.5745, 0.5762, 0.056)
	b.profil("gun", [[0.435, 0.05], [0.465, 0.05], [0.46, 0.09], [0.44, 0.09]], 0.014, Transform3D.IDENTITY, 0.002)
	# Griff
	b.profil("holz", [[-0.026, 0.012], [0.016, 0.012], [0.01, -0.011], [-0.005, -0.036], [-0.014, -0.08], [-0.06, -0.076], [-0.051, -0.025], [-0.036, 0.001]], 0.029, Transform3D.IDENTITY, 0.005)
	# Abzug mit Bügel
	b.profil("schwarz", [[0.01, 0.014], [0.014, 0.014], [0.014, -0.014], [0.01, -0.014]], 0.0085, Transform3D.IDENTITY, 0.0)
	b.profil("schwarz", [[0.01, -0.014], [0.062, -0.014], [0.062, -0.018], [0.01, -0.018]], 0.0085, Transform3D.IDENTITY, 0.0)
	b.profil("schwarz", [[0.062, 0.014], [0.066, 0.014], [0.066, -0.018], [0.062, -0.018]], 0.0085, Transform3D.IDENTITY, 0.0)
	b.profil("hell", [[0.032, 0.012], [0.039, 0.012], [0.037, 0.0], [0.041, -0.009], [0.036, -0.009], [0.031, 0.0]], 0.005, Transform3D.IDENTITY, 0.0)
	# Schaft
	b.profil("holz", [[-0.112, 0.068], [-0.2, 0.06], [-0.33, 0.058], [-0.345, 0.048], [-0.35, -0.045], [-0.33, -0.056], [-0.2, 0.002], [-0.14, 0.026], [-0.112, 0.034]], 0.036, Transform3D.IDENTITY, 0.008)
	b.profil("hell", [[-0.338, 0.058], [-0.354, 0.05], [-0.359, -0.045], [-0.34, -0.058]], 0.035, Transform3D.IDENTITY, 0.002)
	_kiste(b, "gun", 0.018, 0.014, 0.05, 0, 0.084, 0.1)
	_kiste(b, "hell", 0.008, 0.006, 0.016, 0.023, 0.064, 0.0)
	# Kimme mit offener Kerbe, schlankes Korn mit kleinem Messingpunkt
	for s: float in [-1.0, 1.0]:
		_kiste(b, "schwarz", 0.0036, 0.0115, 0.0044, s * 0.0062, VISIER - 0.00575, 0.105)
	_kiste(b, "schwarz", 0.016, 0.005, 0.0044, 0, VISIER - 0.0100, 0.105)
	_kiste(b, "schwarz", 0.0029, 0.03, 0.0045, 0, VISIER - 0.015, 0.45)
	_kiste(b, "messing", 0.0029, 0.0032, 0.001, 0, VISIER - 0.0018, 0.4472)
	b.fertig(self, not in_hand)
	b = neu.call()
	b.profil("eisen", [[0.074, 0.04], [0.12, 0.04], [0.123, -0.03], [0.138, -0.09], [0.157, -0.142], [0.113, -0.158], [0.091, -0.1], [0.077, -0.035]], 0.023, Transform3D.IDENTITY, 0.002)
	b.fertig(magazin, not in_hand)
	add_child(magazin)


static func _kiste(b: Bau, id: String, w: float, h: float, l: float, x: float, y: float, vor: float) -> void:
	b.kasten(id, Vector3(x - w / 2, y - h / 2, -vor - l / 2), Vector3(x + w / 2, y + h / 2, -vor + l / 2), Transform3D.IDENTITY, minf(w, h) * 0.08)


static func _rohr(b: Bau, id: String, r: float, f0: float, f1: float, y: float) -> void:
	b.stab(id, Vector3(0, y, -f0), Vector3(0, y, -f1), r, r, 16, Transform3D.IDENTITY, true)
