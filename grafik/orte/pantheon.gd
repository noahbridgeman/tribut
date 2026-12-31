extends "res://grafik/orte/rom.gd"
## Probe: das Innere eines großen Tempels nach dem Vorbild des Pantheons. Alles sind einzelne Formen, keine Bilder.
## Lange Halle mit Kassettengewölbe, in der Mitte eine Kuppel mit offenem Auge, durch das die Sonne fällt.

const Pflaster := preload("res://grafik/bruchpflaster.gd")
const HELL: Array[Color] = [Color("c4a988"), Color("e6d0a8"), Color("fff2d8")]  # Mauerwerk der Halle
const TIEFER: Array[Color] = [Color("9a8780"), Color("bfa88e"), Color("e6d3b4")]  # Nebenräume
const EINBAU: Array[Color] = [Color("8d7a78"), Color("b79c86"), Color("ead6b8")]  # Deckungen, dunkler als die Figuren
const MOOSGRUEN := Color("76917a")
const ROSE := Color("ad7a66")
const TAUBE := Color("98969c")
const CREME := Color("ecdab4")
const STUCK := Color("e0ccaa")
const STUCK_TIEF := Color("a88d88")
const DUNKEL := Color("453a50")
const MOERTEL := Color("6e5a54")
const MARMORBLOCK := Color("ecd9b8")
const GEWOELBEFUGE := Color("a58f7c")
const NUSS := Color("7a5040")
const G := 3.4  # Boden der Galerie
const K := 7.2  # hier beginnen die Gewölbe
const R := 7.1  # halbe Breite der Halle
const MZ := -0.85  # Mittelachse der Halle
const KUPPEL := 5.8
const AUGE_Y := K + R + KUPPEL * 0.952


func _stimmung() -> Dictionary:
	return {"hoch": -61.0, "seite": 56.0, "sonne": "ffe0a8", "kraft": 2.1, "schatten": "b4b4e6", "umlicht": 0.46, "nebel": "dccfc4", "nebel_ab": 40.0, "nebel_bis": 260.0}


func _licht(s: Dictionary) -> void:
	super(s)
	for q: Array in [[Vector3(-0.35, -1.0, 0.75), "fff0d2", 0.36], [Vector3(0.45, 1.0, -0.5), "ffd8a0", 0.36]]:  # Streulicht vom Himmel und vom hellen Boden
		var l := DirectionalLight3D.new()
		l.light_color = Color(q[1])
		l.light_energy = q[2]
		l.look_at_from_position(Vector3.ZERO, q[0], Vector3.RIGHT)
		add_child(l)


func _lampe_warm(o: Vector3, weit := 6.0, kraft := 1.5) -> void:
	var l := OmniLight3D.new()
	l.position = o
	l.light_color = Color("ffa050")
	l.omni_range = weit
	l.light_energy = kraft
	add_child(l)


## Lage an einer Seite des Kastens: x läuft an ihr entlang, +z zeigt hinaus. Dazu die halbe Länge
func _seite(a: Vector3, b: Vector3, s: int) -> Array:
	var n: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][s]
	var h := (b - a) * 0.5
	var m := (a + b) * 0.5
	return [Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), Vector3(m.x, a.y, m.z) + n * (h.z if s % 2 == 0 else h.x)), h.x if s % 2 == 0 else h.z]


## Wand von p bis q, n zeigt in den Raum
func _wandlage(p: Vector2, q: Vector2, n: Vector3) -> Array:
	var m := (p + q) * 0.5
	return [Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), Vector3(m.x, 0, m.y)), p.distance_to(q) * 0.5]


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	f.lage = _b.lage
	_ton = EINBAU
	match art:
		"pfeiler", "pilaster":
			_pfeiler(a, b)
		"pwand":  # Kern der Wand, damit in den Ecken nichts durchscheint
			if a.y > 5.0 and a.y < 6.0:  # Sturz zwischen den Galerieteilen
				_ton = HELL
				_mauerwerk(a + Vector3(0, 0.28, -0.3), Vector3(b.x, 7.0, b.z), 2, 0.4, 0.0, 1.6)  # liegt tief im Pfeiler auf
				f.lage = _seite(a, b, 1)[0]
				_gesims(f, -(b.z - a.z) * 0.5 - 0.3, (b.z - a.z) * 0.5 + 0.3, 0.0, 0.28, a.x - b.x - 0.06, 0.06, 0.7, CREME)
				f.lage = _b.lage
			elif a.y > 1.0 and a.y < 5.0 and b.z < 6.3 and a.z > 5.0:
				_ton = HELL
				_mauerwerk(a + Vector3(0.017, 0.1, 0.1), Vector3(b.x - 0.017, 6.55, b.z), 0 if b.x - a.x > b.z - a.z else 2, 0.5, 0.0, 0.9)
			elif a.y < 6.4:
				_glatt("matt", a + Vector3(minf(0.16, (b.x - a.x) * 0.35), 0.08 if a.y > 0.1 else 0.0, minf(0.16, (b.z - a.z) * 0.35)), Vector3(b.x - minf(0.16, (b.x - a.x) * 0.35), minf(b.y, 7.0) - i * 0.0007, b.z - minf(0.16, (b.z - a.z) * 0.35)), TIEFER[0].darkened(0.3), TIEFER[0].darkened(0.3))
		"galerie":
			_glatt("matt", a + Vector3(0, 0.2, 0), b - Vector3(0, 0.1, 0), STUCK_TIEF, STUCK)
			_balkendecke(Vector3(a.x, a.y + 0.06, a.z), Vector3(b.x, a.y + 0.28, b.z), true)
			if a.z > 9.0 or absf(a.x + b.x) < 1.0:  # diese Teile stoßen nur an Wände und andere Galerieteile
				return
			for z: float in [a.z, b.z]:  # hinten nur über der Treppe, sonst schließt die nächste Galerie an
				var x0 := a.x if z == a.z or a.x < 0.0 else 7.8
				var x1 := b.x if z == a.z or b.x > 0.0 else -7.8
				_block(Vector3(x0, a.y + 0.01 + 0.007 * (i % 3), z - 0.055), Vector3(x1, b.y - 0.04, z + 0.055), CREME, CREME, 0.02)
		"tritt":
			var z := a.z
			while z < b.z:
				var e := z + f.z(0.7, 1.5)
				if b.z - e < 0.5:
					e = b.z
				f.stein("matt", Vector3(minf(a.x, b.x) - 0.02, b.y - 0.27, z + 0.004), Vector3(b.x + 0.03, b.y - f.z(0.0, 0.012), e - 0.004), HELL[0].lerp(CREME, f.z(0.2, 0.9)), HELL[2], 0.012, 4, 0.04)
				z = e
			if b.y > 0.3:
				var ein := 0.1 if b.y > G - 0.01 else 0.0
				_glatt("matt", Vector3(a.x + ein, 0, a.z + 0.06), Vector3(b.x - ein, b.y - 0.26, b.z), MOERTEL, MOERTEL)
			if b.y > G - 0.01:
				_mauerwerk(Vector3(a.x if a.x > 0.0 else b.x - 0.3, 0, a.z), Vector3(a.x + 0.3 if a.x > 0.0 else b.x, G - 0.3, b.z), 2, 0.5, 0.0, 0.9)
		"bruestung":
			_bruestung(a, b)
		"rollenwand":
			_rollenregal(a - Vector3(0.023, 0, 0), b + Vector3(0.023, 0, 0), [2], 6, 5)
		"rollen":
			_rollenregal(a, b, [1, 3], 4, 3)
		"schrein":
			_schrein(a, b)
		"theke":
			_theke(a, b)
		"tisch":
			_steintisch(a, b)
		"schranke":
			_schranke(a, b)
		"truhe":
			_truhe(a, b)
		"amphoren":
			_amphoren(a, b)
		"weihaltar":
			_weihaltar(a, b)
		"bank":
			_bank(a, b)
		"trog":
			_pflanztrog(a, b)
		"goettersockel":
			var y := 0.0
			for k in 5:  # aufgeschichtete Blöcke, von Hand gesetzt
				var o: float = [0.34, 0.68, 1.02, b.y - 0.26, b.y][k]
				var ein: float = [0.0, 0.08, 0.1, 0.07, 0.0][k]
				var ton := TAUBE if k in [0, 4] else HELL[0].lerp(CREME, f.z(0.2, 0.8))
				_massiv(Vector3(a.x + ein, y, a.z + ein), Vector3(b.x - ein, o - 0.004, b.z - ein), ton, HELL[2], 1, 0.9)  # jede Lage ein einziger Stein
				y = o
			f.lage = Transform3D.IDENTITY
			_koloss(Vector3((a.x + b.x) * 0.5, b.y, (a.z + b.z) * 0.5), Vector3.BACK, 1.72, "caesar")
		"stufe":
			var nx := maxi(1, roundi((b.x - a.x) / 1.25))
			var nz := maxi(1, roundi((b.z - a.z) / 1.35))
			_glatt("matt", a + Vector3(0.05, 0, 0.05), b - Vector3(0.05, 0.035, 0.05), FUGE, FUGE)
			for x in nx:
				for z in nz:
					_behauen(Vector3(lerpf(a.x, b.x, float(x) / nx) + 0.006, a.y - 0.05, lerpf(a.z, b.z, float(z) / nz) + 0.006), Vector3(lerpf(a.x, b.x, (x + 1.0) / nx) - 0.006, b.y - f.z(0.0, 0.02), lerpf(a.z, b.z, (z + 1.0) / nz) - 0.006), STUFE.lerp(TAUBE, f.z(0.2, 0.6)), HELL[2], 0.025, 0.5)


## Steine, die nur flach auf Wand oder Gewölbe sitzen ("relief"), werfen keinen eigenen Schatten: Das tut schon der Kern dahinter
func _boden(g: Dictionary) -> void:
	super(g)
	for m in get_children():
		if m is MeshInstance3D and m.name.begins_with("relief"):
			m.material_override = werk("matt")
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Grob behauene Grundformen: Nichts hier ist ganz glatt, gerade oder gleich ---

## Behauener Block: jede Fläche in schiefen Facetten, Kanten ungleich abgeschlagen. Bleibt innerhalb von a bis b
func _behauen(a: Vector3, b: Vector3, c: Color, oben: Color, rau := 0.032, zelle := 0.7, ohne := -1, id := "matt", kantig := 0.055) -> void:
	var g := b - a
	var ort := []
	for ax in 3:
		var fase := minf(kantig, g[ax] * 0.25)
		var n := maxi(1, roundi((g[ax] - 2.0 * fase) / zelle))
		var l := [0.0, fase]
		for k in range(1, n):
			l.append(lerpf(fase, g[ax] - fase, (k + f.z(-0.22, 0.22)) / n))
		l.append_array([g[ax] - fase, g[ax]])
		ort.append(l)
	var fest := {}
	var tief := minf(rau, minf(g.x, minf(g.y, g.z)) * 0.2)
	var pkt := func(q: Vector3i) -> Vector3:
		if fest.has(q):
			return fest[q]
		var v := a
		var rand := 0
		for ax in 3:
			v[ax] += ort[ax][q[ax]]
			rand += int(q[ax] == 0 or q[ax] == ort[ax].size() - 1)
		var schlag := f.z(1.0, 2.0) if rand > 1 and f.wuerfel.randf() < (0.35 if kantig > 0.08 else 0.14) else 1.0
		for ax in 3:
			if q[ax] == 0 or q[ax] == ort[ax].size() - 1:
				var ein: float = f.z(0.0, tief) if rand == 1 else f.z(0.3, 0.75) * ort[ax][1] * schlag
				v[ax] += ein if q[ax] == 0 else -ein
		fest[q] = v
		return v
	for ax in 3:
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		for seite in 2:
			if ax == 1 and seite == 0 and a.y < 0.02 and f.lage.basis.y.y > 0.9 and f.lage.origin.y < 0.01:
				continue
			var n := Vector3.ZERO
			n[ax] = 1.0 if seite else -1.0
			for i in ort[u].size() - 1:
				for k in ort[w].size() - 1:
					var e := []
					for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
						var q := Vector3i.ZERO
						q[ax] = (ort[ax].size() - 1) * seite
						q[u] = i + d.x
						q[w] = k + d.y
						e.append(pkt.call(q))
					var kante: bool = i == 0 or k == 0 or i == ort[u].size() - 2 or k == ort[w].size() - 2
					if ax == ohne and not kante:
						continue
					var ab := wuerfel(2)
					for t: Array in [[ab, ab + 1, ab + 2], [ab, ab + 2, (ab + 3) % 4]]:
						var x: Vector3 = e[t[0]]
						var y: Vector3 = e[t[1]]
						var z: Vector3 = e[t[2] % 4]
						var nn := (y - x).cross(z - x)
						if nn.length_squared() < 1e-12:
							continue
						nn = nn.normalized()
						if nn.dot(n) < 0.0:
							nn = -nn
						var ton := c.lerp(oben, maxf(smoothstep(0.35, 0.9, (f.lage.basis * nn).y), 0.4 if kante else 0.0)).darkened(f.z(0.0, 0.075))
						f.tri(id, x, y, z, nn, nn, nn, ton, ton, ton)


## Ersetzt den glatten Kasten aller Karten: Große Stücke werden aus mehreren Steinen gesetzt, kleine sind angeschlagen
func _block(a: Vector3, b: Vector3, c: Color, oben: Color, fase := 0.025, _streu := 0.04) -> void:
	var g := b - a
	var lang := g.max_axis_index()
	var ton := c.lerp(TIEFER[1], f.z(0.0, 0.16)).darkened(f.z(0.0, 0.06))
	if g[g.min_axis_index()] < 0.1 or g[lang] < 0.42:
		if g[lang] > 1.5:
			var m: float = a[lang] + g[lang] * f.z(0.38, 0.62)
			var p := b
			var q := a
			p[lang] = m - 0.004
			q[lang] = m + 0.004
			_block(a, p, c, oben, fase)
			_block(q, b, c, oben, fase)
			return
		f.stein("matt", a, b, ton, oben, 0.035, 2, minf(fase, 0.022))
		return
	if g[lang] <= 1.9:
		_behauen(a, b, ton, oben)
		return
	var kern := Vector3.ONE * 0.07
	_glatt("matt", a + kern, b - kern, MOERTEL, MOERTEL)
	var n := maxi(2, roundi(g[lang] / 1.35))
	var von: float = a[lang]
	for k in n:
		var bis: float = b[lang] if k == n - 1 else a[lang] + g[lang] * (k + 1 + f.z(-0.2, 0.2)) / n
		var p := a
		var q := b
		for ax in 3:
			if ax != lang:
				p[ax] += f.z(0.0, 0.014)
				q[ax] -= f.z(0.0, 0.014)
		p[lang] = von + 0.005
		q[lang] = bis - 0.005
		_block(p, q, c, oben, fase)
		von = bis


## Grobes Holz mit Rissen entlang der längsten Seite
func _holz(a: Vector3, b: Vector3, _c: Color, _oben: Color, _fase := 0.02) -> void:
	var g := b - a
	var l := g.max_axis_index()
	var m := (a + b) * 0.5
	var p := m
	var q := m
	p[l] = a[l]
	q[l] = b[l]
	if l == 1:
		_balken_grob(p, q, g.x * 0.97, g.z * 0.97, 0.0, Vector3.BACK)
	elif l == 0:
		_balken_grob(p, q, g.z * 0.97, g.y * 0.97)
	else:
		_balken_grob(p, q, g.x * 0.97, g.y * 0.97)


## Von Hand gedrehte Form: Jeder Ring ist etwas unrund, die Flächen sind einzeln gemeißelt
func _dreh(id: String, profil: Array, seiten: int, farben: Array) -> void:
	var r := 0.0
	for q: Vector2 in profil:
		r = maxf(r, q.x)
	var ringe := []
	for q: Vector2 in profil:
		var ring := []
		var mitte := Vector3(f.z(-0.02, 0.02), 0, f.z(-0.02, 0.02)) * r
		for k in seiten:
			var w := TAU * (k + f.z(-0.13, 0.13)) / seiten
			ring.append(mitte + Vector3(cos(w), 0, sin(w)) * q.x * f.z(0.93, 1.0) + Vector3.UP * (q.y + f.z(-0.03, 0.03) * r * float(q.x > 0.01 and q.y > 0.01)))
		ringe.append(ring)
	for i in ringe.size() - 1:
		var t: Vector2 = (profil[i + 1] - profil[i]).normalized()
		for k in seiten:
			var j := (k + 1) % seiten
			var w := TAU * (k + 0.5) / seiten
			var aus := Vector3(cos(w) * t.y, -t.x, sin(w) * t.y)
			var c: Color = farben[mini(i, farben.size() - 1)].darkened(f.z(0.0, 0.1))
			for e: Array in [[ringe[i][k], ringe[i][j], ringe[i + 1][j]], [ringe[i][k], ringe[i + 1][j], ringe[i + 1][k]]]:
				var n: Vector3 = (e[1] - e[0]).cross(e[2] - e[0])
				if n.length_squared() < 1e-14:
					continue
				n = n.normalized()
				if n.dot(aus) < 0.0:
					n = -n
				f.tri(id, e[0], e[1], e[2], n, n, n, c, c, c)


## Ein langes Bauteil aus wenigen massiven Steinen, ungleich geteilt. teile = 1: ein einziger Stein
func _massiv(a: Vector3, b: Vector3, c: Color, oben: Color, teile: int, zelle := 1.5) -> void:
	var g := b - a
	var lang := g.max_axis_index()
	if teile > 1:
		var kern := Vector3.ONE * minf(0.07, g[g.min_axis_index()] * 0.3)
		_glatt("matt", a + kern, b - kern, MOERTEL, MOERTEL)
	var von: float = a[lang]
	for k in teile:
		var bis: float = b[lang] if k == teile - 1 else a[lang] + g[lang] * (k + 1 + f.z(-0.28, 0.28)) / teile
		var p := a
		var q := b
		for ax in 3:
			if ax != lang and teile > 1:
				p[ax] += f.z(0.0, 0.012)
				q[ax] -= f.z(0.0, 0.012)
		p[lang] = von + (0.004 if k > 0 else 0.0)
		q[lang] = bis - (0.004 if k < teile - 1 else 0.0)
		_behauen(p, q, c.lerp(TIEFER[1], f.z(0.0, 0.12)).darkened(f.z(0.0, 0.05)), oben, 0.02, zelle, -1, "matt", 0.036)
		von = bis


## Säule am Stück: Fuß, Schaft und Kopf ohne Trommelfugen
func _rundsaeule(o: Vector3, r: float, h: float, c: Color) -> void:
	var hin := f.lage
	f.lage = hin * Transform3D(Basis(Vector3.UP, f.z(0, TAU)), o)
	var hell := c.lerp(CREME, 0.75)
	_dreh("matt", [Vector2(r * 1.3, 0.0), Vector2(r * 1.3, 0.1), Vector2(r * 1.02, 0.2), Vector2(r, h * 0.35), Vector2(r * 0.92, h * 0.7), Vector2(r * 0.86, h - 0.26), Vector2(r * 1.25, h - 0.12), Vector2(r * 1.25, h)], 10, [hell, hell, c, c, c.lightened(0.04), hell, hell])
	f.lage = hin


