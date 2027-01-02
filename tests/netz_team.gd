extends Node
## 2 gegen 2 online, von Bots an den Tasten gespielt. Aufruf siehe netz_team.sh.
## Mit „hostgeht“ (alle) geht der Gastgeber in Runde 2, die Gäste müssen heil im Menü landen.
## Mit „klettert“ schwingt sich dieser Spieler in jeder Runde durch ein Fenster der Toskana, die anderen müssen es sehen.
## Rollen: host, gast. Mit „geht“ verlässt dieser Gast die Partie in Runde 2, ein Bot muss übernehmen.

const FENSTER := Vector3(-14.8, 0.0, -7.9)

var main: Node3D
var rolle := ""
var gaeste := 3
var geht := false
var zu_viert := true
var host_geht := false
var klettert := false
var _geklettert := {}  # Nummer: so viele Bilder an einer Kante gesehen
var _t := 0.0
var ordner := ""
var _bot: Bot
var _zugeschaut := 0
var _partien := 0
var _fremd := {}  # Nummer: wie oft er gelaufen ist, damit niemand nur dasteht
var _ort := {}
var _zeichen := {}  # Nummer: so viele Zeichen kamen von ihm an
var _markiert := 0.0
var _boss := []  # was hier vom Boss zu sehen war, muss überall gleich sein
var _darf := []  # von wem Zeichen kommen müssen, von sonst niemandem


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	rolle = a[0]
	gaeste = int(a[1])
	host_geht = a.has("hostgeht")
	geht = a.has("geht") or host_geht and rolle == "host"
	klettert = a.has("klettert")
	zu_viert = not a.has("duell")
	ordner = OS.get_environment("BILDER")
	get_tree().create_timer(240.0).timeout.connect(func() -> void: _schluss(1, "Zeit abgelaufen, Phase %d Runde %d Punkte %s" % [main.duell.phase, main.duell.runde, main.duell.punkte]))
	main = load("res://main.tscn").instantiate()
	main.fernsteuerung = _lenke
	add_child(main)
	await main.bereit
	Netz.internet = false  # im selben Netz über die Adresse
	main.einst.name = a[2]
	main.einst.zu_viert = zu_viert
	main.einst.karte = OS.get_environment("KARTE") if OS.has_environment("KARTE") else "zelle"
	main.einst.bot = "mittel"
	main.einst.regeln.nimm(PackedInt32Array([int(OS.get_environment("MODUS")), 0, 2, 1, 1, 0, 1, 1, 1, 0]))
	Netz.verbunden.connect(func(_n: String) -> void:
		print("Start als Nummer %d, Plätze %s" % [main.ich, Netz.namen()])
		_darf = range(Netz.sitze.size()).filter(func(nr: int) -> bool: return nr != main.ich and Netz.mensch(nr) and (not zu_viert or nr % 2 == main.ich % 2))
		main.duell.phase_neu.connect(_phase))
	Netz.zeichen_da.connect(func(nr: int, _r: int, _o: Vector3) -> void: _zeichen[nr] = _zeichen.get(nr, 0) + 1)
	Netz.getrennt.connect(func(g: String) -> void:
		await get_tree().create_timer(1.0).timeout
		_schluss(0 if _partien == 2 or host_geht and main.menue.visible else 1, "getrennt: %s Phase %d, Runde %d, %.1f s" % [g, main.duell.phase, main.duell.runde, Time.get_ticks_msec() / 1000.0]))  # am Ende darf der Gastgeber zuerst gehen
	Netz.gegangen.connect(func(nr: int) -> void: print("gegangen: %d, Phase %d, Runde %d, %.1f s" % [nr, main.duell.phase, main.duell.runde, Time.get_ticks_msec() / 1000.0]))
	if rolle == "host":
		Netz.lobby_da.connect(func() -> void:
			var da: int = Netz.sitze.filter(func(s: Dictionary) -> bool: return not s.is_empty()).size()
			if Netz.groesse == 4 and da == gaeste + 1 and not Netz.laeuft:
				_knipse("lobby")
				await get_tree().create_timer(0.5).timeout
				if not Netz.laeuft:
					main.menue.los.emit())
		main.menue.eroeffnen.emit(false)
	else:
		main.menue.beitreten.emit("127.0.0.1")


