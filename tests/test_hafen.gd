extends SceneTree
## Die Wege über die Dächer im Hafen: Tritt, Ostdach, Dach im Nordosten, Gang im Torhaus, Westdach und zurück.
## Godot --headless --path . -s tests/test_hafen.gd

const DT := 1.0 / 120.0

var _fehler := 0


func _init() -> void:
	# Name, Start, Ziel, Absprung: [Achse, Wert]
	for q: Array in [["Boden auf den Tritt", Vector3(13.3, 0, 8.8), Vector3(13.3, 1.35, 5), [2, 7.4]], ["Tritt aufs Ostdach", Vector3(13.3, 1.35, 6.0), Vector3(13.3, 2.58, 0), [2, 4.35]],
			["Ostdach zum Nordostdach", Vector3(15.5, 2.6, -2.5), Vector3(5, 2.6, -2.9), [0, 11.7]], ["Nordostdach in den Gang", Vector3(4.2, 2.6, -4.4), Vector3(-2.3, 2.6, 2.2), [0, 1.75]],
			["Gang aufs Westdach", Vector3(-2.5, 2.6, 2.4), Vector3(-13, 2.6, 2.4), [0, -7.9]], ["Westdach in den Gang", Vector3(-15.5, 2.6, 2.2), Vector3(-5, 2.6, 2.5), [0, -11.7]]]:
		var o := _springe(q[1], q[2], q[3])
		var ok: bool = Vector2(o.x - q[2].x, o.z - q[2].z).length() < 0.7 and o.y > q[2].y - 0.05
		if not ok:
			_fehler += 1
		print("ok     " if ok else "FALSCH ", q[0], ": ", o)
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


## Mit Anlauf abspringen und die Taste gegen die Kante halten. Gibt die Stelle am Ziel zurück, sonst die letzte.
func _springe(von: Vector3, nach: Vector3, ab: Array) -> Vector3:
	var d := Duell.new(Karte.lade("hafen"))
	d.beginne()
	d._setze(Duell.KAMPF, 0.0)
	d.spieler[1].fern = true
	d.spieler[1].ort = Vector3(-15, 0, -14)
	var s := d.spieler[0]
	var r := nach - von
	s.neu(von, atan2(-r.x, -r.z))
	s.lauf = Vector2(0, 1)
	s.will_sprint = true
	var seit := -1.0
	for i in 360:
		if seit >= 0.0 or (s.ort[ab[0]] - ab[1]) * signf(r[ab[0]]) >= 0.0:
			seit = maxf(seit, 0.0) + DT
		s.will_springen = seit > 0.0 and seit < 0.9
		d.tick(DT)
		if Vector2(s.ort.x - nach.x, s.ort.z - nach.z).length() < 0.6:
			break
	return s.ort
