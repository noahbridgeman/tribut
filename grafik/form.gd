class_name Form
extends RefCounted
## Baut die Formen des neuen Stils: leicht schiefe Blöcke mit weichen Kanten, Ziegel, Blätter, Gras.
## Farbe steckt in den Ecken, es gibt keine Bilder. Alle Fasen liegen innerhalb der Form, nie außerhalb.

var lage := Transform3D.IDENTITY
var biegen := Callable()  # verbiegt alles, was danach kommt, etwa ein ganzes Haus
var wuerfel := RandomNumberGenerator.new()
var _p := {}
var _n := {}
var _c := {}
## Nur für „blatt“: So weit rückt jede Ecke nach außen, wenn die Hälfte der Blätter fehlt (niedrige Stufen).
var _breiter := {}
var _blatt_nr := 0


func _init() -> void:
	wuerfel.seed = 11


func z(a: float, b: float) -> float:
	return wuerfel.randf_range(a, b)


func _ort(v: Vector3) -> Vector3:
	v = lage * v
	return biegen.call(v) if biegen.is_valid() else v


## Dreht sich selbst so, dass es zu seinen Normalen zeigt
func tri(id: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cc: Color, da := Vector3.ZERO, db := Vector3.ZERO, dc := Vector3.ZERO) -> void:
	if not _p.has(id):
		_p[id] = PackedVector3Array()
		_n[id] = PackedVector3Array()
		_c[id] = PackedColorArray()
		if id == "blatt":
			_breiter[id] = PackedVector3Array()
	if (c - a).cross(b - a).dot(na + nb + nc) < 0.0:
		var t := b
		b = c
		c = t
		t = nb
		nb = nc
		nc = t
		var k := cb
		cb = cc
		cc = k
		t = db
		db = dc
		dc = t
	_p[id].append_array(PackedVector3Array([_ort(a), _ort(b), _ort(c)]))
	var g := lage.basis
	_n[id].append_array(PackedVector3Array([(g * na).normalized(), (g * nb).normalized(), (g * nc).normalized()]))
	_c[id].append_array(PackedColorArray([ca, cb, cc]))
	if id == "blatt":
		_breiter[id].append_array(PackedVector3Array([g * da, g * db, g * dc]))


func platt(id: String, p: PackedVector3Array, n: Vector3, c: Color) -> void:
	for i in range(1, p.size() - 1):
		tri(id, p[0], p[i], p[i + 1], n, n, n, c, c, c)


## Zerlegt große Netze in Kacheln, damit wegfällt, was hinter dem Rücken liegt. Schlüssel: Stoff_x_z
func kacheln(weit: float) -> Dictionary:
	var alt := [_p, _n, _c, _breiter]
	_breiter = {}
	_p = {}
	_n = {}
	_c = {}
	for id: String in alt[0]:
		var p: PackedVector3Array = alt[0][id]
		var n: PackedVector3Array = alt[1][id]
		var c: PackedColorArray = alt[2][id]
		var ab := 0  # ab hier liegt alles in derselben Kachel
		var ax := 0
		var az := 0
		for i in range(0, p.size(), 3):
			var kx := floori(p[i].x / weit)
			var kz := floori(p[i].z / weit)
			if kx == ax and kz == az and i > 0:
				continue
			if i > ab:
				_haenge_an("%s_%d_%d" % [id, ax, az], p, n, c, ab, i, alt[3].get(id))
			ab = i
			ax = kx
			az = kz
		_haenge_an("%s_%d_%d" % [id, ax, az], p, n, c, ab, p.size(), alt[3].get(id))
	return netze()


func _haenge_an(k: String, p: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, ab: int, bis: int, breiter: Variant) -> void:
	if breiter != null:
		if not _breiter.has(k):
			_breiter[k] = PackedVector3Array()
		_breiter[k].append_array(breiter.slice(ab, bis))
	if not _p.has(k):
		_p[k] = PackedVector3Array()
		_n[k] = PackedVector3Array()
		_c[k] = PackedColorArray()
	_p[k].append_array(p.slice(ab, bis))
	_n[k].append_array(n.slice(ab, bis))
	_c[k].append_array(c.slice(ab, bis))


