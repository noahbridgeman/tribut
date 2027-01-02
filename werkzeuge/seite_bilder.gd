extends SceneTree
## Legt die Knöpfe der Downloadseite aus denselben Steinen wie im Menü und stellt Band, Wand und Titel dazu.
## Nur nötig, wenn sich ein Wort oder das Mosaik ändert. Braucht ein Bild, also nicht --headless:
## godot --path . -s werkzeuge/seite_bilder.gd -- seite

const PUNKTE := 3034.0 / 238.0 / Mosaik.STEIN  # so fein wie die Schriftblätter
const KNOEPFE := {"mac": "Mac laden", "windows": "Windows laden"}
const HOCH := 13  # Steine


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	var ziel: String = OS.get_cmdline_user_args()[0]
	for datei: String in KNOEPFE:
		var t: String = KNOEPFE[datei]
		var n := Steinwort.RAND + Mosaik.breite(t, "klein") + 6
		for an: bool in [false, true]:
			await _bild(ziel.path_join(datei + ("_an" if an else "") + ".webp"), Vector2(n, HOCH) * Mosaik.STEIN, func(c: CanvasItem) -> void:
				Mosaik.tafel(c, Vector2.ZERO, n, t, "klein", Steinwort.RAND, Mosaik.GEWAEHLT if an else Color.WHITE))
	await _bild(ziel.path_join("reihe.webp"), Vector2(40, 1) * Mosaik.STEIN, func(c: CanvasItem) -> void:
		Mosaik.reihe(c, Vector2.ZERO, 40 * Mosaik.STEIN, Mosaik.TERRAKOTTA))
	# Der Titel heißt auf der Seite anders: Unter tribun.webp haben Browser noch das alte Bild gespeichert. Ändert sich ein Bild, in index.html die Zahl hinter dem „?“ erhöhen
	var bilder := {"band": "band", "band_quer": "band_quer", "wand": "wand", "tribun": "titel"}
	for name_: String in bilder:
		DirAccess.copy_absolute("res://oberflaeche/mosaik/%s.webp" % name_, ziel.path_join(bilder[name_] + ".webp"))
	quit()


func _bild(datei: String, gross: Vector2, zeichne: Callable) -> void:
	var v := SubViewport.new()
	v.size = Vector2i((gross * PUNKTE).round())
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	v.canvas_transform = Transform2D(0.0, Vector2(PUNKTE, PUNKTE), 0.0, Vector2.ZERO)
	var c := Control.new()
	Mosaik.fein(c)
	v.add_child(c)
	c.draw.connect(zeichne.bind(c))
	for i in 3:
		await process_frame
	RenderingServer.force_draw(false)
	var b := v.get_texture().get_image()
	b.save_webp(datei, true, 0.88)
	print("%-16s %s" % [datei.get_file(), b.get_size()])
	v.queue_free()
