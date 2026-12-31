extends SceneTree
## Regen: Das Höhenbild kennt jedes Dach, auch schräge Kästen. Godot --headless --path . -s tests/test_regen.gd


func _init() -> void:
	var k := Karte.lade("werft")
	var t := Time.get_ticks_msec()
	var r: Node3D = load("res://grafik/regen.gd").new(k, Vector2.ONE)
	t = Time.get_ticks_msec() - t
	var bild: Image = r.dach.get_image()
	var falsch := 0
	var zahl := 0
	for z in range(0, bild.get_height(), 2):
		for x in range(0, bild.get_width(), 2):
			var o := Vector3(r.lage.x + (x + 0.5) * r.ZELLE, 30.0, r.lage.y + (z + 0.5) * r.ZELLE)
			var h := 30.0 - float(k.strahl(o, Vector3.DOWN, 40.0)["t"])
			zahl += 1
			if absf(h - bild.get_pixel(x, z).r) > 0.02:
				falsch += 1
	r.free()
	print("%d von %d Stellen falsch, Höhenbild in %d ms" % [falsch, zahl, t])
	print("OK" if falsch * 200 < zahl else "FEHLER")  # an Kanten darf es um eine Zelle abweichen
	quit(0 if falsch * 200 < zahl else 1)