## Färbt nach, was unter einem Dach liegt. unter(Ort) -> 0..1
func daempfe(unter: Callable, ton: Color) -> void:
	var teile := []  # [Stoff, ab, bis]
	for id: String in _p:
		for ab in range(0, _p[id].size(), 24000):
			teile.append([id, ab, mini(ab + 24000, _p[id].size())])
	var neu := []
	neu.resize(teile.size())
	var eins := func(nr: int) -> void:
		var t: Array = teile[nr]
		var p: PackedVector3Array = _p[t[0]]
		var n: PackedVector3Array = _n[t[0]]
		var c: PackedColorArray = _c[t[0]].slice(t[1], t[2])
		for i in c.size():
			var u: float = unter.call(p[t[1] + i] + n[t[1] + i] * 0.2)
			if u > 0.0:
				var a := c[i].a
				c[i] = c[i] * Color.WHITE.lerp(ton, u)
				c[i].a = a
		neu[nr] = c
	# Stückweise auf alle Kerne verteilt
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(eins, teile.size(), -1, true))
	for id: String in _p:
		_c[id] = PackedColorArray()
	for k in teile.size():
		_c[teile[k][0]].append_array(neu[k])


## Gleiche Ecken werden zusammengelegt, dann rechnet die Grafikkarte jede nur einmal. Für Schatten und Tiefe gibt es
## dazu ein Netz nur aus Orten. Darin fallen viel mehr Ecken zusammen, zu sehen ist davon nichts.
func netze() -> Dictionary:
	var ids := _p.keys()
	var fertige := []  # je [Ecken, Ecken für den Schatten]
	fertige.resize(ids.size())
	var eins := func(nr: int) -> void:
		var id: String = ids[nr]
		if _breiter.has(id) or _p[id].is_empty():
			return
		var voll := []
		voll.resize(Mesh.ARRAY_MAX)
		voll[Mesh.ARRAY_VERTEX] = _p[id]
		var orte := voll.duplicate()
		voll[Mesh.ARRAY_NORMAL] = _n[id]
		voll[Mesh.ARRAY_COLOR] = _c[id]
		var paar := []
		for a: Array in [voll, orte]:
			var st := SurfaceTool.new()
			st.create_from_arrays(a)
			st.index()
			st.optimize_indices_for_cache()
			paar.append(st.commit_to_arrays())
		fertige[nr] = paar
	if ids:
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(eins, ids.size(), -1, true))
	var r := {}
	for nr in ids.size():
		var id: String = ids[nr]
		if fertige[nr]:
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fertige[nr][0])
			m.shadow_mesh = ArrayMesh.new()
			m.shadow_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fertige[nr][1])
			r[id] = m
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _p[id]
		a[Mesh.ARRAY_NORMAL] = _n[id]
		a[Mesh.ARRAY_COLOR] = _c[id]
		var m := ArrayMesh.new()
		var art := 0
		if _breiter.has(id):
			a[Mesh.ARRAY_CUSTOM0] = _breiter[id].to_byte_array().to_float32_array()
			art = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, art)
		r[id] = m
	return r


# --- Blöcke aus Schnittebenen ---

static func _schnitt(fl: Array, n: Vector3, d: float) -> Array:
	var neu := []
	var kante := PackedVector3Array()
	for f: PackedVector3Array in fl:
		var q := PackedVector3Array()
		for i in f.size():
			var a := f[i]
			var b := f[(i + 1) % f.size()]
			var da := n.dot(a) - d
			var db := n.dot(b) - d
			if da <= 0.0:
				q.append(a)
			if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
				var s := a.lerp(b, da / (da - db))
				q.append(s)
				kante.append(s)
		if q.size() > 2:
			neu.append(q)
	if kante.size() > 2:
		var m := Vector3.ZERO
		for k in kante:
			m += k / kante.size()
		var u := (kante[0] - m).normalized()
		var v := n.cross(u)
		var l := Array(kante)
		l.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2((a - m).dot(v), (a - m).dot(u)) < atan2((b - m).dot(v), (b - m).dot(u)))
		var q := PackedVector3Array()
		for k: Vector3 in l:
			if q.is_empty() or (k.distance_to(q[-1]) > 0.002 and k.distance_to(q[0]) > 0.002):
				q.append(k)
		if q.size() > 2:
			neu.append(q)
	return neu


