extends RefCounted
## Forum: die Stadt dahinter. Römische Wohnhäuser stehen in vier Reihen am Hang, dazwischen Gärten, Tempel, Basiliken und Kuppeln.
## Reine Kulisse: einfache Flächen ohne Schatten, und nur die Seiten, die man vom Platz aus sieht.

const PUTZE: Array[Color] = [Color("ead6b2"), Color("d9b48c"), Color("f2e5cc"), Color("c98a66"), Color("e2c69c"), Color("d2a888")]
const ZIEGELWAND := Color("b06a48")
const ROT := Color("93402f")
const EFEU_T := Color("2f6b36")
const EFEU_H := Color("8cbc42")
const STEIN := Color("ecd3ad")
const LOCH := Color("4a3a40")
const DACH: Array[Color] = [Color("cf6238"), Color("b9552f"), Color("d97a4a"), Color("a84c30")]
const HOLZ := Color("6b4430")
const KUPFER := Color("6f9c8c")

## [halbe Größe des Rings in x und z, Tiefe der Häuser, Stockwerke von, bis, Höhe der Terrasse]
const REIHEN := [[Vector2(42, 35), 8.5, 2, 4, 4.0], [Vector2(57, 49), 9.0, 2, 4, 10.0], [Vector2(75, 70), 10.5, 3, 5, 14.0], [Vector2(97, 91), 12.0, 3, 5, 18.0]]
## Große Bauten an den offenen Ecken des Platzes: [x, z, Breite, Tiefe, Höhe der Terrasse, Bau]
const GROSSE := [[47.0, 37.0, 19.0, 17.0, 10.0, "tempel"], [-47.0, 37.0, 18.0, 17.0, 8.0, "kuppel"], [0.0, 47.0, 20.0, 11.0, 3.5, "halle"]]
const STOCK := 3.0

var _o: Neubild
var _w: Form
var _r := RandomNumberGenerator.new()
var _hoehe: Callable
var _nr := 0
var _fein := true  # vordere Reihen: Ziegelbögen, Balkone, Dachrippen


func baue(ort: Neubild, hoehe: Callable) -> void:
	_o = ort
	_w = ort.fern
	_hoehe = hoehe
	_r.seed = 11
	for i in REIHEN.size():
		var q: Array = REIHEN[i]
		var g: Vector2 = q[0]
		_fein = i < 2
		for seite in 4:
			var quer := seite % 2 == 1
			var halb: float = (g.y - q[1] * 0.5) if quer else (g.x + q[1] * 0.5)
			var dreh := Basis(Vector3.UP, PI * 0.5 * seite)
			var x := -halb
			while x < halb - 1.0:
				_nr += 1
				var gross := _nr % 6 == 3
				var b := _z(14.0, 17.0) if gross else _z(7.0, 12.5)
				if halb - x - b < 7.0:
					b = halb - x
				var m := dreh * Vector3(x + b * 0.5, 0, -(g.x if quer else g.y))
				x += b
				if m.z < 0.0 and m.z > -50.0 and absf(m.x) < 15.5 + b * 0.5:  # hier steht der Haupttempel
					continue
				if m.z > 55.0 and absf(m.x) < 70.0 or GROSSE.any(func(g_: Array) -> bool: return Vector2(m.x - g_[0], m.z - g_[1]).length() < float(g_[2]) * 0.5 + b * 0.5 + 1.0):
					continue  # Platz für das Aquädukt und die großen Bauten
				m.y = maxf(float(_hoehe.call(m.x, m.z)) - 0.4, 0.0) * 0.4 + float(q[4])
				_w.lage = Transform3D(dreh * Basis(Vector3.UP, _z(-0.03, 0.03)), m)
				if gross and b < 18.0:
					[_tempel, _halle, _kuppel][_nr / 6 % 3].call(b, q[1])
				elif _nr % 6 == 0:
					_garten(b, q[1])
				else:
					_wohnhaus(b - _z(0.0, 0.5), q[1] + _z(-0.8, 0.8), _r.randi_range(q[2], q[3]))
	_fein = true
	for g_: Array in GROSSE:
		_nr += 1
		_w.lage = Transform3D(Basis(Vector3.UP, atan2(-g_[0], -g_[1])), Vector3(g_[0], g_[4], g_[1]))
		call("_" + g_[5], g_[2], g_[3])
	_w.lage = Transform3D.IDENTITY


