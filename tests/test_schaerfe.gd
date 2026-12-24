extends SceneTree
## Auflösung sinkt vor der Bildrate. Godot --headless --path . -s tests/test_schaerfe.gd

var fehler := 0


func soll(ok: bool, was: String) -> void:
	if not ok:
		fehler += 1
		print("FALSCH: ", was)


func _init() -> void:
	_los.call_deferred()


## Rechnet nach, was der Regler bei gegebener Grafiklast tut: fest + voll * Skala²
func spiele(hz: float, grenze: float, fest: float, voll: float, kampf := false, stufe := 0) -> Schaerfe:
	var s := Schaerfe.new()
	root.add_child(s)
	s.ziel = hz
	s.setze(stufe)
	s.im_kampf = kampf
	for i in 100:
		var g := fest + voll * pow(Schaerfe.STUFEN[s.stufe], 2.0)
		var takt := 1000.0 / grenze
		s.bewerte(ceilf(g / takt) * takt, g)
	return s


func _los() -> void:
	var s := spiele(120, 120, 1, 4)
	soll(s.stufe == 0 and s.ziel == 120, "genug Kraft: voll und 120")
	s = spiele(120, 120, 1, 11)
	soll(s.ziel == 120 and s.stufe > 0 and s.stufe <= 4, "etwas senken für 120, Stufe %d Ziel %.0f" % [s.stufe, s.ziel])
	s = spiele(120, 120, 2, 20)
	soll(s.ziel == 60, "viel zu viel für 120: 60, Stufe %d" % s.stufe)
	soll(2 + 20 * pow(Schaerfe.STUFEN[s.stufe], 2.0) < 16.7, "60 wird gehalten")
	s = spiele(120, 60, 2, 9)
	soll(s.ziel == 60 and s.stufe <= 1, "Bildschirm auf 60 gebremst: Stufe %d Ziel %.0f" % [s.stufe, s.ziel])
	s = spiele(60, 60, 2, 25)
	soll(s.stufe >= 2 and 2 + 25 * pow(Schaerfe.STUFEN[s.stufe], 2.0) < 16.7, "60 bei schwacher Grafik, Stufe %d" % s.stufe)
	s = spiele(60, 60, 1, 2, true, 4)
	soll(s.stufe == 4, "im Kampf nie erhöhen")
	s = spiele(60, 60, 1, 2, false, 4)
	soll(s.stufe == 0, "sonst wieder voll, Stufe %d" % s.stufe)
	print("OK: alle Prüfungen bestanden" if fehler == 0 else "FEHLER: %d" % fehler)
	quit(1 if fehler else 0)
