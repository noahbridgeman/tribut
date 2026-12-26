extends RefCounted
## Grundriss des Weinguts, gemessen an Noahs Draufsicht (10 Bildpunkte je Meter). Daraus entstehen die Kästen in
## daten/karten.json (werkzeuge/weingut_kaesten.gd) und das Bild (grafik/orte/weingut.gd). So passen Treffer und Optik zusammen.
##
## Die Wege liegen auf Höhe 0, die drei Felder auf HOCH: Wer unten steht, ist knapp verdeckt. Hinauf geht es über die
## Rampe im Westen, die Treppe im Osten und mit einem Sprung über Kisten und Fässer.

const HOCH := 1.95
const RAND := 2.15  # so hoch liegt das Land ringsum
const OBEN := 14.0  # so hoch reichen die unsichtbaren Grenzen
const DICK := 1.35  # so breit sind die Kanten der Felder
const BRUESTUNG := 1.05  # Mauer unter den Säulen des Gutshauses
const TRAUFE := 3.35
const TIEF := 2.0  # so tief ist der Säulengang

## Umrisse in Bildpunkten zweier fünffach vergrößerter Hälften: L links, R rechts (siehe _ort)
const WEST := [["L", 405, 258], ["L", 605, 258], ["L", 718, 252], ["L", 718, 325], ["L", 745, 430], ["L", 782, 508], ["L", 782, 605], ["L", 800, 660], ["L", 905, 770], ["L", 938, 830], ["L", 940, 900], ["L", 922, 985],
	["L", 922, 1080], ["L", 912, 1200], ["L", 912, 1365], ["L", 875, 1393], ["L", 740, 1407], ["L", 610, 1428], ["L", 485, 1412], ["L", 390, 1355], ["L", 335, 1285], ["L", 322, 1250], ["L", 322, 1182], ["L", 302, 1090], ["L", 300, 985], ["L", 318, 948],
	["L", 440, 927], ["L", 440, 718], ["L", 297, 718], ["L", 297, 495], ["L", 362, 460], ["L", 362, 368], ["L", 310, 325], ["L", 345, 285]]
const MITTE := [["L", 947, 415], ["L", 1080, 350], ["L", 1220, 293], ["L", 1310, 283], ["R", 130, 282], ["R", 195, 283], ["R", 212, 293], ["R", 218, 340], ["R", 233, 390], ["R", 233, 455], ["R", 218, 530], ["R", 218, 705], ["R", 210, 745], ["R", 218, 835], ["R", 245, 885],
	["R", 290, 940], ["R", 355, 1040], ["R", 355, 1225], ["R", 340, 1250], ["R", 300, 1267], ["R", 220, 1258], ["R", 155, 1283], ["R", 110, 1322], ["R", 25, 1360], ["L", 1240, 1383], ["L", 1130, 1383], ["L", 1085, 1340], ["L", 1058, 1250],
	["L", 1072, 1050], ["L", 1072, 830], ["L", 1050, 770], ["L", 1010, 720], ["L", 970, 690], ["L", 927, 625], ["L", 932, 520], ["L", 937, 450]]
const OST := [["R", 400, 258], ["R", 450, 258], ["R", 505, 290], ["R", 550, 293], ["R", 628, 252], ["R", 848, 252], ["R", 962, 368], ["R", 962, 442], ["R", 1008, 442], ["R", 1008, 467], ["R", 984, 467], ["R", 984, 718], ["R", 856, 718], ["R", 856, 937], ["R", 984, 937],
	["R", 984, 1182], ["R", 950, 1190], ["R", 918, 1225], ["R", 912, 1255], ["R", 925, 1295], ["R", 960, 1320], ["R", 984, 1323], ["R", 984, 1387], ["R", 955, 1388], ["R", 910, 1408], ["R", 700, 1408], ["R", 580, 1408], ["R", 565, 1385], ["R", 555, 1325],
	["R", 520, 1245], ["R", 508, 1130], ["R", 500, 1060], ["R", 480, 1020], ["R", 348, 810], ["R", 348, 610], ["R", 360, 470], ["R", 370, 290], ["R", 380, 268]]
