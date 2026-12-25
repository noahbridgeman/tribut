class_name Schlicht
extends Kartenbild
## Schlichtes Aussehen für alle Karten, die nach Noahs Bildern neu gebaut sind: nur die Kollisionskästen mit passendem Stoff.
## Die Grafik wird später ganz neu gemacht, darum steckt hier keine Mühe drin.

const ORTE := {
	"rom": [{},
		{"art": 0, "platte": "cbb48e", "ritze": "8f8268", "wiese": "9fb053", "fleck": "b9a767", "feld": Vector2(60, 60)}],
	"hafen": [{"hoch": -46.0, "seite": -52.0, "sonne": "fff0d2", "kraft": 1.7, "oben": "4c94c8", "mitte": "a5d4e2", "rand": "eef0dc", "grund": "5c98a8", "nebel": "cfe2e2", "nebel_ab": 50.0},
		{"art": 5, "platte": "d6c6a8", "ritze": "8f8268", "wiese": "d8c79c", "fleck": "b7ae7c", "feld": Vector2(60, 60)}],
	"kolosseum": [{"hoch": -56.0, "seite": -30.0, "sonne": "ffe9c0", "kraft": 1.75, "oben": "4f96cc", "mitte": "a9d3de", "rand": "f4e8c8", "grund": "c8a878", "nebel": "e8d6b0", "nebel_ab": 50.0},
		{"art": 3, "platte": "e8c48c", "ritze": "cf9f66", "feld": Vector2(60, 60)}],
	"zelle": [{"hoch": -68.0, "seite": 24.0, "sonne": "e4ecff", "kraft": 1.7, "innen": "a99c92", "umlicht": 0.62, "belichtung": 1.2, "schein": 0.5,
			"nebel": "6b655f", "nebel_ab": 10.0, "nebel_bis": 90.0, "nebel_dicht": 0.4, "satt": 1.15},
		{"art": 4, "platte": "cfc3b0", "ritze": "7d7265", "fleck": "b5a48c", "feld": Vector2(60, 60)}],
	"toskana": [{"himmel": "abend", "hoch": -36.0, "seite": -28.0, "sonne": "ffdda6", "kraft": 1.75, "oben": "5a9cc8", "mitte": "b4d6d8", "rand": "f8e4ba", "grund": "9a9a58", "nebel": "ead9b4", "nebel_ab": 40.0, "nebel_bis": 280.0},
		{"art": 0, "platte": "dcbf98", "ritze": "9a8a5c", "wiese": "9fb053", "fleck": "c9b268", "feld": Vector2(6, 17)}],
	"wald": [{"hoch": -42.0, "seite": 52.0, "sonne": "ffe0a4", "kraft": 2.1, "oben": "7fb3c4", "mitte": "b9d8cc", "rand": "e9ecc8", "grund": "6f8050",
			"nebel": "b9d3bd", "nebel_ab": 12.0, "nebel_bis": 120.0, "nebel_dicht": 0.7, "umlicht": 1.15, "belichtung": 1.1},
		{"art": 2, "platte": "8f7552", "ritze": "c0803c", "fleck": "8da053", "wiese": "7f9450", "feld": Vector2(60, 60)}],
	"zug": [{"himmel": "abend", "hoch": -40.0, "seite": -62.0, "sonne": "ffd49a", "kraft": 1.8, "oben": "5790c0", "mitte": "b6cfd2", "rand": "fadfae", "grund": "5c98a8", "nebel": "e8d3aa", "nebel_ab": 45.0, "nebel_bis": 300.0},
		{"ohne": true}],
}
## Stoff je Kastenart, alles andere ist Travertin
const STOFF := {
	"wand": "putz", "haus": "putz", "zwand": "putz", "schuppen": "holzs", "cella": "putz", "decke": "putz", "glas": "",
	"felswand": "fels", "stein": "fels", "block": "fels", "bound": "quader", "amauer": "quader", "ufer": "quader", "tor": "quader", "dachplatte": "dach",
	"boden": "holz", "balkon": "holz", "huettenboden": "holz", "huettendach": "dunkel", "huettenwand": "dunkel", "aussentreppe": "holz", "stufe": "holz",
	"palisade": "dunkels", "pfosten": "balken", "gitter": "eisen", "dusche": "marmor", "pfeiler": "marmor", "floss": "holz", "stamm": "stamm",
	"wagen": "dunkel", "planwagen": "dunkel", "muelle": "dunkel", "karren": "dunkel", "bett": "dunkel", "cont_klein": "dunkel", "mauer": "travertin",
}
const FARBE := {"hecke": "5f7f3c", "plane": "e4d2ac", "ballen": "c9a45c"}


func _stimmung() -> Dictionary:
	return ORTE[karte.id][0]


func _grund() -> Dictionary:
	return ORTE[karte.id][1]


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	# Jeder Kasten ist um Millimeter anders kleiner, dann liegen nie zwei Flächen genau aufeinander
	var e := Vector3.ONE * (0.001 + (i % 11) * 0.0018)
	a += e
	b -= e
	var m := (a + b) * 0.5
	if art == "glas":
		for k in 9:
			var x := lerpf(a.x + 0.1, b.x - 0.1, k / 8.0)
			_q("eisen", Vector3(x - 0.04, a.y, a.z), Vector3(x + 0.04, b.y, b.z))
	elif art == "fracht":
		_kiste(a, b)
	elif FARBE.has(art):
		_b.kasten("farbe", a, b, Transform3D.IDENTITY, 0.0, Color(FARBE[art]))
	elif karte._form[i] == Karte.ZYLINDER_Y:
		var r := (b.x - a.x) * 0.5
		_b.dreh("stamm" if art == "baum" else "glatt", [Vector2(0, a.y), Vector2(r, a.y), Vector2(r, b.y), Vector2(0, b.y)], 16, _ort(Vector3(m.x, 0, m.z)))
		if art == "baum":  # Krone weit über allen Köpfen
			_b.brocken("farbe", Vector3(m.x, b.y, m.z), Vector3(1.9, 2.2, 1.9), Transform3D.IDENTITY, 1, Color("5f7f3c"))
	elif art in ["crate", "kiste", "cont", "contside", "controof", "faesser"]:
		super(art, a, b, i)
	else:
		_q(STOFF.get(art, "travertin"), a, b)
		if art == "tor":  # dunkle Öffnung, in der die Flöße verschwinden
			var x := a.x - 0.02 if m.x > 0.0 else b.x + 0.02
			_q("schwarz", Vector3(minf(x, m.x), 0.0, -7.2), Vector3(maxf(x, m.x), 4.2, 7.2))


func _umgebung() -> void:
	if karte.einheiten:
		var p := PlaneMesh.new()
		p.size = Vector2(karte.halb_x * 2.0 + 1.0, karte.halb_z * 2.0 + 1.0)
		_wasser(p, Vector3(0, 0.62, 0))
	if karte.id != "zelle":
		_huegel([[120.0, 12.0, "b4b668"], [170.0, 30.0, "a9ba86"], [240.0, 56.0, "abc4b8"]])
