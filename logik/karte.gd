class_name Karte
extends RefCounted
## Geometrie einer Karte ohne Grafik: Kollision und Schüsse.
## Kollision der Spieler nutzt immer die Kästen. Schüsse nutzen die sichtbare Form (Säule, Dach).

enum { KASTEN, ZYLINDER_Y, ZYLINDER_Z, DACH_Z }

const DATEI := "res://daten/karten.json"

var id: String
var name: String
var halb_x: float
var halb_z: float
var starts: Array
var arten: PackedStringArray = []
var von: PackedVector3Array = []
var bis: PackedVector3Array = []
## Schräge Kästen: Winkel um y im Bogenmaß, 0 = gerade. von und bis umschließen den gedrehten Kasten,
## kern_von und kern_bis sind seine Ecken vor der Drehung um die eigene Mitte.
var winkel: PackedFloat32Array = []
var kern_von: PackedVector3Array = []
var kern_bis: PackedVector3Array = []
var schraeg := false
## Kästen, die Spieler aufhalten: alle bis zu diesem Index. Danach folgt Deko, die nur Kugeln fängt.
var fest := 0
var _form: PackedInt32Array = []
## Wasser: Zonen mit Tempo-Faktor f. toedlich: Wer hineinfällt, ertrinkt.
var wasser: Array = []
var toedlich := false
## Fahrende Einheiten (Flöße): [erster Kasten, letzter Kasten, Mitte bei Zeit 0, Tempo entlang x]. Sie laufen im Kreis:
## Wer am einen Ende verschwindet, kommt am anderen wieder herein.
var einheiten: Array[Array] = []
var periode := 0.0
var zeit := 0.0
var _tempo_x: PackedFloat32Array = []  # je Kasten, 0 = steht
var _x_von: PackedFloat32Array = []
var _x_bis: PackedFloat32Array = []
var dampf: Array[Vector3] = []
var rauch_weit := 3.5  # Radius der Rauchgranate, wächst mit der Karte
var ortung := 40.0  # nach so vielen Sekunden sieht jeder, wo der andere ist
var dach_ab := 2.35  # wer länger so hoch steht, wird geortet
## Wo eine Flagge stehen kann, leer = nirgends
var flaggen: Array[Vector3] = []
var flaggen_wege: Array[Vector2] = []  # Laufmeter: vom fernsten Start, von fast überall
var flaggen_groesse: PackedFloat32Array = []  # unter Decken steht eine kleinere, 1 = volle Höhe
var _flagge_ab := -1  # erster der beiden Kästen der Flagge
## Standbilder, die bei einem Treffer zerspringen (Kasten-Nummern)
var attrappen: PackedInt32Array = []
var _ganz := {}  # Lage der zersprungenen


static var _daten := {}


static func _lies() -> Dictionary:
	if _daten.is_empty():
		_daten = JSON.parse_string(FileAccess.get_file_as_string(DATEI))["karten"]
	return _daten


## Kennungen aller spielbaren Karten, immer in derselben Reihenfolge: Über das Netz geht nur der Platz in dieser Liste
static func alle() -> Array:
	return _lies().keys().filter(func(id: String) -> bool: return not _lies()[id].get("nurBild", false))


## Karten, die man im Spiel wählen und ziehen kann. Die anderen ruhen („ruht“ in karten.json), bis sie überarbeitet sind.
## Mit älteren Versionen zusammen kann eine ruhende Karte noch drankommen.
static func angebot() -> Array:
	return alle().filter(func(id: String) -> bool: return not _lies()[id].get("ruht", false))


static func name_von(karten_id: String) -> String:
	return _lies()[karten_id]["name"]


