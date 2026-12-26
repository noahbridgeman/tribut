extends RefCounted
## Forum: Baustelle statt Häuschen. Große Marmorblöcke bilden zwei Wände mit offenem Durchgang, darüber liegen Balken und ein
## Stapel Platten mit Seilen. Füllt genau die Kästen „hallenwand“, „hallendecke“, „hallendach“ und „rohplatte“ aus karten.json.
## Etwas anderes an dieser Stelle braucht nur dieselben drei Funktionen.

const ROH: Array[Color] = [Color("cda87c"), Color("dcbd92"), Color("ecd4b0")]
const HELL := Color("fff0d8")
const TIEF := Color("6f5742")
const SEIL := Color("b08a52")


## Eine Seite: drei Lagen Blöcke zwischen Holzpfosten
static func wand(o: Neubild, a: Vector3, b: Vector3) -> void:
	var f := o.f
	o._glatt("matt", a + Vector3(0.05, 0, 0.03), b - Vector3(0.05, 0.02, 0.03), TIEF.darkened(0.2), TIEF)
	var y := -0.04
	for lage in 3:
		var y1: float = [0.98, 1.8, b.y - 0.01][lage]
		var teile: Array = [[0.0, 0.3, 0.68, 1.0], [0.0, 0.18, 0.5, 0.82, 1.0], [0.0, 0.36, 0.7, 1.0]][lage]
		for k in teile.size() - 1:
			var x0 := lerpf(a.x, b.x, teile[k]) + 0.008
			var x1 := lerpf(a.x, b.x, teile[k + 1]) - 0.008
			var v := f.z(-0.025, 0.025)
			var ton: Color = ROH[(k + lage * 2) % 3].darkened(f.z(0.0, 0.07))
			o._block(Vector3(x0, y + 0.006, a.z - 0.035 + v), Vector3(x1, y1 - 0.006, b.z + 0.035 + v), ton, HELL, 0.04)
			var m := (x0 + x1) * 0.5 + f.z(-0.12, 0.12)
			var ym := (y + y1) * 0.5
			for s: float in [-1.0, 1.0]:
				var z := (b.z + 0.035 if s > 0.0 else a.z - 0.035) + v
				if (k + lage) % 2:  # Hebeloch
					o._glatt("matt", Vector3(m - 0.045, ym - 0.08, minf(z, z + s * 0.004)), Vector3(m + 0.045, ym + 0.08, maxf(z, z + s * 0.004)), TIEF.darkened(0.45), TIEF.darkened(0.45))
				else:  # stehen gelassene Bosse zum Heben
					o._block(Vector3(m - 0.09, ym - 0.07, minf(z - s * 0.02, z + s * 0.05)), Vector3(m + 0.09, ym + 0.07, maxf(z - s * 0.02, z + s * 0.05)), ton, HELL, 0.025)
		y = y1
	var mz := (a.z + b.z) * 0.5
	for x: float in [a.x + 0.09, lerpf(a.x, b.x, 0.5), b.x - 0.09]:
		o._balken_grob(Vector3(x, -0.05, mz), Vector3(x, b.y + 0.03, mz), 0.2, 0.26, 0.0, Vector3.BACK)


