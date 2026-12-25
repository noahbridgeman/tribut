class_name Gruen
## Pflanzen aus Blattkarten. Alles landet im Stoff „blatt“ von Bau und wird mit einem Aufruf gezeichnet.

enum {EFEU, LAUB, TANNE, ZYPRESSE, PINIE, GRAS, PALME, FARN}


static func stoff(fern := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://grafik/blatt_fern.gdshader") if fern else preload("res://grafik/blatt.gdshader")
	m.set_shader_parameter("bild", preload("res://grafik/stoffe/blaetter.webp"))
	return m


## Viereck mit einem Ausschnitt des Bildes. ecken: [Ort, u, v, Normale, Schwingen], Farben sind linear gemeint wie bei laub
static func viereck(b: Bau, feld: int, ecken: Array, ton: Color) -> void:
	var st := b._werk("blatt")
	for i: int in [0, 1, 2, 0, 2, 3]:
		var e: Array = ecken[i]
		st.set_color(ton)
		st.set_normal((b.lage.basis * (e[3] as Vector3)).normalized())
		st.set_uv(Vector2((feld % 4 + clampf(e[1], 0.004, 0.996)) / 4.0, (feld / 4 + clampf(e[2], 0.004, 0.996)) / 2.0))
		st.set_uv2(Vector2(e[4], 0))
		st.add_vertex(b.lage * (e[0] as Vector3))


## Karte um p mit halben Achsen x (nach rechts) und y (nach oben). n: Normale der Mitte, rund: Wölbung zu den Ecken hin
static func karte(b: Bau, feld: int, p: Vector3, x: Vector3, y: Vector3, n: Vector3, ton: Color, schwung := 0.3, rund := 0.5) -> void:
	var xn := x.normalized() * rund
	var yn := y.normalized() * rund
	viereck(b, feld, [[p - x - y, 0.0, 1.0, n - xn - yn, schwung], [p - x + y, 0.0, 0.0, n - xn + yn, schwung], [p + x + y, 1.0, 0.0, n + xn + yn, schwung], [p + x - y, 1.0, 1.0, n + xn - yn, schwung]], ton)


static func _kugel(z: RandomNumberGenerator) -> Vector3:
	var y := z.randf_range(-1.0, 1.0)
	var w := z.randf() * TAU
	return Vector3(cos(w) * sqrt(1.0 - y * y), y, sin(w) * sqrt(1.0 - y * y))


## Blattwolke: Karten auf einem Ellipsoid, unten und innen dunkler
static func wolke(b: Bau, feld: int, m: Vector3, r: Vector3, zahl: int, gross: float, ton: Color, z: RandomNumberGenerator, schwung := 0.5) -> void:
	for k in zahl:
		var d := _kugel(z)
		var tief := z.randf_range(0.5, 0.95)
		var p := m + d * r * tief
		var n := (d / r).normalized()
		var quer := (n + _kugel(z) * 0.9).normalized()
		var x := quer.cross(_kugel(z)).normalized() * gross * z.randf_range(0.8, 1.2)
		var y := quer.cross(x)
		var hell := lerpf(0.5, 1.08, clampf(d.y * 0.4 + 0.5, 0, 1)) * lerpf(0.7, 1.05, (tief - 0.5) / 0.45) * z.randf_range(0.88, 1.1)
		karte(b, feld, p, x, y, n, Color(ton.r * hell, ton.g * hell, ton.b * hell * 0.95), schwung)


static func laubbaum(b: Bau, p: Vector3, h: float, r: float, ton: Color, z: RandomNumberGenerator, grob := false) -> void:
	ton = ton.srgb_to_linear()
	b.dreh("stamm", [Vector2(r * 1.6, 0), Vector2(r * 1.2, h * 0.02), Vector2(r * 1.04, h * 0.06), Vector2(r, h * 0.12), Vector2(r * 0.7, h)], 14, Transform3D(Basis(Vector3.UP, z.randf() * 3.0), p), true, 0.05)
	for k in 7:
		var w := TAU * k / 6.0 + z.randf() * 0.7
		var weit := 0.0 if k == 0 else h * z.randf_range(0.14, 0.21)
		var m := p + Vector3(cos(w) * weit, h * (1.1 if k == 0 else z.randf_range(0.9, 1.06)), sin(w) * weit)
		if k:
			b.stab("stamm", p + Vector3(0, h * z.randf_range(0.55, 0.8), 0), m, r * 0.36, r * 0.12, 7, Transform3D.IDENTITY, true)
		wolke(b, LAUB, m, Vector3(h * 0.17, h * 0.115, h * 0.17), 13 if grob else 26, h * (0.115 if grob else 0.085), ton.lerp(ton.darkened(0.3), z.randf()), z)


static func tanne(b: Bau, p: Vector3, h: float, ton: Color, schnee: float, z: RandomNumberGenerator, grob := false) -> void:
	ton = ton.srgb_to_linear()
	b.stab("stamm", p, p + Vector3(0, h * 0.92, 0), h * 0.02, h * 0.004, 8, Transform3D.IDENTITY, true)
	var reihen := 12 if grob else 17
	for k in reihen:
		var u := (k + 0.3) / reihen
		var l := h * (0.225 * pow(1.0 - u, 0.8) + 0.03)
		var y := h * (0.12 + 0.86 * u)
		var zahl := (7 if u < 0.6 else 5) if grob else (9 if k < 7 else (7 if k < 13 else 6))
		for e in zahl:
			var w := TAU * (e + 0.5 * (k % 2)) / zahl + z.randf_range(-0.2, 0.2)
			var d := Vector3(cos(w), 0, sin(w))
			var q := d.cross(Vector3.UP)
			var sink := lerpf(0.6, 0.35, u) + z.randf_range(-0.1, 0.1)
			var lang := l * z.randf_range(0.85, 1.12)
			var a := p + Vector3(0, y, 0)
			var m := a + d * lang * 0.55 - Vector3(0, lang * sink * 0.45, 0)
			var s := a + d * lang - Vector3(0, lang * sink * 0.7, 0)
			var br := lang * (0.6 if grob else 0.46)
			var hell := z.randf_range(0.8, 1.12)
			var innen := ton * 0.45 * hell
			var aussen := ton * 1.15 * hell
			var weiss := Color(0.8, 0.87, 0.95)
			innen = innen.lerp(weiss, schnee * 0.15)
			aussen = aussen.lerp(weiss, schnee * 0.5)
			var na := (d * 0.8 + Vector3.UP * 0.6).normalized()
			var hang := Vector3(0, br * 0.55, 0)
			if grob:
				viereck(b, TANNE, [[a - q * br - hang, 0.0, 0.0, na - q * 0.6, 0.0], [s - q * br - hang, 1.0, 0.0, na - q * 0.6, 0.7], [s, 1.0, 0.5, na, 0.7], [a, 0.0, 0.5, na, 0.0]], innen.lerp(aussen, 0.7))
				viereck(b, TANNE, [[a, 0.0, 0.5, na, 0.0], [s, 1.0, 0.5, na, 0.7], [s + q * br - hang, 1.0, 1.0, na + q * 0.6, 0.7], [a + q * br - hang, 0.0, 1.0, na + q * 0.6, 0.0]], innen.lerp(aussen, 0.7))
				continue
			viereck(b, TANNE, [[a - q * br - hang, 0.0, 0.0, na - q * 0.6, 0.0], [m - q * br - hang, 0.55, 0.0, na - q * 0.6, 0.3], [m, 0.55, 0.5, na, 0.3], [a, 0.0, 0.5, na, 0.0]], innen.lerp(aussen, 0.35))
			viereck(b, TANNE, [[a, 0.0, 0.5, na, 0.0], [m, 0.55, 0.5, na, 0.3], [m + q * br - hang, 0.55, 1.0, na + q * 0.6, 0.3], [a + q * br - hang, 0.0, 1.0, na + q * 0.6, 0.0]], innen.lerp(aussen, 0.35))
			viereck(b, TANNE, [[m - q * br - hang, 0.55, 0.0, na - q * 0.6, 0.3], [s - q * br - hang, 1.0, 0.0, na - q * 0.6, 0.7], [s, 1.0, 0.5, na, 0.7], [m, 0.55, 0.5, na, 0.3]], aussen)
			viereck(b, TANNE, [[m, 0.55, 0.5, na, 0.3], [s, 1.0, 0.5, na, 0.7], [s + q * br - hang, 1.0, 1.0, na + q * 0.6, 0.7], [m + q * br - hang, 0.55, 1.0, na + q * 0.6, 0.3]], aussen)


static func zypresse(b: Bau, p: Vector3, h: float, ton: Color, z: RandomNumberGenerator) -> void:
	ton = ton.srgb_to_linear()
	b.stab("stamm", p, p + Vector3(0, h * 0.16, 0), 0.14, 0.1, 8, Transform3D.IDENTITY, true)
	var r := h * 0.105
	b.dreh("laub", [Vector2(0, h * 0.08), Vector2(r * 0.55, h * 0.14), Vector2(r * 0.72, h * 0.33), Vector2(r * 0.6, h * 0.6), Vector2(r * 0.28, h * 0.85), Vector2(0, h * 0.95)], 7, Transform3D(Basis.IDENTITY, p), true, 0.0, ton * 0.35)
	for k in 11:
		var u := k / 10.0
		var breit := r * (0.35 + 0.65 * sin(PI * pow(1.0 - u, 0.7))) if u < 0.98 else r * 0.12
		var zahl := 8 if k < 8 else 5
		for e in zahl:
			var w := TAU * (e + 0.5 * (k % 2)) / zahl + z.randf_range(-0.25, 0.25)
			var d := Vector3(cos(w), 0, sin(w))
			var gross := h * 0.085 * z.randf_range(0.85, 1.15) * (1.0 - 0.35 * u)
			var hell := z.randf_range(0.75, 1.15) * lerpf(0.7, 1.1, u)
			var q := d.cross(Vector3.UP).rotated(d, z.randf_range(-0.2, 0.2))
			karte(b, ZYPRESSE, p + d * breit * 0.8 + Vector3(0, h * (0.13 + 0.82 * u), 0), q * gross * 0.75, (Vector3.UP - d * (0.15 + 0.25 * u)).normalized() * gross, d + Vector3.UP * 0.25, ton * hell, 0.2 + u * 0.8, 0.45)


static func pinie(b: Bau, p: Vector3, h: float, ton: Color, z: RandomNumberGenerator) -> void:
	var oben := p + Vector3(z.randf_range(-0.6, 0.6), h * 0.8, z.randf_range(-0.6, 0.6))
	b.stab("stamm", p, oben, 0.21, 0.13, 10, Transform3D.IDENTITY, true)
	for k in 7:
		var w := TAU * k / 6.0 + z.randf() * 0.6
		var r := h * (0.0 if k == 0 else z.randf_range(0.17, 0.23))
		var m := oben + Vector3(cos(w) * r, z.randf_range(-0.1, 0.45) + (0.5 if k == 0 else 0.0), sin(w) * r)
		b.stab("stamm", oben - Vector3(0, h * 0.12, 0), m, 0.08, 0.035, 6, Transform3D.IDENTITY, true)
		wolke(b, PINIE, m + Vector3(0, h * 0.02, 0), Vector3(h * 0.17, h * 0.055, h * 0.17), 24, h * 0.075, ton.srgb_to_linear() * z.randf_range(0.85, 1.1), z)


static func gras(b: Bau, p: Vector3, h: float, ton: Color, z: RandomNumberGenerator) -> void:
	var w := z.randf() * TAU
	for k in 2:
		var x := Vector3(cos(w + k * 1.6), 0, sin(w + k * 1.6)) * h * 0.75
		var y := Vector3(z.randf_range(-0.1, 0.1), h, z.randf_range(-0.1, 0.1)) * z.randf_range(0.9, 1.2)
		var c := ton.srgb_to_linear()
		viereck(b, GRAS, [[p - x, 0.0, 1.0, Vector3.UP, 0.0], [p - x + y, 0.0, 0.0, Vector3.UP, 0.4], [p + x + y, 1.0, 0.0, Vector3.UP, 0.4], [p + x, 1.0, 1.0, Vector3.UP, 0.0]], c)


## Wedel aus mehreren Abschnitten entlang der Punkte, in der Mitte geknickt
static func wedel(b: Bau, feld: int, punkte: Array, quer: Vector3, halb: float, knick: float, ton: Color) -> void:
	var n := punkte.size() - 1
	var hang := Vector3(0, -knick * halb, 0)
	for k in n:
		var u0 := float(k) / n
		var u1 := float(k + 1) / n
		var a: Vector3 = punkte[k]
		var e: Vector3 = punkte[k + 1]
		var auf := quer.cross(e - a).normalized()
		if auf.y < 0.0:
			auf = -auf
		var c := ton * lerpf(0.7, 1.1, u1)
		viereck(b, feld, [[a, u0, 0.5, auf, u0 * 0.6], [a - quer * halb + hang, u0, 0.0, auf - quer * 0.5, u0 * 0.7], [e - quer * halb + hang, u1, 0.0, auf - quer * 0.5, u1 * 0.7], [e, u1, 0.5, auf, u1 * 0.6]], c)
		viereck(b, feld, [[a, u0, 0.5, auf, u0 * 0.6], [e, u1, 0.5, auf, u1 * 0.6], [e + quer * halb + hang, u1, 1.0, auf + quer * 0.5, u1 * 0.7], [a + quer * halb + hang, u0, 1.0, auf + quer * 0.5, u0 * 0.7]], c * 0.92)


static func farn(b: Bau, p: Vector3, r: float, z: RandomNumberGenerator) -> void:
	for k in 9:
		var w := TAU * k / 9.0 + z.randf() * 0.4
		var d := Vector3(cos(w), 0, sin(w))
		var l := r * z.randf_range(0.9, 1.35)
		var c := Color("6f9a45").lerp(Color("4f7d3c"), z.randf()).srgb_to_linear()
		wedel(b, FARN, [p, p + d * l * 0.35 + Vector3(0, r * 0.5, 0), p + d * l * 0.75 + Vector3(0, r * 0.55, 0), p + d * l + Vector3(0, r * 0.3, 0)], d.cross(Vector3.UP), l * 0.24, 0.25, c)


static func palmwedel(b: Bau, o: Vector3, z: RandomNumberGenerator) -> void:
	for k in 18:
		var w := TAU * k / 9.0 + z.randf() * 0.35
		var d := Vector3(cos(w), 0, sin(w))
		var steil := 0.0 if k < 9 else 0.55
		var weg := []
		for e in 6:
			var u := e / 5.0
			weg.append(o + d * (1.8 * u * (1.0 - steil * 0.3)) + Vector3(0, 0.62 * sin(u * 2.3) + steil * u - u * u * 0.85, 0))
		wedel(b, PALME, weg, d.cross(Vector3.UP), 0.42, 0.55, Color("6f9a4c").lerp(Color("54803f"), z.randf()).srgb_to_linear())