static func lade(karten_id: String) -> Karte:
	var d: Dictionary = _lies()[karten_id]
	var k := Karte.new()
	k.id = karten_id
	k.name = d["name"]
	k.halb_x = d["halbeBreite"]
	k.halb_z = d["halbeTiefe"]
	k.rauch_weit = clampf(sqrt(4.0 * k.halb_x * k.halb_z) * Werte.RAUCH_ANTEIL, Werte.RAUCH_WEIT[0], Werte.RAUCH_WEIT[1])
	k.wasser = d.get("wasser", [])
	k.toedlich = d.get("wasserToedlich", false)
	for q: Array in d.get("dampfQuellen", []):
		k.dampf.append(Vector3(q[0], q[1], q[2]))
	k.ortung = d["ortungNachSekunden"]
	k.dach_ab = d["dachOrtungAbMeter"]
	for q: Array in d.get("flaggen", []):
		k.flaggen.append(Vector3(q[0], q[2], q[1]))
		k.flaggen_wege.append(Vector2(q[3], q[4]))
	k.starts = [d["starts"]["A"], d["starts"]["B"]]
	for b: Array in d["kaesten"]:
		k._dazu(b[6], Vector3(b[0], b[2], b[4]), Vector3(b[1], b[3], b[5]), deg_to_rad(b[7]) if b.size() > 7 else 0.0)
	if d.has("fahrt"):
		k._lade_fahrt(d["fahrt"])
	k.fest = k.arten.size()
	for i in k.fest:
		if k.arten[i] == "attrappe":
			k.attrappen.append(i)
	for i in k.fest:
		if k.arten[i] == "sockelS":  # das Standbild auf dem Sockel ist sichtbar, also fängt es Kugeln
			var m := (k.von[i] + k.bis[i]) * 0.5
			var oben := k.bis[i].y
			k._dazu("standbild", Vector3(m.x - 0.3, oben, m.z - 0.3), Vector3(m.x + 0.3, oben + 2.0, m.z + 0.3))
	if karten_id == "schiff":  # der spitze Bug vor dem Rumpf, in drei Stufen
		for q: Array in [[13.0, 13.9, 2.9, 3.9], [13.9, 14.9, 1.8, 4.1], [14.9, 15.7, 0.7, 4.3]]:
			for s: float in [1.0, -1.0]:
				var a := Vector3(q[0] * s, 0.5, (-6.2 - q[2]) * s)
				var b := Vector3(q[1] * s, q[3], (-6.2 + q[2]) * s)
				k._dazu("bug", a.min(b), a.max(b))
	for f in k.flaggen:
		k.flaggen_groesse.append(clampf((float(k.strahl(f + Vector3(0, 0.05, 0), Vector3.UP, 6.0)["t"]) - 0.05) / Werte.FLAGGE_HOCH, 0.4, 1.0))
	return k


## Steinhaufen und Mast halten auf wie alles andere. INF nimmt die Flagge weg.
func stelle_flagge(p: Vector3, gross := 1.0) -> void:
	if _flagge_ab < 0:
		if not p.is_finite():
			return
		_flagge_ab = fest
		for art: String in ["flaggenstein", "flaggenmast"]:  # vor der Deko, denn sie halten auch Spieler auf
			arten.insert(fest, art)
			von.insert(fest, Vector3.ZERO)
			bis.insert(fest, Vector3.ZERO)
			kern_von.insert(fest, Vector3.ZERO)
			kern_bis.insert(fest, Vector3.ZERO)
			winkel.insert(fest, 0.0)
			_form.insert(fest, ZYLINDER_Y)
			fest += 1
	var masse := [Werte.FLAGGE_STEIN, Werte.FLAGGE_MAST]
	for i in 2:
		var g := Vector3(masse[i][0], 0, masse[i][0]) * gross
		var a := p - g if p.is_finite() else Vector3(0, -90, 0)
		von[_flagge_ab + i] = a
		bis[_flagge_ab + i] = p + g + Vector3(0, masse[i][1] * gross, 0) if p.is_finite() else a + Vector3(0.1, 0.1, 0.1)


## Zwei Ketten: eine wie in der Datei, dieselbe um die Kartenmitte gedreht in die andere Richtung
func _lade_fahrt(f: Dictionary) -> void:
	periode = f["periode"]
	_tempo_x.resize(arten.size())
	_x_von.resize(arten.size())
	_x_bis.resize(arten.size())
	for s: float in [1.0, -1.0]:
		for teile: Array in f["einheiten"]:
			var ab := arten.size()
			var links := INF
			var rechts := -INF
			for b: Array in teile:
				var p := Vector3(b[0] * s, b[2], b[4] * s)
				var q := Vector3(b[1] * s, b[3], b[5] * s)
				_dazu(b[6], p.min(q), p.max(q))
				_tempo_x.append(s * float(f["meterProSekunde"]))
				_x_von.append(von[-1].x)
				_x_bis.append(bis[-1].x)
				links = minf(links, von[-1].x)
				rechts = maxf(rechts, bis[-1].x)
			einheiten.append([ab, arten.size() - 1, (links + rechts) * 0.5, s * float(f["meterProSekunde"])])
	stelle(0.0)


