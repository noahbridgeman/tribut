extends SceneTree
## Macht aus den Rundumbildern von Poly Haven (CC0) die Himmel in grafik/himmel und nennt den Ort der Sonne.
## Godot --resolution 320x200 --path . -s werkzeuge/himmel_packen.gd -- <Ordner mit den .hdr>

## Name: [Bild, Helligkeit des blauen Himmels nach dem Packen]
const ARTEN := {"tag": ["kloofendal_48d_partly_cloudy_puresky", 0.34], "abend": ["evening_road_01_puresky", 0.36], "klar": ["kloofendal_43d_clear_puresky", 0.34], "nacht": ["kloppenheim_02_puresky", 0.035]}


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	for n: String in ARTEN:
		var i := Image.load_from_file("%s/%s.hdr" % [OS.get_cmdline_user_args()[0], ARTEN[n][0]])
		i.convert(Image.FORMAT_RGBF)
		var k: Image = i.duplicate()
		k.resize(256, 128, Image.INTERPOLATE_TRILINEAR)
		var hell := []
		var beste := Vector3.ZERO
		for y in 62:
			for x in 256:
				var h := k.get_pixel(x, y).get_luminance()
				hell.append(h)
				if h > beste.z:
					beste = Vector3(x / 256.0, y / 128.0, h)
		hell.sort()
		var v := SubViewport.new()
		v.size = Vector2i(4096, 1024)
		v.disable_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(v)
		var r := ColorRect.new()
		r.size = v.size
		var m := ShaderMaterial.new()
		m.shader = load("res://werkzeuge/himmel_packen.gdshader")
		m.set_shader_parameter("bild", ImageTexture.create_from_image(i))
		m.set_shader_parameter("kraft", ARTEN[n][1] / hell[hell.size() / 2])
		r.material = m
		v.add_child(r)
		for q in 3:
			await process_frame
		var aus := v.get_texture().get_image()
		aus.convert(Image.FORMAT_RGB8)
		aus.save_webp("res://grafik/himmel/%s.webp" % n, true, 0.92)
		v.queue_free()
		print("%s Sonne bei u = %.3f, Höhe %.0f Grad" % [n, beste.x, 90.0 - beste.y * 180.0])
	quit()
