extends RefCounted
## Forum: die Stadt dahinter. Mehrstöckige Wohnhäuser stehen Wand an Wand in vier Reihen, dazwischen Tempel, Hallen und Kuppeln.
## Reine Kulisse: einfache Flächen ohne Schatten, und nur die Seiten, die man vom Platz aus sieht.

const PUTZE: Array[Color] = [Color("e9c08a"), Color("d99a6c"), Color("f1dcb8"), Color("c67c58"), Color("e2ad72"), Color("f4e6cc"), Color("cf9270"), Color("d8b48c")]
const LAEDEN: Array[Color] = [Color("7d4a34"), Color("5c7a70"), Color("8f5a3c"), Color("a0683f")]
const STEIN := Color("ecd3ad")
const LOCH := Color("4a3a40")
const DACH: Array[Color] = [Color("cf6238"), Color("b9552f"), Color("d97a4a"), Color("a84c30")]
const HOLZ := Color("6b4430")
const KUPFER := Color("6f9c8c")

## [halbe Größe des Rings in x und z, Tiefe der Häuser, Stockwerke von, bis]
const REIHEN := [[Vector2(38, 30.5), 8.5, 4, 6], [Vector2(51, 43.5), 9.5, 5, 7], [Vector2(67, 59), 10.5, 5, 8], [Vector2(88, 79), 12.0, 5, 8]]
const STOCK := 3.0

var _w: Form
var _r := RandomNumberGenerator.new()
var _hoehe: Callable
var _nr := 0
var _fein := true  # vordere Reihen: Fensterläden und Bänke


func baue(ziel: Form, hoehe: Callable) -> void:
	_w = ziel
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
				var gross := _nr % 8 == 5
				var b := _z(14.0, 17.0) if gross else _z(7.0, 12.5)
				if halb - x - b < 7.0:
					b = halb - x
				var m := dreh * Vector3(x + b * 0.5, 0, -(g.x if quer else g.y))
				x += b
				if m.z < 0.0 and m.z > -50.0 and absf(m.x) < 15.5 + b * 0.5:  # hier steht der Haupttempel
					continue
				m.y = float(_hoehe.call(m.x, m.z)) - 0.4
				_w.lage = Transform3D(dreh * Basis(Vector3.UP, _z(-0.03, 0.03)), m)
				if gross and b < 18.0:
					[_tempel, _halle, _kuppel][_nr / 8 % 3].call(b, q[1])
				else:
					_wohnhaus(b - _z(0.0, 0.5), q[1] + _z(-0.8, 0.8), _r.randi_range(q[2], q[3]))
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
func _fenster(o: Vector3, d: Vector3, n: Vector3, b: float, h: float, bogen: bool, laden: Color) -> void:
	var p := PackedVector3Array([o - d * b * 0.5, o + d * b * 0.5, o + d * b * 0.5 + Vector3.UP * h])
	if bogen:
		for k in range(1, 5):
			var w := PI * k / 5.0
			p.append(o + d * cos(w) * b * 0.5 + Vector3.UP * (h + sin(w) * b * 0.5))
	p.append(o - d * b * 0.5 + Vector3.UP * h)
	_w.platt("matt", p, n, LOCH)
	if not _fein:
		return
	var e := o + n * 0.12 - Vector3.UP * 0.14
	var l := d * (b * 0.5 + 0.14)
	_w.platt("matt", PackedVector3Array([e - l, e + l, e + l + Vector3.UP * 0.14, e - l + Vector3.UP * 0.14]), n, STEIN)
	_w.platt("matt", PackedVector3Array([e - l + Vector3.UP * 0.14, e + l + Vector3.UP * 0.14, o + l, o - l]), Vector3.UP, STEIN.lightened(0.2))
	if laden.a > 0.0:
		for s: float in [-1.0, 1.0]:
			var m := o + d * s * b * 0.77 + n * 0.05
			_w.platt("matt", PackedVector3Array([m - d * b * 0.23, m + d * b * 0.23, m + d * b * 0.23 + Vector3.UP * h, m - d * b * 0.23 + Vector3.UP * h]), n, laden)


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

