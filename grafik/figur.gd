class_name Figur
extends Node3D
## Marmorstatue (Hoplit). Körper immer weiß, nur der Akzent trägt die Spielerfarbe.

const A := Color("f4f1ea")
const B := Color("dcd7cd")
const M := Color("d2cab8")
const D := Color("2b2a28")

var akzent: Color
var _huefte := Node3D.new()
var _brust := Node3D.new()
var _kopf := Node3D.new()
var _halt := Node3D.new()
var _bein: Array[Node3D] = []
var _knie: Array[Node3D] = []
var waffe: WaffeModell
var _waffen := {}
var _links := []  # linker Arm: an der Waffe, frei
var _hieb := 9.0
var _phase := 0.0
var _dreh := 0.0
var _neige := 0.0
var _rutsch := 0.0
var _stoss := 0.0


func _init(farbe: Color, mit_waffe := true, umriss := true) -> void:
	akzent = farbe
	var stein := Bau.matt(Color.WHITE, 0.62)
	var glanz := Bau.matt(farbe, 0.55)
	glanz.emission_enabled = true
	glanz.emission = farbe
	glanz.emission_energy_multiplier = 0.22
	if umriss:
		for m: StandardMaterial3D in [stein, glanz]:
			m.stencil_mode = BaseMaterial3D.STENCIL_MODE_OUTLINE
			m.stencil_reference = 3
			m.stencil_color = Color("241d18")
			m.stencil_outline_thickness = 0.009
	add_child(_huefte)
	_huefte.add_child(_brust)
	_brust.add_child(_kopf)
	_brust.add_child(_halt)
	_huefte.position.y = 0.94
	_brust.position.y = 0.08
	_kopf.position.y = 0.7
	var neu := func() -> Bau:
		var b := Bau.new()
		b.stoff("s", stein)
		b.stoff("x", glanz)
		return b

	# Rumpf mit Muskelpanzer, Rundschild auf dem Rücken
	var b: Bau = neu.call()
	_saeule(b, "s", A, 0.2, 0.135, 0.4, 8, Vector3(0, 0.31, 0), 1, 0.68)
	_saeule(b, "s", A, 0.135, 0.16, 0.16, 8, Vector3(0, 0.05, 0), 1, 0.72)
	for s: float in [-1.0, 1.0]:
		b.brocken("s", Vector3(s * 0.085, 0.4, -0.1), Vector3(0.105, 0.072, 0.05), Transform3D.IDENTITY, 0, A)
		for i in 3:
			_klotz(b, "s", A, Vector3(0.05, 0.05, 0.02), Vector3(s * 0.031, 0.27 - i * 0.06, -0.104 + i * 0.004))
		b.brocken("s", Vector3(s * 0.22, 0.455, 0), Vector3(0.088, 0.084, 0.088), Transform3D.IDENTITY, 0, B)
	b.stab("s", Vector3(0, 0.48, 0), Vector3(0, 0.62, 0), 0.066, 0.055, 6, Transform3D.IDENTITY, false, A)
	_saeule(b, "s", B, 0.206, 0.19, 0.1, 8, Vector3(0, 0.45, 0), 1, 0.72)
	_klotz(b, "x", Color.WHITE, Vector3(0.1, 0.1, 0.02), Vector3(0, 0.455, -0.148))
	for q: Array in [[0.235, 0.035, 0.165, "s", B], [0.15, 0.02, 0.19, "x", Color.WHITE], [0.06, 0.03, 0.205, "s", M]]:
		b.stab(q[3], Vector3(0, 0.3, q[2] - q[1] * 0.5), Vector3(0, 0.3, q[2] + q[1] * 0.5), q[0], q[0] * 0.92, 12, Transform3D.IDENTITY, false, q[4])
	b.fertig(_brust)

	# Helm mit Busch
	b = neu.call()
	_saeule(b, "s", B, 0.122, 0.116, 0.13, 8, Vector3(0, 0.02, 0.005), 0.96, 1.06)
	_saeule(b, "s", B, 0.116, 0.13, 0.07, 8, Vector3(0, -0.075, 0.008), 0.94, 1.06)
	b.brocken("s", Vector3(0, 0.075, 0.005), Vector3(0.12, 0.106, 0.1325), Transform3D.IDENTITY, 1, B)
	_klotz(b, "s", D, Vector3(0.15, 0.026, 0.03), Vector3(0, 0.022, -0.112))
	_klotz(b, "s", D, Vector3(0.026, 0.12, 0.03), Vector3(0, -0.05, -0.116))
	_klotz(b, "s", B, Vector3(0.016, 0.07, 0.03), Vector3(0, 0, -0.13))
	for i in 9:
		var w0 := lerpf(-0.85, 2.75, i / 9.0) - 0.4
		var w1 := lerpf(-0.85, 2.75, (i + 1) / 9.0) - 0.4
		var p := []
		for q: Array in [[w0, 0.12], [w0, 0.215 * (0.95 if i % 2 else 1.0)], [w1, 0.215 * (1.0 if i % 2 else 0.95)], [w1, 0.12]]:
			p.append([-cos(q[0]) * q[1] * -1.0, sin(q[0]) * q[1] + 0.06])
		b.profil("x", p.map(func(e: Array) -> Array: return [-e[0], e[1]]), 0.034, Transform3D.IDENTITY, 0.0)
	b.fertig(_kopf)

	# Hüfte mit Lederstreifen
	b = neu.call()
	_saeule(b, "s", A, 0.155, 0.15, 0.16, 8, Vector3.ZERO, 1, 0.74)
	_saeule(b, "x", Color.WHITE, 0.165, 0.168, 0.045, 8, Vector3(0, 0.085, 0), 1, 0.77)
	for i in 12:
		var w := TAU * i / 12.0
		var t := Transform3D(Basis(Vector3.UP, w) * Basis(Vector3.RIGHT, -0.14), Vector3(sin(w) * 0.165, -0.03, cos(w) * 0.128))
		b.kasten("s" if i % 2 else "x", Vector3(-0.039, -0.1, -0.009), Vector3(0.039, 0.1, 0.009), t, 0.0, B if i % 2 else Color.WHITE)
	b.fertig(_huefte)

	for s: float in [-1.0, 1.0]:
		var u := Node3D.new()
		var l := Node3D.new()
		u.position = Vector3(s * 0.095, -0.02, 0)
		l.position.y = -0.44
		_huefte.add_child(u)
		u.add_child(l)
		_bein.append(u)
		_knie.append(l)
		b = neu.call()
		b.stab("s", Vector3(0, 0.02, 0), Vector3(0, -0.42, 0), 0.092, 0.062, 7, Transform3D.IDENTITY, false, A)
		b.fertig(u)
		b = neu.call()
		b.brocken("s", Vector3(0, 0, -0.008), Vector3.ONE * 0.062, Transform3D.IDENTITY, 0, A)
		b.stab("s", Vector3.ZERO, Vector3(0, -0.38, 0), 0.06, 0.04, 7, Transform3D.IDENTITY, false, A)
		b.stab("s", Vector3(0, -0.06, -0.008), Vector3(0, -0.33, -0.008), 0.066, 0.05, 7, Transform3D.IDENTITY, false, B)
		_klotz(b, "s", B, Vector3(0.06, 0.07, 0.03), Vector3(0, 0, -0.058))
		_klotz(b, "s", A, Vector3(0.09, 0.05, 0.22), Vector3(0, -0.43, -0.045))
		_klotz(b, "s", B, Vector3(0.1, 0.022, 0.25), Vector3(0, -0.463, -0.045))
		_klotz(b, "x", Color.WHITE, Vector3(0.098, 0.03, 0.05), Vector3(0, -0.415, -0.04))
		b.fertig(l)

	# Arme
	var griff := Vector3(0.1, 0.3, -0.3)
	var hand_r := griff + Vector3(0, -0.05, 0.03)
	var hand_l := griff + Vector3(-0.005, -0.022, -0.23)
	if not mit_waffe:
		hand_r = Vector3(0.27, -0.02, -0.08)
		hand_l = Vector3(-0.27, -0.02, -0.08)
	_arm(neu, Vector3(0.21, 0.45, 0), Vector3(0.27, 0.2, -0.06), hand_r)
	_links.append(_arm(neu, Vector3(-0.21, 0.45, 0), Vector3(-0.2 if mit_waffe else -0.27, 0.2, -0.2 if mit_waffe else -0.06), hand_l))
	if mit_waffe:
		_links.append(_arm(neu, Vector3(-0.21, 0.45, 0), Vector3(-0.29, 0.2, -0.05), Vector3(-0.2, 0.1, -0.26)))
		for id: String in Werte.WAFFEN:
			var w := WaffeModell.new(id, false)
			w.position = griff
			if w.daten.has("nahkampf"):  # aufrecht in der Faust
				w.position += Vector3(0, -0.045, 0.02)
				w.rotation = Vector3(0.75, 0, 0)
			w.visible = false
			_halt.add_child(w)
			_waffen[id] = w
		nimm("wolf")


