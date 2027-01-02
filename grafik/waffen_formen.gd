class_name WaffenFormen
## Formen der 14 Waffen. Maße in Metern: f = nach vorn, y = nach oben, Ursprung oben am Griff.
## Jede Funktion füllt b (fest) und m (beweglich: Magazin, Verschluss, Läufe) und nennt die wichtigen Punkte:
## visier = Höhe der Visierlinie, mund = Mündung [f, y], teil = Ursprung des beweglichen Teils [f, y],
## faust = Form des Pistolengriffs für die geschlossene Hand (rund, flach),
## laden = Art des Nachladens, huelse = Auswurf [x, y, f]


static func baue(id: String, b: Bau, m: Bau) -> Dictionary:
	match id:
		"wolf": return _wolf(b, m)
		"luchs": return _luchs(b, m)
		"wiesel": return _wiesel(b, m)
		"falke": return _falke(b, m)
		"gams": return _repetierer(b, m, true)
		"hirsch": return _repetierer(b, m, false)
		"keiler": return _keiler(b, m)
		"dachs": return _dachs(b, m)
		"baer": return _baer(b, m)
		"adler": return _adler(b, m)
		"uhu": return _uhu(b, m)
		"marder": return _marder(b)
		"igel": return _igel(b)
		"axt": return _axt(b)
	return _karpfen(b)


static func p(b: Bau, id: String, punkte: Array, w: float, fase := 0.003, x := 0.0) -> void:
	b.profil(id, punkte, w, Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), fase)


static func k(b: Bau, id: String, w: float, h: float, l: float, x: float, y: float, f: float) -> void:
	b.kasten(id, Vector3(x - w / 2, y - h / 2, -f - l / 2), Vector3(x + w / 2, y + h / 2, -f + l / 2), Transform3D.IDENTITY, minf(w, minf(h, l)) * 0.12)


static func r(b: Bau, id: String, radius: float, f0: float, f1: float, y: float, x := 0.0, radius1 := -1.0) -> void:
	b.stab(id, Vector3(x, y, -f0), Vector3(x, y, -f1), radius, radius if radius1 < 0.0 else radius1, 28, Transform3D.IDENTITY, true)


## Stab zwischen [x, y, f] und [x, y, f]
static func s(b: Bau, id: String, a: Array, z: Array, r0: float, r1 := -1.0, seiten := 12) -> void:
	b.stab(id, Vector3(a[0], a[1], -a[2]), Vector3(z[0], z[1], -z[2]), r0, r0 if r1 < 0.0 else r1, seiten, Transform3D.IDENTITY, true)


static func _griff(b: Bau, id: String) -> void:
	p(b, id, [[-0.026, 0.012], [0.016, 0.012], [0.01, -0.011], [-0.005, -0.036], [-0.014, -0.08], [-0.06, -0.076], [-0.051, -0.025], [-0.036, 0.001]], 0.029, 0.005)


## oben: bis hierhin reicht der Bügel, muss im Gehäuse stecken, sonst schwebt er
static func _abzug(b: Bau, f := 0.0, oben := 0.018) -> void:
	p(b, "schwarz", [[f + 0.01, oben], [f + 0.014, oben], [f + 0.014, -0.018], [f + 0.01, -0.018]], 0.0085, 0.0)
	p(b, "schwarz", [[f + 0.0142, -0.014], [f + 0.0618, -0.014], [f + 0.0618, -0.018], [f + 0.0142, -0.018]], 0.0083, 0.0)
	p(b, "schwarz", [[f + 0.062, oben], [f + 0.066, oben], [f + 0.066, -0.018], [f + 0.062, -0.018]], 0.0085, 0.0)
	p(b, "hell", [[f + 0.032, oben], [f + 0.039, oben], [f + 0.037, 0.0], [f + 0.041, -0.009], [f + 0.036, -0.009], [f + 0.031, 0.0]], 0.005, 0.0)


## Kimme mit offener Kerbe und schlankes Korn mit kleinem Messingpunkt, ohne Ring. fuss = Oberkante, auf der sie stehen
static func _visier(b: Bau, v: float, kimme: float, fuss0: float, korn: float, fuss1: float) -> void:
	for x: float in [-1.0, 1.0]:
		k(b, "schwarz", 0.0036, 0.0115, 0.0044, x * 0.0062, v - 0.00575, kimme)
	var u := v - 0.0085
	k(b, "schwarz", 0.0162, u - fuss0 + 0.004, 0.0046, 0, (u + fuss0 - 0.004) / 2.0, kimme)
	k(b, "schwarz", 0.0029, v - fuss1 + 0.004, 0.0045, 0, (v + fuss1 - 0.004) / 2.0, korn)
	k(b, "messing", 0.0031, 0.0034, 0.0012, 0, v - 0.0019, korn - 0.0026)


