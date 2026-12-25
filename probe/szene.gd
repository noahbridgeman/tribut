extends Node3D
## Eine Probestelle im neuen Stil: Hafenort in der Sonne. Hängt an keiner Karte.

const Form := preload("res://probe/form.gd")
const Statue := preload("res://probe/statue.gd")
const STUFE := 1  # Vereinfachung der Figuren, siehe statue.gd

const PUTZ := Color("f4ecdc")
const PUTZ_UNTEN := Color("d9c9b4")
const ZIEGEL := Color("dc6434")
const ZIEGEL_TIEF := Color("9c3a26")
const HOLZ := Color("8a5636")
const STEIN := Color("a9a6ad")
const STEIN_OBEN := Color("e6e0d6")
const SAND := Color("ecd9a4")
const WEG := Color("d9b983")
const GRAS := Color("a9b84a")
const BLATT_T := Color("3c7a34")
const BLATT_H := Color("a6d23c")

var f := Form.new()


func _init() -> void:
	_boden()
	_haus(Vector3(-6.4, 0, -8.6), 0.16, 5.6, 4.6, 2.9, 1.25, [[0, 0.9, 0.0, 1.15, 2.05], [0, -1.35, 1.1, 0.8, 1.0], [1, 0.3, 1.1, 0.8, 1.0]], PUTZ, "tuer")
	_haus(Vector3(-2.7, 0, -12.6), -0.06, 3.7, 3.7, 6.1, 1.1, [[0, -0.55, 3.9, 0.85, 1.25], [1, 0.0, 2.2, 0.8, 1.15], [0, 1.0, 0.0, 0.9, 1.9], [1, 0.2, 4.4, 0.7, 0.9]], PUTZ, "")
	_baum(Vector3(-2.85, 0, -8.9))
	_mauer(Vector3(0.6, 0, -8.6), Vector3(4.3, 0, -9.6), 1.15, 0.55)
	_ruine()
	_kleinkram()
	_ferne()
	var stoffe := {}
	for id: String in ["matt", "putz", "blatt", "boden"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://probe/farbe_blatt.gdshader" if id == "blatt" else "res://probe/farbe.gdshader")
		m.set_shader_parameter("fleck", {"matt": 0.10, "putz": 0.10, "blatt": 0.0, "boden": 0.14}[id])
		m.set_shader_parameter("putz", 1.0 if id == "putz" else 0.0)
		m.set_shader_parameter("gras", GRAS)
		m.set_shader_parameter("boden", 1.0 if id == "boden" else 0.0)
		stoffe[id] = m
	var n := f.netze()
	for id: String in n:
		var m := MeshInstance3D.new()
		m.name = id
		m.mesh = n[id]
		m.material_override = stoffe[id]
		add_child(m)
	_statuen()


func _statuen() -> void:
	var sockel := Figur.new(Color("d8432f"), false, false, "hoplit", "", false)
	sockel.siegerpose()
	Statue.ersetze(sockel, "hoplit", STUFE)
	sockel.transform = Transform3D(Basis(Vector3.UP, PI + 0.35), Vector3(5.0, 1.27, -11.6))
	add_child(sockel)
	var gegner := Figur.new(Color("d8432f"), true, false, "medusa", "", false)
	Statue.ersetze(gegner, "medusa", STUFE)
	var s := Spieler.new(1)
	s.neu(Vector3(0.45, 0, -7.2), PI + 0.1)
	s.ruesten("wolf")
	add_child(gegner)
	gegner.zeige(s, 0.016)
	bemale(self)


## Figuren und Waffen bekommen die einfachen Farben des neuen Stils. Die Formen bleiben, wie sie sind.
static func bemale(wurzel: Node) -> void:
	for m: MeshInstance3D in wurzel.find_children("*", "MeshInstance3D", true, false):
		if m.material_override is StandardMaterial3D:  # Schild
			var ein := ShaderMaterial.new()
			ein.shader = load("res://probe/waffe.gdshader")
			ein.set_shader_parameter("farbe", (m.material_override as StandardMaterial3D).albedo_color)
			m.material_override = ein
			continue
		var alt := m.material_override as ShaderMaterial
		if alt == null or alt.shader == null:
			continue
		var art := alt.shader.resource_path.get_file()
		var neu := ShaderMaterial.new()
		if art == "figur.gdshader":
			neu.shader = load("res://probe/statue.gdshader")
			neu.set_shader_parameter("farbe", alt.get_shader_parameter("farbe"))
		elif art == "waffe.gdshader":
			neu.shader = load("res://probe/waffe.gdshader")
			neu.set_shader_parameter("farbe", _waffenton(alt.get_shader_parameter("farbe")))
		else:
			continue
		neu.set_shader_parameter("in_hand", alt.get_shader_parameter("in_hand") == true)
		m.material_override = neu


static func _waffenton(c: Color) -> Color:
	if c.s > 0.45 and c.v > 0.7:
		return Color("e6a93a")  # Messing
	if c.r > c.b * 1.35:
		return Color("b56a3a").lerp(Color("6e3a28"), smoothstep(0.45, 0.25, c.v))  # Holz
	return Color("2e3348").lerp(Color("8d97ad"), smoothstep(0.1, 0.65, c.v))  # Stahl


static func hoehe(x: float, w: float) -> float:
	var y := 0.0
	y -= smoothstep(-15.0, -34.0, w) * 3.4 * smoothstep(14.0, 4.0, x)
	y += smoothstep(10.0, 34.0, x) * smoothstep(-10.0, -40.0, w) * 9.0
	y += 0.05 * sin(x * 0.7 + 1.0) * sin(w * 0.6)
	return y


func _boden() -> void:
	var r := FastNoiseLite.new()
	r.seed = 3
	r.frequency = 0.16
	var farbe := func(p: Vector3) -> Color:
		var g := r.get_noise_2d(p.x, p.z) + 0.35 * r.get_noise_2d(p.x * 3.1, p.z * 3.1)
		var weg := absf(p.x - 0.6 - sin(p.z * 0.22) * 1.6)
		var c := SAND.lerp(WEG, smoothstep(2.6, 1.0, weg + g * 1.5) * 0.7)
		c.a = clampf(0.5 + (g + smoothstep(3.0, 9.0, weg) * 0.22 - 0.2) * 2.4, 0.0, 1.0)
		return c
	for fein in 2:
		var s := 0.5 if fein == 0 else 3.0
		var x0 := -14.0 if fein == 0 else -60.0
		var x1 := 15.0 if fein == 0 else 66.0
		var z0 := -20.0 if fein == 0 else -86.0
		var z1 := 7.0 if fein == 0 else 7.0
		var x := x0
		while x < x1 - 0.01:
			var w := z0
			while w < z1 - 0.01:
				if fein == 0 or x < -14.1 or x > 14.9 or w < -20.1:
					var p := func(a: float, b: float) -> Vector3: return Vector3(a, hoehe(a, b), b)
					var n := func(a: float, b: float) -> Vector3: return Vector3(hoehe(a - 0.3, b) - hoehe(a + 0.3, b), 0.6, hoehe(a, b - 0.3) - hoehe(a, b + 0.3)).normalized()
					var q := [p.call(x, w), p.call(x + s, w), p.call(x + s, w + s), p.call(x, w + s)]
					var m := [n.call(x, w), n.call(x + s, w), n.call(x + s, w + s), n.call(x, w + s)]
					var c := [farbe.call(q[0]), farbe.call(q[1]), farbe.call(q[2]), farbe.call(q[3])]
					f.tri("boden", q[0], q[1], q[2], m[0], m[1], m[2], c[0], c[1], c[2])
					f.tri("boden", q[0], q[2], q[3], m[0], m[2], m[3], c[0], c[2], c[3])
				w += s
			x += s


func _haus(ort: Vector3, dreh: float, b: float, t: float, h: float, first: float, loecher: Array, putz: Color, art: String, klein := false) -> void:
	var neig := f.z(-0.012, 0.012)
	f.lage = Transform3D(Basis(Vector3.UP, dreh), ort)
	var inv := f.lage.affine_inverse()
	var hin := f.lage
	f.biegen = func(v: Vector3) -> Vector3:  # nach oben schmaler, leicht windschief
		var q: Vector3 = inv * v
		var k := 1.0 - 0.018 * minf(q.y, h) + 0.012 * sin(q.y * 1.7 + ort.x)
		q.x = q.x * k + neig * q.y
		q.z = q.z * k
		q.y += 0.035 * sin(q.x * 1.3 + ort.z) * smoothstep(0.5, h, q.y)
		return hin * q
	f.waende("putz", b, t, h, 0.16, loecher, putz.lerp(PUTZ_UNTEN, 0.6), putz, Color("3a3a4c"))
	f.dach(b + 0.9, t + 0.9, h + 0.06, first, ZIEGEL, ZIEGEL_TIEF, HOLZ)
	var wand := func(w: int) -> Transform3D:
		var d: float = [t, b, t, b][w] * 0.5
		return Transform3D(Basis(Vector3.UP, [0.0, PI * 0.5, PI, -PI * 0.5][w]), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, d))
	for q: Array in loecher:
		f.lage = hin * wand.call(q[0])
		var tuer: bool = q[2] == 0.0
		var hb: float = q[3] * 0.5
		var u: float = q[2]
		var o: float = q[2] + q[4]
		if tuer:
			for i in 5:  # Bretter
				var x: float = q[1] - hb + (i + 0.5) * q[3] / 5
				f.balken("matt", Vector3(x, 0.02, -0.2), Vector3(x, o, -0.2), q[3] / 5 - 0.015, 0.06, HOLZ.darkened(f.z(0, 0.2)), Vector3.BACK)
			if not klein:
				for i in 7:  # Bogen aus Steinen
					var w := PI * (i + 0.5) / 7.0
					var alt := f.lage
					f.lage = alt * Transform3D(Basis(Vector3.BACK, w - PI * 0.5), Vector3(q[1], o - hb, 0) + Vector3(cos(w), sin(w), 0) * (hb + 0.13))
					f.stein("matt", Vector3(-0.19, -0.17, -0.12), Vector3(0.19, 0.2, 0.09), STEIN.lerp(SAND, 0.5), STEIN_OBEN, 0.08, 2, 0.02)
					f.lage = alt
				for s: float in [-1.0, 1.0]:
					var y := 0.0
					while y < o - hb - 0.1:
						var hh := minf(f.z(0.24, 0.38), o - hb - y)
						f.stein("matt", Vector3(q[1] + s * (hb + 0.13) - f.z(0.15, 0.2), y, -0.12), Vector3(q[1] + s * (hb + 0.13) + f.z(0.15, 0.2), y + hh, 0.09), STEIN.lerp(SAND, 0.5), STEIN_OBEN, 0.05, 2, 0.02)
						y += hh
				f.stein("matt", Vector3(q[1] - hb - 0.35, 0, 0), Vector3(q[1] + hb + 0.35, 0.13, 0.55), STEIN.lerp(SAND, 0.4), STEIN_OBEN, 0.03, 2, 0.03)
		else:
			f.balken("matt", Vector3(q[1] - hb - 0.12, u - 0.05, 0.05), Vector3(q[1] + hb + 0.12, u - 0.05, 0.05), 0.2, 0.1, HOLZ)
			f.balken("matt", Vector3(q[1] - hb - 0.1, o + 0.06, 0.02), Vector3(q[1] + hb + 0.1, o + 0.06, 0.02), 0.12, 0.13, HOLZ.darkened(0.15))
			for s: float in [-1.0, 1.0]:  # Läden, einer hängt schief
				var alt := f.lage
				f.lage = alt * Transform3D(Basis(Vector3.UP, s * 0.35) * Basis(Vector3.BACK, f.z(-0.05, 0.05)), Vector3(q[1] + s * hb, (u + o) * 0.5, 0.04))
				var lad := Color("4fa08c").darkened(f.z(0, 0.12))
				for i in 3:
					f.balken("matt", Vector3(s * (0.07 + i * hb * 0.31), -q[4] * 0.5, 0), Vector3(s * (0.07 + i * hb * 0.31), q[4] * 0.5, 0), hb * 0.3, 0.045, lad.darkened(f.z(0, 0.1)), Vector3.BACK)
				for y: float in [-0.3, 0.3]:
					f.balken("matt", Vector3(0, y * q[4], 0.035), Vector3(s * hb * 0.95, y * q[4], 0.035), 0.03, 0.09, lad.darkened(0.2))
				f.lage = alt
	f.lage = hin
	if not klein:  # Sockel aus groben Steinen an der Vorderkante
		var x := -b * 0.5 - 0.02
		while x < b * 0.5 - 0.3:
			var l := f.z(0.4, 0.75)
			if not loecher.any(func(q: Array) -> bool: return q[0] == 0 and q[2] == 0.0 and absf(x + l * 0.5 - q[1]) < q[3] * 0.5 + 0.45):
				f.stein("matt", Vector3(x, -0.05, t * 0.5 - 0.1), Vector3(minf(x + l, b * 0.5), f.z(0.22, 0.42), t * 0.5 + 0.1), STEIN.lerp(SAND, 0.35), STEIN_OBEN, 0.06, 3, 0.025)
			x += l
	f.biegen = Callable()
	f.lage = Transform3D.IDENTITY


