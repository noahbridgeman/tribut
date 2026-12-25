class_name Flosswege
extends Wegenetz
## Wegenetz für zwei Ketten aus Flößen, die gegeneinander fahren. Jede Kette hat ein eigenes Netz, das mit ihr wandert.
## Es deckt die Kette dreimal ab, damit Wege über den Umlauf hinweg gehen. Wo beide Ketten sich nahe kommen, steigt man um.

const UFER := 1.0  # so nah an der Mitte kann man auf die andere Kette treten

var _kette: Array[AStar3D] = [AStar3D.new(), AStar3D.new()]  # 0 liegt bei z < 0
var _ufer: Array[PackedInt32Array] = [[], []]
var _tempo := [0.0, 0.0]
var _p := 1.0


func _baue(k: Karte) -> void:
	karte = Karte.lade(k.id)
	_p = k.periode
	karte.halb_x = _p * 1.5
	_nx = int(2.0 * karte.halb_x / ZELLE)
	_nz = int(2.0 * karte.halb_z / ZELLE)
	# Alle Kästen beider Ketten dreimal nebeneinander, die Uhr steht dabei auf 0
	var alt := karte.arten.size()
	for e in karte.einheiten:
		_tempo[0 if karte.von[e[0]].z < 0.0 else 1] = e[3]
		for s: float in [-1.0, 1.0]:
			for i in range(e[0], e[1] + 1):
				var weg_ := Vector3(s * _p, 0, 0)
				karte._dazu(karte.arten[i], karte.von[i] + weg_, karte.bis[i] + weg_)
	var orte := {}
	for x in _nx:
		for z in _nz:
			var c := Vector2i(x, z)
			var p := _mitte(c)
			var l := PackedInt32Array()
			var trocken := false
			for i in karte.arten.size():
				if i < alt and karte.tempo_von(i) == 0.0 or (karte.von[i].z + karte.bis[i].z < 0.0) != (p.y < 0.0):
					continue
				if p.x + SCHULTER > karte.von[i].x and p.x - SCHULTER < karte.bis[i].x and p.y + SCHULTER > karte.von[i].z and p.y - SCHULTER < karte.bis[i].z:
					l.append(i)
					trocken = trocken or karte.bis[i].y < 1.05 and p.x + 0.21 > karte.von[i].x and p.x - 0.21 < karte.bis[i].x and p.y + 0.1 > karte.von[i].z and p.y - 0.1 < karte.bis[i].z
			var frei := trocken
			for i in l:
				frei = frei and not (karte.bis[i].y > 1.05 and karte.von[i].y < 1.0 + Werte.HOEHE)
			if frei:
				orte[c] = punkte.size()
				punkte.append(Vector3(p.x, 1.0, p.y))
	for c: Vector2i in orte:
		var n: int = orte[c]
		var p := punkte[n]
		var q := 0 if p.z < 0.0 else 1
		var rand := 0
		for x in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				rand += int(not orte.has(c + Vector2i(x, z)))
		_kette[q].add_point(n, p, 1.0 + (0.5 if rand else 0.0))
		if absf(p.z) < UFER:
			_ufer[q].append(n)
		if not _zelle.has(c):
			_zelle[c] = []
		_zelle[c].append(n)
	for c: Vector2i in orte:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
			if orte.has(c + d) and (d.x == 0 or d.y == 0 or orte.has(c + Vector2i(d.x, 0)) and orte.has(c + Vector2i(0, d.y))) and (punkte[orte[c]].z < 0.0) == (punkte[orte[c + d]].z < 0.0):
				_kette[0 if punkte[orte[c]].z < 0.0 else 1].connect_points(orte[c], orte[c + d])


## Stelle in der Welt in das Maß der Kette umrechnen, nahe der Mitte des Netzes
func _in_kette(p: Vector3, zeit: float) -> Vector3:
	return Vector3(wrapf(p.x - float(_tempo[0 if p.z < 0.0 else 1]) * zeit, -_p * 0.5, _p * 0.5), 1.0, p.z)


func wo(p: Vector3, zeit := 0.0) -> Vector3:
	return Vector3(wrapf(p.x + float(_tempo[0 if p.z < 0.0 else 1]) * zeit, -_p * 0.5, _p * 0.5), p.y, p.z)


func nah(p: Vector3, zeit := 0.0) -> int:
	return super(_in_kette(p, zeit))


## Auf der eigenen Kette bis zum Ziel, sonst bis an die Mitte gegenüber vom Ziel
func weg(a: Vector3, b: Vector3, _variante := 0, zeit := 0.0) -> PackedVector3Array:
	var q := 0 if a.z < 0.0 else 1
	var von_ := nah(a, zeit)
	var p := punkte[von_]
	if (p.z < 0.0) != (a.z < 0.0):
		return []
	var ziel := -1
	if (b.z < 0.0) == (a.z < 0.0):
		var c := _in_kette(b, zeit)
		c.x = p.x + b.x - wo(p, zeit).x  # dieselbe Runde wie der Start, denn durch die Enden kommt keiner
		ziel = super.nah(c)
	else:
		var best := INF
		var x := p.x + clampf(b.x - a.x, -6.0, 6.0)
		for n in _ufer[q]:
			var w := absf(punkte[n].x - x) + absf(punkte[n].x - p.x) * 0.4
			if w < best:
				best = w
				ziel = n
	return _kette[q].get_point_path(von_, ziel) if ziel >= 0 and _kette[q].has_point(ziel) else PackedVector3Array()


func verbunden(a: Vector3, b: Vector3) -> bool:
	return not weg(a, b).is_empty()