static func _muendung(b: Bau, f: float, y: float, radius := 0.0056, x := 0.0) -> void:
	r(b, "loch", radius, f - 0.002, f + 0.0006, y, x)


static func _wolf(b: Bau, m: Bau) -> Dictionary:
	p(b, "gun", [[-0.115, 0.034], [0.13, 0.034], [0.142, 0.044], [0.142, 0.072], [0.1, 0.079], [-0.07, 0.079], [-0.115, 0.068]], 0.038, 0.005)
	p(b, "gun", [[-0.075, 0.038], [0.128, 0.038], [0.126, 0.018], [0.066, 0.018], [0.058, 0.01], [-0.062, 0.008]], 0.031, 0.003)
	p(b, "schwarz", [[0.064, 0.03], [0.13, 0.03], [0.129, 0.012], [0.067, 0.012]], 0.034, 0.002)
	k(b, "schwarz", 0.0392, 0.013, 0.06, 0, 0.06, 0.02)
	p(b, "holz", [[0.14, 0.036], [0.3, 0.04], [0.315, 0.05], [0.315, 0.066], [0.3, 0.073], [0.14, 0.075]], 0.043, 0.007)
	r(b, "gun", 0.0072, 0.14, 0.45, 0.081)
	r(b, "gun", 0.0085, 0.3, 0.57, 0.056)
	r(b, "schwarz", 0.0125, 0.535, 0.575, 0.056)
	_muendung(b, 0.5755, 0.056)
	p(b, "gun", [[0.435, 0.05], [0.465, 0.05], [0.46, 0.09], [0.44, 0.09]], 0.014, 0.002)
	_griff(b, "holz")
	_abzug(b)
	p(b, "holz", [[-0.112, 0.068], [-0.2, 0.06], [-0.33, 0.058], [-0.345, 0.048], [-0.35, -0.045], [-0.33, -0.056], [-0.2, 0.002], [-0.14, 0.026], [-0.112, 0.034]], 0.036, 0.008)
	p(b, "hell", [[-0.338, 0.058], [-0.354, 0.05], [-0.359, -0.045], [-0.34, -0.058]], 0.035, 0.002)
	k(b, "gun", 0.018, 0.014, 0.05, 0, 0.084, 0.1)
	k(b, "hell", 0.008, 0.006, 0.016, 0.023, 0.064, 0.0)
	_visier(b, 0.104, 0.105, 0.088, 0.45, 0.088)
	p(m, "eisen", [[0.074, 0.04], [0.12, 0.04], [0.123, -0.03], [0.138, -0.09], [0.157, -0.142], [0.113, -0.158], [0.091, -0.1], [0.077, -0.035]], 0.023, 0.002)
	return {"visier": 0.104, "mund": [0.58, 0.056], "huelse": [0.024, 0.062, 0.02], "laden": "magazin", "faust": "flach"}