static func _quader(a: Vector3, b: Vector3) -> Array:
	var r := []
	for ax in 3:
		for s in 2:
			var q := PackedVector3Array()
			for e: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var v := Vector3.ZERO
				v[ax] = b[ax] if s else a[ax]
				v[(ax + 1) % 3] = b[(ax + 1) % 3] if e[0] else a[(ax + 1) % 3]
				v[(ax + 2) % 3] = b[(ax + 2) % 3] if e[1] else a[(ax + 2) % 3]
				q.append(v)
			r.append(q)
	return r


## Vielflächner mit weichen Kanten. oben: Farbe der nach oben zeigenden Flächen
func koerper(id: String, fl: Array, fase: float, farbe: Color, oben: Color, streu := 0.05) -> void:
	# Ecken, die fast aufeinander liegen, werden eine. Sonst finden sich Nachbarflächen nicht, und es bleiben Lücken.
	var punkte := PackedVector3Array()
	var rein := []
	var mitte := Vector3.ZERO
	for f: PackedVector3Array in fl:
		var ids := PackedInt32Array()
		for v in f:
			var k := -1
			for i in punkte.size():
				if punkte[i].distance_squared_to(v) < 0.000016:
					k = i
					break
			if k < 0:
				k = punkte.size()
				punkte.append(v)
				mitte += v
			if not k in ids:
				ids.append(k)
		if ids.size() > 2:
			rein.append(ids)
	mitte /= punkte.size()
	var kanten := {}
	var ecken := {}
	for ids: PackedInt32Array in rein:
		var f := PackedVector3Array()
		for k in ids:
			f.append(punkte[k])
		var n := Vector3.ZERO
		for i in f.size():
			n += (f[i] - f[0]).cross(f[(i + 1) % f.size()] - f[0])
		if n.length() < 0.0000001:
			continue
		n = n.normalized()
		if n.dot(f[0] - mitte) < 0.0:
			n = -n
		var c := farbe.lerp(oben, smoothstep(0.35, 0.9, (lage.basis * n).normalized().y))
		c = c.lightened(z(0, streu)) if wuerfel.randf() > 0.5 else c.darkened(z(0, streu))
		var q := PackedVector3Array()
		for i in f.size():
			var v := f[i]
			var a := f[(i + f.size() - 1) % f.size()] - v
			var b := f[(i + 1) % f.size()] - v
			var la := a.length()
			var lb := b.length()
			var s := maxf(a.normalized().cross(b.normalized()).length(), 0.25)
			q.append(v + (a / la + b / lb) * minf(fase / s, minf(la, lb) * 0.42))
		platt(id, q, n, c)
		for i in f.size():
			var j := (i + 1) % f.size()
			var ka := ids[i]
			var kb := ids[j]
			var kk := Vector2i(mini(ka, kb), maxi(ka, kb))
			var e := [q[i], q[j], n, c] if ka < kb else [q[j], q[i], n, c]
			if kanten.has(kk):
				var g: Array = kanten[kk]
				var stark := 0.5 * smoothstep(0.92, 0.5, n.dot(g[2]))  # nur echte Kanten sind heller
				var hell := func(x: Color) -> Color: return x.lerp(oben.lightened(0.25), stark)
				var c1: Color = hell.call(g[3])
				var c2: Color = hell.call(c)
				tri(id, g[0], g[1], e[1], g[2], g[2], n, c1, c1, c2)
				tri(id, g[0], e[1], e[0], g[2], n, n, c1, c2, c2)
			else:
				kanten[kk] = e
			if not ecken.has(ka):
				ecken[ka] = []
			ecken[ka].append([q[i], n, c])
	for k: int in ecken:
		var l: Array = ecken[k]
		if l.size() < 3:
			continue
		var n := Vector3.ZERO
		var m := Vector3.ZERO
		for e: Array in l:
			n += e[1]
			m += e[0] / l.size()
		n = n.normalized()
		var u := n.cross(Vector3(0.31, 0.77, 0.55)).normalized()
		var v := n.cross(u)
		l.sort_custom(func(a: Array, b: Array) -> bool: return atan2((a[0] - m).dot(v), (a[0] - m).dot(u)) < atan2((b[0] - m).dot(v), (b[0] - m).dot(u)))
		for i in range(1, l.size() - 1):
			tri(id, l[0][0], l[i][0], l[i + 1][0], l[0][1], l[i][1], l[i + 1][1], l[0][2], l[i][2], l[i + 1][2])