## Säule aus einzelnen, leicht verrutschten Trommeln
func _trommelsaeule(o: Vector3, r: float, h: float, c: Color, seiten := 10) -> void:
	var hin := f.lage
	var y := 0.0
	var n := maxi(3, roundi(h / (r * 3.4)))
	for k in n:
		var hh := h / n * f.z(0.9, 1.1) if k < n - 1 else h - y
		var fuss := k == 0
		var kopf := k == n - 1
		f.lage = hin * Transform3D(Basis(Vector3.UP, f.z(0, TAU)), o + Vector3(f.z(-0.05, 0.05) * r, y, f.z(-0.05, 0.05) * r))
		var ton := c.lerp(CREME, 0.75 if fuss or kopf else f.z(0.0, 0.3)).darkened(f.z(0.0, 0.08))
		var a := r * (1.25 if fuss else 0.96 - 0.1 * k / n)
		var b := r * (1.3 if kopf else 0.95 - 0.1 * k / n)
		_dreh("matt", [Vector2(a * 0.93, 0.0), Vector2(a, hh * 0.1), Vector2(r * 0.92 if fuss else (r * 0.9 if kopf else b), hh * (0.3 if fuss else (0.4 if kopf else 0.9))), Vector2(b, hh * 0.92), Vector2(b * 0.9, hh), Vector2(0.0, hh)], seiten, [ton.darkened(0.12), ton, ton, HELL[2].lerp(ton, 0.4), ton])
		y += hh
	f.lage = hin


## Bruchstein in einem beliebigen Viereck, n zeigt in den Raum, vor = so weit steht er heraus
var _ruhig := false  # Gewölbe: glatter gehauen, schmale Fugen


func _quadstein(q: Array, n: Vector3, vor: float, ton: Color) -> void:
	if _ruhig:
		_ruhigstein(q, n, vor, ton)
		return
	var m: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	var um := []
	for i in 4:
		var v: Vector3 = q[i]
		var da: Vector3 = q[(i + 3) % 4] - v
		var db: Vector3 = q[(i + 1) % 4] - v
		if da.length() < 0.06 or db.length() < 0.06:
			um.append(v.lerp(m, 0.02))
			continue
		var ab := minf(da.length(), db.length())
		um.append(v + da.normalized() * ab * f.z(0.02, 0.09) + (m - v).normalized() * 0.007)
		um.append(v + db.normalized() * ab * f.z(0.02, 0.09) + (m - v).normalized() * 0.007)
	if um.size() < 3:
		return
	var kipp := Vector3(f.z(-1, 1), f.z(-1, 1), f.z(-1, 1)) * 0.07
	var innen := um.map(func(v: Vector3) -> Vector3:
		var i: Vector3 = v.lerp(m, f.z(0.07, 0.14))
		return i + n * maxf(vor + kipp.dot(i - m) + f.z(-0.015, 0.012), 0.015))
	var gipfel: Vector3 = m + (um[0] - m) * f.z(-0.15, 0.2) + n * (vor + f.z(0.005, 0.045))
	for k in um.size():
		var j: int = (k + 1) % um.size()
		var s: Vector3 = (innen[j] - innen[k]).cross(gipfel - innen[k]).normalized()
		if s.dot(n) < 0.0:
			s = -s
		var c := ton.darkened(f.z(0.0, 0.1))
		f.tri("relief", innen[k], innen[j], gipfel, s, s, s, c, c, c)
		var d: Vector3 = (um[j] - um[k]).cross(innen[k] - um[k]).normalized()
		if d.dot((um[k] + um[j]) * 0.5 - m) < 0.0:
			d = -d
		f.platt("relief", PackedVector3Array([um[k], um[j], innen[j], innen[k]]), d, ton.lerp(HELL[2], 0.28))


## Ruhiger Quader im Gewölbe: gerade Kanten, schmale Fuge, kaum Unterschied im Vorstand
func _ruhigstein(q: Array, n: Vector3, vor: float, ton: Color) -> void:
	var m: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	var um := q.map(func(v: Vector3) -> Vector3: return v + (m - v).normalized() * 0.008)
	var innen := um.map(func(v: Vector3) -> Vector3: return v + (m - v).normalized() * minf(0.05, v.distance_to(m) * 0.2) + n * maxf(0.012, vor + f.z(-0.006, 0.006)))
	var s: Vector3 = (innen[2] - innen[0]).cross(innen[3] - innen[1]).normalized()
	if s.dot(n) < 0.0:
		s = -s
	f.tri("relief", innen[0], innen[1], innen[2], s, s, s, ton, ton, ton)
	f.tri("relief", innen[0], innen[2], innen[3], s, s, s, ton, ton, ton)
	for k in 4:
		var j := (k + 1) % 4
		var d: Vector3 = (um[j] - um[k]).cross(innen[k] - um[k]).normalized()
		if d.dot((um[k] + um[j]) * 0.5 - m) < 0.0:
			d = -d
		f.platt("relief", PackedVector3Array([um[k], um[j], innen[j], innen[k]]), d, ton.lerp(HELL[2], 0.2))


func _steinfarbe() -> Color:
	if _ruhig:
		return HELL[1].lerp(CREME, f.z(0.15, 0.4))
	return HELL[0].lerp(HELL[1], f.z(0.35, 0.9))


## Gesprungene Steintafel auf der Ebene z = 0, hier und da fehlt ein Stück
func _tafel(x0: float, x1: float, y0: float, y1: float, c: Color, risse := 2) -> void:
	var hin := f.lage
	f.lage = hin * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.035))
	var stuecke := _spalte(PackedVector2Array([Vector2(x0, -y1), Vector2(x1, -y1), Vector2(x1, -y0), Vector2(x0, -y0)]), risse)
	for k in stuecke.size():
		if k > 0 and _flaeche(stuecke[k]) < 0.05 and wuerfel(2) == 0:
			continue
		_bruchstueck(stuecke[k], f.z(-0.012, 0.022), c.lerp(TIEFER[1], f.z(0.0, 0.3)).darkened(f.z(0.0, 0.14)), 0.012)
	f.lage = hin


## Mauer, von der man nur die Vorderseite sieht: ungleiche Bruchsteine in krummen Lagen auf dunklem Mörtel
func _bruchwand(a: Vector3, b: Vector3, lage_h: float, breit: float) -> void:
	lage_h *= 1.5
	breit *= 1.5
	_glatt("matt", Vector3(a.x, a.y, b.z - 0.131), b - Vector3(0, 0, 0.05), _ton[0].lerp(MOERTEL, 0.4).darkened(0.14), _ton[0].darkened(0.2))
	_glatt("matt", Vector3(a.x + 0.012, a.y - 0.13, b.z - 0.139), b + Vector3(-0.012, 0.09, -0.1), MOERTEL, MOERTEL)  # dichtet gegen Boden und Decke
	var lagen := maxi(1, roundi((b.y - a.y) / lage_h))
	var spalten := maxi(1, ceili((b.x - a.x) / 1.6))
	var hoch := []  # Fugenhöhen je Lage, über die Länge leicht krumm
	for r in lagen + 1:
		var zeile := []
		for k in spalten + 1:
			zeile.append(lerpf(a.y, b.y, float(r) / lagen) + (f.z(-0.13, 0.13) * lage_h if r > 0 and r < lagen else 0.0))
		hoch.append(zeile)
	var y := func(r: int, x: float) -> float:
		var u := clampf((x - a.x) / (b.x - a.x), 0.0, 1.0) * spalten
		var i := mini(floori(u), spalten - 1)
		return lerpf(hoch[r][i], hoch[r][i + 1], u - i)
	for r in lagen:
		var x := a.x
		while x < b.x - 0.02:
			var e := x + breit * f.z(0.5, 1.35)
			if b.x - e < breit * 0.42:
				e = b.x
			var ton := _ton[0].lerp(_ton[1], f.z(0.25, 0.75)).darkened(f.z(0.0, 0.05))
			var schief := f.z(-0.04, 0.04) if e < b.x else 0.0
			var z := b.z - 0.05
			_quadstein([Vector3(x, y.call(r, x), z), Vector3(e, y.call(r, e), z), Vector3(e + schief, y.call(r + 1, e), z), Vector3(x, y.call(r + 1, x), z)], Vector3.BACK, f.z(0.025, 0.085), ton)
			x = e


## Mauerwerk wie auf den anderen Karten, nur unebener: Jeder Stein steht anders vor, viele sind angeschlagen
func _mauerwerk(a: Vector3, b: Vector3, lang: int, lage_h := 0.46, deckel := 0.17, breit := 0.8, ueber := 0.04) -> void:
	if lang == 0 and a.z < -0.2 and b.z < 0.02 and deckel == 0.0:
		_bruchwand(a, b, lage_h, breit)
		return
	var quer := 2 - lang
	var ka := a
	var kb := b
	ka[quer] += 0.1
	kb[quer] -= 0.1
	ka[lang] += 0.03
	kb[lang] -= 0.03
	kb.y -= deckel * 0.6 + 0.01
	if kb[quer] > ka[quer]:
		_glatt("matt", ka, kb, _ton[0].darkened(0.45), _ton[0].darkened(0.38))
	var hoch := b.y - a.y - deckel
	var lagen := maxi(1, roundi(hoch / lage_h))
	var y := a.y
	for r in lagen + (1 if deckel > 0.0 else 0):
		var kappe := r == lagen
		var h := deckel if kappe else hoch / lagen * f.z(0.82, 1.18)
		if r == lagen - 1:
			h = a.y + hoch - y
		var x: float = a[lang]
		while x < b[lang] - 0.02:
			var x1 := x + breit * (f.z(0.9, 1.5) if kappe else f.z(0.5, 1.35))
			if b[lang] - x1 < breit * 0.42:
				x1 = b[lang]
			var p := a
			var q := b
			p.y = y - (0.05 if r == 0 else 0.0)
			q.y = y + h - 0.008
			p[lang] = x + 0.007
			q[lang] = x1 - 0.007
			p[quer] -= ueber * f.z(0.4, 1.0) if kappe else f.z(-0.05, 0.012)
			q[quer] += ueber * f.z(0.4, 1.0) if kappe else f.z(-0.05, 0.012)
			var ton := _ton[0].lerp(_ton[1], f.z(0.1, 0.8)).darkened(f.z(0, 0.08))
			if wuerfel(3) == 0 and h < 0.9:
				_behauen(p, q, ton, _ton[2], 0.04, 0.7, lang if x > a[lang] and x1 < b[lang] else -1)
			else:
				f.stein("matt", p, q, ton, _ton[2], 0.045, 1, 0.03)
			x = x1
		y += h


## Gesims aus ungleichen Stücken: verrutscht, angeschlagen, einzelne Kanten fehlen
func _gesims(_w: Form, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, breit := 1.5, c := MARMOR) -> void:
	if absf(f.lage.basis.x.x) < 0.5:  # quer laufende Gesimse sind etwas dicker, damit sich in den Ecken nichts deckt
		y0 -= 0.029
		y1 += 0.033
	var x := x0
	while x < x1 - 0.01:
		var e := minf(x + breit * (f.z(1.5, 2.4) if wuerfel(3) == 0 else f.z(0.6, 1.0)), x1)  # dazwischen immer wieder ein langer, massiver Stein
		if x1 - e < breit * 0.3:
			e = x1
		var ton := c.lerp(TIEFER[1], f.z(0.0, 0.25)).darkened(f.z(0, 0.08))
		f.stein("relief", Vector3(x + 0.006, y0 + f.z(0.0, 0.022), z0), Vector3(e - 0.006, y1 - f.z(0.0, 0.026), z1 - f.z(0.0, 0.035)), ton, HELL[2], 0.04, 1 + wuerfel(2), 0.03)
		x = e


# --- Tragwerk ---




## Pfeiler aus einem einzigen massiven Stein: Fuß, Schaft und Kopf sind am Stück gehauen, ohne Fugen
func _pfeiler(a: Vector3, b: Vector3) -> void:
	_monolith(a, b, true)


## Ein Stein von a bis b, kantig behauen, mit ungleich gebrochenen Kanten
func _monolith(a: Vector3, b: Vector3, kopf: bool) -> void:
	var ton := MARMORBLOCK.lerp([CREME, ROSE, HELL[0]][wuerfel(3)], f.z(0.0, 0.12)).darkened(f.z(0.0, 0.04))
	var m := (a + b) * 0.5
	var h := (b - a) * 0.5
	var hoch := b.y - a.y
	var ringe := [[-0.04, 0.05], [hoch, 0.02]]
	if kopf:
		ringe = [[-0.04, 0.06], [0.4, 0.05], [0.54, -0.02], [1.6, -0.03], [2.9, -0.025], [4.2, -0.035], [hoch - 0.72, -0.03], [hoch - 0.44, 0.1], [hoch - 0.004, 0.12]]
	else:
		ringe = [[0.0, 0.0], [hoch * 0.36, -0.015], [hoch * 0.7, -0.005], [hoch - 0.004, -0.01]]
	var bruch := []  # Breite der gebrochenen Kante je Ecke, läuft durch
	for e in 8:
		bruch.append(f.z(0.07, 0.15) * minf(1.0, minf(h.x, h.z) / 0.35))
	var punkte := []
	for q: Array in ringe:
		var fest: bool = q[1] > 0.0
		var reihe := []
		var x := h.x + float(q[1])
		var z := h.z + float(q[1])
		for e in 4:
			var vx := 1.0 if e in [0, 3] else -1.0
			var vz := 1.0 if e in [0, 1] else -1.0
			var k0: float = bruch[e * 2] * f.z(0.75, 1.3)
			var k1: float = bruch[e * 2 + 1] * f.z(0.75, 1.3)
			var ecke := [Vector3(vx * x, 0, vz * (z - k0)), Vector3(vx * (x - k1), 0, vz * z)]
			if e % 2 == 1:
				ecke.reverse()
			var y := a.y + float(q[0]) + (0.0 if fest or not kopf else f.z(-0.12, 0.12))
			for v: Vector3 in ecke:
				reihe.append(Vector3(m.x, y, m.z) + v + Vector3(f.z(-0.012, 0.012), 0.0, f.z(-0.012, 0.012)))
			# Mitte der nächsten Seite: kaum merklich gewölbt
			var w := Vector3(0, 0, z) if e == 0 else (Vector3(-x, 0, 0) if e == 1 else (Vector3(0, 0, -z) if e == 2 else Vector3(x, 0, 0)))
			var laengs := Vector3(h.x, 0, 0) if e % 2 == 0 else Vector3(0, 0, h.z)
			reihe.append(Vector3(m.x, y, m.z) + w * (1.0 + f.z(-0.035, 0.03)) + laengs * f.z(-0.35, 0.35))
		punkte.append(reihe)
	for i in punkte.size() - 1:
		for k in 12:
			var j := (k + 1) % 12
			var e := [punkte[i][k], punkte[i][j], punkte[i + 1][j], punkte[i + 1][k]]
			var kante := k % 3 == 0
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if wuerfel(2) else [[0, 1, 3], [1, 2, 3]]):
				var n: Vector3 = (e[t[1]] - e[t[0]]).cross(e[t[2]] - e[t[0]]).normalized()
				if n.dot((e[t[0]] + e[t[1]] + e[t[2]]) / 3.0 - Vector3(m.x, e[t[0]].y, m.z)) < 0.0:
					n = -n
				var c := (ton.lerp(HELL[2], 0.5) if kante else ton).darkened(f.z(0.0, 0.055))
				f.tri("matt", e[t[0]], e[t[1]], e[t[2]], n, n, n, c, c, c)
	for k in range(1, 11):  # Oberseite
		f.tri("matt", punkte[-1][0], punkte[-1][k], punkte[-1][k + 1], Vector3.UP, Vector3.UP, Vector3.UP, ton, ton, ton)


func _rahmen(x0: float, x1: float, y0: float, y1: float, c: Color, d := 0.07, vor := 0.012) -> void:
	for q: Array in [[x0, x1, y0, y0 + d], [x0, x1, y1 - d, y1]]:
		_block(Vector3(q[0], q[2], -0.06), Vector3(q[1], q[3], vor), c, c.lightened(0.2), 0.012)
	for x: float in [x0, x1 - d]:
		_block(Vector3(x, y0 + d, -0.06), Vector3(x + d, y1 - d, vor - 0.003), c, c.lightened(0.2), 0.012)


## Untere Wandzone der Halle: Sockel, Felder aus farbigem Stein, Girlandenfries und Gesims in Höhe der Galerie
func _steinzone(l: float, luecken := [], felder := true) -> void:
	var hin := f.lage
	var kanten := [-l]
	for q: Array in luecken:
		kanten.append_array([q[0], q[1]])
	kanten.append(l)
	for i in range(0, kanten.size(), 2):
		var x0: float = kanten[i]
		var x1: float = kanten[i + 1]
		if x1 - x0 < 0.12:
			continue
		_gesims(f, x0, x1, -0.05, 0.42, -0.2, 0.035, 1.3, TAUBE)
		_gesims(f, x0, x1, 0.41, 0.56, -0.2, 0.01, 1.7, CREME)
		var n := maxi(1, roundi((x1 - x0) / 1.7))
		for k in n:
			var u0 := lerpf(x0, x1, float(k) / n)
			var u1 := lerpf(x0, x1, float(k + 1) / n)
			var c := MOOSGRUEN if k % 2 == 0 else ROSE.lerp(CREME, 0.25)
			if felder and k % 2 == 1 and u1 - u0 > 0.8:
				# neben einer Tür endet das Regal am Türrahmen, nicht dahinter
				_wandregal(u0 + (0.19 if i > 0 and k == 0 else 0.0), u1 - (0.19 if i + 2 < kanten.size() and k == n - 1 else 0.0), 0.56, 2.44)
				continue
			_glatt("matt", Vector3(u0 + 0.02, 0, -0.28), Vector3(u1 - 0.02, 2.59, -0.1), MOERTEL, MOERTEL)
			if u1 - u0 > 0.8 and (k % 2 == 0 or felder):
				_tafel(u0 + 0.16, u1 - 0.16, 0.7, 2.32, c, 2 + wuerfel(2))
				for x: float in [u0, u1 - 0.15]:  # Rahmen aus einzelnen Steinen
					var y := 0.56
					while y < 2.43:
						var h := minf(f.z(0.3, 0.62), 2.44 - y)
						if 2.44 - y - h < 0.16:
							h = 2.44 - y
						f.stein("relief", Vector3(x + 0.004, y, -0.2), Vector3(x + 0.15, y + h - 0.006, f.z(-0.005, 0.03)), HELL[0].lerp(HELL[1], f.z(0.3, 1.0)), HELL[2], 0.05, 3, 0.025)
						y += h
			else:
				_ton = HELL
				_mauerwerk(Vector3(u0, 0.56, -0.4), Vector3(u1, 2.44, 0.0), 0, 0.42, 0.0, 0.8)
			if u1 - u0 > 0.8:
				if felder and k % 4 == 1:
					f.lage = hin * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3((u0 + u1) * 0.5, 1.5, -0.03))
					for t in 9:  # Ring aus Keilsteinen
						var w0 := Vector3(cos(TAU * t / 9.0), 0, sin(TAU * t / 9.0))
						var w1 := Vector3(cos(TAU * (t + 1) / 9.0), 0, sin(TAU * (t + 1) / 9.0))
						_quadstein([w0 * 0.3, w0 * 0.47, w1 * 0.47, w1 * 0.3], Vector3.UP, f.z(0.04, 0.07), CREME.lerp(HELL[0], f.z(0.0, 0.6)))
					f.lage = hin
	_gesims(f, -l, l, 2.43, 2.62, -0.2, 0.03, 1.6, CREME)
	_ton = HELL
	_mauerwerk(Vector3(-l, 2.6, -0.35), Vector3(l, 3.12, -0.02), 0, 0.5, 0.0, 1.0)
	var n := maxi(1, roundi(l * 2.0 / 1.25))
	for k in n:
		var x0 := lerpf(-l, l, float(k) / n)
		var x1 := lerpf(-l, l, float(k + 1) / n)
		_girlande(Vector3(x0 + 0.06, 3.04, -0.01), Vector3(x1 - 0.06, 3.04, -0.01), 0.25)
		_block(Vector3(x0 - 0.05, 2.94, -0.1), Vector3(x0 + 0.05, 3.1, 0.02), ROSE, ROSE.lightened(0.2), 0.02)
	_gesims(f, -l, l, 3.1, 3.26, -0.25, 0.05, 1.4, CREME)
	_gesims(f, -l, l, 3.25, 3.4, -0.25, 0.1, 1.8, CREME)