## Wo die Mitte dieser Einheit zur Zeit t liegt
func einheit_x(e: Array, t: float) -> float:
	return wrapf(float(e[2]) + float(e[3]) * t, -periode * 0.5, periode * 0.5)


## Schiebt alle Flöße dorthin, wo sie zur Zeit t sind.
func stelle(t: float) -> void:
	zeit = t
	for e in einheiten:
		var dx := einheit_x(e, t) - float(e[2])
		for i in range(e[0], e[1] + 1):
			von[i].x = _x_von[i] + dx
			bis[i].x = _x_bis[i] + dx
			kern_von[i].x = von[i].x
			kern_bis[i].x = bis[i].x


## Tempo des Kastens i entlang x
func tempo_von(i: int) -> float:
	return _tempo_x[i] if periode > 0.0 and i >= 0 and i < _tempo_x.size() else 0.0


## Tempo dessen, was die Kugel um p berührt, sonst 0. Eine Figur steht dafür mit den Füßen in p.
func tempo_bei(p: Vector3, r := Werte.RADIUS) -> float:
	for e in einheiten:
		for i in range(e[0], e[1] + 1):
			if p.x + r > von[i].x and p.x - r < bis[i].x and p.z + r > von[i].z and p.z - r < bis[i].z and p.y > von[i].y - 0.05 and p.y - 0.05 < bis[i].y:
				return e[3]
	return 0.0


## Ladung, die von der Seite in eine Figur gefahren ist: Weg hinaus entlang der näheren freien Seite, sonst null
func gedraengt(p: Vector3, h: float) -> Vector2:
	for e in einheiten:
		for i in range(e[0], e[1] + 1):
			if bis[i].y - p.y <= Werte.STUFE or p.y + h <= von[i].y:
				continue
			var tx := minf(p.x + Werte.RADIUS - von[i].x, bis[i].x - p.x + Werte.RADIUS)
			var tz := minf(p.z + Werte.RADIUS - von[i].z, bis[i].z - p.z + Werte.RADIUS)
			if tx <= 0.0 or tz <= 0.0:
				continue
			var m := (von[i] + bis[i]) * 0.5
			var nx := p.x + (tx + 0.003) * (1.0 if p.x > m.x else -1.0)
			if tx < 0.3 and absf(nx) < halb_x - 0.35 and hoechste(nx, p.y + 0.002, p.z, h) < 0.0:
				return Vector2(nx - p.x, 0.0)
			return Vector2(0.0, (tz + 0.003) * (1.0 if p.z > m.z else -1.0))
	return Vector2.ZERO


func _dazu(art: String, a: Vector3, b: Vector3, w := 0.0) -> void:
	arten.append(art)
	kern_von.append(a)
	kern_bis.append(b)
	winkel.append(w)
	if w != 0.0:
		schraeg = true
		var m := (a + b) * 0.5
		var g := (b - a) * 0.5
		var e := Vector3(g.x * absf(cos(w)) + g.z * absf(sin(w)), g.y, g.x * absf(sin(w)) + g.z * absf(cos(w)))
		a = m - e
		b = m + e
	von.append(a)
	bis.append(b)
	if w != 0.0:  # rund und schräg zugleich gibt es nicht
		_form.append(KASTEN)
		return
	match art:
		"saeule", "trommel", "topf", "standbild", "attrappe", "fass", "barrel", "mast", "baum", "olive", "brunnensaeule", "brunnen": _form.append(ZYLINDER_Y)
		"liegend": _form.append(ZYLINDER_Z)
		"first": _form.append(DACH_Z)
		_: _form.append(KASTEN)


## Stelle x, z im eigenen Maß eines schrägen Kastens, von seiner Mitte aus
func _innen(i: int, x: float, z: float) -> Vector2:
	var m := (kern_von[i] + kern_bis[i]) * 0.5
	var c := cos(winkel[i])
	var s := sin(winkel[i])
	return Vector2((x - m.x) * c - (z - m.z) * s, (x - m.x) * s + (z - m.z) * c)