## Behauener Stein im Kasten a bis b: schiefe Seiten, abgeschlagene Ecken und Kanten
func stein(id: String, a: Vector3, b: Vector3, farbe: Color, oben: Color, schief := 0.06, schnitte := 4, fase := 0.03) -> void:
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	var fl := _quader(a, b)
	var kl := minf(h.x, minf(h.y, h.z))
	for ax in 3:
		for s: float in [-1.0, 1.0]:
			if ax == 1 and s < 0.0:
				continue
			var n := Vector3(z(-schief, schief), z(-schief, schief), z(-schief, schief))
			n[ax] = s
			n = n.normalized()
			var e := Vector3(signf(n.x) * h.x, signf(n.y) * h.y, signf(n.z) * h.z)
			fl = _schnitt(fl, n, n.dot(m + e) - (absf(n.x) * h.x + absf(n.y) * h.y + absf(n.z) * h.z - h[ax]) * 0.9)
	for i in schnitte:
		var e := Vector3(1 if wuerfel.randf() > 0.5 else -1, 1 if wuerfel.randf() > 0.3 else -1, 1 if wuerfel.randf() > 0.5 else -1)
		var n := Vector3(e.x * z(0.1, 1.0), e.y * z(0.2, 1.0), e.z * z(0.1, 1.0))
		if wuerfel.randf() > 0.5:
			n[wuerfel.randi() % 3] *= 0.12
		n = n.normalized()
		fl = _schnitt(fl, n, n.dot(m + e * h) - kl * z(0.12, 0.5))
	koerper(id, fl, minf(fase, kl * 0.3), farbe, oben)


## Balken oder Brett von a nach b
func balken(id: String, a: Vector3, b: Vector3, breit: float, hoch: float, farbe: Color, auf := Vector3.UP, fase := 0.015) -> void:
	var alt := lage
	var y := (b - a).normalized()
	var x := auf.cross(y).normalized()
	if x.length() < 0.5:
		x = Vector3.RIGHT
	lage = alt * Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	var l := a.distance_to(b) * 0.5
	koerper(id, _quader(Vector3(-breit * 0.5, -l, -hoch * 0.5), Vector3(breit * 0.5, l, hoch * 0.5)), fase, farbe, farbe.lightened(0.12), 0.08)
	lage = alt


# --- runde Formen ---

func dreh(id: String, profil: Array, seiten: int, farben: Array) -> void:
	for i in profil.size() - 1:
		var a: Vector2 = profil[i]
		var b: Vector2 = profil[i + 1]
		var t := (b - a).normalized()
		var n := Vector2(t.y, -t.x)
		var ca: Color = farben[mini(i, farben.size() - 1)]
		for k in seiten:
			var w0 := TAU * k / seiten
			var w1 := TAU * (k + 1) / seiten
			var r0 := Vector3(cos(w0), 0, sin(w0))
			var r1 := Vector3(cos(w1), 0, sin(w1))
			var p := [r0 * a.x + Vector3.UP * a.y, r1 * a.x + Vector3.UP * a.y, r1 * b.x + Vector3.UP * b.y, r0 * b.x + Vector3.UP * b.y]
			var n0 := r0 * n.x + Vector3.UP * n.y
			var n1 := r1 * n.x + Vector3.UP * n.y
			tri(id, p[0], p[1], p[2], n0, n1, n1, ca, ca, ca)
			tri(id, p[0], p[2], p[3], n0, n1, n0, ca, ca, ca)


func rohr(id: String, punkte: Array, radien: Array, seiten: int, unten: Color, oben: Color) -> void:
	var ringe := []
	for i in punkte.size():
		var t: Vector3 = (punkte[mini(i + 1, punkte.size() - 1)] - punkte[maxi(i - 1, 0)]).normalized()
		var x := t.cross(Vector3(0.2, 0.1, 1.0)).normalized()
		var y := t.cross(x)
		var r := []
		for k in seiten:
			var d := x * cos(TAU * k / seiten) + y * sin(TAU * k / seiten)
			r.append([punkte[i] + d * radien[i], d])
		ringe.append(r)
	for i in ringe.size() - 1:
		var c0 := unten.lerp(oben, float(i) / (ringe.size() - 1))
		var c1 := unten.lerp(oben, float(i + 1) / (ringe.size() - 1))
		for k in seiten:
			var l := (k + 1) % seiten
			var a: Array = ringe[i][k]
			var b: Array = ringe[i][l]
			var c: Array = ringe[i + 1][l]
			var d: Array = ringe[i + 1][k]
			tri(id, a[0], b[0], c[0], a[1], b[1], c[1], c0, c0, c1)
			tri(id, a[0], c[0], d[0], a[1], c[1], d[1], c0, c1, c1)


