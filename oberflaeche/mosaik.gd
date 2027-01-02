class_name Mosaik
## Zeichnet alles, was in den Menüs aus Steinen gelegt ist: Schrift, Tafeln, Steinreihen, Rahmen und die Wand.
## Die Bilder rechnet werkzeuge/mosaik_bauen.py, das Steingesicht werkzeuge/steingesicht_bauen.py. Überall kommt das Licht von links oben.

const STEIN := 6.12  # so groß ist ein Stein im Menü
const BLATT := 238.0  # Steine je Reihe auf den Schriftblättern
const KACHEL := 2.0 * 8.5 / STEIN  # Bildpunkte der Wand je Einheit
const WAND: Texture2D = preload("res://oberflaeche/mosaik/wand.webp")
const BAND: Texture2D = preload("res://oberflaeche/mosaik/band.webp")
const BAND_QUER: Texture2D = preload("res://oberflaeche/mosaik/band_quer.webp")
const TRIBUN: Texture2D = preload("res://oberflaeche/mosaik/tribun.webp")
const ROSETTE: Texture2D = preload("res://oberflaeche/mosaik/rosette.webp")
const GESICHT: Texture2D = preload("res://oberflaeche/mosaik/gesicht.webp")
const SCHEIBE: Texture2D = preload("res://oberflaeche/mosaik/scheibe.webp")
const RING: Texture2D = preload("res://oberflaeche/mosaik/ring.webp")
const RING_HELL: Texture2D = preload("res://oberflaeche/mosaik/ring_hell.webp")
const REIHEN: Texture2D = preload("res://oberflaeche/mosaik/reihen.webp")
## klein liegt auf einer Tafel oder einem Bruchstück, mittel nur auf einem Bruchstück, gross (zwei Steine dick) nur auf einer Tafel
const SCHRIFT := {
	"klein": preload("res://oberflaeche/mosaik/klein.webp"),
	"klein_tafel": preload("res://oberflaeche/mosaik/klein_tafel.webp"),
	"klein_bruch": preload("res://oberflaeche/mosaik/klein_bruch.webp"),
	"mittel": preload("res://oberflaeche/mosaik/mittel.webp"),
	"mittel_bruch": preload("res://oberflaeche/mosaik/mittel_bruch.webp"),
	"gross": preload("res://oberflaeche/mosaik/gross.webp"),
}
const GEWAEHLT := Color(0.98, 0.5, 0.33)  # färbt weiße Steine terrakotta
const SCHATTEN := Color(0.11, 0.07, 0.04)
enum { SCHIEFER, TERRAKOTTA, WEISS }  # Steinreihen

static var _mass: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://oberflaeche/mosaik/schrift.json"))


static func kann(t: String, sorte: String) -> bool:
	for z in t.to_upper():
		if not _mass[sorte]["zeichen"].has(z):
			return false
	return not t.is_empty()


## Breite in Steinen, ohne den Abstand nach dem letzten Zeichen
static func breite(t: String, sorte: String) -> int:
	var n := 0
	for z in t.to_upper():
		n += int(_mass[sorte]["zeichen"].get(z, [0, 0, 3])[2])
	return maxi(0, n - 2)


## Höhe der Buchstaben in Steinen
static func hoehe(sorte: String) -> float:
	return float(_mass[sorte]["hoch"]) + 1.0


## Stück eines Schriftblatts: von Stein x der Reihe an, zeilen = [erste, Anzahl] von oben
static func _stueck(c: CanvasItem, bild: Texture2D, m: Dictionary, ort: Vector2, x: float, reihe: int, n: float, ab: float, zeilen: float, farbe := Color.WHITE) -> void:
	var p := bild.get_width() / BLATT
	c.draw_texture_rect_region(bild, Rect2(ort, Vector2(n, zeilen) * STEIN), Rect2(x * p, (reihe * float(m["zeile"]) + ab) * p, n * p, zeilen * p), farbe)


## Nur die weißen Steine der Schrift, ort ist die linke obere Ecke des ersten Buchstabens
static func wort(c: CanvasItem, ort: Vector2, t: String, sorte: String, farbe := Color.WHITE) -> void:
	var m: Dictionary = _mass[sorte]
	var x := 0
	for z in t.to_upper():
		var e: Array = m["zeichen"].get(z, [])
		if e and z != " ":
			_stueck(c, SCHRIFT[sorte], m, ort + Vector2(x - 0.4, -float(m["oben"])) * STEIN, e[0] - 0.4, e[1], e[2] + 0.4, 0.0, m["zeile"], farbe)
		x += int(e[2]) if e else 3


const BRUCH := 3  # so viele Steine steht ein Bruchstück links und rechts über die Schrift hinaus


## Wort auf einem Bruchstück aus Schiefer mit ausgebrochener Kante, für das lebende Bild. ort ist die linke obere Ecke des ersten Buchstabens.
static func bruchstueck(c: CanvasItem, ort: Vector2, t: String, sorte: String, farbe := Color.WHITE) -> void:
	var m: Dictionary = _mass[sorte]
	var leer: Array = m["zeichen"]["leer"]
	var stuecke := [m["zeichen"]["bruch_links"]]
	for z in t.to_upper():
		var e: Array = m["zeichen"].get(z, [])
		stuecke.append(e if e and z != " " else [leer[0], leer[1], e[2] if e else 3])
	stuecke.append(m["zeichen"]["bruch_rechts"])
	for l: Array in [[Vector2(5, 8), Color(0, 0, 0, 0.14)], [Vector2(3, 5), Color(0, 0, 0, 0.2)], [Vector2(1.5, 2.5), Color(0, 0, 0, 0.4)], [Vector2.ZERO, Color.WHITE]]:
		var x := -BRUCH
		for s: Array in stuecke:
			_stueck(c, SCHRIFT[sorte + "_bruch"], m, ort + l[0] + Vector2(x, 0.3 - float(m["oben"])) * STEIN, s[0], s[1], s[2], 0.3, m["zeile"] - 0.6, l[1])  # etwas Abstand zu den Reihen darüber und darunter
			x += int(s[2])
	wort(c, ort, t, sorte, farbe)


