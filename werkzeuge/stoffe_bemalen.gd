extends SceneTree
## Malt aus den Oberflächen in <von> gemalte in <nach>: Godot --resolution 320x200 --path . -s werkzeuge/stoffe_bemalen.gd -- <von> <nach> [<Name> …]


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var arg := Array(OS.get_cmdline_user_args())
	var namen := arg.slice(2)
	if namen.is_empty():
		for f in DirAccess.get_files_at(arg[0]):
			if f.ends_with("_f.webp"):
				namen.append(f.trim_suffix("_f.webp"))
	for n: String in namen:
		var f := Image.load_from_file("%s/%s_f.webp" % [arg[0], n])
		var i := Image.load_from_file("%s/%s_n.webp" % [arg[0], n])
		f.generate_mipmaps()
		var r := f.get_width() / 1024.0 * 9.0
		var form := ImageTexture.create_from_image(f)
		var a := await _bild(f, 0, r, null)
		a = await _bild(a, 0, r * 0.6, null)
		a = await _bild(a, 1, r, form)
		a.save_webp("%s/%s_f.webp" % [arg[1], n], true, 0.85)
		(await _bild(i, 0, r * 0.7, null)).save_webp("%s/%s_n.webp" % [arg[1], n], true, 0.85)
		print(n)
	quit()


func _bild(b: Image, gang: int, radius: float, form: Texture2D) -> Image:
	var v := SubViewport.new()
	v.size = b.get_size()
	v.disable_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(v)
	var r := ColorRect.new()
	r.size = v.size
	var m := ShaderMaterial.new()
	m.shader = load("res://werkzeuge/stoffe_bemalen.gdshader")
	m.set_shader_parameter("gang", gang)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("bild", ImageTexture.create_from_image(b))
	m.set_shader_parameter("form", form)
	r.material = m
	v.add_child(r)
	for k in 3:
		await process_frame
	var aus := v.get_texture().get_image()
	aus.convert(Image.FORMAT_RGBA8)
	v.queue_free()
	return aus