## Zwei Vorsprünge des Umlands
const NORD := [["L", 857, 75], ["L", 857, 252], ["L", 945, 250], ["L", 1020, 235], ["L", 1200, 158], ["L", 1310, 122], ["R", 38, 108], ["R", 0, 98], ["L", 1190, 80], ["L", 1040, 30], ["L", 950, 30]]
const SUED := [["R", 0, 1543], ["R", 230, 1443], ["R", 290, 1417], ["R", 405, 1415], ["R", 420, 1450], ["R", 440, 1535], ["R", 500, 1540], ["R", 460, 1580], ["R", 410, 1610], ["R", 350, 1620], ["R", 240, 1595], ["R", 0, 1560]]
## Die Brücke im Westen liegt auf zwei gemauerten Köpfen, dazwischen kommt man unten hindurch
const KOPF_A := [["L", 50, 1182], ["L", 145, 1182], ["L", 145, 1252], ["L", 80, 1252]]
const KOPF_B := [["L", 258, 1182], ["L", 330, 1182], ["L", 330, 1252], ["L", 258, 1252]]

## Grenze der Karte, im Uhrzeigersinn von oben gesehen
const GRENZE := [["L", 330, 130], ["L", 530, 130], ["L", 730, 130], ["L", 790, 118], ["L", 890, 70], ["L", 950, 48], ["L", 1040, 45], ["L", 1190, 92], ["R", 0, 108], ["R", 100, 108], ["R", 290, 118], ["R", 345, 130], ["R", 430, 130], ["R", 470, 103], ["R", 525, 95],
	["R", 570, 105], ["R", 620, 128], ["R", 850, 128]]
const VILLA := [["R", 850, 128], ["R", 960, 107], ["R", 1010, 107], ["R", 1060, 125], ["R", 1110, 170], ["R", 1130, 210], ["R", 1130, 470], ["R", 1190, 485], ["R", 1240, 525], ["R", 1268, 580], ["R", 1270, 690]]
const VILLA2 := [["R", 1270, 960], ["R", 1270, 1080], ["R", 1255, 1120], ["R", 1215, 1165], ["R", 1130, 1190], ["R", 1138, 1465], ["R", 1085, 1545]]
const GRENZE2 := [["R", 1085, 1545], ["R", 1030, 1580], ["R", 960, 1583], ["R", 850, 1560], ["R", 690, 1530], ["R", 530, 1530], ["R", 470, 1560], ["R", 410, 1595], ["R", 350, 1605], ["R", 240, 1580], ["R", 0, 1550], ["L", 1120, 1550], ["L", 1040, 1530], ["L", 940, 1540], ["L", 690, 1536],
	["L", 560, 1553], ["L", 290, 1562], ["L", 200, 1525], ["L", 145, 1475], ["L", 115, 1390], ["L", 98, 1270], ["L", 60, 1182], ["L", 45, 1130], ["L", 40, 1020], ["L", 22, 950], ["L", 20, 700], ["L", 20, 490], ["L", 145, 490], ["L", 145, 350], ["L", 170, 260], ["L", 215, 190], ["L", 270, 148], ["L", 330, 130]]

## Brücken: vier Ecken, die ersten beiden im Westen
const BRUECKEN := [[["L", 772, 508], ["L", 770, 605], ["L", 940, 625], ["L", 944, 522]], [["L", 910, 950], ["L", 910, 1050], ["L", 1084, 1050], ["L", 1084, 950]], [["R", 206, 615], ["R", 206, 705], ["R", 360, 705], ["R", 360, 615]],
	[["R", 343, 1040], ["R", 343, 1135], ["R", 520, 1135], ["R", 508, 1040]], [["L", 133, 1184], ["L", 133, 1250], ["L", 270, 1250], ["L", 270, 1184]]]
## Bögen aus Deckung: [Art, Punkte]. Im Vorbild Sandsäcke und Rohre
const BOEGEN := [["feldmauer", [["L", 450, 355], ["L", 465, 420], ["L", 452, 475], ["L", 420, 520]]], ["feldmauer", [["L", 583, 630], ["L", 632, 675], ["L", 655, 735], ["L", 645, 780]]],
	["liegefass", [["L", 1258, 700], ["L", 1185, 735], ["L", 1150, 815], ["L", 1165, 895]]], ["ballen", [["R", 100, 755], ["R", 125, 830], ["R", 92, 910], ["R", 15, 955]]],
	["ballen", [["R", 627, 878], ["R", 612, 930], ["R", 640, 988], ["R", 685, 1032]]], ["dolien", [["R", 850, 1140], ["R", 812, 1195], ["R", 805, 1255], ["R", 822, 1305]]],
	["feldmauer", [["L", 1012, 90], ["L", 1012, 155], ["L", 950, 220]]], ["feldmauer", [["R", 330, 1437], ["R", 272, 1480], ["R", 268, 1545]]]]
