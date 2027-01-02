class_name Controller
extends Node
## PlayStation- und Xbox-Controller im laufenden Spiel. Die Menüs bleiben bei Maus und Tastatur.
## Es gilt immer das Gerät, das zuletzt benutzt wurde.

signal gewechselt  # zwischen Controller und Maus oder zu einem anderen Controller

const ZUG := 100  # die beiden hinteren Tasten sind Achsen und stehen als 100 + Achse da
const LT := ZUG + JOY_AXIS_TRIGGER_LEFT
const RT := ZUG + JOY_AXIS_TRIGGER_RIGHT
## Aktion: Knopf ab Werk. Umbelegen geht in den Einstellungen.
const STANDARD := {"feuern": RT, "zielen": LT, "haken": JOY_BUTTON_LEFT_SHOULDER, "granate": JOY_BUTTON_RIGHT_SHOULDER,
	"springen": JOY_BUTTON_A, "ducken": JOY_BUTTON_B, "laden": JOY_BUTTON_X, "rauch": JOY_BUTTON_Y,
	"sprint": JOY_BUTTON_LEFT_STICK, "schlagen": JOY_BUTTON_RIGHT_STICK, "markieren": JOY_BUTTON_DPAD_UP, "tafel": JOY_BUTTON_BACK}
## Knopf: [Xbox, PlayStation]. Was hier fehlt, lässt sich nicht belegen: Start bleibt die Pause.
const NAMEN := {JOY_BUTTON_A: ["A", "×"], JOY_BUTTON_B: ["B", "○"], JOY_BUTTON_X: ["X", "□"], JOY_BUTTON_Y: ["Y", "△"],
	JOY_BUTTON_LEFT_SHOULDER: ["LB", "L1"], JOY_BUTTON_RIGHT_SHOULDER: ["RB", "R1"], LT: ["LT", "L2"], RT: ["RT", "R2"],
	JOY_BUTTON_LEFT_STICK: ["LS", "L3"], JOY_BUTTON_RIGHT_STICK: ["RS", "R3"],
	JOY_BUTTON_DPAD_UP: ["↑", "↑"], JOY_BUTTON_DPAD_DOWN: ["↓", "↓"], JOY_BUTTON_DPAD_LEFT: ["←", "←"], JOY_BUTTON_DPAD_RIGHT: ["→", "→"],
	JOY_BUTTON_BACK: ["View", "Create"], JOY_BUTTON_MISC1: ["Share", "Mikro"], JOY_BUTTON_TOUCHPAD: ["Pad", "Pad"],
	JOY_BUTTON_PADDLE1: ["P1", "P1"], JOY_BUTTON_PADDLE2: ["P2", "P2"], JOY_BUTTON_PADDLE3: ["P3", "P3"], JOY_BUTTON_PADDLE4: ["P4", "P4"]}
const RUHE_LINKS := 0.2  # so weit gilt ein Stick noch als losgelassen
const RUHE_RECHTS := 0.12
const VOLL := 0.95  # ausgeleierte Sticks kommen nicht ganz bis 1
const WACH := 0.4  # so weit muss ein Stick ausschlagen, damit der Controller übernimmt
const DREHEN := Vector2(3.6, 2.3)  # Bogenmaß je Sekunde bei vollem Ausschlag
const KURVE := 1.8  # kleine Ausschläge drehen fein
const SCHUB := 0.55  # am Anschlag wird die Drehung nach und nach so viel schneller
const SCHUB_ZEIT := 0.35

var an := false  # der Controller wurde zuletzt benutzt
var nr := 0
var belegung := STANDARD.duplicate()
var staerke := 1.0  # Empfindlichkeit
var umgekehrt := false
var ruettelt := true
var ducken_umschalten := true
var zielen_umschalten := false
var _schub := 0.0
var _sprint := false
var _sprint_alt := false
var _taktik := false  # im Sprint nochmal gedrückt
var _ducken := Umschalter.new()
var _zielen := Umschalter.new()
var _gezogen := {LT: false, RT: false}
var _richtung := Vector2i.ZERO
var _warte := 0.0
var _stoss := Vector2.ZERO  # läuft gerade: schwacher und starker Motor
var _stoss_t := 0.0


