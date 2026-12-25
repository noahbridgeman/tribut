class_name Kartenbild
extends Node3D
## Grundlage für das Aussehen aller Karten: zeichnet die Kästen von Karte, dazu Boden, Umgebung, Licht und Wetter.
## Jede Karte hat eine eigene kleine Datei, die davon erbt. Was mehrere Karten brauchen, steht hier.
## Verzierungen ragen höchstens wenige Zentimeter über die Kästen hinaus, damit Optik und Treffer zusammenpassen.

var karte: Karte
var _b := Bau.new()
var _z := RandomNumberGenerator.new()
var _feuer: Array[OmniLight3D] = []
var _dreht: Array = []  # [Knoten, Bogenmaß je Sekunde] um die eigene z-Achse
var _attrappen: Array[Node3D] = []
var _t := 0.0
var film := -1.0  # Zeit der Flöße in der Killcam, sonst negativ
var _fahrende: Array[Array] = []  # [Knoten, Einheit der Karte, Mitte beim Zeichnen]
var _sonne: DirectionalLight3D
var _umwelt: Environment
var _raum: Lichtraum
var _lampen: Array[OmniLight3D] = []
var _lichtwerte := {}


## Das passende Bild zur Karte
## Draußen: harte Sonne gegen wenig Himmelslicht, die Blende gleicht die Helligkeit aus
const SONNE := 1.9
const BLENDE := 0.72


static func fuer(k: Karte) -> Kartenbild:
	var pfad := "res://grafik/forum.gd" if k.id == "siegerplatz" else "res://grafik/orte/%s.gd" % k.id
	if not ResourceLoader.exists(pfad):
		pfad = "res://grafik/orte/schlicht.gd"
	return (load(pfad) as GDScript).new(k)


func _init(k: Karte) -> void:
	karte = k
	_z.seed = 11
	_stoffe()
	for i in k.fest:
		if k.arten[i] != "luft" and k.tempo_von(i) == 0.0:
			_b.fern = "~weg" if _im_weg(k.von[i], k.bis[i]) else ""
			var m := (k.kern_von[i] + k.kern_bis[i]) * 0.5
			_b.lage = _ort(m, k.winkel[i]) * _ort(-m) if k.winkel[i] != 0.0 else Transform3D.IDENTITY
			_kasten(k.arten[i], k.kern_von[i], k.kern_bis[i], i)
	_b.fern = ""
	_b.lage = Transform3D.IDENTITY
	_umgebung()
	_b.lage = Transform3D.IDENTITY
	_b.fertig(self)
	_zeichne_fahrende()
	_boden(_grund())
	_licht(_stimmung())


## Das Umgebungslicht dieser Karte gilt, solange sie zu sehen ist.
func _enter_tree() -> void:
	if _sonne == null:  # die Siegerehrung steht im Licht des Forums
		return
	if _raum == null:
		_raum = Lichtraum.new()
		_raum.rechne(karte, _lichtwerte, _lampen.map(func(l: OmniLight3D) -> Array:
			return [l.position, l.omni_range, l.light_color.srgb_to_linear() * float(l.get_meta("kraft"))]))
	_raum.an()
	Guete.karte(_sonne, _umwelt)
	var s := _stimmung()
	RenderingServer.global_shader_parameter_set(&"schraffiert", 0.0 if s.has("innen") or s.has("nacht") else 1.0)
	RenderingServer.global_shader_parameter_set(&"mindestlicht", s.get("mindestlicht", Vector3(0.2, 0.25, 0.4) if s.has("nacht") else Vector3(0.05, 0.055, 0.07)))
	RenderingServer.global_shader_parameter_set(&"schattenton", Vector3(0.95, 0.85, 1.05) if s.has("innen") else Vector3(0.62, 0.66, 1.25))


## Kästen, die bei der Siegerehrung im Bild stünden
func _im_weg(_a: Vector3, _c: Vector3) -> bool:
	return false


## Jedes Floß ist ein eigener Knoten, der mit der Uhr der Karte wandert.
func _zeichne_fahrende() -> void:
	var alt := _b
	for e in karte.einheiten:
		_b = Bau.new()
		_b.stoffe = alt.stoffe
		for i in range(e[0], e[1] + 1):
			_kasten(karte.arten[i], karte.von[i], karte.bis[i], i)
		var n := Node3D.new()
		add_child(n)
		_b.fertig(n)
		_fahrende.append([n, e, karte.einheit_x(e, karte.zeit)])
	_b = alt


func _fahre(zeit: float) -> void:
	for q in _fahrende:
		var x := karte.einheit_x(q[1], zeit)
		q[0].position.x = x - q[2]
		q[0].visible = absf(x) < karte.halb_x + 6.0


func raeume_weg(weg: bool) -> void:
	for m: Node3D in find_children("*~weg", "MeshInstance3D", true, false):
		m.visible = not weg


## Von den Karten überschrieben
func _umgebung() -> void:
	pass


func _grund() -> Dictionary:
	return {}


func _stimmung() -> Dictionary:
	return {}


## Gibt zurück, wo das Standbild stand.
func zerbrich(nr: int) -> Vector3:
	if nr >= _attrappen.size():
		return Vector3.ZERO
	_attrappen[nr].visible = false
	return _attrappen[nr].position


func heil() -> void:
	for a in _attrappen:
		a.visible = true


