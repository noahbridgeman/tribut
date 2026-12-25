extends SceneTree
## Malt die Oberflächen in grafik/stoffe neu: Godot --resolution 320x200 --path . -s werkzeuge/stoffe_malen.gd [-- <Name> …]
## <Name>_f.webp: Farbe und Höhe, <Name>_n.webp: Normale (xy), Rauheit, Verdeckung

## Name: [Art, Kantenlänge, Tiefe der Normalen]
const ARTEN := {"travertin": [0, 1024, 5.0], "marmor": [1, 1024, 3.0], "ton": [2, 1024, 4.0], "putz": [3, 1024, 5.0], "holz": [4, 1024, 4.0],
	"metall": [6, 1024, 3.0], "tuch": [10, 1024, 3.0], "platten": [11, 2048, 7.0]}


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var namen := Array(OS.get_cmdline_user_args())
	for n: String in namen if namen else ARTEN.keys():
		var a: Array = ARTEN[n]
		var f := await _bild(a, 0, null)
		var i := await _bild(a, 1, ImageTexture.create_from_image(f))
		f.save_webp("res://grafik/stoffe/%s_f.webp" % n, true, 0.85)
		i.save_webp("res://grafik/stoffe/%s_n.webp" % n, true, 0.85)
		print(n)
	quit()


func _bild(a: Array, gang: int, vor: Texture2D) -> Image:
	var v := SubViewport.new()
	v.size = Vector2i(a[1], a[1])
	v.disable_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var r := ColorRect.new()
	r.size = v.size
	var m := ShaderMaterial.new()
	m.shader = load("res://werkzeuge/stoffe_malen.gdshader")
	m.set_shader_parameter("art", a[0])
	m.set_shader_parameter("gang", gang)
	m.set_shader_parameter("tiefe", a[2])
	m.set_shader_parameter("vor", vor)
	r.material = m
	v.add_child(r)
	for k in 3:
		await process_frame
	var b := v.get_texture().get_image()
	b.convert(Image.FORMAT_RGBA8)
	v.queue_free()
	return b
