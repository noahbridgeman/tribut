extends Node
## Treffen Mausklicks auch bei fester Auflösung? HOME=<leerer Ordner> Godot --resolution 1600x1000 --path . res://tests/klick.tscn

func _ready() -> void:
	get_window().unfocusable = true
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await main.bereit
	var gut := true
	for z: int in [720, 600, 0, -1]:
		main.schaerfe.stelle(z, false)
		main.menue.einstellungen(main.menue.haupt)
		for i in 5:
			await get_tree().process_frame
		for text: String in ["Fest 60", "Maximal"]:
			var b: Button = main.menue.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == text and x.is_visible_in_tree() and not x.is_queued_for_deletion())[0]
			var ort: Vector2 = get_window().get_final_transform() * b.get_global_transform_with_canvas() * (b.size * Vector2(0.9, 0.5))
			main.einst.zeilen = z
			for an in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = an
				e.position = ort
				e.global_position = ort
				Input.parse_input_event(e)
				await get_tree().process_frame
				await get_tree().process_frame
			var ok: bool = main.einst.fest60 == (text == "Fest 60")
			gut = gut and ok
			print("%d Zeilen, %s bei %s, Bild %s: %s" % [z, text, ort.round(), get_window().get_visible_rect().size, "trifft" if ok else "FALSCH"])
	print("OK" if gut else "FEHLER")
	main.beende()