func _baum(o: Vector3) -> void:
	var s := Color("7c5138")
	var h := Color("a87a4e")
	f.rohr("matt", [o, o + Vector3(0.02, 0.5, 0.05), o + Vector3(-0.12, 1.8, 0.1), o + Vector3(-0.3, 3.4, 0.0), o + Vector3(-0.05, 4.8, -0.3), o + Vector3(0.2, 6.6, -0.5)], [0.36, 0.23, 0.18, 0.15, 0.13, 0.08], 9, s, h)
	f.rohr("matt", [o + Vector3(-0.3, 3.4, 0), o + Vector3(-1.0, 4.4, 0.2), o + Vector3(-1.7, 5.6, 0.1)], [0.12, 0.09, 0.05], 7, s, h)
	f.rohr("matt", [o + Vector3(-0.1, 4.6, -0.2), o + Vector3(0.8, 5.5, 0.1), o + Vector3(1.6, 6.3, 0.2)], [0.1, 0.08, 0.05], 7, s, h)
	f.krone("blatt", o + Vector3(0.1, 7.5, -0.4), Vector3(2.1, 1.35, 1.9), 190, 0.95, BLATT_T, BLATT_H)
	f.krone("blatt", o + Vector3(-1.75, 6.2, 0.1), Vector3(1.35, 0.9, 1.25), 100, 0.8, BLATT_T, BLATT_H)
	f.krone("blatt", o + Vector3(1.75, 6.75, 0.3), Vector3(1.3, 0.85, 1.2), 95, 0.8, BLATT_T, BLATT_H)
	for i in 3:
		var w := TAU * i / 3.0 + 0.4
		f.rohr("matt", [o + Vector3(cos(w) * 0.1, 0.35, sin(w) * 0.1), o + Vector3(cos(w) * 0.55, -0.06, sin(w) * 0.55)], [0.17, 0.05], 6, s, s)