func _z(a: float, b: float) -> float:
	return _r.randf_range(a, b)


# --- Bausteine, vorn ist +z ---

## Vier Wände ohne Boden und Decke, unten etwas dunkler
func _waende(a: Vector3, b: Vector3, c: Color, id := "putz") -> void:
	var u := c.darkened(0.16)
	for q: Array in [[Vector3(a.x, 0, b.z), Vector3(b.x, 0, b.z), Vector3.BACK], [Vector3(b.x, 0, b.z), Vector3(b.x, 0, a.z), Vector3.RIGHT], [Vector3(b.x, 0, a.z), Vector3(a.x, 0, a.z), Vector3.FORWARD], [Vector3(a.x, 0, a.z), Vector3(a.x, 0, b.z), Vector3.LEFT]]:
		var n: Vector3 = q[2]
		var p := [q[0] + Vector3.UP * a.y, q[1] + Vector3.UP * a.y, q[1] + Vector3.UP * b.y, q[0] + Vector3.UP * b.y]
		_w.tri(id, p[0], p[1], p[2], n, n, n, u, u, c)
		_w.tri(id, p[0], p[2], p[3], n, n, n, u, c, c)


func _kasten(a: Vector3, b: Vector3, c: Color) -> void:
	_waende(a, b, c, "matt")
	_w.platt("matt", PackedVector3Array([Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), b, Vector3(a.x, b.y, b.z)]), Vector3.UP, c.lightened(0.15))
	_w.platt("matt", PackedVector3Array([a, Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z)]), Vector3.DOWN, c.darkened(0.3))


## Fenster auf einer Wand: o Mitte unten, d entlang der Wand, n nach außen
func _fenster(o: Vector3, d: Vector3, n: Vector3, b: float, h: float, bogen: bool) -> void:
	var p := PackedVector3Array([o - d * b * 0.5, o + d * b * 0.5, o + d * b * 0.5 + Vector3.UP * h])
	if bogen:
		for k in range(1, 6):
			var w := PI * k / 6.0
			p.append(o + d * cos(w) * b * 0.5 + Vector3.UP * (h + sin(w) * b * 0.5))
	p.append(o - d * b * 0.5 + Vector3.UP * h)
	_w.platt("matt", p, n, LOCH)


## Satteldach, First entlang x. Die Giebel bekommen die Farbe der Wand
func _satteldach(b: float, t: float, y: float, hoch: float, ziegel: Color, giebel: Color) -> void:
	var hb := b * 0.5 + 0.45
	var ht := t * 0.5 + 0.55
	var rutsch := hoch * 0.55 / (t * 0.5)  # so tief hängt die Traufe
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, ht, s * (hoch + rutsch)).normalized()
		for k in 4:
			var v0 := k / 4.0
			var v1 := (k + 1) / 4.0
			var c := ziegel.darkened(_z(0.0, 0.12))
			var y0 := y - rutsch + (hoch + rutsch) * v0
			var y1 := y - rutsch + (hoch + rutsch) * v1
			var z0 := s * ht * (1.0 - v0)
			var z1 := s * ht * (1.0 - v1)
			_w.platt("matt", PackedVector3Array([Vector3(-hb, y0 + 0.16, z0), Vector3(hb, y0 + 0.16, z0), Vector3(hb, y1 + 0.05, z1), Vector3(-hb, y1 + 0.05, z1)]), n, c)
			_w.platt("matt", PackedVector3Array([Vector3(-hb, y0, z0), Vector3(hb, y0, z0), Vector3(hb, y0 + 0.16, z0), Vector3(-hb, y0 + 0.16, z0)]), Vector3(0, 0, s), c.darkened(0.3))
		_w.platt("matt", PackedVector3Array([Vector3(-hb, y - rutsch, s * ht), Vector3(hb, y - rutsch, s * ht), Vector3(hb, y + hoch, 0), Vector3(-hb, y + hoch, 0)]), -n, HOLZ)
		var x := s * b * 0.5
		_w.platt("putz", PackedVector3Array([Vector3(x, y - 0.02, -t * 0.5), Vector3(x, y - 0.02, t * 0.5), Vector3(x, y + hoch, 0)]), Vector3(s, 0, 0), giebel)
	_kasten(Vector3(-hb - 0.05, y + hoch - 0.05, -0.2), Vector3(hb + 0.05, y + hoch + 0.2, 0.2), ziegel.darkened(0.1))


