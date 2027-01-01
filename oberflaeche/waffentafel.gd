class_name Waffentafel
extends Control
## Alle Waffen mit ihren Werten untereinander. Der Strich unter einer Zahl zeigt den Vergleich: länger ist besser.

const ZEILE := 27.0
const KOPF := 26.0
const BREITE := 940.0
## Beschriftung und rechte Kante der Spalte
const SPALTEN := [["Schaden", 424], ["Kopf", 492], ["Schuss/min", 582], ["Magazin", 658], ["Laden", 728], ["Reichweite", 838], ["Kill", 938]]

const STRICH := 54.0

var bilder := {}


func _init(b: Dictionary) -> void:
	bilder = b
	custom_minimum_size = Vector2(BREITE, KOPF + ZEILE * Werte.WAFFEN.size())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Mosaik.fein(self)


static func komma(x: float, stellen := 1) -> String:
	var t := ("%." + str(stellen) + "f") % x
	return (t.trim_suffix("0").trim_suffix(".") if stellen == 1 and t.ends_with(".0") else t).replace(".", ",")


## Die Zellen einer Zeile: [Text, Vergleich von 0 bis 1 oder -1 für keinen Strich]
static func zellen(id: String) -> Array:
	var w := Werte.waffe(id)
	var k := Werte.kennwerte(id)
	var kugeln := int(w["kugeln"])
	var schaden := komma(w["schaden"])
	var reicht := "%s m" % komma(w["nah"]) if w["nahkampf"] else "fliegt %d m/s" % int(Werte.FLUG[w["flug"]]["tempo"]) if int(w["flug"]) != Werte.KUGEL \
			else "voll" if float(w["rest"]) >= 1.0 else "%d m · %d %%" % [int(w["nah"]), roundi(float(w["rest"]) * 100)]
	var nah := 0.03 if w["nahkampf"] else 1.0 if float(w["rest"]) >= 1.0 else float(w["nah"]) / 60.0
	return [
		[("%d × %s" % [kugeln, schaden]) if kugeln > 1 else schaden, float(w["schaden"]) * kugeln / 150.0],
		[komma(k["kopf"]) if k["kopf"] > 0.0 else "–", -1.0],
		[str(int(w["rpm"])), float(w["rpm"]) / 940.0],
		["–" if w["nahkampf"] else ("%d + %d" % [int(w["magazin"]), int(w["vorrat"])] if int(w["vorrat"]) > 0 else str(int(w["magazin"]))), -1.0 if w["nahkampf"] else (int(w["magazin"]) + int(w["vorrat"])) / 30.0],
		["–" if w["nahkampf"] else ("%.1f s" % w["nachladen"]).replace(".", ","), -1.0 if w["nahkampf"] else 1.8 / float(w["nachladen"])],
		[reicht, -1.0 if int(w["flug"]) != Werte.KUGEL else nah],
		["1 Treffer" if k["treffer"] == 1 else "%d in %s s" % [k["treffer"], komma(k["zeit"], 2)], 1.0 - minf(float(k["zeit"]) / 1.3, 0.95)],
	]


func _draw() -> void:
	for s: Array in SPALTEN:
		draw_string(Stil.halb, Vector2(float(s[1]) - 200.0, 20), s[0], HORIZONTAL_ALIGNMENT_RIGHT, 200, 15, Stil.NEBEN)
	var y := KOPF
	for id: String in Werte.WAFFEN:
		draw_rect(Rect2(0, y - 1.5, BREITE, 1.5), Stil.RITZE)
		if bilder.has(id):
			var t: Texture2D = bilder[id]
			var hoch := ZEILE + 6.0
			var ganz := t.get_size()
			Zeichen.umriss(self, t, Rect2(Vector2(2, y - 4.0), Vector2(hoch * ganz.x / ganz.y, hoch)), Stil.KERBE)
		draw_string(Stil.halb, Vector2(84, y + 19), Werte.WAFFEN[id]["name"], HORIZONTAL_ALIGNMENT_LEFT, 90, 17, Stil.KERBE)
		draw_string(Stil.text, Vector2(150, y + 19), Werte.ART[id], HORIZONTAL_ALIGNMENT_LEFT, 200, 15, Stil.NEBEN)
		var z := zellen(id)
		for j in z.size():
			var r := float(SPALTEN[j][1])
			draw_string(Stil.halb, Vector2(r - 200.0, y + 17), z[j][0], HORIZONTAL_ALIGNMENT_RIGHT, 200, 16, Stil.KERBE)
			var teil := clampf(z[j][1], 0.0, 1.0)
			if z[j][1] >= 0.0:
				draw_rect(Rect2(r - STRICH, y + 20, STRICH, 4.5), Color(Stil.NEBEN, 0.25))
				var lang := maxf(4.5, STRICH * teil)
				Mosaik.reihe(self, Vector2(r - lang, y + 20), lang, Mosaik.TERRAKOTTA, 4.5)
		y += ZEILE