static func _luchs(b: Bau, m: Bau) -> Dictionary:
	p(b, "gun", [[-0.12, 0.032], [0.17, 0.032], [0.176, 0.04], [0.176, 0.072], [0.168, 0.08], [-0.112, 0.08], [-0.12, 0.072]], 0.037, 0.005)
	p(b, "gun", [[-0.075, 0.038], [0.128, 0.038], [0.12, 0.02], [0.066, 0.014], [0.058, 0.01], [-0.062, 0.008]], 0.031, 0.003)
	k(b, "schwarz", 0.0382, 0.012, 0.08, 0, 0.064, 0.0)
	k(b, "schwarz", 0.012, 0.038, 0.074, -0.0185, 0.054, 0.06)  # Magazinschacht links
	r(b, "gun", 0.0205, 0.17, 0.36, 0.056)
	for i in 6:  # Lochreihen im Handschutz
		var f := 0.192 + i * 0.029
		k(b, "loch", 0.0414, 0.007, 0.014, 0, 0.056, f)
		k(b, "loch", 0.007, 0.0414, 0.014, 0, 0.056, f + 0.0145)
	r(b, "schwarz", 0.0218, 0.352, 0.366, 0.056)
	r(b, "gun", 0.0085, 0.36, 0.57, 0.056)
	r(b, "schwarz", 0.0125, 0.55, 0.6, 0.056)
	_muendung(b, 0.6005, 0.056)
	r(b, "gun", 0.0065, 0.17, 0.45, 0.029)  # Gasrohr, vorn fest am Lauf
	k(b, "gun", 0.015, 0.046, 0.022, 0, 0.042, 0.446)
	k(b, "schwarz", 0.032, 0.014, 0.016, 0, 0.026, 0.42)  # Zweibein, angeklappt
	for x: float in [-1.0, 1.0]:
		s(b, "schwarz", [x * 0.012, 0.024, 0.42], [x * 0.0175, 0.022, 0.2], 0.0042)
		k(b, "schwarz", 0.011, 0.012, 0.018, x * 0.0175, 0.022, 0.196)
	k(b, "schwarz", 0.044, 0.008, 0.012, 0, 0.0325, 0.2)
	_griff(b, "holz")
	_abzug(b)
	p(b, "holz", [[-0.118, 0.077], [-0.33, 0.073], [-0.345, 0.062], [-0.35, -0.03], [-0.335, -0.042], [-0.21, 0.012], [-0.118, 0.034]], 0.035, 0.007)
	p(b, "schwarz", [[-0.342, 0.072], [-0.357, 0.062], [-0.361, -0.032], [-0.343, -0.044]], 0.034, 0.002)
	_visier(b, 0.106, 0.1, 0.08, 0.45, 0.064)
	m.kasten("eisen", Vector3(-0.142, 0.0415, -0.09), Vector3(-0.02, 0.0665, -0.031), Transform3D.IDENTITY, 0.002)
	m.kasten("schwarz", Vector3(-0.147, 0.0395, -0.092), Vector3(-0.1405, 0.0685, -0.029), Transform3D.IDENTITY, 0.001)
	return {"visier": 0.106, "mund": [0.605, 0.056], "huelse": [0.024, 0.064, 0.0], "laden": "seite", "faust": "flach"}


static func _wiesel(b: Bau, m: Bau) -> Dictionary:
	r(b, "gun", 0.0195, -0.14, 0.17, 0.056)
	r(b, "schwarz", 0.0212, -0.152, -0.132, 0.056)
	r(b, "schwarz", 0.0212, 0.158, 0.18, 0.056)
	k(b, "loch", 0.03, 0.012, 0.05, 0.006, 0.064, 0.09)
	p(b, "schwarz", [[-0.08, 0.044], [0.16, 0.044], [0.16, 0.026], [0.066, 0.014], [-0.06, 0.01]], 0.03, 0.004)
	p(b, "gun", [[0.093, 0.044], [0.139, 0.044], [0.139, -0.024], [0.093, -0.024]], 0.031, 0.003)
	r(b, "gun", 0.0088, 0.17, 0.4, 0.056)
	r(b, "schwarz", 0.0128, 0.384, 0.41, 0.056)
	_muendung(b, 0.4105, 0.056)
	k(b, "schwarz", 0.009, 0.011, 0.19, 0, 0.0415, 0.27)
	k(b, "schwarz", 0.011, 0.02, 0.016, 0, 0.043, 0.366)
	k(b, "hell", 0.02, 0.007, 0.009, -0.026, 0.06, 0.05)
	_griff(b, "schwarz")
	_abzug(b)
	k(b, "schwarz", 0.038, 0.022, 0.024, 0, 0.026, -0.082)  # Schulterstütze aus Draht
	for x: float in [-1.0, 1.0]:
		s(b, "gun", [x * 0.0165, 0.026, -0.09], [x * 0.0165, -0.004, -0.33], 0.0042)
	p(b, "gun", [[-0.324, 0.04], [-0.333, 0.042], [-0.346, -0.06], [-0.337, -0.062]], 0.039, 0.002)
	_visier(b, 0.1, 0.13, 0.075, 0.395, 0.066)
	p(m, "eisen", [[0.101, 0.0], [0.131, 0.0], [0.133, -0.2], [0.103, -0.2]], 0.0225, 0.002)
	p(m, "schwarz", [[0.0995, -0.194], [0.1345, -0.194], [0.1345, -0.203], [0.0995, -0.203]], 0.0265, 0.001)
	return {"visier": 0.1, "mund": [0.415, 0.056], "huelse": [0.022, 0.066, 0.09], "laden": "magazin", "faust": "flach"}