func _mauer(a: Vector3, b: Vector3, hoch: float, dick: float) -> void:
	var d := (b - a).normalized()
	f.lage = Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), a)
	var l := a.distance_to(b)
	var y := 0.0
	var reihe := 0
	while y < hoch - 0.05:
		var h := (hoch - 0.16) / 3.0 if y < hoch - 0.2 else 0.16
		var deckel := h < 0.2
		var x := -0.2 if reihe % 2 else 0.0
		while x < l:
			var w := f.z(0.5, 0.95) if not deckel else f.z(0.8, 1.2)
			var e := 0.05 if deckel else 0.0
			f.stein("matt", Vector3(maxf(x, 0) + 0.008, y, -dick * 0.5 - e), Vector3(minf(x + w, l) - 0.008, y + h, dick * 0.5 + e), STEIN.lerp(SAND, f.z(0.2, 0.55)), STEIN_OBEN, 0.035, 3, 0.03)
			x += w
		y += h
		reihe += 1
	f.lage = Transform3D.IDENTITY


## Aufrechte Steine mit Deckstein, wie auf Bild 2
func _ruine() -> void:
	var tor := func(o: Vector3, w: float, breit: float, hoch: float) -> void:
		f.lage = Transform3D(Basis(Vector3.UP, w), o)
		for s: float in [-1.0, 1.0]:
			var x := s * breit * 0.5
			f.stein("matt", Vector3(x - 0.42, -0.1, -0.4), Vector3(x + 0.05, hoch + f.z(-0.12, 0), 0.4), STEIN, STEIN_OBEN, 0.035, 5, 0.045)
			f.stein("matt", Vector3(x + 0.06, -0.1, -0.36), Vector3(x + 0.48, hoch, 0.43), STEIN.darkened(0.04), STEIN_OBEN, 0.035, 5, 0.045)
		f.stein("matt", Vector3(-breit * 0.5 - 0.6, hoch - 0.02, -0.5), Vector3(0.1, hoch + 0.7, 0.5), STEIN.lightened(0.05), STEIN_OBEN, 0.05, 6, 0.05)
		f.stein("matt", Vector3(0.12, hoch - 0.02, -0.46), Vector3(breit * 0.5 + 0.62, hoch + 0.62, 0.5), STEIN.lightened(0.05), STEIN_OBEN, 0.05, 6, 0.05)
		f.lage = Transform3D.IDENTITY
	tor.call(Vector3(8.6, 0, -9.6), -0.75, 1.9, 2.9)
	tor.call(Vector3(9.6, 0, -13.8), -0.25, 1.9, 3.1)
	f.lage = Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.07), Vector3(6.3, 0, -13.6))
	f.stein("matt", Vector3(-0.5, -0.2, -0.4), Vector3(0.5, 2.3, 0.4), STEIN, STEIN_OBEN, 0.06, 7, 0.05)
	f.lage = Transform3D(Basis(Vector3.UP, 0.7), Vector3(6.6, 0, -6.2))
	f.stein("matt", Vector3(-0.75, -0.1, -0.45), Vector3(0.75, 0.75, 0.45), STEIN, STEIN_OBEN, 0.12, 6, 0.05)
	f.lage = Transform3D(Basis(Vector3.UP, 0.3), Vector3(5.0, 0, -11.6))  # Sockel der Statue
	f.stein("matt", Vector3(-0.75, -0.1, -0.75), Vector3(0.75, 0.25, 0.75), STEIN.lerp(SAND, 0.4), STEIN_OBEN, 0.02, 3, 0.04)
	f.stein("matt", Vector3(-0.58, 0.25, -0.58), Vector3(0.58, 1.1, 0.58), STEIN.lerp(SAND, 0.5), STEIN_OBEN, 0.015, 3, 0.03)
	f.stein("matt", Vector3(-0.68, 1.1, -0.68), Vector3(0.68, 1.27, 0.68), STEIN.lerp(SAND, 0.4), STEIN_OBEN, 0.01, 2, 0.03)
	f.lage = Transform3D.IDENTITY