## Gebälk mit Zahnschnitt unter dem Gewölbe
func _gebaelk(l: float) -> void:
	_glatt("matt", Vector3(-l, 6.55, -0.44), Vector3(l, 7.2, -0.05), MOERTEL, MOERTEL)
	_gesims(f, -l, l, 6.56, 6.76, -0.4, 0.05, 1.9, CREME)
	var n := roundi(l * 2.0 / 0.3)
	for k in n:
		if wuerfel(9) == 0:  # ausgebrochen
			continue
		var x := lerpf(-l, l, (k + 0.5) / n) + f.z(-0.02, 0.02)
		f.stein("matt", Vector3(x - f.z(0.07, 0.1), 6.77 + f.z(0.0, 0.05), -0.1), Vector3(x + f.z(0.07, 0.1), 6.97, f.z(0.04, 0.12)), CREME.darkened(f.z(0, 0.14)), HELL[2], 0.06, 2, 0.02)
	_gesims(f, -l, l, 6.96, 7.24, -0.4, 0.24, 1.7, CREME)


## Oberwand aus Quadern, davor Nischen mit Giebel wie im Pantheon
func _oberwand(l: float, nischen: int, krumm := 0) -> void:
	_ton = HELL
	_mauerwerk(Vector3(-l, 3.4, -0.45), Vector3(l, 6.6, -0.03), 0, 0.52, 0.0, 1.25)
	var hin := f.lage
	for k in nischen:
		var x := lerpf(-l, l, (k + 0.5) / nischen)
		var art := (k + krumm) % 2
		f.lage = hin
		_dunkelnische(x, 3.72, 5.35, 0.42)
		_ton = HELL
		_block(Vector3(x - 0.82, 3.42, -0.05), Vector3(x + 0.82, 3.72, 0.16), CREME, HELL[2], 0.03)
		for s: float in [-1.0, 1.0]:
			f.lage = hin
			_trommelsaeule(Vector3(x + s * 0.64, 3.7, 0.08), 0.115, 1.72, ROSE.lerp(CREME, 0.4), 8)
		f.lage = hin
		_block(Vector3(x - 0.84, 5.4, -0.05), Vector3(x + 0.84, 5.58, 0.2), CREME, HELL[2], 0.03)
		if art == 0:
			var p := [Vector3(x - 0.9, 5.57, 0.0), Vector3(x + 0.9, 5.57, 0.0), Vector3(x, 6.06, 0.0)]
			f.platt("matt", PackedVector3Array(p.map(func(v: Vector3) -> Vector3: return v + Vector3(0, 0, 0.1))), Vector3.BACK, STUCK)
			for t: float in [-1.0, 1.0]:
				for e in 3:
					_giebelstein(Vector3(x + t * 0.95, 5.62, 0), Vector3(x - t * 0.03, 6.12, 0), e / 3.0, (e + 1) / 3.0)
		else:
			for e in 7:  # Segmentgiebel
				var w0 := lerpf(-0.9, 0.9, e / 7.0)
				var w1 := lerpf(-0.9, 0.9, (e + 1) / 7.0)
				var u := Vector3(x + sin(w0) * 1.13, 5.62 + (cos(w0) - cos(0.9)) * 1.15, 0.09)
				var v := Vector3(x + sin(w1) * 1.13, 5.62 + (cos(w1) - cos(0.9)) * 1.15, 0.09)
				_giebelstein(u, v + (v - u) * 0.04, 0.0, 1.0)
				f.platt("matt", PackedVector3Array([Vector3(u.x, 5.57, 0.06), Vector3(v.x, 5.57, 0.06), Vector3(v.x, v.y, 0.06), Vector3(u.x, u.y, 0.06)]), Vector3.BACK, STUCK)
		if (k + krumm) % 3 != 2:
			f.lage = hin * _ort(Vector3(x, 3.72, 0.03))  # Vase in der Nische
			_dreh("matt", [Vector2(0.14, 0), Vector2(0.09, 0.12), Vector2(0.22, 0.4), Vector2(0.24, 0.6), Vector2(0.13, 0.82), Vector2(0.19, 0.98), Vector2(0.12, 0.96)], 12, [HELL[1], TAUBE, TAUBE.lightened(0.15), TAUBE, HELL[1], HELL[2]])
		else:
			f.lage = hin * _ort(Vector3(x, 3.72, 0.0))
			_dreh("matt", [Vector2(0.2, 0), Vector2(0.26, 0.34), Vector2(0.3, 0.36), Vector2(0.0, 0.34)], 10, [ROSE])
			f.krone("blatt", Vector3(0, 0.62, 0.02), Vector3(0.36, 0.34, 0.2), 40, 0.24, EFEU[0], EFEU[1], 0.6, true)
	f.lage = hin


## Ein Stein im Giebel zwischen den Anteilen t0 und t1 der Strecke von a nach b
func _giebelstein(a: Vector3, b: Vector3, t0: float, t1: float) -> void:
	var hin := f.lage
	var d := b - a
	var w := atan2(d.y, d.x)
	if d.x < 0.0:
		w = atan2(-d.y, -d.x)
	f.lage = hin * Transform3D(Basis(Vector3.BACK, w + f.z(-0.03, 0.03)), a.lerp(b, (t0 + t1) * 0.5) * Vector3(1, 1, 0))
	var l := d.length() * (t1 - t0) * 0.5
	f.stein("relief", Vector3(-l + 0.004, -f.z(0.05, 0.075), -0.03), Vector3(l - 0.004, f.z(0.05, 0.085), f.z(0.19, 0.25)), HELL[1].lerp(CREME, f.z(0.0, 1.0)), HELL[2], 0.05, 2, 0.025)
	f.lage = hin


func _dunkelnische(x: float, y0: float, y1: float, r: float) -> void:
	var p := PackedVector3Array([Vector3(x - r, y0, 0.056), Vector3(x + r, y0, 0.056)])
	for k in 13:
		var w := PI * k / 12.0
		p.append(Vector3(x + cos(w) * r, y1 - r + sin(w) * r, 0.056))
	f.platt("matt", p, Vector3.BACK, DUNKEL.lerp(TAUBE, 0.25))
	for k in 9:
		var w := PI * (k + 0.5) / 9.0
		var alt := f.lage
		f.lage = alt * Transform3D(Basis(Vector3.BACK, w - PI * 0.5), Vector3(x + cos(w) * (r + 0.05), y1 - r + sin(w) * (r + 0.05), 0))
		f.stein("matt", Vector3(-0.085, -0.07, -0.05), Vector3(0.085, 0.08, 0.1), HELL[1], HELL[2], 0.05, 1, 0.015)
		f.lage = alt


## Statt Schriftrollen manchmal Bücher oder Flaschen in ein Fach stellen. hinten/vorn: Tiefe des Fachs. false: Hier kommen Rollen hin
func _andere_ware(x0: float, x1: float, y: float, frei: float, hinten: float, vorn: float) -> bool:
	var los := wuerfel(20)
	if los >= 7:
		return false
	var x := x0
	if los < 4:  # Bücher, dahinter manchmal noch Flaschen
		x = _buecher(x0, lerpf(x0, x1, f.z(0.5, 1.0)), y, frei, hinten, vorn)
		if x1 - x < 0.28 or wuerfel(2) == 0:
			return true
		x += 0.05
	_flaschen(x, x1, y, frei, hinten, vorn)
	return true


## Lederbücher mit Bünden am Rücken, verschieden hoch und dick; das letzte lehnt an der Reihe. Gibt zurück, wo die Reihe endet
func _buecher(x0: float, x1: float, y: float, frei: float, hinten: float, vorn: float) -> float:
	var hin := f.lage
	var x := x0
	var hoch := 0.0
	while x < x1 - 0.17:
		var dick := f.z(0.034, 0.066)
		hoch = minf(f.z(0.2, 0.31), frei - 0.03)
		f.lage = hin * Transform3D(Basis(Vector3.UP, f.z(-0.03, 0.03)), Vector3(x, y - 0.004, vorn - f.z(0.006, 0.034)))
		_buch(dick, hoch, (vorn - hinten) * f.z(0.62, 0.74))
		x += dick + f.z(0.003, 0.008)
	if hoch > 0.0:  # schräg angelehnt: die obere linke Kante berührt das letzte Buch
		var h := hoch * f.z(0.82, 0.92)
		var w := f.z(0.17, 0.26)
		f.lage = hin * Transform3D(Basis(Vector3.BACK, w), Vector3(x + sin(w) * h + 0.004, y - 0.003, vorn - 0.021))
		_buch(0.042, h, (vorn - hinten) * 0.66)
		x += sin(w) * h + 0.05
	f.lage = hin
	return x


func _buch(dick: float, hoch: float, tief: float) -> void:
	var c: Color = [NUSS.lightened(0.08), ROSE.darkened(0.12), ROSE.lightened(0.05), MOOSGRUEN.darkened(0.12), TAUBE.darkened(0.12), Color("c9a27c"), Color("d9c096")][wuerfel(7)]
	c = c.darkened(f.z(0.0, 0.12))
	_glatt("relief", Vector3(0.0, 0.0, -tief), Vector3(dick, hoch, 0.0), c, c.lightened(0.15))
	_glatt("relief", Vector3(0.006, hoch * 0.5, -tief - 0.001), Vector3(dick - 0.006, hoch + 0.003, -0.008), CREME, CREME)  # Seiten
	for t: float in [0.2, 0.74]:
		_glatt("relief", Vector3(-0.0012, hoch * t, -0.03), Vector3(dick + 0.0012, hoch * t + 0.016, 0.005), c.lightened(0.28), c.lightened(0.35))


## Bauchige und schlanke Flaschen aus mattem Glas und Ton, mit Korken
func _flaschen(x0: float, x1: float, y: float, frei: float, hinten: float, vorn: float) -> void:
	var hin := f.lage
	var zahl := maxi(1, floori((x1 - x0) / 0.135))
	var weit := (x1 - x0) / zahl
	for k in zahl:
		if zahl > 2 and wuerfel(5) == 0:
			continue
		var c: Color = [MOOSGRUEN.darkened(0.18), MOOSGRUEN.lerp(PATINA, 0.4), TAUBE.darkened(0.05), ROSE.darkened(0.1), Color("b98a5e")][wuerfel(5)]
		var h := minf(f.z(0.23, 0.32), frei - 0.035)
		var r := f.z(0.044, 0.054)
		f.lage = hin * Transform3D(Basis(Vector3.UP, f.z(0, TAU)), Vector3(x0 + weit * (k + 0.5) + f.z(-0.008, 0.008), y - 0.003, (hinten + vorn) * 0.5 + f.z(-0.008, 0.008)))
		var profil := [Vector2(r * 0.9, 0), Vector2(r, h * 0.1), Vector2(r, h * 0.55), Vector2(r * 0.42, h * 0.72), Vector2(r * 0.36, h * 0.9), Vector2(r * 0.5, h * 0.92), Vector2(r * 0.46, h * 0.96)]
		if wuerfel(2):  # bauchig
			profil = [Vector2(r * 0.6, 0), Vector2(r * 1.05, h * 0.22), Vector2(r * 0.95, h * 0.42), Vector2(r * 0.38, h * 0.6), Vector2(r * 0.32, h * 0.88), Vector2(r * 0.5, h * 0.91), Vector2(r * 0.46, h * 0.96)]
		_dreh("relief", profil, 8, [c, c, c.lightened(0.1), c.lightened(0.05), c.lightened(0.2), c.lightened(0.2)])
		f.rohr("relief", [Vector3(0, h * 0.93, 0), Vector3(0, h, 0), Vector3(0, h + 0.001, 0)], [r * 0.34, r * 0.3, 0.0], 6, Color("c9a27c"), Color("d9c096"))
	f.lage = hin


## Schriftrollenregal, bündig in die Wand gebaut: liegt ganz in der Mauer, vorn stehen nur die Bretter 2 cm vor
func _wandregal(x0: float, x1: float, y0: float, y1: float) -> void:
	_glatt("matt", Vector3(x0 + 0.004, y0 - 0.12, -0.165), Vector3(x1 - 0.004, y1, -0.148), DUNKEL, DUNKEL)
	_glatt("matt", Vector3(x0 + 0.006, y0 - 0.12, -0.147), Vector3(x1 - 0.006, y0 + 0.03, -0.06), NUSS.darkened(0.3), NUSS.darkened(0.3))
	var spalten := maxi(1, roundi((x1 - x0) / 0.95))
	var reihen := maxi(2, roundi((y1 - y0) / 0.44))
	for k in spalten + 1:
		var x := clampf(lerpf(x0, x1, float(k) / spalten), x0 + 0.05, x1 - 0.05)
		_holz(Vector3(x - 0.05, y0, -0.15), Vector3(x + 0.05, y1, 0.02), NUSS, NUSS)
	for r in reihen + 1:
		var y := clampf(lerpf(y0, y1, float(r) / reihen), y0 + 0.035, y1 - 0.035)
		_holz(Vector3(x0 + 0.01, y - 0.03, -0.15), Vector3(x1 - 0.01, y + 0.03, 0.008), NUSS, NUSS)
	var d := 0.055
	for k in spalten:
		for r in reihen:
			var mx := lerpf(x0, x1, (k + 0.5) / spalten)
			var w := (x1 - x0) / spalten - 0.14
			var y := lerpf(y0, y1, float(r) / reihen) + (0.065 if r == 0 else 0.03)
			var frei := (y1 - y0) / reihen - 0.09
			if wuerfel(12) == 0 or _andere_ware(mx - w * 0.5, mx + w * 0.5, y, (y1 - y0) / reihen - (0.105 if r == 0 else 0.07), -0.145, 0.0):
				continue
			var je := floori(w / (d * 2.05))
			var liegt := {}  # eine Rolle liegt nur dort, wo zwei darunter sie tragen
			for z in mini(3, floori(frei / (d * 1.8))):
				for e in je - z:
					if z > 0 and (wuerfel(5) == 0 or not (liegt.has(Vector2i(z - 1, e)) and liegt.has(Vector2i(z - 1, e + 1)))):
						continue
					liegt[Vector2i(z, e)] = true
					var o := Vector3(mx + (e - (je - z - 1) * 0.5) * d * 2.05, y + d + z * d * 1.75, -0.02 - f.z(0.0, 0.05))
					var c := [Color("ecdcb8"), Color("d9c096"), Color("e6cfa8"), Color("c9a27c")][wuerfel(4)] as Color
					f.rohr("relief", [o - Vector3(0, 0, 0.09), o, o + Vector3(0, 0, 0.003)], [d, d, 0.0], 6, c.darkened(0.2), c.lightened(0.06))


func _schlichtwand(l: float, y0: float, y1: float, luecken := [], regale := []) -> void:
	for q: Array in regale:
		_wandregal(q[0], q[1], y0, y0 + 2.3)
	luecken = luecken + regale
	luecken.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	_ton = TIEFER
	var x := -l - 0.04
	for q: Array in luecken:
		_mauerwerk(Vector3(x, y0, -0.45), Vector3(q[0], y1, -0.03), 0, 0.52, 0.0, 1.1)
		_mauerwerk(Vector3(q[0], 2.3, -0.45), Vector3(q[1], y1, -0.03), 0, 0.52, 0.0, 1.1)
		x = q[1]
	_mauerwerk(Vector3(x, y0, -0.45), Vector3(l + 0.04, y1, -0.03), 0, 0.52, 0.0, 1.1)


func _tuerrahmen(x0: float, x1: float, tief := 0.6) -> void:
	_ton = HELL
	for s: Array in [[x0 - 0.2, x0 + 0.02], [x1 - 0.02, x1 + 0.2]]:
		for k in 5:
			f.stein("matt", Vector3(s[0], k * 0.455, -tief), Vector3(s[1], (k + 1) * 0.455 - 0.006, 0.07), CREME.darkened(f.z(0, 0.1)), HELL[2], 0.02, 2, 0.022)
	f.stein("matt", Vector3(x0 - 0.3, 2.27 - f.z(0.0, 0.03) - (0.035 if absf(f.lage.basis.x.x) < 0.5 and f.lage.basis.x.z > 0.0 else 0.0), -tief), Vector3(x1 + 0.3, 2.56, 0.1), CREME, HELL[2], 0.02, 3, 0.03)
	_block(Vector3(x0 - 0.38, 2.55, -0.1), Vector3(x1 + 0.38, 2.693, 0.15), CREME, HELL[2], 0.025)


# --- Gewölbe ---

## Kassette auf der gekrümmten Fläche ort(u, v): Rippen und Rahmen aus groben Steinen, dahinter Bruchstein. offen: Licht fällt hindurch
func _kassette(ort: Callable, u0: float, u1: float, v0: float, v1: float, offen: bool, stufen := 3) -> void:
	var m: Vector3 = ort.call((u0 + u1) * 0.5, (v0 + v1) * 0.5)
	var aus: Vector3 = ((ort.call(u1, (v0 + v1) * 0.5) - ort.call(u0, (v0 + v1) * 0.5)) as Vector3).cross(ort.call((u0 + u1) * 0.5, v1) - ort.call((u0 + u1) * 0.5, v0)).normalized()
	if aus.dot(m - Vector3(m.x if absf(m.x) > R else 0.0, K, MZ if f.lage.origin.z == 0.0 else 0.0)) < 0.0:
		aus = -aus
	var ecke := func(rand: float, tief: float) -> Array:
		var r := []
		for q: Array in [[u0, v0, 1, 1], [u1, v0, -1, 1], [u1, v1, -1, -1], [u0, v1, 1, -1]]:
			r.append((ort.call(q[0] + q[2] * (u1 - u0) * rand, q[1] + q[3] * (v1 - v0) * rand) as Vector3) + aus * tief)
		return r
	var tiefe := 0.24 + 0.09 * stufen
	var rippe := [ecke.call(0.0, 0.0), ecke.call(0.15, 0.0), ecke.call(0.15, 0.16), ecke.call(0.255, 0.18), ecke.call(0.255, tiefe)]
	var mg := GEWOELBEFUGE
	for k in 4:  # dunkler Mörtel unter den Steinen
		for i in 4:
			var j := (i + 1) % 4
			var n := -aus
			if k % 2 == 1:
				n = m - (rippe[k][i] + rippe[k][j]) * 0.5
				n = (n - aus * n.dot(aus)).normalized()
			f.platt("matt", PackedVector3Array([rippe[k][i], rippe[k][j], rippe[k + 1][j], rippe[k + 1][i]]), n, mg)
			var a: Vector3 = rippe[k][i]
			var b: Vector3 = rippe[k][j]
			var c: Vector3 = rippe[k + 1][j]
			var d: Vector3 = rippe[k + 1][i]
			if k == 3:
				continue
			var teile := maxi(1, roundi(a.distance_to(b) / [1.5, 3.0, 3.0][k]))
			var schnitt := [0.0]
			for t in range(1, teile):
				schnitt.append((t + f.z(-0.08, 0.08)) / teile)
			schnitt.append(1.0)
			for t in teile:
				var x: float = schnitt[t]
				var y: float = schnitt[t + 1]
				_quadstein([a.lerp(b, x), a.lerp(b, y), d.lerp(c, y), d.lerp(c, x)], n, [0.06, 0.012, 0.035][k] + f.z(0.0, 0.02), [HELL[1].lerp(CREME, f.z(0.3, 0.5)), HELL[1].lerp(HELL[0], 0.3), HELL[0].lerp(HELL[1], 0.35)][k].darkened(f.z(0.0, 0.03)))
	var alt: Array = rippe[4]
	if not offen:
		f.platt("matt", PackedVector3Array(alt), -aus, mg.darkened(0.2))
		var nx := maxi(1, roundi((alt[0] as Vector3).distance_to(alt[1]) / 4.0))
		var ny := maxi(1, roundi((alt[0] as Vector3).distance_to(alt[3]) / 4.0))
		for y in ny:
			var schnitt := [0.0]
			for x in range(1, nx):
				schnitt.append((x + f.z(-0.25, 0.25)) / nx)
			schnitt.append(1.0)
			for x in nx:
				var p := func(u: float, v: float) -> Vector3: return (alt[0] as Vector3).lerp(alt[1], u).lerp((alt[3] as Vector3).lerp(alt[2], u), v)
				_quadstein([p.call(schnitt[x], float(y) / ny), p.call(schnitt[x + 1], float(y) / ny), p.call(schnitt[x + 1], (y + 1.0) / ny), p.call(schnitt[x], (y + 1.0) / ny)], -aus, 0.03, TIEFER[0].lerp(ROSE, 0.3).darkened(f.z(0.06, 0.12)))
	# Außenhaut, damit die Sonne nur durch die Öffnungen scheint
	var haut: Array = ecke.call(-0.06, tiefe + 0.12)
	if offen:
		for i in 4:
			var j := (i + 1) % 4
			f.platt("matt", PackedVector3Array([haut[i], haut[j], alt[j] + aus * 0.05, alt[i] + aus * 0.05]), aus, STUCK_TIEF)
		for i in 5:  # Efeu wächst herein
			f.krone("blatt", (alt[i % 4] as Vector3).lerp(alt[(i + 1) % 4], f.z(0.2, 0.8)), Vector3(0.24, 0.2, 0.24), 12, 0.22, EFEU[0], EFEU[1], 0.9, true)
	else:
		f.platt("matt", PackedVector3Array(haut), aus, STUCK_TIEF)