func _process(dt: float) -> void:
	_stoss_t -= dt


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and absf(e.axis_value) > WACH:
		if not an or nr != e.device:
			nr = e.device
			an = true
			loslassen()
			gewechselt.emit()
	elif an and (e is InputEventMouseMotion and e.screen_relative.length() > 3.0 or e is InputEventMouseButton and e.pressed or e is InputEventKey and e.pressed):
		an = false
		loslassen()
		gewechselt.emit()


## Alles Umgeschaltete vergessen
func loslassen() -> void:
	_sprint = false
	_taktik = false
	_ducken.aus()
	_zielen.aus()
	_schub = 0.0
	for a: int in _gezogen:
		_gezogen[a] = false


func playstation() -> bool:
	return ist_playstation(Input.get_joy_name(nr))


static func ist_playstation(name_: String) -> bool:
	var n := name_.to_lower()
	return ["playstation", "ps3", "ps4", "ps5", "dualsense", "dualshock", "sony"].any(func(x: String) -> bool: return x in n) or n == "wireless controller"


func knopfname(aktion: String) -> String:
	return NAMEN[belegung[aktion]][int(playstation())]


## Bestätigt wird in jeder Auswahl mit demselben Knopf, egal wie er im Kampf belegt ist
func bestaetigen() -> String:
	return NAMEN[JOY_BUTTON_A][int(playstation())]


## Welcher belegbare Knopf wurde gerade gedrückt? -1 = keiner
static func knopf_von(e: InputEvent) -> int:
	var k := -1
	if e is InputEventJoypadButton and e.pressed:
		k = e.button_index
	elif e is InputEventJoypadMotion and e.axis_value > 0.5:
		k = ZUG + e.axis
	return k if NAMEN.has(k) else -1


func gedrueckt(aktion: String) -> bool:
	if not an:
		return false
	var k: int = belegung[aktion]
	return _gezogen[k] if k >= ZUG else Input.is_joy_button_pressed(nr, k as JoyButton)


## Ausschlag eines Sticks ohne die Ruhezone, Länge 0 bis 1
static func stick(roh: Vector2, ruhe: float) -> Vector2:
	var l := roh.length()
	return roh / l * clampf((l - ruhe) / (VOLL - ruhe), 0.0, 1.0) if l > ruhe else Vector2.ZERO


## Trägt ein, was der Spieler will. Sprinten läuft nach dem Eindrücken weiter, bis der Stick zurückgeht, nochmal drücken
## löst den taktischen Sprint aus. Ducken und Zielen je nach Einstellung.
func steuere(s: Spieler) -> void:
	if not an:
		return
	for a: int in _gezogen:  # Spielraum, damit die Taste an der Schwelle nicht flattert
		_gezogen[a] = Input.get_joy_axis(nr, (a - ZUG) as JoyAxis) > (0.2 if _gezogen[a] else 0.35)
	var l := stick(Vector2(Input.get_joy_axis(nr, JOY_AXIS_LEFT_X), -Input.get_joy_axis(nr, JOY_AXIS_LEFT_Y)), RUHE_LINKS)
	if absf(l.y) < absf(l.x) * 0.2:  # wer zur Seite drückt, will nicht ein bisschen rückwärts
		l.y = 0.0
	if l != Vector2.ZERO:
		s.lauf = l
	for a: String in ["springen", "laden", "haken", "schlagen", "feuern"]:
		if gedrueckt(a):
			s.set("will_" + a, true)
	s.will_werfen = s.will_werfen or gedrueckt("granate")
	s.will_rauch = s.will_rauch or gedrueckt("rauch")
	var druck := gedrueckt("sprint")
	if druck and not _sprint_alt:
		_taktik = _sprint
		_sprint = true
		_ducken.aus()
		_zielen.aus()
	_taktik = _taktik and druck
	_sprint_alt = druck
	var duckt := _ducken.nimm(gedrueckt("ducken"), ducken_umschalten)  # im Sprint rutscht man, das erledigt Duell
	if gedrueckt("springen") and ducken_umschalten:
		_ducken.aus()
		duckt = false
	var zielt := _zielen.nimm(gedrueckt("zielen"), zielen_umschalten)
	if l.y <= 0.35 or gedrueckt("feuern") or zielt or duckt:
		_sprint = false
	if not s.lebt:
		loslassen()
		duckt = false
		zielt = false
	s.will_sprint = s.will_sprint or _sprint
	s.will_taktik = s.will_taktik or _taktik and _sprint
	s.will_ducken = s.will_ducken or duckt
	s.will_zielen = s.will_zielen or zielt