## Liegt die Stelle, um r erweitert, auch im gedrehten Kasten? Vorher von und bis prüfen.
func _trifft(i: int, x: float, z: float, r: float) -> bool:
	if winkel[i] == 0.0:
		return true
	var q := _innen(i, x, z)
	return absf(q.x) < (kern_bis[i].x - kern_von[i].x) * 0.5 + r and absf(q.y) < (kern_bis[i].z - kern_von[i].z) * 0.5 + r


## Richtung weg von der schrägen Wand, an der eine Figur hier hängen bliebe, sonst null. Was höchstens steig hoch ist, zählt nicht.
func schraege(x: float, y: float, z: float, h: float, steig: float) -> Vector2:
	for i in fest:
		if winkel[i] == 0.0 or bis[i].y - y <= steig or y + h <= von[i].y:
			continue
		if x + Werte.RADIUS <= von[i].x or x - Werte.RADIUS >= bis[i].x or z + Werte.RADIUS <= von[i].z or z - Werte.RADIUS >= bis[i].z:
			continue
		var q := _innen(i, x, z)
		var tx := (kern_bis[i].x - kern_von[i].x) * 0.5 + Werte.RADIUS - absf(q.x)
		var tz := (kern_bis[i].z - kern_von[i].z) * 0.5 + Werte.RADIUS - absf(q.y)
		if tx <= 0.0 or tz <= 0.0:
			continue
		var n := Vector2(signf(q.x), 0) if tx < tz else Vector2(0, signf(q.y))
		var c := cos(winkel[i])
		var s := sin(winkel[i])
		return Vector2(n.x * c + n.y * s, -n.x * s + n.y * c)
	return Vector2.ZERO


## Tempo-Faktor an dieser Stelle, 1 = trocken
func nass(x: float, y: float, z: float) -> float:
	if y > 0.3:
		return 1.0
	for w: Dictionary in wasser:
		if w.has("r"):
			if Vector2(x - w["x"], z - w["z"]).length() > w["r"]:
				continue
		elif x < w["x0"] or x > w["x1"] or z < w["z0"] or z > w["z1"]:
			continue
		var trocken := false
		for o: Array in w.get("ohne", []):
			trocken = trocken or (x > o[0] and x < o[1] and z > o[2] and z < o[3])
		if not trocken:
			return w["f"]
	return 1.0


## Ginge es hier in tödliches Wasser hinunter?
func abgrund(x: float, y: float, z: float, r := 0.22) -> bool:
	if not toedlich or nass(x, 0.0, z) == 1.0:
		return false
	for i in fest:
		if x + r > von[i].x and x - r < bis[i].x and z + r > von[i].z and z - r < bis[i].z and bis[i].y > 0.9 and von[i].y < y + 1.0 and _trifft(i, x, z, r):
			return false
	return true


## Nummer der Attrappe in attrappen oder -1
func attrappe(i: int) -> int:
	return attrappen.find(i) if i >= 0 else -1


## Zersprungene Standbilder sind für Spieler und Kugeln weg, bis heil() sie zurückholt.
func zerbrich(nr: int) -> bool:
	if nr < 0 or nr >= attrappen.size() or _ganz.has(nr):
		return false
	var i := attrappen[nr]
	_ganz[nr] = [von[i], bis[i]]
	von[i] = Vector3(0, -90, 0)
	bis[i] = Vector3(0.1, -89, 0.1)
	return true


func ist_kaputt(nr: int) -> bool:
	return _ganz.has(nr)


func heil() -> void:
	for nr: int in _ganz:
		von[attrappen[nr]] = _ganz[nr][0]
		bis[attrappen[nr]] = _ganz[nr][1]
	_ganz.clear()


## Höchste Oberkante aller Kästen, die eine Figur an dieser Stelle berühren würde, sonst -1.
func hoechste(x: float, y: float, z: float, h: float, r := Werte.RADIUS) -> float:
	var top := -1.0
	for i in fest:
		var a := von[i]
		var b := bis[i]
		if x + r > a.x and x - r < b.x and z + r > a.z and z - r < b.z and y + h > a.y and y < b.y - 1e-4 and b.y > top and _trifft(i, x, z, r):
			top = b.y
	return top


## Worauf eine Figur fällt, die bei p frei in der Luft ist
func boden_unter(p: Vector3) -> float:
	var top := 0.0
	for i in fest:
		if bis[i].y <= p.y + 0.01 and bis[i].y > top and p.x + Werte.RADIUS > von[i].x and p.x - Werte.RADIUS < bis[i].x and p.z + Werte.RADIUS > von[i].z and p.z - Werte.RADIUS < bis[i].z \
				and _trifft(i, p.x, p.z, Werte.RADIUS):
			top = bis[i].y
	return top