static func _schaft(b: Bau, id: String, vorn: float) -> void:
	p(b, id, [[-0.355, 0.045], [-0.34, 0.052], [-0.17, 0.05], [-0.1, 0.034], [-0.07, 0.05], [vorn - 0.012, 0.05], [vorn, 0.044], [vorn, 0.03], [vorn - 0.01, 0.022],
		[0.16, 0.014], [0.02, 0.008], [-0.03, -0.006], [-0.062, -0.036], [-0.09, -0.036], [-0.12, -0.012], [-0.335, -0.072], [-0.355, -0.062]], 0.038, 0.008)
	p(b, "schwarz", [[-0.352, 0.045], [-0.363, 0.044], [-0.363, -0.062], [-0.352, -0.062]], 0.037, 0.002)


static func _falke(b: Bau, m: Bau) -> Dictionary:
	_schaft(b, "holz", 0.36)
	p(b, "gun", [[-0.085, 0.042], [0.135, 0.042], [0.135, 0.074], [0.11, 0.081], [-0.06, 0.081], [-0.085, 0.07]], 0.0345, 0.004)
	k(b, "schwarz", 0.0355, 0.009, 0.06, 0, 0.068, 0.02)
	k(b, "hell", 0.02, 0.007, 0.01, 0.025, 0.066, -0.02)
	p(b, "holz", [[0.135, 0.046], [0.34, 0.046], [0.34, 0.068], [0.33, 0.074], [0.135, 0.077]], 0.034, 0.006)
	for f: float in [0.2, 0.33]:  # dunkle Vierkant-Bänder
		k(b, "schwarz", 0.043, 0.058, 0.013, 0, 0.0475, f)
	r(b, "gun", 0.0082, 0.33, 0.61, 0.06)
	r(b, "gun", 0.0115, 0.44, 0.475, 0.06)
	_muendung(b, 0.6105, 0.06)
	_abzug(b, 0.0)
	k(b, "schwarz", 0.012, 0.012, 0.03, 0, 0.082, 0.12)
	_visier(b, 0.106, 0.12, 0.087, 0.575, 0.067)
	p(m, "eisen", [[0.082, 0.02], [0.135, 0.02], [0.138, -0.05], [0.085, -0.044]], 0.024, 0.003)
	return {"visier": 0.106, "mund": [0.615, 0.06], "huelse": [0.022, 0.07, 0.02], "laden": "magazin"}


## Gams (dunkles Holz, Zielfernrohr) und Hirsch (helle Birke, Kimme und Korn)
static func _repetierer(b: Bau, m: Bau, rohr: bool) -> Dictionary:
	var holz := "dunkel" if rohr else "birke"
	_schaft(b, holz, 0.42)
	p(b, "gun", [[-0.075, 0.042], [0.14, 0.042], [0.14, 0.07], [0.12, 0.077], [0.075, 0.077], [0.07, 0.066], [-0.03, 0.066], [-0.036, 0.077], [-0.06, 0.077], [-0.075, 0.064]], 0.0325, 0.003)
	p(b, holz, [[0.14, 0.046], [0.36, 0.046], [0.36, 0.066], [0.35, 0.071], [0.14, 0.075]], 0.032, 0.006)
	for f: float in [0.24, 0.39]:
		k(b, "schwarz", 0.0415, 0.05 if f > 0.36 else 0.057, 0.011, 0, 0.0455, f)
	r(b, "gun", 0.0085, 0.35, 0.66, 0.059)
	_muendung(b, 0.6605, 0.059)
	_abzug(b, 0.0)
	r(m, "hell", 0.0082, -0.085, 0.072, 0.0)  # Kammer mit Hebel
	s(m, "hell", [0.006, 0.0, -0.045], [0.044, -0.022, -0.052], 0.0042)
	m.brocken("hell", Vector3(0.049, -0.026, 0.053), Vector3.ONE * 0.0095, Transform3D.IDENTITY, 1)
	var aus := {"visier": 0.1, "mund": [0.665, 0.059], "huelse": [0.02, 0.07, 0.02], "laden": "kammer", "teil": [0.0, 0.068]}
	if rohr:
		var v := 0.112
		aus["visier"] = v
		r(b, "schwarz", 0.0125, -0.1, 0.15, v)
		r(b, "schwarz", 0.0125, 0.13, 0.165, v, 0.0, 0.0195)
		r(b, "schwarz", 0.0195, 0.165, 0.205, v)
		r(b, "schwarz", 0.0175, -0.135, -0.1, v)
		r(b, "glas", 0.0165, 0.2035, 0.2056, v)
		r(b, "glas", 0.0145, -0.1356, -0.133, v)
		r(b, "schwarz", 0.0085, 0.02, 0.045, v + 0.014)
		for f: float in [-0.052, 0.105]:
			k(b, "schwarz", 0.014, 0.036, 0.014, 0, 0.091, f)
			r(b, "schwarz", 0.0155, f - 0.008, f + 0.008, v)
	else:
		k(b, "schwarz", 0.016, 0.014, 0.036, 0, 0.078, 0.165)
		_visier(b, 0.1, 0.165, 0.084, 0.63, 0.066)
	return aus


