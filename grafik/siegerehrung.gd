class_name Siegerehrung
extends Kartenbild
## Der Sieger steht wie ein Denkmal vor dem linken Tempel im Forum, um ihn ein Festmahl, vor ihm die Gefallenen.
## Zeichnet nur, was zum Forum dazukommt.

const PLATZ := Vector3(-6.4, 0.84, -6.22)
const LEUTE := [["hoplit", "gelb", -7.9, -3.7, 0.5], ["minotaur", "rot", -5.0, -3.6, 2.2], ["athene", "gruen", -8.9, -4.7, 1.3], ["caesar", "lila", -4.0, -4.7, -0.5], ["medusa", "blau", -7.0, -4.6, 1.9]]

var _beide: Array[Node3D] = []


func _init() -> void:
	super(Karte.new())


func _boden(_g: Dictionary) -> void:
	pass


func _licht(_s: Dictionary) -> void:
	pass


## Stellt Sieger und Verlierer auf. Vor der Killcam rufen, damit nichts ruckelt.
func stelle(sieger: String, farbe: Color, verlierer: String, farbe2: Color) -> void:
	for f in _beide:
		f.queue_free()
	var a := Figur.new(farbe, false, true, sieger)
	a.position = PLATZ
	a.rotation.y = PI
	a.siegerpose()
	add_child(a)
	var b := Figur.new(farbe2, false, false, verlierer)
	_lege(b, Vector3(-6.2, 0, -3.0), 1.2)
	add_child(b)
	_beide = [a, b]


static func _lege(f: Figur, p: Vector3, yaw: float) -> void:
	f.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2), p + Vector3(0, 0.17, 0))
	f.gliedere(sin(p.x * 9.0) * 0.5, cos(p.z * 7.0) * 0.6)


func _stoffe() -> void:
	super()
	var blut := Bau.matt(Color("8e1a14"), 0.25)
	_b.stoff("blut", blut)
	_b.stoff("wein", Bau.matt(Color("5b1230"), 0.2))


func _lache(id: String, p: Vector3, r: float, streck := 1.0, yaw := 0.0) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(streck, 1, 1)), p)
	var n := 11
	for k in n:
		var w0 := TAU * k / n
		var w1 := TAU * (k + 1) / n
		var r0 := r * (0.8 + 0.2 * sin(w0 * 3.0 + p.x * 5.0))
		var r1 := r * (0.8 + 0.2 * sin(w1 * 3.0 + p.x * 5.0))
		_b.dreieck(id, t * Vector3.ZERO, t * Vector3(cos(w0) * r0, 0, sin(w0) * r0), t * Vector3(cos(w1) * r1, 0, sin(w1) * r1))


func _kelch(p: Vector3, liegt := false) -> void:
	var t := _ort(p, p.x * 7.0)
	if liegt:
		t = t * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.06, 0))
	_b.dreh("gold", [Vector2(0, 0), Vector2(0.06, 0), Vector2(0.015, 0.03), Vector2(0.015, 0.1), Vector2(0.07, 0.15), Vector2(0.06, 0.24), Vector2(0.05, 0.24), Vector2(0.05, 0.16), Vector2(0, 0.14)], 10, t)


func _trauben(p: Vector3, c := Color("5a2a66")) -> void:
	for k in 16:
		var u := k / 16.0
		_b.brocken("farbe", p + Vector3(_z.randfn(0, 0.05), 0.04 + (1.0 - u) * _z.randf() * 0.09, u * 0.2 - 0.1), Vector3.ONE * 0.032, Transform3D.IDENTITY, 0, c)


func _muenzen(p: Vector3, n: int, weit: float) -> void:
	for k in n:
		var q := p + Vector3(_z.randfn(0, weit), 0.006 + k % 3 * 0.004, _z.randfn(0, weit))
		_b.dreh("gold", [Vector2(0, 0), Vector2(0.032, 0), Vector2(0.032, 0.009), Vector2(0, 0.009)], 7, _ort(q))


