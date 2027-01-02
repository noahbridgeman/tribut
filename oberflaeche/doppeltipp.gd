class_name Doppeltipp
extends RefCounted
## Erkennt, ob eine Taste kurz nach dem Loslassen wieder gedrückt wird. So zählt zweimal tippen ebenso wie
## nochmal drücken nach langem Halten.

const ZEIT := 300  # Millisekunden

var _alt := false
var _los := -ZEIT
var _doppelt := false


## Einmal je Bild: Ist die Taste gerade unten? Zurück kommt, ob sie vom zweiten Druck gehalten wird.
func nimm(unten: bool, jetzt := Time.get_ticks_msec()) -> bool:
	if unten and not _alt:
		_doppelt = jetzt - _los < ZEIT
	elif _alt and not unten:
		_los = jetzt
	_alt = unten
	return unten and _doppelt