## Insula: Läden unten, darüber Wohnungen. Keine zwei haben dieselbe Breite, Höhe, Farbe und Dachform zusammen
func _wohnhaus(b: float, t: float, stock: int) -> void:
	var c := PUTZE[_r.randi() % PUTZE.size()].darkened(_z(0.0, 0.1))
	var ziegel := DACH[_r.randi() % DACH.size()]
	var art := _r.randi() % 5
	var laden := LAEDEN[_r.randi() % LAEDEN.size()] if _r.randf() < 0.65 else Color.TRANSPARENT
	var hb := b * 0.5
	var ht := t * 0.5
	var h0 := 3.8
	var h := h0 + STOCK * (stock - 1) + _z(-0.4, 0.4)
	_waende(Vector3(-hb, -5, -ht), Vector3(hb, h0, ht), STEIN.darkened(0.12))
	_waende(Vector3(-hb + 0.06, h0, -ht + 0.06), Vector3(hb - 0.06, h, ht - 0.06), c)
	_kasten(Vector3(-hb - 0.12, h0 - 0.15, -ht), Vector3(hb + 0.12, h0 + 0.2, ht + 0.16), STEIN)
	_stockwerke(hb - 0.06, ht - 0.06, h0, h, laden)
	if art == 0 and stock > 4:  # zurückgesetztes Obergeschoss mit Dachterrasse
		_kasten(Vector3(-hb - 0.15, h - 0.1, -ht - 0.15), Vector3(hb + 0.15, h + 0.75, ht + 0.15), c.lightened(0.12))
		var kb := hb * _z(0.55, 0.75)
		var kt := ht * 0.6
		var alt := _w.lage
		_w.lage = alt * Transform3D(Basis.IDENTITY, Vector3((hb - kb) * (1.0 if _nr % 2 else -1.0), 0, -ht + kt))
		_waende(Vector3(-kb, h, -kt), Vector3(kb, h + 3.6, kt), c.lightened(0.08))
		_stockwerke(kb, kt, h + 0.4, h + 3.6, Color.TRANSPARENT)
		_satteldach(kb * 2.0, kt * 2.0, h + 3.6, kt * 0.62, ziegel, c)
		_w.lage = alt
	elif art == 1 or b < 8.0:  # Giebel zum Platz
		_quer(func() -> void: _satteldach(t - 0.12, b - 0.12, h, hb * _z(0.42, 0.6), ziegel, c))
	elif art == 2 and b > t + 0.5:
		_w.dach(b + 1.1, t + 1.1, h, _z(1.8, 2.6), ziegel, ziegel.darkened(0.3), HOLZ, true)
	else:
		_satteldach(b - 0.12, t - 0.12, h, ht * _z(0.4, 0.62), ziegel, c)
	if art == 3 and _fein:  # Holzbalkon über die ganze Breite
		var y := h0 + STOCK * (1 + _r.randi() % (stock - 2))
		_kasten(Vector3(-hb + 0.3, y - 0.05, ht - 0.1), Vector3(hb - 0.3, y + 0.12, ht + 1.0), HOLZ)
		_kasten(Vector3(-hb + 0.3, y + 0.85, ht + 0.9), Vector3(hb - 0.3, y + 0.97, ht + 1.0), HOLZ.lightened(0.1))
		for k in 9:
			var x := lerpf(-hb + 0.35, hb - 0.45, k / 8.0)
			_kasten(Vector3(x, y + 0.1, ht + 0.91), Vector3(x + 0.1, y + 0.87, ht + 0.99), HOLZ)