## Einzelne Stücke: [Art, linke obere Ecke, rechte untere Ecke, Höhe, steht auf dem Feld, Drehung in Grad]
const STUECKE := [["traubenkiste", ["L", 435, 1005], ["L", 490, 1060], 1.1, true, 0], ["garben", ["R", 75, 405], ["R", 130, 460], 1.1, true, 0], ["olivenkiste", ["R", 783, 590], ["R", 840, 645], 1.1, true, 0], ["presse", ["L", 1135, 1155], ["L", 1215, 1285], 1.3, true, 0],
	["kiste", ["L", 548, 214], ["L", 592, 258], 0.9, false, 0], ["kiste", ["L", 721, 250], ["L", 766, 303], 0.95, false, 0], ["kiste", ["R", 90, 237], ["R", 135, 282], 0.9, false, 0], ["kiste", ["R", 217, 280], ["R", 264, 327], 0.95, false, 20], ["ballenstapel", ["R", 350, 1205], ["R", 405, 1260], 1.0, false, -14],
	["kiste", ["R", 296, 1375], ["R", 350, 1416], 0.95, false, 0], ["kiste", ["R", 351, 1372], ["R", 405, 1414], 1.0, false, 0], ["ballenstapel", ["R", 520, 1345], ["R", 570, 1403], 1.0, false, 0], ["kiste", ["R", 686, 1407], ["R", 731, 1452], 0.85, false, 0], ["kiste", ["L", 1128, 1382], ["L", 1173, 1427], 0.9, false, 0],
	["kiste", ["R", 1083, 425], ["R", 1130, 470], 1.0, false, 0]]
## Stehende Fässer: Mitte
const FAESSER := [["L", 287, 312], ["L", 868, 274], ["L", 915, 277], ["L", 885, 425], ["L", 913, 470], ["L", 300, 1276], ["R", 985, 420], ["R", 1008, 1360]]
## Liegendes Fass am Mittelfeld und zwei Schwellen quer durch den Weg
const LIEGT := [["L", 1010, 1375], ["L", 1080, 1340]]
const SCHWELLEN := [["balken", ["L", 570, 1410], ["L", 608, 1575]], ["stein", ["R", 640, 120], ["R", 705, 265]]]
## Wege auf den Feldern und der gepflasterte Platz vor der Treppe, nur Aussehen
const PFADE := [[["L", 420, 830], ["L", 520, 700], ["L", 600, 575], ["L", 690, 552], ["L", 800, 562]], [["L", 420, 840], ["L", 600, 860], ["L", 700, 940], ["L", 800, 985], ["L", 940, 1000]], [["L", 1060, 1000], ["L", 1170, 975], ["L", 1230, 880], ["L", 1265, 770], ["R", 10, 690], ["R", 90, 650], ["R", 240, 660]],
	[["L", 1170, 985], ["R", 20, 1040], ["R", 150, 1090], ["R", 370, 1088]], [["R", 335, 660], ["R", 460, 655], ["R", 580, 700], ["R", 720, 780]], [["R", 490, 1088], ["R", 620, 1095], ["R", 740, 1100]], [["L", 240, 1217], ["L", 340, 1217], ["L", 420, 1120], ["L", 480, 960], ["L", 520, 870]]]
const PLATZ := [["R", 690, 740], ["R", 856, 712], ["R", 990, 640], ["R", 990, 1395], ["R", 870, 1400], ["R", 760, 1370], ["R", 715, 1270], ["R", 720, 1100], ["R", 700, 900]]
const BAEUME := [["R", 480, 480], ["R", 690, 390], ["R", 900, 520]]
const STAMM := 0.2
const FASS := 0.44
const FASS_HOCH := 0.95


static func ort(q: Array) -> Vector2:
	return Vector2(q[1] / 50.0 - (25.8 if q[0] == "L" else 0.1), q[2] / 50.0 - 16.2)


