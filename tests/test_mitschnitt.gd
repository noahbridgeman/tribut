extends SceneTree
## Mitschnitt der Spielweise und seine Auswertung.
## HOME=<leerer Ordner> godot --headless --path . -s tests/test_mitschnitt.gd

const Verhalten := preload("res://werkzeuge/verhalten.gd")
const M = preload("res://logik/mitschnitt.gd")
const DT := 1.0 / 60.0
var _fehler := 0


func _init() -> void:
	_los.call_deferred()


func _los() -> void:
	_datei()
	_kennzahlen()
	var e: Variant = load("res://oberflaeche/einstellungen.gd").new()  # erst hier, vorher kennt Godot Netz noch nicht
	pruefe(not e.mitschnitt, "von selbst aus")
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


func pruefe(ok: bool, t: String) -> void:
	if not ok:
		_fehler += 1
		print("FALSCH ", t)


func _spiele(saat: int, pfad: String, mit: bool) -> Array:
	var d := Duell.new(Karte.lade("rom"))
	d.zufall.seed = saat
	d.ziel = 2
	d.beginne()
	var bots := [Bot.new(d, 0, "schwer"), Bot.new(d, 1, "mittel")]
	bots[0].saat(saat)
	bots[1].saat(saat + 50)
	var m := Mitschnitt.new(d, 0, "mittel", pfad) if mit else null
	var t := 0.0
	while d.phase != Duell.ENDE and t < 300.0:
		t += DT
		for b: Bot in bots:
			b.entscheide(DT)
			b.denke(DT)
		d.tick(DT)
		if m:
			m.nimm(DT)
	if m:
		m.warte()
	return [d.punkte, t, d.spieler[0].schuesse, d.spieler[0].treffer]


func _datei() -> void:
	var pfad := Mitschnitt.neue_datei()
	var mit := _spiele(3, pfad, true)
	pruefe(mit == _spiele(3, "", false), "Mitschreiben ändert das Duell nicht")
	var l := Mitschnitt.lies(pfad)
	pruefe(l.size() == mit[0][0] + mit[0][1], "eine Zeile je Runde: %d" % l.size())
	var schuesse := 0
	for r in l:
		pruefe(Verhalten.vergleichbar(r), "Runde vergleichbar")
		var b: Array = r["bilder"]
		pruefe(b.all(func(x: Array) -> bool: return x.size() == Mitschnitt.SPALTEN), "alle Spalten da")
		var takt: float = (b[-1][0] - b[0][0]) / 1000.0 / (b.size() - 1)
		pruefe(absf(takt - Mitschnitt.TAKT) < 0.002, "Takt %.4f" % takt)
		for x: Array in r["ereignisse"]:
			schuesse += int(x[2]) if x[1] == "schuss" else 0
	pruefe(schuesse == mit[2], "alle Schüsse: %d von %d" % [schuesse, mit[2]])
	var f := FileAccess.open(pfad, FileAccess.READ_WRITE)
	f.seek_end()
	f.store_string("{\"fassung\":1, kaputt\n")
	f.close()
	pruefe(Mitschnitt.lies(pfad).size() == l.size(), "kaputte Zeile fällt weg")
	DirAccess.remove_absolute(pfad)


## Eine ausgedachte Runde, bei der jede Zahl bekannt ist: Nach 1 s taucht der Gegner 10 m voraus auf, das Fadenkreuz ist 0,3 daneben.
## 0,3 s später sitzt es, 0,5 s danach fällt für 0,2 s der erste Schuss. Ab 2 s ist der Gegner weg, man geht hin.
func _kennzahlen() -> void:
	var bilder := []
	for i in 151:
		var t := i * 1000 / 30
		var da := t >= 1000 and t < 2000
		var k: int = M.BODEN
		if t >= 1500 and t < 1700:
			k |= M.FEUERN
		k |= (M.RECHTS if t < 1300 or t >= 1800 else M.LINKS) if da else M.VOR
		var vor := 0 if t < 2000 else mini(800, (t - 2000) / 3)
		bilder.append([t, 0, 0, -vor, 300 if t < 1300 else 0, 0, 0, k, 100, 20, 1, 0, 0, -1000, 0, int(da)])
	var pitch := atan2(Werte.HOEHE * 0.66 - Werte.AUGE, 10.0)
	for b: Array in bilder:
		b[M.PITCH] = roundi(pitch * 1000.0)
	var r := {"ich": 0, "waffen": ["wolf", "wolf"], "sieg": 1, "bilder": bilder, "ereignisse": [[1500, "schuss", 2], [1500, "trifft", 30, 1]]}
	var e := Verhalten.messe([r])
	for soll: Array in [["vorher", rad_to_deg(0.3), 0.3], ["drauf", 0.3, 0.04], ["reaktion", 0.5, 0.04], ["daneben", 0.0, 0.2], ["salve", 0.2, 0.04],
			["quote", 50.0, 0.1], ["kopf", 100.0, 0.1], ["weite", 10.0, 0.01], ["wechsel", 0.5, 0.04], ["seitlich", 100.0, 0.1], ["nachsetzen", 100.0, 0.1], ["steht_sonst", 0.0, 0.1]]:
		pruefe(absf(e[soll[0]] - soll[1]) <= soll[2], "%s: %.3f statt %.3f" % [soll[0], e[soll[0]], soll[1]])