func _tonnen() -> void:
	_ruhig = true
	f.lage = Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:
		var ort := func(u: float, v: float) -> Vector3: return Vector3(s * u, K + sin(v) * R, MZ - cos(v) * R)
		for i in 6:
			var u0 := lerpf(R + 0.55, 23.27, i / 6.0)
			var u1 := lerpf(R + 0.55, 23.27, (i + 1) / 6.0)
			for k in 9:
				_kassette(ort, u0, u1, lerpf(0.02, PI - 0.02, k / 9.0), lerpf(0.02, PI - 0.02, (k + 1) / 9.0), k == 4 and i != 3)
		for k in 21:  # Gurtbogen zwischen Kuppel und Tonne
			var v0 := PI * k / 21.0
			var v1 := PI * (k + 1) / 21.0
			var m := (v0 + v1) * 0.5
			f.lage = Transform3D(Basis(Vector3.RIGHT, m - PI * 0.5), Vector3(s * (R + 0.27), K + sin(m) * (R + 0.16), MZ - cos(m) * (R + 0.16)))
			var w := (v1 - v0) * R * 0.5
			_behauen(Vector3(-0.36, -0.3 - f.z(0.0, 0.07), -w + 0.006), Vector3(0.36, 0.6, w - 0.006), _steinfarbe(), HELL[2], 0.045, 0.4)
		f.lage = Transform3D.IDENTITY
		for t: float in [-1.0, 1.0]:  # Kämpfer: schließt die Fuge zwischen Gebälk und Gewölbe
			var z0 := MZ + t * (R - 0.01)
			var z1 := MZ + t * (R + 1.1)
			_glatt("matt", Vector3(minf(s * R, s * 23.8), 7.06, minf(z0, z1)), Vector3(maxf(s * R, s * 23.8), 7.75, maxf(z0, z1)), GEWOELBEFUGE, GEWOELBEFUGE)
			f.lage = Transform3D(Basis(Vector3.UP, 0.0 if t < 0.0 else PI), Vector3(s * 15.2, 0, z0))
			_gesims(f, -8.05, 8.05, 7.2, 7.62, -0.3, 0.07, 1.6, HELL[1])
			f.lage = Transform3D.IDENTITY
		for k in 24:  # Haut über dem Gurtbogen
			var p := []
			for q: Array in [[0.0, k], [1.0, k], [1.0, k + 1], [0.0, k + 1]]:
				p.append(Vector3(s * (R - 0.15 + q[0]), K + sin(PI * q[1] / 24.0) * (R + 0.62), MZ - cos(PI * q[1] / 24.0) * (R + 0.62)))
			var nn := Vector3(0, sin(PI * (k + 0.5) / 24.0), -cos(PI * (k + 0.5) / 24.0))
			f.platt("matt", PackedVector3Array(p), nn, STUCK_TIEF)
			f.platt("matt", PackedVector3Array(p.map(func(v: Vector3) -> Vector3: return v - nn * 0.05)), -nn, STUCK_TIEF)
	_ruhig = false


func _kuppel() -> void:
	_ruhig = true
	f.lage = _ort(Vector3(0, 0, MZ))
	var q := R * sqrt(2.0)
	var n := 64
	var auf := func(w: float, t: float) -> Vector3:  # Hängezwickel: Kugelstück zwischen den vier Bögen
		var rho := R / maxf(absf(cos(w)), absf(sin(w)))
		var h0 := sqrt(maxf(q * q - rho * rho, 0.0))
		var h := lerpf(h0, R, t)
		var r := sqrt(maxf(q * q - h * h, 0.0))
		return Vector3(cos(w) * r, K + h, sin(w) * r)
	for i in n:
		for k in 5:
			var w0 := TAU * i / n
			var w1 := TAU * (i + 1) / n
			var p := [auf.call(w0, k / 5.0), auf.call(w1, k / 5.0), auf.call(w1, (k + 1) / 5.0), auf.call(w0, (k + 1) / 5.0)]
			var norm := p.map(func(v: Vector3) -> Vector3: return -(v - Vector3(0, K, 0)).normalized())
			var c := STUCK_TIEF.lerp(GEWOELBEFUGE, 0.65)
			p = [p[0] - norm[0] * 0.1, p[1] - norm[1] * 0.1, p[2] - norm[2] * 0.1, p[3] - norm[3] * 0.1]  # Fugengrund hinter den Steinen
			f.tri("matt", p[0], p[1], p[2], norm[0], norm[1], norm[2], c, c, c)
			f.tri("matt", p[0], p[2], p[3], norm[0], norm[2], norm[3], c, c, c)
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				f.tri("matt", p[t[0]] - norm[t[0]] * 0.4, p[t[1]] - norm[t[1]] * 0.4, p[t[2]] - norm[t[2]] * 0.4, -norm[t[0]], -norm[t[1]], -norm[t[2]], c, c, c)
	for k in 7:  # Bruchstein auf den Zwickeln
		for ecke_ in 4:
			var mitte := PI * 0.25 + ecke_ * PI * 0.5
			var t0 := k / 7.0
			var t1 := (k + 1) / 7.0
			# Die Zwickel sind unten schmal und oben breit: Winkel, an denen die Kugel die Bögen schneidet
			var kugel := func(w: float, t: float) -> Vector3:
				var rho := sqrt(maxf(q * q - t * t * R * R, 0.0))
				return Vector3(cos(w) * rho, K + t * R, sin(w) * rho)
			var h0: float = PI * 0.25 - acos(clampf(R / sqrt(q * q - t0 * t0 * R * R), -1.0, 1.0))
			var h1: float = PI * 0.25 - acos(clampf(R / sqrt(q * q - t1 * t1 * R * R), -1.0, 1.0))
			var teile := maxi(1, roundi(h1 * 2.0 * R / 1.3))
			for e in teile:
				var x0 := float(e) / teile
				var x1 := float(e + 1) / teile
				var e0: Vector3 = kugel.call(mitte + lerpf(-h0, h0, x0), t0)
				var e1: Vector3 = kugel.call(mitte + lerpf(-h0, h0, x1), t0)
				var e2: Vector3 = kugel.call(mitte + lerpf(-h1, h1, x1), t1)
				var e3: Vector3 = kugel.call(mitte + lerpf(-h1, h1, x0), t1)
				_quadstein([e0, e1, e2, e3], (Vector3(0, K, 0) - (e2 + e3) * 0.5).normalized(), 0.06, _steinfarbe())
	# Ringgesims
	var hin := f.lage
	for i in 40:
		var w := TAU * (i + 0.5) / 40
		var l := R * TAU / 40.0 * 0.5
		for g: Array in [[-0.18, 0.12, 0.16, CREME], [0.11, 0.3, 0.02, STUCK], [0.28, 0.56, 0.3, CREME]]:
			f.lage = hin * Transform3D(Basis(Vector3.UP, -w - PI * 0.5), Vector3(cos(w) * R, K + R, sin(w) * R))
			f.stein("relief", Vector3(-l, g[0], -0.3), Vector3(l, g[1], g[2] - f.z(0.0, 0.05)), (g[3] as Color).lerp(TIEFER[1], f.z(0.0, 0.3)), HELL[2], 0.04, 3, 0.03)
	f.lage = hin
	_dreh("matt", [Vector2(R + 0.32, K + R - 0.6), Vector2(R + 0.32, K + R + 1.2)], 40, [STUCK_TIEF])
	var ort := func(u: float, v: float) -> Vector3: return Vector3(cos(u) * cos(v) * R, K + R + 0.4 + sin(v) * KUPPEL, sin(u) * cos(v) * R)
	var grad := [0.1, 0.34, 0.56, 0.75, 0.91, 1.03]
	for r in 5:
		for i in 20:
			_kassette(ort, TAU * i / 20.0, TAU * (i + 1) / 20.0, grad[r], grad[r + 1], false, 3 if r < 4 else 2)
	for r: Array in [[0.0, 0.1], [1.03, 1.15], [1.15, 1.26]]:  # glatte Ringe unter und um das Auge
		for i in 40:
			var u0 := TAU * i / 40.0
			var u1 := TAU * (i + 1) / 40.0
			var p := [ort.call(u0, r[0]), ort.call(u1, r[0]), ort.call(u1, r[1]), ort.call(u0, r[1])]
			var nn: Vector3 = (Vector3(0, K + R, 0) - p[0]).normalized()
			f.platt("matt", PackedVector3Array(p), nn, GEWOELBEFUGE)
			_quadstein(p, nn, 0.06, _steinfarbe())
			f.platt("matt", PackedVector3Array(p.map(func(v: Vector3) -> Vector3: return v - nn * 0.5)), -nn, STUCK_TIEF)
	for i in 20:  # Rand des Auges
		var w := TAU * (i + 0.5) / 20
		var r := cos(1.26) * R + 0.12
		f.lage = hin * Transform3D(Basis(Vector3.UP, -w - PI * 0.5), Vector3(cos(w) * r, AUGE_Y + 0.4, sin(w) * r))
		f.stein("matt", Vector3(-0.27, -0.12, -0.3), Vector3(0.27, 0.62, 0.16), CREME.darkened(f.z(0, 0.1)), HELL[2], 0.03, 2, 0.04)
		if i % 3 != 1:
			_ranke([Vector3(0, 0.2, 0.2), Vector3(0.05, -0.5, 0.25), Vector3(-0.05, -f.z(0.9, 2.3), 0.22)], 0.2, EFEU, 7.0, false)
	f.lage = Transform3D.IDENTITY
	_ruhig = false


## Halbrunde Schildwand über dem Gebälk mit großen Fenstern
func _schildwand(fenster: Array, seite: float) -> void:
	_ruhig = true
	var loecher := []
	for q: Array in fenster:
		loecher.append([q[0], q[1], q[2], q[3], q[4], "tor"])
	var hin := f.lage
	# Fläche in Streifen, oben am Bogen beschnitten
	var n := 56
	for i in n:
		var x0 := lerpf(-R, R, float(i) / n)
		var x1 := lerpf(-R, R, float(i + 1) / n)
		var m := (x0 + x1) * 0.5
		var o0 := K + sqrt(maxf(R * R - x0 * x0, 0.0)) + 0.75
		var o1 := K + sqrt(maxf(R * R - x1 * x1, 0.0)) + 0.75
		var teile := [[K - 0.05, K - 0.05, o0, o1]]
		for l: Array in loecher:
			if absf(m - l[0]) < l[1] * 0.5:
				var ob := func(x: float) -> float: return _bogen(l, clampf(x - l[0], -l[1] * 0.5, l[1] * 0.5))
				teile = [[K - 0.05, K - 0.05, l[2], l[2]], [ob.call(x0), ob.call(x1), o0, o1]]
		for t: Array in teile:
			for d: float in [0.0, -0.6]:
				f.platt("putz", PackedVector3Array([Vector3(x0, t[0], d), Vector3(x1, t[1], d), Vector3(x1, t[3], d), Vector3(x0, t[2], d)]), Vector3.BACK if d == 0.0 else Vector3.FORWARD, STUCK_TIEF.lerp(GEWOELBEFUGE, 0.7))
	var y0 := K
	while y0 < K + R - 0.1:  # Bruchsteinlagen, die dem Bogen und den Fenstern folgen
		var y1 := minf(y0 + f.z(0.62, 0.8), K + R)
		var frei := func(y: float) -> Array:
			var halb := sqrt(maxf(R * R - (y - K) * (y - K), 0.0))
			var teile := [-halb]
			for l: Array in [loecher[1], loecher[0], loecher[2]]:
				var b := 0.0
				if y > l[2] - 0.1 and y < l[3]:
					b = l[1] * 0.5 + 0.1
					if y > l[3] - l[4]:
						b = l[1] * 0.5 * sqrt(maxf(0.0, 1.0 - pow((y - l[3] + l[4]) / l[4], 2.0))) + 0.1
				teile.append_array([clampf(l[0] - b, -halb, halb), clampf(l[0] + b, -halb, halb)])
			teile.append(halb)
			return teile
		var unten: Array = frei.call(y0)
		var oben: Array = frei.call(y1)
		for i in range(0, unten.size(), 2):
			var weit := maxf(unten[i + 1] - unten[i], oben[i + 1] - oben[i])
			if weit < 0.1:
				continue
			var teile := maxi(1, roundi(weit / f.z(1.0, 1.3)))
			var schnitt := [0.0]
			for k in range(1, teile):
				schnitt.append((k + f.z(-0.25, 0.25)) / teile)
			schnitt.append(1.0)
			for k in teile:
				_quadstein([Vector3(lerpf(unten[i], unten[i + 1], schnitt[k]), y0, 0), Vector3(lerpf(unten[i], unten[i + 1], schnitt[k + 1]), y0, 0), Vector3(lerpf(oben[i], oben[i + 1], schnitt[k + 1]), y1, 0), Vector3(lerpf(oben[i], oben[i + 1], schnitt[k]), y1, 0)], Vector3.BACK, 0.05, _steinfarbe())
		y0 = y1
	_ton = HELL
	for l: Array in loecher:
		_steinbogen(l, l[2], 0.7, 0.34)
		_block(Vector3(l[0] - l[1] * 0.5 - 0.35, l[2] - 0.24, -0.53), Vector3(l[0] + l[1] * 0.5 + 0.35, l[2] + 0.02, 0.22), CREME, HELL[2], 0.04)
		var stab := maxi(1, roundi(l[1] / 0.75))
		for k in range(1, stab):  # Holzsprossen
			var x := lerpf(-l[1] * 0.5, l[1] * 0.5, float(k) / stab)
			f.balken("matt", Vector3(l[0] + x, l[2], -0.3), Vector3(l[0] + x, _bogen(l, x) + 0.05, -0.3), 0.1, 0.1, NUSS, Vector3.BACK)
		var y: float = l[2] + 0.95
		while y < l[3] - 0.3:
			var halb: float = l[1] * 0.5 if y < l[3] - l[4] else l[1] * 0.5 * sqrt(maxf(0.0, 1.0 - pow((y - l[3] + l[4]) / l[4], 2.0)))
			f.balken("matt", Vector3(l[0] - halb, y, -0.3), Vector3(l[0] + halb, y, -0.3), 0.09, 0.085, NUSS, Vector3.BACK)
			y += 0.95
		_ranke([Vector3(l[0] - l[1] * 0.42, l[2] + 0.1, 0.24), Vector3(l[0] - l[1] * 0.2, l[2] - 0.25, 0.26), Vector3(l[0] + l[1] * 0.15 * seite, l[2] - 0.7, 0.2)], 0.2, EFEU, 7.0, false)
	f.lage = hin
	_ruhig = false


# --- Einbauten ---

func _bruestung(a: Vector3, b: Vector3) -> void:
	if b.x - a.x < 1.0:  # Endpfosten
		_block(a, Vector3(b.x, a.y + 0.2, b.z), TAUBE, CREME, 0.03)
		_block(a + Vector3(0.04, 0.18, 0.04), b - Vector3(0.04, 0.16, 0.04), CREME, HELL[2], 0.03)
		_block(Vector3(a.x - 0.03, b.y - 0.18, a.z - 0.03), Vector3(b.x + 0.03, b.y, b.z + 0.03), CREME, HELL[2], 0.04)
		return
	var h := b.y - a.y
	_ton = [ROSE.darkened(0.3), ROSE.lerp(TIEFER[0], 0.4), ROSE.lerp(CREME, 0.4)]
	_mauerwerk(a + Vector3(0, 0.1, 0.04), b - Vector3(0, 0.12, 0.04), 0, 0.26, 0.0, 0.5)
	for s in [0, 2]:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = q[0]
		_gesims(f, -l, l, 0.0, 0.16, -0.08, 0.03, 1.3, CREME)
		_gesims(f, -l, l, h - 0.16, h - 0.0045, -(b.z - a.z) * 0.5 - 0.0, 0.06, 1.3, CREME)
		var n := roundi(l * 2.0 / 0.3)
		for k in n:
			if k % 8 == 0:
				var x := lerpf(-l, l, (k + 0.5) / n)
				_block(Vector3(x - 0.16, 0.15, -0.07), Vector3(x + 0.16, h - 0.15, 0.025), CREME, HELL[2], 0.025)
				continue
			f.lage = (q[0] as Transform3D) * _ort(Vector3(lerpf(-l, l, (k + 0.5) / n), 0.15, -0.012))
			_dreh("matt", [Vector2(0.075, 0), Vector2(0.052, 0.08), Vector2(0.085, 0.26), Vector2(0.052, 0.48), Vector2(0.075, 0.7)], 7, [CREME, CREME.darkened(0.08), HELL[2], CREME, HELL[2]])
	f.lage = Transform3D.IDENTITY