func _fass(t: Transform3D) -> void:
	f.lage = t
	var hoehen := [0.0, 0.16, 0.34, 0.61, 0.79, 0.95]
	var r := [0.35, 0.405, 0.44, 0.44, 0.405, 0.35]
	var zahl := 12
	for k in zahl:  # Dauben Kante an Kante, dazwischen nur ein Farbwechsel
		var c := Color("b8763f").darkened([0.0, 0.12, 0.05][k % 3])
		var a := Vector3(cos(TAU * k / zahl), 0, sin(TAU * k / zahl))
		var b := Vector3(cos(TAU * (k + 1) / zahl), 0, sin(TAU * (k + 1) / zahl))
		var m := (a + b).normalized()
		for i in 5:
			var p := PackedVector3Array([a * r[i] + Vector3.UP * hoehen[i], b * r[i] + Vector3.UP * hoehen[i], b * r[i + 1] + Vector3.UP * hoehen[i + 1], a * r[i + 1] + Vector3.UP * hoehen[i + 1]])
			f.platt("matt", p, (m + Vector3.UP * (r[i] - r[i + 1]) * 2.0).normalized(), c)
	for y: Array in [[0.13, 0.19, 0.405], [0.76, 0.82, 0.405]]:  # zwei breite Reifen, die im Holz stecken
		f.dreh("matt", [Vector2(y[2] - 0.05, y[0] - 0.015), Vector2(y[2] + 0.016, y[0] - 0.015), Vector2(y[2] + 0.016, y[1] + 0.015), Vector2(y[2] - 0.05, y[1] + 0.015)], zahl, [Color("5f5a68")])
	for y: float in [0.0, 0.95]:  # Deckel mit Rand
		var auf := 1.0 if y > 0.5 else -1.0
		f.dreh("matt", [Vector2(0.35, y), Vector2(0.3, y)] if y > 0.5 else [Vector2(0.3, y), Vector2(0.35, y)], zahl, [Color("cf9458")])
		var p := PackedVector3Array()
		for k in zahl:
			p.append(Vector3(cos(TAU * k / zahl) * 0.301, y - auf * 0.03, sin(TAU * k / zahl) * 0.301))
			var a := Vector3(cos(TAU * k / zahl), 0, sin(TAU * k / zahl)) * 0.3
			var b := Vector3(cos(TAU * (k + 1) / zahl), 0, sin(TAU * (k + 1) / zahl)) * 0.3
			f.platt("matt", PackedVector3Array([a + Vector3.UP * y, b + Vector3.UP * y, b + Vector3.UP * (y - auf * 0.035), a + Vector3.UP * (y - auf * 0.035)]), -(a + b).normalized(), Color("7c4c30"))
		f.platt("matt", p, Vector3.UP * auf, Color("a86c3c"))
	f.lage = Transform3D.IDENTITY


