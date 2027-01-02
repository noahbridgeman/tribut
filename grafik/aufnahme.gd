class_name Aufnahme
extends RefCounted
## Zeichnet die letzten Sekunden des Kampfes auf und spielt sie als Killcam durch die Augen des Killers ab.

const LANG := 1.9
const LUPE := 0.3  # der letzte Moment läuft halb so schnell
const MERKT := 2.6
const FELDER: Array[StringName] = [&"ort", &"yaw", &"pitch", &"duck", &"anlegen", &"hub", &"hebt", &"hoch", &"rueck", &"tempo", &"laden", &"laden_dauer", &"rutscht",
	&"sprintet", &"taktisch", &"boden", &"will_zielen", &"munition", &"messer", &"holt_aus", &"waffe", &"lebt", &"schuss_t", &"klettert", &"durch", &"stufen"]
const GLATT := 9  # so viele der Felder gleiten zwischen zwei Bildern

## Alle Spieler im abgespielten Moment
var koerper: Array[Spieler] = [Spieler.new(0), Spieler.new(1), Spieler.new(2), Spieler.new(3)]
var geschosse: Array[Geschoss] = []
var wolken: Array[Array] = []
var karten_zeit := 0.0  # wo die Flöße in diesem Moment waren
var seile := []
var killer := 0
var opfer := 1  # wer am Ende fällt
var t := 0.0
var bis := 0.0
var _bilder := []
var _ereignisse := []
var _i := 0
var _e := 0


func leere() -> void:
	_bilder.clear()
	_ereignisse.clear()


## seil: je Spieler [an, Ort der Spitze]
func nimm(zeit: float, d: Duell, seil: Array) -> void:
	var b := []
	for s in d.spieler:
		var w := []
		for f in FELDER:
			w.append(s.stufen.duplicate() if f == &"stufen" else s.get(f))
		b.append(w)
	var g := []
	for q in d.geschosse:
		g.append([q.ort, q.tempo, q.art, q.t, q.steckt, q.nr])
	_bilder.append([zeit, b, g, d.wolken.duplicate(true), seil, d.karte.zeit])
	while _bilder[0][0] < zeit - MERKT:
		_bilder.pop_front()
	while _ereignisse and _ereignisse[0][0] < zeit - MERKT:
		_ereignisse.pop_front()


## Effekt oder Geräusch, das die Killcam zur selben Zeit noch einmal zeigt
func merke(zeit: float, was: Callable) -> void:
	_ereignisse.append([zeit, was])


func beginne(wer: int, wen: int) -> bool:
	if _bilder.size() < 12:
		return false
	killer = wer
	opfer = wen
	bis = _bilder[-1][0]
	t = maxf(_bilder[0][0], bis - LANG)
	_i = 0
	_e = 0
	while _e < _ereignisse.size() and _ereignisse[_e][0] < t:
		_e += 1
	_stelle()
	return true


## So schnell läuft der Film gerade
func gang() -> float:
	return 0.5 if bis - t < LUPE and t < bis else 1.0


## Gibt false zurück, sobald der tödliche Moment erreicht ist.
func lauf(dt: float) -> bool:
	t += dt * gang()
	_stelle()
	while _e < _ereignisse.size() and minf(_ereignisse[_e][0], bis) <= t:
		(_ereignisse[_e][1] as Callable).call()
		_e += 1
	return t < bis


func _stelle() -> void:
	while _i + 1 < _bilder.size() and _bilder[_i + 1][0] <= t:
		_i += 1
	var p: Array = _bilder[_i]
	var q: Array = _bilder[mini(_i + 1, _bilder.size() - 1)]
	var u := clampf((t - p[0]) / maxf(q[0] - p[0], 1e-5), 0.0, 1.0)
	for nr: int in p[1].size():
		var a: Array = p[1][nr]
		var b: Array = q[1][nr]
		if (a[0] as Vector3).distance_to(b[0]) > 3.0:
			b = a
		for k in FELDER.size():
			var w: Variant = a[k]
			if k == 1:
				w = lerp_angle(a[k], b[k], u)
			elif k < GLATT:
				w = lerp(a[k], b[k], u)
			koerper[nr].set(FELDER[k], w)
		if nr in [killer, opfer]:
			koerper[nr].lebt = true
	geschosse.clear()
	for g: Array in p[2]:
		var n := Geschoss.new()
		n.ort = g[0] + (g[1] * (t - p[0]) if not g[4] else Vector3.ZERO)
		n.tempo = g[1]
		n.art = g[2]
		n.t = g[3] + t - p[0]
		n.steckt = g[4]
		n.nr = g[5]
		geschosse.append(n)
	wolken.assign(p[3])
	seile = p[4]
	karten_zeit = lerpf(p[5], q[5], u)
