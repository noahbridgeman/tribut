class_name Lampennetz
## Verteilt die festen Lampen einer Karte auf Zellen im Raum, siehe lampen.gdshaderinc. Wände, Böden und Blätter rechnen ihr
## Lampenlicht daraus selbst. Figuren, Waffen und alles andere beleuchtet weiter Godot mit denselben Lampen.

const ZELLE := 1.0
const EBENE := 1 << 9  # was selbst rechnet, liegt nur auf dieser Ebene, die Lampen lassen sie aus
const STOFFE := ["matt", "putz", "boden", "blatt"]

var ort := PackedVector4Array()
var licht := PackedVector4Array()
var netz: ImageTexture3D
var von := Vector3.ZERO
var mass := Vector3i.ZERO
var fach := 0


## flackern: diese Lampen ändern sich im Spiel und bleiben ganz bei Godot
func _init(bild: Node3D, flackern: Array) -> void:
	var lampen: Array = bild.find_children("*", "OmniLight3D", true, false).filter(func(l: OmniLight3D) -> bool:
		return l not in flackern and not l.shadow_enabled and l.visible and l.light_energy > 0.0)
	if lampen.is_empty() or lampen.size() > 64:
		return
	var a := Vector3.INF
	var b := -Vector3.INF
	for l: OmniLight3D in lampen:
		var r := Vector3.ONE * l.omni_range
		a = a.min(l.position - r)
		b = b.max(l.position + r)
		var c := l.light_color.srgb_to_linear() * l.light_energy
		ort.append(Vector4(l.position.x, l.position.y, l.position.z, 1.0 / l.omni_range))
		licht.append(Vector4(c.r, c.g, c.b, l.omni_attenuation))
		l.light_cull_mask &= ~EBENE
	von = a.floor()
	mass = Vector3i(((b - von) / ZELLE).ceil())
	var liste: Array[PackedByteArray] = []
	liste.resize(mass.x * mass.y * mass.z)
	for i in lampen.size():
		var l: OmniLight3D = lampen[i]
		var p := l.position - von
		var r := l.omni_range
		var ab := Vector3i(((p - Vector3.ONE * r) / ZELLE).floor()).max(Vector3i.ZERO)
		var bis := Vector3i(((p + Vector3.ONE * r) / ZELLE).floor()).min(mass - Vector3i.ONE)
		for z in range(ab.z, bis.z + 1):
			for y in range(ab.y, bis.y + 1):
				for x in range(ab.x, bis.x + 1):
					var ecke := Vector3(x, y, z) * ZELLE
					if p.distance_squared_to(p.clamp(ecke, ecke + Vector3.ONE * ZELLE)) < r * r:
						liste[x + mass.x * (y + mass.y * z)].append(i + 1)
	for q in liste:
		fach = maxi(fach, ceili(q.size() / 4.0))
	var schichten: Array[Image] = []
	for z in mass.z:
		var bytes := PackedByteArray()
		bytes.resize(mass.x * mass.y * fach * 4)
		for k in mass.x * mass.y:
			var q := liste[k + mass.x * mass.y * z]
			for i in q.size():
				bytes[k * fach * 4 + i] = q[i]
		schichten.append(Image.create_from_data(mass.x * fach, mass.y, false, Image.FORMAT_RGBA8, bytes))
	netz = ImageTexture3D.new()
	netz.create(Image.FORMAT_RGBA8, mass.x * fach, mass.y, mass.z, false, schichten)
	ort.resize(64)
	licht.resize(64)
	for m: MeshInstance3D in bild.find_children("*", "MeshInstance3D", true, false):
		if STOFFE.any(func(s: String) -> bool: return m.material_override == Neubild.werk(s)):
			m.layers = EBENE


## Die Stoffe teilen sich alle Karten, darum gilt das jeweils für die Karte, die gerade zu sehen ist
func an() -> void:
	for s: String in STOFFE:
		var m := Neubild.werk(s)
		m.set_shader_parameter("lampen_fach", fach)
		if fach:
			m.set_shader_parameter("lampe_ort", ort)
			m.set_shader_parameter("lampe_licht", licht)
			m.set_shader_parameter("lampen_netz", netz)
			m.set_shader_parameter("lampen_von", Vector4(von.x, von.y, von.z, 1.0 / ZELLE))
			m.set_shader_parameter("lampen_mass", mass)
