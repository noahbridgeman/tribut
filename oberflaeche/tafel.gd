class_name Tafel
extends Control
## Übersicht über alle Spieler, solange man die Taste hält: nach Teams getrennt, das eigene zuerst. Die Zahlen gelten für die ganze Serie.

const BREITE := 780.0
const ZEILE := 34.0
const KOPF := 78.0  # Titel und Beschriftung der Spalten
const TEAM := 42.0
const LUFT := 16.0  # zwischen den Teams
const RAND := 28.0
const GRUND := Color(0.08, 0.05, 0.04, 0.8)

var duell: Duell
var ich := 0
var namen := []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Mosaik.fein(self)
	hide()


func zeige(d: Duell, wer: int, namen_: Array) -> void:
	duell = d
	ich = wer
	namen = namen_
	queue_redraw()


## Kills je Tod, ohne Tod einfach die Kills
static func kd(kills: int, tode: int) -> String:
	return Waffentafel.komma(float(kills) / maxi(1, tode), 2 if kills % maxi(1, tode) else 1)


## [Beschriftung, rechte Kante], von links nach rechts
static func spalten(d: Duell) -> Array:
	var l := ["Kills", "Tode", "K/D", "Schaden", "Treffer", "Kopf"]
	if d.regeln.mit_flagge():
		l.insert(3, "Flaggen")
	var weit := (BREITE - 2.0 * RAND - 190.0) / l.size()
	return range(l.size()).map(func(i: int) -> Array: return [l[i], BREITE - RAND - (l.size() - 1 - i) * weit])


## Die Zeilen eines Teams: { name, zahlen, lebt, ich }. Die Horde der Belagerung steht in einer Zeile.
static func zeilen(d: Duell, team: int, wer: int, namen_: Array) -> Array:
	var l := []
	var gruppen: Array = d.im_team(team).map(func(s: Spieler) -> Array: return [s])
	var horde := d.belagerung() and team == 1
	if horde:
		gruppen = [d.im_team(team)]
	else:
		gruppen.sort_custom(func(a: Array, b: Array) -> bool: return a[0].kills > b[0].kills or a[0].kills == b[0].kills and (a[0].tode < b[0].tode or a[0].tode == b[0].tode and a[0].nr < b[0].nr))
	for g: Array in gruppen:
		var n := {"kills": 0, "tode": 0, "flaggen": 0, "schaden": 0, "schuesse": 0, "treffer": 0, "koepfe": 0}
		for s: Spieler in g:
			for k: String in n:
				n[k] += roundi(s.get(k))
		var werte := [str(n["kills"]), str(n["tode"]), kd(n["kills"], n["tode"]), str(n["schaden"]),
			"%d %%" % mini(100, roundi(100.0 * n["treffer"] / n["schuesse"])) if n["schuesse"] else "–", str(n["koepfe"])]
		if d.regeln.mit_flagge():
			werte.insert(3, str(n["flaggen"]))
		l.append({"name": "Alle Barbaren" if horde else str(namen_[g[0].nr]), "zahlen": werte, "lebt": horde or g[0].lebt, "ich": g[0].nr == wer})
	return l


## Wie es für das Team steht, je nach Modus
static func stand(d: Duell, team: int) -> String:
	if d.belagerung():
		return "noch %d übrig" % d.uebrig() if team == 1 else "%d %s geschafft" % [d.punkte[0], "Welle" if d.punkte[0] == 1 else "Wellen"]
	if d.regeln.modus == Regeln.GUNGAME:
		return "%s · Waffe %d von %d" % [Werte.waffe(d.leiter_waffe(team))["name"], mini(d.punkte[team] + 1, d.ziel), d.ziel]
	return "%d %s" % [d.punkte[team], "Punkt" if d.punkte[team] == 1 else "Punkte"]


static func lage(d: Duell, team: int) -> String:
	if d.belagerung():
		return "Welle %d" % d.runde
	var t := "%d Waffen" % d.ziel if d.regeln.modus == Regeln.GUNGAME else "Runde %d · bis %d" % [d.runde, d.ziel]
	return t + (" · Best of %d  %d : %d" % [d.regeln.serie, d.duelle[team], d.duelle[1 - team]] if d.regeln.serie > 1 else "")


func _rechts(x: float, y: float, t: String, g: int, f: Color, schrift: Font = Stil.halb) -> void:
	draw_string(schrift, Vector2(x - 300.0, y), t, HORIZONTAL_ALIGNMENT_RIGHT, 300, g, f)


func _draw() -> void:
	if duell == null:
		return
	var wir := Duell.team(ich)
	var teams := [zeilen(duell, wir, ich, namen), zeilen(duell, 1 - wir, ich, namen)]
	var hoch: float = KOPF + 2.0 * TEAM + LUFT + (teams[0].size() + teams[1].size()) * ZEILE + 18.0
	var o := Vector2(roundf((size.x - BREITE) / 2.0), roundf(maxf(124.0, (size.y - hoch) * 0.42)))
	draw_rect(Rect2(o, Vector2(BREITE, hoch)), GRUND)
	var x0 := o.x + RAND
	var x1 := o.x + BREITE - RAND
	draw_string(Stil.spiel, Vector2(x0, o.y + 41), Stil.gross(Regeln.MODI[duell.regeln.modus]), HORIZONTAL_ALIGNMENT_LEFT, 400, 30, Stil.KNOCHEN)
	_rechts(x1, o.y + 38, lage(duell, wir), 18, Color(Stil.KNOCHEN, 0.85))
	var sp := spalten(duell)
	for s: Array in sp:
		_rechts(o.x + float(s[1]), o.y + KOPF - 8.0, s[0], 15, Color(Stil.KNOCHEN, 0.65))
	var y := o.y + KOPF
	for i in 2:
		var f := Stil.GEGNER if i else Stil.KNOCHEN
		Mosaik.reihe(self, Vector2(x0, y), BREITE - 2.0 * RAND, Mosaik.TERRAKOTTA if i else Mosaik.WEISS)
		var titel := ("Barbaren" if i else "Verteidiger") if duell.belagerung() else ("Gegner" if i else "Dein Team" if duell.zu_viert() else "Du")
		draw_string(Stil.halb, Vector2(x0, y + 30), titel, HORIZONTAL_ALIGNMENT_LEFT, 300, 20, f)
		_rechts(x1, y + 30, stand(duell, wir if i == 0 else 1 - wir), 18, f)
		y += TEAM
		for z: Dictionary in teams[i]:
			if z["ich"]:
				draw_rect(Rect2(x0 - 10.0, y, BREITE - 2.0 * RAND + 20.0, ZEILE - 2.0), Color(Stil.KNOCHEN, 0.12))
			var a := 1.0 if z["lebt"] else 0.5  # wie oben im Bild: Gefallene sind blass
			draw_string(Stil.halb, Vector2(x0, y + 23), z["name"], HORIZONTAL_ALIGNMENT_LEFT, 180, 20, Color(Stil.KNOCHEN, a))
			for j in sp.size():
				_rechts(o.x + float(sp[j][1]), y + 23, z["zahlen"][j], 20, Color(Stil.KNOCHEN, a))
			y += ZEILE
		y += LUFT
