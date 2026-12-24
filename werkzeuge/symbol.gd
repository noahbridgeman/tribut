extends SceneTree
## Zeichnet das Programmsymbol neu: Godot --path . -s werkzeuge/symbol.gd


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	var v := SubViewport.new()
	v.size = Vector2i(1024, 1024)
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_8X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	# Roter Grund mit runden Ecken und etwas Rand, wie es auf dem Mac üblich ist
	var grund := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color("b2402b")
	s.set_corner_radius_all(185)
	s.corner_detail = 32
	s.border_color = Color("93301f")
	s.border_width_bottom = 14
	grund.add_theme_stylebox_override("panel", s)
	grund.position = Vector2(100, 100)
	grund.size = Vector2(824, 824)
	var hinten := CanvasLayer.new()
	hinten.layer = -10
	hinten.add_child(grund)
	v.add_child(hinten)
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_CANVAS
	w.environment.background_canvas_max_layer = -5
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color("ffe9d0")
	w.environment.ambient_light_energy = 0.38
	v.add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.7, 0.75, 0)
	l.light_energy = 0.62
	v.add_child(l)
	var f := Figur.new(Color("e0b02c"), false, true, "hoplit")
	f.rotation.y = PI + 0.55
	v.add_child(f)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 0.66
	c.position = Vector3(0, 1.79, 4)
	v.add_child(c)
	c.current = true
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var b := v.get_texture().get_image()
	b.convert(Image.FORMAT_RGBA8)
	# Außerhalb des Grundes durchsichtig
	for y in 1024:
		for x in 1024:
			var p := (Vector2(x + 0.5, y + 0.5) - Vector2(512, 512)).abs() - Vector2(227, 227)
			var d := Vector2(maxf(p.x, 0), maxf(p.y, 0)).length() - 185.0
			if d > -0.5:
				var q := b.get_pixel(x, y)
				q.a = clampf(0.5 - d, 0.0, 1.0)
				b.set_pixel(x, y, q)
	b.save_png("res://symbol.png")
	quit()