static func _keiler(b: Bau, m: Bau) -> Dictionary:
	r(b, "oliv", 0.0265, -0.36, 0.42, 0.045)
	r(b, "schwarz", 0.0295, -0.365, -0.345, 0.045)
	r(b, "schwarz", 0.0295, 0.405, 0.425, 0.045)
	r(b, "loch", 0.0235, -0.3655, -0.364, 0.045)
	r(b, "schwarz", 0.0285, -0.03, -0.01, 0.045)
	r(b, "schwarz", 0.0285, 0.075, 0.095, 0.045)
	p(b, "schwarz", [[-0.03, 0.022], [0.09, 0.022], [0.09, 0.008], [-0.03, 0.006]], 0.026, 0.002)
	_griff(b, "holz")
	_abzug(b)
	k(b, "schwarz", 0.03, 0.008, 0.026, 0, 0.0735, 0.12)  # Klappvisier
	for x: float in [-1.0, 1.0]:
		k(b, "schwarz", 0.0036, 0.052, 0.004, x * 0.0125, 0.1, 0.12)
	for y: float in [0.092, 0.127]:
		k(b, "schwarz", 0.0286, 0.0034, 0.0038, 0, y, 0.12)
	k(b, "schwarz", 0.0028, 0.018, 0.0034, 0, 0.1015, 0.12)
	r(m, "sand", 0.024, 0.4, 0.44, 0.045)
	r(m, "sand", 0.026, 0.44, 0.5, 0.045, 0.0, 0.056)
	r(m, "sand", 0.056, 0.5, 0.55, 0.045)
	r(m, "sand", 0.056, 0.55, 0.66, 0.045, 0.0, 0.014)
	r(m, "schwarz", 0.014, 0.66, 0.672, 0.045)
	r(m, "ziegel", 0.0568, 0.515, 0.53, 0.045)
	return {"visier": 0.111, "mund": [0.46, 0.045], "laden": "rakete", "wucht": 1.6, "faust": "flach"}


static func _dachs(b: Bau, m: Bau) -> Dictionary:
	p(b, "gun", [[-0.1, 0.03], [-0.02, 0.016], [0.125, 0.02], [0.13, 0.03], [0.13, 0.075], [0.03, 0.081], [-0.055, 0.078], [-0.1, 0.05]], 0.036, 0.005)
	p(b, "schwarz", [[-0.07, 0.066], [-0.085, 0.07], [-0.112, 0.082], [-0.106, 0.087], [-0.082, 0.084], [-0.062, 0.078]], 0.0085, 0.001)  # außenliegender Hahn
	k(b, "loch", 0.022, 0.018, 0.062, 0.0082, 0.062, 0.045)
	r(b, "gun", 0.0112, 0.12, 0.64, 0.063)
	_muendung(b, 0.6405, 0.063, 0.0088)
	r(b, "gun", 0.0102, 0.12, 0.52, 0.037)
	r(b, "schwarz", 0.0116, 0.51, 0.526, 0.037)
	k(b, "schwarz", 0.016, 0.044, 0.012, 0, 0.05, 0.49)
	_abzug(b, -0.02)
	p(b, "holz", [[-0.096, 0.052], [-0.15, 0.036], [-0.33, 0.034], [-0.348, 0.024], [-0.355, -0.074], [-0.338, -0.084], [-0.17, -0.02], [-0.125, -0.03], [-0.1, -0.018], [-0.07, 0.02], [-0.09, 0.031]], 0.035, 0.007)
	p(b, "schwarz", [[-0.342, 0.034], [-0.36, 0.024], [-0.367, -0.074], [-0.35, -0.086]], 0.034, 0.002)
	_visier(b, 0.095, 0.05, 0.079, 0.625, 0.073)
	r(m, "holz", 0.0205, 0.2, 0.375, 0.037)
	for i in 8:
		r(m, "dunkel", 0.0212, 0.22 + i * 0.018, 0.226 + i * 0.018, 0.037)
	return {"visier": 0.095, "mund": [0.645, 0.063], "huelse": [0.024, 0.062, 0.045], "laden": "pumpe", "wucht": 1.5}


