class_name Figurenhalle
extends Neubild
## Der Raum der Figurenwahl: eine alte Wand mit fünf Nischen, davor die Sockel. Sie hat ihr eigenes Licht von vorn,
## deshalb sehen die Figuren immer gleich aus, egal welche Karte gerade geladen ist.

const Bruchpflaster := preload("res://grafik/bruchpflaster.gd")
const ABSTAND := 1.4
const SOCKEL := 0.52
const WAND := Color("b48d74")
const WAND_UNTEN := Color("94705f")
const NISCHE := Color("7d625a")
const NISCHE_TIEF := Color("5d4a4d")
const VORN := -0.5  # hier steht die Vorderseite der Wand
const HOCH := 2.72  # Scheitel der Nischen
const HALB := 0.47
const VOR := 0.75  # so weit tritt die gewählte Figur samt Sockel vor
const VOR_ANGESCHAUT := 0.22  # und eine, auf die man zeigt
const BLICK := 34.0  # Öffnung der Kamera in Grad

var _strahl := SpotLight3D.new()
var _sockel_teile: Array[Node3D] = []
var _vor: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]


func _init() -> void:
	var k := Karte.new()
	k.id = "figurenhalle"
	super(k)
	_strahl.position = Vector3(0, 4.4, 3.6)
	_strahl.light_color = Color("ffe3b0")
	_strahl.light_energy = 1.4
	_strahl.spot_range = 8.0
	_strahl.spot_angle = 13.0
	_strahl.spot_angle_attenuation = 0.7
	_strahl.spot_attenuation = 0.4
	add_child(_strahl)


## Ihr Himmel gilt nur über die Kamera (umwelt). Hinge er in der Welt, bekäme ihn nach dem ersten Kartenwechsel jede Karte:
## Bei mehreren gewinnt der, der am längsten im Baum ist, und die Halle bleibt immer dort.
func _licht(s: Dictionary) -> void:
	super(s)
	for u in find_children("*", "WorldEnvironment", false, false):
		u.free()


## Umgebungslicht und Sonne gelten erst, wenn die Halle zu sehen ist
func _enter_tree() -> void:
	pass


func umwelt() -> Environment:
	return _umwelt


func zeige(an: bool) -> void:
	visible = an
	process_mode = Node.PROCESS_MODE_INHERIT if an else Node.PROCESS_MODE_DISABLED
	if an:
		_vor.fill(0.0)
		stelle_laub(Guete.wert("flaechen"))
		Guete.karte(_sonne, _umwelt)


static func platz(nr: int) -> Vector3:
	return Vector3((nr - 2) * ABSTAND, SOCKEL, 0)


## So weit steht die Kamera weg. Auf schmalen Bildschirmen weiter, damit alle fünf ins Bild passen.
static func abstand(bild: Vector2) -> float:
	return maxf(6.2, 3.5 / (tan(deg_to_rad(BLICK * 0.5)) * bild.x / bild.y))


## So viele Bildpunkte stehen die Figuren im Bild auseinander
static func spalte(bild: Vector2) -> float:
	return ABSTAND * bild.y * 0.5 / (tan(deg_to_rad(BLICK * 0.5)) * abstand(bild))


## Wo die Figur gerade steht. Sie tritt auf die Kamera zu, sonst liefen die äußeren aus dem Bild.
func stand(nr: int) -> Vector3:
	return platz(nr) * Vector3(1.0 - _vor[nr] / 6.3, 1, 1) + Vector3(0, 0, _vor[nr])


## Lässt die gewählte Figur vortreten und die übrigen zurück. angeschaut: auf die zeigt man gerade, sonst -1
func ruecke(gewaehlt: int, angeschaut: int, dt: float) -> void:
	for i in _vor.size():
		_vor[i] = lerpf(_vor[i], VOR if i == gewaehlt else VOR_ANGESCHAUT if i == angeschaut else 0.0, 1.0 - exp(-dt * 7.0))
		_sockel_teile[i].position = stand(i) - platz(i)


## Rückt das Licht zur gewählten Figur
func beleuchte(nr: int, dt: float) -> void:
	_strahl.position.x = lerpf(_strahl.position.x, stand(nr).x, minf(1.0, dt * 7.0))
	_strahl.look_at(to_global(Vector3(_strahl.position.x, 1.45, _vor[nr])))


func _grund() -> Dictionary:
	return {}


func _stimmung() -> Dictionary:
	return {"hoch": -36.0, "seite": -34.0, "kraft": 0.8, "sonne": "ffe6c0", "schatten": "b3aede", "umlicht": 0.6}


func _umgebung() -> void:
	pass