## Schiefertafel aus n Steinen mit weißem Rand, die Schrift beginnt nach „einzug“ Steinen. ort ist die linke obere Ecke der Tafel.
## flach lässt oben und unten eine Reihe weg. Gibt die Größe zurück.
static func tafel(c: CanvasItem, ort: Vector2, n: int, t: String, sorte: String, einzug: int, farbe := Color.WHITE, links := false, flach := false) -> Vector2:
	var m: Dictionary = _mass[sorte]
	var bild: Texture2D = SCHRIFT[sorte if sorte == "gross" else sorte + "_tafel"]
	var ganz := int(m["zeile"])
	var teile := [[0, 1], [2, ganz - 4], [ganz - 1, 1]] if flach else [[0, ganz]]
	var stuecke := []  # [Stein auf dem Blatt, Reihe, Anzahl]
	var leer: Array = m["zeichen"]["leer"]
	var fuelle := func(anzahl: int) -> void:
		while anzahl > 0:
			var k := mini(anzahl, int(leer[2]))
			stuecke.append([leer[0], leer[1], k])
			anzahl -= k
	if links:
		stuecke.append([m["zeichen"]["links"][0], m["zeichen"]["links"][1], 1])
	fuelle.call(einzug - int(links))
	var stand := einzug
	for z in t.to_upper():
		var e: Array = m["zeichen"].get(z, [])
		var vor := int(e[2]) if e else 3
		if e and z != " ":
			stuecke.append([e[0], e[1], vor])
		else:
			fuelle.call(vor)
		stand += vor
	fuelle.call(n - 1 - stand)
	stuecke.append([m["zeichen"]["rechts"][0], m["zeichen"]["rechts"][1], 1])
	var hoch := 0
	for teil: Array in teile:
		hoch += int(teil[1])
	var gross := Vector2(n, hoch) * STEIN
	schatten(c, Rect2(ort, gross))
	var y := 0
	for teil: Array in teile:
		var x := 0
		for s: Array in stuecke:
			_stueck(c, bild, m, ort + Vector2(x, y) * STEIN, s[0], s[1], s[2], teil[0], teil[1])
			x += int(s[2])
		y += int(teil[1])
	if sorte != "gross":
		wort(c, ort + Vector2(einzug, float(m["oben"]) - (1.0 if flach else 0.0)) * STEIN, t, sorte, farbe)
	return gross


static var _weich: StyleBoxFlat


## Weicher Schatten unter etwas, das auf der Wand liegt
static func schatten(c: CanvasItem, r: Rect2, staerke := 0.5) -> void:
	if _weich == null:
		_weich = StyleBoxFlat.new()
		_weich.draw_center = false
		_weich.shadow_size = 14
		_weich.shadow_offset = Vector2(2.5, 5)
	_weich.shadow_color = Color(SCHATTEN, staerke)
	c.draw_style_box(_weich, r.grow(-minf(6.0, minf(r.size.x, r.size.y) * 0.3)))  # beginnt schon darunter, sonst bliebe neben der Kante ein heller Spalt
	c.draw_rect(Rect2(r.position + Vector2(0, 1), r.size + Vector2(1, 1)), Color(SCHATTEN, 0.85))


## Reihe aus Steinen, waagrecht oder senkrecht. Die Steine werden so weit gedehnt, dass es aufgeht.
static func reihe(c: CanvasItem, ort: Vector2, lang: float, art: int, dick := STEIN, senkrecht := false) -> void:
	var p := REIHEN.get_width() / 46.0
	var n := maxi(1, roundi(lang / dick))
	var je := lang / n
	var i := 0
	while i < n:
		var k := mini(n - i, 40)
		if senkrecht:
			c.draw_texture_rect_region(REIHEN, Rect2(ort + Vector2(0, i * je), Vector2(dick, k * je)), Rect2((40 + 2 * art) * p, p, p, k * p))
		else:
			c.draw_texture_rect_region(REIHEN, Rect2(ort + Vector2(i * je, 0), Vector2(k * je, dick)), Rect2(0, 2 * art * p, k * p, p))
		i += k


## Rahmen aus einer Reihe Steine, innen an der Kante von r. Was darin liegt, wirkt etwas vertieft.
static func rahmen(c: CanvasItem, r: Rect2, art: int, tief := true) -> void:
	if tief:
		var i := r.grow(-STEIN)
		for k in 3:
			c.draw_rect(Rect2(i.position, Vector2(i.size.x, 2.0 + k * 1.6)), Color(SCHATTEN, 0.17))
			c.draw_rect(Rect2(i.position, Vector2(1.4 + k * 1.1, i.size.y)), Color(SCHATTEN, 0.13))
	reihe(c, r.position, r.size.x, art)
	reihe(c, Vector2(r.position.x, r.end.y - STEIN), r.size.x, art)
	for x: float in [r.position.x, r.end.x - STEIN]:
		reihe(c, Vector2(x, r.position.y + STEIN), r.size.y - 2.0 * STEIN, art, STEIN, true)


## Helle Wand. Das Element braucht texture_repeat.
static func wand(c: CanvasItem, r: Rect2) -> void:
	c.draw_texture_rect_region(WAND, r, Rect2(r.position * KACHEL, r.size * KACHEL))


## Einmal alles anfassen, damit beim ersten Öffnen nichts nachlädt
static func fein(c: CanvasItem) -> void:
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