# --- Pflanzen ---

## Jedes zweite Blatt kommt in ein eigenes Netz, das auf niedrigen Stufen wegfällt. Die übrigen werden dann breiter,
## der Umriss bleibt gleich: Niemand sieht durch dünneres Laub, was auf anderen Stufen verdeckt ist.
func _sorte(id: String) -> String:
	_blatt_nr += 1
	return id + "fein" if fposmod(_blatt_nr * 0.618034, 1.0) < 0.5 else id


## Laubballen aus großen, überlappenden Blättern wie Schindeln
func krone(id: String, m: Vector3, r: Vector3, anzahl: int, blatt: float, tief: Color, hell: Color, haengen := 0.75, grob := false) -> void:
	for i in 5:
		for k in 7:  # kleiner dunkler Kern, nur gegen Durchblicke
			var f := func(a: int, b: int) -> Vector3:
				var h := PI * a / 5.0
				var w := TAU * b / 7.0
				return Vector3(sin(h) * cos(w), cos(h), sin(h) * sin(w))
			var p := [f.call(i, k), f.call(i, k + 1), f.call(i + 1, k + 1), f.call(i + 1, k)]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				tri(id, m + p[t[0]] * r * 0.52, m + p[t[1]] * r * 0.52, m + p[t[2]] * r * 0.52, p[t[0]], p[t[1]], p[t[2]], tief, tief, tief)
	for lage_ in 2:
		var zahl := anzahl if lage_ else anzahl / 2
		for i in zahl:
			var y := 1.0 - 2.0 * (i + 0.5) / zahl
			var w := i * 2.39996 + z(-0.25, 0.25) + lage_
			var n := Vector3(sqrt(1 - y * y) * cos(w), y, sqrt(1 - y * y) * sin(w))
			var o := m + n * r * (z(0.72, 0.9) if lage_ else 0.5)
			var runter := (Vector3.DOWN - n * n.dot(Vector3.DOWN))
			if runter.length() < 0.2:
				runter = Vector3(cos(w), 0, sin(w))
			var d := (runter.normalized() * haengen + n * 0.5 + Vector3(z(-0.3, 0.3), z(-0.15, 0.15), z(-0.3, 0.3))).normalized()
			var c := tief.lerp(hell, clampf(smoothstep(-0.7, 0.75, y) + z(-0.12, 0.12) - (0.0 if lage_ else 0.3), 0, 1))
			var g := blatt * z(0.85, 1.2) * (1.0 if lage_ else 1.25)
			blatt_an(id, o, d, n, g, g * 0.72, c.darkened(0.12), c.lightened(0.08), grob, lage_ == 0)  # die inneren bleiben immer, sonst sieht man den Kern


## Kleines Blatt aus zwei Dreiecken, in der Mitte geknickt
func blatt_klein(id: String, o: Vector3, d: Vector3, n: Vector3, lang: float, breit: float, innen: Color, aussen: Color) -> void:
	id = _sorte(id)
	var s := d.cross(n).normalized()
	var spitze := o + d * lang
	var bauch := o + d * lang * 0.42
	var auf := s.cross(d).normalized() * lang * 0.1
	if auf.dot(n) < 0.0:
		auf = -auf
	for v: float in [-1.0, 1.0]:
		var nn := (n + s * v * 0.45).normalized()
		tri(id, o + auf, spitze, bauch + s * v * breit * 0.5 - auf, nn, nn, nn, innen, aussen, innen.lerp(aussen, 0.5), Vector3.ZERO, Vector3.ZERO, s * v * breit * 0.45)


