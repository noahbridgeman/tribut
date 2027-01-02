extends SceneTree
## Rechnet die Schleife hinter der Downloadseite: das Weingut von oben, Weizen und Laub schwanken im Wind.
## godot --fixed-fps 20 --path . -s werkzeuge/seite_film.gd -- <Ordner> 1920 1200 4 96 -10,6.5,9,12,2.1,-4,52 96
## Danach: ffmpeg -framerate 20 -i <Ordner>/%04d.png -c:v libx264 -preset slow -crf 30 -pix_fmt yuv420p -movflags +faststart seite/weizen.mp4
## Das erste Bild ist zugleich das Standbild weizen.webp.


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()  # Ordner, Breite, Höhe, Vorlauf, Bilder, Blick (Ort, Ziel, Sichtfeld), Bilder je Umlauf
	var v := SubViewport.new()
	v.size = Vector2i(int(a[1]), int(a[2]))
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(v)
	Guete.stelle(Guete.VORLAGEN["ultra"][1].duplicate(), v)
	var c := Camera3D.new()
	c.near = 0.04
	c.far = 700.0
	v.add_child(c)
	v.add_child(Kartenbild.fuer(Karte.lade("weingut")))
	# Im Spiel steht das Laub still, nur für die Schleife bewegt es sich. t läuft einmal von 0 bis 1, dann passt das Ende an den Anfang.
	var m: ShaderMaterial = Neubild.werk("blatt")
	var sh := Shader.new()
	sh.code = m.shader.code.replace("void vertex() {", """uniform float t = 0.0;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = w.y > 1.93 ? min(w.y - 1.93, 1.3) : 0.4 * clamp(w.y, 0.0, 0.8);
	float u = TAU * t;
	float boe = 0.65 + 0.35 * sin(u - w.x * 0.16 - w.z * 0.1);
	float a = sin(2.0 * u - w.x * 0.5 - w.z * 0.32) + 0.35 * sin(5.0 * u - w.x * 1.9 + w.z * 1.3);
	VERTEX += vec3(a * 0.075, -0.012 * a * a, a * 0.04) * h * boe;
""")
	m.shader = sh
	var z := a[5].split_floats(",")
	c.position = Vector3(z[0], z[1], z[2])
	c.look_at(Vector3(z[3], z[4], z[5]))
	c.fov = z[6]
	c.make_current()
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for n in int(a[3]) + int(a[4]):
		m.set_shader_parameter("t", fposmod(float(n - int(a[3])) / float(a[6]), 1.0))
		await RenderingServer.frame_post_draw
		if n >= int(a[3]):
			v.get_texture().get_image().save_png("%s/%04d.png" % [a[0], n - int(a[3])])
		print(n)
	quit()
