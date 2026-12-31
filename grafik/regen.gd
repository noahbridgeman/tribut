extends Node3D
## Regen rund um die Kamera. Die Grafikkarte bewegt die Tropfen, im Spiel rechnet hier niemand mit.
## Ein kleines Höhenbild der Karte sagt, wo ein Dach ist: Darunter fällt kein Tropfen und der Boden bleibt trocken.

const ZELLE := 0.25
const TROPFEN := [1200, 2200, 3600]  # je Stufe der Oberflächen
const SPRITZER := [180, 320, 500]
## Auf niedrigen Stufen sind die Tropfen breiter, damit der Regen überall gleich viel verdeckt
const BREIT := [0.0240, 0.0131, 0.0080]

var dach: ImageTexture
var lage: Vector4  # Ecke x, z und Größe des Höhenbilds in Metern
var _regen := MultiMeshInstance3D.new()
var _spritzer := MultiMeshInstance3D.new()


func _init(k: Karte, richtung: Vector2) -> void:
	name = "regen"
	var nx := ceili((k.halb_x + 1.0) * 2.0 / ZELLE)
	var nz := ceili((k.halb_z + 1.0) * 2.0 / ZELLE)
	lage = Vector4(-nx * ZELLE * 0.5, -nz * ZELLE * 0.5, nx * ZELLE, nz * ZELLE)
	var oben := PackedFloat32Array()  # Oberkante des höchsten Kastens je Zelle, sonst der Boden
	oben.resize(nx * nz)
	for i in k.fest:
		if k.arten[i] == "luft":
			continue
		var lo: Vector3 = k.kern_von[i]
		var hi: Vector3 = k.kern_bis[i]
		var m := Vector2(lo.x + hi.x, lo.z + hi.z) * 0.5
		var h := Vector2(hi.x - lo.x, hi.z - lo.z) * 0.5
		var w := float(k.winkel[i])
		var r := h if w == 0.0 else Vector2.ONE * h.length()
		for z in range(maxi(0, ceili((m.y - r.y - lage.y) / ZELLE - 0.5)), mini(nz, floori((m.y + r.y - lage.y) / ZELLE - 0.5) + 1)):
			for x in range(maxi(0, ceili((m.x - r.x - lage.x) / ZELLE - 0.5)), mini(nx, floori((m.x + r.x - lage.x) / ZELLE - 0.5) + 1)):
				if w != 0.0:
					var p := (Vector2(lage.x + (x + 0.5) * ZELLE, lage.y + (z + 0.5) * ZELLE) - m).rotated(w)
					if absf(p.x) > h.x or absf(p.y) > h.y:
						continue
				oben[z * nx + x] = maxf(oben[z * nx + x], hi.y)
	var bild := Image.create_from_data(nx, nz, false, Image.FORMAT_RF, oben.to_byte_array())
	dach = ImageTexture.create_from_image(bild)
	_baue(_regen, "res://grafik/regen.gdshader", TROPFEN[2])
	_baue(_spritzer, "res://grafik/spritzer.gdshader", SPRITZER[2])
	_regen.material_override.set_shader_parameter("wind", richtung)


func _baue(m: MultiMeshInstance3D, shader: String, zahl: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = zahl
	for i in zahl:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	mm.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400))  # ist immer rund um die Kamera
	m.multimesh = mm
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = load(shader)
	m.material_override.set_shader_parameter("dach", dach)
	m.material_override.set_shader_parameter("lage", lage)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func stelle(stufe: int) -> void:
	_regen.multimesh.visible_instance_count = TROPFEN[stufe]
	_regen.material_override.set_shader_parameter("breit", BREIT[stufe])
	_spritzer.multimesh.visible_instance_count = SPRITZER[stufe]
