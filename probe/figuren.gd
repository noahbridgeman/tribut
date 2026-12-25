extends Node3D
## Drei Stufen der Vereinfachung nebeneinander, je ein Hoplit und eine Medusa

const Szene := preload("res://probe/szene.gd")
const Statue := preload("res://probe/statue.gd")
const Form := preload("res://probe/form.gd")


func _init() -> void:
	for stufe in [1, 2, 3]:
		for i in 2:
			var g: String = ["hoplit", "medusa"][i]
			var f := Figur.new(Color("3f7fd0") if i else Color("d8432f"), true, false, g, "", false)
			Statue.ersetze(f, g, stufe)
			var s := Spieler.new(0)
			s.neu(Vector3((stufe - 2) * 2.0 - 0.45 + i * 0.9, 0, 0), PI + (0.35 if i else 0.75))
			s.ruesten("wolf")
			add_child(f)
			f.zeige(s, 0.016)
	Szene.bemale(self)
	var b := Form.new()
	b.platt("m", PackedVector3Array([Vector3(-12, 0, 20), Vector3(12, 0, 20), Vector3(12, 0, -1.6), Vector3(-12, 0, -1.6)]), Vector3.UP, Color("e6cf9a"))
	b.platt("m", PackedVector3Array([Vector3(-12, 0, -1.6), Vector3(12, 0, -1.6), Vector3(12, 7, -1.6), Vector3(-12, 7, -1.6)]), Vector3.BACK, Color("c98a5e"))
	var m := MeshInstance3D.new()
	m.mesh = b.netze()["m"]
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = load("res://probe/farbe.gdshader")
	add_child(m)