## Dreht alles in tu um 90 Grad, damit der Giebel zum Platz zeigt
func _quer(tu: Callable) -> void:
	var alt := _w.lage
	_w.lage = alt * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	tu.call()
	_w.lage = alt


func _saeule(o: Vector3, h: float, r: float) -> void:
	var alt := _w.lage
	_w.lage = alt * Transform3D(Basis.IDENTITY, o)
	_w.dreh("matt", [Vector2(r * 1.25, 0), Vector2(r * 1.2, r * 0.5), Vector2(r, r * 0.6), Vector2(r * 0.86, h - r * 1.6), Vector2(r * 1.3, h)], 8, [STEIN, STEIN, STEIN.lightened(0.2), STEIN.darkened(0.08)])
	_w.lage = alt


# --- Häuser ---

## Römisches Wohnhaus: Ziegel mit abblätterndem Putz, kleine unregelmäßige Fenster, flaches Dach mit weitem Überstand.
## art 0 Insula mit Balkon, 1 Loggia mit Säulen, 2 Bogenreihen wie an den Trajansmärkten, 3 Dachterrasse mit Pergola
func _wohnhaus(b: float, t: float, stock: int) -> void:
	var art := _nr % 4
	var ziegelbau := art == 2 or _r.randf() < 0.2
	var c := (ZIEGELWAND if ziegelbau else PUTZE[_r.randi() % PUTZE.size()]).darkened(_z(0.0, 0.1))
	var ziegel := DACH[_r.randi() % DACH.size()]
	var hb := b * 0.5
	var ht := t * 0.5
	var h0 := 4.2
	var h := h0 + STOCK * (stock - 1) + _z(-0.4, 0.5)
	_waende(Vector3(-hb, -16, -ht), Vector3(hb, h0, ht), ZIEGELWAND.darkened(0.08))
	_waende(Vector3(-hb + 0.06, h0, -ht + 0.06), Vector3(hb - 0.06, h, ht - 0.06), c)
	_kasten(Vector3(-hb - 0.1, h0 - 0.12, -ht), Vector3(hb + 0.1, h0 + 0.16, ht + 0.14), STEIN)
	var laeden := maxi(2, roundi(b / 3.2))
	for k in laeden:  # Läden mit Rundbogen
		_bogen(Vector3(lerpf(-hb, hb, (k + 0.5) / laeden), 0.1, ht + 0.03), Vector3.RIGHT, Vector3.BACK, 2.1, 2.3)
	var oben := h
	if art == 1:
		oben = h - 3.3
		_loggia(hb - 0.06, ht - 0.06, oben, h)
	if art == 2:
		var y := h0 + 0.5
		while y < oben - 2.6:
			var n := maxi(2, roundi(b / 2.7))
			for k in n:
				_bogen(Vector3(lerpf(-hb, hb, (k + 0.5) / n), y, ht - 0.03), Vector3.RIGHT, Vector3.BACK, 1.5, 1.4)
			y += STOCK
			_kasten(Vector3(-hb - 0.05, y - 0.42, ht - 0.1), Vector3(hb + 0.05, y - 0.22, ht + 0.14), STEIN)
		_kleine_fenster(hb - 0.06, ht - 0.06, h0, oben, false)
	else:
		_kleine_fenster(hb - 0.06, ht - 0.06, h0, oben, true)
	if not ziegelbau:
		for k in 2 + _r.randi() % 3:
			_putzloch(Vector3(_z(-0.8, 0.8) * hb, _z(h0 + 0.8, maxf(oben - 1.0, h0 + 1.0)), ht - 0.045), Vector3.RIGHT, Vector3.BACK)
		for s: float in [-1.0, 1.0]:
			_putzloch(Vector3(s * (hb - 0.045), _z(h0 + 1.0, h - 1.5), _z(-0.5, 0.5) * ht), Vector3(0, 0, -s), Vector3(s, 0, 0))
	if art == 0 and _fein:
		_balkon(hb, ht, h0 + STOCK * (1 if stock > 2 else 0) + 0.25)
	if art == 3:
		_terrasse(hb, ht, h, c)
	else:
		_flachdach(b, t, h, ht * _z(0.26, 0.36), ziegel, c)
	if _r.randf() < 0.6:  # Efeu klettert an einer Hausecke hoch
		var x := hb * (0.8 if _r.randf() < 0.5 else -0.8)
		_laub(Vector3(x, h0 + 1.2, ht + 0.12), Vector3(1.1, _z(2.0, 3.4), 0.3), 26, EFEU_T, EFEU_H)