## Tempelarchiv: Fächer voller Schriftrollen in einem Rahmen aus Stein und Holz
func _rollenregal(a: Vector3, b: Vector3, seiten: Array, spalten: int, reihen: int) -> void:
	_ton = EINBAU
	_glatt("matt", a + Vector3(0.2, 0, 0.2), b - Vector3(0.2, 0.1, 0.2), DUNKEL, DUNKEL)
	_block(Vector3(a.x - 0.04, 0, a.z - 0.04), Vector3(b.x + 0.04, 0.2, b.z + 0.04), TAUBE, CREME, 0.035)
	var gross := b.y > 3.0
	_block(Vector3(a.x, b.y - 0.2, a.z), Vector3(b.x, b.y, b.z), EINBAU[1], EINBAU[2], 0.04)
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = q[0]
		if not s in seiten:
			if l < 1.0:
				_block(Vector3(-l, 0.19, -0.115), Vector3(l, b.y - 0.19, -0.004), EINBAU[1], EINBAU[2], 0.03)
			else:
				_mauerwerk(Vector3(-l, 0.19, -0.25), Vector3(l, b.y - 0.19, -0.01), 0, 0.45, 0.0, 0.9)
			continue
		var oben := b.y - (0.2 if not gross else 1.3)
		var fach := (oben - 0.2) / reihen
		var stirn := 0.06 if (b.x - a.x if s % 2 == 1 else b.z - a.z) > 2.0 else 0.18  # Platz für die Steinplatte an der Schmalseite
		for k in spalten + 1:
			var x := lerpf(-l, l, float(k) / spalten)
			x = clampf(x, -l + stirn, l - stirn)
			_holz(Vector3(x - 0.06, 0.18, -0.24), Vector3(x + 0.06, oben, -0.0135), NUSS.darkened(f.z(0.05, 0.15)), NUSS.lightened(0.12), 0.018)
		for r in reihen + 1:
			var y := 0.2 + fach * r
			_holz(Vector3(-l + stirn - 0.04, y - 0.035, -0.24), Vector3(l - stirn + 0.037, y + 0.03, -0.019), NUSS.darkened(f.z(0.0, 0.1)), NUSS.lightened(0.15), 0.015)
		for k in spalten:
			for r in reihen:
				var links := clampf(lerpf(-l, l, float(k) / spalten), -l + stirn, l - stirn)
				var rechts := clampf(lerpf(-l, l, (k + 1.0) / spalten), -l + stirn, l - stirn)
				var mx := (links + rechts) * 0.5
				var y := 0.2 + fach * r + 0.03
				if wuerfel(7) == 0:
					f.lage = (q[0] as Transform3D)
					_krug(Vector3(mx, y, -0.14), fach * 0.8 / 1.02, TERRA.lightened(0.1))
					continue
				f.lage = q[0]
				if _andere_ware(links + 0.075, rechts - 0.075, y, fach - 0.07, -0.19, -0.025):
					continue
				var d := 0.058
				var je := maxi(2, floori((rechts - links - 0.16) / (d * 2.05)))
				for z in 3:
					for e in je - z:
						if z == 2 and wuerfel(3) == 0 or (z + 1) * d * 1.85 > fach - 0.08:
							continue
						var o := Vector3(mx + (e - (je - z - 1) * 0.5) * d * 2.05, y + d + z * d * 1.75, -0.03 - f.z(0.0, 0.07))
						var c := [Color("ecdcb8"), Color("d9c096"), Color("e6cfa8"), Color("c9a27c")][wuerfel(4)] as Color
						f.rohr("relief", [o - Vector3(0, 0, 0.16), o], [d, d], 7, c.darkened(0.25), c)
						var kap := PackedVector3Array()
						for t in 7:
							kap.append(o + Vector3(cos(TAU * t / 7.0), sin(TAU * t / 7.0), 0) * d)
						f.platt("relief", kap, Vector3.BACK, c.lightened(0.12))
						f.platt("relief", PackedVector3Array([o + Vector3(-0.02, -0.02, 0.003), o + Vector3(0.02, -0.02, 0.003), o + Vector3(0.02, 0.02, 0.003), o + Vector3(-0.02, 0.02, 0.003)]), Vector3.BACK, ROSE.darkened(0.2))
		if gross:  # Brüstung der mittleren Galerie obenauf
			f.lage = q[0]
			_block(Vector3(-l, oben - 0.02, -0.4), Vector3(l, b.y - 0.18, -0.03), STUCK, STUCK, 0.02)
			_gesims(f, -l, l, oben, oben + 0.22, -0.3, 0.05, 1.5, CREME)
			for k in 4:
				_girlande(Vector3(lerpf(-l, l, k / 4.0) + 0.1, b.y - 0.3, 0.0), Vector3(lerpf(-l, l, (k + 1) / 4.0) - 0.1, b.y - 0.3, 0.0), 0.4)
	f.lage = Transform3D.IDENTITY


## Großer Schrein in der Mitte: Podium, Halbsäulen, Nischen mit Schriftrollen, Bronzetüren, schweres Gebälk
func _schrein(a: Vector3, b: Vector3) -> void:
	var h := 3.0
	_glatt("matt", a + Vector3(0.35, 0, 0.35), Vector3(b.x - 0.35, h, b.z - 0.35), DUNKEL, DUNKEL)
	_massiv(Vector3(a.x - 0.05, -0.02, a.z - 0.05), Vector3(b.x + 0.05, 0.26, b.z + 0.05), TAUBE, CREME, 2)
	_massiv(Vector3(a.x + 0.03, 0.25, a.z + 0.03), Vector3(b.x - 0.03, 0.44, b.z - 0.03), CREME, HELL[2], 3)
	for x: float in [a.x + 0.06, b.x - 0.48]:  # an jeder Ecke ein einziger Pfeiler statt zweier Säulen ineinander
		for z: float in [a.z + 0.06, b.z - 0.48]:
			_monolith(Vector3(x, 0.42, z), Vector3(x + 0.42, h, z + 0.42), false)
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		var hin: Transform3D = q[0]
		f.lage = hin
		var n := 3 if l > 2.0 else 2
		_ton = [ROSE.lerp(EINBAU[0], 0.4), ROSE.lerp(CREME, 0.45), EINBAU[2]]
		for k in range(1, n):
			var x := lerpf(-l + 0.24, l - 0.24, float(k) / n)
			_massiv(Vector3(x - 0.24, 0.43, -0.45), Vector3(x + 0.24, h - 0.01, -0.25), CREME.darkened(0.12), CREME, 1)
			_rundsaeule(Vector3(x, 0.43, -0.235), 0.16, 2.575, MOOSGRUEN.lerp(CREME, 0.15))
		for k in n:
			var x0 := lerpf(-l + 0.24, l - 0.24, float(k) / n) + 0.22
			var x1 := lerpf(-l + 0.24, l - 0.24, float(k + 1) / n) - 0.22
			var m := (x0 + x1) * 0.5
			var mitte := n == 3 and k == 1
			_massiv(Vector3(x0 - 0.02, 2.5, -0.5), Vector3(x1 + 0.02, h - 0.02, -0.2), CREME.darkened(0.1), CREME, 1)
			if mitte:  # Bronzetür
				for e: float in [-1.0, 1.0]:
					_block(Vector3(minf(m, m + e * (x1 - m)) + 0.01, 0.44, -0.45), Vector3(maxf(m, m + e * (x1 - m)) - 0.01, 2.5, -0.24), PATINA.darkened(0.25), PATINA, 0.03)
					for y: float in [0.62, 1.55]:
						var u0 := minf(m + e * 0.1, x1 * 1.0 if e > 0 else x0) + 0.02
						var u1 := maxf(m + e * 0.1, x1 if e > 0 else x0) - 0.06
						f.lage = hin * _ort(Vector3(0, 0, -0.24))
						_rahmen(u0 + 0.03, u1 - 0.02, y, y + 0.8, PATINA.darkened(0.1), 0.07, 0.03)
						f.lage = hin
			else:  # Fächer mit Rollen
				for r in 5:
					var y := 0.44 + r * 0.41
					_holz(Vector3(x0 - 0.02, y, -0.5), Vector3(x1 + 0.02, y + 0.06, -0.17), NUSS, NUSS.lightened(0.15), 0.015)
					if _andere_ware(x0 + 0.07, x1 - 0.07, y + 0.06, 0.34, -0.345, -0.18):
						continue
					var je := floori((x1 - x0 - 0.06) / 0.125)
					for z in 2:
						for e in je - z:
							if z == 1 and wuerfel(4) == 0:
								continue
							var o := Vector3((x0 + x1) * 0.5 + (e - (je - z - 1) * 0.5) * 0.125, y + 0.12 + z * 0.106, -0.2 - f.z(0, 0.06))
							var c := [Color("ecdcb8"), Color("d9c096"), Color("e6cfa8"), Color("c9a27c")][wuerfel(4)] as Color
							f.rohr("relief", [o - Vector3(0, 0, 0.13), o, o + Vector3(0, 0, 0.004)], [0.06, 0.06, 0.0], 7, c.darkened(0.2), c.lightened(0.08))
	f.lage = Transform3D.IDENTITY
	for q: Array in [[h - 0.02, h + 0.24, 0.0, CREME, 3], [h + 0.23, h + 0.56, -0.12, ROSE.lerp(CREME, 0.3), 1], [h + 0.55, h + 0.72, 0.03, CREME, 2], [h + 0.7, b.y - 0.18, -0.16, EINBAU[1], 1], [b.y - 0.2, b.y, 0.0, CREME, 2]]:
		_massiv(Vector3(a.x - q[2], q[0], a.z - q[2]), Vector3(b.x + q[2], q[1], b.z + q[2]), (q[3] as Color).darkened(0.05), HELL[2], q[4])
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = (q[0] as Transform3D) * _ort(Vector3(0, 0, -0.1))
		var n := roundi(l * 2.0 / 1.1)
		for k in n:
			_girlande(Vector3(lerpf(-l, l, float(k) / n) + 0.12, h + 0.5, 0.0), Vector3(lerpf(-l, l, (k + 1.0) / n) - 0.12, h + 0.5, 0.0), 0.2)
	f.lage = Transform3D.IDENTITY
	for x: float in [a.x + 0.2, b.x - 0.2]:
		for z: float in [a.z + 0.2, b.z - 0.2]:
			f.krone("blatt", Vector3(x, b.y + 0.02, z), Vector3(0.34, 0.2, 0.34), 26, 0.24, EFEU[0], EFEU[1], 0.9, true)
	f.lage = _seite(a, b, 3)[0]
	_ranke([Vector3(2.8, 4.2, 0.05), Vector3(2.92, 3.4, 0.08), Vector3(2.88, 2.4, 0.02), Vector3(2.93, 1.2, 0.02)], 0.08, EFEU, 8.0, false)
	f.lage = _seite(a, b, 1)[0]
	_ranke([Vector3(2.8, 4.2, 0.05), Vector3(2.92, 3.2, 0.08), Vector3(2.88, 2.2, 0.02)], 0.08, EFEU, 8.0, false)
	f.lage = Transform3D.IDENTITY


func _theke(a: Vector3, b: Vector3) -> void:
	_block(a, Vector3(b.x, 0.16, b.z), TAUBE.darkened(0.1), CREME, 0.03)
	_block(a + Vector3(0.05, 0.14, 0.05), b - Vector3(0.05, 0.14, 0.05), MOERTEL, MOERTEL, 0.03)
	var hin := f.lage
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * q[0]
		var n := maxi(1, roundi(l * 2.0 / 0.55))
		for k in n + 1:
			var x := clampf(lerpf(-l, l, float(k) / n), -l + 0.07, l - 0.07)
			if s % 2 == 0 or (k > 0 and k < n):  # die Eckpfosten gehören zu den langen Seiten
				f.stein("matt", Vector3(x - f.z(0.055, 0.08), 0.15, -0.12), Vector3(x + f.z(0.055, 0.08), b.y - 0.14, f.z(-0.02, 0.012)), HELL[1].lerp(CREME, f.z(0.0, 1.0)), HELL[2], 0.06, 3, 0.025)
			if k < n and l > 0.3:
				var x1 := clampf(lerpf(-l, l, (k + 1.0) / n), -l + 0.07, l - 0.07)
				f.lage = hin * q[0] * _ort(Vector3(0, 0, -0.03))
				_tafel(x + 0.09, x1 - 0.09, 0.2, b.y - 0.19, ROSE, 1 + wuerfel(2))
				f.lage = hin * q[0]
	f.lage = hin


## Die grünen Platten der geschwungenen Tresen: Jede ist auf die nächste zugeschnitten, keine liegt auf der anderen
func _thekenplatten() -> void:
	var platten := []
	for i in karte.fest:
		if karte.arten[i] == "theke":
			platten.append(i)
	platten.sort_custom(func(x: int, y: int) -> bool: return absf(karte.winkel[x]) < absf(karte.winkel[y]))  # die schrägen zuletzt
	var liegt: Array[PackedVector2Array] = []
	for i: int in platten:
		var a: Vector3 = karte.kern_von[i]
		var b: Vector3 = karte.kern_bis[i]
		var m := Vector2(a.x + b.x, a.z + b.z) * 0.5
		var q := PackedVector2Array()
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var v := Basis(Vector3.UP, karte.winkel[i]) * Vector3(e.x * ((b.x - a.x) * 0.5 + 0.045), 0, e.y * ((b.z - a.z) * 0.5 + 0.045))
			q.append(m + Vector2(v.x, v.z))
		var teile := [q]
		for z in liegt:
			var neu := []
			for t: PackedVector2Array in teile:
				neu.append_array(Geometry2D.clip_polygons(t, z))
			teile = neu
		liegt.append(q)
		for t: PackedVector2Array in teile:
			if _flaeche(t) > 0.02:
				_plattenstein(t, b.y - 0.16, b.y - 0.004, MOOSGRUEN.darkened(f.z(0.0, 0.05)), MOOSGRUEN.lerp(CREME, 0.25))


## Massive Platte mit beliebigem Umriss und gebrochener Kante
func _plattenstein(q: PackedVector2Array, y0: float, y1: float, c: Color, kante: Color) -> void:
	if Geometry2D.is_polygon_clockwise(q):
		q.reverse()
	var rand := PackedVector2Array()
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var n := maxi(1, roundi(a.distance_to(b) / 0.5))
		for k in n:
			rand.append(a.lerp(b, float(k) / n))
	var innen := PackedVector2Array()
	for i in rand.size():
		var d0 := (rand[i] - rand[i - 1]).normalized()
		var d1 := (rand[(i + 1) % rand.size()] - rand[i]).normalized()
		var n0 := Vector2(-d0.y, d0.x)
		var n1 := Vector2(-d1.y, d1.x)
		var geh := (n0 + n1) / maxf(0.4, 1.0 + n0.dot(n1))
		innen.append(rand[i] + geh * f.z(0.022, 0.038))
		rand[i] += geh * f.z(0.002, 0.009)
	var hoch := []
	for i in rand.size():
		hoch.append(y1 - f.z(0.0, 0.008))
	for i in rand.size():
		var j := (i + 1) % rand.size()
		var d := (rand[j] - rand[i]).normalized()
		var aus := Vector3(d.y, 0, -d.x)
		f.platt("matt", PackedVector3Array([Vector3(rand[i].x, y0, rand[i].y), Vector3(rand[j].x, y0, rand[j].y), Vector3(rand[j].x, y1 - 0.036, rand[j].y), Vector3(rand[i].x, y1 - 0.036, rand[i].y)]), aus, c.darkened(f.z(0.0, 0.07)))
		f.platt("matt", PackedVector3Array([Vector3(rand[i].x, y1 - 0.036, rand[i].y), Vector3(rand[j].x, y1 - 0.036, rand[j].y), Vector3(innen[j].x, hoch[j], innen[j].y), Vector3(innen[i].x, hoch[i], innen[i].y)]), (aus + Vector3.UP).normalized(), kante)
	var dreiecke := Geometry2D.triangulate_polygon(innen)
	for t in range(0, dreiecke.size(), 3):
		var e := []
		for k in 3:
			var i := dreiecke[t + k]
			e.append(Vector3(innen[i].x, hoch[i], innen[i].y))
		var n: Vector3 = (e[1] - e[0]).cross(e[2] - e[0]).normalized()
		n = n if n.y > 0.0 else -n
		var ton := c.lerp(kante, 0.2).darkened(f.z(0.0, 0.05))
		f.tri("matt", e[0], e[1], e[2], n, n, n, ton, ton, ton)
		f.platt("matt", PackedVector3Array([Vector3(e[0].x, y0, e[0].z), Vector3(e[1].x, y0, e[1].z), Vector3(e[2].x, y0, e[2].z)]), Vector3.DOWN, c.darkened(0.2))


func _steintisch(a: Vector3, b: Vector3) -> void:
	var lang := 0 if b.x - a.x > b.z - a.z else 2
	var e := f.z(0.0, 0.015)
	_behauen(Vector3(a.x, b.y - 0.17, a.z), b - Vector3(0, e, 0), EINBAU[1], EINBAU[2], 0.03, 0.42)
	# ein ruhiger Korpus aus wenigen großen Platten statt vieler kleiner Steine
	var teile := maxi(1, roundi((b[lang] - a[lang]) / 0.75))
	for k in teile:
		var p0 := a + Vector3(0.09, 0, 0.09)
		var q0 := b - Vector3(0.09, 0.15, 0.09)
		p0[lang] = lerpf(a[lang] + 0.12, b[lang] - 0.12, float(k) / teile) + 0.006
		q0[lang] = lerpf(a[lang] + 0.12, b[lang] - 0.12, (k + 1.0) / teile) - 0.006
		p0[2 - lang] += 0.011 * (k % 3)
		q0[2 - lang] -= 0.013 * (k % 3)
		_block(p0, q0, EINBAU[0].lerp(EINBAU[1], f.z(0.1, 0.5)), EINBAU[2], 0.035)
	for t: float in [0.0, 1.0]:
		var p := a
		var q := b
		p[lang] = lerpf(a[lang], b[lang] - 0.26, t)
		q[lang] = p[lang] + 0.26
		p.y = 0.0
		q.y = b.y - 0.16
		p[2 - lang] += 0.02
		q[2 - lang] -= 0.02
		p[lang] += f.z(0.002, 0.02)
		q[lang] -= f.z(0.002, 0.02)
		p[2 - lang] += f.z(0.002, 0.02)
		q[2 - lang] -= f.z(0.002, 0.02)
		_block(p, q, EINBAU[1], EINBAU[2], 0.05)
	var m := (a + b) * 0.5
	if wuerfel(2):
		f.lage = f.lage * _ort(Vector3(m.x, b.y - e, m.z))
		_dreh("matt", [Vector2(0.08, 0), Vector2(0.05, 0.05), Vector2(0.17, 0.11), Vector2(0.18, 0.13), Vector2(0.0, 0.08)], 12, [PATINA, PATINA.lightened(0.1), PATINA.lightened(0.2), PATINA.darkened(0.2)])
		f.lage = Transform3D.IDENTITY


## Niedrige Marmorschranke mit Feldern, wie um einen heiligen Bezirk
func _schranke(a: Vector3, b: Vector3) -> void:
	var e := f.z(0.0, 0.02)
	_block(Vector3(a.x, 0, a.z), Vector3(b.x, 0.18, b.z), TAUBE, CREME, 0.03)
	_block(a + Vector3(0.05, 0.16, 0.05), b - Vector3(0.05, 0.14, 0.05), EINBAU[1], EINBAU[2], 0.03)
	_block(Vector3(a.x - 0.03, b.y - 0.16, a.z - 0.03), Vector3(b.x + 0.03, b.y - e, b.z + 0.03), EINBAU[1].lerp(CREME, 0.5), HELL[2], 0.035)
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		if l < 0.4:
			continue
		f.lage = (q[0] as Transform3D) * _ort(Vector3(0, 0, -0.045))
		var n := maxi(1, roundi(l * 2.0 / 1.0))
		for k in n:
			var x0 := lerpf(-l, l, float(k) / n) + 0.08
			var x1 := lerpf(-l, l, (k + 1.0) / n) - 0.08
			_rahmen(x0, x1, 0.22, b.y - 0.2, CREME, 0.1, 0.03)
			var art := wuerfel(4)
			if art == 0:  # gesprungene Steintafel statt Gitter
				_tafel(x0 + 0.14, x1 - 0.14, 0.36, b.y - 0.34, [ROSE, MOOSGRUEN][wuerfel(2)], 2)
				continue
			var m := Vector3((x0 + x1) * 0.5 + f.z(-0.04, 0.04), (b.y + 0.02) * 0.5 + f.z(-0.03, 0.03), 0.0)
			for t in 4:  # vier behauene Streben
				var ziel := Vector3(x0 + 0.1 if t % 3 == 0 else x1 - 0.1, 0.32 if t < 2 else b.y - 0.3, 0.0)
				var weit := 1.0
				var hin := f.lage
				var d := (ziel - m) * weit
				f.lage = hin * Transform3D(Basis(Vector3.BACK, atan2(d.y, d.x)), ziel)
				f.stein("matt", Vector3(-d.length() - 0.02, -0.045, -0.05), Vector3(0.0, 0.045, 0.012 + 0.006 * t), CREME.darkened(f.z(0.0, 0.14)), HELL[2], 0.06, 2, 0.015)
				f.lage = hin
	f.lage = Transform3D.IDENTITY


