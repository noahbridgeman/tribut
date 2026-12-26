extends SceneTree
## Schreibt alle Netze einer Karte in eine Datei, die werkzeuge/vorschau.sh zeichnet. Nicht direkt starten.
func zz(p: Vector3) -> float: return fposmod(sin(p.dot(Vector3(12.9, 78.2, 37.7))) * 43758.5, 1.0)
func we(p: Vector2) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector2(3, 3) - 2 * f)
	var h := func(a: float, b: float) -> float: return zz(Vector3(i.x + a, 0, i.y + b))
	return lerpf(lerpf(h.call(0, 0), h.call(1, 0), f.x), lerpf(h.call(0, 1), h.call(1, 1), f.x), f.y)
func farbe(c: Color, p: Vector3) -> Color:
	var g := we(Vector2(p.x, p.z) * 0.8) * 0.65 + we(Vector2(p.x, p.z) * 2.6) * 0.35
	var pp := Vector2(p.x, p.z)
	var m := c.a + (we(pp * 1.3) - 0.5) * 0.34 + (we(pp * 5) - 0.5) * 0.2 + (we(pp * 19) - 0.5) * 0.14
	var b := c.srgb_to_linear() * (1 + (g - 0.5) * 0.28)
	var gr := Color("a9b84a").srgb_to_linear()
	var q := gr * (0.8 + 0.36 * g + 0.1 * we(pp * 3.1))
	b = b.lerp(b.lerp(gr, 0.5) * Color(1.04, 1, 0.86), smoothstep(0.24, 0.52, m)).lerp(q, smoothstep(0.46, 0.76, m))
	b.a = 1
	return b
