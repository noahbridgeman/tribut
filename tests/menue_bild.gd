extends Node
## Bilder aller Menüs: Godot --path . tests/menue_bild.tscn -- <Ordner>

var _spiel: Node


func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	_spiel = load("res://main.tscn").instantiate()
	add_child(_spiel)
	await _spiel.bereit
	var m: Menue = _spiel.menue
	await _bild("haupt", 500)
	for f in ["figur", "gegen_bot", "online"]:
		m.call(f)
		await _bild(f, 50)
		if f == "figur":
			m.figurenwahl.emit(false)
	m.einstellungen(m.haupt)
	await _bild("einstellungen", 5)
	m.ende(true, "7 : 4", Spieler.new(0))
	await _bild("ende", 5)
	_spiel.beende()


func _bild(n: String, warten: int) -> void:
	for i in warten:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0] + "/m_%s.jpg" % n, 0.9)
