extends Node3D
## Alle fünf Statuen nebeneinander auf ihren Sockeln, wie in der Auswahl

const Form := preload("res://probe/form.gd")


func _init() -> void:
	var i := 0
	for g: String in Figur.GESTALTEN:
		var f := Figur.new(Figur.FARBEN[["blau", "rot", "gelb", "gruen", "orange"][i]], true, g, "wolf")
		var s := Spieler.new(0)
		s.neu(Vector3((i - 2) * 1.0, 0.16, 0), PI + 0.5)
		s.ruesten("wolf")
		s.boden = true
		add_child(f)
		for k in 30:
			f.zeige(s, 0.05)
		i += 1
	preload("res://probe/szene.gd").bemale(self)
	var b := Form.new()
	b.platt("m", PackedVector3Array([Vector3(-22, 0, 20), Vector3(22, 0, 20), Vector3(22, 0, -1.6), Vector3(-22, 0, -1.6)]), Vector3.UP, Color("e6cf9a"))
	b.platt("m", PackedVector3Array([Vector3(-22, 0, -1.6), Vector3(22, 0, -1.6), Vector3(22, 7, -1.6), Vector3(-22, 7, -1.6)]), Vector3.BACK, Color("c98a5e"))
	for k in 5:
		b.lage = Transform3D(Basis.IDENTITY, Vector3(k - 2.0, 0, 0))
		b.dreh("m", [Vector2(0.38, 0), Vector2(0.34, 0.16), Vector2(0, 0.16)], 8, [Color("e9dcc5")])
	var m := MeshInstance3D.new()
	m.mesh = b.netze()["m"]
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = load("res://probe/farbe.gdshader")
	add_child(m)