func _flachdach(b: float, t: float, y: float, hoch: float, ziegel: Color, wand: Color) -> void:
	_satteldach(b + 0.5, t + 0.7, y, hoch, ziegel, wand)
	if not _fein:
		return
	var ht := t * 0.5 + 0.9  # Hohlziegel laufen in Reihen den Hang hinab
	var rutsch := hoch * 0.55 / (t * 0.5 + 0.35)
	var n := roundi(b / 0.8)
	for k in n + 1:
		var x := lerpf(-b * 0.5 - 0.6, b * 0.5 + 0.6, float(k) / n)
		var c := ziegel.lightened(_z(0.02, 0.14))
		var u := Vector3(x, y - rutsch + 0.24, ht)
		var o := Vector3(x, y + hoch + 0.12, 0.1)
		for s: float in [-1.0, 1.0]:
			_w.platt("matt", PackedVector3Array([u + Vector3(s * 0.13, -0.12, 0), u, o, o + Vector3(s * 0.13, -0.12, 0)]), Vector3(s, 1.0, 0.3).normalized(), c if s > 0.0 else c.darkened(0.15))


## Dunkle Öffnung mit Rundbogen und einem Kranz aus Ziegeln
func _bogen(o: Vector3, d: Vector3, n: Vector3, b: float, h: float) -> void:
	_fenster(o, d, n, b, h, true)
	if not _fein:
		return
	for k in 8:
		var p := PackedVector3Array()
		for q: Array in [[k, 0.5], [k + 1, 0.5], [k + 1, 0.64], [k, 0.64]]:
			var w: float = PI * q[0] / 8.0
			p.append(o + n * 0.05 + d * cos(w) * b * q[1] + Vector3.UP * (h + sin(w) * b * q[1]))
		_w.platt("matt", p, n, STEIN if k % 2 else ZIEGELWAND.lightened(0.12))


## Wenige kleine Fenster, jedes ein wenig anders
func _kleine_fenster(hb: float, ht: float, y0: float, y1: float, vorn: bool) -> void:
	var n := maxi(1, roundi((y1 - y0) / STOCK))
	for s in n:
		for q: Array in [[Vector3.RIGHT, Vector3.BACK, hb, ht], [Vector3.FORWARD, Vector3.RIGHT, ht, hb], [Vector3.BACK, Vector3.LEFT, ht, hb]]:
			if not vorn and q[1] == Vector3.BACK:
				continue
			var k := maxi(1, roundi(float(q[2]) * 2.0 / 2.9))
			for i in k:
				if _r.randf() < 0.24:
					continue
				var o: Vector3 = q[0] * (lerpf(-q[2], q[2], (i + 0.5) / k) + _z(-0.45, 0.45)) + q[1] * (float(q[3]) + 0.03) + Vector3.UP * (y0 + (y1 - y0) * s / n + _z(1.1, 1.5))
				if _r.randf() < 0.35:
					_bogen(o, q[0], q[1], _z(0.7, 0.95), _z(0.7, 0.95))
				else:
					_fenster(o, q[0], q[1], _z(0.5, 0.75), _z(0.7, 1.0), false)