## bild: Oberfläche aus grafik/stoffe, mass: so viele Meter deckt sie ab
static func stein(farbe: String, fuge: String, groesse: Vector2, wechsel := 0.07, breite := 0.012, rau := 0.85, bild := "putz", mass := 2.2, tief := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://grafik/stein.gdshader")
	m.set_shader_parameter("farbe", Color(farbe))
	m.set_shader_parameter("fuge", Color(fuge))
	m.set_shader_parameter("stein", groesse)
	m.set_shader_parameter("wechsel", wechsel)
	m.set_shader_parameter("fugenbreite", breite)
	m.set_shader_parameter("rau", rau)
	return _bild(m, bild, mass, tief)


## Alle Stoffe mit Bildern und alle Karten, damit der Look im laufenden Spiel wechseln kann
static var _bebildert: Array[Array] = []
static var _karten: Array[WeakRef] = []


## Farben sind je Look verschieden: Fotos oder daraus gemalte Flächen (werkzeuge/stoffe_bemalen.gd)
static func _farben(bild: String) -> Texture2D:
	return load("res://grafik/%s/%s_f.webp" % ["gemalt" if Guete.look == 1 else "stoffe", bild])


static func look_neu() -> void:
	_bebildert = _bebildert.filter(func(q: Array) -> bool: return q[0].get_ref() != null)
	for q in _bebildert:
		q[0].get_ref().set_shader_parameter("bild_f", _farben(q[1]))
	_karten = _karten.filter(func(q: WeakRef) -> bool: return q.get_ref() != null)
	for q in _karten:
		q.get_ref()._stil()


static func _bild(m: ShaderMaterial, bild: String, mass: float, tief: float) -> ShaderMaterial:
	m.set_shader_parameter("bild_f", _farben(bild))
	_bebildert.append([weakref(m), bild])
	m.set_shader_parameter("bild_n", load("res://grafik/stoffe/%s_n.webp" % bild))
	m.set_shader_parameter("mass", mass)
	m.set_shader_parameter("tief", tief)
	return m


## Ein Stoff ohne Fugen
static func glatt(farbe: Color, rau: float, metall := 0.0, bild := "putz", mass := 1.6, tief := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://grafik/glatt.gdshader")
	m.set_shader_parameter("farbe", farbe)
	m.set_shader_parameter("rau", rau)
	m.set_shader_parameter("metall", metall)
	return _bild(m, bild, mass, tief)


static func laub() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://grafik/laub.gdshader")
	return m


## Holz aus Brettern. art 1: liegend, 2: stehend bzw. entlang z
static func holz(farbe: String, art := 1, breite := 0.17, laenge := 2.3, bild := "bretter") -> ShaderMaterial:
	var m := stein(farbe, Color(farbe).darkened(0.55).to_html(false), Vector2(laenge, breite), 0.0, 0.0, 0.8, bild, 1.4 if bild == "bretter" else 1.6, 1.0)
	m.set_shader_parameter("bretter", art)
	m.set_shader_parameter("schmutz", 0.12)
	m.set_shader_parameter("regen", 0.03)
	return m


## Holz ohne Fugen, die Maserung folgt der langen Seite
static func maser(farbe: String) -> ShaderMaterial:
	var m := glatt(Color(farbe), 0.82, 0.0, "maser", 1.3, 1.0)
	m.set_shader_parameter("faser", true)
	return m


static func leuchtend(farbe: String, kraft := 1.0) -> StandardMaterial3D:
	var m := Bau.matt(Color(farbe))
	m.emission_enabled = true
	m.emission = Color(farbe)
	m.emission_energy_multiplier = kraft
	return m


func _stoffe() -> void:
	var trav := stein("b9a88a", "6e5f49", Vector2(1.15, 0.5), 0.0, 0.0, 0.88, "bruchstein", 2.6, 1.1)
	trav.set_shader_parameter("moos", 0.25)
	_b.stoff("travertin", trav)
	_b.stoff("marmor", stein("cfc6b6", "857863", Vector2(1.7, 1.7), 0.05, 0.006, 0.42, "marmor", 2.4, 0.6))
	_b.stoff("ziegel", stein("85543f", "a08d70", Vector2(0.42, 0.125), 0.0, 0.0, 0.88, "ziegel", 1.3, 1.0))
	var dach := stein("b9623f", "4a2416", Vector2(0.34, 0.42), 0.2, 0.018, 0.85, "ton", 1.1, 0.8)
	dach.set_shader_parameter("bretter", 3)
	dach.set_shader_parameter("moos", 0.5)
	_b.stoff("dach", dach)
	var quader := stein("b3a78f", "6b6152", Vector2(0.95, 0.42), 0.0, 0.0, 0.88, "quader", 2.8, 1.0)
	quader.set_shader_parameter("moos", 0.6)
	_b.stoff("quader", quader)
	_b.stoff("putz", stein("e6d5b8", "e2cfae", Vector2(3.1, 2.3), 0.02, 0.001, 0.92, "putz", 3.0, 1.0))
	_b.stoff("holz", holz("8d7459"))
	_b.stoff("holzs", holz("8d7459", 2))
	_b.stoff("dunkel", holz("574537", 1, 0.17, 2.3, "bohlen"))
	_b.stoff("dunkels", holz("574537", 2, 0.17, 2.3, "bohlen"))
	_b.stoff("balken", maser("6a5242"))
	_b.stoff("latte", maser("8f7355"))
	_b.stoff("glatt", glatt(Color("cfc6b6"), 0.46, 0.0, "marmor", 2.0, 0.7))
	var bunt := glatt(Color.WHITE, 0.88, 0.0, "tuch", 0.5, 0.6)  # Farbton steckt in den Eckpunkten
	bunt.set_shader_parameter("satt", true)
	_b.stoff("farbe", bunt)
	var tuch := laub()  # weht leicht und lässt Licht durch
	tuch.set_shader_parameter("kraeftig", 1.0)
	_b.stoff("stoff", tuch)
	_b.stoff("rot", glatt(Color("96301f"), 0.7, 0.0, "putz", 2.6, 0.7))
	_b.stoff("bronze", glatt(Color("a87a3e"), 0.42, 0.6, "metall", 0.7, 1.0))
	_b.stoff("gold", glatt(Color("e6b04a"), 0.3, 0.6, "metall", 0.6, 0.6))
	_b.stoff("eisen", glatt(Color("5a5652"), 0.55, 0.85, "metall", 0.6, 1.2))
	_b.stoff("ton", glatt(Color("b96a42"), 0.78, 0.0, "ton", 0.8, 0.8))
	_b.stoff("fels", glatt(Color("a1988b"), 0.92, 0.0, "fels", 3.0, 1.2))
	_b.stoff("laub", laub())
	_b.stoff("blatt", Gruen.stoff())
	_b.stoff("blattfern", Gruen.stoff(true))
	var stamm := glatt(Color("6e523c"), 0.95, 0.0, "rinde", 1.4, 1.2)
	_b.stoff("stamm", stamm)
	_b.stoff("stammfern", stamm)
	_b.stoff("fern", Bau.matt(Color.WHITE, 1.0))
	_b.stoff("licht", leuchtend("ffc873", 2.6))
	_b.stoff("schnee", glatt(Color("eef3f8"), 0.7, 0.0, "schnee", 1.6, 0.8))
	_b.stoff("schwarz", glatt(Color("2b2523"), 1.0, 0.0, "putz", 1.5, 0.5))


func _q(id: String, a: Vector3, b: Vector3, fase := 0.0) -> void:
	_b.kasten(id, a, b, Transform3D.IDENTITY, fase)


func _platte(id: String, a: Vector3, b: Vector3, y0: float, y1: float, ueber: float, fase := 0.02) -> void:
	if is_equal_approx(y1, b.y):  # nie genau auf der Fläche darunter, sonst flimmert es
		y1 += 0.004
	_q(id, Vector3(a.x - ueber, y0, a.z - ueber), Vector3(b.x + ueber, y1, b.z + ueber), fase)


func _saeule(x: float, z: float, y: float, h: float, r: float, seiten := 28) -> void:
	var t := Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	var s := r * 1.32
	_b.kasten("glatt", Vector3(-s, 0, -s), Vector3(s, r * 0.3, s), t, 0.012)
	_b.dreh("glatt", [Vector2(r * 1.25, r * 0.3), Vector2(r * 1.3, r * 0.45), Vector2(r * 1.12, r * 0.62), Vector2(r * 1.02, r * 0.7)], 24, t, true)
	var oben := h - r * 1.0
	var p := []
	for i in 5:
		var u := i / 4.0
		p.append(Vector2(r * (1.0 - 0.15 * pow(u, 1.7)), lerpf(r * 0.7, oben, u)))
	_b.kehlen("glatt", p, 20 if seiten > 20 else 16, 0.075, t, 4 if seiten > 20 else 2)
	_b.dreh("glatt", [Vector2(r * 0.86, oben), Vector2(r * 0.95, oben + r * 0.12), Vector2(r * 0.9, oben + r * 0.2), Vector2(r * 1.22, oben + r * 0.62)], 24, t, true)
	_b.kasten("glatt", Vector3(-s, oben + r * 0.62, -s), Vector3(s, h, s), t, 0.012)


func _dach(id: String, a: Vector3, b: Vector3, y0: float, y1: float, laengs_z := true, giebel := "marmor") -> void:
	_b.viereck("dunkel", Vector3(a.x, y0, b.z), Vector3(b.x, y0, b.z), Vector3(b.x, y0, a.z), Vector3(a.x, y0, a.z))  # Unterseite
	var m := (a + b) * 0.5
	if laengs_z:
		var p := [Vector3(a.x, y0, b.z), Vector3(m.x, y1, b.z), Vector3(b.x, y0, b.z), Vector3(a.x, y0, a.z), Vector3(m.x, y1, a.z), Vector3(b.x, y0, a.z)]
		_b.viereck(id, p[0], p[3], p[4], p[1])
		_b.viereck(id, p[1], p[4], p[5], p[2])
		_b.dreieck(giebel, p[0], p[1], p[2])
		_b.dreieck(giebel, p[3], p[5], p[4])
	else:
		var p := [Vector3(a.x, y0, a.z), Vector3(a.x, y1, m.z), Vector3(a.x, y0, b.z), Vector3(b.x, y0, a.z), Vector3(b.x, y1, m.z), Vector3(b.x, y0, b.z)]
		_b.viereck(id, p[0], p[3], p[4], p[1])
		_b.viereck(id, p[1], p[4], p[5], p[2])
		_b.dreieck(giebel, p[0], p[1], p[2])
		_b.dreieck(giebel, p[3], p[5], p[4])


func _blatt(p: Vector3, n: Vector3, r: float) -> void:
	n = (n + Vector3(_z.randf_range(-0.4, 0.4), _z.randf_range(-0.2, 0.4), _z.randf_range(-0.4, 0.4))).normalized()
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized().rotated(n, _z.randf_range(-0.7, 0.7)) * r * 1.7
	Gruen.karte(_b, Gruen.EFEU, p, x, x.cross(n), n, Color("7fae4a").lerp(Color("4f7f3a"), _z.randf()).srgb_to_linear() * _z.randf_range(0.42, 0.75), 0.12)


func _schale(p: Vector3, weit := 5.5) -> void:
	_b.dreh("bronze", [Vector2(0, 0), Vector2(0.2, 0), Vector2(0.09, 0.07), Vector2(0.36, 0.24), Vector2(0.4, 0.26), Vector2(0.33, 0.24), Vector2(0, 0.17)], 16, Transform3D(Basis.IDENTITY, p))
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.95)
	q.center_offset = Vector3(0, 0.44, 0)
	m.mesh = q
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://grafik/flamme.gdshader")
	m.material_override = sm
	m.position = _b.lage * (p + Vector3(0, 0.17, 0))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_lampe(p + Vector3(0, 0.75, 0), "ffb060", weit, 1.1, true)


func _zypresse(p: Vector3, h: float) -> void:
	Gruen.zypresse(_b, p, h, Color("5d7d4a").lerp(Color("47683f"), _z.randf()), _z)


func _pinie(p: Vector3, h: float) -> void:
	Gruen.pinie(_b, p, h, Color("86a657").lerp(Color("6b8f4b"), _z.randf()), _z)


func _tempel_fern(x: float, z: float, s: float) -> void:
	for k in 4:
		var u := k * 0.5
		_q("marmor", Vector3(x - (10.5 - u) * s, k * s, z - (7.5 - u) * s), Vector3(x + (10.5 - u) * s, (k + 1) * s, z + (7.5 - u) * s))
	for k in 8:
		for e: float in [-5.2, 5.2]:
			_saeule(x + (k - 3.5) * 2.4 * s, z + e * s, 4 * s, 7.4 * s, 0.5 * s, 16)
	_q("travertin", Vector3(x - 7 * s, 4 * s, z - 3.6 * s), Vector3(x + 7 * s, 11.4 * s, z + 3.6 * s))
	_q("marmor", Vector3(x - 9.4 * s, 11.4 * s, z - 6.2 * s), Vector3(x + 9.4 * s, 12.7 * s, z + 6.2 * s), 0.06)
	_dach("dach", Vector3(x - 9.6 * s, 0, z - 6.4 * s), Vector3(x + 9.6 * s, 0, z + 6.4 * s), 12.7 * s, 15.9 * s, false)


# ---------- Bausteine ----------

## Alles, was f zeichnet, ein zweites Mal um die Kartenmitte gedreht
func _beidseitig(f: Callable) -> void:
	f.call()
	_b.lage = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	f.call()
	_b.lage = Transform3D.IDENTITY


## Eigenes Maß eines Kastens: Mitte unten, lange Seite entlang x. {t, l, w, h}
func _lokal(a: Vector3, b: Vector3) -> Dictionary:
	var g := b - a
	var quer := g.z > g.x
	return {"t": Transform3D(Basis(Vector3.UP, PI / 2 if quer else 0.0), Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5)), "l": maxf(g.x, g.z), "w": minf(g.x, g.z), "h": g.y, "quer": quer}