## Kästen, die eine Figur im Umkreis r berühren könnte
func _nahe(p: Vector3, r: float) -> PackedInt32Array:
	var l := PackedInt32Array()
	for i in fest:
		if p.x + r > von[i].x and p.x - r < bis[i].x and p.z + r > von[i].z and p.z - r < bis[i].z and bis[i].y > p.y:
			l.append(i)
	return l


## Wie hoechste, nur unter den Kästen l
func _hoechste_von(l: PackedInt32Array, x: float, y: float, z: float, h: float, r := Werte.RADIUS) -> float:
	var top := -1.0
	for i in l:
		var a := von[i]
		var b := bis[i]
		if x + r > a.x and x - r < b.x and z + r > a.z and z - r < b.z and y + h > a.y and y < b.y - 1e-4 and b.y > top and _trifft(i, x, z, r):
			top = b.y
	return top


## Kante vor einer Figur bei p, an der sie sich in Blickrichtung hochziehen kann: [über die Kante, dort stehen die Füße danach], sonst leer.
## bis_y: höchste erreichbare Oberkante. Oben muss man aufrecht stehen können, und der Weg dorthin muss frei sein.
func kante(p: Vector3, vor: Vector2, bis_y: float) -> Array[Vector3]:
	var l := _nahe(p, 1.0)
	var top := _hoechste_von(l, p.x + vor.x * 0.3, p.y + 0.002, p.z + vor.y * 0.3, maxf(0.1, bis_y - p.y))
	if top <= p.y or top > bis_y or _hoechste_von(l, p.x, p.y + 0.002, p.z, top - p.y + Werte.HOEHE) >= 0.0:
		return []
	var ziel := Vector3(p.x + vor.x * Werte.KANTE_WEIT, top, p.z + vor.y * Werte.KANTE_WEIT)
	if absf(ziel.x) > halb_x - 0.35 or absf(ziel.z) > halb_z - 0.35 or not _traegt(l, ziel):
		return []
	for u: float in [0.25, 0.5, 0.75, 1.0]:
		if _hoechste_von(l, lerpf(p.x, ziel.x, u), top + 0.002, lerpf(p.z, ziel.z, u), Werte.HOEHE) >= 0.0:
			return []
	return [Vector3(p.x, top, p.z), ziel]


## Daran zieht sich niemand hoch: unsichtbare Grenzen, Baumkronen und die Schornsteine, die auf alle Dächer führen
const ZU_GLATT := ["luft", "olive", "baum", "kamin"]


## Liegt unter den Füßen etwas zum Festhalten, das nicht fährt?
func _traegt(l: PackedInt32Array, p: Vector3) -> bool:
	for i in l:
		if absf(bis[i].y - p.y) < 0.005 and not arten[i] in ZU_GLATT and tempo_von(i) == 0.0 and p.x + Werte.RADIUS > von[i].x and p.x - Werte.RADIUS < bis[i].x \
				and p.z + Werte.RADIUS > von[i].z and p.z - Werte.RADIUS < bis[i].z and _trifft(i, p.x, p.z, Werte.RADIUS):
			return true
	return false


