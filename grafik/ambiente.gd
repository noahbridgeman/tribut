class_name Ambiente
extends Node
## Leise Umgebung je Karte: Schleifen aus klang/ambiente/, dazu selten ein einzelner Klang wie ferner Donner.
## daten/ambiente.json nennt je Karte die Klänge und ihre Lautstärke in dB. Karten ohne Eintrag bleiben still.
## Sie liegt weit unter den Schritten der Gegner, das prüft tests/test_ambiente.gd.

const BUS := &"Ambiente"
const STILL := -70.0
const REGEN := -28.0

var karten: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://daten/ambiente.json"))
var _karte := ""
var _szene: Node


func _init() -> void:
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)


func lautstaerke(v: float) -> void:
	var bus := AudioServer.get_bus_index(BUS)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(bus, v <= 0.001)


static func klang(n: String) -> AudioStream:
	return load("res://klang/ambiente/%s.ogg" % n)


## Blendet die Umgebung der Karte ein. Läuft sie schon, bleibt alles, wie es ist.
## regnet: ob auf der Karte Regen zu sehen ist. Nur dann klingt er auch.
func spiele(karte: String, regnet := false) -> void:
	if karte == _karte:
		return
	aus()
	_karte = karte
	if not karten.has(karte):
		return
	_szene = Node.new()
	add_child(_szene)
	var t := _szene.create_tween().set_parallel()
	var schleifen: Dictionary = karten[karte]["schleifen"].duplicate()
	if regnet:
		schleifen["regen"] = REGEN
	for n: String in schleifen:
		var a := _spieler(klang(n), STILL)
		a.play(randf() * a.stream.get_length())
		t.tween_property(a, "volume_db", float(schleifen[n]), 3.0).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if karten[karte].has("einzeln"):
		_einzeln(karten[karte]["einzeln"])


func aus() -> void:
	_karte = ""
	if not _szene:
		return
	var alt := _szene
	_szene = null
	var t := alt.create_tween().set_parallel()
	for a in alt.get_children():
		if a is AudioStreamPlayer:
			t.tween_property(a, "volume_db", STILL, 1.0)
		else:
			a.queue_free()
	t.chain().tween_callback(alt.queue_free)


## Vor dem Beenden sofort still, ohne auszublenden
func beende() -> void:
	for a: AudioStreamPlayer in find_children("*", "AudioStreamPlayer", true, false):
		a.stop()
		a.stream = null
	for s in get_children():
		s.queue_free()
	_szene = null


func _spieler(w: AudioStream, db: float) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.stream = w
	a.volume_db = db
	a.bus = BUS
	_szene.add_child(a)
	return a


## Die Klänge sind beim Laden der Karte schon da, im Kampf wird nichts mehr geholt.
func _einzeln(e: Dictionary) -> void:
	var spieler: Array = e["namen"].map(func(n: String) -> AudioStreamPlayer: return _spieler(klang(n), float(e["laut"])))
	var uhr := Timer.new()
	uhr.one_shot = true
	_szene.add_child(uhr)
	var pause := func() -> void: uhr.start(randf_range(e["pause"][0], e["pause"][1]))
	uhr.timeout.connect(func() -> void:
		var a: AudioStreamPlayer = spieler.pick_random()
		if not spieler.any(func(b: AudioStreamPlayer) -> bool: return b.playing):
			a.play()
		pause.call())
	pause.call()
