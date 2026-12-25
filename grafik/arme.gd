class_name Arme
extends Node3D
## Die eigenen Unterarme an der Waffe, aus denselben Netzen wie die Figur. Sie folgen dem Modell, das Sicht bewegt.

const ELLBOGEN_R := Vector3(0.3, -0.44, 0.02)  # in der Kamera, dorthin zeigt der Arm
const ELLBOGEN_L := Vector3(-0.26, -0.46, -0.12)

var _rechts: MeshInstance3D
var _links: MeshInstance3D
var _gestalt := ""


func _init() -> void:
	for i in 2:
		var m := MeshInstance3D.new()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		if i:
			_links = m
		else:
			_rechts = m


func setze(gestalt: String, farbe: Color) -> void:
	if gestalt != _gestalt:
		_gestalt = gestalt
		_rechts.mesh = load("res://grafik/figuren/%s.res" % gestalt).get_meta("unterarm")
		_links.mesh = _rechts.mesh
	var m := Figur.stoff(farbe, 0.0)
	m.set_shader_parameter("in_hand", true)
	_rechts.material_override = m
	_links.material_override = m


static func _lege(m: MeshInstance3D, hand: Vector3, ellbogen: Vector3, oben: Vector3, rechts: bool) -> void:
	var y := (hand - ellbogen).normalized()
	var z := (oben.cross(y).cross(y)).normalized()
	var x := y.cross(z) * (-1.0 if rechts else 1.0)
	m.transform = Transform3D(Basis(x, y, z), hand - y * 0.27)


## ding: Granate oder Rauch in der linken Hand, sonst null
func folge(w: WaffeModell, laedt: float, ding: Node3D) -> void:
	visible = w.visible or ding != null
	_rechts.visible = w.visible
	var t := w.transform
	if w.daten.has("nahkampf"):  # die Faust umschließt den Stiel
		_lege(_rechts, t * Vector3(0.012, 0, 0), ELLBOGEN_R, -t.basis.z, true)
	else:
		_lege(_rechts, t * Vector3(0.004, -0.043, 0.03), ELLBOGEN_R, t.basis.y, true)
	_links.visible = ding != null or not w.daten.has("kurz") or (laedt > 0.1 and not w.daten.has("nahkampf"))
	if ding:
		_lege(_links, ding.position, ELLBOGEN_L, Vector3.UP, false)
		return
	var hand := Vector3(-0.006, 0.0, -0.235)
	if laedt > 0.0:
		hand = hand.lerp(w.teil.position + Vector3(-0.01, -0.05, -0.08), smoothstep(0.02, 0.12, laedt) * (1.0 - smoothstep(0.76, 0.9, laedt)))
	_lege(_links, t * hand, ELLBOGEN_L, (t.basis * Vector3(-0.75, 0.65, 0)).normalized(), false)