## Fenster vor einer Figur bei p, zu niedrig zum Aufrechtstehen: [vor der Brüstung auf ihrer Höhe, dahinter], sonst leer.
## Wer etwas daneben oder schräg davorsteht, wird zur Öffnung geführt.
func fenster(p: Vector3, vor: Vector2, bis_y: float) -> Array[Vector3]:
	var geduckt := Werte.HOEHE - Werte.DUCK_TIEFE
	var l := _nahe(p, 3.0)
	for i in l:
		var top := bis[i].y
		if top - p.y < Werte.STUFE or top > bis_y or arten[i] == "luft" or tempo_von(i) != 0.0:
			continue
		var da := false
		for u: float in [0.45, Werte.FENSTER_AB]:
			var x := p.x + vor.x * u
			var z := p.z + vor.y * u
			if x + 0.2 > von[i].x and x - 0.2 < bis[i].x and z + 0.2 > von[i].z and z - 0.2 < bis[i].z and _trifft(i, x, z, 0.2):
				da = true
		if not da:
			continue
		# Quer durch die Wand, nicht dorthin, wohin man gerade schaut
		var d := Vector2(cos(winkel[i]), -sin(winkel[i]))
		if absf(d.dot(vor)) < 0.7:
			d = d.orthogonal()
		if d.dot(vor) < 0.0:
			d = -d
		var m := (von[i] + bis[i]) * 0.5 - p
		var weit := Vector2(m.x, m.z).dot(d)
		if d.dot(vor) < 0.76 or weit > Werte.FENSTER_AB + 0.5:  # nur dünne Brüstungen, keine Böden und Hänge
			continue
		for q: float in [0.0, 0.1, -0.1, 0.2, -0.2, 0.3, -0.3, 0.4, -0.4, 0.5, -0.5]:
			var a := Vector2(p.x, p.z) + d.orthogonal() * q
			var c := a + d * weit
			if _hoechste_von(l, c.x, top + 0.002, c.y, geduckt) >= 0.0 or _hoechste_von(l, c.x, top + 0.002, c.y, Werte.HOEHE) < 0.0:
				continue
			var weg: Array[Vector3] = _durch(l, p, a, d, top, geduckt, _sturz(l, c, top) - top + 0.05)
			if weg:
				return weg
	return []


## Unterkante dessen, was bei c über der Höhe top liegt
func _sturz(l: PackedInt32Array, c: Vector2, top: float) -> float:
	var y := INF
	for i in l:
		if von[i].y > top and von[i].y < y and c.x + Werte.RADIUS > von[i].x and c.x - Werte.RADIUS < bis[i].x and c.y + Werte.RADIUS > von[i].z and c.y - Werte.RADIUS < bis[i].z and _trifft(i, c.x, c.y, Werte.RADIUS):
			y = von[i].y
	return y


## Führt der Weg von a in Richtung d auf der Höhe top unter einem Sturz hindurch? hoch: Dahinter muss mehr Platz sein als im Fenster selbst
func _durch(l: PackedInt32Array, p: Vector3, a: Vector2, d: Vector2, top: float, geduckt: float, hoch: float) -> Array[Vector3]:
	var vorn := Vector2.INF
	var sturz := false
	var s := 0.0
	while s < Werte.FENSTER_AB + Werte.FENSTER_TIEF:
		var c := a + d * s
		if absf(c.x) > halb_x - 0.35 or absf(c.y) > halb_z - 0.35 or _hoechste_von(l, c.x, top + 0.002, c.y, geduckt) >= 0.0:
			return []
		var steht := _hoechste_von(l, c.x, top + 0.002, c.y, hoch) < 0.0
		if not sturz and _hoechste_von(l, c.x, p.y + 0.002, c.y, top - p.y) < 0.0:
			vorn = c
		elif vorn == Vector2.INF or not sturz and s > Werte.FENSTER_AB:
			return []
		sturz = sturz or not steht
		if sturz and steht and _hoechste_von(l, c.x, top - Werte.STUFE, c.y, Werte.STUFE + geduckt) < 0.0:
			if c.distance_to(vorn) > Werte.FENSTER_TIEF:
				return []
			return [Vector3(vorn.x, top, vorn.y), Vector3(c.x, top, c.y)]
		s += 0.08
	return []


## Berührt eine kleine Kugel (Granate) irgendeinen Kasten?
func stoesst(p: Vector3, r: float) -> bool:
	for i in fest:
		var a := von[i]
		var b := bis[i]
		if p.x + r > a.x and p.x - r < b.x and p.z + r > a.z and p.z - r < b.z and p.y + r > a.y and p.y - r < b.y and _trifft(i, p.x, p.z, r):
			return true
	return absf(p.x) > halb_x or absf(p.z) > halb_z