## Drehung für dieses Bild im Bogenmaß, x = links, y = hoch. zoom macht sie beim Zielen feiner.
func blick(dt: float, zoom: float) -> Vector2:
	if not an:
		return Vector2.ZERO
	var r := stick(Vector2(-Input.get_joy_axis(nr, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(nr, JOY_AXIS_RIGHT_Y)), RUHE_RECHTS)
	var l := r.length()
	_schub = move_toward(_schub, 1.0, dt / SCHUB_ZEIT) if l > 0.97 else 0.0
	if umgekehrt:
		r.y = -r.y
	return r * pow(l, KURVE - 1.0) * DREHEN * (1.0 + SCHUB * _schub) * staerke * zoom * dt


## Ein Schritt in einer Auswahl, mit Steuerkreuz oder linkem Stick. Gehalten geht es weiter.
func schritt(dt: float) -> Vector2i:
	var v := Vector2(Input.get_joy_axis(nr, JOY_AXIS_LEFT_X), Input.get_joy_axis(nr, JOY_AXIS_LEFT_Y)) if an else Vector2.ZERO
	var r := Vector2i.ZERO
	if v.length() > 0.55:
		r = Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y)))
	if an:
		var kreuz := Vector2i(int(Input.is_joy_button_pressed(nr, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(nr, JOY_BUTTON_DPAD_LEFT)),
			int(Input.is_joy_button_pressed(nr, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(nr, JOY_BUTTON_DPAD_UP)))
		if kreuz != Vector2i.ZERO:
			r = kreuz
	_warte -= dt
	if r == _richtung and (r == Vector2i.ZERO or _warte > 0.0):
		return Vector2i.ZERO
	_warte = 0.38 if r != _richtung else 0.14
	_richtung = r
	return r


## Das nächste freie Feld in Richtung r. Gibt es dort keins, bleibt es beim alten.
static func naechstes(felder: Array[Rect2], frei: Array[bool], von: int, r: Vector2i) -> int:
	if von < 0 or von >= felder.size() or not frei[von]:
		return frei.find(true)
	var best := von
	var wert := INF
	for i in felder.size():
		if not frei[i] or i == von:
			continue
		var w := felder[i].get_center() - felder[von].get_center()
		var hin := w.dot(Vector2(r))
		var quer := absf(w.dot(Vector2(-r.y, r.x)))
		if hin > 1.0 and quer <= hin * 2.0 and hin + quer * 3.0 < wert:
			wert = hin + quer * 3.0
			best = i
	return best


## Kurzes Rütteln. Ein schwächeres unterbricht kein stärkeres.
func ruettle(schwach: float, stark: float, dauer: float) -> void:
	if not an or not ruettelt:
		return
	var neu := Vector2(clampf(schwach, 0.0, 1.0), clampf(stark, 0.0, 1.0))
	if _stoss_t > 0.0 and neu.x + neu.y < _stoss.x + _stoss.y:
		return
	_stoss = neu
	_stoss_t = dauer
	Input.start_joy_vibration(nr, neu.x, neu.y, dauer)


func still() -> void:
	_stoss_t = 0.0
	Input.stop_joy_vibration(nr)