func _schuessel(p: Vector3, was: int) -> void:
	_b.dreh("ton", [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.24, 0.1), Vector2(0.22, 0.1), Vector2(0, 0.04)], 14, _ort(p))
	for k in 9:
		var w := k * 2.4
		var q := p + Vector3(cos(w) * 0.022 * k, 0.12 + (0.05 if k < 4 else 0.0), sin(w) * 0.022 * k)
		match was:
			0: _b.brocken("farbe", q, Vector3.ONE * 0.055, Transform3D.IDENTITY, 1, [Color("c43a2c"), Color("d99a2e"), Color("8ba63c")][k % 3])
			1: _b.brocken("farbe", q, Vector3(0.1, 0.05, 0.06), Transform3D(Basis(Vector3.UP, w), Vector3.ZERO) if q.length() < 0.1 else Transform3D.IDENTITY, 1, Color("b87a3c"))
			2: _b.brocken("farbe", q, Vector3(0.07, 0.045, 0.045), Transform3D.IDENTITY, 1, Color("9c5a2c"))


func _umgebung() -> void:
	# Teppich über die Stufen
	var rot := Color("a3241f")
	for q: Array in [[Vector3(-7.15, 0.84, -8.0), Vector3(-5.65, 0.856, -6.08)], [Vector3(-7.15, 0.42, -6.1), Vector3(-5.65, 0.856, -6.08)], [Vector3(-7.15, 0.42, -6.08), Vector3(-5.65, 0.436, -5.58)],
			[Vector3(-7.15, 0.0, -5.6), Vector3(-5.65, 0.436, -5.58)], [Vector3(-7.15, 0.0, -5.58), Vector3(-5.65, 0.014, -2.0)]]:
		_b.kasten("farbe", q[0], q[1], Transform3D.IDENTITY, 0.0, rot)
	for x: float in [-7.08, -5.76]:
		_b.kasten("gold", Vector3(x, 0.856, -8.0), Vector3(x + 0.04, 0.86, -6.08))
		_b.kasten("gold", Vector3(x, 0.436, -6.07), Vector3(x + 0.04, 0.44, -5.58))
		_b.kasten("gold", Vector3(x, 0.014, -5.57), Vector3(x + 0.04, 0.018, -2.0))
	# Helm unter dem Fuß
	_b.dreh("bronze", [Vector2(0.15, 0), Vector2(0.16, 0.08), Vector2(0.13, 0.2), Vector2(0.06, 0.26), Vector2(0, 0.27)], 12, _ort(PLATZ + Vector3(0.13, 0.016, 0.24)))
	_b.kasten("farbe", Vector3(-0.02, 0.2, -0.2), Vector3(0.02, 0.36, 0.14), _ort(PLATZ + Vector3(0.13, 0.016, 0.24)), 0.01, Color("c23a28"))
	# Festmahl
	var o := Vector3(-8.6, 0.84, -6.0 - 0.42)
	_b.kasten("holz", Vector3(-8.75, 0.84, -7.6), Vector3(-7.75, 0.9, -7.0), Transform3D.IDENTITY, 0.02)
	_ferkel(Vector3(-8.25, 0.9, -7.3))
	_schuessel(Vector3(-8.35, 0.42, -5.85), 0)
	_schuessel(Vector3(-4.6, 0.84, -6.4), 1)
	_schuessel(Vector3(-7.6, 0.42, -5.85), 2)
	_truhe(Vector3(-4.9, 0.42, -5.86))
	for q: Array in [[-7.95, 0.42, -5.72], [-5.35, 0.42, -5.7], [-8.75, 0.42, -5.75], [-4.3, 0.42, -5.72], [-8.0, 0.84, -6.2], [-5.0, 0.84, -6.2]]:
		_kelch(Vector3(q[0], q[1], q[2]))
	for q: Array in [[-7.7, 0.0, -5.2], [-4.6, 0.0, -5.0], [-8.4, 0.0, -4.1], [-5.1, 0.0, -2.6]]:
		_kelch(Vector3(q[0], q[1], q[2]), true)
	for q: Array in [[-8.1, 0.42, -5.95], [-4.35, 0.84, -6.25], [-7.45, 0.0, -5.0], [-5.3, 0.0, -4.4]]:
		_trauben(Vector3(q[0], q[1], q[2]), Color("5a2a66") if q[0] < -7.8 else Color("7f9a3a"))
	_b.dreh("farbe", [Vector2(0, 0), Vector2(0.19, 0), Vector2(0.2, 0.05), Vector2(0.2, 0.11), Vector2(0.17, 0.14), Vector2(0, 0.14)], 16, _ort(Vector3(-4.0, 0.84, -6.35)), false, 0.0, Color("e8bf5a"))
	for q: Array in [[-8.9, 0.84, -6.15], [-3.95, 0.42, -5.85], [-9.15, 0.42, -5.85]]:
		_amphore(Vector3(q[0], q[1], q[2]), 0.13, 0.55)
	_b.brocken("farbe", Vector3(-3.75, 0.92, -6.75), Vector3(0.17, 0.09, 0.1), Transform3D.IDENTITY, 1, Color("b87a3c"))  # Brot
	# Wein läuft die Stufen hinab
	_b.kasten("wein", Vector3(-9.0, 0.84, -6.2), Vector3(-8.72, 0.846, -6.08))
	_b.kasten("wein", Vector3(-8.98, 0.42, -6.1), Vector3(-8.78, 0.846, -6.092))
	_b.kasten("wein", Vector3(-9.02, 0.42, -6.1), Vector3(-8.74, 0.426, -5.58))
	_b.kasten("wein", Vector3(-8.98, 0.0, -5.6), Vector3(-8.8, 0.426, -5.592))
	_lache("wein", Vector3(-8.85, 0.012, -5.3), 0.42)
	_muenzen(Vector3(-4.9, 0.42, -5.68), 10, 0.09)
	_muenzen(Vector3(-4.8, 0.0, -5.2), 34, 0.3)
	# Feuerschalen, Girlanden, Lorbeer in Kübeln
	for x: float in [-9.75, -3.0]:
		_b.dreh("bronze", [Vector2(0, 0), Vector2(0.2, 0), Vector2(0.07, 0.1), Vector2(0.07, 0.75), Vector2(0.28, 0.95), Vector2(0.24, 0.95), Vector2(0, 0.82)], 14, _ort(Vector3(x, 0, -4.9)))
		_schale(Vector3(x, 0.84, -4.9), 7.0)
	for q: Array in [[-9.3, -7.35], [-7.35, -5.4], [-5.4, -3.45]]:
		var a := Vector3(q[0], 3.7, -6.15)
		var b := Vector3(q[1], 3.7, -6.15)
		for k in 40:
			var u := k / 39.0
			var p := a.lerp(b, u) - Vector3(0, 0.5 * 4.0 * u * (1.0 - u), 0)
			_blatt(p + Vector3(0, _z.randf_range(-0.05, 0.05), _z.randf_range(0, 0.06)), Vector3(0, 0.3, 1), 0.1)
			if k % 8 == 4:
				_b.brocken("farbe", p + Vector3(0, 0, 0.07), Vector3.ONE * 0.05, Transform3D.IDENTITY, 0, Color("c9503a") if k % 16 == 4 else Color("e2b25a"))
	for x: float in [-10.4, -2.3]:
		_q("ton", Vector3(x - 0.26, 0, -5.96), Vector3(x + 0.26, 0.5, -5.44), 0.04)
		_b.stab("stamm", Vector3(x, 0.45, -5.7), Vector3(x, 1.0, -5.7), 0.04, 0.035, 6)
		for k in 130:
			var d := Vector3(_z.randfn(), _z.randfn(), _z.randfn()).normalized()
			_blatt(Vector3(x, 1.35, -5.7) + d * 0.42, d, 0.12)
	# Die Gefallenen und ihr Blut
	for q: Array in LEUTE:
		var f := Figur.new(Figur.FARBEN.get(q[1], Color("8f6fc0")), false, false, q[0], "", false)
		_lege(f, Vector3(q[2], 0, q[3]), q[4])
		add_child(f)
		_backe(f)
	var i := 0
	for q: Array in [[-7.6, -3.9, 0.75], [-5.2, -3.8, 0.8], [-8.6, -4.5, 0.6], [-4.2, -4.5, 0.65], [-6.8, -4.5, 0.6], [-6.3, -3.0, 0.95], [-6.4, -5.35, 0.35]]:
		_lache("blut", Vector3(q[0], 0.02 + i * 0.0025, q[1]), q[2], 1.25, i * 1.3)
		i += 1
	for k in 70:  # Spritzer
		_lache("blut", Vector3(_z.randfn(-6.4, 1.5), 0.042 + k * 0.0003, _z.randfn(-3.9, 0.7)), _z.randf_range(0.025, 0.11), _z.randf_range(1.0, 2.2), _z.randf() * 3.0)
	for q: Array in [[-6.9, 0.3], [-5.95, 0.22], [-6.6, 0.36], [-6.1, 0.4]]:  # Tropfen an der Stufe
		_b.kasten("blut", Vector3(q[0], 0.436 - q[1], -5.582), Vector3(q[0] + 0.05, 0.44, -5.572))
	_b.kasten("blut", Vector3(-6.95, 0.44, -5.9), Vector3(-5.9, 0.443, -5.573))


