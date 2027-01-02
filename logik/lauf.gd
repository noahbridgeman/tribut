class_name Lauf
extends RefCounted
## Misst eine Partie für die Bestenliste. Gezählt wird nur die Zeit im Kampf, nicht die Wahl dazwischen.
## Gungame: Zeit bis zum Sieg gegen Bots. Belagerung: die erreichte Welle und die Zeit bis zu ihrem Beginn, so bringt schnelles Sterben nichts.

const MEISTE_WAFFEN := 6

var d: Duell
var stufe := ""  # Stärke der Bots, in der Belagerung leer
var namen: Array = []
var _zeit := 0.0
var _welle := 0
var _bis_welle := 0.0
var _waffen: Array[String] = []
var _steht := false  # zählt nicht weiter


func _init(duell: Duell, staerke: String, wer: Array) -> void:
	d = duell
	stufe = staerke
	namen = wer
	d.phase_neu.connect(_phase)


func _phase(p: int) -> void:
	if d.runde == 1 and p in [Duell.WAFFENWAHL, Duell.COUNTDOWN]:  # auch bei „Nochmal“
		_zeit = 0.0
		_welle = 0
		_waffen.clear()
		_steht = false
	if _steht:
		return
	if p == Duell.COUNTDOWN:
		_welle = d.runde
		_bis_welle = _zeit
	if d.belagerung() and p in [Duell.KAMPF, Duell.WAHL, Duell.PAUSE, Duell.ENDE]:
		for s in d.im_team(0):
			if not s.waffe["id"] in _waffen and _waffen.size() < MEISTE_WAFFEN:
				_waffen.append(s.waffe["id"])


## Nach jedem Duell.tick
func nimm(dt: float) -> void:
	if d.phase == Duell.KAMPF:
		_zeit += minf(dt, 0.1)  # so begrenzt es auch das Duell


## Ab hier zählt nichts mehr, zum Beispiel weil ein Bot für den Mitspieler einspringt
func halte() -> void:
	_steht = true


## Der fertige Eintrag, leer, wenn nichts zählt. Jeden Lauf gibt es nur einmal.
## Auch wer eine Belagerung abbricht, behält die erreichte Welle.
func ergebnis() -> Dictionary:
	if _welle == 0 or d.regeln.haken or d.regeln.mit_flagge():
		return {}
	var e := {}
	if d.belagerung():
		if _welle > 1:
			e = Rekorde.eintrag(Rekorde.brett_belagerung(namen.size()), namen, _bis_welle, _welle, d.karte.id, _waffen)
	elif d.regeln.modus == Regeln.GUNGAME and d.phase == Duell.ENDE and d.sieger == 0:
		e = Rekorde.eintrag(Rekorde.brett_gungame(d.karte.id, stufe, d.zu_viert()), namen, _zeit, 0, d.karte.id, [])
	if e or d.phase == Duell.ENDE:
		_welle = 0
	return e