## Erster sichtbarer Treffer eines Schusses: { t, n (Normale), i (Index, -1 = Boden, -2 = nichts) }
## mit_luft: auch unsichtbare Grenzen treffen (Haken, Bolzen, Messer)
func strahl(o: Vector3, d: Vector3, weit: float, mit_luft := false) -> Dictionary:
	var best := weit
	var n := Vector3.ZERO
	var idx := -2
	var inv := Vector3(1.0 / _nz(d.x), 1.0 / _nz(d.y), 1.0 / _nz(d.z))
	for i in arten.size():
		if not mit_luft and arten[i] == "luft":
			continue
		var t1 := (von[i] - o) * inv
		var t2 := (bis[i] - o) * inv
		var lo := t1.min(t2)
		var hi := t1.max(t2)
		var rein := maxf(lo.x, maxf(lo.y, lo.z))
		var raus := minf(hi.x, minf(hi.y, hi.z))
		if rein > raus or raus < 0.0 or rein >= best:
			continue
		if winkel[i] != 0.0:
			var q := _schraeg_getroffen(i, o, d)
			if q.w >= 0.0 and q.w < best:
				best = q.w
				n = Vector3(q.x, q.y, q.z)
				idx = i
			continue
		var t := rein
		var nn: Vector3
		if _form[i] == KASTEN:
			if t < 0.0:
				continue
			nn = _achse(lo, d)
		else:
			var g := _rund(i, o, d, lo, hi, rein, raus)
			if g.w < 0.0 or g.w >= best:
				continue
			t = g.w
			nn = Vector3(g.x, g.y, g.z)
		best = t
		n = nn
		idx = i
	if d.y < 0.0:
		var t := -o.y / d.y
		if t >= 0.0 and t < best:
			best = t
			n = Vector3.UP
			idx = -1
	return {"t": best, "n": n, "i": idx}


## Wie strahl, für einen einzelnen schrägen Kasten. Ergebnis: Normale in xyz, Strecke in w (-1 = daneben)
func _schraeg_getroffen(i: int, o: Vector3, d: Vector3) -> Vector4:
	var c := cos(winkel[i])
	var s := sin(winkel[i])
	var p := _innen(i, o.x, o.z)
	var e := Vector3(d.x * c - d.z * s, d.y, d.x * s + d.z * c)
	var g := (kern_bis[i] - kern_von[i]) * 0.5
	var u := Vector3(p.x, o.y - (kern_von[i].y + kern_bis[i].y) * 0.5, p.y)
	var inv := Vector3(1.0 / _nz(e.x), 1.0 / _nz(e.y), 1.0 / _nz(e.z))
	var t1 := (-g - u) * inv
	var t2 := (g - u) * inv
	var lo := t1.min(t2)
	var hi := t1.max(t2)
	var rein := maxf(lo.x, maxf(lo.y, lo.z))
	if rein < 0.0 or rein > minf(hi.x, minf(hi.y, hi.z)):
		return Vector4(0, 0, 0, -1)
	var n := _achse(lo, e)
	return Vector4(n.x * c + n.z * s, n.y, -n.x * s + n.z * c, rein)


const HOLZ := ["hutwall", "budenwand", "counter", "hutroof", "gable", "crate", "table", "barrel", "woodstep", "carfloor", "carwall", "pallet", "desk",
	"brett", "pfosten", "strebe", "schindel", "stufe", "huettendach", "fass", "fass3", "kiste", "karren", "wagen", "palisade", "bett", "zugtier",
	"planke", "tritt", "faesser", "kiel", "rumpf", "ramme", "deck", "heck", "reling", "mast", "flaggenmast", "aufbau", "balliste", "schildwand", "bruecke", "regal",
	"baum", "tisch", "gift", "van", "cont", "contside", "controof", "kranbein", "carroof", "post", "roof", "thron", "strebe",
	"muelle", "cont_klein", "planwagen", "schuppen", "huettenboden", "huettenwand", "boden", "schwelle", "aussentreppe", "floss", "stamm", "fracht", "gebaelk", "traubenkiste", "olivenkiste", "liegefass", "presse", "presskorb", "kellertor",
	"verschlag", "holzstapel", "kistenstapel", "holzkiste", "fass1", "fass4", "boot", "boot2", "moebel", "holm", "huette", "stamm2", "planken2", "werkbank", "schwitzbank", "bord",
	"rad", "wandschirm", "truhe", "steg", "stammstapel", "stumpf"]
const METALL := ["speaker", "kohlebecken", "wanne", "kultbild", "gitter", "laterne", "torfluegel", "kaefig", "jungfrau"]
## Karten, deren Boden nicht aus Stein ist
const BODEN := {"Wald": "erde", "Kolosseum": "sand", "Weingut": "erde", "Segelschiff": "holz"}
const WEICH := ["tree", "sand", "zelt", "reben", "heu", "heuwagen", "plane", "planedach", "segel", "taue", "olive", "planter", "pflanztrog", "palmstamm", "cane", "hecke", "ballen", "erde", "rampe", "garben", "ballenstapel", "tuch", "ladung", "saecke", "puppe"]


