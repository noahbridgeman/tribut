class_name Arme
extends Node3D
## Die eigenen Unterarme an der Waffe, aus denselben Netzen wie die Figur. Sie folgen dem Modell, das Sicht bewegt.

const ELLBOGEN_R := Vector3(0.3, -0.44, 0.02)  # in der Kamera, dorthin zeigt der Arm
const FAUST := Vector3(0.01, -0.07, -0.68)  # dort endet der Schlag
const UNTEN := Vector3(-0.1, -0.6, -0.34)  # unter dem Bild
const DECKUNG := Vector3(0.17, -0.2, -0.43)  # leere Fäuste, links gespiegelt
const ELLBOGEN_L := Vector3(-0.26, -0.46, -0.12)

var _rechts: MeshInstance3D
var _links: MeshInstance3D
var _faust := MeshInstance3D.new()  # rechte Hand am Pistolengriff
var _gestalt := ""
var stoff: ShaderMaterial


func _init() -> void:
	for i in 2:
		var m := MeshInstance3D.new()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		if i:
			_links = m
		else:
			_rechts = m
	_faust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_faust)


func setze(gestalt: String, farbe: Color) -> void:
	if gestalt != _gestalt:
		_gestalt = gestalt
		_links.mesh = Statue.netze(gestalt)["unterarm"]
	var m := Figur.stoff(farbe)
	m.set_shader_parameter("in_hand", true)
	_rechts.material_override = m
	_links.material_override = m
	_faust.material_override = m
	stoff = m


static func _lege(m: MeshInstance3D, hand: Vector3, ellbogen: Vector3, oben: Vector3, rechts: bool) -> void:
	var y := (hand - ellbogen).normalized()
	var z := (oben.cross(y).cross(y)).normalized()
	var x := y.cross(z) * (-1.0 if rechts else 1.0)
	m.transform = Transform3D(Basis(x, y, z), hand - y * 0.27)


## ding: Granate oder Rauch in der linken Hand, sonst null. leer: nur die Fäuste, rechts: diesmal schlägt die rechte
func folge(w: WaffeModell, laedt: float, ding: Node3D, schlag := 0.0, leer := false, rechts := false) -> void:
	visible = w.visible or ding != null or schlag > 0.0 or leer
	if leer:
		_leere_haende(w.position - Vector3(0.2, -0.17, -0.42), ding, schlag, rechts)
		return
	if w.daten.has("schild"):
		_am_schild(w, ding)
		return
	_rechts.visible = w.visible
	var t := w.transform
	var netze := Statue.netze(_gestalt)
	var faust: String = w.daten.get("faust", "")
	_rechts.mesh = netze["armstumpf" if faust else "unterarm"]
	_faust.visible = w.visible and faust != ""
	if w.daten.has("nahkampf"):  # die Faust umschließt den Stiel
		_lege(_rechts, t * Vector3(0.012, 0, 0), ELLBOGEN_R, -t.basis.z, true)
	elif faust:
		_faust.mesh = netze["faust_" + faust]
		_faust.transform = t
		_lege(_rechts, t * Statue.handgelenk(faust), ELLBOGEN_R, t.basis.y, true)
	else:
		_lege(_rechts, t * Vector3(0.004, -0.043, 0.03), ELLBOGEN_R, t.basis.y, true)
	_links.visible = ding != null or schlag > 0.0 or not w.daten.has("kurz") or (laedt > 0.0 and not w.daten.has("nahkampf"))
	if ding:
		_lege(_links, ding.position, ELLBOGEN_L, Vector3.UP, false)
		return
	var hand := t * Vector3(-0.006, 0.0, -0.235)
	if w.daten.has("kurz"):  # einhändig gehalten: die linke Hand kommt von unten und geht wieder
		hand = UNTEN
	if laedt > 0.0 and w.daten["laden"] != "rakete":
		hand = hand.lerp(t * (w.teil.position + Vector3(-0.01, -0.05, -0.08)), smoothstep(0.02, 0.12, laedt) * (1.0 - smoothstep(0.76, 0.9, laedt)))
	hand = hand.lerp(FAUST, schlag)
	_lege(_links, hand, ELLBOGEN_L, (t.basis * Vector3(-0.75, 0.65, 0)).normalized(), false)


## Links am Griff des Gladiatorenschilds, rechts wird geworfen
func _am_schild(w: WaffeModell, ding: Node3D) -> void:
	_rechts.mesh = Statue.netze(_gestalt)["unterarm"]
	_faust.visible = false
	_links.visible = w.visible
	_rechts.visible = ding != null
	_lege(_links, w.transform.origin, ELLBOGEN_L, w.transform.basis.y, false)
	if ding:
		_lege(_rechts, ding.position, ELLBOGEN_R, Vector3.UP, true)


func _leere_haende(wippt: Vector3, ding: Node3D, schlag: float, rechts: bool) -> void:
	_rechts.mesh = Statue.netze(_gestalt)["unterarm"]
	_rechts.visible = true
	_links.visible = true
	_faust.visible = false
	var links := DECKUNG * Vector3(-1, 1, 1)
	_lege(_rechts, (DECKUNG + wippt).lerp(FAUST, schlag if rechts else 0.0), ELLBOGEN_R, Vector3(-0.4, 0.9, 0).normalized(), true)
	if ding:
		_lege(_links, ding.position, ELLBOGEN_L, Vector3.UP, false)
	else:
		_lege(_links, (links + wippt).lerp(FAUST, 0.0 if rechts else schlag), ELLBOGEN_L, Vector3(0.4, 0.9, 0).normalized(), false)