func _amphore(o: Vector3, g: float, c: Color) -> void:
	f.lage = Transform3D(Basis.from_scale(Vector3.ONE * g), o)
	f.dreh("matt", [Vector2(0.1, 0), Vector2(0.13, 0.03), Vector2(0.24, 0.25), Vector2(0.29, 0.45), Vector2(0.27, 0.6), Vector2(0.15, 0.74), Vector2(0.09, 0.82), Vector2(0.09, 0.95), Vector2(0.14, 0.99), Vector2(0.13, 1.02), Vector2(0.07, 1.0)], 16, [c, c, c, Color("f0d9a8"), c, c, c, c.lightened(0.1)])
	f.dreh("matt", [Vector2(0.09, 0.985), Vector2(0.0, 0.985)], 16, [c.darkened(0.6)])
	for s: float in [-1.0, 1.0]:
		f.rohr("matt", [Vector3(s * 0.09, 0.92, 0), Vector3(s * 0.24, 0.9, 0), Vector3(s * 0.26, 0.76, 0), Vector3(s * 0.21, 0.64, 0)], [0.025, 0.025, 0.025, 0.025], 6, c, c)
	f.lage = Transform3D.IDENTITY


func _kleinkram() -> void:
	_fass(Transform3D(Basis(Vector3.UP, 0.3), Vector3(-7.7, 0, -5.4)))
	_fass(Transform3D(Basis(Vector3.UP, 1.2), Vector3(-6.75, 0, -5.55)))
	_fass(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, PI * 0.5), Vector3(-3.6, 0.42, -5.4)))
	_amphore(Vector3(-4.2, 0, -6.05), 0.95, Color("c8673a"))
	_amphore(Vector3(1.5, 0, -8.0), 0.8, Color("b9552f"))
	_amphore(Vector3(2.05, 0, -8.2), 0.62, Color("d98a4e"))
	for q: Array in [[-2.9, -9.9, 0.75], [-1.9, -9.9, 0.55], [4.7, -9.0, 0.5], [7.4, -11.4, 0.8], [-9.6, -5.6, 0.9], [10.8, -8.2, 0.9]]:  # Büsche
		f.krone("blatt", Vector3(q[0], q[2] * 0.5, q[1]), Vector3(q[2], q[2] * 0.72, q[2]), 120, q[2] * 0.62, Color("2f6f3a"), Color("86bf3e"), 0.5)
	for i in 26:
		var x := f.z(-9, 11)
		var w := f.z(-14, -2.2)
		if absf(x - 0.6 - sin(w * 0.22) * 1.6) < 2.2 or (x < -1 and w < -5.4):
			continue
		f.grasbueschel("blatt", Vector3(x, hoehe(x, w), w), 22, f.z(0.3, 0.6), 0.22, Color("8f9a3a"), Color("e6d264"))
	for q: Array in [[1.0, -8.2], [2.6, -8.65], [4.2, -9.1], [7.2, -9.2], [8.9, -8.7], [6.0, -6.6], [5.9, -11.2], [-3.2, -8.4], [-8.7, -5.9], [9.9, -12.9], [7.5, -5.7], [-3.9, -3.2], [-2.6, -3.5]]:
		f.grasbueschel("blatt", Vector3(q[0], 0, q[1]), 30, f.z(0.35, 0.55), 0.25, Color("7f9238"), Color("d8d058"))
	for i in 26:  # Bougainvillea am Turm, der Blickfang
		var y := 0.35 + i * 0.125
		var breit := 0.34 * sin(PI * clampf(y / 4.2 + 0.18, 0, 1))
		var o := Vector3(-0.98 + f.z(-breit, breit), y, -10.72 + f.z(-0.04, 0.12))
		var gruen := i % 4 == 0
		f.krone("blatt", o, Vector3(f.z(0.2, 0.36), f.z(0.14, 0.24), f.z(0.14, 0.24)), 30, 0.17, Color("3c7a34") if gruen else Color("b01f52"), Color("8cc43c") if gruen else Color("ff5f8a").lerp(Color("f23f8f"), f.z(0, 1)), 0.5)
	f.rohr("matt", [Vector3(-0.85, 0, -10.5), Vector3(-0.8, 0.9, -10.62), Vector3(-1.0, 2.0, -10.68)], [0.07, 0.05, 0.03], 6, HOLZ, HOLZ)
	for i in 60:  # Mohn und Gänseblümchen
		var x := f.z(2.6, 10.5) if i % 3 else f.z(-5.5, -2.0)
		var w := f.z(-7.6, -2.6) if i % 3 else f.z(-4.8, -2.4)
		var h := f.z(0.14, 0.28)
		var c := Color("e8452f") if i % 2 else Color("fff4da")
		f.balken("blatt", Vector3(x, 0, w), Vector3(x + 0.02, h, w), 0.012, 0.012, Color("7f9238"), Vector3.UP, 0.001)
		for k in 5:
			var r := Vector3(cos(TAU * k / 5.0), 0.35, sin(TAU * k / 5.0))
			f.blatt_an("blatt", Vector3(x + 0.02, h, w), r.normalized(), Vector3.UP, 0.055, 0.07, c.darkened(0.15), c)
	for i in 34:  # Trittsteine auf dem Weg
		var w := -3.2 - i * 0.42
		var x := 0.6 + sin(w * 0.22) * 1.6 + f.z(-0.75, 0.75)
		var g := f.z(0.22, 0.42)
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), Vector3(x, hoehe(x, w), w))
		f.stein("matt", Vector3(-g, -0.1, -g * 0.8), Vector3(g, 0.045, g * 0.8), STEIN.lerp(SAND, 0.5), STEIN_OBEN, 0.03, 6, 0.02)
	for i in 40:  # Kiesel
		var x := f.z(-7, 10)
		var w := f.z(-13, -2)
		var g := f.z(0.04, 0.13)
		f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)), Vector3(x, hoehe(x, w), w))
		f.stein("matt", Vector3(-g, -g * 0.4, -g), Vector3(g, g, g), STEIN.lerp(SAND, 0.3), STEIN_OBEN, 0.2, 4, 0.02)
	f.lage = Transform3D(Basis(Vector3.UP, -0.5), Vector3(-3.9, -0.15, -3.3))  # Fels im Vordergrund
	f.stein("matt", Vector3(-0.95, 0, -0.6), Vector3(0.95, 0.85, 0.6), STEIN.lerp(SAND, 0.25), STEIN_OBEN, 0.16, 8, 0.06)
	f.lage = Transform3D.IDENTITY