## Abgeplatzter Putz, darunter Ziegel
func _putzloch(m: Vector3, d: Vector3, n: Vector3) -> void:
	var p := PackedVector3Array()
	var r := _z(0.5, 1.1)
	for k in 9:
		var w := TAU * k / 9.0
		p.append(m + d * cos(w) * r * _z(0.8, 1.5) + Vector3.UP * sin(w) * r * _z(0.45, 0.8))
	_w.platt("matt", p, n, ZIEGELWAND)
	for k in 5 if _fein else 0:
		var o := m + n * 0.012 + d * _z(-0.6, 0.6) * r + Vector3.UP * _z(-0.35, 0.35) * r
		_w.platt("matt", PackedVector3Array([o, o + d * 0.32, o + d * 0.32 + Vector3.UP * 0.11, o + Vector3.UP * 0.11]), n, ZIEGELWAND.lightened(0.18))


## Offener Säulengang im obersten Stock
func _loggia(hb: float, ht: float, y0: float, y1: float) -> void:
	_w.platt("matt", PackedVector3Array([Vector3(-hb + 0.4, y0 + 0.2, ht + 0.03), Vector3(hb - 0.4, y0 + 0.2, ht + 0.03), Vector3(hb - 0.4, y1 - 0.5, ht + 0.03), Vector3(-hb + 0.4, y1 - 0.5, ht + 0.03)]), Vector3.BACK, LOCH.lerp(ROT, 0.45))
	_kasten(Vector3(-hb, y0 - 0.1, ht - 0.1), Vector3(hb, y0 + 0.2, ht + 0.75), STEIN)
	_kasten(Vector3(-hb, y1 - 0.55, ht - 0.1), Vector3(hb, y1 - 0.02, ht + 0.75), STEIN)
	var n := maxi(3, roundi(hb * 2.0 / 1.9))
	for k in n + 1:
		_saeule(Vector3(lerpf(-hb + 0.3, hb - 0.3, float(k) / n), y0 + 0.2, ht + 0.42), y1 - y0 - 0.75, 0.2)


func _balkon(hb: float, ht: float, y: float) -> void:
	_kasten(Vector3(-hb + 0.5, y - 0.1, ht - 0.1), Vector3(hb - 0.5, y + 0.06, ht + 1.1), HOLZ)
	for k in 5:
		var x := lerpf(-hb + 0.6, hb - 0.7, k / 4.0)
		_kasten(Vector3(x, y, ht + 0.95), Vector3(x + 0.12, y + 2.1, ht + 1.07), HOLZ.lightened(0.08))
	for q: float in [0.5, 0.92]:
		_kasten(Vector3(-hb + 0.5, y + q, ht + 0.98), Vector3(hb - 0.5, y + q + 0.08, ht + 1.04), HOLZ.lightened(0.12))
	var c := DACH[_nr % 4]
	_w.platt("matt", PackedVector3Array([Vector3(-hb + 0.3, y + 2.05, ht + 1.3), Vector3(hb - 0.3, y + 2.05, ht + 1.3), Vector3(hb - 0.3, y + 2.6, ht - 0.05), Vector3(-hb + 0.3, y + 2.6, ht - 0.05)]), Vector3(0, 1, 0.4).normalized(), c)
	_w.platt("matt", PackedVector3Array([Vector3(-hb + 0.3, y + 1.93, ht + 1.3), Vector3(hb - 0.3, y + 1.93, ht + 1.3), Vector3(hb - 0.3, y + 2.05, ht + 1.3), Vector3(-hb + 0.3, y + 2.05, ht + 1.3)]), Vector3.BACK, c.darkened(0.25))
	_laub(Vector3(_z(-0.5, 0.5) * hb, y + 0.7, ht + 1.1), Vector3(1.2, 0.6, 0.35), 16, EFEU_T, EFEU_H)


