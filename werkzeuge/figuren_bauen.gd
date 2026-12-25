extends SceneTree
## Backt die Figuren aus figuren_formen.glsl zu Netzen: grafik/figuren/<Gestalt>.res
## Godot --resolution 320x200 --path . -s werkzeuge/figuren_bauen.gd [-- <Gestalt> …]

## Teil: [Name, von, bis, Zellgröße]
const TEILE := [["rumpf", Vector3(-0.33, -0.09, -0.21), Vector3(0.33, 0.68, 0.27), 0.005], ["kopf", Vector3(-0.26, -0.21, -0.27), Vector3(0.26, 0.32, 0.28), 0.0038],
	["huefte", Vector3(-0.27, -0.32, -0.25), Vector3(0.27, 0.16, 0.25), 0.0054], ["schenkel", Vector3(-0.2, -0.5, -0.22), Vector3(0.2, 0.12, 0.22), 0.0066],
	["wade", Vector3(-0.21, -0.49, -0.23), Vector3(0.21, 0.08, 0.23), 0.0058], ["oberarm", Vector3(-0.11, -0.09, -0.11), Vector3(0.11, 0.32, 0.11), 0.0056],
	["unterarm", Vector3(-0.1, -0.06, -0.1), Vector3(0.1, 0.35, 0.1), 0.0044]]
const NAMEN := ["hoplit", "athene", "caesar", "medusa", "minotaur"]
const TOENE := ["f4f1ea", "dcd7cd", "ffffff", "d9ab4e", "2b2a28"]
const PLATZ := 300000

var rd: RenderingDevice
var shader: RID
var werk: RID
var _grob: ArrayMesh  # ohne Fernstufen, für Standbilder, die in die Karte eingebacken werden


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	rd = RenderingServer.create_local_rendering_device()
	var quelle := RDShaderSource.new()
	quelle.source_compute = FileAccess.get_file_as_string("res://werkzeuge/figuren_formen.glsl").replace("#[compute]\n", "")
	var spirv := rd.shader_compile_spirv_from_source(quelle)
	if spirv.compile_error_compute:
		print(spirv.compile_error_compute)
		quit(1)
		return
	shader = rd.shader_create_from_spirv(spirv)
	werk = rd.compute_pipeline_create(shader)
	DirAccess.make_dir_recursive_absolute("res://grafik/figuren")
	var nur := Array(OS.get_cmdline_user_args())
	for g in NAMEN.size():
		if nur and not NAMEN[g] in nur:
			continue
		var f := Resource.new()
		var summe := 0
		for t in TEILE.size():
			var n := _netz(g, t)
			f.set_meta(TEILE[t][0], n)
			f.set_meta(TEILE[t][0] + "_klein", _grob)
			summe += n.surface_get_array_index_len(0) / 3
		ResourceSaver.save(f, "res://grafik/figuren/%s.res" % NAMEN[g], ResourceSaver.FLAG_COMPRESS)
		print("%s: %d Dreiecke" % [NAMEN[g], summe])
	quit()