func _zypresse(o: Vector3, h: float) -> void:
	f.rohr("matt", [o, o + Vector3.UP * h * 0.2], [h * 0.03, h * 0.025], 6, HOLZ, HOLZ)
	f.krone("blatt", o + Vector3.UP * h * 0.56, Vector3(h * 0.13, h * 0.46, h * 0.13), 120, h * 0.11, Color("235a3c"), Color("5c9c48"), -0.9)


func _ferne() -> void:
	var l := [[0.5, -29, 5, 4.5, 3, 0.2], [5.5, -26, 5, 5, 3.2, -0.2], [-4.5, -33, 5, 5, 4.2, 0.1], [10.5, -30, 5, 5, 3.4, 0.35], [15.5, -34, 5.5, 5, 3.4, -0.1], [3.5, -38, 6, 5, 3.8, 0.0], [12.5, -41, 5, 5, 5.5, 0.2], [20.5, -42, 6, 5, 3.6, 0.3], [8, -47, 6, 5, 3.6, -0.2], [17.5, -50, 6, 5, 4, 0.1], [26, -50, 6, 5, 4, 0.1], [-1.5, -45, 5, 5, 3.5, 0.3]]
	var farben := [Color("f2dcb8"), Color("f4ecdc"), Color("eec48e"), Color("dfe3e4"), Color("e9b494")]
	for i in l.size():
		var q: Array = l[i]
		var o := Vector3(q[0], hoehe(q[0], q[1]) - 0.4, q[1])
		_haus(o, q[5], q[2], q[3], q[4] + 0.4, 1.2, [[0, -1.0, 1.5, 0.8, 1.0], [0, 1.1, 1.5, 0.8, 1.0], [3, 0.0, 1.5, 0.8, 1.0]], farben[i % 5], "", true)
	for q: Array in [[7.8, -21, 5.5], [9.0, -22.5, 6.6], [18.5, -29, 7.0], [-7.5, -27, 5.0], [24, -38, 8.0], [14, -36, 6.5], [30, -44, 8.5], [6.2, -33, 5.5]]:
		_zypresse(Vector3(q[0], hoehe(q[0], q[1]) - 0.1, q[1]), q[2])
	# Tempel auf dem Hügel
	var o := Vector3(24, hoehe(24, -60) - 0.3, -60)
	f.lage = Transform3D(Basis(Vector3.UP, 0.35), o)
	f.stein("matt", Vector3(-6, 0, -4), Vector3(6, 1.2, 4), PUTZ_UNTEN, STEIN_OBEN, 0.01, 2, 0.08)
	for i in 6:
		for s: float in [-1, 1]:
			var alt := f.lage
			f.lage = alt * Transform3D(Basis.IDENTITY, Vector3(-5 + i * 2, 1.2, s * 3.1))
			f.dreh("matt", [Vector2(0.55, 0), Vector2(0.48, 0.3), Vector2(0.4, 4.2), Vector2(0.62, 4.6)], 10, [PUTZ])
			f.lage = alt
	f.stein("matt", Vector3(-6, 5.8, -4), Vector3(6, 6.7, 4), PUTZ, STEIN_OBEN, 0.01, 2, 0.08)
	f.dach(12.6, 8.6, 6.7, 2.2, ZIEGEL, ZIEGEL_TIEF, HOLZ)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[-38, -80, 9, 5], [-26, -84, 6, 3.4], [-52, -70, 10, 4]]:  # Felsinseln
		f.lage = Transform3D(Basis(Vector3.UP, q[0]), Vector3(q[0], -4.5, q[1]))
		f.stein("matt", Vector3(-q[2], 0, -q[2] * 0.6), Vector3(q[2], q[3] * 1.8, q[2] * 0.6), STEIN.lerp(SAND, 0.4), Color("b9c25a"), 0.25, 9, 0.2)
	f.lage = Transform3D.IDENTITY