## Decke des Durchgangs und der Stapel darauf. a, b: der Kasten „hallendecke“
static func dach(o: Neubild, a: Vector3, b: Vector3) -> void:
	var f := o.f
	o._decke(Vector3(a.x, a.y + 0.07, a.z), Vector3(b.x, a.y + 0.17, b.z))
	o._bohlen(Vector3(a.x + 0.02, a.y + 0.05, a.z), Vector3(b.x - 0.02, a.y + 0.14, b.z), 2, 0.3, Neubild.EICHE_HELL)
	var n := 6
	for k in n:  # Querbalken tragen die Blöcke
		var x := lerpf(a.x + 0.1, b.x - 0.1, k / (n - 1.0))
		o._balken_grob(Vector3(x, a.y + 0.12, a.z + 0.02), Vector3(x, a.y + 0.12, b.z - 0.02), 0.2, 0.22)
	o._glatt("matt", Vector3(a.x, a.y + 0.13, a.z), Vector3(b.x, 3.07, b.z), TIEF.darkened(0.3), TIEF)
	for z: float in [a.z - 0.02, b.z + 0.02]:
		o._balken_grob(Vector3(a.x - 0.14, 2.9, z), Vector3(b.x + 0.14, 2.9, z), 0.24, 0.35)
	for x: float in [a.x - 0.03, b.x + 0.03]:
		o._balken_grob(Vector3(x, 2.9, a.z + 0.1), Vector3(x, 2.9, b.z - 0.1), 0.2, 0.33)
	var m := (a + b) * 0.5
	var l := (b.x - a.x) * 0.5 + 0.28
	var weit := (b.z - a.z) * 0.5 + 0.34
	for lage in 5:  # Maße wie „hallendach“ in werkzeuge/forum_kaesten.gd
		var halb := weit * (1.0 - 0.2 * lage / 0.95)
		var y := 3.08 + 0.2 * lage
		var teile: Array = [[0.0, 0.34, 0.63, 1.0], [0.0, 0.52, 1.0], [0.0, 0.27, 0.72, 1.0], [0.0, 0.45, 1.0], [0.0, 0.6, 1.0]][lage]
		for k in teile.size() - 1:
			var v := f.z(-0.07, 0.07)  # nicht ganz bündig, sonst sieht es wie ein Dach aus
			var ton: Color = ROH[(k * 2 + lage) % 3].darkened(f.z(0.0, 0.16))
			o._block(Vector3(m.x + lerpf(-l, l, teile[k]) + 0.018, y - 0.004, m.z - halb + v), Vector3(m.x + lerpf(-l, l, teile[k + 1]) - 0.018, y + 0.19 + 0.002 * k, m.z + halb + v), ton, HELL, 0.03)
	for u: float in [-0.52, 0.4]:  # Seile über den Stapel
		var x := m.x + l * u
		var p := [Vector3(x, 2.74, m.z - weit + 0.08), Vector3(x, 3.3, m.z - weit - 0.03), Vector3(x, 4.1, m.z - weit * 0.17), Vector3(x, 4.1, m.z + weit * 0.17), Vector3(x, 3.3, m.z + weit + 0.03), Vector3(x, 2.74, m.z + weit - 0.08)]
		f.rohr("matt", p, [0.035, 0.035, 0.035, 0.035, 0.035, 0.035], 6, SEIL, SEIL.lightened(0.15))


## Ein paar massive Blöcke neben dem Eingang, unten einer ganz groß, oben kleinere, alle etwas verdreht.
## Sie stehen je Seite bis 11 cm über den Kasten hinaus: Näher kommt dort niemand heran, und Kugeln trifft der Kasten dahinter.
static func platte(o: Neubild, a: Vector3, b: Vector3) -> void:
	var f := o.f
	var hin := f.lage
	var m := (a + b) * 0.5
	var l := (b.x - a.x) * 0.5
	var gross := f.z(1.2, 1.5)
	var teilung := f.z(-0.25, 0.25) * l
	var ganz := b.y - 0.01
	for q: Array in [[-l, l, -0.05, gross, 0.13], [-l + 0.03, teilung - 0.012, gross - 0.004, ganz - 0.02, 0.1], [teilung + 0.012, l - 0.01, gross - 0.004, ganz, 0.115]]:
		var x: float = (q[0] + q[1]) * 0.5
		var hb: float = (q[1] - q[0]) * 0.5
		var d: float = q[4]
		f.lage = hin * Transform3D(Basis(Vector3.UP, f.z(0.012, 0.03) * (1.0 if f.wuerfel.randf() < 0.5 else -1.0)), Vector3(m.x + x, 0, m.z))
		o._block(Vector3(-hb, q[2], -d), Vector3(hb, q[3], d), ROH[o.wuerfel(3)].darkened(f.z(0.0, 0.1)), HELL, 0.05)
		if hb > l * 0.5:
			var y := (float(q[2]) + float(q[3])) * 0.5 + 0.1
			o._glatt("matt", Vector3(-0.05, y - 0.09, -d - 0.004), Vector3(0.05, y + 0.09, d + 0.004), TIEF.darkened(0.45), TIEF.darkened(0.45))
	f.lage = hin
