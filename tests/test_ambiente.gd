extends SceneTree
## Umgebungsgeräusche: Alle Klänge sind da, Schleifen laufen endlos, und die Mischung ist auf jeder Karte
## hörbar, aber dezent. Sind Schritte eines Gegners zu hören, tritt sie zurück. Dazu Einblenden, Kartenwechsel und Ausblenden.

const HOECHSTENS := -33.0  # Schleifen einer Karte zusammen in dB
const MINDESTENS := -42.0  # 1.4.0 lag bei -46 bis -51, das war im Spiel nicht zu hören
const KLANG := -26.0  # so laut schneidet werkzeuge/klang/ambiente.py jede Datei

var _fehler := 0


func _pruefe(ok: bool, was: String) -> void:
	if not ok:
		_fehler += 1
		print("FEHLER: ", was)


func _initialize() -> void:
	await process_frame
	var ton := root.get_node("Ton")
	var um: Ambiente = ton.ambiente
	for id: String in Karte.angebot():
		_pruefe(um.karten.has(id), "%s hat keine Umgebung" % id)
	for id: String in um.karten:
		_pruefe(Karte.alle().has(id), "Karte %s gibt es nicht" % id)
		var karte: Dictionary = um.karten[id]
		var summe := 0.0
		for n: String in karte["schleifen"]:
			_pruefe(ResourceLoader.exists("res://klang/ambiente/%s.ogg" % n) and Ambiente.klang(n).loop, "%s: Schleife %s" % [id, n])
			summe += db_to_linear(2.0 * (KLANG + float(karte["schleifen"][n])))
		_pruefe(linear_to_db(sqrt(summe)) >= MINDESTENS, "%s ist zu leise: %.1f dB" % [id, linear_to_db(sqrt(summe))])
		_pruefe(linear_to_db(sqrt(summe)) <= HOECHSTENS, "%s ist zu laut: %.1f dB" % [id, linear_to_db(sqrt(summe))])
		if karte.has("einzeln"):
			var e: Dictionary = karte["einzeln"]
			for n: String in e["namen"]:
				_pruefe(ResourceLoader.exists("res://klang/ambiente/%s.ogg" % n) and not Ambiente.klang(n).loop, "%s: Klang %s" % [id, n])
			_pruefe(e["pause"][0] >= 15 and e["pause"][1] > e["pause"][0], "%s: zu dicht" % id)
			_pruefe(KLANG + float(e["laut"]) <= -30.0, "%s: einzelne Klänge zu laut" % id)
	um.spiele("hafen")
	var erste := um._szene
	um.spiele("hafen")
	_pruefe(um._szene == erste, "dieselbe Karte fängt neu an")
	_pruefe(_laufende(um) == 2, "Hafen: %d laufen" % _laufende(um))
	um.spiele("wald")
	await create_timer(1.3).timeout
	_pruefe(not is_instance_valid(erste) and _laufende(um) == 3, "Wechsel: %d laufen" % _laufende(um))
	um.spiele("werft", true)
	_pruefe(um._szene.get_child_count() == um.karten["werft"]["schleifen"].size() + 1, "Werft: kein Regen")
	um.spiele("gibtsnicht")
	await create_timer(1.3).timeout
	_pruefe(um.get_child_count() == 0, "Karte ohne Eintrag bleibt nicht still")
	um.spiele("rom")
	var ohr := Camera3D.new()
	root.add_child(ohr)
	ohr.make_current()
	var mit := AudioEffectCapture.new()
	mit.buffer_length = 3.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(Ambiente.BUS), mit)
	await create_timer(3.2).timeout
	var ruhig := await _laut(mit, ton, false)
	var schritte := await _laut(mit, ton, true)
	_pruefe(ruhig > -45.0, "nicht zu hören: %.1f dB" % ruhig)
	_pruefe(schritte < ruhig - 3.0, "tritt vor Schritten nicht zurück: %.1f statt %.1f dB" % [schritte, ruhig])
	um.spiele("kolosseum")
	um.lautstaerke(0.0)
	_pruefe(AudioServer.is_bus_mute(AudioServer.get_bus_index(Ambiente.BUS)), "0 % ist nicht still")
	ton.beende()
	_pruefe(_laufende(um) == 0, "nach dem Beenden läuft noch etwas")
	print("Umgebung: %d Karten, %d Fehler" % [um.karten.size(), _fehler])
	await create_timer(0.25).timeout
	quit(1 if _fehler else 0)


## Gemessene Lautstärke der Umgebung in dB, mit oder ohne Schritte eines Gegners in 15 m
func _laut(mit: AudioEffectCapture, ton: Node, schritte: bool) -> float:
	mit.clear_buffer()
	for i in 5:
		if schritte:
			ton.spiele("schritt_stein", 0.9, Vector3(-15, 0, 0))
		await create_timer(0.36).timeout
	var s := 0.0
	var b := mit.get_buffer(mit.get_frames_available())
	for v in b:
		s += v.length_squared() / 2.0
	return linear_to_db(sqrt(s / maxf(1.0, b.size())) + 1e-9)


func _laufende(um: Node) -> int:
	return um.find_children("*", "AudioStreamPlayer", true, false).filter(func(a: AudioStreamPlayer) -> bool: return a.playing).size()
