extends Node
## Was kostet ein Bild in voller Bildschirmgröße? Rechnet unsichtbar in 3024 × 1898, das Fenster darf klein oder verdeckt sein.
## Godot --resolution 480x270 --path . res://tests/kosten.tscn -- [zerlege] [Karte …]
## Davor geht STUFE=<Vorlage der Grafik> und ZEILEN=<nur diese Auflösung>
## OHNE_REGEN=1 lässt den Regen weg, zum Vergleich

const GROESSE := Vector2i(3024, 1898)
var main: Node3D
var v := SubViewport.new()
var kamera := Camera3D.new()


func _ready() -> void:
	get_window().unfocusable = true
	var karten := Array(OS.get_cmdline_user_args())
	var zerlege := "zerlege" in karten
	karten.erase("zerlege")
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await main.bereit
	main.set_process(false)
	main.menue.hide()
	v.size = GROESSE
	v.world_3d = get_viewport().find_world_3d()
	Guete.stelle(Guete.VORLAGEN[OS.get_environment("STUFE") if OS.has_environment("STUFE") else "hoch"][1], v)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	v.add_child(kamera)
	kamera.fov = 73.0
	kamera.current = true
	RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	for id: String in karten if karten else Karte.alle():
		if id != main.karte.id:
			await main._lade_karte(id)
			main.menue.hide()
		if OS.has_environment("OHNE_REGEN"):
			for n in main.find_children("regen", "", true, false):
				n.hide()
			for s: String in ["matt", "putz", "boden"]:
				Neubild.werk(s).set_shader_parameter("nass", 0.0)
		var teile := []
		for z: int in [int(OS.get_environment("ZEILEN"))] if OS.has_environment("ZEILEN") else Schaerfe.WAHL.keys():
			_groesse(z)
			var schlimm := 0.0
			var summe := 0.0
			for i in 8:  # rundherum auf Augenhöhe von beiden Startseiten
				kamera.position = main.duell.spieler[i % 2].ort + Vector3(0, 1.6, 0)
				kamera.rotation = Vector3(-0.05, TAU * i / 8.0, 0)
				var g := _miss(8)
				schlimm = maxf(schlimm, g)
				summe += g / 8.0
			teile.append("%s: %4.1f / %4.1f" % [Schaerfe.WAHL[z], summe, schlimm])
			if OS.has_environment("BILD"):  # gleiche Stelle, für Vergleiche
				kamera.position = main.duell.spieler[0].ort + Vector3(0, 1.6, 0)
				kamera.rotation = Vector3(-0.05, main.duell.spieler[0].yaw, 0)
				_miss(4)
				v.get_texture().get_image().save_png("%s/%s_%d.png" % [OS.get_environment("BILD"), id, z])
		print("%-10s Grafik in ms, Mittel / schlimmste Richtung   %s" % [id, "   ".join(teile)])
		if zerlege:
			_groesse(Schaerfe.STANDARD)
			_zerlege()
	main.beende()


func _miss(n: int) -> float:
	kamera.force_update_transform()
	if OS.has_environment("OHNE"):  # Netze mit diesem Anfang im Namen weglassen, um ihre Kosten zu sehen
		for x: Node3D in main._bild.find_children(OS.get_environment("OHNE") + "*", "MeshInstance3D", true, false):
			x.visible = false
	var werte := []
	for i in n + 4:
		RenderingServer.force_draw(false)
		if i >= 4:
			werte.append(RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid()))
	werte.sort()
	return werte[werte.size() / 2]


func _groesse(z: int) -> void:
	v.size = GROESSE if z == 0 else Vector2i(roundi(float(GROESSE.x) * z / GROESSE.y), z)
	_miss(3)


func _zerlege() -> void:
	kamera.position = main.duell.spieler[0].ort + Vector3(0, 1.6, 0)
	kamera.rotation = Vector3(-0.05, TAU / 8.0, 0)
	var u: Environment = v.world_3d.environment
	var sonnen: Array = main.find_children("*", "DirectionalLight3D", true, false).filter(func(x: Light3D) -> bool: return x.is_visible_in_tree() and x.shadow_enabled)
	var zeig := func(n: String) -> void: print("  %-28s %5.2f" % [n, _miss(24)])
	zeig.call("alles in Full HD")
	v.msaa_3d = Viewport.MSAA_2X
	zeig.call("nur MSAA 2x")
	v.msaa_3d = Viewport.MSAA_4X
	u.ssao_enabled = false
	zeig.call("nur ohne SSAO")
	u.ssao_enabled = true
	u.glow_enabled = false
	zeig.call("nur ohne Glow")
	u.glow_enabled = true
	for x in sonnen: x.directional_shadow_blend_splits = false
	zeig.call("nur ohne Überblenden")
	for x in sonnen: x.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	zeig.call(" + 2 statt 4 Schattenstufen")
	for x in sonnen: x.shadow_enabled = false
	zeig.call("ohne Schatten")
	for x in sonnen:
		x.shadow_enabled = true
		x.directional_shadow_blend_splits = true
		x.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	zeig.call("Schatten 2048")
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	v.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	zeig.call("ohne Beleuchtung")
	v.debug_draw = Viewport.DEBUG_DRAW_DISABLED
	v.scaling_3d_scale = 0.25
	zeig.call("alles bei 25 %")
	v.scaling_3d_scale = 1.0
