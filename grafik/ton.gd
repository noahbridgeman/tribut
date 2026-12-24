extends Node
## Alle Geräusche werden beim Start berechnet, es gibt keine Tondateien.

const HZ := 32000
const STIMMEN := 14
## Je Waffe: Lautstärke, Filter von, bis, Dauer, tiefer Ton, dessen Stärke
const SCHUESSE := {
	"wolf": [0.62, 2600, 260, 0.17, 150, 0.5], "luchs": [0.58, 2900, 300, 0.13, 165, 0.45], "wiesel": [0.46, 3200, 420, 0.12, 190, 0.34],
	"falke": [0.8, 2400, 170, 0.26, 120, 0.7], "gams": [1.05, 2300, 95, 0.42, 92, 0.95], "hirsch": [1.02, 2100, 95, 0.4, 95, 0.95],
	"keiler": [0.9, 1100, 160, 0.5, 80, 0.8], "dachs": [0.95, 1700, 130, 0.34, 105, 0.85], "baer": [1.05, 1500, 100, 0.4, 92, 1.0], "adler": [0.95, 2000, 130, 0.3, 98, 0.95],
}

var _wav := {}
var _nah: Array[AudioStreamPlayer] = []
var _fern: Array[AudioStreamPlayer3D] = []
var _i := 0
var _j := 0
var _aus := false
var stumm := false  # im Hauptmenü kämpfen die Bots lautlos
var _z := RandomNumberGenerator.new()


func _ready() -> void:
	_z.seed = 3
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bus := AudioServer.get_bus_index("Master")
	var komp := AudioEffectCompressor.new()
	komp.threshold = -14.0
	komp.ratio = 5.0
	komp.attack_us = 200.0
	komp.release_ms = 160.0
	AudioServer.add_bus_effect(bus, komp)
	for i in STIMMEN:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_nah.append(a)
		var b := AudioStreamPlayer3D.new()
		b.unit_size = 9.0
		b.max_distance = 80.0
		b.attenuation_filter_cutoff_hz = 9000.0
		add_child(b)
		_fern.append(b)
	_baue()


## Rauschen durch einen gleitenden Filter. art: 0 tief, 1 Band, 2 hoch
func _rausch(p: PackedFloat32Array, art: int, f0: float, f1: float, dauer: float, laut: float, ab := 0.0, q := 0.8) -> void:
	var tief := 0.0
	var band := 0.0
	var n := int(dauer * HZ)
	var start := int(ab * HZ)
	for i in n:
		if start + i >= p.size():
			return
		var u := float(i) / n
		var f := 2.0 * sin(PI * minf(0.22, f0 * pow(f1 / f0, u) / HZ))
		var x := _z.randf() * 2.0 - 1.0
		var hoch := x - tief - band / q
		band += f * hoch
		tief += f * band
		var y: float = [tief, band, hoch][art]
		p[start + i] += y * laut * pow(0.0008 / maxf(laut, 0.001), u)


func _klang(p: PackedFloat32Array, form: int, f0: float, f1: float, dauer: float, laut: float, ab := 0.0) -> void:
	var ph := 0.0
	var n := int(dauer * HZ)
	var start := int(ab * HZ)
	for i in n:
		if start + i >= p.size():
			return
		var u := float(i) / n
		ph += f0 * pow(f1 / f0, u) / HZ
		var y := sin(ph * TAU)
		if form == 1:
			y = asin(y) * 2.0 / PI
		elif form == 2:
			y = signf(y) * 0.7
		p[start + i] += y * laut * pow(0.0008 / maxf(laut, 0.001), u)


func _klick(p: PackedFloat32Array, f: float, laut: float, ab := 0.0) -> void:
	_rausch(p, 1, f, f * 0.7, 0.035, laut * 1.6, ab, 3.0)


## Halliger Nachklang aus drei Echos an den Tempelwänden
func _hall(p: PackedFloat32Array, menge: float) -> void:
	for e: Array in [[0.047, 0.5], [0.083, 0.38], [0.131, 0.3], [0.21, 0.2]]:
		var v := int(e[0] * HZ)
		var t := 0.0
		for i in range(v, p.size()):
			t += (p[i - v] - t) * 0.3
			p[i] += t * e[1] * menge