func _ferkel(p: Vector3) -> void:
	var c := Color("b5622f")
	_b.brocken("farbe", p + Vector3(0, 0.17, 0), Vector3(0.36, 0.17, 0.18), Transform3D.IDENTITY, 2, c)
	_b.brocken("farbe", p + Vector3(0.4, 0.2, 0), Vector3(0.15, 0.13, 0.13), Transform3D.IDENTITY, 1, c)
	_b.stab("farbe", p + Vector3(0.5, 0.18, 0), p + Vector3(0.6, 0.17, 0), 0.055, 0.05, 8, Transform3D.IDENTITY, false, c.darkened(0.15))
	_b.brocken("farbe", p + Vector3(0.62, 0.16, 0), Vector3.ONE * 0.05, Transform3D.IDENTITY, 1, Color("c43a2c"))
	for s: float in [-1.0, 1.0]:
		_b.brocken("farbe", p + Vector3(0.36, 0.33, s * 0.08), Vector3(0.03, 0.06, 0.05), Transform3D.IDENTITY, 0, c.darkened(0.1))
		for x: float in [-0.22, 0.2]:
			_b.stab("farbe", p + Vector3(x, 0.08, s * 0.13), p + Vector3(x + 0.12, 0.03, s * 0.2), 0.05, 0.03, 6, Transform3D.IDENTITY, false, c.darkened(0.08))
	for k in 24:
		var w := TAU * k / 24.0
		_blatt(p + Vector3(cos(w) * 0.42, 0.02, sin(w) * 0.26), Vector3.UP, 0.08)


func _truhe(p: Vector3) -> void:
	_b.kasten("holz", p + Vector3(-0.32, 0, -0.18), p + Vector3(0.32, 0.3, 0.18), Transform3D.IDENTITY, 0.015)
	for x: float in [-0.3, 0.0, 0.3]:
		_b.kasten("bronze", p + Vector3(x - 0.025, -0.0, -0.186), p + Vector3(x + 0.025, 0.306, 0.186))
	_b.kasten("holz", Vector3(-0.32, 0, 0), Vector3(0.32, 0.36, 0.07), Transform3D(Basis(Vector3.RIGHT, -0.35), p + Vector3(0, 0.3, -0.2)), 0.015)
	for k in 60:
		_b.dreh("gold", [Vector2(0, 0), Vector2(0.034, 0), Vector2(0.034, 0.01), Vector2(0, 0.01)], 7, _ort(p + Vector3(_z.randf_range(-0.26, 0.26), 0.3 + _z.randf() * 0.07, _z.randf_range(-0.13, 0.13))) * Transform3D(Basis(Vector3(1, 0, 0.4).normalized(), _z.randf_range(-0.6, 0.6)), Vector3.ZERO))