func _arm(neu: Callable, schulter: Vector3, e: Vector3, h: Vector3) -> Node3D:
	var b: Bau = neu.call()
	b.stab("s", schulter, e, 0.062, 0.05, 6, Transform3D.IDENTITY, false, A)
	b.brocken("s", e, Vector3.ONE * 0.054, Transform3D.IDENTITY, 0, A)
	b.stab("s", e, h, 0.05, 0.036, 6, Transform3D.IDENTITY, false, A)
	b.stab("s", e.lerp(h, 0.4), e.lerp(h, 0.86), 0.053, 0.046, 6, Transform3D.IDENTITY, false, B)
	_klotz(b, "s", A, Vector3(0.062, 0.075, 0.085), h)
	var n := Node3D.new()
	b.fertig(n)
	_halt.add_child(n)
	return n


func nimm(id: String) -> void:
	if waffe and waffe.id == id:
		return
	if waffe:
		waffe.visible = false
	waffe = _waffen[id]
	waffe.visible = true
	var kurz: bool = waffe.daten.has("kurz")
	_links[0].visible = not kurz
	_links[1].visible = kurz


static func _saeule(b: Bau, id: String, ton: Color, oben: float, unten: float, h: float, n: int, m: Vector3, sx: float, sz: float) -> void:
	b.dreh(id, [Vector2(0, -h / 2), Vector2(unten, -h / 2), Vector2(oben, h / 2), Vector2(0, h / 2)], n,
		Transform3D(Basis.from_scale(Vector3(sx, 1, sz)), m), false, 0.0, ton)