## Behauener Stein aus sechs leicht verzogenen Flächen, sparsamer als stein()
func quader(id: String, a: Vector3, b: Vector3, farbe: Color, oben: Color, schief := 0.02, fase := 0.028) -> void:
	var fl := _quader(a, b)
	var weg := {}
	for i in fl.size():
		var q: PackedVector3Array = fl[i]
		for k in q.size():
			if not weg.has(q[k]):
				var m := (a + b) * 0.5
				weg[q[k]] = q[k] + (m - q[k]).sign() * Vector3(z(0, schief), z(0, schief), z(0, schief))
			q[k] = weg[q[k]]
		fl[i] = q
	koerper(id, fl, fase, farbe, oben)


## Ein gewölbtes Blatt mit gezacktem Rand
func blatt_an(id: String, o: Vector3, d: Vector3, n: Vector3, lang: float, breit: float, innen: Color, aussen: Color, grob := false, immer := false) -> void:
	if not immer:
		id = _sorte(id)
	var s := d.cross(n).normalized()
	var auf := s.cross(d).normalized()
	if auf.dot(n) < 0:
		auf = -auf
	var form := [[0.0, 0.12], [0.45, 0.45], [1.0, 0.0]] if grob else [[0.0, 0.12], [0.33, 0.45], [0.66, 0.31], [1.0, 0.0]]
	for i in form.size() - 1:
		var a: Array = form[i]
		var b: Array = form[i + 1]
		var ma: Vector3 = o + d * a[0] * lang + auf * sin(a[0] * 2.4) * lang * 0.16
		var mb: Vector3 = o + d * b[0] * lang + auf * sin(b[0] * 2.4) * lang * 0.16
		var ca := innen.lerp(aussen, a[0])
		var cb := innen.lerp(aussen, b[0])
		for v: float in [-1.0, 1.0]:
			var ra: Vector3 = ma + s * v * a[1] * breit - auf * a[1] * breit * 0.35
			var rb: Vector3 = mb + s * v * b[1] * breit - auf * b[1] * breit * 0.35
			var nn := (n * 1.6 + s * v * 0.35 + auf * 0.3).normalized()
			var nm := (n * 1.6 + auf * 0.4).normalized()
			var wa: Vector3 = s * v * a[1] * breit * 0.8
			var wb: Vector3 = s * v * b[1] * breit * 0.8
			tri(id, ma, mb, ra, nm, nm, nn, ca, cb, ca, Vector3.ZERO, Vector3.ZERO, wa)
			if b[1] > 0.0:
				tri(id, mb, rb, ra, nm, nn, nn, cb, cb, ca, Vector3.ZERO, wb, wa)


func grasbueschel(id: String, m: Vector3, halme: int, hoch: float, radius: float, unten: Color, oben: Color) -> void:
	var art := id
	for i in halme:
		id = _sorte(art)
		var w := z(0, TAU)
		var r := Vector3(cos(w), 0, sin(w))
		var o := m + r * z(0, radius)
		var s := Vector3(-r.z, 0, r.x).rotated(Vector3.UP, z(-0.8, 0.8)) * hoch * 0.075
		var h := hoch * z(0.55, 1.1)
		var p1 := o + Vector3.UP * h * 0.55 + r * h * 0.13
		var p2 := o + Vector3.UP * h + r * h * z(0.35, 0.65)
		var n := (Vector3.UP * 1.5 + r * 0.6).normalized()
		var mitte := unten.lerp(oben, 0.6)
		tri(id, o - s, o + s, p1 + s * 0.8, n, n, n, unten, unten, mitte, -s * 0.8, s * 0.8, s * 0.7)
		tri(id, o - s, p1 + s * 0.8, p1 - s * 0.8, n, n, n, unten, mitte, mitte, -s * 0.8, s * 0.7, -s * 0.7)
		tri(id, p1 - s * 0.8, p1 + s * 0.8, p2, n, n, n, mitte, mitte, oben, -s * 0.7, s * 0.7)


# --- Haus ---

