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
## Kästen, die Spieler aufhalten: alle bis zu diesem Index. Danach folgt Deko, die nur Kugeln fängt.
var fest := 0
var _form: PackedInt32Array = []
## Wasser: Zonen mit Tempo-Faktor f. toedlich: Wer hineinfällt, ertrinkt.
var wasser: Array = []
var toedlich := false
var laufband := 0.0  # Meter je Sekunde, schiebt am Boden nach -x
var dampf: Array[Vector3] = []
var ortung := 40.0  # nach so vielen Sekunden sieht jeder, wo der andere ist
var dach_ab := 2.35  # wer länger so hoch steht, wird geortet
## Standbilder, die bei einem Treffer zerspringen (Kasten-Nummern)
var attrappen: PackedInt32Array = []
var _ganz := {}  # Lage der zersprungenen


static var _daten := {}


static func _lies() -> Dictionary:
	if _daten.is_empty():
		_daten = JSON.parse_string(FileAccess.get_file_as_string(DATEI))["karten"]
	return _daten


## Kennungen aller Karten, immer in derselben Reihenfolge
static func alle() -> Array:
	return _lies().keys()


static func name_von(karten_id: String) -> String:
	return _lies()[karten_id]["name"]


static func lade(karten_id: String) -> Karte:
	var d: Dictionary = _lies()[karten_id]
	var k := Karte.new()
	k.id = karten_id
	k.name = d["name"]
	k.halb_x = d["halbeBreite"]
	k.halb_z = d["halbeTiefe"]
	k.wasser = d.get("wasser", [])
	k.toedlich = d.get("wasserToedlich", false)
	k.laufband = d.get("laufbandMeterProSekunde", 0.0)
	for q: Array in d.get("dampfQuellen", []):
		k.dampf.append(Vector3(q[0], q[1], q[2]))
	k.ortung = d["ortungNachSekunden"]
	k.dach_ab = d["dachOrtungAbMeter"]
	k.starts = [d["starts"]["A"], d["starts"]["B"]]
	for b: Array in d["kaesten"]:
		k._dazu(b[6], Vector3(b[0], b[2], b[4]), Vector3(b[1], b[3], b[5]))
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
	return k


func _dazu(art: String, a: Vector3, b: Vector3) -> void:
	arten.append(art)
	von.append(a)
	bis.append(b)
	match art:
		"saeule", "trommel", "topf", "standbild", "attrappe", "fass", "barrel", "mast", "baum", "olive", "brunnensaeule", "brunnen": _form.append(ZYLINDER_Y)
		"liegend": _form.append(ZYLINDER_Z)
		"first": _form.append(DACH_Z)
		_: _form.append(KASTEN)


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
		if x + r > von[i].x and x - r < bis[i].x and z + r > von[i].z and z - r < bis[i].z and bis[i].y > 0.9 and von[i].y < y + 1.0:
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
		if x + r > a.x and x - r < b.x and z + r > a.z and z - r < b.z and y + h > a.y and y < b.y - 1e-4 and b.y > top:
			top = b.y
	return top


## Berührt eine kleine Kugel (Granate) irgendeinen Kasten?
func stoesst(p: Vector3, r: float) -> bool:
	for i in fest:
		var a := von[i]
		var b := bis[i]
		if p.x + r > a.x and p.x - r < b.x and p.z + r > a.z and p.z - r < b.z and p.y + r > a.y and p.y - r < b.y:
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


const HOLZ := ["hutwall", "budenwand", "counter", "hutroof", "gable", "crate", "table", "barrel", "woodstep", "carfloor", "carwall", "pallet", "desk",
	"brett", "pfosten", "strebe", "schindel", "stufe", "huettendach", "fass", "fass3", "kiste", "karren", "wagen", "palisade", "bett", "zugtier",
	"planke", "tritt", "faesser", "kiel", "rumpf", "ramme", "deck", "heck", "reling", "mast", "aufbau", "balliste", "schildwand", "bruecke", "regal",
	"baum", "tisch", "gift", "van", "cont", "contside", "controof", "kranbein", "carroof", "post", "roof", "thron", "strebe"]
const METALL := ["speaker", "kohlebecken", "wanne", "kultbild"]
## Karten, deren Boden nicht aus Stein ist
const BODEN := {"Wald": "erde", "Kolosseum": "sand"}
const WEICH := ["tree", "sand", "zelt", "reben", "heu", "heuwagen", "plane", "planedach", "segel", "taue", "olive", "planter", "pflanztrog", "palmstamm", "cane"]


## Woraus besteht die Stelle? stein, holz, metall oder weich. Bestimmt Staub, Funken und Klang.
func stoff_bei(p: Vector3) -> String:
	for i in arten.size():
		if arten[i] != "luft" and p.x > von[i].x and p.x < bis[i].x and p.z > von[i].z and p.z < bis[i].z and p.y > von[i].y and p.y < bis[i].y:
			return "holz" if arten[i] in HOLZ else ("metall" if arten[i] in METALL else ("weich" if arten[i] in WEICH else "stein"))
	return "stein"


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
