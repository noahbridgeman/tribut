class_name Wegenetz
extends RefCounted
## Gitter aller Stellen, an denen man stehen kann, samt Höhe. Bots finden darauf ihre Wege.

const ZELLE := 0.5
const SCHULTER := 0.36
const PLATZ_ABSTAND := 2.5  # so weit liegen zwei Plätze zum Einsteigen mindestens auseinander

var karte: Karte
var punkte: PackedVector3Array = []
## Plätze auf der ganzen Karte, an denen jemand mitten im Kampf dazukommen kann: trocken, nicht auf Dächern, mit Platz ringsum
## und einem Weg zurück zu den Starts. Auf Flößen leer. Wer wo sicher steht, entscheidet erst Duell.
var plaetze: PackedVector3Array = []
## Drei Varianten desselben Netzes: geradeaus, lieber durch den Norden, lieber durch den Süden
var _netz: Array[AStar3D] = [AStar3D.new(), AStar3D.new(), AStar3D.new()]
var _zelle := {}  # Vector2i: [Nummern]
var _kaesten := {}  # Vector2i: Kästen, die eine Figur dort berühren könnte
var _gesperrt: PackedInt32Array = []
var _gesperrt_um := Vector3.INF
var _gemerkt := {}  # nur beim Bauen
var _nx: int
var _nz: int

static var _fertig := {}


## Je Karte nur einmal gebaut
static func von(k: Karte) -> Wegenetz:
	if not _fertig.has(k.id):
		var w := Wegenetz.new()
		if k.einheiten:
			w = Flosswege.new()
		w._baue(k)
		_fertig[k.id] = w
	return _fertig[k.id]


func _mitte(c: Vector2i) -> Vector2:
	return Vector2(-karte.halb_x + (c.x + 0.5) * ZELLE, -karte.halb_z + (c.y + 0.5) * ZELLE)


func _welche(x: float, z: float) -> Vector2i:
	return Vector2i(clampi(int((x + karte.halb_x) / ZELLE), 0, _nx - 1), clampi(int((z + karte.halb_z) / ZELLE), 0, _nz - 1))


## Wie _boden, merkt sich aber die Antwort: beim Bauen wird jede Stelle von allen Nachbarn gefragt
func _stand(c: Vector2i, y: float) -> float:
	var k := Vector3(c.x, y, c.y)
	if not _gemerkt.has(k):
		_gemerkt[k] = _boden(c, y)
	return _gemerkt[k]


## Standhöhe in dieser Zelle, wenn man aus der Höhe y kommt. -1 = kein Platz
func _boden(c: Vector2i, y: float) -> float:
	var p := _mitte(c)
	var l: PackedInt32Array = _kaesten[c]
	var hoehen: Array[float] = [0.0]
	for i in l:
		var o := karte.bis[i].y
		if o <= y + Werte.STUFE and not hoehen.has(o):
			hoehen.append(o)
	hoehen.sort()
	for k in range(hoehen.size() - 1, -1, -1):
		var t := hoehen[k]
		var frei := true
		for i in l:
			if t + 0.01 < karte.bis[i].y - 1e-4 and t + 0.01 + Werte.HOEHE > karte.von[i].y:
				frei = false
				break
		if frei and t < y - Werte.STUFE:  # Hinabfallen geht nur, wenn dazwischen nichts liegt
			for i in l:
				if karte.bis[i].y > t + 0.01 and karte.von[i].y < y + Werte.HOEHE:
					return -1.0
		if frei:
			if karte.toedlich and (t < 0.9 and karte.nass(p.x, 0.0, p.y) < 1.0 or karte.abgrund(p.x, t - 0.5, p.y, 0.1)):
				return -1.0
			return t
		if t < y - 0.01:
			return -1.0
	return -1.0


func _baue(k: Karte) -> void:
	karte = k
	_nx = int(2.0 * k.halb_x / ZELLE)
	_nz = int(2.0 * k.halb_z / ZELLE)
	for x in _nx:
		for z in _nz:
			var c := Vector2i(x, z)
			var p := _mitte(c)
			var l := PackedInt32Array()
			for i in k.fest:
				if k.arten[i].begins_with("flagge"):  # steht jede Runde woanders, siehe sperre()
					continue
				if p.x + SCHULTER > k.von[i].x and p.x - SCHULTER < k.bis[i].x and p.y + SCHULTER > k.von[i].z and p.y - SCHULTER < k.bis[i].z and k._trifft(i, p.x, p.y, SCHULTER):
					l.append(i)
			_kaesten[c] = l
	var nachbarn := []  # je Punkt die Zahl der Verbindungen
	var kanten := []
	var neu := func(c: Vector2i, y: float) -> int:
		for n: int in _zelle.get(c, []):
			if absf(punkte[n].y - y) < 0.05:
				return n
		var p := _mitte(c)
		punkte.append(Vector3(p.x, y, p.y))
		nachbarn.append(0)
		if not _zelle.has(c):
			_zelle[c] = []
		_zelle[c].append(punkte.size() - 1)
		return -punkte.size()  # negativ: neu angelegt
	var offen := []
	for seite: Array in k.starts:
		for s: Array in seite:
			var c := _welche(s[0], s[1])
			var n: int = neu.call(c, s[2] if s.size() > 2 else 0.0)
			if n < 0:
				offen.append([-n - 1, c])
	while offen:
		var q: Array = offen.pop_back()
		var von_: int = q[0]
		var c: Vector2i = q[1]
		var y := punkte[von_].y
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var z := c + d
			if z.x < 0 or z.y < 0 or z.x >= _nx or z.y >= _nz:
				continue
			var h := _stand(z, y)
			if h < 0.0 or (d.x != 0 and d.y != 0 and (_stand(c + Vector2i(d.x, 0), y) < 0.0 or _stand(c + Vector2i(0, d.y), y) < 0.0)):
				continue
			if k.schraeg and _ecke(c, z, maxf(y, h)):
				continue
			var n: int = neu.call(z, h)
			if n < 0:
				n = -n - 1
				offen.append([n, z])
			nachbarn[von_] += 1
			kanten.append([von_, n])
	_gemerkt.clear()
	for v in 3:
		_netz[v].reserve_space(maxi(1, punkte.size()))
		for n in punkte.size():
			var p := punkte[n]
			var f := karte.nass(p.x, p.y, p.z)
			# Wandnähe und Wasser sind teurer
			var g := 1.0 + (0.6 if nachbarn[n] < 8 else 0.0) + (2.6 if f < 0.6 else (0.9 if f < 1.0 else 0.0))
			if v > 0 and (p.z < 0.0) == (v == 2):
				g += 0.9
			_netz[v].add_point(n, p, g)
		for e: Array in kanten:
			_netz[v].connect_points(e[0], e[1], false)
	if not k.einheiten:
		_sammle_plaetze(nachbarn, kanten)


