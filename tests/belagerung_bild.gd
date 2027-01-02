extends Node
## Bilder aus der Belagerung: Waffenwahl, Ansage der Welle, Kampf, Wahl danach und das Ende.
## Godot --resolution 1280x720 --path . --fixed-fps 60 res://tests/belagerung_bild.tscn -- <Ordner> [Karte] [Welle]

var main: Node3D
var _bot: Bot
var _ordner := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_ordner = a[0]
	main = load("res://main.tscn").instantiate()
	main.fernsteuerung = func(s: Spieler) -> void:
		if _bot == null or _bot.d != main.duell:
			_bot = Bot.new(main.duell, 0, "schwer")
		_bot.denke(get_process_delta_time())
		if main.duell.boss():
			s.will_zielen = false  # sonst verdeckt die Waffe ihn
		s.leben = 9999.0 if main.duell.phase == Duell.KAMPF else s.max_leben  # soll bis zum Bild stehen
	add_child(main)
	await main.bereit
	RenderingServer.render_loop_enabled = false  # nur mit --fixed-fps, sonst zählt die Zeit falsch
	main.menue.show()
	main.einst.karte = a[1] if a.size() > 1 else "rom"
	main.einst.regeln.modus = Regeln.BELAGERUNG
	main.menue.gegen_bot()
	await _bild("menue")
	main._starte(main.UEBUNG)
	var d: Duell = main.duell
	await _bis(func() -> bool: return main.waffenwahl.visible and main.waffenwahl._t > 0.5)
	await _bild("waffe")
	d.waehle_waffe(0, Werte.WAFFEN.keys().find("wolf" if a.size() > 2 and Belagerung.boss(int(a[2])) else "gams"))
	await _bis(func() -> bool: return d.phase == Duell.COUNTDOWN and d.uhr < 2.0)
	await _bild("ansage")
	d.runde = int(a[2]) - 1 if a.size() > 2 else 4
	d.spieler[0].stufen = [1, 2, 0]
	d.naechste_runde()
	if Belagerung.boss(d.runde):
		await _bis(func() -> bool: return d.phase == Duell.COUNTDOWN and d.uhr < 2.0)
		await _bild("boss_ansage")
		await _bis(func() -> bool:
			if d.boss():
				d.boss().leben = d.boss().max_leben * 0.7  # soll bis zum Bild stehen
			return d.boss() != null and d.spieler[0].anlegen < 0.1 and main.sicht.is_position_in_frustum(d.boss().brust()) and d.karte.frei(d.spieler[0].auge(), d.boss().brust()) and d.boss().ort.distance_to(d.spieler[0].ort) < 7.0)
		await _bild("boss")
	await _bis(func() -> bool: return d.phase == Duell.KAMPF and d.im_team(1).filter(func(s: Spieler) -> bool: return s.lebt and main.sicht.is_position_in_frustum(s.brust()) and d.karte.frei(d.spieler[0].auge(), s.brust()) and s.ort.distance_to(d.spieler[0].ort) < 14.0).size() >= 2)
	main.fernsteuerung = func(s: Spieler) -> void: s.leben = s.max_leben
	d.spieler[0].leben = d.spieler[0].max_leben
	await _bild("kampf")
	d.rest = 0
	for s in d.im_team(1):
		if s.lebt:
			d.zaehle_tod(s.nr, 0)
	await _bis(func() -> bool: return main.wahl._t > 1.5)
	await _bild("wahl")
	d.waehle(0, 0)
	await _bis(func() -> bool: return d.phase == Duell.KAMPF)
	d.zaehle_tod(0, 1)
	await _bis(func() -> bool: return main.menue.visible)
	await _bild("ende")
	get_tree().quit()


func _bis(f: Callable) -> void:
	for i in 60 * 60:
		if f.call():
			return
		await get_tree().process_frame
	print("nie erreicht")


func _bild(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_window().get_texture().get_image().save_jpg("%s/%s.jpg" % [_ordner, n], 0.9)
	RenderingServer.render_loop_enabled = false
