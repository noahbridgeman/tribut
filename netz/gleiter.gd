class_name Gleiter
extends RefCounted
## Zeigt den Gegner leicht verzögert und gleitend, auch wenn Pakete ungleichmäßig ankommen.
## Der Verzug richtet sich nach der Leitung: kurz, wenn sie ruhig ist, länger, wenn sie stockt.

const VERZUG := 0.1  # zu Beginn, bis die Leitung eingeschätzt ist
const MINDESTENS := 0.06
const LAENGSTENS := 0.14  # mehr nicht, sonst treffen Schüsse noch hinter der Deckung
const HOECHSTENS := 0.12  # so lange wird bei Lücken weitergerechnet
const FENSTER := 3.0  # aus so vielen Sekunden wird die Leitung beurteilt
const SPRUNG := 3.0  # ab dieser Entfernung wird gesprungen statt geglitten

var _puffer: Array[PackedFloat64Array] = []
var _laufzeiten: Array[Vector2] = []  # [Ankunft, Abstand der Uhren samt Laufzeit]
var _kleinste := 0.0  # schnellste Laufzeit im Fenster
var _versatz := INF  # so weit hinkt die Anzeige der Uhr des Senders hinterher
var _zuletzt := 0.0  # Zeitpunkt der letzten Anzeige
var _war := Vector3.INF  # dort stand der Gegner zuletzt, ohne Ausgleich
var _geraten := false  # der letzte Ort war nur weitergerechnet
var _rest := Vector3.ZERO  # Ausgleich nach einer Lücke, klingt schnell ab


func leere() -> void:
	_puffer.clear()
	_laufzeiten.clear()
	_versatz = INF
	_vergiss()


func _vergiss() -> void:
	_war = Vector3.INF
	_geraten = false
	_rest = Vector3.ZERO


## w: [Senderzeit, x, y, z, vx, vy, vz, yaw, pitch, ducken, anlegen, leben, flaggen, runde, Haken x, y, z]
func dazu(w: PackedFloat64Array, jetzt: float) -> void:
	if _puffer and w[0] <= _puffer[-1][0]:
		return
	_laufzeiten.append(Vector2(jetzt, jetzt - w[0]))
	while jetzt - _laufzeiten[0].x > FENSTER:
		_laufzeiten.pop_front()
	_puffer.append(w)
	if _puffer.size() > 40:
		_puffer.pop_front()


func leer() -> bool:
	return _puffer.is_empty()


## So viel später als nötig wird der Gegner gezeigt
func verzug() -> float:
	return VERZUG if _versatz == INF else _versatz - _kleinste


## Längste Pause zwischen zwei Ständen in den letzten Sekunden, für die Anzeige der Bildrate
func luecke() -> float:
	var l := 0.0
	for i in range(1, _laufzeiten.size()):
		l = maxf(l, _laufzeiten[i].x - _laufzeiten[i - 1].x)
	return l


## Es kommt nichts Neues mehr an: Der gezeigte Gegner steht nur noch still, in Wahrheit ist er längst woanders.
func stockt(jetzt: float) -> bool:
	return not _puffer.is_empty() and _versatz != INF and jetzt - _versatz - _puffer[-1][0] > HOECHSTENS


func _stelle_verzug(dt: float) -> void:
	if _laufzeiten.is_empty():
		return
	var groesste := -INF
	_kleinste = INF
	for l in _laufzeiten:
		_kleinste = minf(_kleinste, l.y)
		groesste = maxf(groesste, l.y)
	if _versatz == INF:
		_versatz = _kleinste + VERZUG
		return
	var ziel := _kleinste + clampf(groesste - _kleinste + 0.03, MINDESTENS, LAENGSTENS)
	if absf(ziel - _versatz) > 0.5:  # andere Uhr oder langer Stillstand
		_versatz = ziel
	else:  # unmerklich langsam, sonst liefe der Gegner sichtbar schneller oder langsamer
		_versatz = move_toward(_versatz, ziel, dt * (0.15 if ziel > _versatz else 0.04))


func lies(jetzt: float) -> PackedFloat64Array:
	var dt := clampf(jetzt - _zuletzt, 0.0, 0.1)
	_zuletzt = jetzt
	_stelle_verzug(dt)
	var t := jetzt - _versatz
	while _puffer.size() > 2 and _puffer[1][0] <= t:
		_puffer.pop_front()
	var a := _puffer[0]
	if _puffer.size() == 1 or t <= a[0]:
		_vergiss()
		return a
	var b := _puffer[1]
	var c := b.duplicate()
	var geraten := t > b[0]
	if geraten:  # Lücke: kurz mit der letzten Geschwindigkeit weiter
		var d := minf(t - b[0], HOECHSTENS)
		for i in range(1, 4):
			c[i] += b[i + 3] * d
		c[2] = maxf(c[2], 0.0)
	elif a[13] != b[13] or _ort(a).distance_to(_ort(b)) > SPRUNG:
		_vergiss()
		return b  # neue Runde: springen statt gleiten
	else:
		var f := (t - a[0]) / (b[0] - a[0])
		for i in range(1, 11):
			c[i] = lerp_angle(a[i], b[i], f) if i == 7 else lerpf(a[i], b[i], f)
	return _gleiche_aus(c, geraten, dt)


static func _ort(w: PackedFloat64Array) -> Vector3:
	return Vector3(w[1], w[2], w[3])


## Nach einer Lücke stimmt der geratene Ort nicht. Statt zu springen, läuft der Gegner den Fehler in Sekundenbruchteilen ab.
func _gleiche_aus(c: PackedFloat64Array, geraten: bool, dt: float) -> PackedFloat64Array:
	var hier := _ort(c)
	_rest *= exp(-dt / 0.07)
	if _geraten and _war != Vector3.INF:
		var fehlt := _war + Vector3(c[4], c[5], c[6]) * dt - hier
		if fehlt.length() > 0.15:
			_rest = (_rest + fehlt) if (_rest + fehlt).length() < SPRUNG else Vector3.ZERO
	_war = hier
	_geraten = geraten
	for i in 3:
		c[i + 1] += _rest[i]
	return c