## Fensterreihen vorn und an beiden Seiten
func _stockwerke(hb: float, ht: float, y0: float, y1: float, laden: Color) -> void:
	var n := maxi(1, roundi((y1 - y0) / STOCK))
	var bogen := _r.randf() < 0.35
	var fb := _z(0.85, 1.15)
	for s in n:
		var y := y0 + (y1 - y0) * s / n + 0.95
		var fh := 1.35 if s < n - 1 or n == 1 else 1.0
		for q: Array in [[Vector3.RIGHT, Vector3.BACK, hb, ht], [Vector3.FORWARD, Vector3.RIGHT, ht, hb], [Vector3.BACK, Vector3.LEFT, ht, hb]]:
			var k := maxi(1, roundi(float(q[2]) * 2.0 / 2.5))
			for i in k:
				if _r.randf() < 0.07:
					continue
				var o: Vector3 = q[0] * lerpf(-q[2], q[2], (i + 0.5) / k) + q[1] * (float(q[3]) + 0.03) + Vector3.UP * y
				_fenster(o, q[0], q[1], fb, fh, bogen, laden)


## Tempel auf hohem Unterbau, Giebel zum Platz
func _tempel(b: float, t: float) -> void:
	var hb := b * 0.5 - 0.6
	var ht := t * 0.5
	var fuss := _z(5.0, 8.0)
	var h := _z(8.0, 10.0)
	_kasten(Vector3(-hb, -5, -ht), Vector3(hb, fuss, ht), STEIN.darkened(0.08))
	_waende(Vector3(-hb + 1.0, fuss, -ht), Vector3(hb - 1.0, fuss + h, ht - 3.0), PUTZE[3])
	_fenster(Vector3(0, fuss, ht - 2.96), Vector3.RIGHT, Vector3.BACK, 2.4, h * 0.7, false, Color.TRANSPARENT)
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
	_waende(Vector3(-hb, -5, -ht), Vector3(hb, h, ht), c)
	_kasten(Vector3(-hb - 0.25, h, -ht - 0.25), Vector3(hb + 0.25, h + 0.6, ht + 0.25), STEIN)
	_waende(Vector3(-hb, h + 0.5, -ht), Vector3(hb, oben, ht - 2.4), c.lightened(0.08))
	for k in 5:
		var x := lerpf(-hb, hb, (k + 0.5) / 5.0)
		_fenster(Vector3(x, 4.6, ht + 0.03), Vector3.RIGHT, Vector3.BACK, 1.7, 3.0, true, Color.TRANSPARENT)
		_fenster(Vector3(x, h + 1.5, ht - 2.37), Vector3.RIGHT, Vector3.BACK, 1.5, 1.8, true, Color.TRANSPARENT)
	for k in 6:
		var x := lerpf(-hb + 0.3, hb - 0.3, k / 5.0)
		_kasten(Vector3(x - 0.3, -5, ht - 0.1), Vector3(x + 0.3, h - 0.02, ht + 0.35), STEIN)
	var alt := _w.lage
	_w.lage = alt * Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.2))
	_satteldach(hb * 2.0, t - 2.4, oben, t * 0.24, DACH[(_nr + 1) % 4], c)
	_w.lage = alt


## Rundbau mit flacher Kuppel und Säulenvorhalle
func _kuppel(b: float, t: float) -> void:
	var r := minf(b * 0.5 - 0.4, t * 0.5 + 1.2)
	var h := _z(12.0, 15.0)
	var profil := [Vector2(r, -5), Vector2(r, h * 0.55), Vector2(r + 0.35, h * 0.55), Vector2(r + 0.35, h * 0.55 + 0.5), Vector2(r, h * 0.55 + 0.5), Vector2(r, h), Vector2(r + 0.4, h), Vector2(r + 0.4, h + 0.6), Vector2(r * 0.94, h + 0.6)]
	var farben := [PUTZE[2], STEIN, STEIN, STEIN, PUTZE[2], STEIN, STEIN, STEIN]
	for k in range(1, 8):
		var w := PI * 0.5 * k / 7.0
		profil.append(Vector2(r * 0.94 * cos(w), h + 0.6 + r * 0.62 * sin(w)))
		farben.append(KUPFER.darkened(0.06 * (k % 2)))
	_w.dreh("matt", profil, 20, farben)
	for k in 7:
		var w := PI * (k + 0.5) / 7.0
		var n := Vector3(cos(w), 0, sin(w))
		_fenster(n * (r + 0.06) + Vector3.UP * (h * 0.55 + 1.2), Vector3(n.z, 0, -n.x), n, 1.1, 1.6, true, Color.TRANSPARENT)