func _truhe(a: Vector3, b: Vector3) -> void:
	_glatt("matt", a + Vector3(0.04, 0, 0.04), b - Vector3(0.04, 0.1, 0.04), NUSS.darkened(0.5), NUSS.darkened(0.4), 0, 1)
	for s in 4:
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = q[0]
		_bohlen(Vector3(-l + 0.05, 0.05, -0.08), Vector3(l - 0.05, b.y - 0.16, -0.02), 0, 0.2, NUSS.lightened(0.08))
		for x: float in [-l, l - 0.11]:
			_holz(Vector3(x, 0, -0.1), Vector3(x + 0.11, b.y - 0.14, -0.002), NUSS.darkened(0.15), NUSS, 0.018)
	f.lage = Transform3D.IDENTITY
	_bohlen(Vector3(a.x - 0.02, b.y - 0.15, a.z - 0.02), Vector3(b.x + 0.02, b.y, b.z + 0.02), 0 if b.x - a.x > b.z - a.z else 2, 0.26, NUSS.lightened(0.16))


## Weihgaben: zwei Lagen Amphoren in einem Gestell
func _amphoren(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	_block(Vector3(a.x, 0, a.z), Vector3(b.x, 0.16, b.z), TAUBE, CREME, 0.03)
	_mauerwerk(Vector3(a.x + 0.1, 0.15, m.z - 0.16), Vector3(b.x - 0.1, b.y, m.z + 0.16), 0, 0.42, 0.14, 0.8, 0.03)
	for s: float in [-1.0, 1.0]:
		for i in 7:
			_krug(Vector3(lerpf(a.x + 0.34, b.x - 0.34, i / 6.0), 0.15, m.z + s * 0.5), f.z(0.98, 1.16), [Color("c07050"), Color("a85a42"), Color("cf9468"), TAUBE.lightened(0.15)][wuerfel(4)])
	for x: float in [a.x, b.x - 0.2]:
		_block(Vector3(x, 0.1, a.z), Vector3(x + 0.2, 0.95, b.z), EINBAU[1], EINBAU[2], 0.04)
	for z: float in [a.z, b.z - 0.12]:
		_holz(Vector3(a.x + 0.1, 0.62, z), Vector3(b.x - 0.1, 0.74, z + 0.12), NUSS, NUSS.lightened(0.15), 0.02)


func _weihaltar(a: Vector3, b: Vector3) -> void:
	var hoch := 1.35
	_altar(a, Vector3(b.x, hoch, b.z))
	f.lage = _ort(Vector3((a.x + b.x) * 0.5, hoch, (a.z + b.z) * 0.5))
	_dreh("matt", [Vector2(0.24, 0), Vector2(0.24, 0.06), Vector2(0.1, 0.12), Vector2(0.1, 0.24), Vector2(0.44, 0.42), Vector2(0.47, 0.5), Vector2(0.4, 0.5), Vector2(0.02, 0.42)], 16, [PATINA, PATINA.lightened(0.1), PATINA.darkened(0.1), PATINA, PATINA.lightened(0.2), PATINA.lightened(0.25), Color("6a2e1c")])
	_flamme(Vector3(0, 0.42, 0), 0.4)
	f.lage = Transform3D.IDENTITY
	_lampe_warm(Vector3((a.x + b.x) * 0.5, 2.6, (a.z + b.z) * 0.5), 6.5, 1.6)


func _bank(a: Vector3, b: Vector3) -> void:
	var lang := 0 if b.x - a.x > b.z - a.z else 2
	_behauen(Vector3(a.x, b.y - 0.15, a.z), b, EINBAU[1], EINBAU[2], 0.03, 0.45)
	var n := maxi(2, roundi((b[lang] - a[lang]) / 0.9))
	for k in n:
		var p := a
		var q := b
		var m := lerpf(a[lang] + 0.2, b[lang] - 0.2, k / (n - 1.0))
		p[lang] = m - 0.12
		q[lang] = m + 0.12
		p.y = 0.0
		q.y = b.y - 0.13
		_block(p, q, EINBAU[0], EINBAU[1], 0.03)


func _pflanztrog(a: Vector3, b: Vector3) -> void:
	_block(a, Vector3(b.x, 0.5, b.z), EINBAU[1], EINBAU[2], 0.04)
	_block(Vector3(a.x - 0.04, 0.4, a.z - 0.04), Vector3(b.x + 0.04, 0.54, b.z + 0.04), CREME, HELL[2], 0.03)
	for k in 2:
		_busch(Vector3(lerpf(a.x, b.x, 0.28 + k * 0.44), 0.42, (a.z + b.z) * 0.5), 0.42)


# --- Der Raum ---

func _umgebung() -> void:
	_boeden()
	f.lage = Transform3D.IDENTITY
	_halle()
	_nebenraeume()
	_tonnen()
	_kuppel()
	_schmuck()
	_strahl()
	_ecken()
	for q: Array in [[-23, 5.9, 23, 13.2, 7.0], [-19, 6.3, -12.9, 13.2, 3.0], [12.9, 6.3, 19, 13.2, 3.0], [-17, -13.3, -3.8, -8.1, 3.3], [3.8, -13.3, 16.6, -8.1, 3.3]]:
		_decke(Vector3(q[0], q[4], q[1]), Vector3(q[2], q[4] + 0.3, q[3]))


# --- Deko in den Ecken: niedrig oder dünn und dicht an der Wand, damit niemand hängen bleibt oder sich dahinter versteckt ---

func _krug(o: Vector3, g: float, c: Color) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, f.z(0, TAU)).scaled(Vector3.ONE * g), o)
	_dreh("matt", [Vector2(0.1, 0), Vector2(0.13, 0.03), Vector2(0.24, 0.25), Vector2(0.29, 0.45), Vector2(0.27, 0.6), Vector2(0.15, 0.74), Vector2(0.09, 0.82), Vector2(0.09, 0.95), Vector2(0.14, 0.99), Vector2(0.13, 1.02), Vector2(0.07, 1.0)], 10, [c, c, c, Color("f0d9a8"), c, c, c, c.lightened(0.1)])
	f.dreh("matt", [Vector2(0.09, 0.985), Vector2(0.0, 0.985)], 10, [c.darkened(0.6)])
	for s: float in [-1.0, 1.0]:
		f.rohr("matt", [Vector3(s * 0.09, 0.92, 0), Vector3(s * 0.24, 0.9, 0), Vector3(s * 0.26, 0.76, 0), Vector3(s * 0.21, 0.64, 0)], [0.025, 0.025, 0.025, 0.025], 5, c, c)
	f.lage = alt


func _tonfarbe() -> Color:
	return [Color("c07050"), Color("a85a42"), Color("cf9468"), TAUBE.lightened(0.12)][wuerfel(4)]


## Umgefallener Krug, davor ein paar Scherben
func _krug_liegt(o: Vector3, g: float, w: float) -> void:
	var hin := f.lage
	var c := _tonfarbe()
	f.lage = hin * Transform3D(Basis(Vector3.UP, w) * Basis(Vector3.BACK, -PI * 0.5 + 0.12), o + Vector3(0, 0.27 * g, 0))
	_krug(Vector3.ZERO, g, c)
	f.lage = hin
	for k in 5:
		var m := o + Vector3(cos(w), 0, -sin(w)) * g * f.z(1.05, 1.3) + Vector3(f.z(-0.2, 0.2), 0.012, f.z(-0.2, 0.2))
		var d := f.z(0, TAU)
		var p := PackedVector3Array()
		for e in 3:
			p.append(m + Vector3(cos(d + e * 2.1), 0, sin(d + e * 2.1)) * f.z(0.04, 0.1) + Vector3(0, f.z(0.0, 0.03), 0))
		f.platt("relief", p, Vector3.UP, c.darkened(f.z(0.0, 0.2)))


## Weidenkorb voller Schriftrollen
func _rollenkorb(o: Vector3, g: float) -> void:
	var hin := f.lage
	f.lage = hin * Transform3D(Basis(Vector3.UP, f.z(0, TAU)).scaled(Vector3.ONE * g), o)
	var c := Color("a87a4c")
	var profil := []
	var farben := []
	for k in 8:  # geflochtene Ringe
		profil.append(Vector2(0.2 + 0.013 * k + (0.022 if k % 2 else 0.0), 0.065 * k))
		farben.append(c.darkened(0.22 if k % 2 else 0.0))
	profil.append(Vector2(0.24, 0.47))
	profil.append(Vector2(0.0, 0.4))
	farben.append(c.lightened(0.15))
	farben.append(c.darkened(0.6))
	_dreh("matt", profil, 10, farben)
	for k in 7:
		var w := TAU * k / 6.0 + f.z(-0.2, 0.2)
		var r := 0.14 if k < 6 else 0.0
		var fuss := Vector3(cos(w) * r * 0.7, 0.2, sin(w) * r * 0.7)
		var kopf := Vector3(cos(w) * (r + f.z(0.02, 0.12)), f.z(0.62, 0.86), sin(w) * (r + f.z(0.02, 0.12)))
		var t := [Color("ecdcb8"), Color("d9c096"), Color("e6cfa8"), Color("c9a27c")][wuerfel(4)] as Color
		f.rohr("matt", [fuss, kopf, kopf + (kopf - fuss).normalized() * 0.004], [0.05, 0.05, 0.0], 7, t.darkened(0.2), t)
	f.lage = hin


## Schlanker Standleuchter aus Bronze
func _leuchter(o: Vector3, h: float) -> void:
	var hin := f.lage
	f.lage = hin * _ort(o)
	for k in 3:
		var w := TAU * k / 3.0 + 0.4
		f.rohr("matt", [Vector3(0, 0.24, 0), Vector3(cos(w) * 0.12, 0.2, sin(w) * 0.12), Vector3(cos(w) * 0.2, 0.015, sin(w) * 0.2)], [0.03, 0.028, 0.035], 5, PATINA.darkened(0.3), PATINA)
	_dreh("matt", [Vector2(0.03, 0.2), Vector2(0.05, 0.28), Vector2(0.026, 0.34), Vector2(0.024, h * 0.55), Vector2(0.048, h * 0.58), Vector2(0.022, h * 0.61), Vector2(0.026, h - 0.1), Vector2(0.15, h - 0.03), Vector2(0.17, h + 0.02), Vector2(0.02, h - 0.01)], 8, [PATINA.darkened(0.2), PATINA, PATINA.darkened(0.15), PATINA.lightened(0.1), PATINA.lightened(0.1), PATINA.darkened(0.1), PATINA, PATINA.lightened(0.2), Color("6a2e1c")])
	_flamme(Vector3(0, h - 0.01, 0), 0.14, 3)
	f.lage = hin


## Heruntergefallene Steine mit etwas Gras
func _schutt(o: Vector3, zahl: int, weit: float) -> void:
	var hin := f.lage
	for k in zahl:
		var g := f.z(0.09, 0.26) * (1.0 if k > 1 else 1.25)
		var p := o + Vector3(f.z(0.0, weit), 0, f.z(0.0, weit)) * (0.4 if k < 2 else 1.0)
		f.lage = hin * Transform3D(Basis.from_euler(Vector3(f.z(-0.25, 0.25), f.z(0, TAU), f.z(-0.25, 0.25))), p)
		_behauen(Vector3(-g, -0.05, -g * f.z(0.6, 0.9)), Vector3(g, g * f.z(0.7, 1.1), g * f.z(0.6, 0.9)), _steinfarbe(), HELL[2], 0.05, 0.4)
	f.lage = hin
	for k in 4:
		f.grasbueschel("blatt", o + Vector3(f.z(0.05, weit), 0, f.z(0.05, weit)), 7, f.z(0.16, 0.3), 0.07, EFEU[0], EFEU[1])


## Säulenstumpf, daneben eine umgestürzte Trommel
func _stumpf(o: Vector3, r: float, h: float, trommel := true) -> void:
	var hin := f.lage
	var c := [ROSE.lerp(CREME, 0.4), MOOSGRUEN.lerp(CREME, 0.35), CREME][wuerfel(3)] as Color
	_block(o + Vector3(-r * 1.3, 0, -r * 1.3), o + Vector3(r * 1.3, 0.14, r * 1.3), HELL[1], HELL[2], 0.03)
	_trommelsaeule(o + Vector3(0, 0.13, 0), r, h - 0.13, c, 11)
	if trommel:
		f.lage = hin * Transform3D(Basis(Vector3.UP, f.z(-0.5, 0.1)) * Basis(Vector3.BACK, PI * 0.5), o + Vector3(r * 4.4, r * 0.9, -r * 0.1))
		_dreh("matt", [Vector2(0, 0), Vector2(r * 0.85, 0.0), Vector2(r * 0.94, 0.04), Vector2(r * 0.92, 0.42), Vector2(r * 0.8, 0.46), Vector2(0, 0.45)], 11, [CREME, HELL[2], c, HELL[2], CREME])
	f.lage = hin
	f.krone("blatt", o + Vector3(0, h + 0.02, 0), Vector3(r * 1.1, 0.12, r * 1.1), 22, 0.2, EFEU[0], EFEU[1], 0.9, true)


## Eine Ecke: o ist der Winkel der Wände, sx und sz zeigen in den Raum. Lokal liegt der Raum bei +x und +z
func _ecke(o: Vector3, sx: float, sz: float, art: String, efeu := 0.0) -> void:
	var w: float = {Vector2(1, 1): 0.0, Vector2(1, -1): PI * 0.5, Vector2(-1, -1): PI, Vector2(-1, 1): -PI * 0.5}[Vector2(sx, sz)]
	f.lage = Transform3D(Basis(Vector3.UP, w), o)
	match art:
		"kruege":
			_krug(Vector3(0.36, 0, 0.36), f.z(0.92, 1.05), _tonfarbe())
			_krug(Vector3(0.92, 0, 0.3), f.z(0.6, 0.72), _tonfarbe())
			_krug(Vector3(0.3, 0, 0.88), f.z(0.48, 0.6), _tonfarbe())
		"scherben":
			_krug(Vector3(0.36, 0, 0.36), f.z(0.85, 1.0), _tonfarbe())
			_krug_liegt(Vector3(0.75, 0, 0.32), 0.7, -0.25)
		"rollen":
			_rollenkorb(Vector3(0.36, 0, 0.36), 1.0)
			_rollenkorb(Vector3(0.9, 0, 0.3), 0.78)
			_krug(Vector3(0.28, 0, 0.88), 0.55, _tonfarbe())
		"leuchter":
			_leuchter(Vector3(0.32, 0, 0.32), 1.45)
			_krug(Vector3(0.82, 0, 0.28), 0.6, _tonfarbe())
		"stumpf":
			_stumpf(Vector3(0.42, 0, 0.42), 0.24, 0.72)
			_schutt(Vector3(0.1, 0, 0.75), 3, 0.35)
		"schutt":
			_schutt(Vector3(0.12, 0, 0.12), 8, 0.85)
	if efeu > 0.0:
		_ranke([Vector3(0.12, 0.0, 0.07), Vector3(0.2, efeu * 0.35, 0.07), Vector3(0.1, efeu * 0.7, 0.08), Vector3(0.45, efeu, 0.06)], 0.2, EFEU, 7.0)
	f.lage = Transform3D.IDENTITY


func _topfpflanze(o: Vector3, g: float) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, f.z(0, TAU)).scaled(Vector3.ONE * g), o)
	_dreh("matt", [Vector2(0.18, 0), Vector2(0.27, 0.32), Vector2(0.32, 0.34), Vector2(0.31, 0.42), Vector2(0.0, 0.38)], 10, [ROSE, ROSE.lightened(0.12), ROSE.lightened(0.2), Color("4a3830")])
	f.krone("blatt", Vector3(0, 0.66, 0), Vector3(0.4, 0.34, 0.4), 60, 0.28, EFEU[0], EFEU[1], 0.6, true)
	f.lage = Transform3D.IDENTITY


func _wandlampe() -> void:
	f.rohr("matt", [Vector3(0, 2.0, -0.02), Vector3(0, 1.92, 0.2), Vector3(0, 2.05, 0.3)], [0.04, 0.035, 0.05], 6, PATINA.darkened(0.3), PATINA)
	f.lage = f.lage * _ort(Vector3(0, 2.05, 0.3))
	_dreh("matt", [Vector2(0.03, 0), Vector2(0.16, 0.08), Vector2(0.17, 0.12), Vector2(0.02, 0.1)], 10, [PATINA, PATINA.lightened(0.2), Color("6a2e1c")])
	_flamme(Vector3(0, 0.09, 0), 0.13, 3)


func _ecken() -> void:
	for q: Array in [
			# niedrige Seitenhallen und die Nischen unter den Treppen
			[Vector3(-19.0, 0, 13.2), 1, -1, "stumpf", 2.6], [Vector3(-19.0, 0, 6.9), 1, 1, "kruege", 0.0],
			[Vector3(19.0, 0, 13.2), -1, -1, "schutt", 2.7], [Vector3(19.0, 0, 6.9), -1, 1, "rollen", 0.0],
			[Vector3(-4.1, 0, 13.2), -1, -1, "kruege", 2.6], [Vector3(-7.75, 0, 13.2), 1, -1, "schutt", 0.0],
			[Vector3(4.1, 0, 13.2), 1, -1, "stumpf", 0.0], [Vector3(7.75, 0, 13.2), -1, -1, "scherben", 2.5],
			# oben auf den Galerien
			[Vector3(-4.1, G, 13.2), -1, -1, "rollen", 3.0], [Vector3(4.1, G, 13.2), 1, -1, "leuchter", 0.0],
			[Vector3(-12.5, G, 9.4), 1, -1, "scherben", 0.0], [Vector3(12.5, G, 9.38), -1, -1, "kruege", 0.0],
			# Räume im Norden
			[Vector3(-16.95, 0, -12.65), 1, 1, "kruege", 2.8], [Vector3(-4.15, 0, -12.65), -1, 1, "leuchter", 0.0], [Vector3(-16.95, 0, -8.65), 1, -1, "rollen", 0.0],
			[Vector3(12.8, 0, -13.2), -1, 1, "stumpf", 2.8], [Vector3(4.5, 0, -13.2), 1, 1, "rollen", 0.0],
			[Vector3(16.5, 0, -12.7), -1, 1, "kruege", 2.6], [Vector3(13.32, 0, -12.7), 1, 1, "leuchter", 0.0],
			# Götternische
			[Vector3(-3.6, 0, -12.5), 1, 1, "leuchter", 0.0], [Vector3(3.6, 0, -12.5), -1, 1, "leuchter", 0.0],
			# Hallenecken zwischen den Pfeilern
			[Vector3(-22.35, 0, -7.87), 1, 1, "scherben", 0.0], [Vector3(-23.2, 0, 5.25), 1, -1, "kruege", 0.0], [Vector3(-20.35, 0, 6.2), -1, -1, "schutt", 2.4],
			[Vector3(22.35, 0, -7.87), -1, 1, "rollen", 0.0], [Vector3(23.2, 0, 5.25), -1, -1, "stumpf", 0.0], [Vector3(20.4, 0, 6.2), 1, -1, "kruege", 2.4]]:
		_ecke(q[0], q[1], q[2], q[3], q[4])
	for q: Array in [[Vector3(-22.85, 0, -6.2), 1.0], [Vector3(22.85, 0, -6.2), 1.05], [Vector3(-3.55, 0, 9.2), 0.85], [Vector3(3.55, 0, 9.2), 0.95], [Vector3(0, G, 9.2), 1.0], [Vector3(-18.6, 0, 10.0), 1.0], [Vector3(18.6, 0, 10.0), 0.95], [Vector3(-5.3, 0, -9.0), 0.8], [Vector3(5.3, 0, -9.0), 0.85], [Vector3(16.15, 0, -9.0), 0.8]]:
		_topfpflanze(q[0], q[1])
	for s: float in [-1.0, 1.0]:  # etwas Licht in die dunklen Seitenhallen
		f.lage = Transform3D(Basis(Vector3.UP, s * -PI * 0.5), Vector3(s * 19.03, 0, 8.4))
		_wandlampe()
		_lampe_warm(Vector3(s * 18.3, 2.4, 8.4), 5.5, 1.1)
	f.lage = Transform3D.IDENTITY