func _gelaende() -> void:
	var loecher := []
	for i in 5:
		loecher.append([platz(i).x, HALB * 2.0, 0.0, HOCH, HALB, "tor"])
	var dick := 0.3
	f.lage = Transform3D(Basis.IDENTITY, Vector3(0, 0, VORN - dick * 0.5))
	_lochwand(-9.0, 9.0, 0.0, 4.6, dick, loecher, WAND_UNTEN, WAND, NISCHE)
	for l: Array in loecher:
		_steinbogen(l, 0.0, dick, 0.2)
	f.lage = Transform3D.IDENTITY
	for i in 5:
		_nische(platz(i).x, VORN - dick)
	for s: float in [-1.0, 1.0]:  # Wandpfeiler außen
		_mauerwerk(Vector3(s * 4.05 - 0.3, 0, VORN - 0.1), Vector3(s * 4.05 + 0.3, 4.4, VORN + 0.3), 0, 0.42, 0.17, 0.5)
	_mauerwerk(Vector3(-9, 3.32, VORN - 0.1), Vector3(9, 3.62, VORN + 0.16), 0, 0.3, 0.1, 0.8)  # Gesims
	for i in 5:
		_sockel(platz(i))
	f.lage = Transform3D(Basis.IDENTITY, Vector3(0, 0, VORN))
	_ranke([Vector3(-3.68, 0.05, 0), Vector3(-3.62, 1.6, 0), Vector3(-3.7, 3.3, 0)], 0.16, EFEU)
	_ranke([Vector3(3.62, 3.7, 0.12), Vector3(3.68, 2.6, 0), Vector3(3.6, 1.3, 0)], 0.17, EFEU, 8.0, false)
	_ranke([Vector3(-3.6, 3.25, 0.1), Vector3(-2.1, 3.2, 0.12), Vector3(-1.2, 3.28, 0.1)], 0.14, EFEU, 6.0, false)
	_ranke([Vector3(0.75, 3.62, 0.1), Vector3(0.7, 2.95, 0.03), Vector3(0.72, 2.3, 0)], 0.1, EFEU, 7.0, false)
	f.lage = Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:
		_busch(Vector3(s * 3.55, 0, 0.05), 0.36)
	var p := Bruchpflaster.new(f)
	p.erde = Color("6f6248")
	p.waechst = func(_o: Vector3) -> bool: return true
	p.farbe = func(_o: Vector2) -> Color: return Color("a48f80").lerp(Color("cbb59c"), f.z(0.0, 1.0)).darkened(f.z(0.0, 0.1))
	p.lege(Vector2(-9, VORN - 1.0), Vector2(9, 5.0))


## Halbrunde Nische mit gewölbter Decke, hinten am dunkelsten, damit der helle Marmor sich abhebt
func _nische(x: float, z: float) -> void:
	var n := 10
	var fuss := HOCH - HALB
	var ort := func(i: int, hoch: float) -> Array:  # hoch < 0: Wölbung, Winkel in -hoch
		var w := PI * i / n
		var flach := cos(-hoch) if hoch < 0.0 else 1.0
		var v := Vector3(cos(w) * flach, sin(-hoch) if hoch < 0.0 else 0.0, -sin(w) * flach)
		return [Vector3(x, fuss if hoch < 0.0 else hoch, z) + v * HALB, -v, NISCHE.lerp(NISCHE_TIEF, sin(w))]
	var reihen := [0.0, 0.8, 1.6, fuss, -PI / 8, -PI / 4, -PI * 3 / 8, -PI / 2]
	for r in reihen.size() - 1:
		for i in n:
			var a: Array = ort.call(i, reihen[r])
			var b: Array = ort.call(i + 1, reihen[r])
			var c: Array = ort.call(i + 1, reihen[r + 1])
			var d: Array = ort.call(i, reihen[r + 1])
			f.tri("matt", a[0], b[0], c[0], a[1], b[1], c[1], a[2], b[2], c[2])
			if r < reihen.size() - 2:
				f.tri("matt", a[0], c[0], d[0], a[1], c[1], d[1], a[2], c[2], d[2])


## Runder Sockel aus drei behauenen Trommeln, ein eigenes Teil, weil er mit der Figur vortritt
func _sockel(o: Vector3) -> void:
	var g := Form.new()
	g.lage = Transform3D(Basis(Vector3.UP, o.x * 1.7), Vector3(o.x, 0, o.z))
	var profil := [Vector2(0.5, 0), Vector2(0.5, 0.09), Vector2(0.47, 0.12), Vector2(0.4, 0.15), Vector2(0.4, 0.38), Vector2(0.45, 0.42), Vector2(0.47, 0.44), Vector2(0.47, 0.5), Vector2(0.45, SOCKEL), Vector2(0.0, SOCKEL)]
	var dunkel := Color("a3958a")
	var hell := Color("cfc2b2")
	g.dreh("matt", profil, 20, [dunkel, hell, hell, dunkel, dunkel, hell, hell, hell, hell, hell])
	var m := MeshInstance3D.new()
	m.mesh = g.netze()["matt"]
	m.material_override = werk("matt")
	add_child(m)
	_sockel_teile.append(m)