static func _baer(b: Bau, m: Bau) -> Dictionary:
	p(b, "hell", [[-0.08, 0.022], [0.05, 0.016], [0.062, 0.03], [0.05, 0.036], [0.05, 0.07], [-0.03, 0.076], [-0.08, 0.056]], 0.042, 0.004)
	k(b, "schwarz", 0.009, 0.008, 0.034, 0, 0.0765, -0.035)
	_abzug(b, -0.02, 0.024)
	k(b, "hell", 0.004, 0.024, 0.005, 0.0, 0.0, 0.03)
	p(b, "holz", [[-0.076, 0.056], [-0.14, 0.036], [-0.33, 0.036], [-0.348, 0.026], [-0.355, -0.072], [-0.338, -0.082], [-0.17, -0.016], [-0.12, -0.026], [-0.095, -0.012], [-0.07, 0.022]], 0.036, 0.008)
	p(b, "schwarz", [[-0.342, 0.036], [-0.36, 0.026], [-0.367, -0.072], [-0.35, -0.084]], 0.035, 0.002)
	# Läufe drehen sich um den Bolzen bei f 0,055, y 0,024
	for x: float in [-1.0, 1.0]:
		r(m, "gun", 0.0125, 0.0, 0.52, 0.035, x * 0.0128)
		_muendung(m, 0.5205, 0.035, 0.0098, x * 0.0128)
		r(m, "loch", 0.0095, -0.0006, 0.002, 0.035, x * 0.0128)
		r(m, "messing", 0.009, -0.0045, 0.001, 0.035, x * 0.0128)
	k(m, "gun", 0.007, 0.006, 0.52, 0, 0.0465, 0.26)
	p(m, "holz", [[0.01, 0.024], [0.22, 0.026], [0.235, 0.018], [0.22, 0.004], [0.03, -0.01], [0.012, 0.0]], 0.042, 0.007)
	k(m, "messing", 0.0036, 0.0042, 0.004, 0, 0.0512, 0.51)
	return {"visier": 0.0772, "mund": [0.58, 0.059], "laden": "knick", "teil": [0.055, 0.024], "wucht": 1.8}


static func _adler(b: Bau, m: Bau) -> Dictionary:
	p(b, "gun", [[-0.05, 0.028], [0.105, 0.028], [0.11, 0.036], [0.11, 0.068], [0.1, 0.073], [-0.03, 0.073], [-0.058, 0.06], [-0.062, 0.04]], 0.0235, 0.003)
	k(b, "schwarz", 0.0242, 0.01, 0.07, 0, 0.052, 0.01)
	r(b, "gun", 0.012, 0.105, 0.14, 0.058, 0.0, 0.0085)
	r(b, "gun", 0.0076, 0.13, 0.285, 0.058)
	_muendung(b, 0.2855, 0.058, 0.0048)
	p(b, "gun", [[0.066, 0.03], [0.104, 0.03], [0.104, -0.004], [0.066, -0.004]], 0.0225, 0.002)
	_abzug(b, -0.002, 0.034)
	p(b, "schwarz", [[-0.05, 0.05], [-0.07, 0.062], [-0.078, 0.078], [-0.07, 0.084], [-0.058, 0.074], [-0.045, 0.066]], 0.008, 0.001)
	s(b, "holz", [0, 0.034, -0.03], [0, -0.076, -0.056], 0.0135, 0.0178, 14)  # Besenstielgriff
	for i in 5:
		var y := 0.006 - i * 0.015
		var f := -0.0366 - i * 0.00355
		s(b, "dunkel", [0, y, f], [0, y - 0.003, f - 0.0007], 0.0154 + i * 0.0006, 0.0155 + i * 0.0006, 14)
	s(b, "hell", [0, -0.074, -0.0555], [0, -0.084, -0.058], 0.0188, 0.0165, 14)
	_visier(b, 0.09, 0.05, 0.073, 0.276, 0.0645)
	p(m, "eisen", [[0.068, 0.02], [0.102, 0.02], [0.102, -0.034], [0.068, -0.034]], 0.0205, 0.002)
	p(m, "schwarz", [[0.0665, -0.031], [0.1035, -0.031], [0.1035, -0.038], [0.0665, -0.038]], 0.0225, 0.001)
	return {"visier": 0.09, "mund": [0.29, 0.058], "huelse": [0.0, 0.08, 0.02], "laden": "magazin", "wucht": 1.4, "kurz": true, "faust": "rund"}