## Woraus besteht die Stelle? stein, holz, metall oder weich. Bestimmt Staub, Funken und Klang.
func stoff_bei(p: Vector3) -> String:
	var sonst := "holz" if BODEN.get(name) == "holz" else "stein"
	for i in arten.size():
		if arten[i] != "luft" and p.x > von[i].x and p.x < bis[i].x and p.z > von[i].z and p.z < bis[i].z and p.y > von[i].y and p.y < bis[i].y and _trifft(i, p.x, p.z, 0.0):
			return "holz" if arten[i] in HOLZ else ("metall" if arten[i] in METALL else ("weich" if arten[i] in WEICH else sonst))
	return sonst


## Worauf tritt man hier? stein, holz, sand, erde oder wasser. Bestimmt den Klang der Schritte.
func tritt_bei(p: Vector3) -> String:
	if nass(p.x, p.y, p.z) < 1.0:
		return "wasser"
	if p.y < 0.05:
		return BODEN.get(name, "stein")
	return {"holz": "holz", "weich": "erde"}.get(stoff_bei(p - Vector3(0, 0.05, 0)), "stein")


func ist_luft(i: int) -> bool:
	return i >= 0 and arten[i] == "luft"


func frei(a: Vector3, b: Vector3) -> bool:
	var weg := b - a
	var l := weg.length()
	return l < 1e-5 or strahl(a, weg / l, l)["t"] >= l - 1e-3


static func _nz(v: float) -> float:
	return v if absf(v) > 1e-9 else 1e-9


static func _achse(lo: Vector3, d: Vector3) -> Vector3:
	if lo.x >= lo.y and lo.x >= lo.z:
		return Vector3(-signf(d.x), 0, 0)
	if lo.y >= lo.z:
		return Vector3(0, -signf(d.y), 0)
	return Vector3(0, 0, -signf(d.z))


## Schnitt mit Zylinder oder Satteldach. Ergebnis: Normale in xyz, Strecke in w (-1 = daneben)
func _rund(i: int, o: Vector3, d: Vector3, lo: Vector3, hi: Vector3, rein: float, raus: float) -> Vector4:
	var nichts := Vector4(0, 0, 0, -1)
	var m := (von[i] + bis[i]) * 0.5
	if _form[i] == DACH_Z:  # First läuft entlang z, zwei schräge Ebenen
		var halb := (bis[i].x - von[i].x) * 0.5
		var hoch := bis[i].y - von[i].y
		var norm := _achse(lo, d)
		for s: float in [-1.0, 1.0]:
			var e := Vector3(s * hoch, halb, 0).normalized()
			var abstand := e.dot(o - Vector3(m.x, bis[i].y, 0))
			var fall := e.dot(d)
			if absf(fall) < 1e-9:
				if abstand > 0.0:
					return nichts
				continue
			var t := -abstand / fall
			if fall < 0.0:
				if t > rein:
					rein = t
					norm = e
			else:
				raus = minf(raus, t)
		if rein > raus or rein < 0.0:
			return nichts
		return Vector4(norm.x, norm.y, norm.z, rein)
	var steht := _form[i] == ZYLINDER_Y
	var r := (bis[i].x - von[i].x) * 0.5
	var p := Vector2(o.x - m.x, (o.z - m.z) if steht else (o.y - m.y))
	var q := Vector2(d.x, d.z if steht else d.y)
	var a := q.length_squared()
	var c := p.length_squared() - r * r
	var e0 := lo.y if steht else lo.z
	var e1 := hi.y if steht else hi.z
	var t0 := -INF
	var t1 := INF
	if a > 1e-10:
		var b := p.dot(q)
		var w := b * b - a * c
		if w < 0.0:
			return nichts
		w = sqrt(w)
		t0 = (-b - w) / a
		t1 = (-b + w) / a
	elif c > 0.0:
		return nichts
	var start := maxf(t0, e0)
	if start > minf(t1, e1) or start < 0.0:
		return nichts
	if e0 > t0:
		return Vector4(0, -signf(d.y), 0, start) if steht else Vector4(0, 0, -signf(d.z), start)
	var tr := (p + q * start).normalized()
	return Vector4(tr.x, 0, tr.y, start) if steht else Vector4(tr.x, tr.y, 0, start)
