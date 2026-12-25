extends SceneTree
## Malt grafik/stoffe/blaetter.webp: acht Büschel in 4 × 2 Feldern, Helligkeit um Grau 0,5, Deckung im Alpha.
## Godot --resolution 320x200 --path . -s werkzeuge/blaetter_malen.gd

const F := 1024.0  # Feld beim Malen, gespeichert wird die Hälfte


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var v := SubViewport.new()
	v.size = Vector2i(int(F) * 4, int(F) * 2)
	v.disable_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var m := Maler.new()
	v.add_child(m)
	for k in 3:
		await process_frame
	var i := v.get_texture().get_image()
	i.convert(Image.FORMAT_RGBA8)
	i.resize(int(F) * 2, int(F), Image.INTERPOLATE_LANCZOS)
	i.save_webp("res://grafik/stoffe/blaetter.webp", true, 0.9)
	quit()


class Maler extends Node2D:
	var z := RandomNumberGenerator.new()

	func _draw() -> void:
		z.seed = 5
		var f := [_efeu, _laub, _tanne, _zypresse, _pinie, _gras, _palme, _farn]
		for i in 8:
			draw_set_transform(Vector2(i % 4, i / 4) * F)
			(f[i] as Callable).call()

	func _ton(h: float) -> Color:  # leicht ins Gelbe, wenn hell
		return Color(clampf(h * 1.06, 0, 1), clampf(h, 0, 1), clampf(h * 0.86, 0, 1))

	## Blatt mit heller und dunkler Hälfte. form: [[Länge 0–1, halbe Breite], …]
	func _blatt(p: Vector2, w: float, l: float, form: Array, h: float) -> void:
		var x := Vector2.from_angle(w)
		var y := x.orthogonal()
		for s: float in [-1.0, 1.0]:
			var q := PackedVector2Array([p])
			for e: Array in form:
				q.append(p + x * l * e[0] + y * l * e[1] * s)
			q.append(p + x * l)
			if Geometry2D.triangulate_polygon(q):
				draw_colored_polygon(q, _ton(h * (1.1 if s > 0.0 else 0.88)))
		draw_line(p, p + x * l * 0.93, _ton(h * 1.35), maxf(1.5, l * 0.022), true)

	func _efeu() -> void:
		var form := [[-0.16, 0.2], [0.02, 0.5], [0.24, 0.3], [0.5, 0.44], [0.62, 0.2]]
		var liste := []
		for k in 26:
			var r := sqrt(z.randf()) * 0.31
			liste.append(Vector2(0.5, 0.47) * F + Vector2.from_angle(z.randf() * TAU) * r * F)
		for k in liste.size():
			var tief := k / 26.0
			if k < 7:
				draw_line(liste[k], Vector2(0.5, 0.1) * F, _ton(0.3), 5.0, true)
			_blatt(liste[k] - Vector2(0, 30), PI / 2 + z.randf_range(-0.9, 0.9), z.randf_range(150, 235), form, lerpf(0.3, 0.6, tief))

	func _laub() -> void:
		var form := [[0.12, 0.13], [0.3, 0.27], [0.5, 0.3], [0.72, 0.2], [0.88, 0.09]]
		for k in 9:
			var w := TAU * k / 9.0 + z.randf() * 0.4
			draw_line(Vector2.ONE * F * 0.5, Vector2.ONE * F * 0.5 + Vector2.from_angle(w) * F * 0.36, _ton(0.25), 7.0, true)
		for k in 230:
			var tief := k / 230.0
			var w := z.randf() * TAU
			var r := sqrt(z.randf()) * (0.4 + 0.05 * sin(w * 5.0))
			var p := Vector2.ONE * F * 0.5 + Vector2.from_angle(w) * r * F * 0.88
			_blatt(p, w + z.randf_range(-1.1, 1.1), z.randf_range(72, 118), form, lerpf(0.27, 0.62, tief) * z.randf_range(0.88, 1.12))

	func _nadeln(a: Vector2, b: Vector2, n: int, l: float, h: float) -> void:
		var x := (b - a).normalized()
		draw_line(a, b, _ton(h * 0.7), 6.0, true)
		for k in n:
			var u := (k + z.randf()) / n
			for s: float in [-1.0, 1.0]:
				var d := x.rotated(s * z.randf_range(0.55, 1.05))
				var p := a.lerp(b, u)
				draw_line(p, p + d * l * (1.0 - 0.45 * u) * z.randf_range(0.75, 1.1), _ton(h * z.randf_range(0.75, 1.3)), 6.5, true)

	func _tanne() -> void:
		var m := F * 0.5
		for lage in 2:
			for k in 15:
				var u := (k + 0.5 * lage) / 15.0
				var l := F * 0.43 * (1.0 - u * 0.78) * (0.55 + minf(1.0, u * 5.0) * 0.45)
				for s: float in [-1.0, 1.0]:
					var a := Vector2(F * (0.01 + 0.86 * u), m)
					_nadeln(a, a + Vector2.from_angle(s * z.randf_range(0.85, 1.05)) * l, 26, 46.0, 0.34 + 0.18 * lage)
		_nadeln(Vector2(0, m), Vector2(F * 0.95, m), 60, 52.0, 0.55)

	func _zypresse() -> void:
		for k in 620:
			var t := k / 620.0
			var u := z.randf()
			var breit := 0.4 * sin(PI * pow(1.0 - u, 0.75)) + 0.05
			var p := Vector2(0.5 + z.randf_range(-1.0, 1.0) * breit, 0.98 - u * 0.86) * F
			var w := -PI / 2 + z.randf_range(-0.4, 0.4) + (p.x / F - 0.5) * 0.9
			_blatt(p, w, z.randf_range(60, 125), [[0.2, 0.09], [0.55, 0.11]], lerpf(0.22, 0.62, t) * z.randf_range(0.85, 1.15))

	func _pinie() -> void:
		for k in 46:
			var t := k / 46.0
			var w := z.randf() * TAU
			var c := Vector2.ONE * F * 0.5 + Vector2.from_angle(w) * sqrt(z.randf()) * F * 0.35
			for e in 34:
				var d := Vector2.from_angle(TAU * e / 34.0 + z.randf() * 0.2)
				draw_line(c, c + d * z.randf_range(80, 138), _ton(lerpf(0.26, 0.6, t) * z.randf_range(0.8, 1.25)), 5.5, true)

	func _gras() -> void:
		for k in 54:
			var t := k / 54.0
			var x := F * z.randf_range(0.2, 0.8)
			var l := F * z.randf_range(0.4, 0.95)
			var bieg := (x / F - 0.5) * 0.9 + z.randf_range(-0.3, 0.3)
			var b := z.randf_range(9, 16)
			var vor := Vector2(x, F)
			var h := lerpf(0.3, 0.62, t)
			for e in range(1, 9):
				var u := e / 8.0
				var p := Vector2(clampf(x + bieg * l * u * u, 20, F - 20), F - l * u * (1.0 - 0.12 * absf(bieg) * u))
				var b0 := b * (1.0 - (u - 0.125) * 0.95)
				var b1 := b * (1.0 - u * 0.95)
				draw_colored_polygon(PackedVector2Array([vor - Vector2(b0, 0), vor + Vector2(b0, 0), p + Vector2(b1, 0), p - Vector2(b1, 0)]), _ton(h * (0.55 + 0.6 * u)))
				vor = p

	func _palme() -> void:
		var m := F * 0.5
		for k in 44:
			var u := k / 44.0
			var l := F * 0.47 * sin(PI * clampf(0.16 + u * 0.84, 0, 1)) + 30.0
			for s: float in [-1.0, 1.0]:
				_blatt(Vector2(F * (0.01 + u * 0.93), m), s * z.randf_range(0.95, 1.1), l * 1.12, [[0.15, 0.035], [0.5, 0.045]], z.randf_range(0.36, 0.6))
		draw_line(Vector2(0, m), Vector2(F * 0.98, m), _ton(0.62), 12.0, true)

	func _farn() -> void:
		var m := F * 0.5
		for k in 24:
			var u := k / 24.0
			var l := F * 0.44 * sin(PI * clampf(0.3 + u * 0.7, 0, 1)) + 14.0
			for s: float in [-1.0, 1.0]:
				var a := Vector2(F * (0.02 + u * 0.93), m)
				var d := Vector2.from_angle(s * 1.2)
				var h := z.randf_range(0.36, 0.56)
				for e in 11:
					var v := e / 11.0
					for q: float in [-1.0, 1.0]:
						_blatt(a + d * l * v, d.angle() + q * 0.95, (1.0 - v * 0.8) * 50.0 + 10.0, [[0.3, 0.24], [0.7, 0.2]], h)
				draw_line(a, a + d * l, _ton(h * 1.2), 4.0, true)
		draw_line(Vector2(0, m), Vector2(F * 0.97, m), _ton(0.42), 9.0, true)