## Putzwände mit runden Ecken. loecher: [Wand 0 vorn(+z) 1 rechts(+x) 2 hinten 3 links, Mitte, unten, breit, hoch]
func waende(id: String, b: float, t: float, h: float, r: float, loecher: Array, unten: Color, oben: Color, innen: Color) -> void:
	var ecken := [Vector3(-b, 0, t) * 0.5, Vector3(b, 0, t) * 0.5, Vector3(b, 0, -t) * 0.5, Vector3(-b, 0, -t) * 0.5]
	var farbe := func(y: float) -> Color: return unten.lerp(oben, smoothstep(0.0, 1.0, y / h))
	for w in 4:
		var a: Vector3 = ecken[w]
		var e: Vector3 = ecken[(w + 1) % 4]
		var d := (e - a).normalized()
		var n := Vector3(-d.z, 0, d.x)
		if n.dot(a + e) < 0:
			n = -n
		var l := a.distance_to(e)
		var us := [r, l - r]
		var ys := [0.0, h]
		var hier := []
		for q: Array in loecher:
			if q[0] == w:
				var g := [l * 0.5 + q[1] - q[3] * 0.5, l * 0.5 + q[1] + q[3] * 0.5, q[2], q[2] + q[4]]
				hier.append(g)
				us.append_array([g[0], g[1]])
				ys.append_array([g[2], g[3]])
		us = _dicht(us, 0.6)
		ys = _dicht(ys, 0.6)
		for i in us.size() - 1:
			for k in ys.size() - 1:
				var um: float = (us[i] + us[i + 1]) * 0.5
				var ym: float = (ys[k] + ys[k + 1]) * 0.5
				if hier.any(func(g: Array) -> bool: return um > g[0] and um < g[1] and ym > g[2] and ym < g[3]):
					continue
				var p := func(u: float, y: float) -> Vector3: return a + d * u + Vector3.UP * y
				var c0: Color = farbe.call(ys[k])
				var c1: Color = farbe.call(ys[k + 1])
				tri(id, p.call(us[i], ys[k]), p.call(us[i + 1], ys[k]), p.call(us[i + 1], ys[k + 1]), n, n, n, c0, c0, c1)
				tri(id, p.call(us[i], ys[k]), p.call(us[i + 1], ys[k + 1]), p.call(us[i], ys[k + 1]), n, n, n, c0, c1, c1)
		for g: Array in hier:  # Laibung und dunkle Rückwand
			var tief := -n * 0.28
			var q := [a + d * g[0] + Vector3.UP * g[2], a + d * g[1] + Vector3.UP * g[2], a + d * g[1] + Vector3.UP * g[3], a + d * g[0] + Vector3.UP * g[3]]
			var nn := [Vector3.UP, -d, Vector3.DOWN, d]
			var lc := oben.darkened(0.08)
			for i in 4:
				platt(id, PackedVector3Array([q[i], q[(i + 1) % 4], q[(i + 1) % 4] + tief, q[i] + tief]), nn[i], lc)
			platt("matt", PackedVector3Array([q[0] + tief, q[1] + tief, q[2] + tief, q[3] + tief]), n, innen)
		var m := e - d * r - n * r  # runde Ecke am Ende der Wand
		for k in 5:
			var n0 := (n * cos(PI * 0.1 * k) + d * sin(PI * 0.1 * k))
			var n1 := (n * cos(PI * 0.1 * (k + 1)) + d * sin(PI * 0.1 * (k + 1)))
			for i in ys.size() - 1:
				var y0: Vector3 = Vector3.UP * ys[i]
				var y1: Vector3 = Vector3.UP * ys[i + 1]
				var c0: Color = farbe.call(ys[i])
				var c1: Color = farbe.call(ys[i + 1])
				tri(id, m + n0 * r + y0, m + n1 * r + y0, m + n1 * r + y1, n0, n1, n1, c0, c0, c1)
				tri(id, m + n0 * r + y0, m + n1 * r + y1, m + n0 * r + y1, n0, n1, n0, c0, c1, c1)


static func _dicht(l: Array, schritt: float) -> Array:
	l.sort()
	var r := [l[0]]
	for i in range(1, l.size()):
		var a: float = r[-1]
		var b: float = l[i]
		if b - a < 0.001:
			continue
		var n := ceili((b - a) / schritt)
		for k in range(1, n + 1):
			r.append(a + (b - a) * k / n)
	return r