func _x(p: float) -> float:
	return (p - 650.75) * 0.05


func _halle() -> void:
	for i in 2:  # andere Würfelfolge
		f.z(0.0, 1.0)
	var nord := -7.925
	for q: Array in [  # Nordwand: [von, bis, Türen, Nischen]
			[185.5, 556, [[338, 359]], 7], [746, 1116, [[937, 960]], 7]]:
		var w := _wandlage(Vector2(_x(q[0]), nord), Vector2(_x(q[1]), nord), Vector3.BACK)
		var m := (_x(q[0]) + _x(q[1])) * 0.5
		f.lage = w[0]
		var tueren := []
		for t: Array in q[2]:
			tueren.append([_x(t[0]) - m, _x(t[1]) - m])
		_steinzone(w[1], tueren)
		for t: Array in tueren:
			_tuerrahmen(t[0], t[1], 0.33)
		_oberwand(w[1], q[3], 1 if m > 0.0 else 0)
	f.lage = _wandlage(Vector2(-23.27, nord), Vector2(23.27, nord), Vector3.BACK)[0]
	_gebaelk(23.27)
	f.lage = _wandlage(Vector2(-23.27, MZ + R), Vector2(23.27, MZ + R), Vector3.FORWARD)[0]
	_gebaelk(23.27)
	for s: float in [-1.0, 1.0]:  # kurze Wandstücke in den südlichen Hallenecken
		f.lage = _wandlage(Vector2(s * 20.2, 6.25), Vector2(s * 22.5, 6.25), Vector3.FORWARD)[0]
		_steinzone(1.15, [])
		_oberwand(1.15, 1, 1 if s > 0.0 else 0)
	# Stirnwände: Ost mit Tor, West mit Blendnische
	for s: float in [-1.0, 1.0]:
		f.lage = _wandlage(Vector2(s * 23.27, MZ - R), Vector2(s * 23.27, MZ + R), Vector3(-s, 0, 0))[0]
		var alt := f.lage
		_steinzone(R, [], false)
		_oberwand(R, 5)
		_gebaelk(R)
		_ton = HELL
		_steinbogen([0.0, 2.5, 0.0, 3.05, 1.25, "tor"], 0.0, 0.2, 0.42)
		var p := PackedVector3Array([Vector3(-1.25, 0, 0.05), Vector3(1.25, 0, 0.05)])
		for k in 13:
			p.append(Vector3(cos(PI * k / 12.0) * 1.25, 1.8 + sin(PI * k / 12.0) * 1.25, 0.05))
		f.platt("matt", p, Vector3.BACK, DUNKEL)
		_bogentuer([0.0, 2.4, 0.0, 3.0, 1.2, "tor"], 0.0, 0.08, 8, PATINA.darkened(0.15) if s > 0.0 else NUSS)
		for y: float in [0.5, 1.15, 1.8]:
			_block(Vector3(-1.2, y, 0.02), Vector3(1.2, y + 0.12, 0.12), PATINA.darkened(0.35) if s > 0.0 else EISEN, PATINA if s > 0.0 else EISEN.lightened(0.2), 0.02)
		f.lage = alt * _ort(Vector3(0, 0, -0.02))
		_schildwand([[0.0, 3.6, 8.1, 12.6, 1.8], [-3.75, 1.7, 8.1, 11.1, 0.85], [3.75, 1.7, 8.1, 11.1, 0.85]], s)
	for s: float in [-1.0, 1.0]:  # Schildwände unter der Kuppel
		f.lage = Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(0, 0, MZ + s * (R + 0.02)))
		_schildwand([[0.0, 3.2, 8.2, 12.9, 1.6], [-3.5, 2.0, 8.2, 11.4, 1.0], [3.5, 2.0, 8.2, 11.4, 1.0]], s)
	# Bogenöffnungen zur Götternische und zu den Galerien
	for q: Array in [[0.0, -8.05, 3.05, 0.0, 6.55, 3.05, 0.0], [0.0, 5.75, 3.05, G + 1.0, 6.55, 2.0, PI], [-8.41, 5.75, 3.62, G, 6.5, 1.9, PI], [8.41, 5.75, 3.62, G, 6.5, 1.9, PI], [-16.2, 5.42, 2.3, 3.4, 6.4, 1.6, PI], [16.2, 5.42, 2.3, 3.4, 6.4, 1.6, PI]]:
		f.lage = Transform3D(Basis(Vector3.UP, q[6]), Vector3(q[0], 0, q[1]))
		var l := [0.0, q[2] * 2.0, 0.0, q[4], q[5], "tor"]
		if absf(q[0]) > 10.0:  # über den niedrigen Seitenhallen: geschlossene Wand mit Nischen
			var breite := 2.35
			_steinzone_oben(breite)
			_oberwand(breite, 3)
			_gesims(f, -breite, breite, 6.56, 6.78, -0.95, 0.06, 1.3, CREME)
			continue
		var n := 24
		for i in n:
			var x0: float = -q[2] * cos(PI * i / n)
			var x1: float = -q[2] * cos(PI * (i + 1) / n)
			for z: float in [0.345, -0.345]:
				f.platt("putz", PackedVector3Array([Vector3(x0, _bogen(l, x0), z), Vector3(x1, _bogen(l, x1), z), Vector3(x1, 6.7, z), Vector3(x0, 6.7, z)]), Vector3(0, 0, signf(z)), MOERTEL)
				if i % 2 == 0:
					var x2: float = -q[2] * cos(PI * (i + 2) / n)
					var tief := minf(_bogen(l, x0), _bogen(l, x2))
					var lagen := maxi(1, roundi((6.6 - tief) / 0.5))
					for e in lagen:
						_quadstein([Vector3(x0, lerpf(_bogen(l, x0), 6.66, float(e) / lagen), z), Vector3(x2, lerpf(_bogen(l, x2), 6.66, float(e) / lagen), z), Vector3(x2, lerpf(_bogen(l, x2), 6.66, (e + 1.0) / lagen), z), Vector3(x0, lerpf(_bogen(l, x0), 6.66, (e + 1.0) / lagen), z)], Vector3(0, 0, signf(z)), f.z(0.02, 0.05), _steinfarbe())
		_ton = HELL
		_steinbogen(l, q[4] - q[5] - 0.05, 0.72, 0.36)
		var fuss: float = q[4] - q[5]
		for s: float in [-1.0, 1.0]:  # Kämpfersteine: Der Bogen liegt auf dem Pfeiler auf
			var innen: float = s * (q[2] - 0.11)
			var aussen: float = s * (q[2] + 0.3)
			_massiv(Vector3(minf(innen, aussen), fuss - 0.13, -0.48), Vector3(maxf(innen, aussen), fuss + 0.03, 0.5), CREME, HELL[2], 1)
		if q[6] > 0.0:  # schließt den Spalt zwischen Bogen und Gebälk
			_glatt("matt", Vector3(-q[2] - 0.2, 6.6, -0.59), Vector3(q[2] + 0.2, 6.93, -0.335), MOERTEL, MOERTEL)


func _steinzone_oben(l: float) -> void:
	_glatt("matt", Vector3(-l, 3.04, -0.9), Vector3(l, 3.2, -0.03), STUCK, STUCK)
	_gesims(f, -l, l, 3.0, 3.12, -0.95, 0.04, 1.3, CREME)
	for k in 3:
		_girlande(Vector3(lerpf(-l, l, k / 3.0) + 0.06, 3.06, 0.0), Vector3(lerpf(-l, l, (k + 1) / 3.0) - 0.06, 3.06, 0.0), 0.22)
	_gesims(f, -l, l, 3.1, 3.4, -0.25, 0.09, 1.5, CREME)


## Seitenwand der Treppen: durchgehende Lagen, die Stufen sitzen auf Füllsteinen
func _treppenwangen() -> void:
	f.lage = Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:
		var stufen := []
		for i in karte.arten.size():
			if karte.arten[i] == "tritt" and signf(karte.kern_von[i].x + karte.kern_bis[i].x) == s:
				stufen.append([karte.kern_von[i], karte.kern_bis[i]])
		if stufen.is_empty():
			continue
		stufen.sort_custom(func(p: Array, q: Array) -> bool: return p[0].x < q[0].x)
		var z: float = stufen[0][0].z + 0.06
		for t: Array in stufen:
			z = minf(z, t[0].z + 0.06)
		var y0 := 0.0
		while y0 < G:
			var y1 := y0 + f.z(0.36, 0.48)
			var x := INF
			var ende := -INF
			for t: Array in stufen:
				var oben: float = t[1].y - 0.27
				if oben >= y1:
					x = minf(x, t[0].x)
					ende = maxf(ende, t[1].x)
				elif oben > y0 + 0.012:
					_quadstein([Vector3(t[0].x, y0, z), Vector3(t[1].x, y0, z), Vector3(t[1].x, oben, z), Vector3(t[0].x, oben, z)], Vector3.FORWARD, f.z(0.03, 0.06), _steinfarbe().lerp(TIEFER[1], 0.4))
			while x < ende - 0.02:
				var e := x + f.z(0.45, 1.05)
				if ende - e < 0.4:
					e = ende
				_quadstein([Vector3(x, y0, z), Vector3(e, y0, z), Vector3(e, y1, z), Vector3(x, y1, z)], Vector3.FORWARD, f.z(0.03, 0.08), _steinfarbe().lerp(TIEFER[1], 0.4))
				x = e
			y0 = y1


## Mauerecke aus einem hohen, massiven Stein, wo zwei Wände nach außen zusammenstoßen
func _mauerecke(a: Vector3, b: Vector3) -> void:
	_monolith(a, b, false)


func _nebenraeume() -> void:
	for i in 6:  # andere Würfelfolge: So liegt keine Steinfläche genau auf einer anderen
		f.z(0.0, 1.0)
	_treppenwangen()
	# Dächer über den Nebenräumen, von innen nicht zu sehen: halten die Sonne aus den Fugen
	for q: Array in [[-23.9, 7.3, 6.75, 23.9, 14.1], [-24.0, 4.0, -14.1, -4.2, -8.3], [4.2, 4.0, -14.1, 24.0, -8.3], [-4.3, 7.12, -13.4, 4.3, -8.3]]:
		_glatt("matt", Vector3(q[0], q[1], q[2]), Vector3(q[3], q[1] + 0.25, q[4]), MOERTEL, MOERTEL)
	_glatt("matt", Vector3(-4.06, 2.4, -13.1), Vector3(-3.7, 7.1, -12.57), MOERTEL, MOERTEL)  # Spalt in der Ecke neben der Nische
	_mauerecke(Vector3(4.0, 0, -13.3), Vector3(4.49, 3.4, -12.53))
	for s: float in [-1.0, 1.0]:  # Kante der Treppenwand
		_mauerecke(Vector3(s * 7.79 - 0.16, 0, 9.75), Vector3(s * 7.79 + 0.16, 3.1, 10.06))
	for s: float in [-1.0, 1.0]:
		for y: Array in [[0.0, 3.1], [G, 7.0]]:
			_mauerecke(Vector3(s * 3.93 - 0.18, y[0], 9.55), Vector3(s * 3.93 + 0.18, y[1], 9.95))
	var z := func(p: float) -> float: return (p - 377.0) * 0.05
	for s: float in [1.0, -1.0]:  # Seitenhallen im Süden, spiegelgleich
		var x := func(p: float) -> float: return s * (650.75 - p) * -1.0 * 0.05
		for q: Array in [[269.5, 502, 269.5, 642, Vector3(s, 0, 0), 0.0, 3.1], [269.5, 642, 570, 642, Vector3.FORWARD, 0.0, 7.1], [570, 570, 570, 642, Vector3(-s, 0, 0), 0.0, 7.1], [397, 500, 397, 642, Vector3(s, 0, 0), 3.0, 7.1]]:
			var w := _wandlage(Vector2(x.call(q[0]), z.call(q[1])), Vector2(x.call(q[2]), z.call(q[3])), q[4])
			f.lage = w[0]
			var regale := []
			if q[4] == Vector3.FORWARD:  # Rückwand der Seitenhalle, links und rechts der Treppe
				var o: float = (w[0] as Transform3D).affine_inverse().basis.x.x * (-s * 15.6 - (w[0] as Transform3D).origin.x)
				regale = [[o - 1.9, o + 1.9]]
			_schlichtwand(w[1], q[5], q[6], [], regale)
			if q[5] == 0.0:
				if regale:
					_gesims(f, -w[1], regale[0][0], -0.05, 0.4, -0.2, 0.03, 1.4, TAUBE)
					_gesims(f, regale[0][1], w[1], -0.05, 0.4, -0.2, 0.03, 1.4, TAUBE)
				else:
					_gesims(f, -w[1], w[1], -0.05, 0.4, -0.2, 0.03, 1.4, TAUBE)
			if q[6] > 5.0 and q[5] < 1.0 and w[1] > 5.0:
				_gesims(f, -w[1], w[1], 3.2, 3.42, -0.2, 0.06, 1.5, CREME)
		f.lage = Transform3D.IDENTITY
		var a := Vector3(minf(x.call(269.5), x.call(391.0)), 3.05, z.call(503.0))
		var b := Vector3(maxf(x.call(269.5), x.call(391.0)), 3.3, z.call(642.0))
		_balkendecke(a, b)
		f.lage = _wandlage(Vector2(x.call(391.0), z.call(515.0)), Vector2(x.call(391.0), z.call(642.0)), Vector3(-s, 0, 0))[0]
		_gesims(f, -3.17, 3.17, 2.965, 3.3, -0.27, 0.035, 1.2, CREME)
	f.lage = _wandlage(Vector2(-4.05, 9.65), Vector2(4.05, 9.65), Vector3.FORWARD)[0]
	_schlichtwand(3.97, 0.0, 7.1, [], [[-2.9, 2.9]])
	_gesims(f, -4.05, 4.05, 3.2, 3.42, -0.2, 0.06, 1.5, CREME)
	f.lage = Transform3D.IDENTITY
	_balkendecke(Vector3(-12.75, 6.95, 6.68), Vector3(-4.0, 7.2, 13.25), true)
	_balkendecke(Vector3(-4.0, 6.95, 6.68), Vector3(4.0, 7.2, 9.7), true)
	_balkendecke(Vector3(4.0, 6.95, 6.68), Vector3(12.75, 7.2, 13.25), true)
	# Räume im Norden
	for q: Array in [[310.5, 123, 569, 123, Vector3.BACK, []], [310.5, 123, 310.5, 210, Vector3.RIGHT, []], [310.5, 205, 569, 205, Vector3.FORWARD, [[338, 359]]], [569, 123, 569, 205, Vector3.LEFT, [[160, 181]]],
			[732, 112, 908, 112, Vector3.BACK, []], [732, 112, 732, 205, Vector3.RIGHT, [[160, 181]]], [732, 205, 908, 205, Vector3.FORWARD, []], [908, 112, 908, 205, Vector3.LEFT, [[146, 181]]],
			[916, 122, 982, 122, Vector3.BACK, []], [982, 122, 982, 205, Vector3.LEFT, []], [916, 122, 916, 205, Vector3.RIGHT, [[146, 181]]], [916, 205, 982, 205, Vector3.FORWARD, [[937, 960]]]]:
		var w := _wandlage(Vector2(_x(q[0]), z.call(q[1])), Vector2(_x(q[2]), z.call(q[3])), q[4])
		f.lage = w[0]
		var luecken := []
		for t: Array in q[5]:
			var p0 := Vector3(_x(t[0]), 0, z.call(q[1])) if q[0] != q[2] else Vector3(_x(q[0]), 0, z.call(t[0]))
			var p1 := Vector3(_x(t[1]), 0, z.call(q[1])) if q[0] != q[2] else Vector3(_x(q[0]), 0, z.call(t[1]))
			var u0 := ((w[0] as Transform3D).affine_inverse() * p0).x
			var u1 := ((w[0] as Transform3D).affine_inverse() * p1).x
			luecken.append([minf(u0, u1), maxf(u0, u1)])
		var regale := []
		for t: Array in {[310.5, 123, 569]: [[-15.0, -11.4], [-9.8, -6.2]], [310.5, 205, 569]: [[-12.4, -7.2]], [732, 112, 908]: [[6.4, 11.2]], [916, 122, 982]: [[14.4, 15.4]]}.get([q[0], q[1], q[2]], []):
			var e0: float = ((w[0] as Transform3D).affine_inverse() * Vector3(t[0], 0, z.call(q[1]))).x
			var e1: float = ((w[0] as Transform3D).affine_inverse() * Vector3(t[1], 0, z.call(q[1]))).x
			regale.append([minf(e0, e1), maxf(e0, e1)])
		_schlichtwand(w[1], 0.0, 3.4, luecken, regale)
		for t: Array in luecken:
			_tuerrahmen(t[0], t[1], 0.195 if q[0] == q[2] else 0.33)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[310.5, 569, 123], [732, 908, 112], [916, 982, 122]]:
		_balkendecke(Vector3(_x(q[0]), 3.4, z.call(q[2])), Vector3(_x(q[1]), 3.65, z.call(205.0)))
		_lampe_warm(Vector3((_x(q[0]) + _x(q[1])) * 0.5, 2.7, -10.6), 7.0, 1.3)
	# Götternische
	for s: float in [-1.0, 1.0]:
		f.lage = _wandlage(Vector2(s * 3.7, z.call(126.0)), Vector2(s * 3.7, z.call(198.0)), Vector3(-s, 0, 0))[0]
		var l := 1.8
		var o: float = (z.call(170.5) - f.lage.origin.z) * s
		_steinzone(l, [[o - 0.52, o + 0.52]], false)
		_tuerrahmen(o - 0.52, o + 0.52, 0.195)
		_ton = HELL
		_mauerwerk(Vector3(-l, 3.4, -0.4), Vector3(l, 6.75, -0.03), 0, 0.52, 0.0, 1.2)
	f.lage = _wandlage(Vector2(-3.75, z.call(126.0)), Vector2(3.75, z.call(126.0)), Vector3.BACK)[0]
	_steinzone(3.75, [], false)
	_ton = [MOOSGRUEN.darkened(0.2), MOOSGRUEN.lerp(CREME, 0.2), CREME]
	_mauerwerk(Vector3(-3.75, 3.4, -0.4), Vector3(3.75, 6.75, -0.03), 0, 0.52, 0.0, 1.2)
	_ton = HELL
	_steinbogen([0.0, 3.4, 0.0, 5.9, 1.7, "tor"], 0.0, 0.1, 0.4)
	f.lage = Transform3D.IDENTITY
	_balkendecke(Vector3(-3.75, 6.72, -12.6), Vector3(3.75, 6.95, -8.4))
	_lampe_warm(Vector3(-2.4, 3.4, -10.6), 6.0, 1.2)
	_lampe_warm(Vector3(2.4, 3.4, -10.6), 6.0, 1.2)