func _init() -> void:
	var zeit := Time.get_ticks_msec()
	var was := OS.get_cmdline_user_args()[1]
	var s: Node3D = Kartenbild.fuer(Karte.lade(was.get_file().get_basename())) if was.contains("orte") else load(was).new()
	if OS.get_environment("DUENN"): s.stelle_laub(0)
	print("Bauzeit ms ", Time.get_ticks_msec() - zeit)
	if s and "_lampen" in s:
		var lf := FileAccess.open(OS.get_cmdline_user_args()[0] + ".lampen", FileAccess.WRITE)
		for l: OmniLight3D in s._lampen:
			var lc := l.light_color.srgb_to_linear() * l.light_energy
			lf.store_line("%f %f %f %f %f %f %f" % [l.position.x, l.position.y, l.position.z, lc.r, lc.g, lc.b, l.omni_range])
	var zahl := {}
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var kk: String = m.name.get_slice("_", 0) + ("_" + m.name.get_slice("_", 1) if m.name.begins_with("fern") else "")
		if m.mesh is ArrayMesh: zahl[kk] = zahl.get(kk, 0) + m.mesh.surface_get_array_len(0) / 3
	print(zahl)
	if was.contains("orte"):
		var x := 0
		for q: Array in [["hoplit", Vector3(-2.5, 0, 0.5), 0.6, "blau"], ["medusa", Vector3(6.2, 0, -1.5), 2.4, "rot"]]:
			var fi := Figur.new(Figur.FARBEN[q[3]], true, q[0])
			var sq := Spieler.new(0)
			sq.neu(q[1], q[2])
			sq.ruesten("wolf")
			s.add_child(fi)
			fi.zeige(sq, 0.02)
	var d := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	var k := Sicht.new()
	k.arme.setze("hoplit", Color("3f7fd0"))
	var sp := Spieler.new(0)
	sp.neu(Vector3.ZERO, 0.0)
	sp.ruesten("luchs")
	for i in 40: k.zeige(sp, 0.03, Vector2.ZERO)
	var n := 0
	for w: Node3D in ([s, k] if OS.get_cmdline_user_args()[1].contains("mit_hand") else [s]):
		for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
			var mat := m.material_override as ShaderMaterial
			if "rauch" in str(m.name) or (mat is ShaderMaterial and mat.shader and "rauch" in mat.shader.resource_path) or mat == null or m.mesh == null or not m.mesh is ArrayMesh: continue
			var t := Transform3D.IDENTITY
			var q: Node = m
			var da := true
			while q is Node3D and q != k:
				t = q.transform * t
				da = da and q.visible
				q = q.get_parent()
			if not da: continue
			var a: Array = m.mesh.surface_get_arrays(0)
			var pi: PackedVector3Array = a[0]
			var ni: PackedVector3Array = a[1]
			var ix = a[Mesh.ARRAY_INDEX]
			var p := PackedVector3Array(); var no := PackedVector3Array(); var c := PackedColorArray()
			var art := mat.shader.resource_path.get_file()
			var fa = mat.get_shader_parameter("farbe")
			for i in (ix.size() if ix else pi.size()):
				var j: int = ix[i] if ix else i
				var bb = a[Mesh.ARRAY_CUSTOM0]
				p.append(t * (pi[j] + (Vector3(bb[j * 3], bb[j * 3 + 1], bb[j * 3 + 2]) if bb and OS.get_environment("DUENN") else Vector3.ZERO)))
				if m.name == "rauch":
					var ph: float = a[3][j].a
					var tt := fposmod(0.31 * 0.17 + ph, 1.0)
					var rr := 0.17 * smoothstep(0.0, 0.45, tt) * smoothstep(1.0, 0.6, tt) + 0.03 * (1 - tt)
					p[-1] = t * (pi[j] * rr + Vector3(0.55 * tt * tt + 0.07 * sin(tt * 9 + ph * 20), 1.9 * tt, 0.25 * tt * tt))
				no.append((t.basis * ni[j]).normalized())
				var cc: Color = a[3][j] if a[3] else Color.WHITE
				if m.name.contains("boden") and i % 3 == 0 and Vector2(p[i if i < p.size() else 0].x, 0).x < 999:
					pass
				if art == "statue.gdshader":
					cc = cc.srgb_to_linear() * (fa.srgb_to_linear() if cc.a < 0.5 else Color.WHITE)
				elif art == "waffe.gdshader":
					var h: Color = fa.srgb_to_linear()
					cc = (h * lerpf(0.8, 1.15, smoothstep(-1, 1, ni[j].y))).lerp(h * 1.7 + Color(0.06, 0.06, 0.06), 1 - cc.a)
				else:
					if m.name.contains("boden"): cc = Color(cc.lerp(Color("a9b84a"), smoothstep(0.42, 0.55, cc.a)), 1)
					cc = cc.srgb_to_linear()
				if m.name == "rauch": cc = Color(0.65, 0.63, 0.67)
				cc.a = 1
				c.append(cc)
			if m.name.contains("boden"):
				p = PackedVector3Array(); no = PackedVector3Array(); c = PackedColorArray()
				for i in range(0, pi.size(), 3):
					var o := pi[i]
					var k8 := int(OS.get_environment("FEIN")) if OS.get_environment("FEIN") and not m.name.begins_with("fern") else 10 if not m.name.begins_with("fern") else 4
					var ec := func(u: int, v: int) -> void:
						var x := float(u) / k8
						var y := float(v) / k8
						p.append(pi[i] * (1 - x - y) + pi[i + 1] * x + pi[i + 2] * y)
						no.append((ni[i] * (1 - x - y) + ni[i + 1] * x + ni[i + 2] * y).normalized())
						c.append(farbe(a[3][i] * (1 - x - y) + a[3][i + 1] * x + a[3][i + 2] * y, p[-1]))
					for u in k8:
						for v in k8 - u:
							ec.call(u, v); ec.call(u + 1, v); ec.call(u, v + 1)
							if u + v < k8 - 1:
								ec.call(u + 1, v); ec.call(u + 1, v + 1); ec.call(u, v + 1)
			if t.basis.determinant() < 0:
				for i in range(0, p.size(), 3):
					var x := p[i + 1]; p[i + 1] = p[i + 2]; p[i + 2] = x
					x = no[i + 1]; no[i + 1] = no[i + 2]; no[i + 2] = x
					var y := c[i + 1]; c[i + 1] = c[i + 2]; c[i + 2] = y
			if w == k: # vor alles schieben, eigenes Sichtfeld
				var g := tan(deg_to_rad(31.0)) / tan(deg_to_rad(29.0))
				for i in p.size(): p[i] = Vector3(p[i].x * g, p[i].y * g, p[i].z) + Vector3(0, 1.64, 0)
			d.store_32(p.size())
			d.store_32(1 if m.name.contains("blatt") else (2 if m.name.contains("glut") else 0))
			d.store_buffer(p.to_byte_array())
			d.store_buffer(no.to_byte_array())
			d.store_buffer(c.to_byte_array())
			n += p.size() / 3
	print("Dreiecke ", n)
	quit()