## Garten auf dem Dach: Brüstung, Pergola mit Wein, Büsche
func _terrasse(hb: float, ht: float, h: float, c: Color) -> void:
	_kasten(Vector3(-hb - 0.12, h - 0.1, -ht - 0.12), Vector3(hb + 0.12, h + 0.15, ht + 0.12), STEIN)
	_kasten(Vector3(-hb, h + 0.1, ht - 0.3), Vector3(hb, h + 0.95, ht), c.lightened(0.1))
	for x: float in [-0.7, 0.0, 0.7]:
		for z: float in [ht - 0.9, -ht * 0.3]:
			_saeule(Vector3(x * hb, h + 0.1, z), 2.6, 0.17)
	for z: float in [ht - 0.9, ht * 0.3, -ht * 0.3]:
		_kasten(Vector3(-hb * 0.85, h + 2.7, z - 0.09), Vector3(hb * 0.85, h + 2.88, z + 0.09), HOLZ)
	_laub(Vector3(0, h + 3.0, ht * 0.3), Vector3(hb * 0.85, 0.45, ht * 0.75), 44, EFEU_T, EFEU_H)
	for s: float in [-1.0, 1.0]:
		_laub(Vector3(s * hb * 0.8, h + 1.1, ht - 0.35), Vector3(0.9, 0.7, 0.6), 16, EFEU_T, EFEU_H)


func _laub(o: Vector3, g: Vector3, n: int, tief: Color, hell: Color) -> void:
	_w.krone("blatt", o, g, n, 1.0, tief, hell, 0.6, true)


## Ummauerter Garten mit Pinien und Zypressen
func _garten(b: float, t: float) -> void:
	var hb := b * 0.5 - 0.3
	var ht := t * 0.5
	_kasten(Vector3(-hb, -16, ht - 0.5), Vector3(hb, 3.0, ht), PUTZE[1])
	_kasten(Vector3(-hb - 0.1, 3.0, ht - 0.6), Vector3(hb + 0.1, 3.25, ht + 0.1), DACH[0])
	_o._pinie_rund(_w, Vector3(_z(-0.3, 0.3) * hb, 0, -1.0), _z(1.1, 1.5), true)
	for s: float in [-0.75, 0.75]:
		_o._baum_spitz(_w, Vector3(s * hb, 0, _z(-2.0, 1.5)), _z(9.0, 14.0), true)
	for k in 3:
		_laub(Vector3(lerpf(-hb, hb, (k + 0.5) / 3.0), 3.0, ht - 0.3), Vector3(1.7, 1.0, 0.8), 22, EFEU_T, EFEU_H)


## Tempel auf hohem Unterbau, Giebel zum Platz
func _tempel(b: float, t: float) -> void:
	var hb := b * 0.5 - 0.6
	var ht := t * 0.5
	var fuss := _z(5.0, 8.0)
	var h := _z(8.0, 10.0)
	_kasten(Vector3(-hb, -16, -ht), Vector3(hb, fuss, ht), STEIN.darkened(0.08))
	_waende(Vector3(-hb + 1.0, fuss, -ht), Vector3(hb - 1.0, fuss + h, ht - 3.0), PUTZE[3])
	_fenster(Vector3(0, fuss, ht - 2.96), Vector3.RIGHT, Vector3.BACK, 2.4, h * 0.7, false)
	for k in 6:
		_saeule(Vector3(lerpf(-hb + 0.8, hb - 0.8, k / 5.0), fuss, ht - 0.9), h, 0.55)
	for s: float in [-1.0, 1.0]:
		_saeule(Vector3(s * (hb - 0.8), fuss, ht - 3.6), h, 0.55)
	_kasten(Vector3(-hb, fuss + h, -ht), Vector3(hb, fuss + h + 1.5, ht), STEIN)
	_quer(func() -> void: _satteldach(t + 0.2, hb * 2.0, fuss + h + 1.5, hb * 0.42, DACH[_nr % 4], PUTZE[2].darkened(0.1)))