func _fertig(name_: String, p: PackedFloat32Array) -> void:
	var spitze := 0.0
	for v in p:
		spitze = maxf(spitze, absf(v))
	var f := 0.95 / spitze if spitze > 0.95 else 1.0
	var b := PackedByteArray()
	b.resize(p.size() * 2)
	for i in p.size():
		b.encode_s16(i * 2, int(p[i] * f * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.data = b
	_wav[name_] = w


func _puffer(dauer: float) -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(int(dauer * HZ))
	return p


func _baue() -> void:
	for id: String in SCHUESSE:
		var q: Array = SCHUESSE[id]
		var p := _puffer(0.45 + q[3])
		_rausch(p, 2, 1900, 900, 0.045, q[0] * 0.8)
		_rausch(p, 0, q[1], q[2], q[3], q[0] * 1.3)
		_klang(p, 0, q[4], 42, q[3] * 0.9, q[5])
		_hall(p, 0.55)
		if id == "keiler":
			_rausch(p, 1, 500, 2600, 0.7, 0.5, 0.04)
		_fertig("schuss_" + id, p)
	for k in 3:
		var p := _puffer(0.12)
		_klick(p, 440 + k * 70, 0.26)
		_rausch(p, 0, 780 + k * 90, 200, 0.07, 0.4)
		_fertig("schritt%d" % k, p)
	_baue_waffen()
	var p := _puffer(0.08)
	_klick(p, 2400, 0.4)
	_fertig("leer", p)
	p = _puffer(2.0)
	_klick(p, 1500, 0.3, 0.2)
	_rausch(p, 1, 800, 500, 0.09, 0.2, 0.32)
	_klick(p, 900, 0.45, 1.24)
	_klick(p, 1900, 0.35, 1.32)
	_klick(p, 1300, 0.35, 1.72)
	_klick(p, 2300, 0.3, 1.84)
	_fertig("laden", p)
	p = _puffer(0.22)
	_rausch(p, 0, 700, 120, 0.16, 0.6)
	_fertig("landung", p)
	p = _puffer(0.6)
	_rausch(p, 1, 1500, 500, 0.55, 0.35, 0.0, 0.7)
	_fertig("rutschen", p)
	p = _puffer(0.1)
	_klang(p, 2, 1500, 1200, 0.035, 0.18)
	_klick(p, 3600, 0.26)
	_fertig("treffer", p)
	p = _puffer(0.16)
	_klang(p, 2, 2100, 1700, 0.035, 0.18)
	_klick(p, 3600, 0.26)
	_klang(p, 1, 2900, 2500, 0.09, 0.22, 0.03)
	_fertig("kopf", p)
	p = _puffer(0.6)
	_klang(p, 0, 150, 48, 0.2, 0.75)
	_klick(p, 2600, 0.7)
	_klick(p, 1500, 0.5, 0.012)
	_klang(p, 1, 740, 735, 0.13, 0.38, 0.055)
	_klang(p, 1, 1110, 1105, 0.34, 0.4, 0.12)
	_klang(p, 0, 2220, 2210, 0.28, 0.12, 0.12)
	_fertig("kill", p)
	p = _puffer(0.2)
	_klang(p, 0, 130, 55, 0.13, 0.6)
	_rausch(p, 0, 900, 200, 0.09, 0.4)
	_fertig("schmerz", p)
	p = _puffer(0.16)
	_klick(p, 2200, 0.4)
	_rausch(p, 1, 1300, 500, 0.09, 0.4, 0.01, 1.2)
	_fertig("stein", p)
	p = _puffer(0.9)
	_rausch(p, 0, 1800, 120, 0.4, 0.9)
	for i in 9:
		_klick(p, _z.randf_range(700, 2400), _z.randf_range(0.2, 0.5), 0.05 + i * _z.randf_range(0.05, 0.09))
	_fertig("bruch", p)
	p = _puffer(0.08)
	_klang(p, 2, 880, 870, 0.05, 0.12)
	_fertig("tick", p)
	p = _puffer(0.2)
	_klang(p, 2, 1320, 1310, 0.16, 0.14)
	_fertig("los", p)
	p = _puffer(0.08)
	_klang(p, 1, 700, 640, 0.045, 0.2)
	_fertig("klick", p)
	p = _puffer(0.9)
	for i in 4:
		_klang(p, 1, [440, 554, 659, 880][i], [440, 554, 659, 880][i], 0.4, 0.3, i * 0.11)
	_fertig("sieg", p)
	p = _puffer(0.9)
	for i in 3:
		_klang(p, 1, [392, 330, 247][i], [390, 328, 240][i], 0.42, 0.3, i * 0.16)
	_fertig("niederlage", p)


func lautstaerke(v: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(0, v <= 0.001)


func _baue_waffen() -> void:
	var p := _puffer(0.24)  # Armbrust: trockenes Schnappen
	_klang(p, 1, 210, 95, 0.16, 0.5)
	_rausch(p, 1, 1500, 500, 0.09, 0.4, 0.0, 2.0)
	_klick(p, 1100, 0.3, 0.02)
	_fertig("schuss_uhu", p)
	p = _puffer(0.2)
	_rausch(p, 1, 700, 2600, 0.16, 0.5, 0.0, 1.4)
	_fertig("hieb", p)
	p = _puffer(0.6)
	_klang(p, 1, 640, 590, 0.5, 0.5)
	_klang(p, 0, 1480, 1450, 0.38, 0.28)
	_klang(p, 0, 2310, 2290, 0.22, 0.16)
	_klick(p, 1800, 0.6)
	_fertig("klonk", p)
	p = _puffer(0.86)
	_klick(p, 1700, 0.3, 0.26)
	_klick(p, 1100, 0.3, 0.42)
	_klick(p, 2000, 0.34, 0.7)
	_fertig("kammer", p)
	p = _puffer(0.6)
	_klick(p, 900, 0.34, 0.28)
	_klick(p, 1300, 0.34, 0.46)
	_fertig("pumpe", p)
	p = _puffer(1.2)
	_rausch(p, 0, 1500, 60, 0.95, 1.3)
	_klang(p, 0, 95, 26, 0.7, 1.0)
	_rausch(p, 2, 2500, 900, 0.1, 0.5)
	_hall(p, 0.6)
	_fertig("knall", p)
	p = _puffer(0.45)
	_rausch(p, 1, 900, 3400, 0.13, 0.55, 0.0, 1.6)
	_klang(p, 2, 190, 90, 0.07, 0.16)
	_rausch(p, 1, 3800, 2600, 0.34, 0.16, 0.05, 6.0)
	_fertig("haken", p)
	p = _puffer(0.8)
	_klick(p, 1500, 0.6)
	_klang(p, 1, 640, 560, 0.12, 0.2)
	_rausch(p, 1, 1300, 2900, 0.7, 0.22, 0.03, 7.0)
	_fertig("haken_fest", p)
	p = _puffer(0.2)
	_klick(p, 1900, 0.5)
	_klang(p, 1, 820, 760, 0.16, 0.2)
	_fertig("steckt", p)
	p = _puffer(0.26)
	_klang(p, 1, 330, 200, 0.22, 0.34)
	_rausch(p, 0, 600, 120, 0.2, 0.4)
	_fertig("karte", p)
	p = _puffer(0.5)
	_rausch(p, 1, 900, 2600, 0.12, 0.5, 0.0, 0.8)
	_rausch(p, 1, 2400, 700, 0.34, 0.4, 0.06, 0.9)
	_fertig("platsch", p)
	p = _puffer(0.16)
	_klick(p, 1500, 0.4)
	_klang(p, 1, 420, 330, 0.09, 0.25)
	_fertig("abprall", p)
	p = _puffer(2.2)
	_klick(p, 1800, 0.5)
	_rausch(p, 1, 2600, 1500, 2.1, 0.5, 0.02, 1.1)
	_fertig("zischen", p)


## Vor dem Beenden: Laufende Geräusche hängen sonst noch am Tonsystem, wenn Godot aufräumt.
func beende() -> void:
	_aus = true
	for a in _nah:
		a.stop()
		a.stream = null
	for b in _fern:
		b.stop()
		b.stream = null


func _name(n: String) -> String:
	return n + str(randi() % 3) if n == "schritt" else n


## Ohne Ort: eigenes Geräusch. Mit Ort: kommt räumlich von dort.
func spiele(n: String, laut := 1.0, wo: Variant = null) -> void:
	if _aus or (stumm and wo != null):
		return
	var w: AudioStream = _wav[_name(n)]
	if wo == null:
		var a := _nah[_i]
		_i = (_i + 1) % STIMMEN
		a.stream = w
		a.volume_db = linear_to_db(laut)
		a.pitch_scale = randf_range(0.97, 1.03)
		a.play()
	else:
		var b := _fern[_j]
		_j = (_j + 1) % STIMMEN
		b.stream = w
		b.position = wo
		b.volume_db = linear_to_db(laut)
		b.pitch_scale = randf_range(0.97, 1.03)
		b.play()