func _lq(id: String, t: Transform3D, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, fase := 0.0, ton := Color.WHITE) -> void:
	_b.kasten(id, Vector3(x0, y0, z0), Vector3(x1, y1, z1), t, fase, ton)


func _ort(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


## Liegt über dieser Fläche der freie Himmel?
func _offen(a: Vector3, b: Vector3) -> bool:
	return karte.strahl(Vector3((a.x + b.x) * 0.5, b.y + 0.02, (a.z + b.z) * 0.5), Vector3.UP, 30.0)["i"] == -2


## Weiches Schneepolster obenauf
func _schnee(a: Vector3, b: Vector3, h := 0.07) -> void:
	if not _offen(a, b):
		return
	h *= _z.randf_range(0.8, 1.3)
	_b.kasten("schnee", Vector3(a.x - 0.035, b.y - 0.012, a.z - 0.035), Vector3(b.x + 0.035, b.y + h, b.z + 0.035), Transform3D.IDENTITY, h * 0.9)


## Holzkiste: Bretter, darum ein Rahmen, der bündig mit dem Kasten ist
func _kiste(a: Vector3, b: Vector3, ton := Color.WHITE, band := Color.TRANSPARENT) -> void:
	var r := 0.09
	var e := Vector3.ONE * 0.025
	_bretter(a, b, ton)
	var dk := ton * Color(0.8, 0.76, 0.72)
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for s in 2:
			for q in 2:
				var c := a
				var d := b
				if ax != 1:  # liegende Leisten zwischen die Pfosten
					c[ax] += r
					d[ax] -= r
				if s == 0:
					d[u] = a[u] + r
				else:
					c[u] = b[u] - r
				if q == 0:
					d[v] = a[v] + r
				else:
					c[v] = b[v] - r
				_b.kasten("balken", c, d, Transform3D.IDENTITY, 0.012, dk)
	if band.a > 0.0:  # Stoffband mit Schleife
		var m := (a + b) * 0.5
		var w := 0.09
		_b.kasten("farbe", Vector3(m.x - w, a.y, a.z - 0.012), Vector3(m.x + w, b.y + 0.012, b.z + 0.012), Transform3D.IDENTITY, 0.0, band)
		_b.kasten("farbe", Vector3(a.x - 0.012, a.y, m.z - w), Vector3(b.x + 0.012, b.y + 0.016, m.z + w), Transform3D.IDENTITY, 0.0, band)
		for s: float in [-1.0, 1.0]:
			_b.brocken("farbe", Vector3(m.x + s * 0.13, b.y + 0.05, m.z), Vector3(0.14, 0.05, 0.08), Transform3D.IDENTITY, 0, band)


## Einzelne Bretter vor dunklem Grund, jedes etwas anders getönt und verschieden tief
func _bretter(a: Vector3, b: Vector3, ton: Color) -> void:
	_b.kasten("schwarz", a + Vector3.ONE * 0.045, b - Vector3.ONE * 0.045)
	for ax in 3:
		var quer := 2 if ax != 2 else 0  # Richtung, in der die Bretter nebeneinander liegen
		if ax != 1:
			quer = 1
		var g := b[quer] - a[quer] - 0.14
		var n := maxi(2, roundi(g / 0.17))
		for s in 2:
			if ax == 1 and s == 0:
				continue
			for k in n:
				var c := a + Vector3.ONE * 0.05
				var d := b - Vector3.ONE * 0.05
				c[quer] = a[quer] + 0.07 + g * k / n + _z.randf_range(0.001, 0.006)
				d[quer] = a[quer] + 0.07 + g * (k + 1) / n - _z.randf_range(0.001, 0.006)
				var tiefe := _z.randf_range(0.016, 0.032)
				if s:
					d[ax] = b[ax] - tiefe
					c[ax] = d[ax] - 0.02
				else:
					c[ax] = a[ax] + tiefe
					d[ax] = c[ax] + 0.02
				_b.kasten("latte", c, d, Transform3D.IDENTITY, 0.006, ton * Color.WHITE.lerp(Color(0.66, 0.6, 0.56), _z.randf()))


## Großer Stapel aus Frachtkisten, füllt den Kasten genau aus
func _stapel(a: Vector3, b: Vector3, nr: int) -> void:
	var o := _lokal(a, b)
	var t: Transform3D = o["t"]
	var toene := [Color(1, 1, 1), Color(0.86, 0.8, 0.76), Color(1.1, 1.02, 0.9), Color(0.92, 0.95, 0.92)]
	var x := -float(o["l"]) * 0.5
	var teile_ := [0.36, 0.3, 0.34] if nr % 2 else [0.3, 0.38, 0.32]
	for k in 3:
		var l: float = teile_[k] * float(o["l"])
		var hoch: Array = [[0.0, 1.0]] if (k + nr) % 3 == 0 else [[0.0, 0.5], [0.5, 1.0]]
		for q: Array in hoch:
			var p := t * Vector3(x + 0.008, q[0] * o["h"] + (0.004 if q[0] > 0 else 0.0), -o["w"] * 0.5)
			var e := t * Vector3(x + l - 0.008, q[1] * o["h"], o["w"] * 0.5)
			_kiste(p.min(e), p.max(e), toene[(k * 2 + nr + int(q[0] * 2)) % 4])
		x += l
	var namen := ["OSTIA", "ANNONA", "PVTEOLI", "AEGYPTVS", "HISPANIA", "CARTHAGO"]
	for s: float in [-1.0, 1.0]:
		var d := t * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(0, o["h"] * 0.5 + 0.42, s * (o["w"] * 0.5 + 0.004)))
		_lq("dunkel", d, -1.15, 1.15, -0.24, 0.24, -0.01, 0.02, 0.01)
		_schrift(namen[(nr * 2 + (1 if s > 0 else 0)) % 6], d * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.022)), 0.3, Color("f0dcae"))


