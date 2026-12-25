extends SceneTree
## Toskana: Aus jedem Fenster im Obergeschoss und über jedes Geländer kommt man mit einem normalen Sprung.
## Rechnet mit der echten Bewegung des Spiels. Godot --headless --path . -s tests/test_toskana.gd

const Plan := preload("res://logik/toskana_plan.gd")
var _fehler := 0
var _zahl := 0


func _init() -> void:
	var soll := Plan.kaesten()
	var k := Karte.lade("toskana")
	var da := 0
	for q: Array in soll:
		for i in k.fest:
			if k.arten[i] == q[6] and k.kern_von[i].distance_to(Vector3(q[0], q[2], q[4])) < 0.002 and k.kern_bis[i].distance_to(Vector3(q[1], q[3], q[5])) < 0.002:
				da += 1
				break
	_pruefe(da == soll.size(), "Kartendaten passen nicht zum Plan (%d von %d), werkzeuge/toskana_kaesten.gd laufen lassen" % [da, soll.size()])
	for h: Array in Plan.HAEUSER:
		for w: Array in Plan.WAENDE:
			for l: Array in w[7]:
				if w[4] > 2.0 and l[5] == "fenster":
					for u: float in [-0.2, 0.0, 0.2]:
						var a := Vector3(w[1], w[4], l[0] + u) if w[0] == 2 else Vector3(l[0] + u, w[4], w[1])
						var n := Vector3(w[6], 0, 0) if w[0] == 2 else Vector3(0, 0, w[6])
						_spring(k, h, a, n, "Fenster")
		for t: Array in Plan.TEILE:
			if t[0] != "balkon" or t[3] < 2.8:
				continue
			var quer := 0 if t[2] - t[1] < t[6] - t[5] else 2
			var von := Vector3(t[1], t[3], t[5])
			var bis := Vector3(t[2], t[3], t[6])
			for u: float in [0.3, 0.5, 0.7]:
				var a := von.lerp(bis, u)
				var lang := 2 - quer  # Platz für den Körper neben Wand und Ecke
				a[lang] = clampf(a[lang], von[lang] + 0.6, bis[lang] - 0.6) if bis[lang] - von[lang] > 0.8 else bis[lang] - 0.38
				a[quer] = (von[quer] + bis[quer]) * 0.5
				var n := Vector3.ZERO  # hinüber heißt: weg vom Boden, hinunter
				n[quer] = -1.0 if a.x < -5.0 else (1.0 if quer == 2 else -1.0)
				if a.x < -5.0 and quer == 2 and t[5] > 0.0:
					n[quer] = 1.0
				_spring(k, h, a, n, "Geländer")
	print("OK: alle Prüfungen bestanden (%d Sprünge)" % _zahl if _fehler == 0 else "FEHLER: %d von %d" % [_fehler, _zahl])
	quit(mini(_fehler, 100))


## Aus dem Stand anlaufen, kurz vor dem Hindernis springen, drüben tiefer ankommen
func _spring(k: Karte, h: Array, a: Vector3, n: Vector3, was: String) -> void:
	for ab: float in [0.9, 0.6]:  # früh und spät abgesprungen
		var d := Duell.new(k)
		d.beginne()
		d._setze(Duell.KAMPF, 0.0)
		var s := d.spieler[0]
		var dreh := Basis(Vector3.UP, deg_to_rad(h[2]))
		var mitte := Vector3(h[0], 0, h[1])
		var weg := dreh * n
		s.ort = mitte + dreh * (a - n * 1.35) + Vector3.UP * 0.02
		s.tempo = Vector3.ZERO
		s.yaw = atan2(-weg.x, -weg.z)
		d.spieler[1].ort = Vector3(0, 0, 9)
		var ziel := mitte + dreh * a
		var drueben := false
		for i in 150:
			var vor := (s.ort - ziel).dot(weg)
			s.lauf = Vector2(0, 1) if vor < 1.2 else Vector2.ZERO
			s.will_springen = vor > -ab and vor < 0.0
			d.tick(1.0 / 60.0)
			drueben = drueben or (vor > 0.5 and s.ort.y < 2.7)
		_zahl += 1
		_pruefe(drueben, "%s bei %s (Haus %s, Absprung %.1f m davor): kommt nicht hinüber, steht bei %s" % [was, a, h[0], ab, s.ort])


func _pruefe(ok: bool, t: String) -> void:
	if not ok:
		_fehler += 1
		print("FALSCH ", t)