## Walmdach: ein geschlossener Körper, darauf je Seite wenige breite Lagen. b, t: Traufe, hoch: First über der Traufe
func dach(b: float, t: float, y: float, hoch: float, ziegel: Color, dunkel: Color, holz: Color, fern := false) -> void:
	var hb := b * 0.5
	var ht := t * 0.5
	var first := maxf(hb - ht, 0.0)
	var e := [Vector3(-hb, y, ht), Vector3(hb, y, ht), Vector3(hb, y, -ht), Vector3(-hb, y, -ht)]
	var f0 := Vector3(-first, y + hoch, 0)
	var f1 := Vector3(first, y + hoch, 0)
	var rund := PackedVector3Array(e)
	platt("matt", rund, Vector3.DOWN, holz.darkened(0.25))
	for s: Array in [[e[0], e[1], f1, f0], [e[1], e[2], f1, f1], [e[2], e[3], f0, f1], [e[3], e[0], f0, f0]]:
		var d: Vector3 = (s[1] - s[0]).normalized()
		var auf: Vector3 = (s[2] + s[3] - s[0] - s[1]) * 0.5
		var lang := auf.length()
		auf /= lang
		var n := d.cross(auf).normalized()
		if n.y < 0:
			n = -n
		platt("matt", PackedVector3Array([s[0], s[1], s[2], s[3]]), n, dunkel)
		var reihen := 3 if fern else maxi(3, roundi(lang / 0.75))
		for k in reihen:
			var v0 := float(k) / reihen
			var v1 := minf((k + 1.25) / reihen, 0.995)
			var teile := maxi(1, roundi(s[0].distance_to(s[1]) * (1.0 - v0 * 0.6) / (3.0 if fern else 1.5)))
			var schnitt := [0.0]
			for i in range(1, teile):
				schnitt.append((i + z(-0.22, 0.22) + (0.25 if k % 2 else -0.1)) / teile)
			schnitt.append(1.0)
			for i in teile:  # Platten stoßen aneinander, darunter ist das Dach ohnehin zu
				var p := func(u: float, v: float) -> Vector3: return (s[0] as Vector3).lerp(s[3], v).lerp((s[1] as Vector3).lerp(s[2], v), u)
				var tief := z(-0.015, 0.025)
				var u0: float = schnitt[i]
				var u1: float = schnitt[i + 1]
				var q := [p.call(u0, v0) - auf * (0.06 + tief), p.call(u1, v0) - auf * (0.06 + tief), p.call(u1, v1), p.call(u0, v1)]
				var o := [q[0] + n * 0.14, q[1] + n * 0.14, q[2] + n * 0.035, q[3] + n * 0.035]
				q = q.map(func(x: Vector3) -> Vector3: return x - n * 0.03)
				var fl := [PackedVector3Array(q), PackedVector3Array(o)]
				for m in 4:
					fl.append(PackedVector3Array([q[m], q[(m + 1) % 4], o[(m + 1) % 4], o[m]]))
				var c := ziegel.lerp(dunkel, z(0, 0.22)) if wuerfel.randf() > 0.3 else ziegel.lightened(z(0.03, 0.1))
				if fern:  # nur Oberseite und Vorderkante
					platt("matt", fl[1], n, c)
					platt("matt", fl[2], -auf, c.darkened(0.25))
				else:
					koerper("matt", fl, 0.025, c, c.lightened(0.06), 0.0)
	for k: Array in [[e[0], f0], [e[1], f1], [e[2], f1], [e[3], f0], [f0, f1]]:  # Grate und First als glatte Balken
		if k[0].distance_to(k[1]) < 0.1:
			continue
		var d: Vector3 = (k[1] - k[0]).normalized()
		var n := (Vector3.UP - d * d.y).normalized()
		balken("matt", k[0] - d * 0.08 + n * 0.09, k[1] + d * 0.06 + n * 0.09, 0.24, 0.15, ziegel.darkened(0.08), n, 0.04)
	if fern:
		return
	for i in ceili(b / 0.75):  # Sparrenköpfe
		var x := -hb + 0.3 + i * (b - 0.6) / maxf(ceili(b / 0.75) - 1, 1)
		for s: float in [-1.0, 1.0]:
			balken("matt", Vector3(x, y - 0.09, s * (ht - 0.7)), Vector3(x, y - 0.09, s * (ht - 0.06)), 0.12, 0.14, holz)
	for i in ceili(t / 0.75):
		var x := -ht + 0.3 + i * (t - 0.6) / maxf(ceili(t / 0.75) - 1, 1)
		for s: float in [-1.0, 1.0]:
			balken("matt", Vector3(s * (hb - 0.7), y - 0.09, x), Vector3(s * (hb - 0.06), y - 0.09, x), 0.12, 0.14, holz)