static func linie(l: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for q: Array in l:
		r.append(ort(q))
	return r


static func felder() -> Array[PackedVector2Array]:
	return [linie(WEST), linie(MITTE), linie(OST)]


## Alles, was auf Feldhöhe liegt
static func hohe() -> Array[PackedVector2Array]:
	return [linie(WEST), linie(MITTE), linie(OST), linie(NORD), linie(SUED), linie(KOPF_A), linie(KOPF_B)]


static func grenze() -> PackedVector2Array:
	var r := PackedVector2Array()
	for l: Array in [GRENZE, VILLA, VILLA2, GRENZE2]:
		for p in linie(l):
			if r.is_empty() or r[-1].distance_to(p) > 0.02:
				r.append(p)
	if r[-1].distance_to(r[0]) < 0.02:
		r.remove_at(r.size() - 1)
	return r


## Gleich lange Stücke entlang einer Linie: Knicke bleiben, wo die Richtung stark wechselt
static func joche(l: Array, weit := 2.2) -> PackedVector2Array:
	var p := linie(l)
	var r := PackedVector2Array([p[0]])
	var ab := 0
	for i in range(1, p.size()):
		var ende := i == p.size() - 1
		var knick := not ende and absf((p[i] - p[i - 1]).angle_to(p[i + 1] - p[i])) > 0.95
		if not ende and not knick:
			continue
		var kurve := p.slice(ab, i + 1)
		var lang := 0.0
		for k in kurve.size() - 1:
			lang += kurve[k].distance_to(kurve[k + 1])
		var n := maxi(1, roundi(lang / weit))
		for k in range(1, n + 1):
			r.append(auf(kurve, lang * k / n))
		ab = i
	return r


## Punkt nach der Strecke s auf der Linie
static func auf(l: PackedVector2Array, s: float) -> Vector2:
	for i in l.size() - 1:
		var d := l[i].distance_to(l[i + 1])
		if s <= d:
			return l[i].lerp(l[i + 1], s / d)
		s -= d
	return l[-1]


## Mauerkrone der Grenze, je Stück etwas anders
static func krone(i: int) -> float:
	return RAND + [0.28, 0.4, 0.22, 0.46, 0.32][i % 5]


static func kaesten() -> Array:
	var r := []
	var alle := hohe()
	for nr in alle.size():
		_flaeche(r, alle[nr], nr > 2)
	for l: Array in [GRENZE, GRENZE2]:
		var p := linie(l)
		for i in p.size() - 1:
			_wand(r, "mauer", p[i], p[i + 1], 0.0, krone(i), -0.4, 0.0)
			_wand(r, "luft", p[i], p[i + 1], krone(i), OBEN, -0.4, 0.0)
	for l: Array in [VILLA, VILLA2]:
		var p := joche(l)
		for i in p.size() - 1:
			_wand(r, "bruestung", p[i], p[i + 1], 0.0, BRUESTUNG, -0.4, 0.0)
			_wand(r, "luft", p[i], p[i + 1], BRUESTUNG, OBEN, -0.4, 0.0)
			_wand(r, "gebaelk", p[i], p[i + 1], TRAUFE, TRAUFE + 0.45, -0.42, 0.02)
			_wand(r, "hauswand", p[i] + aussen(p, i) * TIEF, p[i + 1] + aussen(p, i + 1) * TIEF, 0.0, TRAUFE + 1.2, -0.3, 0.0)
			_wand(r, "dach", p[i], p[i + 1], TRAUFE + 0.45, TRAUFE + 0.75, -0.8, 0.3)
			_wand(r, "dach", p[i] + aussen(p, i) * 0.8, p[i + 1] + aussen(p, i + 1) * 0.8, TRAUFE + 0.75, TRAUFE + 1.2, -TIEF + 0.8, 0.0)
		for i in p.size():
			var n := aussen(p, i)
			var m := p[i] + n * 0.2
			r.append([m.x - 0.19, m.x + 0.19, BRUESTUNG, TRAUFE, m.y - 0.19, m.y + 0.19, "saeule"])
	_tor(r)
	for i in 11:  # Rampe im Westen und Treppe im Osten
		var y := HOCH * (i + 1) / 12.0
		r.append([-19.86 + 0.26 * i, -19.86 + 0.26 * (i + 1), 0.0, y, ort(["L", 0, 718]).y, ort(["L", 0, 945]).y, "rampe"])
		r.append([19.58 - 0.233 * (i + 1), 19.58 - 0.233 * i, 0.0, y, ort(["R", 0, 718]).y, ort(["R", 0, 937]).y, "treppe"])
	for q: Array in BRUECKEN:
		var e := linie(q)
		_wand(r, "bruecke", (e[0] + e[1]) * 0.5, (e[2] + e[3]) * 0.5, HOCH + 0.02, HOCH + 0.14, -(e[0].distance_to(e[1])) * 0.5, e[0].distance_to(e[1]) * 0.5)
	for q: Array in BOEGEN:
		for s: Array in bogen(q):
			_wand(r, q[0], s[0], s[1], HOCH, HOCH + s[2], -s[3], s[3])
	for q: Array in STUECKE:
		var a := ort(q[1])
		var b := ort(q[2])
		var y := HOCH if q[4] else 0.0
		if q[0] == "presse":  # Becken, darin zwei Körbe, darüber der Balken
			var m := (a + b) * 0.5
			r.append([a.x, b.x, y, y + 0.85, a.y, b.y, "presse"])
			r.append([m.x - 0.6, m.x + 0.6, y + 0.85, y + 1.1, a.y + 0.06, b.y - 0.06, "presskorb"])
			r.append([m.x - 0.15, m.x + 0.15, y + 1.1, y + q[3], a.y, b.y, "presskorb"])
			continue
		r.append([a.x, b.x, y, y + q[3], a.y, b.y, q[0]] + ([q[5]] if q[5] else []))
	for q: Array in FAESSER:
		var m := ort(q)
		r.append([m.x - FASS, m.x + FASS, 0.0, FASS_HOCH, m.y - FASS, m.y + FASS, "fass"])
	_wand(r, "liegefass", ort(LIEGT[0]), ort(LIEGT[1]), 0.0, 0.88, -0.42, 0.42)
	for q: Array in SCHWELLEN:
		var a := ort(q[1])
		var b := ort(q[2])
		r.append([a.x, b.x, 0.0, 0.3, a.y, b.y, "schwelle"])
	for q: Array in BAEUME:
		var m := ort(q)
		r.append([m.x - STAMM, m.x + STAMM, HOCH, HOCH + 1.9, m.y - STAMM, m.y + STAMM, "olive"])
	return r


## Stücke eines Bogens: [Anfang, Ende, Höhe, halbe Dicke]
static func bogen(q: Array) -> Array:
	var l := linie(q[1])
	var lang := 0.0
	for i in l.size() - 1:
		lang += l[i].distance_to(l[i + 1])
	var weit: float = {"feldmauer": 1.0, "liegefass": 0.98, "ballen": 1.08, "dolien": 0.92}[q[0]]
	var n := maxi(2, roundi(lang / weit))
	var r := []
	for i in n:
		var a := auf(l, lang * i / n)
		var b := auf(l, lang * (i + 1) / n)
		match q[0]:
			"feldmauer": r.append([a, b, [0.95, 1.08, 1.0, 1.1][i % 4], 0.24])
			"liegefass": r.append([a, b, 0.92, 0.44])
			"ballen": r.append([a, b, 1.05, 0.33])
			"dolien": r.append([a, b, 1.08, 0.42])
	return r


## Zeigt an der Ecke i einer Grenzlinie nach draußen
static func aussen(p: PackedVector2Array, i: int) -> Vector2:
	var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
	return Vector2(d.y, -d.x)


## Kellertor in der Mitte des Gutshauses: zwei Pfeiler, dahinter das große Tor
static func _tor(r: Array) -> void:
	var a := ort(["R", 1270, 690])
	var b := ort(["R", 1270, 960])
	for z: Array in [[a.y, a.y + 0.85], [b.y - 0.85, b.y]]:
		r.append([a.x - 0.55, a.x + 2.3, 0.0, 5.0, z[0], z[1], "torpfeiler"])
	r.append([a.x + 0.35, a.x + 0.6, 0.0, 3.9, a.y + 0.85, b.y - 0.85, "kellertor"])
	r.append([a.x - 0.4, a.x + 0.7, 3.9, 5.0, a.y + 0.85, b.y - 0.85, "torsturz"])
	r.append([a.x - 0.4, a.x, 5.0, OBEN, a.y, b.y, "luft"])
	r.append([a.x - 0.2, a.x + 2.0, 5.0, 5.9, a.y - 0.2, b.y + 0.2, "dach"])


## Eine Fläche auf Feldhöhe: gedrehte Kästen entlang der Kante, innen gerade Streifen
static func _flaeche(r: Array, p: PackedVector2Array, klein: bool) -> void:
	var dick := 0.75 if klein else DICK
	var ab := r.size()
	if p.size() == 4:
		dick = 0.6
	var uhr := 1.0 if Geometry2D.is_polygon_clockwise(p) else -1.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var d := (b - a).normalized() * uhr
		var n := Vector2(d.y, -d.x)  # nach innen
		var t := minf(dick, _platz(p, a, b, n, dick))
		var m := (a + b) * 0.5 + n * t * 0.5
		var l := a.distance_to(b) * 0.5
		r.append([m.x - l, m.x + l, 0.0, HOCH, m.y - t * 0.5, m.y + t * 0.5, "erde", rad_to_deg(-atan2(b.y - a.y, b.x - a.x))])
	var innen := Geometry2D.offset_polygon(p, -0.12)
	for q in innen:
		var z0 := INF
		var z1 := -INF
		for v in q:
			z0 = minf(z0, v.y)
			z1 = maxf(z1, v.y)
		var weit := 0.5 if klein else 1.1
		var z := z0
		while z < z1 - 0.05:
			var ende := minf(z + weit, z1)
			for s: Array in _streifen(q, z, ende):
				r.append([s[0], s[1], 0.0, HOCH, z, ende, "erde"])
			z = ende
	# Schmale Zwickel zwischen Kante und Streifen bekommen eigene kleine Kästen
	var ecke := Rect2(p[0], Vector2.ZERO)
	for v in p:
		ecke = ecke.expand(v)
	for i in ceili(ecke.size.x / 0.14):
		for k in ceili(ecke.size.y / 0.14):
			var q := ecke.position + Vector2(i + 0.5, k + 0.5) * 0.14
			var rand := _abstand(p, q)
			if rand < 0.07 or not Geometry2D.is_point_in_polygon(q, p) or r.slice(ab).any(func(b: Array) -> bool: return _im_kasten(b, q)):
				continue
			var g := minf(rand / 1.42 + 0.02, 0.45)
			r.append([q.x - g, q.x + g, 0.0, HOCH, q.y - g, q.y + g, "erde"])


static func _im_kasten(b: Array, q: Vector2) -> bool:
	var v := q - Vector2(b[0] + b[1], b[4] + b[5]) * 0.5
	if b.size() > 7:
		v = v.rotated(deg_to_rad(b[7]))
	return absf(v.x) < (b[1] - b[0]) * 0.5 - 0.02 and absf(v.y) < (b[5] - b[4]) * 0.5 - 0.02


## So dick darf der Kasten an dieser Kante sein, ohne auf der anderen Seite herauszuragen
static func _platz(p: PackedVector2Array, a: Vector2, b: Vector2, n: Vector2, dick: float) -> float:
	var t := dick
	while t > 0.15:
		var gut := true
		for u: float in [0.02, 0.25, 0.5, 0.75, 0.98]:
			for v: float in [0.35, 0.7, 1.0]:
				var q := a.lerp(b, u) + n * t * v
				if not Geometry2D.is_point_in_polygon(q, p) and _abstand(p, q) > 0.04:
					gut = false
		if gut:
			return t
		t -= 0.1
	return 0.15


static func _abstand(p: PackedVector2Array, q: Vector2) -> float:
	var r := INF
	for i in p.size():
		r = minf(r, q.distance_to(Geometry2D.get_closest_point_to_segment(q, p[i], p[(i + 1) % p.size()])))
	return r


## Abschnitte in x, die zwischen z0 und z1 überall innen liegen
static func _streifen(p: PackedVector2Array, z0: float, z1: float) -> Array:
	var r := [[-INF, INF]]
	for k in 9:
		var z := lerpf(z0 + 0.001, z1 - 0.001, k / 8.0)
		var xs := []
		for i in p.size():
			var a := p[i]
			var b := p[(i + 1) % p.size()]
			if (a.y <= z) != (b.y <= z):
				xs.append(lerpf(a.x, b.x, (z - a.y) / (b.y - a.y)))
		xs.sort()
		var neu := []
		for s: Array in r:
			for i in range(0, xs.size() - 1, 2):
				var u := maxf(s[0], xs[i])
				var v := minf(s[1], xs[i + 1])
				if v - u > 0.3:
					neu.append([u, v])
		r = neu
	return r


## Gedrehter Kasten von a nach b. v0 bis v1: quer, positiv liegt rechts von der Laufrichtung (bei der Grenze innen)
static func _wand(r: Array, art: String, a: Vector2, b: Vector2, y0: float, y1: float, v0: float, v1: float) -> void:
	var d := (b - a).normalized()
	var m := (a + b) * 0.5 + Vector2(-d.y, d.x) * (v0 + v1) * 0.5
	var l := a.distance_to(b) * 0.5 + 0.02
	var t := (v1 - v0) * 0.5
	r.append([m.x - l, m.x + l, y0, y1, m.y - t, m.y + t, art, rad_to_deg(-atan2(d.y, d.x))])