static func _uhu(b: Bau, m: Bau) -> Dictionary:
	p(b, "dunkel", [[-0.33, 0.03], [-0.31, 0.05], [-0.06, 0.056], [0.32, 0.056], [0.335, 0.048], [0.335, 0.024], [0.16, 0.022], [0.0, 0.016], [-0.12, 0.008], [-0.31, -0.012], [-0.33, 0.0]], 0.036, 0.006)
	k(b, "hell", 0.022, 0.014, 0.02, 0, 0.0575, 0.03)
	s(b, "schwarz", [0, 0.014, 0.02], [0, -0.03, -0.02], 0.0042)  # langer Abzugshebel
	s(b, "schwarz", [0, -0.03, -0.02], [0, -0.036, -0.13], 0.0042, 0.0035)
	for x: float in [-1.0, 1.0]:  # geschwungener Bogen
		var bogen := [[0.0, 0.04, 0.315], [x * 0.09, 0.041, 0.31], [x * 0.17, 0.042, 0.288], [x * 0.235, 0.043, 0.25], [x * 0.27, 0.044, 0.215], [x * 0.285, 0.045, 0.222]]
		var dick := [0.014, 0.0125, 0.0105, 0.0085, 0.0065, 0.0055]
		for i in 5:
			s(b, "holz", bogen[i], bogen[i + 1], dick[i], dick[i + 1], 8)
		s(m, "seil", [x * 0.272, 0.046, 0.215], [0, 0.0665, 0.036], 0.0024, 0.0024, 6)  # gespannte Sehne
	for i in 4:  # Hanfseil hält den Bogen
		k(b, "seil", 0.04, 0.042, 0.0062, 0, 0.04, 0.298 + i * 0.0085)
	r(m, "birke", 0.0042, 0.042, 0.35, 0.0665)
	r(m, "hell", 0.0068, 0.35, 0.385, 0.0665, 0.0, 0.0008)
	for w: float in [0.0, 1.0, 2.0]:
		m.kasten("ziegel", Vector3(-0.0006, 0.004, -0.028), Vector3(0.0006, 0.0145, 0.028), Transform3D(Basis(Vector3.FORWARD, w * TAU / 3.0), Vector3(0, 0.0665, -0.08)), 0.0)
	return {"visier": 0.094, "mund": [0.39, 0.0665], "laden": "bolzen", "wucht": 0.8, "sehne": true}


static func _marder(b: Bau) -> Dictionary:
	p(b, "hell", [[0.058, 0.0115], [0.215, 0.0095], [0.268, 0.0], [0.215, -0.0095], [0.058, -0.0115]], 0.0052, 0.0022)
	k(b, "gun", 0.0056, 0.0036, 0.13, 0, 0, 0.13)
	k(b, "schwarz", 0.0125, 0.048, 0.008, 0, 0, 0.055)
	r(b, "holz", 0.0132, -0.052, 0.051, 0.0)
	for i in 5:
		r(b, "dunkel", 0.0138, -0.04 + i * 0.019, -0.036 + i * 0.019, 0.0)
	r(b, "schwarz", 0.0152, -0.064, -0.052, 0.0)
	# Bügel über den Fingern
	p(b, "schwarz", [[0.053, -0.022], [0.04, -0.036], [-0.042, -0.036], [-0.058, -0.014], [-0.052, -0.012], [-0.038, -0.029], [0.037, -0.029], [0.049, -0.018]], 0.0095, 0.001)
	return {"visier": 0.0, "mund": [0.27, 0.0], "laden": "", "nahkampf": true, "kurz": true}


