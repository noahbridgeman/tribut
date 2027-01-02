class_name Arme
extends Node3D
## Die eigenen Unterarme und Hände an der Waffe, aus denselben Netzen wie die Figur. Sie folgen dem Modell, das Sicht bewegt.

const ELLBOGEN_R := Vector3(0.3, -0.44, 0.02)  # in der Kamera, dorthin zeigt der Arm
const ELLBOGEN_HIEB := Vector3(0.36, -0.47, -0.06)
const ELLBOGEN_L := Vector3(-0.26, -0.46, -0.12)
const FAUST := Vector3(0.01, -0.09, -0.6)  # dort endet der Schlag
const UNTEN := Vector3(-0.1, -0.6, -0.34)  # unter dem Bild
const DECKUNG := Vector3(0.19, -0.2, -0.43)  # leere Fäuste, links gespiegelt

var _arm := {}  # true = rechts
var _hand := {}
var _gestalt := ""
var stoff: ShaderMaterial


func _init() -> void:
	for rechts: bool in [true, false]:
		for l: Dictionary in [_arm, _hand]:
			var m := MeshInstance3D.new()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			l[rechts] = m


func setze(gestalt: String, farbe: Color) -> void:
	if gestalt != _gestalt:
		_gestalt = gestalt
		for m: MeshInstance3D in _arm.values():
			m.mesh = Statue.netze(gestalt)["unterarm"]
	stoff = Figur.stoff(farbe)
	stoff.set_shader_parameter("in_hand", true)
	for m: MeshInstance3D in _arm.values() + _hand.values():
		m.material_override = stoff


func _zeige(rechts: bool, an: bool) -> void:
	_arm[rechts].visible = an
	_hand[rechts].visible = an


## Unterarm vom Ellbogen zum Handgelenk, oben zeigt zum Daumen
static func lage(gelenk: Vector3, ellbogen: Vector3, oben: Vector3, rechts: bool) -> Transform3D:
	var y := (gelenk - ellbogen).normalized()
	var z := (oben.cross(y).cross(y)).normalized()
	return Transform3D(Basis(y.cross(z) * (-1.0 if rechts else 1.0), y, z), gelenk - y * 0.27)


## Hand in einer festen Haltung an der Waffe, um weg verschoben
func _greife(rechts: bool, haltung: String, t: Transform3D, ellbogen: Vector3, weg := Vector3.ZERO) -> void:
	var h := Haende.haltung(haltung)
	var hand: MeshInstance3D = _hand[rechts]
	hand.mesh = h["netz"]
	t.origin += weg
	hand.transform = t
	_arm[rechts].transform = lage(t * (h["gelenk"] as Vector3), ellbogen, t.basis * (h["achse"] as Vector3), rechts)


## Freie Hand in Verlängerung des Unterarms
func _frei(rechts: bool, haltung: String, gelenk: Vector3, ellbogen: Vector3, oben: Vector3) -> void:
	var l := lage(gelenk, ellbogen, oben, rechts)
	_arm[rechts].transform = l
	_hand[rechts].mesh = Haende.haltung(haltung)["netz"]
	_hand[rechts].transform = Transform3D(l.basis, gelenk)


## ding: Granate oder Rauch in der linken Hand, sonst null. leer: nur die Fäuste, rechts: diesmal schlägt die rechte. ellbogen: rechts, mit Dolch oder Pfanne
func folge(w: WaffeModell, laedt: float, ding: Node3D, schlag := 0.0, leer := false, rechts := false, ellbogen := ELLBOGEN_HIEB) -> void:
	visible = w.visible or ding != null or schlag > 0.0 or leer
	if leer:
		_leere_haende(w.position - Vector3(0.2, -0.17, -0.42), ding, schlag, rechts)
		return
	var griff: Array = Haende.GRIFF[w.id]
	if w.daten.has("schild"):  # links am Griff des Gladiatorenschilds, rechts wird geworfen
		_zeige(false, w.visible)
		_zeige(true, ding != null)
		_greife(false, "schild", w.transform, ELLBOGEN_L)
		if ding:
			_greife(true, "granate_r", ding.transform, ELLBOGEN_R)
		return
	var t := w.transform
	_zeige(true, w.visible)
	_greife(true, griff[0], t, ellbogen if w.daten.has("nahkampf") else ELLBOGEN_R)
	_zeige(false, ding != null or schlag > 0.0 or griff[1] != "" or (laedt > 0.0 and not w.daten.has("nahkampf")))
	if ding:
		_greife(false, "granate", ding.transform, ELLBOGEN_L)
	else:
		_linke(w, griff, laedt, schlag)


## Hält den Vorderschaft, wechselt zum Laden ans Magazin und schlägt zu. Zwischen zwei Haltungen wird umgegriffen, während die Hand unterwegs ist.
func _linke(w: WaffeModell, griff: Array, laedt: float, schlag: float) -> void:
	var t := w.transform
	var mit := t * w.mitnahme()  # so weit hat sich das bewegliche Teil bewegt
	var haltung: String = griff[1]
	var lag := mit if w.daten["laden"] in ["pumpe", "knick"] else t
	var ort := UNTEN
	if haltung:
		ort = lag * (Haende.haltung(haltung)["gelenk"] as Vector3)
	var k := smoothstep(0.02, 0.12, laedt) * (1.0 - smoothstep(0.76, 0.9, laedt)) if laedt > 0.0 else 0.0
	if k > 0.0 and griff[2]:
		var dort: Vector3 = mit * (Haende.haltung(griff[2])["gelenk"] as Vector3)
		ort = ort.lerp(dort, k)
		if k > 0.5 or haltung == "":
			haltung = griff[2]
			lag = mit
	elif k > 0.0 and w.daten["laden"] == "bolzen":
		ort = ort.lerp(UNTEN, k)  # holt einen neuen Bolzen
	ort = ort.lerp(FAUST, schlag)
	if schlag > 0.2 or haltung == "":
		_frei(false, "faust", ort, ELLBOGEN_L, Vector3(0.85, 0.5, 0).normalized())
	else:
		_greife(false, haltung, lag, ELLBOGEN_L, ort - lag * (Haende.haltung(haltung)["gelenk"] as Vector3))


## Beim Hochziehen und im Fenster stützt sich die linke Hand vorn auf, u: wie weit sie schon dort ist
func stuetze(u: float) -> void:
	visible = true
	_zeige(false, true)
	_frei(false, "locker", UNTEN.lerp(Vector3(-0.13, -0.17, -0.5), u), ELLBOGEN_L, Vector3(0.85, 0.5, 0).normalized())


func _leere_haende(wippt: Vector3, ding: Node3D, schlag: float, rechts: bool) -> void:
	_zeige(true, true)
	_zeige(false, true)
	var links := DECKUNG * Vector3(-1, 1, 1)
	_frei(true, "faust", (DECKUNG + wippt).lerp(FAUST, schlag if rechts else 0.0), ELLBOGEN_R, Vector3(-0.92, 0.38, 0).normalized())
	if ding:
		_greife(false, "granate", ding.transform, ELLBOGEN_L)
	else:
		_frei(false, "faust", (links + wippt).lerp(FAUST, 0.0 if rechts else schlag), ELLBOGEN_L, Vector3(0.92, 0.38, 0).normalized())
