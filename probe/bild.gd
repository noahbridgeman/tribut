extends SceneTree
## Bild der Probestelle. Öffnet ein Fenster, also nur starten, wenn tribut zu ist und der Mac ruht.
## Godot --audio-driver Dummy --resolution 64x64 --path . -s probe/bild.gd -- <Datei>


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var v := SubViewport.new()
	v.size = Vector2i(1920, 1200)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	var szene := preload("res://probe/szene.gd")
	v.add_child(szene.new())
	v.add_child(preload("res://probe/licht.gd").new())
	var sicht := Sicht.new()
	v.add_child(sicht)
	sicht.make_current()
	sicht.arme.setze("hoplit", Color("3f7fd0"))
	preload("res://probe/statue.gd").ersetze(sicht.arme, "hoplit", szene.STUFE, "")
	szene.bemale(sicht)
	var s := Spieler.new(0)
	s.neu(Vector3.ZERO, 0.0)
	s.ruesten("luchs")
	RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	var zeiten := []
	for i in 60:
		sicht.zeige(s, 0.03, Vector2.ZERO)
		await process_frame
		if i > 30:
			zeiten.append(RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid()))
	zeiten.sort()
	print("Grafik %.1f ms bei 1920x1200, Aufrufe %d, Dreiecke %d" % [zeiten[zeiten.size() / 2], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	v.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.94)
	quit()
