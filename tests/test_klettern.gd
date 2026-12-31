extends SceneTree
## Hochziehen an Kanten und Schwung durch Fenster, ohne Bild.
## Godot --headless --path . -s tests/test_klettern.gd

const DT := 1.0 / 120.0

var _fehler := 0


func _init() -> void:
	for q: Array in [[1.5, 1.0, "wand", true], [1.8, 1.0, "wand", true], [1.95, 1.0, "wand", true], [2.15, 1.0, "wand", false],
			[1.95, 0.05, "wand", false], [1.8, 1.0, "luft", false], [1.8, 1.0, "baum", false]]:
		var s := _laufe(_block(q[0], q[2]), Vector3(0, 0, 2.5), 0.0, q[1], 1.6)
		pruefe((absf(s.ort.y - float(q[0])) < 0.01) == q[3], "%s %.2f m, Springen %.2f s gehalten: Füße bei %.2f" % [q[2], q[0], q[1], s.ort.y])
	var unter_dach := _block(1.8, "wand")
	unter_dach._dazu("decke", Vector3(-4, 3.2, -4), Vector3(4, 3.4, 4))
	unter_dach.fest = 2
	pruefe(_laufe(unter_dach, Vector3(0, 0, 2.5), 0.0, 1.0, 1.6).ort.y < 1.5, "ohne Platz zum Stehen bleibt man unten")
	_waffe_ruht()
	_fenster()
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(1 if _fehler else 0)


func pruefe(ok: bool, t: String) -> void:
	if not ok:
		_fehler += 1
	print("ok    " if ok else "FALSCH ", t)


func _block(hoch: float, art: String) -> Karte:
	var k := Karte.new()
	k.id = "klettertest"
	k.halb_x = 10.0
	k.halb_z = 10.0
	k.starts = [[[0, 5], [2, 5], [-2, 5], [4, 5], [-4, 5], [6, 5]], [[0, -6], [2, -6], [-2, -6], [4, -6], [-4, -6], [6, -6]]]
	k._dazu(art, Vector3(-4, 0, -4), Vector3(4, hoch, 0))
	k.fest = 1
	return k


## Anlaufen, kurz vor der Wand springen und die Taste so lange halten
func _laufe(k: Karte, von: Vector3, yaw: float, halten: float, dauer: float) -> Spieler:
	var d := _duell(k)
	var s := d.spieler[0]
	s.neu(von, yaw)
	s.lauf = Vector2(0, 1)
	var t := 0.0
	while t < dauer and not (t > 0.6 and s.boden and s.ort.y > 1.0):
		s.will_springen = t > 0.3 and t < 0.3 + halten
		d.tick(DT)
		t += DT
	return s


func _duell(k: Karte) -> Duell:
	var d := Duell.new(k)
	d.beginne()
	d._setze(Duell.KAMPF, 0.0)
	d.spieler[1].fern = true
	d.spieler[1].ort = Vector3(k.halb_x - 0.5, 0, k.halb_z - 0.5)
	return d


func _waffe_ruht() -> void:
	var d := _duell(_block(1.9, "wand"))
	var s := d.spieler[0]
	s.neu(Vector3(0, 0, 1), 0.0)
	s.lauf = Vector2(0, 1)
	s.will_springen = true
	var war := false
	var schuesse := 0
	for i in 120:
		d.tick(DT)
		if s.klettert:
			s.will_feuern = true
			war = true
			schuesse = s.schuesse
	pruefe(war and schuesse == 0, "beim Hochziehen wird nicht geschossen")


## Durch je ein Fenster in beide Richtungen: aufrecht hinlaufen, springen, drüben auf den Beinen und im Freien ankommen
func _fenster() -> void:
	for q: Array in [["toskana", Vector3(-14.8, 0.9, -8.9)], ["wald", Vector3(-9.1, 3.25, 7.9)], ["neapolis", Vector3(18.35, 0.8, 6.7)], ["neapolis", Vector3(-36.55, 2.4, 5.0)], ["thermen", Vector3(15.6, 0.95, 12.65)]]:
		var k := Karte.lade(q[0])
		var gut := {}
		for w in 4:
			var yaw := w * PI / 2.0
			var vor := Vector2(-sin(yaw), -cos(yaw))
			for p in Wegenetz.von(k).punkte:
				if gut.has(w):
					break
				var ab := Vector2(q[1].x - p.x, q[1].z - p.z)
				if ab.dot(vor) < 0.6 or ab.dot(vor) > 1.3 or absf(ab.cross(vor)) > 0.45 or absf(p.y + 1.0 - q[1].y) > 0.5 or not k.fenster(p, vor, p.y + Werte.KANTE_HOCH):
					continue
				var d := _duell(k)
				var s := d.spieler[0]
				s.neu(p, yaw)
				s.lauf = Vector2(0, 1)
				var durch := false
				var zeit := 0.0
				for i in 180:
					s.will_springen = i < 12
					d.tick(DT)
					durch = durch or s.klettert and s.durch
					zeit += DT if s.klettert else 0.0
				var drueben := Vector2(s.ort.x - q[1].x, s.ort.z - q[1].z).dot(vor)
				gut[w] = durch and drueben > 0.3 and s.boden and k.hoechste(s.ort.x, s.ort.y + 0.01, s.ort.z, s.hoehe()) < 0.0 and zeit < 0.8
				pruefe(gut[w], "%s, Fenster bei %s, Blick %d°: %.2f s, drüben %.1f m" % [q[0], q[1], w * 90, zeit, drueben])
		pruefe(gut.size() >= (1 if q[0] == "wald" else 2), "%s, Fenster bei %s: in %d Richtungen offen" % [q[0], q[1], gut.size()])