func _netz(gestalt: int, teil: int) -> ArrayMesh:
	var a: Array = TEILE[teil]
	var g: float = a[3]
	var n := Vector3i(((a[2] - a[1]) / g).ceil()) + Vector3i.ONE
	var bf := rd.storage_buffer_create(n.x * n.y * n.z * 4)
	var null_ := PackedByteArray()
	null_.resize(16)
	var bz := rd.storage_buffer_create(16, null_)
	var be := rd.storage_buffer_create(PLATZ * 48)
	var us: Array[RDUniform] = []
	for q: Array in [[0, bf], [1, bz], [2, be]]:
		var u := RDUniform.new()
		u.binding = q[0]
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.add_id(q[1])
		us.append(u)
	var satz := rd.uniform_set_create(us, shader, 0)
	for gang in 2:
		var pc := PackedFloat32Array([a[1].x, a[1].y, a[1].z, g]).to_byte_array()
		pc.append_array(PackedInt32Array([n.x, n.y, n.z, gang, gestalt, teil, PLATZ, 0]).to_byte_array())
		var l := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(l, werk)
		rd.compute_list_bind_uniform_set(l, satz, 0)
		rd.compute_list_set_push_constant(l, pc, pc.size())
		rd.compute_list_dispatch(l, ceili(n.x / 4.0), ceili(n.y / 4.0), ceili(n.z / 4.0))
		rd.compute_list_end()
		rd.submit()
		rd.sync()
	var zahl := mini(rd.buffer_get_data(bz).to_int32_array()[0], PLATZ)
	var roh := rd.buffer_get_data(be, 0, zahl * 48)
	var fl := roh.to_float32_array()
	var gz := roh.to_int32_array()
	for r: RID in [satz, bf, bz, be]:
		rd.free_rid(r)
	var wo := {}
	var orte := PackedVector3Array()
	var nor := PackedVector3Array()
	var farben := PackedColorArray()
	var uv := PackedVector2Array()
	for i in zahl:
		var o := i * 12
		wo[gz[o + 3]] = i
		orte.append(Vector3(fl[o], fl[o + 1], fl[o + 2]))
		nor.append(Vector3(fl[o + 4], fl[o + 5], fl[o + 6]))
		var m := int(fl[o + 8])
		var c := Color(TOENE[m])
		farben.append(Color(c.r, c.g, c.b, fl[o + 9]))
		uv.append(Vector2(1.0 if m == 2 else 0.0, 1.0 if m == 3 else 0.0))
	var sprung := [1, n.x, n.x * n.y]
	var idx := PackedInt32Array()
	for i in zahl:
		var o := i * 12
		var kanten := gz[o + 7]
		var z := gz[o + 3]
		for ax in 3:
			if not kanten & (1 << ax):
				continue
			var u: int = sprung[(ax + 1) % 3]
			var v: int = sprung[(ax + 2) % 3]
			var p := [wo.get(z, -1), wo.get(z - u, -1), wo.get(z - u - v, -1), wo.get(z - v, -1)]
			if -1 in p:
				continue
			if not kanten & (8 << ax):
				p.reverse()
			if orte[p[0]].distance_squared_to(orte[p[2]]) < orte[p[1]].distance_squared_to(orte[p[3]]):
				idx.append_array([p[0], p[2], p[1], p[0], p[3], p[2]])
			else:
				idx.append_array([p[1], p[3], p[2], p[1], p[0], p[3]])
	var werte := []
	werte.resize(Mesh.ARRAY_MAX)
	werte[Mesh.ARRAY_VERTEX] = orte
	werte[Mesh.ARRAY_NORMAL] = nor
	werte[Mesh.ARRAY_COLOR] = farben
	werte[Mesh.ARRAY_TEX_UV] = uv
	werte[Mesh.ARRAY_INDEX] = idx
	return _stufen(werte, a[0])


## Vereinfacht flache Stellen und legt gröbere Stufen für die Ferne an
func _stufen(werte: Array, name_: String) -> ArrayMesh:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, werte)
	im.generate_lods(25.0, 60.0, [])
	var stufen := {}
	var voll: int = werte[Mesh.ARRAY_INDEX].size()
	var grund: PackedInt32Array = werte[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		var i := im.get_surface_lod_indices(0, l)
		if grund.size() == voll and i.size() <= voll * 0.24:
			grund = i
		elif grund.size() < voll and i.size() < grund.size():
			stufen[im.get_surface_lod_size(0, l)] = i
	werte[Mesh.ARRAY_INDEX] = grund
	_entruempele(werte, stufen)
	grund = werte[Mesh.ARRAY_INDEX]
	var klein := grund
	for q: PackedInt32Array in stufen.values():
		if klein.size() > voll * 0.06:
			klein = q
	var alle: Dictionary = {}
	var sparsam := werte.duplicate()  # nur die Ecken, die noch gebraucht werden
	for e in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		sparsam[e] = werte[e].duplicate()
		sparsam[e].clear()
	var neu := PackedInt32Array()
	for i in klein:
		if not alle.has(i):
			alle[i] = alle.size()
			for e in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
				sparsam[e].append(werte[e][i])
		neu.append(alle[i])
	sparsam[Mesh.ARRAY_INDEX] = neu
	_grob = ArrayMesh.new()
	_grob.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sparsam)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, werte, [], stufen)
	print("  %s %d -> %d, %d Stufen" % [name_, voll / 3, grund.size() / 3, stufen.size()])
	return m


## Ecken, die keine Stufe mehr braucht, fallen weg
func _entruempele(werte: Array, stufen: Dictionary) -> void:
	var neu := {}
	var alt := []
	for e in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		alt.append(werte[e].duplicate())
		werte[e].clear()
	var um := func(liste: PackedInt32Array) -> PackedInt32Array:
		var aus := PackedInt32Array()
		for i in liste:
			if not neu.has(i):
				neu[i] = neu.size()
			aus.append(neu[i])
		return aus
	werte[Mesh.ARRAY_INDEX] = um.call(werte[Mesh.ARRAY_INDEX])
	for k: float in stufen:
		stufen[k] = um.call(stufen[k])
	var q := 0
	for e in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		var ziel: Variant = alt[q].duplicate()
		ziel.resize(neu.size())
		for i: int in neu:
			ziel[neu[i]] = alt[q][i]
		werte[e] = ziel
		q += 1