static func _klotz(b: Bau, id: String, ton: Color, g: Vector3, m: Vector3) -> void:
	b.kasten(id, m - g / 2, m + g / 2, Transform3D.IDENTITY, 0.006, ton)


func stoss() -> void:
	_stoss = 1.0


func hieb() -> void:
	_hieb = 0.0


## Wo die rechte Hand ist, für das Seil des Hakens
func hand() -> Vector3:
	return _halt.to_global(Vector3(-0.1, 0.25, -0.35))


func muendung() -> Vector3:
	return waffe.to_global(waffe.muendung)


func zeige(s: Spieler, dt: float) -> void:
	if waffe:
		nimm(s.waffe["id"])
		waffe.bewege(s, -1.0)
	position = s.ort - Vector3(0, s.hub * 0.7, 0)
	rotation.y = s.yaw
	var si := sin(s.yaw)
	var co := cos(s.yaw)
	var vor := -s.tempo.x * si - s.tempo.z * co
	var quer := s.tempo.x * co - s.tempo.z * si
	var sp := Vector2(vor, quer).length()
	var lauf := clampf(sp / 6.0, 0.0, 1.25)
	if sp > 0.2:
		_phase += dt * (4.2 + sp * 1.55)
	var ziel := clampf(atan2(-quer, absf(vor) + 0.001) * (-1.0 if vor < -0.1 else 1.0), -1.0, 1.0) if sp > 0.4 else 0.0
	_dreh += (ziel - _dreh) * minf(1.0, dt * 10.0)
	var ri := -1.0 if vor < -0.2 else 1.0
	var am := lauf if s.boden else 0.25
	_rutsch += ((1.0 if s.rutscht > 0.0 else 0.0) - _rutsch) * minf(1.0, dt * 14.0)
	var cr := s.duck * (1.0 - _rutsch)
	_huefte.position.y = 0.94 - cr * 0.4 - _rutsch * 0.56 + absf(sin(_phase)) * 0.035 * lauf
	_huefte.rotation = Vector3(_rutsch * 0.5, _dreh * 0.75, 0)
	for i in 2:
		var p := _phase + i * PI
		var w := sin(p) * am * 0.85 * ri
		_bein[i].rotation.x = lerpf(w + cr * (1.45 if i else 0.5) + (0.0 if s.boden else (0.7 if i else 0.1)), 1.35 if i else 1.0, _rutsch)
		_knie[i].rotation.x = lerpf(-(maxf(0.0, cos(p) * ri) * am * 1.15 + 0.08) - cr * (1.6 if i else 1.5) - (0.0 if s.boden else 0.8), -0.25 if i else -0.1, _rutsch)
	_neige += ((0.3 if s.sprintet else 0.06) - _neige) * minf(1.0, dt * 9.0)
	_brust.rotation = Vector3(-_neige - _rutsch * 0.25 - cr * 0.12 + s.pitch * 0.35, -_dreh * 0.75, 0)
	_kopf.rotation.x = _neige * 0.8 + s.pitch * 0.4
	_stoss *= exp(-16.0 * dt)
	_hieb += dt
	var schlag := sin(PI * clampf(_hieb / 0.32, 0.0, 1.0))
	_halt.position = Vector3(0, lerpf(0.0, 0.06, s.anlegen) - (0.08 if s.sprintet else 0.0), _stoss * 0.06 - schlag * 0.16)
	_halt.rotation = Vector3(s.pitch * 0.5 - (0.35 if s.laden > 0.0 else 0.0) - schlag * 0.7, (0.5 if s.sprintet else 0.0) + schlag * 0.5, 0)