## Decke aus groben Eichenbalken, darüber ungleiche Bohlen. kurz: Balken laufen über die kurze Seite nach z
func _balkendecke(a: Vector3, b: Vector3, kurz := false) -> void:
	var lang := 0 if kurz or b.x - a.x > b.z - a.z else 2
	_glatt("matt", a + Vector3(0.012, 0.06, 0.012), b - Vector3(0.012, 0.004, 0.012), NUSS.darkened(0.45), NUSS.darkened(0.45))
	var quer := 2 - lang
	var breit := maxi(1, roundi((b[quer] - a[quer]) / 0.34))
	for i in breit:  # Bretter, unten zu sehen: ungleich hoch und gestoßen
		var x := a[lang]
		while x < b[lang] - 0.01:
			var e := x + f.z(1.6, 3.6)
			if b[lang] - e < 0.8:
				e = b[lang]
			var ecken := PackedVector3Array()
			var y0 := a.y + f.z(0.0, 0.045)
			for t: Array in [[x, 0.0], [e, 0.0], [e, 1.0], [x, 1.0]]:
				var v := Vector3(0, y0 + f.z(0.0, 0.012), 0)
				v[lang] = t[0] + (0.005 if t[0] == x else -0.005)
				v[quer] = a[quer] + (b[quer] - a[quer]) * (i + t[1]) / breit + (0.008 if t[1] == 0.0 else -0.008) + f.z(-0.004, 0.004)
				ecken.append(v)
			f.platt("relief", ecken, Vector3.DOWN, NUSS.lightened(0.06).darkened(f.z(0.0, 0.24)))
			x = e
	var n := maxi(2, roundi((b[lang] - a[lang]) / 1.15))
	for k in n:
		var p := Vector3((a.x + b.x) * 0.5, a.y - 0.05, (a.z + b.z) * 0.5)
		var q := p
		p[lang] = lerpf(a[lang], b[lang], (k + 0.5) / n) + f.z(-0.06, 0.06)
		q[lang] = p[lang] + f.z(-0.07, 0.07)
		p[2 - lang] = a[2 - lang]
		q[2 - lang] = b[2 - lang]
		_balken_grob(p, q, f.z(0.23, 0.3), 0.26, f.z(-0.03, 0.0))


# --- Boden ---

## Pflaster der Nebenräume mit denselben schmalen Fugen wie in der Halle. Unten weicht es den Steinrändern der Deckungen aus
class Raumpflaster extends Pflaster:
	var stein: Callable

	func _stueck(q: PackedVector2Array, hoch: float, ton: Color, klein := 0.03) -> void:
		if stein.is_valid():
			stein.call(q, hoch, ton)
		else:
			super(q, hoch, ton, klein)


const FUGE := Color("85756b")
const RAND := 0.24  # Breite der Steinränder um die Deckungen
var _umrisse: Array[PackedVector2Array] = []  # Deckungen samt Steinrand, hier liegt kein anderer Boden


## Legt um jede Deckung und jeden Pfeiler einen Rand aus langen, schlichten Steinen, damit der Boden sauber anschließt
func _einfassungen() -> void:
	var gruppen: Array[PackedVector2Array] = []
	for i in karte.fest:
		var a: Vector3 = karte.kern_von[i]
		var b: Vector3 = karte.kern_bis[i]
		if a.y > 0.05 or not karte.arten[i] in ["theke", "tisch", "schranke", "rollen", "rollenwand", "schrein", "amphoren", "weihaltar", "trog", "pfeiler", "pilaster", "stufe"]:
			continue
		var m := Vector2(a.x + b.x, a.z + b.z) * 0.5
		var h := Vector2(b.x - a.x, b.z - a.z) * 0.5 + Vector2.ONE * 0.25
		var q := PackedVector2Array()
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var v := Basis(Vector3.UP, karte.winkel[i]) * Vector3(e.x * h.x, 0, e.y * h.y)
			q.append(m + Vector2(v.x, v.z))
		var k := 0
		while k < gruppen.size():  # was dicht beisammen steht, bekommt einen gemeinsamen Rand
			var eins := Geometry2D.merge_polygons(gruppen[k], q).filter(func(t: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(t))
			if eins.size() == 1:
				q = eins[0]
				gruppen.remove_at(k)
				k = 0
			else:
				k += 1
		gruppen.append(q)
	for g in gruppen:
		for fuss: PackedVector2Array in Geometry2D.offset_polygon(g, -0.25, Geometry2D.JOIN_MITER):
			var aussen: PackedVector2Array = Geometry2D.offset_polygon(fuss, RAND, Geometry2D.JOIN_MITER)[0]
			var kanten := []
			for i in fuss.size():
				kanten.append([fuss[i], fuss[(i + 1) % fuss.size()]])
			kanten.sort_custom(func(x: Array, y: Array) -> bool: return x[0].distance_to(x[1]) > y[0].distance_to(y[1]))
			var belegt: Array[PackedVector2Array] = [fuss]
			for e: Array in kanten:
				var d: Vector2 = (e[1] - e[0]).normalized()
				var n := Vector2(d.y, -d.x)
				if Geometry2D.is_point_in_polygon((e[0] + e[1]) * 0.5 + n * 0.02, fuss):
					n = -n
				var p0: Vector2 = e[0] - d * RAND * 1.5
				var lang: float = e[0].distance_to(e[1]) + RAND * 3.0
				var streifen := PackedVector2Array([p0, p0 + d * lang, p0 + d * lang + n * RAND, p0 + n * RAND])
				var teile: Array = Geometry2D.intersect_polygons(streifen, aussen)
				for z in belegt:
					var neu := []
					for t: PackedVector2Array in teile:
						neu.append_array(Geometry2D.clip_polygons(t, z))
					teile = neu
				belegt.append(streifen)
				var glatt := []
				for t: PackedVector2Array in teile:
					glatt.append_array(Geometry2D.decompose_polygon_in_convex(t))
				teile = glatt
				var ton := HELL[0].lerp(TAUBE, 0.45)
				var x := f.z(0.7, 1.4)
				while x < lang + 1.5:  # in ungleich lange Stücke teilen
					var rest := []
					for t: PackedVector2Array in teile:
						_pflasterstein(_halb(t, p0 + d * x, -d), f.z(-0.004, 0.006), ton.lerp(CREME, f.z(0.0, 0.3)).darkened(f.z(0.0, 0.06)))
						var hinten := _halb(t, p0 + d * x, d)
						if hinten.size() > 2:
							rest.append(hinten)
					teile = rest
					x += f.z(0.9, 1.7)
			_umrisse.append(aussen)


## Ein Bodenstein, an den Steinrändern der Deckungen passend zugehauen
func _bodenstein(q: PackedVector2Array, hoch: float, ton: Color) -> void:
	if q.size() < 3:
		return
	var teile := [q]
	for u in _umrisse:
		var neu := []
		for t: PackedVector2Array in teile:
			var rest := Geometry2D.clip_polygons(t, u)
			var loch := rest.filter(func(x: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(x) != Geometry2D.is_polygon_clockwise(t) and rest.size() > 1 and _flaeche(x) < _flaeche(t))
			if loch.is_empty():
				neu.append_array(rest)
				continue
			for s: float in [-1.0, 1.0]:  # ganz umschlossen: erst quer teilen
				neu.append_array(Geometry2D.clip_polygons(_halb(t, _mitte(loch[0]), Vector2(s, 0.0)), u))
		teile = neu
	for t: PackedVector2Array in teile:
		_pflasterstein(t, hoch, ton)


## Flacher Stein mit schmaler Fuge ringsum, die Oberseite in ruhigen Facetten
func _pflasterstein(q: PackedVector2Array, hoch: float, ton: Color) -> void:
	if q.size() < 3 or _flaeche(q) < 0.004:
		return
	var dreh := 0
	var o := _mitte(q)
	for i in q.size():  # die Facetten laufen zur Mitte: Das geht nur, wenn sie jede Kante von innen sieht
		var x := (q[i] - o).cross(q[(i + 1) % q.size()] - o)
		if absf(x) > 0.0005:
			dreh |= 1 if x > 0.0 else 2
	if dreh == 3:
		for t: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(q):
			if _flaeche(t) < _flaeche(q) - 0.0001:
				_pflasterstein(t, hoch, ton)
		return
	var m := _mitte(q)
	var rand := PackedVector2Array()
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		if a.distance_to(b) < 0.01:
			continue
		var n := maxi(1, roundi(a.distance_to(b) / 0.5))
		for k in n:
			var p := a.lerp(b, (k + (f.z(-0.25, 0.25) if k else 0.0)) / n)
			rand.append(p + (m - p).normalized() * f.z(0.003, 0.009 if k == 0 else 0.007))
	if rand.size() < 3:
		return
	var kipp := Vector2(f.z(-0.008, 0.008), f.z(-0.008, 0.008))
	var oben := PackedVector3Array()
	for p in rand:
		var i := p + (m - p).normalized() * minf(f.z(0.006, 0.013), p.distance_to(m) * 0.2)
		oben.append(Vector3(i.x, clampf(hoch + kipp.dot(i - m) + f.z(-0.005, 0.004), -0.014, 0.024), i.y))
	var g := Vector3(m.x, clampf(hoch + f.z(-0.004, 0.005), -0.014, 0.026), m.y)
	for i in rand.size():
		var j := (i + 1) % rand.size()
		var n := (oben[i] - g).cross(oben[j] - g)
		if n.length_squared() < 1e-12:
			continue
		n = n.normalized() * (1.0 if n.y > 0.0 else -1.0)
		var c := ton.darkened(f.z(0.0, 0.04))
		f.tri("matt", g, oben[i], oben[j], n, n, n, c, c, c)
		var aus := Vector3(rand[i].x + rand[j].x - 2.0 * m.x, 0, rand[i].y + rand[j].y - 2.0 * m.y).normalized()
		f.platt("matt", PackedVector3Array([Vector3(rand[i].x, -0.034, rand[i].y), Vector3(rand[j].x, -0.034, rand[j].y), oben[j], oben[i]]), (aus + Vector3.UP * 0.8).normalized(), ton.lightened(0.05))


func _boeden() -> void:
	_einfassungen()
	_thekenplatten()
	for q: Array in [[0.0, -19.06, 6.246, -3.9, 13.26], [0.0, -3.9, 6.246, 3.9, 9.66], [0.0, 3.9, 6.246, 19.06, 13.26], [0.0, -17.05, -12.72, -4.0, -7.946], [0.0, -4.0, -12.6, 4.0, -7.946], [0.0, 4.0, -13.26, 16.6, -7.946], [G - 0.04, -12.8, 5.96, 12.8, 9.76], [G - 0.045, -7.75, 9.76, -4.02, 13.26], [G - 0.045, 4.02, 9.76, 7.75, 13.26]]:
		f.lage = _ort(Vector3(0, q[0], 0))
		var p := Raumpflaster.new(f)
		if q[0] < 1.0:
			p.stein = _bodenstein
		p.erde = FUGE
		p.luecken = 0.0
		p.zelle = 0.52
		p.waechst = func(_o: Vector3) -> bool: return false
		var oben: bool = q[0] > 1.0
		p.farbe = func(_o: Vector2) -> Color: return (ROSE.lerp(HELL[0], f.z(0.2, 0.8)) if oben else HELL[0].lerp(TAUBE, f.z(0.0, 0.8))).darkened(f.z(0.02, 0.14))
		p.lege(Vector2(q[1], q[2]), Vector2(q[3], q[4]))
	f.lage = Transform3D.IDENTITY
	# dunkler Grund unter allem, damit in den Fugen zwischen den Räumen nichts Helles durchscheint
	_glatt("matt", Vector3(-23.6, -0.4, -13.6), Vector3(23.6, -0.083, 13.6), Color("3f3432"), Color("3f3432"))
	f.platt("matt", PackedVector3Array([Vector3(-23.3, -0.03, -7.95), Vector3(23.3, -0.03, -7.95), Vector3(23.3, -0.03, 6.25), Vector3(-23.3, -0.03, 6.25)]), Vector3.UP, FUGE)
	var nx := 14
	var nz := 4
	var ecke := {}
	for i in nx + 1:
		for k in nz + 1:
			var p := Vector2(lerpf(-23.27, 23.27, float(i) / nx), lerpf(-7.94, 6.24, float(k) / nz))
			if i > 0 and i < nx:
				p.x += f.z(-0.11, 0.11)
			if k > 0 and k < nz:
				p.y += f.z(-0.11, 0.11)
			ecke[Vector2i(i, k)] = p
	for i in nx:
		for k in nz:
			_feldplatte([ecke[Vector2i(i, k)], ecke[Vector2i(i + 1, k)], ecke[Vector2i(i + 1, k + 1)], ecke[Vector2i(i, k + 1)]], (i + k) % 2 == 0, [ROSE, MOOSGRUEN, TAUBE.darkened(0.15), ROSE.lerp(CREME, 0.35)][(i / 2 + k * 3) % 4])


## Ein Feld des Bodens wie im Pantheon: Kreis oder Quadrat aus farbigem Stein im hellen Rahmen, von Hand gehauen, gesprungen und geflickt
func _feldplatte(e: Array, kreis: bool, ton: Color) -> void:
	var m: Vector2 = (e[0] + e[1] + e[2] + e[3]) * 0.25
	var lege := func(q: PackedVector2Array, c: Color, risse: int) -> void:
		for t: PackedVector2Array in (_spalte(q, risse) if risse > 0 else [q]):
			_bodenstein(t, f.z(-0.01, 0.01), c.lerp(HELL[0], f.z(0.0, 0.22)).darkened(f.z(0.0, 0.13)))
	var hell := func() -> Color: return HELL[0].lerp(CREME, f.z(0.0, 0.9)).lerp(TAUBE, f.z(0.0, 0.3))
	var i := []  # innere Ecken des Rahmens
	for k in 4:
		i.append((e[k] as Vector2).lerp(m, f.z(0.13, 0.19)))
	for k in 4:
		var j := (k + 1) % 4
		var t := f.z(0.35, 0.65)
		var a: Vector2 = (e[k] as Vector2).lerp(e[j], t)
		var b: Vector2 = (i[k] as Vector2).lerp(i[j], t + f.z(-0.06, 0.06))
		lege.call(PackedVector2Array([e[k], a, b, i[k]]), hell.call(), wuerfel(2))
		lege.call(PackedVector2Array([a, e[j], i[j], b]), hell.call(), wuerfel(2))
	if kreis:
		var rand := []  # 16 Punkte, von Hand gerundet
		for k in 16:
			var w := TAU * (k + 0.5) / 16.0
			rand.append(m + Vector2.from_angle(w) * 1.13 * f.z(0.95, 1.05))
		lege.call(PackedVector2Array(rand), ton, 3 + wuerfel(2))
		for k in 4:
			var j := (k + 1) % 4
			# Rahmenseite k liegt bei -y, +x, +y, -x: dazu gehören die vier Randpunkte rund um diese Richtung
			var start := posmod(k * 4 - 6, 16)
			var ring := []
			for t in range(4, -1, -1):
				ring.append(rand[(start + t) % 16])
			var mi: Vector2 = (i[k] + i[j]) * 0.5
			lege.call(PackedVector2Array([i[k], mi, ring[2], ring[3], ring[4]]), hell.call().lerp(ton, 0.15), 0)
			lege.call(PackedVector2Array([mi, i[j], ring[0], ring[1], ring[2]]), hell.call().lerp(ton, 0.15), 0)
	else:
		var n := []
		for k in 4:
			n.append((i[k] as Vector2).lerp(m, f.z(0.32, 0.42)))
		for k in 4:
			var j := (k + 1) % 4
			lege.call(PackedVector2Array([i[k], i[j], n[j], n[k]]), hell.call().lerp(TAUBE, 0.2), 1 + wuerfel(2))
		lege.call(PackedVector2Array(n), ton, 3 + wuerfel(2))


# --- Schmuck und Licht ---

func _schmuck() -> void:
	for x: float in [-3.89, 3.89]:  # Öllampen an den mittleren Pfeilern
		for q: Array in [[-7.2, 1.0], [5.25, -1.0]]:
			f.lage = Transform3D(Basis(Vector3.UP, 0.0 if q[1] > 0.0 else PI), Vector3(x, 0, q[0]))
			_wandlampe()
			_lampe_warm(Vector3(x, 2.4, q[0] + q[1] * 0.8), 4.5, 1.1)
	for x: float in [-12.6, 12.6]:  # Radleuchter
		f.lage = _ort(Vector3(x, 8.3, MZ))
		for k in 16:
			var w0 := TAU * k / 16.0
			var w1 := TAU * (k + 1) / 16.0
			f.balken("matt", Vector3(cos(w0), 0, sin(w0)) * 1.25, Vector3(cos(w1), 0, sin(w1)) * 1.27, 0.1, 0.16, NUSS.darkened(0.2))
			if k % 2 == 0:
				_flamme(Vector3(cos(w0) * 1.25, 0.1, sin(w0) * 1.25), 0.12, 3)
		for k in 4:
			var w := TAU * k / 4.0
			f.rohr("matt", [Vector3(cos(w) * 1.25, 0.05, sin(w) * 1.25), Vector3(0, 1.8, 0)], [0.02, 0.02], 5, EISEN, EISEN)
		f.rohr("matt", [Vector3(0, 1.8, 0), Vector3(0, 6.1, 0)], [0.03, 0.03], 5, EISEN, EISEN)
	f.lage = Transform3D.IDENTITY
	# Ranken an Pfeilern und Galerien
	for q: Array in [[-3.89, 5.25, PI, 6.2, 0.6], [3.89, 5.25, PI, 6.2, -0.6], [-12.95, 5.25, PI, 6.2, -0.5], [12.93, -7.2, 0.0, 6.2, 0.3], [-13.0, -7.2, 0.0, 6.2, 0.5]]:
		f.lage = Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0, q[1]))
		var e: float = q[4]
		_ranke([Vector3(e, 0.1, 0.05), Vector3(e * 1.3, 1.5, 0.05), Vector3(e * 0.7, 2.9, 0.1), Vector3(e * 1.2, 4.4, 0.03), Vector3(e * 0.6, q[3], 0.1)], 0.22, EFEU, 7.0)
	for q: Array in [[-10.6, 0.9], [-6.6, 1.3], [7.2, 1.1], [10.8, 0.8]]:  # von der Brüstung herab
		f.lage = Transform3D(Basis(Vector3.UP, PI), Vector3(q[0], 0, 5.9))
		_ranke([Vector3(-0.8, G + 1.0, 0.1), Vector3(0.7, G + 0.95, 0.1)], 0.18, EFEU, 9.0, false)
		_ranke([Vector3(0, G + 0.95, 0.1), Vector3(0.1, G, 0.12), Vector3(-0.05, G + 0.5 - q[1], 0.1)], 0.22, EFEU, 8.0, false)
	f.lage = Transform3D.IDENTITY


## Sichtbarer Sonnenstrahl durch das Auge und schwächere durch die offenen Kassetten
func _strahl() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := _stimmung()
	var d := Basis.from_euler(Vector3(deg_to_rad(s["hoch"]), deg_to_rad(s["seite"]), 0)) * Vector3.FORWARD
	var bahn := func(rand: Array, stark: float) -> void:
		for i in rand.size():
			var a: Vector3 = rand[i]
			var b: Vector3 = rand[(i + 1) % rand.size()]
			var ziel := func(p: Vector3) -> Vector3:
				var t := p.y / -d.y
				if d.z < 0.0:
					t = minf(t, (p.z + 7.9) / -d.z)
				return p + d * t
			var q := [a, b, ziel.call(b), ziel.call(a)]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				for k: int in t:
					st.set_color(Color(1.0, 0.86, 0.62, stark if k < 2 else stark * 0.3))
					st.add_vertex(q[k])
	var r := cos(1.26) * R - 0.06
	for schicht: Array in [[1.0, 0.1], [0.72, 0.085], [0.4, 0.07]]:
		bahn.call(range(20).map(func(k: int) -> Vector3: return Vector3(cos(TAU * k / 20.0) * r * schicht[0], AUGE_Y + 0.3, MZ + sin(TAU * k / 20.0) * r * schicht[0])), schicht[1])
	for x: float in [-1.0, 1.0]:
		for i: int in [0, 1, 2, 4, 5]:
			var m := lerpf(R + 0.55, 23.27, (i + 0.5) / 6.0) * x
			bahn.call([Vector3(m - 0.72, K + R, MZ - 0.66), Vector3(m + 0.72, K + R, MZ - 0.66), Vector3(m + 0.72, K + R, MZ + 0.66), Vector3(m - 0.72, K + R, MZ + 0.66)], 0.035)
	var n := MeshInstance3D.new()
	n.name = "strahl"
	n.mesh = st.commit()
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
	stoff.vertex_color_use_as_albedo = true
	stoff.disable_fog = true
	n.material_override = stoff
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _waechst(_o: Vector3) -> bool:
	return false


func _gelaende() -> void:
	pass
