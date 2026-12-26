extends SceneTree
## Schreibt Hände (eigene Sicht) und Figuren als Netze, die werkzeuge/vorschau/draussen.swift zusammen mit einer Karte zeichnet.
## Ohne Fenster: Godot --headless --audio-driver Dummy --path . -s werkzeuge/vorschau_figuren.gd -- <Ordner> [ego|figur|nah]
## AUGE und ZIEL als x,y,z legen fest, wo die Kamera steht. BILD_FOV ist ihr senkrechtes Sichtfeld.

const EGO := [["wolf", ""], ["wolf", "laden"], ["luchs", ""], ["wiesel", ""], ["falke", ""], ["hirsch", ""], ["keiler", ""], ["dachs", ""], ["baer", ""],
	["adler", ""], ["uhu", ""], ["marder", ""], ["karpfen", ""], ["karpfen", "schild"], ["igel", ""], ["wolf", "schlag"], ["karpfen", "faeuste"], ["wolf", "granate"], ["wolf", "zielen"], ["adler", "laden"], ["falke", "zielen"], ["hirsch", "zielen"], ["baer", "zielen"], ["uhu", "zielen"], ["adler", "zielen"]]

var ordner := ""
var nur := PackedStringArray()


func _vek(n: String, sonst: Vector3) -> Vector3:
	var s := OS.get_environment(n)
	if s == "":
		return sonst
	var t := s.split_floats(",")
	return Vector3(t[0], t[1], t[2])


func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	ordner = arg[0]
	if OS.get_environment("NUR"):
		nur = OS.get_environment("NUR").split(",")
	var was := arg[1] if arg.size() > 1 else "ego"
	if was == "ego":
		_ego()
	elif was == "figur":
		_figuren()
	quit()


func _ego() -> void:
	var auge := _vek("AUGE", Vector3(6.1, 1.64, 5.2))
	var blick := Transform3D(Basis.IDENTITY, auge).looking_at(_vek("ZIEL", Vector3(3.4, 1.9, 2.2)))
	var g := tan(deg_to_rad(float(OS.get_environment("BILD_FOV")) if OS.get_environment("BILD_FOV") else 72.5) / 2.0) / tan(deg_to_rad(29.0))
	blick.basis = blick.basis * Basis.from_scale(Vector3(g, g, 1))
	for q: Array in EGO:
		if nur and not (q[0] + ("_" + q[1] if q[1] else "")) in nur:
			continue
		var k := Sicht.new()
		k.setze("hoplit", Figur.FARBEN["blau"])
		var s := Spieler.new(0)
		s.neu(Vector3.ZERO, 0.0)
		s.ruesten(q[0])
		match q[1]:
			"laden": s.laden = s.laden_dauer * 0.7
			"zielen":
				s.will_zielen = true
				s.anlegen = 1.0
			"schild": s.anlegen = 1.0
			"granate": s.holt_aus = Werte.GRANATE
			"faeuste": s.messer = 0
		for i in 60:
			k.zeige(s, 0.03, Vector2.ZERO)
		if q[1] == "schlag":
			k.schlag()
			for i in 4:
				k.zeige(s, 0.03, Vector2.ZERO)
		var d := FileAccess.open("%s/ego_%s%s.bin" % [ordner, q[0], "_" + q[1] if q[1] else ""], FileAccess.WRITE)
		_schreibe(d, k, blick, true)
		k.free()


## Fünf Gestalten nebeneinander, dazu einzelne in Bewegung
func _figuren() -> void:
	var ort := _vek("ORT", Vector3.ZERO)
	var farben := ["blau", "rot", "gelb", "gruen", "orange"]
	var dreh := float(OS.get_environment("DREH")) if OS.get_environment("DREH") else 0.0
	for art: String in ["stehen", "laufen", "hinten", "ruhe"]:
		var d := FileAccess.open("%s/figur_%s.bin" % [ordner, art], FileAccess.WRITE)
		var i := 0
		for id: String in Figur.GESTALTEN:
			var f := Figur.new(Figur.FARBEN[farben[i]], art != "ruhe", id)
			var s := Spieler.new(0)
			var yaw := dreh + PI + (0.35 if art == "stehen" else (0.5 if art == "laufen" else 3.0))
			s.neu(ort + Basis(Vector3.UP, dreh) * Vector3((i - 2) * 0.98, 0, 0), yaw)
			s.ruesten(["wolf", "wiesel", "adler", "falke", "luchs"][i])
			if art == "laufen":
				s.tempo = Basis(Vector3.UP, yaw) * Vector3(0, 0, -6.0)
				s.boden = true
				s.sprintet = i % 2 == 1
			for n in 22 + i * 3:
				f.zeige(s, 0.016)
			_schreibe(d, f, Transform3D.IDENTITY, false)
			f.free()
			i += 1


func _schreibe(d: FileAccess, wurzel: Node3D, davor: Transform3D, hand: bool) -> void:
	var zahl := 0
	for m: MeshInstance3D in wurzel.find_children("*", "MeshInstance3D", true, false):
		var mat := m.material_override as ShaderMaterial
		if mat == null or not m.mesh is ArrayMesh:
			continue
		var t := Transform3D.IDENTITY
		var q: Node = m
		var da := true
		while q is Node3D and (q != wurzel or not hand):
			t = q.transform * t
			da = da and q.visible
			q = q.get_parent()
		if not da:
			continue
		var art := mat.shader.resource_path.get_file()
		var fa: Color = mat.get_shader_parameter("farbe")
		fa = fa.srgb_to_linear()
		for sf in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(sf)
			var ix: Variant = a[Mesh.ARRAY_INDEX]
			var p := PackedVector3Array()
			var no := PackedVector3Array()
			var c := PackedColorArray()
			var spiegel := t.basis.determinant() < 0.0
			var zu := (davor.basis * t.basis).inverse().transposed()
			for i in (ix.size() if ix else a[0].size()):
				var e: int = i if not spiegel else i - i % 3 + [0, 2, 1][i % 3]
				var j: int = ix[e] if ix else e
				p.append(davor * (t * a[0][j]))
				var n: Vector3 = (zu * a[1][j]).normalized()
				no.append(n)
				var cc: Color = a[3][j] if a[3] else Color.WHITE
				if art == "statue.gdshader":
					cc = Color(pow(cc.r, 2.2), pow(cc.g, 2.2), pow(cc.b, 2.2), cc.a)
					cc = fa * 1.12 if cc.a < 0.5 else cc
					if hand:
						var hin := n.dot(Vector3(0.35, 0.85, 0.4).normalized()) * 0.5 + 0.5
						cc *= Color(0.36, 0.34, 0.4).lerp(Color(0.74, 0.71, 0.66), hin)
				else:
					var f := fa * Color(cc.r, cc.g, cc.b)
					cc = (f * lerpf(0.8, 1.15, smoothstep(-1, 1, a[1][j].y))).lerp(f * 1.7 + Color(0.06, 0.06, 0.06), 1.0 - cc.a)
				cc.a = 1.0
				c.append(cc)
			d.store_32(p.size())
			d.store_32(0)
			d.store_buffer(p.to_byte_array())
			d.store_buffer(no.to_byte_array())
			d.store_buffer(c.to_byte_array())
			zahl += p.size() / 3
	print(d.get_path().get_file(), " Dreiecke ", zahl)
