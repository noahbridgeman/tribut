extends SceneTree
## Rechnet je Karte ein Bild für die Kartenauswahl. Gestartet wird das über werkzeuge/kartenbilder.sh.
## Angaben: <Ordner> [Karte[@x,y,z,zielx,ziely,zielz,Sichtfeld] …], ohne Karten alle

const MASS := Vector2i(576, 360)  # 16:10 wie Kartenfeld, reicht im Vollbild auf dem MacBook
## Karte: [Ort, Ziel, Sichtfeld senkrecht]. Eine neue Karte braucht hier eine Zeile.
const BLICKE := {
	"rom": [Vector3(2, 3, 7), Vector3(-4, 5.4, -16), 66.0],
	"kolosseum": [Vector3(-20, 5.5, 8), Vector3(3, 6.5, -3), 62.0],
	"toskana": [Vector3(2, 6.5, -6), Vector3(-19.5, 3.2, -4.5), 45.0],
	"weingut": [Vector3(-14, 5, 8), Vector3(16, 3, -2), 56.0],
	"segelschiff": [Vector3(46, 21, 50), Vector3(0, 14, 0), 54.0],
	"neapolis": [Vector3(34, 13, 21), Vector3(2, 0, -1), 54.0],
	"steinbruch": [Vector3(-15.5, 6.8, 3.8), Vector3(6, 2, -3), 64.0],
	"werft": [Vector3(-31, 12.9, 9), Vector3(3, 2.9, -2), 50.0],
	"pantheon": [Vector3(17, 4, -1), Vector3(-5, 4, -1), 70.0],
	"thermen": [Vector3(-44, 16, 18), Vector3(2, 10, -6), 58.0],
	"hafen": [Vector3(-13, 8, 14), Vector3(5, 3, -8), 62.0],
	"zelle": [Vector3(2.5, 2.4, 0), Vector3(-12, 3, 0), 66.0],
	"wald": [Vector3(9.14, 5.55, 5.46), Vector3(-3.66, 2.86, -1.74), 60.0],
	"zug": [Vector3(14, 5, -3.5), Vector3(-4, 1, 1), 60.0],
	"schiff": [Vector3(-22, 9, 20), Vector3(1, 5, 0), 46.0],
	"bad": [Vector3(-9.5, 2.6, 5.5), Vector3(1, 2.2, -1), 64.0],
	"markt": [Vector3(-9, 2.6, 6), Vector3(0, 4, 0), 64.0],
	"hof": [Vector3(-10, 4.5, 13), Vector3(3, 2, -3), 62.0],
}


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var arg := OS.get_cmdline_user_args()
	var karten: Array = Array(arg.slice(1)) if arg.size() > 1 else Karte.alle()
	var v := SubViewport.new()
	v.size = MASS * 4  # viel größer rechnen und verkleinern, das glättet feine Kanten
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var werte: Dictionary = Guete.VORLAGEN["ultra"][1].duplicate()
	Guete.stelle(werte, v)
	var c := Camera3D.new()
	c.near = 0.04
	c.far = 700.0
	v.add_child(c)
	var bild: Kartenbild
	var da := ""
	var fehler := 0
	for i in karten.size():
		var id: String = karten[i].get_slice("@", 0)
		var name_ := id
		var blick: Array = BLICKE.get(id, [])
		if "@" in karten[i]:
			var teil: String = karten[i].get_slice("@", 1)
			if teil.begins_with("flug"):  # Stelle auf dem Kameraflug, 0 bis 1
				var t := float(teil.trim_prefix("flug")) * Flug.RUNDE
				blick = [Flug.ort(id, t), Flug.von(id)[1], Flug.von(id)[2]]
				teil = ""
			var z: PackedFloat64Array = teil.split_floats(",")
			if teil:
				blick = [Vector3(z[0], z[1], z[2]), Vector3(z[3], z[4], z[5]), z[6]]
			name_ = "%s_%d" % [id, i]
		if not id in Karte.alle() or blick.is_empty():
			printerr("Kein Blickwinkel für ", id)
			fehler += 1
			continue
		if id != da:
			if bild:
				bild.queue_free()
				await process_frame
			bild = Kartenbild.fuer(Karte.lade(id))
			v.add_child(bild)
			da = id
		c.position = blick[0]
		c.look_at(blick[1])
		c.fov = blick[2]
		c.make_current()
		for n in 24:  # Schatten, Licht und Rauch brauchen ein paar Bilder
			await process_frame
			RenderingServer.force_draw(false)  # macOS zeichnet verdeckte Fenster nicht
		var b := v.get_texture().get_image()
		b.convert(Image.FORMAT_RGB8)
		b.resize(MASS.x, MASS.y, Image.INTERPOLATE_LANCZOS)
		var ziel := "%s/%s.webp" % [arg[0], name_]
		if b.save_webp(ziel, true, 0.88) != OK:
			fehler += 1
		print("%-14s %d KB" % [name_, FileAccess.get_file_as_bytes(ziel).size() / 1024])
	quit(mini(fehler, 1))