func _sammle_plaetze(nachbarn: Array, kanten: Array) -> void:
	var her := {}  # rückwärts: Von wo kommt man hierher?
	for e: Array in kanten:
		if not her.has(e[1]):
			her[e[1]] = []
		her[e[1]].append(e[0])
	var zurueck := {0: true}  # Punkt 0 ist ein Startplatz
	var offen := [0]
	while offen:
		for n: int in her.get(offen.pop_back(), []):
			if not zurueck.has(n):
				zurueck[n] = true
				offen.append(n)
	for n in punkte.size():
		var p := punkte[n]
		if nachbarn[n] < 8 or not zurueck.has(n) or p.y > karte.dach_ab or karte.nass(p.x, p.y, p.z) < 1.0 or karte.abgrund(p.x, p.y, p.z, 0.6):
			continue
		var eng := false
		for q in plaetze:
			eng = eng or q.distance_squared_to(p) < PLATZ_ABSTAND * PLATZ_ABSTAND
		if not eng and karte.hoechste(p.x, p.y + 0.02, p.z, Werte.HOEHE, 0.5) < 0.0:
			plaetze.append(p)


## Bliebe man zwischen zwei Zellen an einem schrägen Kasten hängen?
func _ecke(c: Vector2i, z: Vector2i, y: float) -> bool:
	for zelle: Vector2i in [c, z]:
		for i: int in _kaesten[zelle]:
			if karte.winkel[i] == 0.0 or karte.bis[i].y <= y + 0.01 or karte.von[i].y >= y + Werte.HOEHE:
				continue
			for u: float in [0.25, 0.5, 0.75]:
				var p := _mitte(c).lerp(_mitte(z), u)
				if p.x + SCHULTER > karte.von[i].x and p.x - SCHULTER < karte.bis[i].x and p.y + SCHULTER > karte.von[i].z and p.y - SCHULTER < karte.bis[i].z and karte._trifft(i, p.x, p.y, SCHULTER):
					return true
	return false


## Ein Punkt des Netzes in der Welt. Auf Flößen wandern die Punkte mit, darum die Zeit.
func wo(p: Vector3, _zeit := 0.0) -> Vector3:
	return p


## Wege führen um die Flagge herum statt hindurch. INF gibt alles wieder frei.
func sperre(p: Vector3) -> void:
	if p == _gesperrt_um:
		return
	_gesperrt_um = p
	for n in _gesperrt:
		for v in _netz:
			v.set_point_disabled(n, false)
	_gesperrt.clear()
	if not p.is_finite():
		return
	var r: float = Werte.FLAGGE_STEIN[0] + SCHULTER
	for n in punkte.size():
		var q := punkte[n]
		if absf(q.x - p.x) < r and absf(q.z - p.z) < r and q.y > p.y - 1.0 and q.y < p.y + 0.6:
			_gesperrt.append(n)
			for v in _netz:
				v.set_point_disabled(n, true)


func nah(p: Vector3, _zeit := 0.0) -> int:
	var c := _welche(p.x, p.z)
	var best := -1
	var weit := INF
	for r in 6:
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				if maxi(absi(x), absi(z)) != r:
					continue
				for n: int in _zelle.get(c + Vector2i(x, z), []):
					if n in _gesperrt:
						continue
					var q := punkte[n]
					var d := Vector2(q.x - p.x, q.z - p.z).length() + absf(q.y - p.y) * 2.0
					if d < weit:
						weit = d
						best = n
		if best >= 0 and r > 0:
			return best
	return best if best >= 0 else 0


## Liegt etwas hier so, dass man es im Vorbeilaufen aufheben kann? Grenzen wie in Duell._hebe_auf, etwas enger.
func greifbar(p: Vector3) -> bool:
	var c := _welche(p.x, p.z)
	for x in range(-2, 3):
		for z in range(-2, 3):
			for n: int in _zelle.get(c + Vector2i(x, z), []):
				var q := punkte[n]
				if Vector2(q.x - p.x, q.z - p.z).length() < 1.1 and p.y - q.y > -0.5 and p.y - q.y < 2.5:
					return true
	return false


func weg(a: Vector3, b: Vector3, variante := 0, _zeit := 0.0) -> PackedVector3Array:
	return _netz[variante].get_point_path(nah(a), nah(b))


func verbunden(a: Vector3, b: Vector3) -> bool:
	return not weg(a, b).is_empty()