## Basilika: niedrige Seitenschiffe, hohes Mittelschiff mit großen Bogenfenstern
func _halle(b: float, t: float) -> void:
	var hb := b * 0.5 - 0.3
	var ht := t * 0.5
	var h := _z(10.0, 12.0)
	var oben := h + _z(5.0, 7.0)
	var c := PUTZE[_nr % 3 * 2]
	_waende(Vector3(-hb, -16, -ht), Vector3(hb, h, ht), c)
	_kasten(Vector3(-hb - 0.25, h, -ht - 0.25), Vector3(hb + 0.25, h + 0.6, ht + 0.25), STEIN)
	_waende(Vector3(-hb, h + 0.5, -ht), Vector3(hb, oben, ht - 2.4), c.lightened(0.08))
	for k in 5:
		var x := lerpf(-hb, hb, (k + 0.5) / 5.0)
		_bogen(Vector3(x, 4.6, ht + 0.03), Vector3.RIGHT, Vector3.BACK, 1.7, 3.0)
		_bogen(Vector3(x, h + 1.5, ht - 2.37), Vector3.RIGHT, Vector3.BACK, 1.5, 1.8)
	for k in 6:
		var x := lerpf(-hb + 0.3, hb - 0.3, k / 5.0)
		_kasten(Vector3(x - 0.3, -16, ht - 0.1), Vector3(x + 0.3, h - 0.02, ht + 0.35), STEIN)
	var alt := _w.lage
	_w.lage = alt * Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.2))
	_satteldach(hb * 2.0, t - 2.4, oben, t * 0.24, DACH[(_nr + 1) % 4], c)
	_w.lage = alt


## Rundbau mit flacher Kuppel und Säulenvorhalle
func _kuppel(b: float, t: float) -> void:
	var r := minf(b * 0.5 - 0.4, t * 0.5 + 1.2)
	var h := _z(12.0, 15.0)
	var profil := [Vector2(r, -16), Vector2(r, h * 0.55), Vector2(r + 0.35, h * 0.55), Vector2(r + 0.35, h * 0.55 + 0.5), Vector2(r, h * 0.55 + 0.5), Vector2(r, h), Vector2(r + 0.4, h), Vector2(r + 0.4, h + 0.6), Vector2(r * 0.94, h + 0.6)]
	var farben := [PUTZE[2], STEIN, STEIN, STEIN, PUTZE[2], STEIN, STEIN, STEIN]
	for k in range(1, 8):
		var w := PI * 0.5 * k / 7.0
		profil.append(Vector2(r * 0.94 * cos(w), h + 0.6 + r * 0.62 * sin(w)))
		farben.append(KUPFER.darkened(0.06 * (k % 2)))
	_w.dreh("matt", profil, 20, farben)
	for k in 7:
		var w := PI * (k + 0.5) / 7.0
		var n := Vector3(cos(w), 0, sin(w))
		_fenster(n * (r + 0.06) + Vector3.UP * (h * 0.55 + 1.2), Vector3(n.z, 0, -n.x), n, 1.1, 1.6, true)
		_bogen(n * (r + 0.06) + Vector3.UP * (h * 0.55 - 5.2), Vector3(n.z, 0, -n.x), n, 2.1, 2.8)
		_saeule(n.rotated(Vector3.UP, PI / 14.0) * (r + 0.35) + Vector3.UP * (h * 0.55 - 7.0), 7.0, 0.36)
	for k in 3:
		var w := PI * (0.2 + 0.3 * k)
		_laub(Vector3(cos(w), 0, sin(w)) * (r + 0.4) + Vector3.UP * h * 0.6, Vector3(1.3, 1.6, 1.0), 22, EFEU_T, EFEU_H)
