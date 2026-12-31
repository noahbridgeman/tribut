extends Node
## Spielt alle Geräusche ab. Sie liegen fertig in klang/ und werden von werkzeuge/klang/bauen.py berechnet.
## daten/klang.json nennt je Geräusch die Zahl der Varianten und die Reihenfolge beim Nachladen.

const STIMMEN := 20

var _wav := {}  # Name -> Varianten
var _zuletzt := {}
var _laden := {}
var _nah: Array[AudioStreamPlayer] = []
var _fern: Array[AudioStreamPlayer3D] = []
var _i := 0
var _j := 0
var _aus := false
var stumm := false  # im Hauptmenü kämpfen die Bots lautlos
var ambiente := Ambiente.new()  # leise Umgebung der Karte


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bus := AudioServer.get_bus_index("Master")
	var komp := AudioEffectCompressor.new()
	komp.threshold = -10.0
	komp.ratio = 4.0
	komp.attack_us = 1500.0  # der erste Knall bleibt scharf
	komp.release_ms = 140.0
	AudioServer.add_bus_effect(bus, komp)
	var grenze := AudioEffectHardLimiter.new()
	grenze.ceiling_db = -0.5
	AudioServer.add_bus_effect(bus, grenze)
	add_child(ambiente)
	for i in STIMMEN:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_nah.append(a)
		var b := AudioStreamPlayer3D.new()
		b.unit_size = 9.0
		b.max_distance = 80.0
		b.attenuation_filter_cutoff_hz = 9000.0
		b.bus = Ambiente.WELT
		add_child(b)
		_fern.append(b)
	var daten: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://daten/klang.json"))
	_laden = daten["laden"]
	for n: String in daten["varianten"]:
		var l: Array[AudioStream] = []
		for v in int(daten["varianten"][n]):
			l.append(load("res://klang/%s_%d.wav" % [n, v]))
		_wav[n] = l


func lautstaerke(v: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(0, v <= 0.001)


## Vor dem Beenden: Laufende Geräusche hängen sonst noch am Tonsystem, wenn Godot aufräumt.
func beende() -> void:
	_aus = true
	ambiente.beende()
	for a in _nah:
		a.stop()
		a.stream = null
	for b in _fern:
		b.stop()
		b.stream = null


func kennt(n: String) -> bool:
	return _wav.has(n)


## Teile beim Nachladen als [Sekunden, Name], passend zur Ladezeit
func ladefolge(waffe: String, dauer: float) -> Array:
	return _laden.get(waffe, []).map(func(t: Array) -> Array: return [float(t[0]) * dauer, t[1]])


## Nie zweimal hintereinander dieselbe Variante
func _waehle(n: String) -> AudioStream:
	var l: Array[AudioStream] = _wav[n]
	var v := 0
	if l.size() > 1:
		v = (int(_zuletzt.get(n, 0)) + 1 + randi() % (l.size() - 1)) % l.size()
		_zuletzt[n] = v
	return l[v]


## Ohne Ort: eigenes Geräusch. Mit Ort: kommt räumlich von dort.
func spiele(n: String, laut := 1.0, wo: Variant = null) -> void:
	if _aus or (stumm and wo != null):
		return
	var w := _waehle(n)
	if wo == null:
		var a := _nah[_i]
		_i = (_i + 1) % STIMMEN
		a.stream = w
		a.volume_db = linear_to_db(laut)
		a.pitch_scale = randf_range(0.98, 1.02)
		a.play()
	else:
		var b := _fern[_j]
		_j = (_j + 1) % STIMMEN
		b.stream = w
		b.position = wo
		b.volume_db = linear_to_db(laut)
		b.pitch_scale = randf_range(0.98, 1.02)
		b.play()