## Römische Großbuchstaben aus geraden Strichen, Raster 4 breit und 6 hoch: [x0, y0, x1, y1, …]
const SCHRIFT := {
	"A": [0, 0, 2, 6, 2, 6, 4, 0, 0.8, 2.2, 3.2, 2.2], "B": [0, 0, 0, 6, 0, 6, 3, 6, 3, 6, 3.4, 4.6, 3.4, 4.6, 2.8, 3.2, 0, 3.2, 2.8, 3.2, 2.8, 3.2, 3.8, 1.7, 3.8, 1.7, 3, 0, 3, 0, 0, 0],
	"C": [4, 5.2, 2.6, 6, 2.6, 6, 0.9, 5.4, 0.9, 5.4, 0, 3, 0, 3, 0.9, 0.6, 0.9, 0.6, 2.6, 0, 2.6, 0, 4, 0.8], "D": [0, 0, 0, 6, 0, 6, 2.4, 6, 2.4, 6, 4, 4, 4, 4, 4, 2, 4, 2, 2.4, 0, 2.4, 0, 0, 0],
	"E": [0, 0, 0, 6, 0, 6, 3.2, 6, 0, 3.1, 2.7, 3.1, 0, 0, 3.2, 0], "F": [0, 0, 0, 6, 0, 6, 3.2, 6, 0, 3.1, 2.7, 3.1],
	"G": [4, 5.2, 2.6, 6, 2.6, 6, 0.9, 5.4, 0.9, 5.4, 0, 3, 0, 3, 0.9, 0.6, 0.9, 0.6, 2.6, 0, 2.6, 0, 4, 0.8, 4, 0.8, 4, 2.6, 4, 2.6, 2.7, 2.6],
	"H": [0, 0, 0, 6, 4, 0, 4, 6, 0, 3.1, 4, 3.1], "I": [0, 0, 0, 6], "L": [0, 0, 0, 6, 0, 0, 3, 0], "M": [0, 0, 0.5, 6, 0.5, 6, 2.2, 1.2, 2.2, 1.2, 3.9, 6, 3.9, 6, 4.4, 0],
	"N": [0, 0, 0, 6, 0, 6, 4, 0, 4, 0, 4, 6], "O": [1.3, 0, 0, 1.7, 0, 1.7, 0, 4.3, 0, 4.3, 1.3, 6, 1.3, 6, 2.9, 6, 2.9, 6, 4.2, 4.3, 4.2, 4.3, 4.2, 1.7, 4.2, 1.7, 2.9, 0, 2.9, 0, 1.3, 0],
	"P": [0, 0, 0, 6, 0, 6, 2.6, 6, 2.6, 6, 3.6, 4.6, 3.6, 4.6, 2.6, 3, 2.6, 3, 0, 3], "R": [0, 0, 0, 6, 0, 6, 2.6, 6, 2.6, 6, 3.6, 4.6, 3.6, 4.6, 2.6, 3, 2.6, 3, 0, 3, 1.8, 3, 3.8, 0],
	"S": [3.4, 5.3, 2.2, 6, 2.2, 6, 0.6, 5.5, 0.6, 5.5, 0.5, 4, 0.5, 4, 3, 2.4, 3, 2.4, 3.2, 0.8, 3.2, 0.8, 1.6, 0, 1.6, 0, 0, 0.8], "T": [0, 6, 4, 6, 2, 0, 2, 6], "V": [0, 6, 2, 0, 2, 0, 4, 6],
	"X": [0, 0, 4, 6, 0, 6, 4, 0], "Y": [0, 6, 2, 3, 2, 3, 4, 6, 2, 3, 2, 0]}


## Schrift entlang +x, zeigt nach +z, Mitte in t
func _schrift(text: String, t: Transform3D, h: float, farbe: Color) -> void:
	var e := h / 6.0
	var breit := func(c: String) -> float: return 1.2 if c == "I" else (2.0 if c == " " else (3.0 if c == "L" else 4.2))
	var l := -1.3
	for c in text:
		l += breit.call(c) + 1.3
	var x := -l * 0.5
	for c in text:
		var s: Array = SCHRIFT.get(c, [])
		var v := x + (0.6 if c == "I" else 0.0)
		for k in range(0, s.size(), 4):
			var a := Vector2(v + s[k], float(s[k + 1]) - 3.0) * e
			var b := Vector2(v + s[k + 2], float(s[k + 3]) - 3.0) * e
			var r := (b - a).normalized() * e * 0.34
			var q := Vector2(-r.y, r.x)
			a -= r
			b += r
			var z := 0.008 + 0.0006 * (k / 4)
			_b.viereck("farbe", t * Vector3(a.x + q.x, a.y + q.y, z), t * Vector3(b.x + q.x, b.y + q.y, z), t * Vector3(b.x - q.x, b.y - q.y, z), t * Vector3(a.x - q.x, a.y - q.y, z), farbe)
		x += breit.call(c) + 1.3


func _fass(a: Vector3, b: Vector3, ton := Color.WHITE) -> void:
	var m := (a + b) * 0.5
	var r := minf(b.x - a.x, b.z - a.z) * 0.5
	var h := b.y - a.y
	var t := _ort(Vector3(m.x, a.y, m.z), _z.randf() * 3.0)
	var p := [Vector2(0, 0), Vector2(r * 0.82, 0), Vector2(r * 0.94, h * 0.22), Vector2(r * 0.99, h * 0.5), Vector2(r * 0.94, h * 0.78), Vector2(r * 0.82, h), Vector2(r * 0.74, h), Vector2(r * 0.72, h - 0.05), Vector2(0, h - 0.05)]
	_b.dreh("balken", p, 20, t, true, 0.0, Color(1.35, 1.25, 1.12) * ton)
	for y: float in [0.1, 0.33, 0.67, 0.9]:
		var q := r * (0.86 + 0.14 * sin(y * PI)) + 0.012
		_b.dreh("eisen", [Vector2(q - 0.03, h * y - 0.025), Vector2(q, h * y - 0.025), Vector2(q, h * y + 0.025), Vector2(q - 0.03, h * y + 0.025)], 20, t, true)


## Mehrere Fässer in einem länglichen Kasten
func _faesser(a: Vector3, b: Vector3) -> void:
	var g := b - a
	var lagen := 2 if g.y > 1.6 else 1
	var h := g.y / lagen
	var d := minf(minf(g.x, g.z), 1.0)
	var nx := maxi(1, roundi(g.x / d))
	var nz := maxi(1, roundi(g.z / d))
	for y in lagen:
		for x in nx:
			for z in nz:
				var p := a + Vector3(g.x * x / nx, h * y, g.z * z / nz)
				_fass(p, p + Vector3(g.x / nx, h, g.z / nz), Color.WHITE.lerp(Color(0.8, 0.74, 0.7), _z.randf()))


