extends SceneTree
## Dreht die Hand gleichmäßig, muss sich auch der Blick in jedem Bild gleich weit drehen.
## Godot --headless --path . -s res://tests/test_maus.gd

var fehler := 0


func soll(ok: bool, was: String) -> void:
	if not ok:
		fehler += 1
		print("FEHLER: ", was)


func _init() -> void:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 5
	for hz: float in [60.0, 120.0]:
		for maus: float in [62.0, 90.0, 125.0, 500.0, 1000.0]:
			var f := Mausfluss.new()
			var t := 0.0
			var n := 0
			var roh: Array[float] = []
			var glatt: Array[float] = []
			var summe := 0.0
			var hoechstens := 0.0
			for b in int(hz * 6):
				t = (b + 1) / hz + zufall.randf_range(-0.0007, 0.0007)  # Bilder werden nie ganz gleichmäßig begonnen
				var k := 0
				while (n + 1) / maus <= t:
					n += 1
					k += 1
					f.dazu(Vector2(1000.0 / maus, 0))
				var x := f.nimm(1.0 / hz).x
				summe += x
				hoechstens = maxf(hoechstens, n * 1000.0 / maus - summe)
				if b > hz:
					roh.append(k * 1000.0 / maus)
					glatt.append(x)
			var a := _schwankung(roh)
			var z := _schwankung(glatt)
			print("%3d Hz, Maus %4d/s: vorher %5.1f %%, jetzt %4.1f %%, Rückstand höchstens %.1f ms" % [hz, maus, a * 100, z * 100, hoechstens])
			soll(z < 0.06 and z <= a, "ungleichmäßig")
			soll(hoechstens <= maxf(1000.0 / maus, 4.0) + 0.01, "zu spät")
			for i in 10:
				summe += f.nimm(1.0 / hz).x
			soll(absf(summe - n * 1000.0 / maus) < 0.01, "Bewegung verloren")
	print("FEHLER" if fehler else "OK")
	quit(mini(fehler, 1))


## Mittlere Abweichung vom Durchschnitt
func _schwankung(l: Array[float]) -> float:
	var m := 0.0
	for x in l:
		m += x / l.size()
	var q := 0.0
	for x in l:
		q += (x - m) * (x - m) / l.size()
	return sqrt(q) / m
