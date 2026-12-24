extends Node
## Was kostet ein Bild in voller Bildschirmgröße? Rechnet unsichtbar in 3024 × 1898, das Fenster darf klein oder verdeckt sein.
## Godot --resolution 480x270 --path . res://tests/kosten.tscn -- [zerlege] [Karte …]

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
	main.schaerfe.fest = true
	main.set_process(false)
	main.menue.hide()
	v.size = GROESSE
	v.world_3d = get_viewport().find_world_3d()
	v.msaa_3d = get_viewport().msaa_3d
	v.positional_shadow_atlas_size = get_viewport().positional_shadow_atlas_size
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
		var teile := []
		for st in [0, 2, 3, 5]:
			v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if st == 0 else main.schaerfe._bild.scaling_3d_mode
			v.scaling_3d_scale = Schaerfe.STUFEN[st]
			var schlimm := 0.0
			var summe := 0.0
			for i in 8:  # rundherum auf Augenhöhe von beiden Startseiten
				var start: Vector3 = main.duell.spieler[i % 2].ort
				kamera.position = start + Vector3(0, 1.6, 0)
				kamera.rotation = Vector3(-0.05, TAU * i / 8.0, 0)
				var g := _miss(8)
				schlimm = maxf(schlimm, g)
				summe += g / 8.0
			teile.append("%d %%: %4.1f / %4.1f" % [Schaerfe.STUFEN[st] * 100, summe, schlimm])
		print("%-10s Grafik in ms, Mittel / schlimmste Richtung   %s" % [id, "   ".join(teile)])
		if OS.has_environment("BILD"):  # gleiche Stelle, für Vergleiche
			for st in [0, 3]:
				v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if st == 0 else main.schaerfe._bild.scaling_3d_mode
				v.scaling_3d_scale = Schaerfe.STUFEN[st]
				kamera.position = main.duell.spieler[0].ort + Vector3(0, 1.6, 0)
				kamera.rotation = Vector3(-0.05, main.duell.spieler[0].yaw, 0)
				_miss(4)
				v.get_texture().get_image().save_png("%s/%s_%d.png" % [OS.get_environment("BILD"), id, st])
		_regle(id)
		if zerlege:
			v.scaling_3d_scale = 1.0
			v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			_zerlege()
	main.beende()


func _miss(n: int) -> float:
	kamera.force_update_transform()
	var werte := []
	for i in n + 4:
		RenderingServer.force_draw(false)
		if i >= 4:
			werte.append(RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid()))
	werte.sort()
	return werte[werte.size() / 2]


## Lässt den Regler mit echten Messwerten laufen, einmal normal und einmal mit halber Grafikkraft wie im Stromsparmodus.
func _regle(id: String) -> void:
	var r := Schaerfe.new()
	v.add_child(r)  # regelt dieses Bild
	r.fest = true
	var aus := []
	for bremse: float in [1.0, 2.0]:
		r.setze(0)
		v.scaling_3d_scale = 1.0
		r.ziel = 120.0 if bremse == 1.0 else 60.0
		r.im_kampf = false
		var wechsel := 0
		var laengster := 0.0
		var g := 0.0
		for i in 14:
			kamera.rotation.y = TAU * i / 8.0
			g = _miss(4) * bremse
			var alt := r.stufe
			r.bewerte(ceilf(g / 1000.0 * 120.0) / 120.0 * 1000.0, g)
			if r.stufe != alt:
				wechsel += 1
				var t := Time.get_ticks_usec()
				RenderingServer.force_draw(false)
				laengster = maxf(laengster, (Time.get_ticks_usec() - t) / 1000.0)
		aus.append("%s: Ziel %.0f bei %d %%, %.1f ms, %d Wechsel, Bild danach %.1f ms" % ["normal" if bremse == 1.0 else "halbe Kraft", r.ziel, Schaerfe.STUFEN[r.stufe] * 100, g, wechsel, laengster])
	print("  Regler  ", "   ".join(aus))
	r.queue_free()
	v.scaling_3d_scale = 1.0


func _zerlege() -> void:
	kamera.position = Vector3(-12, 1.7, 3)
	kamera.look_at(Vector3(4, 1.2, 0))
	var u: Environment = v.world_3d.environment
	var sonnen: Array = main.find_children("*", "DirectionalLight3D", true, false).filter(func(x: Light3D) -> bool: return x.is_visible_in_tree() and x.shadow_enabled)
	print("  alles                       %5.1f" % _miss(20))
	v.msaa_3d = Viewport.MSAA_2X
	print("  nur MSAA 2x                 %5.1f" % _miss(20))
	v.msaa_3d = Viewport.MSAA_4X
	u.ssao_enabled = false
	print("  nur ohne SSAO               %5.1f" % _miss(20))
	u.ssao_enabled = true
	u.glow_enabled = false
	print("  nur ohne Glow               %5.1f" % _miss(20))
	u.glow_enabled = true
	for x in sonnen: x.light_angular_distance = 0.0
	print("  Schatten ohne Halbschatten  %5.1f" % _miss(20))
	for x in sonnen: x.directional_shadow_blend_splits = false
	print("   + ohne Überblenden         %5.1f" % _miss(20))
	for x in sonnen: x.shadow_enabled = false
	print("  ohne Schatten               %5.1f" % _miss(20))
	for x in sonnen:
		x.shadow_enabled = true
		x.light_angular_distance = 0.6
		x.directional_shadow_blend_splits = true
	v.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	print("  ohne Beleuchtung            %5.1f" % _miss(20))
	v.debug_draw = Viewport.DEBUG_DRAW_DISABLED