func _amphore(p: Vector3, r: float, h: float, ton := Color.WHITE) -> void:
	var t := _ort(p, _z.randf() * 3.0)
	_b.dreh("ton", [Vector2(0, 0), Vector2(r * 0.3, 0.0), Vector2(r * 0.72, h * 0.26), Vector2(r, h * 0.52), Vector2(r * 0.9, h * 0.68), Vector2(r * 0.36, h * 0.8), Vector2(r * 0.3, h * 0.93), Vector2(r * 0.44, h), Vector2(r * 0.3, h), Vector2(0, h * 0.95)], 12, t, true, 0.0, ton)
	for s: float in [-1.0, 1.0]:
		_b.stab("ton", Vector3(s * r * 0.34, h * 0.94, 0), Vector3(s * r * 0.8, h * 0.86, 0), r * 0.09, r * 0.09, 5, t, false, ton)
		_b.stab("ton", Vector3(s * r * 0.8, h * 0.87, 0), Vector3(s * r * 0.82, h * 0.66, 0), r * 0.09, r * 0.09, 5, t, false, ton)


## Amphoren dicht an dicht in einem Holzgestell, das den Kasten füllt
func _amphoren(a: Vector3, b: Vector3) -> void:
	var g := b - a
	var hoch := g.y > 1.5
	var h := g.y * (0.5 if hoch else 1.0)
	for lage_ in (2 if hoch else 1):
		var y := a.y + lage_ * h
		var nx := maxi(2, roundi(g.x / 0.42))
		var nz := maxi(2, roundi(g.z / 0.42))
		for x in nx:
			for z in nz:
				_amphore(Vector3(a.x + g.x * (x + 0.5) / nx, y, a.z + g.z * (z + 0.5) / nz), minf(g.x / nx, g.z / nz) * 0.46, h * 0.97, Color.WHITE.lerp(Color(1.12, 1.0, 0.85), _z.randf()))
		_q("holz", Vector3(a.x, y, a.z), Vector3(b.x, y + h * 0.42, b.z), 0.02)
	for x: float in [a.x, b.x - 0.08]:
		for z: float in [a.z, b.z - 0.08]:
			_b.kasten("balken", Vector3(x, a.y, z) - Vector3(0.006, 0, 0.006), Vector3(x + 0.086, b.y, z + 0.086), Transform3D.IDENTITY, 0.01)


## Steinsperre: niedriger Block mit Sockel und Abdeckung
func _sperre(a: Vector3, b: Vector3) -> void:
	var h := b.y
	_q("quader", Vector3(a.x + 0.06, a.y, a.z + 0.06), Vector3(b.x - 0.06, h - 0.1, b.z - 0.06))
	_q("travertin", a, Vector3(b.x, a.y + 0.24, b.z), 0.05)
	_q("travertin", Vector3(a.x, h - 0.16, a.z), b, 0.04)


func _tisch(a: Vector3, b: Vector3, id := "holz") -> void:
	_q(id, Vector3(a.x, b.y - 0.09, a.z), b, 0.015)
	var o := _lokal(a, b)
	var t: Transform3D = o["t"]
	var l: float = o["l"] * 0.5
	var w: float = o["w"] * 0.5
	_lq("balken", t, -l + 0.05, l - 0.05, o["h"] - 0.26, o["h"] - 0.09, -w + 0.05, w - 0.05)
	for x: float in [-1.0, 1.0]:  # geschlossene Wangen, damit sichtbar ist, was Kugeln fängt
		_lq("balken", t, x * (l - 0.1) - 0.05, x * (l - 0.1) + 0.05, 0, o["h"] - 0.09, -w + 0.04, w - 0.04, 0.01)
	_lq("dunkel", t, -l + 0.15, l - 0.15, 0, o["h"] - 0.2, -0.03, 0.03)


## Rad mit Speichen, Achse entlang der z-Achse von t
func _rad(t: Transform3D, r: float, breite := 0.1, id := "balken") -> void:
	var q := t * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 0))
	_b.dreh(id, [Vector2(r * 0.82, -breite * 0.5), Vector2(r * 0.97, -breite * 0.5), Vector2(r * 0.97, breite * 0.5), Vector2(r * 0.82, breite * 0.5), Vector2(r * 0.82, -breite * 0.5)], 18, q)
	_b.dreh("eisen", [Vector2(r * 0.96, -breite * 0.42), Vector2(r, -breite * 0.42), Vector2(r, breite * 0.42), Vector2(r * 0.96, breite * 0.42)], 18, q)
	_b.dreh(id, [Vector2(0, -breite * 0.9), Vector2(r * 0.17, -breite * 0.9), Vector2(r * 0.17, breite * 0.9), Vector2(0, breite * 0.9)], 8, q)
	for k in 8:
		var w := TAU * k / 8.0
		_b.stab(id, Vector3(cos(w), sin(w), 0) * r * 0.12, Vector3(cos(w), sin(w), 0) * r * 0.86, breite * 0.24, breite * 0.2, 5, t)


## Fels, der seinen Kasten fast ausfüllt: Würfel mit runden Kanten und unruhiger Oberfläche
func _fels(a: Vector3, b: Vector3, id := "fels", ton := Color.WHITE, n := 5) -> void:
	var m := (a + b) * 0.5
	var g := (b - a) * 0.5
	var p := func(e: Vector3) -> Vector3:
		var l := pow(pow(absf(e.x), 5.0) + pow(absf(e.y), 5.0) + pow(absf(e.z), 5.0), 0.2)
		var q := e / l
		var u := q * g
		var w := 0.97 + 0.045 * sin(u.x * 3.1 + m.x * 5.0 + u.y * 2.3) * cos(u.z * 2.7 + m.z * 3.0 - u.y * 3.7)
		return Vector3(m.x + u.x * w, maxf(a.y, m.y + u.y * (w if q.y < 0.0 else minf(1.0, w + 0.015))), m.z + u.z * w)
	for ax in 3:
		for s: float in [-1.0, 1.0]:
			if ax == 1 and s < 0.0:
				continue
			for i in n:
				for j in n:
					var e := func(x: int, y: int) -> Vector3:
						var v := Vector3.ZERO
						v[ax] = s
						v[(ax + 1) % 3] = 2.0 * x / n - 1.0
						v[(ax + 2) % 3] = 2.0 * y / n - 1.0
						return p.call(v)
					var c := ton * lerpf(0.9, 1.06, _z.randf())
					c.a = 1.0
					var q := [e.call(i, j), e.call(i, j + 1), e.call(i + 1, j + 1), e.call(i + 1, j)]
					if s < 0.0:
						q.reverse()
					_b.viereck(id, q[0], q[1], q[2], q[3], c)


## Wimpel- oder Lichterkette, die zwischen zwei Punkten durchhängt
func _kette(a: Vector3, b: Vector3, tief: float, n: int, lichter := false) -> void:
	var vor := a
	var toene := [Color("c9503a"), Color("f1e3c4"), Color("e2a63f"), Color("5f8f9a")]
	for k in range(1, n + 1):
		var u := float(k) / n
		var p := a.lerp(b, u) - Vector3(0, tief * 4.0 * u * (1.0 - u), 0)
		_b.stab("eisen", vor, p, 0.012, 0.012, 3)
		if lichter:
			_b.brocken("licht", (vor + p) * 0.5 - Vector3(0, 0.07, 0), Vector3(0.055, 0.075, 0.055))
		else:
			var x := (p - vor)
			var c: Color = toene[k % 4]
			var o := [vor + x * 0.12, vor + x * 0.88, vor + x * 0.5 - Vector3(0, 0.34, 0)]
			_b.dreieck("stoff", o[0], o[1], o[2], c)
		vor = p


