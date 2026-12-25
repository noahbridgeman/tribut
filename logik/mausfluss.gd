class_name Mausfluss
extends RefCounted
## Verteilt die Meldungen der Maus gleichmäßig auf die Bilder. Maus und Bildschirm haben verschiedene Takte:
## Bei 125 Meldungen und 60 Bildern je Sekunde kommen mal 2, mal 3 Meldungen in ein Bild, und der Blick ruckt.
## Zurückgehalten wird höchstens eine Meldung oder das, was in 4 ms ankommt. Verloren geht nichts.

const FENSTER := 0.25  # so weit zurück wird der Takt der Maus gemessen
const STILLE := 0.05  # danach gilt die Hand als ruhig
const HALTEN := 0.004

var _da: Array[Vector2] = []
var _rest := 1.0  # wie viel von der ältesten Meldung noch übrig ist
var _neu := 0
var _zahl := 0.0
var _zeit := 0.0
var _ruhe := 1.0


func leere() -> void:
	_da.clear()
	_rest = 1.0
	_neu = 0


func dazu(r: Vector2) -> void:
	_da.append(r)
	_neu += 1


## Meldungen je Sekunde
func takt() -> float:
	return _zahl / _zeit if _zeit > 0.0 else 0.0


## Einmal je Bild: die Bewegung für dieses Bild
func nimm(dt: float) -> Vector2:
	_ruhe = 0.0 if _neu else _ruhe + dt
	if _ruhe < STILLE:
		var alt := exp(-dt / FENSTER)
		_zahl = _zahl * alt + _neu
		_zeit = _zeit * alt + dt
	_neu = 0
	if _da.is_empty():
		return Vector2.ZERO
	var liegt := _da.size() - 1 + _rest
	var menge := liegt
	if _zeit > 0.1:
		menge = clampf(takt() * dt, liegt - maxf(1.0, takt() * HALTEN), liegt)
	var aus := Vector2.ZERO
	var i := 0
	while i < _da.size() and menge > 0.0:
		var t := minf(menge, _rest)
		aus += _da[i] * t
		menge -= t
		_rest -= t
		if _rest > 1e-6:
			break
		_rest = 1.0
		i += 1
	_da = _da.slice(i)
	return aus
