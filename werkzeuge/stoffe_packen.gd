extends SceneTree
## Macht aus den Fotos von Poly Haven (CC0) die Oberflächen in grafik/stoffe.
## Godot --resolution 320x200 --path . -s werkzeuge/stoffe_packen.gd -- <Ordner mit den Fotos> [<Name> …]

## Name: [Foto, Kantenlänge, drehen, ausgleichen]
const ARTEN := {"ziegel": ["red_brick_03", 1024, false, 0.0], "quader": ["large_sandstone_blocks_01", 2048, false, 0.3], "bruchstein": ["old_sandstone_02", 1024, false, 0.0],
	"bretter": ["brown_planks_03", 1024, true, 0.0], "bohlen": ["dark_wooden_planks", 1024, false, 0.0], "fels": ["rock_face_03", 2048, false, 0.3], "pflaster": ["cobblestone_floor_04", 1024, false, 0.0],
	"strasse": ["rock_tile_floor", 1024, false, 0.0], "laub": ["forest_leaves_02", 1024, false, 0.3], "sand": ["coast_sand_01", 1024, false, 0.5], "schnee": ["snow_02", 1024, false, 0.6],
	"rinde": ["pine_bark", 1024, false, 0.4], "altputz": ["white_rough_plaster", 1024, false, 0.0], "wiese": ["leafy_grass", 1024, false, 0.5],
	"maser": ["brown_planks_03", 1024, false, 0.3], "rost": ["rusty_metal_02", 1024, false, 0.4]}


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var ordner := OS.get_cmdline_user_args()[0]
	var nur := OS.get_cmdline_user_args().slice(1)
	for n: String in nur if nur else PackedStringArray(ARTEN.keys()):
		var a: Array = ARTEN[n]
		var p := "%s/%s/%s_" % [ordner, a[0], a[0]]
		var b := {}
		for q: Array in [["farbe", "diff"], ["normale", "nor_gl"], ["arm", "arm"], ["hoehe", "disp"]]:
			for name_ in DirAccess.get_files_at("%s/%s" % [ordner, a[0]]):
				if name_.contains("_%s_" % q[1]) or (q[1] == "diff" and name_.contains("_diffuse_")):
					var i := Image.load_from_file("%s/%s/%s" % [ordner, a[0], name_])
					i.generate_mipmaps()
					b[q[0]] = ImageTexture.create_from_image(i)
		if b.size() < 4:
			print("FEHLT: ", n, b.keys(), p)
			continue
		var klein: Image = b["farbe"].get_image()
		klein.convert(Image.FORMAT_RGB8)
		klein.srgb_to_linear()
		klein.convert(Image.FORMAT_RGBF)
		klein.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
		var m := klein.get_pixel(0, 0)
		for gang in 2:
			(await _bild(a, gang, b, Vector3(m.r, m.g, m.b), n == "maser")).save_webp("res://grafik/stoffe/%s_%s.webp" % [n, "n" if gang else "f"], true, 0.82)
		print(n, " Mittel #", m.linear_to_srgb().to_html(false))
	quit()


func _bild(a: Array, gang: int, b: Dictionary, mittel: Vector3, streifen := false) -> Image:
	var v := SubViewport.new()
	v.size = Vector2i(a[1], a[1])
	v.disable_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var r := ColorRect.new()
	r.size = v.size
	var s := ShaderMaterial.new()
	s.shader = load("res://werkzeuge/stoffe_packen.gdshader")
	for k: String in b:
		s.set_shader_parameter(k, b[k])
	s.set_shader_parameter("gang", gang)
	s.set_shader_parameter("streifen", streifen)
	s.set_shader_parameter("drehen", a[2])
	s.set_shader_parameter("glaetten", a[3])
	s.set_shader_parameter("mittel", mittel)
	s.set_shader_parameter("sauber", 1.0 if a[0] == "snow_02" else 0.0)
	r.material = s
	v.add_child(r)
	for k in 3:
		await process_frame
	var i := v.get_texture().get_image()
	i.convert(Image.FORMAT_RGBA8)
	v.queue_free()
	return i