## Haus für den Hintergrund. t: Mitte unten, Front nach +z
func _haus(t: Transform3D, l: float, w: float, h: float, wand := "putz", ton := Color.WHITE, leuchtet := 0.0, dach := true) -> void:
	_lq(wand, t, -l * 0.5, l * 0.5, 0, h, -w * 0.5, w * 0.5, 0.0, ton)
	var stock := maxi(1, int(h / 2.9))
	var n := maxi(1, int(l / 2.1))
	for y in stock:
		for k in n:
			var x := (k + 0.5) / n * l - l * 0.5
			var u := y * 2.9 + (0.9 if y else 0.0)
			var o := u + (1.45 if y else 2.1)
			var br := 0.42 if y else 0.55
			_lq("licht" if _z.randf() < leuchtet else "schwarz", t, x - br, x + br, u, o, w * 0.5 - 0.02, w * 0.5 + 0.03)
			_lq("travertin", t, x - br - 0.1, x + br + 0.1, o, o + 0.16, w * 0.5, w * 0.5 + 0.09)
			if y and _z.randf() < 0.5:
				for s: float in [-1.0, 1.0]:
					_lq("dunkels", t, x + s * (br + 0.2) - 0.19, x + s * (br + 0.2) + 0.19, u, o, w * 0.5, w * 0.5 + 0.06)
	_lq("travertin", t, -l * 0.5 - 0.15, l * 0.5 + 0.15, h, h + 0.2, -w * 0.5 - 0.15, w * 0.5 + 0.15, 0.03)
	if dach:
		var p := [Vector3(-l * 0.5 - 0.3, h + 0.2, w * 0.5 + 0.35), Vector3(l * 0.5 + 0.3, h + 0.2, w * 0.5 + 0.35), Vector3(l * 0.5 + 0.3, h + 0.2 + w * 0.2, 0), Vector3(-l * 0.5 - 0.3, h + 0.2 + w * 0.2, 0), Vector3(-l * 0.5 - 0.3, h + 0.2, -w * 0.5 - 0.35), Vector3(l * 0.5 + 0.3, h + 0.2, -w * 0.5 - 0.35)]
		for i in 6:
			p[i] = t * p[i]
		_b.viereck("dach", p[0], p[3], p[2], p[1])
		_b.viereck("dach", p[5], p[2], p[3], p[4])
		_b.dreieck(wand, p[0], p[4], p[3], ton)
		_b.dreieck(wand, p[1], p[2], p[5], ton)


## Bäume hinter der Karte sind gröber und werfen keinen Schatten. Die anderen werfen den Schatten eines gröberen Baums,
## denn die Sonne zeichnet jeden Schatten bis zu viermal.
func _baum(p: Vector3, f: Callable) -> void:
	var w := _b.lage * p
	var teil := int(w.x > 0.0) + 2 * int(w.z > 0.0)
	var weit := maxf(absf(w.x) - karte.halb_x, absf(w.z) - karte.halb_z) > 7.0
	_b.fern = ("fern@%d" if weit else "@%d") % teil
	f.call(weit)
	if not weit:
		_b.fern = "fern!%d" % teil
		f.call(true)
	_b.fern = ""


func _tanne(p: Vector3, h: float, ton := Color("4f7355"), schnee := 0.0) -> void:
	_baum(p, func(grob: bool) -> void: Gruen.tanne(_b, p, h, ton, schnee, _z, grob))


## Laubbaum mit hohem Stamm
func _laubbaum(p: Vector3, h: float, r: float, ton := Color("7c9a4c")) -> void:
	_baum(p, func(grob: bool) -> void: Gruen.laubbaum(_b, p, h, r, ton, _z, grob))


func _gras(p: Vector3, h := 0.26, ton_a := Color("9dbb58"), ton_b := Color("6f9445")) -> void:
	var vorher := _b.fern
	_b.fern = "@gras"
	Gruen.gras(_b, p, h * 1.15, ton_a.lerp(ton_b, _z.randf()), _z)
	_b.fern = vorher


## Hügel rundum: [[Abstand, Höhe, Farbe], …], je weiter, desto blasser
func _huegel(ringe: Array) -> void:
	for ring: Array in ringe:
		var n := 72
		var h := func(w: float) -> float: return ring[1] * (0.55 + 0.28 * sin(w * 5.0 + ring[0]) + 0.17 * sin(w * 13.0 + ring[0] * 2.0))
		for k in n:
			var w0 := TAU * k / n
			var w1 := TAU * (k + 1) / n
			var a := Vector3(cos(w0), 0, sin(w0)) * float(ring[0])
			var b := Vector3(cos(w1), 0, sin(w1)) * float(ring[0])
			_b.viereck("fern", a + Vector3(0, -1, 0), a * 1.12 + Vector3(0, h.call(w0), 0), b * 1.12 + Vector3(0, h.call(w1), 0), b + Vector3(0, -1, 0), Color(ring[2]))


func _banner(t: Transform3D, w: float, h: float, ton := Color("a8402c")) -> void:
	var p := [Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, 0, 0), Vector3(w * 0.5, -h, 0), Vector3(0, -h - w * 0.3, 0), Vector3(-w * 0.5, -h, 0)]
	for i in 5:
		p[i] = t * p[i]
	_b.viereck("stoff", p[0], p[1], p[2], p[4], ton)
	_b.dreieck("stoff", p[4], p[2], p[3], ton)
	_lq("gold", t, -w * 0.5 - 0.06, w * 0.5 + 0.06, -0.03, 0.03, -0.03, 0.03)
	_lq("gold", t, -w * 0.42, w * 0.42, -h * 0.86, -h * 0.8, 0.004, 0.012)


## Standbild in der Form einer Spielfigur
func _statue(p: Vector3, yaw: float, wer: String, ton := Color("d2cab8"), gross := 1.08) -> Node3D:
	var f := Figur.new(ton, false, false, wer, "", false)
	f.transform = _b.lage * _ort(p, yaw)
	f.scale = Vector3.ONE * gross
	add_child(f)
	return _backe(f)


## Fasst alle Teile einer reglosen Figur je Material zu einem Netz zusammen. Spart viele Zeichenaufrufe.
func _backe(f: Node3D, stoff: Material = null) -> Node3D:
	var werke := {}
	for n: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		if not n.is_visible() or not _sichtbar(n, f):
			continue
		var t := Transform3D.IDENTITY
		var k: Node = n
		while k != f:
			t = (k as Node3D).transform * t if k is Node3D else t
			k = k.get_parent()
		for s in n.mesh.get_surface_count():
			var m: Material = stoff if stoff else (n.material_override if n.material_override else n.get_active_material(s))
			if not werke.has(m):
				werke[m] = SurfaceTool.new()
			(werke[m] as SurfaceTool).append_from(n.mesh, s, t)
	var aus := Node3D.new()
	aus.transform = f.transform
	for m: Material in werke:
		var q := MeshInstance3D.new()
		q.mesh = (werke[m] as SurfaceTool).commit()
		q.material_override = m
		aus.add_child(q)
	remove_child(f)
	f.free()
	add_child(aus)
	return aus


static func _sichtbar(n: Node3D, bis_: Node3D) -> bool:
	var k: Node = n
	while k != bis_:
		if k is Node3D and not (k as Node3D).visible:
			return false
		k = k.get_parent()
	return true


