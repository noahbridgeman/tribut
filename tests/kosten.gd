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
				kamera.position = _platz(i)
				kamera.rotation = Vector3(-0.05, TAU * i / 8.0, 0)
				var g := _miss(8)
				schlimm = maxf(schlimm, g)
				summe += g / 8.0
			teile.append("%s: %4.1f / %4.1f" % [Schaerfe.WAHL[z], summe, schlimm])
			if OS.has_environment("BILD"):  # gleiche Stelle, für Vergleiche
				kamera.position = _platz(0)
				kamera.rotation = Vector3(-0.05, -PI / 2.0, 0)
				_miss(4)
				v.get_texture().get_image().save_png("%s/%s_%d.png" % [OS.get_environment("BILD"), id, z])
		print("%-10s Grafik in ms, Mittel / schlimmste Richtung   %s" % [id, "   ".join(teile)])
		if zerlege:
			_groesse(Schaerfe.STANDARD)
			_zerlege()
	main.beende()


## Augenhöhe an den Startplätzen dieser Karte, der Reihe nach und nicht gelost. Seite A schaut nach +x.
func _platz(i: int) -> Vector3:
	var p: Array = main.karte.starts[i % 2][(i / 2) % 3]
	return Vector3(p[0], (p[2] if p.size() > 2 else 0.0) + 1.6, p[1])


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


## Schaltet je eine Sache ab und danach wieder an. Die Zahl dahinter ist, was sie kostet.
func _zerlege() -> void:
	kamera.position = _platz(0)
	kamera.rotation = Vector3(-0.05, -PI / 2.0, 0)
	var u: Environment = v.world_3d.environment
	var sonnen: Array = main._bild.find_children("*", "DirectionalLight3D", true, false).filter(func(x: Light3D) -> bool: return x.shadow_enabled)
	var lampen: Array = main._bild.find_children("*", "OmniLight3D", true, false)
	var laub: Array = main._bild.find_children("*blatt*", "MeshInstance3D", true, false)
	var fein: Array = main._bild.find_children("blattfein*", "MeshInstance3D", true, false).filter(func(x: Node3D) -> bool: return x.visible)
	var fern: Array = main._bild.find_children("fern_*", "MeshInstance3D", true, false)
	var wetter: Array = main._bild.find_children("wetterleuchten", "", true, false) + main._bild.find_children("regen", "", true, false)
	var msaa := v.msaa_3d
	var s := Guete.wert("schatten")
	var groesse: int = [2048, 2048, 4096, 8192][s]
	var sichtbar := func(l: Array) -> Callable: return func(an: bool) -> void:
		for x: Node3D in l:
			x.visible = an
	var feld := func(n: String) -> Callable: return func(an: bool) -> void: u.set(n, an)
	var proben := [
		["Himmel", func(an: bool) -> void: u.background_mode = Environment.BG_SKY if an else Environment.BG_COLOR],
		["Lampen", sichtbar.call(lampen)], ["Blätter", sichtbar.call(laub)], ["feine Blätter", sichtbar.call(fein)], ["Ferne", sichtbar.call(fern)], ["Regen, Blitze", sichtbar.call(wetter)],
		["Schatten", func(an: bool) -> void:
			for x in sonnen: x.shadow_enabled = an],
		["Überblenden der Schatten", func(an: bool) -> void:
			for x in sonnen: x.directional_shadow_blend_splits = an],
		["weiche Sonne", func(an: bool) -> void:
			for x in sonnen: x.light_angular_distance = 0.5 if an else 0.0],
		["Filter der Schatten eine Stufe tiefer", func(an: bool) -> void: RenderingServer.directional_soft_shadow_filter_set_quality(mini(s, 2) + (1 if an else 0))],
		["Schattenbild halb so groß", func(an: bool) -> void: RenderingServer.directional_shadow_atlas_set_size(groesse if an else groesse / 2, s < 3)],
		["Lampen 30 % kürzer", func(an: bool) -> void:
			for x in lampen: x.omni_range *= 1.0 / 0.7 if an else 0.7],
		["jede zweite Lampe", func(an: bool) -> void:
			for i in range(0, lampen.size(), 2): lampen[i].visible = an],
		["Lampen winzig statt weg", func(an: bool) -> void:
			for x in lampen: x.omni_range *= 50.0 if an else 0.02],
		["Kanten (MSAA)", func(an: bool) -> void: v.msaa_3d = msaa if an else Viewport.MSAA_DISABLED],
		["Ecken (SSAO)", feld.call("ssao_enabled")], ["Streulicht (SSIL)", feld.call("ssil_enabled")],
		["Luft (Nebel im Raum)", feld.call("volumetric_fog_enabled")], ["Schein (Glow)", feld.call("glow_enabled")], ["Farbe angleichen", feld.call("adjustment_enabled")],
		["Oberflächen und Licht", func(an: bool) -> void: v.debug_draw = Viewport.DEBUG_DRAW_DISABLED if an else Viewport.DEBUG_DRAW_UNSHADED],
		["alle Bildpunkte (25 %)", func(an: bool) -> void: v.scaling_3d_scale = 1.0 if an else 0.25]]
	var an_war := {"Ecken (SSAO)": u.ssao_enabled, "Streulicht (SSIL)": u.ssil_enabled, "Luft (Nebel im Raum)": u.volumetric_fog_enabled, "Schein (Glow)": u.glow_enabled, "weiche Sonne": sonnen and sonnen[0].light_angular_distance > 0.0, "Überblenden der Schatten": sonnen and sonnen[0].directional_shadow_blend_splits}
	print("  alles an %.2f ms" % _miss(24))
	for p: Array in proben:
		if not an_war.get(p[0], true):
			continue
		var vor := _miss(16)  # jedes Mal neu, ein warmer Rechner wird langsamer
		p[1].call(false)
		var ohne := _miss(16)
		p[1].call(true)
		print("  %-26s %5.2f ms" % [p[0], vor - ohne])
	_miss(4)