func _phase(p: int) -> void:
	var d: Duell = main.duell
	if d.waehlt(main.ich):
		await get_tree().create_timer(1.4).timeout
		if d.belagerung():  # jeder etwas anderes, damit sich die Stufen unterscheiden
			main.wahl.versuche(main.ich / 2)
		else:
			main._waehle(range(3).filter(d.waehlbar)[0])
	if p == Duell.KAMPF and d.fuehrt and d.belagerung() and d.runde == 1 and OS.has_environment("WELLE"):
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			d.runde = int(OS.get_environment("WELLE")) - 1
			d._schaffe_welle())
	if p == Duell.COUNTDOWN and d.runde == 1:
		_boss = []
	if p == Duell.KAMPF:
		_t = 0.0
	if p == Duell.KAMPF and geht and d.runde == 2:
		await get_tree().create_timer(0.5).timeout
		main.menue.zum_menue.emit()
		_schluss(0, "geht")
	if p == Duell.ENDE:
		_partien += 1
		await get_tree().create_timer(0.8).timeout
		print("STAND %d %s Kills %s %s Stufen %s Boss %s" % [_partien, d.punkte, d.kills, d.spieler.map(func(s: Spieler) -> Array: return [s.kills, s.tode, s.flaggen]), d.spieler.map(func(s: Spieler) -> Array: return s.stufen), _boss])
		print("Werte der anderen: ", d.spieler.filter(func(s: Spieler) -> bool: return s.fern and s.dabei).map(func(s: Spieler) -> Array: return [s.schuesse, s.treffer, s.koepfe, roundi(s.schaden)]))
		if _partien == 2:
			await get_tree().create_timer(6.5).timeout
			_knipse("ende")
			await get_tree().create_timer(0.7).timeout
			var steht := range(main.duell.spieler.size()).filter(func(nr: int) -> bool: return nr != main.ich and main.duell.spieler[nr].dabei and nr < 4 and _fremd.get(nr, 0) < 20)
			var zeichen_gut: bool = _zeichen.keys().all(func(nr: int) -> bool: return nr in _darf) and (geht or _darf.all(func(nr: int) -> bool: return _zeichen.has(nr)))
			_schluss(0 if steht.is_empty() and main.menue.visible and zeichen_gut else 1, "Zeichen %s, zugeschaut %d Bilder, bewegt %s, geklettert %s" % [_zeichen, _zugeschaut, _fremd, _geklettert])
		else:
			await get_tree().create_timer(1.0).timeout
			main._revanche_wunsch()


func _process(_dt: float) -> void:
	if not is_instance_valid(main) or main.duell == null or main.modus != main.ONLINE:
		return
	var b: Spieler = main.duell.boss()
	if b:
		_boss = [main.duell.runde, b.boss, b.max_leben, b.waffe["schaden"], main._name(b.nr), main.figuren[b.nr] == main._bosse[b.boss]]
	_zugeschaut += int(main._zuschau >= 0)
	_t += _dt
	_markiert -= _dt
	if _markiert <= 0.0 and main.duell.phase == Duell.KAMPF:
		_markiert = 1.0
		main._markiere(main.duell.spieler[main.ich], false)
		main._markiere(main.duell.spieler[main.ich], true)
	for s: Spieler in main.duell.spieler:
		_geklettert[s.nr] = _geklettert.get(s.nr, 0) + int(s.klettert)
		if s.ort.distance_to(_ort.get(s.nr, Vector3.INF)) > 0.3:
			_ort[s.nr] = s.ort
			_fremd[s.nr] = _fremd.get(s.nr, 0) + 1
	if ordner and Engine.get_process_frames() % 60 == 0 and main.duell.phase == Duell.KAMPF:
		_knipse("%s_%04d%s" % [rolle, Engine.get_process_frames(), "_zu" if main._zuschau >= 0 else ""])


func _knipse(n: String) -> void:
	if ordner and DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_jpg(ordner + "/" + n + ".jpg", 0.9)


func _lenke(s: Spieler) -> void:
	if klettert and main.duell.phase == Duell.KAMPF and _t < 3.0 and s.lebt:
		if _t < 0.05 or s.ort.distance_to(FENSTER) > 6.0:
			s.neu(FENSTER, 0.0)
		s.lauf = Vector2(0, 1)
		s.yaw = 0.0
		s.will_springen = _t > 0.2 and _t < 0.4
		return
	if main.duell.belagerung() and main.duell.runde >= 3:  # sonst dauert es zu lange: ab hier wehrt sich niemand mehr
		s.lauf = Vector2.ZERO
		s.will_feuern = false
		return
	if _bot == null or _bot.d != main.duell:
		_bot = Bot.new(main.duell, main.ich, "mittel")
	_bot.denke(get_process_delta_time())


func _schluss(code: int, t: String) -> void:
	print(t)
	main.beende(code)