## Kasten als Karren: Räder an den Langseiten, Aufbau füllt den Rest. plane: gewölbtes Verdeck
func _karren(a: Vector3, b: Vector3, plane := false, ladung := "", ton := Color("efe3c8")) -> void:
	var o := _lokal(a, b)
	var t: Transform3D = o["t"]
	var l: float = o["l"] * 0.5
	var w: float = o["w"] * 0.5
	var h: float = o["h"]
	var boden := minf(0.72, h * 0.42)
	_lq("schwarz", t, -l + 0.12, l - 0.12, 0.03, boden - 0.1, -w + 0.2, w - 0.2)
	_lq("dunkel", t, -l, l, boden - 0.12, boden, -w + 0.06, w - 0.06, 0.02)
	var r := boden * 0.78
	for x: float in ([-0.62, 0.62] if l > 1.1 else [0.0]):
		for s: float in [-1.0, 1.0]:
			_rad(t * Transform3D(Basis.IDENTITY, Vector3(x * l, r, s * (w - 0.05))), r, 0.1)
	if plane:
		var rand := boden + 0.5
		_lq("holz", t, -l, l, boden, rand, -w + 0.04, w - 0.04, 0.015)
		var vor := Vector2(-w, rand)
		for k in range(1, 9):  # Verdeck
			var u := PI * k / 8.0
			var q := Vector2(-cos(u) * w, rand + pow(sin(u), 0.55) * (h - rand))
			_b.viereck("stoff", t * Vector3(-l, vor.y, vor.x), t * Vector3(l, vor.y, vor.x), t * Vector3(l, q.y, q.x), t * Vector3(-l, q.y, q.x), ton)
			for s: float in [-1.0, 1.0]:
				var d := [t * Vector3(s * (l - 0.02), rand, 0), t * Vector3(s * (l - 0.02), vor.y, vor.x), t * Vector3(s * (l - 0.02), q.y, q.x)]
				if s > 0:
					d.reverse()
				_b.dreieck("stoff", d[0], d[1], d[2], ton.darkened(0.12))
			vor = q
	else:
		var d := h - 0.1 if ladung else h
		for s: float in [-1.0, 1.0]:
			_lq("holz", t, -l, l, boden, d, s * (w - 0.08) - 0.04, s * (w - 0.08) + 0.04, 0.012)
			_lq("holzs", t, s * (l - 0.04) - 0.04, s * (l - 0.04) + 0.04, boden, d, -w + 0.12, w - 0.12, 0.012)
			for x: float in [-0.7, 0.0, 0.7]:
				_lq("balken", t, x * l - 0.05, x * l + 0.05, boden - 0.1, d + 0.03, s * (w - 0.03) - 0.03, s * (w - 0.03) + 0.03)
		if ladung == "heu":
			_heu(t * Transform3D(Basis.IDENTITY, Vector3(0, boden, 0)), l - 0.08, w - 0.12, h - boden)
		elif ladung == "obst":
			_lq("dunkel", t, -l + 0.08, l - 0.08, boden, h - 0.22, -w + 0.12, w - 0.12)
			for k in int(l * w * 60.0):
				var c: Color = [Color("d9622f"), Color("e0a13a"), Color("b7402f"), Color("8fae4a")][int(k / 9.0) % 4]
				_b.brocken("farbe", t * Vector3(_z.randf_range(-l + 0.18, l - 0.18), h - 0.17 + _z.randf_range(0, 0.07), _z.randf_range(-w + 0.22, w - 0.22)), Vector3.ONE * 0.095, Transform3D.IDENTITY, 0, c)
		else:
			_lq("dunkel", t, -l + 0.08, l - 0.08, boden, h - 0.06, -w + 0.12, w - 0.12)


## Heuhaufen mit abstehenden Halmen
func _heu(t: Transform3D, l: float, w: float, h: float) -> void:
	var g := Color("dcb75c")
	_lq("farbe", t, -l, l, 0, h - 0.03, -w, w, 0.12, g)
	for k in int((l * w + (l + w) * h) * 34.0):
		var ax := _z.randi() % 3
		var p := Vector3(_z.randf_range(-l, l), _z.randf_range(0.04, h - 0.04), _z.randf_range(-w, w))
		if ax == 0:
			p.x = signf(p.x) * (l - 0.02)
		elif ax == 1:
			p.y = h - 0.05
		else:
			p.z = signf(p.z) * (w - 0.02)
		var n := Vector3(signf(p.x) if ax == 0 else 0.0, 1.0 if ax == 1 else 0.0, signf(p.z) if ax == 2 else 0.0)
		var r := Vector3(_z.randf_range(-1, 1), _z.randf_range(-1, 1), _z.randf_range(-1, 1))
		r = (r - n * r.dot(n)).normalized()
		var q := n.cross(r) * 0.014
		var c := g.lerp(Color("b58c38") if _z.randf() < 0.5 else Color("f0d587"), _z.randf())
		_b.dreieck("stoff", t * (p - q), t * (p + r * 0.17 + n * 0.055), t * (p + q), c)
		_b.dreieck("stoff", t * (p + q), t * (p + r * 0.17 + n * 0.055), t * (p - q), c)


# ---------- Kästen, die auf mehreren Karten vorkommen ----------

func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	var m := (a + b) * 0.5
	match art:
		"crate", "kiste":
			_kiste(a, b, Color.WHITE.lerp(Color(0.85, 0.8, 0.75), _z.randf()))
		"cont":
			_stapel(a, b, i)
		"contside":
			_q("dunkel", a, b, 0.01)
			var o := _lokal(a, b)
			for k in 5:
				var x: float = lerpf(-o["l"] * 0.5 + 0.08, o["l"] * 0.5 - 0.08, k / 4.0)
				_lq("balken", o["t"], x - 0.07, x + 0.07, 0, o["h"] - 0.003, -o["w"] * 0.5 - 0.02, o["w"] * 0.5 + 0.02, 0.01)
		"controof":
			_q("dunkel", a, b, 0.01)
			_platte("balken", a, b, a.y + 0.02, b.y - 0.02, 0.03)
		"barrel", "fass":
			_fass(a, b)
		"faesser", "fass3":
			_faesser(a, b)
		"amphoren":
			_amphoren(a, b)
		"barrier":
			_sperre(a, b)
		"desk", "table":
			_tisch(a, b)
		"pallet":  # Bretterstapel
			var n := 5
			for k in n:
				var y := lerpf(a.y, b.y, float(k) / n)
				var e := lerpf(a.y, b.y, float(k + 1) / n)
				_q("holz", Vector3(a.x, e - 0.07, a.z), Vector3(b.x, e, b.z), 0.012)
				_q("balken", Vector3(a.x + 0.05, y, a.z + 0.05), Vector3(b.x - 0.05, e - 0.07, b.z - 0.05))
		"podium", "podest", "loge", "kultsockel", "terrasse":
			_q("travertin", a, b - Vector3(0, 0.02, 0))
			_platte("marmor", a, b, b.y - 0.1, b.y, 0.025)
		"saeule":
			_saeule(m.x, m.z, a.y, b.y - a.y, (b.x - a.x) * 0.42)
		"bankm":
			_q("marmor", Vector3(a.x, b.y - 0.13, a.z), b, 0.025)
			_q("travertin", Vector3(a.x + 0.06, a.y, a.z + 0.06), Vector3(b.x - 0.06, b.y - 0.13, b.z - 0.06))
			_q("marmor", a, Vector3(b.x, a.y + 0.1, b.z), 0.02)
		_:
			_q("travertin", a, b)


# ---------- Boden, Wasser, Licht, Wetter ----------

func _boden(g: Dictionary) -> void:
	if g.get("ohne", false):
		return
	var m := MeshInstance3D.new()
	m.name = "Boden"
	var p := PlaneMesh.new()
	p.size = g.get("flaeche", Vector2(560, 560))
	m.mesh = p
	m.position.y = g.get("tiefe", 0.0)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://grafik/boden.gdshader")
	var o: Array = [["platten", 10.2, 1.0], ["schnee", 2.6, 0.8], ["laub", 3.0, 1.0], ["sand", 4.5, 1.0], ["marmor", 2.2, 1.0], ["strasse", 2.6, 1.0]][g.get("art", 0)]
	_bild(sm, o[0], o[1], o[2])
	for k: String in g:
		sm.set_shader_parameter(k, Color(g[k]) if g[k] is String else g[k])
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _wasser(netz: Mesh, ort: Vector3, g := {}) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = netz
	m.position = ort
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://grafik/wasser.gdshader")
	for k: String in g:
		sm.set_shader_parameter(k, Color(g[k]) if g[k] is String else g[k])
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## Schneeflocken, Blätter oder Staub, die um das Spielfeld schweben
func _flocken(farbe: String, groesse: float, menge: int, fall: float, hoch := 7.0) -> void:
	var p := GPUParticles3D.new()
	p.amount = menge
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-30, -2, -24), Vector3(60, 16, 48))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(karte.halb_x + 2, hoch * 0.5, karte.halb_z + 2)
	m.direction = Vector3(0.4, -1, 0.15)
	m.spread = 25.0
	m.initial_velocity_min = fall * 0.6
	m.initial_velocity_max = fall * 1.2
	m.gravity = Vector3.ZERO
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.scale_min = 0.6
	m.scale_max = 1.4
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.35
	m.turbulence_noise_scale = 3.0
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(groesse, groesse)
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(farbe)
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # ohne Tiefe, sonst bekommt jede Flocke eine Tuschelinie
	var g := GradientTexture2D.new()
	g.width = 16
	g.height = 16
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var v := Gradient.new()
	v.set_color(0, Color.WHITE)
	v.set_color(1, Color(1, 1, 1, 0))
	g.gradient = v
	s.albedo_texture = g
	q.material = s
	p.draw_pass_1 = q
	p.position.y = hoch * 0.5 + 1.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