## Doppelaxt des Minotaurus in der Belagerung, zum Wählen gibt es sie nicht
static func _axt(b: Bau) -> Dictionary:
	r(b, "holz", 0.0145, -0.16, 0.66, 0.0)
	r(b, "schwarz", 0.019, -0.19, -0.16, 0.0)
	r(b, "schwarz", 0.021, 0.44, 0.63, 0.0)
	for i in 4:
		r(b, "dunkel", 0.0158, -0.06 + i * 0.034, -0.045 + i * 0.034, 0.0)
	for h: float in [1.0, -1.0]:
		p(b, "eisen", [[0.5, h * 0.015], [0.47, h * 0.09], [0.39, h * 0.17], [0.46, h * 0.2], [0.535, h * 0.21], [0.61, h * 0.2], [0.68, h * 0.17], [0.6, h * 0.09], [0.57, h * 0.015]], 0.02, 0.006)
		p(b, "hell", [[0.385, h * 0.168], [0.455, h * 0.198], [0.535, h * 0.208], [0.615, h * 0.198], [0.685, h * 0.168], [0.63, h * 0.222], [0.535, h * 0.242], [0.44, h * 0.222]], 0.009, 0.003)
	return {"visier": 0.0, "mund": [0.6, 0.0], "laden": "", "nahkampf": true, "kurz": true}


static func _karpfen(b: Bau) -> Dictionary:
	r(b, "schwarz", 0.0115, -0.075, 0.05, 0.0)
	b.brocken("schwarz", Vector3(0, 0, 0.078), Vector3(0.0125, 0.0125, 0.0125), Transform3D.IDENTITY, 1)
	r(b, "eisen", 0.0085, 0.05, 0.165, 0.0, 0.0, 0.0075)
	k(b, "eisen", 0.03, 0.012, 0.03, 0, 0.0, 0.168)
	b.dreh("eisen", [Vector2(0, -0.018), Vector2(0.098, -0.018), Vector2(0.122, 0.018), Vector2(0.117, 0.019), Vector2(0.094, -0.012), Vector2(0, -0.012)], 48,
		Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.285)), true)
	b.dreh("schwarz", [Vector2(0.0, -0.0115), Vector2(0.09, -0.0115), Vector2(0.09, -0.0112), Vector2(0, -0.0112)], 48, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.285)), false)
	return {"visier": 0.0, "mund": [0.4, 0.0], "laden": "", "nahkampf": true, "kurz": true}


## Nur Griff und Latten auf der Innenseite. Das Schild selbst kommt aus der Statue und trägt die Spielerfarbe.
static func _igel(b: Bau) -> Dictionary:
	r(b, "holz", 0.017, -0.004, 0.004, 0.0)
	b.stab("holz", Vector3(-0.1, 0, 0), Vector3(0.1, 0, 0), 0.0155, 0.0155, 14, Transform3D.IDENTITY, true)
	for x: float in [-1.0, 1.0]:
		k(b, "schwarz", 0.022, 0.05, 0.085, x * 0.1, 0, 0.04)
		k(b, "dunkel", 0.045, 1.3, 0.014, x * 0.13, 0, 0.0625)
		var seite := Transform3D(Basis(Vector3.UP, -x * 0.443), Vector3(x * 0.285, 0, -0.056))  # Futter auf den schrägen Seiten
		b.kasten("holz", Vector3(-0.088, -0.645, 0.02), Vector3(0.088, 0.645, 0.034), seite, 0.004)
	k(b, "holz", 0.36, 1.29, 0.014, 0, 0, 0.0715)
	for y: float in [-0.42, 0.42]:
		k(b, "dunkel", 0.36, 0.05, 0.012, 0, y, 0.0605)
	return {"visier": 0.0, "mund": [0.15, 0.0], "laden": "", "nahkampf": true, "kurz": true, "schild": true}


## Stielgranate. Mit weißem Band ist es Rauch. Vorn = Kopf.
static func stielgranate(b: Bau, band: bool) -> void:
	r(b, "birke", 0.0115, -0.15, 0.02, 0.0)
	r(b, "gun", 0.0148, -0.156, -0.142, 0.0)
	r(b, "hell" if band else "oliv", 0.0275, 0.018, 0.094, 0.0)
	r(b, "hell" if band else "oliv", 0.0275, 0.094, 0.1, 0.0, 0.0, 0.022)
	for f: float in [0.034, 0.076]:
		var d := 0.008 if band else 0.002
		r(b, "weiss" if band else "schwarz", 0.0283, f - d, f + d, 0.0)