func _lampe(p: Vector3, farbe := "ffb060", weit := 6.0, kraft := 1.2, flackert := false) -> void:
	var l := OmniLight3D.new()
	l.position = _b.lage * p
	l.light_color = Color(farbe)
	l.omni_range = weit
	l.light_energy = kraft
	l.set_meta("kraft", kraft)
	l.omni_attenuation = 1.3
	add_child(l)
	_lampen.append(l)
	if flackert:
		_feuer.append(l)


func _process(dt: float) -> void:
	_t += dt
	if _fahrende:
		_fahre(film if film >= 0.0 else karte.zeit)
	for i in _feuer.size():
		_feuer[i].light_energy = float(_feuer[i].get_meta("kraft")) * (1.0 + sin(_t * 13.0 + i * 2.0) * 0.11 + sin(_t * 7.3 + i) * 0.13)
	for d: Array in _dreht:
		(d[0] as Node3D).rotate_object_local(Vector3.BACK, float(d[1]) * dt)


## Mittlere Farben einzelner Kastenarten, wenn die Schätzung in Lichtraum nicht passt
func _toene() -> Dictionary:
	return {}


func _bodenton() -> Color:
	var g := _grund()
	var c := Color(g.get("platte", "dbc4ab")).srgb_to_linear()
	return c.lerp(Color(g.get("fleck", "99b05e")).srgb_to_linear(), 0.4 if g.get("art", 0) in [2, 4] else 0.0) * 0.9


## Sonne, Himmel und Farbstimmung. s überschreibt die Werte des Forums.
func _licht(s: Dictionary) -> void:
	var w: Callable = func(k: String, sonst: Variant) -> Variant: return s.get(k, sonst)
	var sonne := DirectionalLight3D.new()
	sonne.rotation = Vector3(deg_to_rad(w.call("hoch", -44.0)), deg_to_rad(w.call("seite", -38.0)), 0)
	sonne.light_color = Color(w.call("sonne", "ffe6bd"))
	sonne.light_energy = w.call("kraft", 1.55) * (1.0 if s.has("innen") or s.has("nacht") else SONNE)
	sonne.shadow_enabled = true
	sonne.visible = sonne.light_energy > 0.0  # ganz ohne Fenster spart das alle Sonnenschatten
	sonne.shadow_bias = 0.04
	sonne.shadow_normal_bias = 2.0
	sonne.directional_shadow_split_2 = 0.24
	sonne.directional_shadow_split_3 = 0.52
	add_child(sonne)
	_sonne = sonne
	var n := FastNoiseLite.new()
	n.seed = 4
	n.frequency = 0.008
	n.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = n
	tex.seamless = true
	tex.width = 512
	tex.height = 512
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://grafik/himmel.gdshader")
	sm.set_shader_parameter("wolken", tex)
	for k: String in ["oben", "mitte", "rand", "grund", "wolke"]:
		if s.has(k):
			sm.set_shader_parameter(k, Color(s[k]))
	var foto: String = "nacht" if s.has("nacht") else w.call("himmel", "tag")
	sm.set_shader_parameter("foto", load("res://grafik/himmel/%s.webp" % foto))
	sm.set_shader_parameter("foto_hell", 1.35 if foto != "nacht" else 1.0)
	sm.set_shader_parameter("foto_ton", Color(w.call("himmelston", "ffffff")))
	sm.set_shader_parameter("nacht", w.call("nacht", 0.0))
	sm.set_shader_parameter("dicht", w.call("wolken", 0.62))
	var himmel := Sky.new()
	himmel.sky_material = sm
	himmel.radiance_size = Sky.RADIANCE_SIZE_128
	himmel.process_mode = Sky.PROCESS_MODE_QUALITY
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = himmel
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if not s.has("innen") else Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_energy = w.call("umlicht", 1.0)
	e.ambient_light_sky_contribution = 0.85
	e.ambient_light_color = Color(w.call("innen", "e8d8c8"))
	if s.has("innen"):
		e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = w.call("belichtung", 1.02) * (1.0 if s.has("innen") or s.has("nacht") else BLENDE)
	e.ssao_radius = 0.7  # nur die kleinen Ecken, das Große rechnet Lichtraum
	e.ssao_intensity = 1.5
	e.ssao_power = 1.3
	e.ssil_radius = 3.0
	e.ssil_intensity = 0.8
	e.ssr_fade_in = 0.15
	e.ssr_fade_out = 2.0
	e.volumetric_fog_density = w.call("dunst", 0.006)
	e.volumetric_fog_albedo = Color(w.call("sonne", "ffe6bd"))
	e.volumetric_fog_anisotropy = 0.65
	e.volumetric_fog_length = 60.0
	e.volumetric_fog_ambient_inject = 0.0
	e.volumetric_fog_sky_affect = 0.0
	e.glow_intensity = w.call("schein", 0.35)
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.15
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(w.call("nebel", "dfd9c2"))
	e.fog_depth_begin = w.call("nebel_ab", 45.0)
	e.fog_depth_end = w.call("nebel_bis", 330.0)
	e.fog_depth_curve = 1.0
	e.fog_density = w.call("nebel_dicht", 0.55)
	e.fog_sky_affect = w.call("nebel_himmel", 0.0)
	e.adjustment_enabled = true
	e.adjustment_saturation = w.call("satt", 1.12) * 0.9
	e.adjustment_contrast = 1.1
	_umwelt = e
	_grundwerte = [e.tonemap_exposure, e.adjustment_saturation]
	for k in 2:  # Tuschelinien: einmal für die Welt, einmal ruhiger für die Figuren
		var q := MeshInstance3D.new()
		var netz := QuadMesh.new()
		q.mesh = netz
		q.extra_cull_margin = 16000.0
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.material_override = ShaderMaterial.new()
		q.material_override.shader = load("res://grafik/tusche%s.gdshader" % ("_figur" if k else ""))
		q.material_override.render_priority = -100 + k  # vor allem Durchsichtigen
		add_child(q)
		q.name = "Tusche%d" % k
		_tusche.append(q)
	_karten.append(weakref(self))
	_stil()
	var lin := func(k: String, sonst: String) -> Color: return Color(w.call(k, sonst)).srgb_to_linear()
	var um: float = w.call("umlicht", 1.0)
	_lichtwerte = {"sonne": sonne.basis.z, "sonnenfarbe": sonne.light_color.srgb_to_linear() * sonne.light_energy, "umlicht": um, "toene": _toene(),
		"oben": lin.call("oben", "5c99cc"), "mitte": lin.call("mitte", "a8d1db"), "rand": lin.call("rand", "f7e6c2"), "grund": _bodenton()}
	var u := WorldEnvironment.new()
	u.environment = e
	add_child(u)


var _grundwerte := []
var _tusche: Array[MeshInstance3D] = []


## Belichtung, Farben und Linien des gewählten Looks
func _stil() -> void:
	var e := _umwelt
	var gez := Guete.look == 1
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC if gez else Environment.TONE_MAPPER_AGX
	e.tonemap_white = 5.0 if gez else 16.29
	e.tonemap_exposure = _grundwerte[0] * (0.66 if gez else 0.72)
	e.adjustment_saturation = _grundwerte[1] * (1.3 if gez else 1.0)
	e.adjustment_contrast = 1.12 if gez else 1.1
	e.ssao_intensity = 1.5 if gez else 2.4
	e.ssao_radius = 0.7 if gez else 1.0
	for q in _tusche:
		q.visible = gez
