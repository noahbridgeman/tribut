class_name Wahl
extends Control
## Die tribut-Wahl: drei Karten Tempo, Leben und Waffe, in der Belagerung nur die ersten zwei. Beide sehen sie, wählen darf nur eine Seite. In der Belagerung wählt jeder für sich.

signal gewaehlt(reihe: int)

const KARTE := Vector2(232, 300)
const ABSTAND := 26.0
const PAPIER := Stil.KNOCHEN
const TINTE := Stil.TINTE
const ROT := Stil.WAND
const GRUEN := Color("1f6a4b")  # im Reverse-Modus geht es aufwärts
const VORLAUF := 0.9  # erst der Kill, dann die Karten
const SPERRE := 0.35  # so lange zählen Klicks nicht, damit kein Schuss wählt

var duell: Duell
var darf := false
var titel := ""
var wen := -1  # wessen Stufen die Karten zeigen, -1 = die von duell.opfer
var warte := ""  # Titel, solange nach der eigenen Wahl noch jemand wählt. Leer = es wird sofort aufgedeckt
var fertig := -1  # die eigene Wahl, solange noch gewartet wird
var ergebnis := ""
## Waffe: Bild. Einmal beim Laden aufgenommen.
var bilder := {}
## Während der Killcam rücken die Karten klein an den unteren Rand
var klein := false
var auswahl := -1  # mit dem Controller angesteuerte Karte, -1 = die Maus gilt
var _pad := ""  # so heißt der Knopf zum Bestätigen, leer = Maus und Tasten
var _k := 0.0

var _t := 0.0
var _seit := 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func zeige(d: Duell, waehlt: bool, kopf: String, fuer := -1, danach := "") -> void:
	duell = d
	wen = fuer
	warte = danach
	fertig = -1
	darf = waehlt
	titel = kopf
	ergebnis = ""
	_t = 0.0
	klein = false
	_k = 0.0
	mouse_filter = Control.MOUSE_FILTER_STOP if darf else Control.MOUSE_FILTER_IGNORE
	show()


## Aufgedeckt: Die gewählte Karte bleibt stehen, darunter das Ergebnis
func enthuelle(text: String) -> void:
	ergebnis = text
	fertig = -1
	darf = false
	_seit = 0.0
	_t = maxf(_t, VORLAUF + 0.3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func offen() -> bool:
	return visible and darf and fertig < 0 and _t > VORLAUF + SPERRE


func _wen() -> int:
	return wen if wen >= 0 else duell.opfer


## Die Karte, die hervorgehoben ist: die aufgedeckte oder die eigene, solange noch gewartet wird
func _reihe() -> int:
	return duell.gewaehlt(_wen()) if ergebnis else fertig


func versuche(r: int) -> void:
	if offen() and duell.waehlbar(r, _wen()):
		if warte:
			fertig = r
		gewaehlt.emit(r)


## Einmal je Bild vom Controller: r = Schritt zur Seite, knopf = Name des Knopfs zum Bestätigen, leer = Maus gilt
func lenke(r: Vector2i, knopf: String) -> void:
	_pad = knopf
	if knopf == "" or not offen():
		auswahl = -1
	elif auswahl < 0 or r != Vector2i.ZERO:
		var felder: Array[Rect2] = []
		var frei: Array[bool] = []
		for i in _anzahl():
			felder.append(_feld(i))
			frei.append(duell.waehlbar(i, _wen()))
		auswahl = Controller.naechstes(felder, frei, auswahl, r)


func bestaetige() -> void:
	if auswahl >= 0:
		versuche(auswahl)


func _process(dt: float) -> void:
	if visible:
		_t += dt
		_seit += dt
		_k = move_toward(_k, 1.0 if klein else 0.0, dt * 5.0)
		queue_redraw()


func _lage() -> Transform2D:
	var g := lerpf(1.0, 0.42, smoothstep(0.0, 1.0, _k))
	return Transform2D(0.0, Vector2(g, g), 0.0, Vector2(size.x * (1.0 - g) / 2.0, (size.y - 8.0) * (1.0 - g)))


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for r in _anzahl():
			if _feld(r).has_point(_lage().affine_inverse() * e.position):
				versuche(r)


func _anzahl() -> int:
	return 2 if duell.belagerung() else 3


func _feld(r: int) -> Rect2:
	var m := size / 2.0
	return Rect2(m.x + (r - (_anzahl() - 1) / 2.0) * (KARTE.x + ABSTAND) - KARTE.x / 2.0, m.y - KARTE.y / 2.0 + 24.0, KARTE.x, KARTE.y)


func _mitte(t: String, x: float, y: float, groesse: int, farbe: Color, rand := 0) -> void:
	Zeichen.schrift(self, Vector2(x, y), t, groesse, farbe, HORIZONTAL_ALIGNMENT_CENTER, rand)


func _draw() -> void:
	if duell == null or duell.opfer < 0 or _t < VORLAUF:
		return
	var auf := smoothstep(0.0, 0.25, _t - VORLAUF)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.05, 0.04, 0.5 * auf * (1.0 - _k)))
	draw_set_transform_matrix(_lage())
	var m := size / 2.0
	var oben := _feld(0).position.y
	_mitte(titel if fertig < 0 else warte, m.x, oben - 28, 56, Color(Anzeige.HELL, auf), -1)
	var maus := _lage().affine_inverse() * get_local_mouse_position()
	for r in _anzahl():
		var a := auf
		if fertig >= 0 and r != fertig:
			a *= 0.35
		if ergebnis and r != _reihe():
			a *= 1.0 - smoothstep(0.0, 0.25, _seit) * 0.85
		var f := _feld(r)
		f.position.y += (1.0 - auf) * 40.0
		var drauf := offen() and duell.waehlbar(r, _wen()) and (f.has_point(maus) if _pad == "" else r == auswahl)
		if drauf or r == _reihe():
			f.position.y -= 9.0
		_karte(r, f, a, drauf)
	var unten := _feld(0).end.y + 42
	if ergebnis:
		_mitte(ergebnis, m.x, unten + 4, 40, Color(Anzeige.HELL, smoothstep(0.0, 0.2, _seit)), -1)
	elif darf:
		_mitte("%d" % ceili(duell.uhr), m.x, unten + 4, 42, Color(Anzeige.HELL, auf), -1)


func _karte(r: int, f: Rect2, a: float, drauf: bool) -> void:
	f = f.grow_individual(0, -16, 0, 0)
	var stufe: int = duell.spieler[_wen()].stufen[r]
	var ri := -1 if duell.besser() else 1  # im Reverse-Modus geht es aufwärts
	var ende := 0 if ri < 0 else Werte.TIEFSTE
	var tief := false
	# Beim Aufdecken ist die Stufe schon gesenkt: weiter den Schritt zeigen
	if duell.phase == Duell.ENTHUELLT and r == duell.gewaehlt(_wen()):
		stufe -= ri
	elif stufe == ende:
		tief = true
	if tief:
		a *= 0.55
	var gewaehlt_ := r == _reihe()
	var ton := GRUEN if ri < 0 else ROT
	var grund := ton if gewaehlt_ else PAPIER
	var tinte := PAPIER if gewaehlt_ else TINTE
	var betont := PAPIER if gewaehlt_ else ton
	Zeichen.karte(self, f, Color(grund, a), Color(betont, a * 0.7))
	if drauf:
		draw_rect(f.grow(6.0), PAPIER, false, 4.0)
	var x := f.get_center().x
	_mitte(Stil.gross(Werte.REIHEN[r]), x, f.position.y + 46, 36, Color(tinte, a))
	if darf and fertig < 0 and not tief and (_pad == "" or drauf):
		_mitte(str(r + 1) if _pad == "" else _pad, f.end.x - 20, f.position.y + 34, 22, Color(tinte, a * 0.55))
	var mitte := Vector2(x, f.position.y + 112)
	match r:
		Werte.TEMPO: Zeichen.bild(self, Zeichen.SANDALE, mitte, 88.0, Color(tinte, a), false)
		Werte.LEBENSPUNKTE: Zeichen.amphore(self, mitte, 96.0, 1.0 - float(stufe if tief else stufe + ri) / Werte.TIEFSTE, Color(tinte, a), Color(grund, a), Color(Stil.TIEF if gewaehlt_ else ton, a), false)
		Werte.WAFFE: _waffe(mitte, f.size.x - 22, stufe if tief else stufe + ri, Color(tinte, a))
	var y := f.position.y + 208
	if tief:
		_mitte("Maximum" if ri < 0 else "Tiefpunkt", x, y, 32, Color(tinte, a))
	else:
		var neu := stufe + ri
		match r:
			Werte.TEMPO:
				_mitte("%d → %d %%" % [roundi(Werte.TEMPO_STUFEN[stufe] * 100), roundi(Werte.TEMPO_STUFEN[neu] * 100)], x, y, 32, Color(betont, a))
				if minf(stufe, neu) >= 2 or duell.regeln.haken:
					_mitte(Werte.TEMPO_WEG[stufe] if ri > 0 else Werte.TEMPO_DAZU[neu], x, y + 26, 21, Color(tinte, a))
			Werte.LEBENSPUNKTE:
				_mitte("%d → %d" % [int(Werte.LEBEN_STUFEN[stufe]), int(Werte.LEBEN_STUFEN[neu])], x, y, 32, Color(betont, a))
				_mitte("Lebenspunkte", x, y + 26, 21, Color(tinte, a))
			Werte.WAFFE:
				_mitte(Werte.waffe(duell.waffe_der_stufe(neu))["name"], x, y, 32, Color(betont, a))
				_mitte("statt " + str(Werte.waffe(duell.waffe_der_stufe(stufe))["name"]), x, y + 26, 21, Color(tinte, a))
	for i in Werte.TIEFSTE:
		var p := Vector2(x + (i - 2) * 17.0, f.end.y - 24)
		var rest := Werte.TIEFSTE - stufe
		Zeichen.stein(self, p, Vector2(12, 13), Color(tinte, a * (0.95 if i < rest else 0.18)), 0.0)


func _waffe(m: Vector2, breit: float, stufe: int, farbe: Color) -> void:
	var id := duell.waffe_der_stufe(stufe)
	if bilder.has(id):
		var h := breit * 0.5
		Zeichen.umriss(self, bilder[id], Rect2(m - Vector2(breit, h) / 2.0, Vector2(breit, h)), farbe)


## Nimmt von jeder Waffe einmal den Umriss auf, weiß zum Einfärben. Läuft hinter der Ladedecke.
func nimm_bilder_auf() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var v := SubViewport.new()
	v.size = Vector2i(512, 256)
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var weiss := StandardMaterial3D.new()
	weiss.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	weiss.cull_mode = BaseMaterial3D.CULL_DISABLED
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(c)
	c.current = true
	for id: String in Werte.WAFFEN:
		if id == "igel":  # von der Seite nur ein Strich und von vorn nur ein Kasten, darum das Symbol
			var schild := Zeichen.SCHILD.get_image()
			schild.convert(Image.FORMAT_RGBA8)
			schild.resize(204, 204, Image.INTERPOLATE_LANCZOS)
			var blatt := Image.create(512, 256, false, Image.FORMAT_RGBA8)
			blatt.fill(Color(1, 1, 1, 0))
			blatt.blit_rect(schild, Rect2i(0, 0, 204, 204), Vector2i(154, 14))
			blatt.generate_mipmaps()
			bilder[id] = ImageTexture.create_from_image(blatt)
			continue
		var g := WaffeModell.new(id, false)
		v.add_child(g)
		var von := Vector3.INF
		var bis := -Vector3.INF
		for n: Node in g.find_children("*", "MeshInstance3D", true, false):
			if (n as MeshInstance3D).is_visible_in_tree():
				(n as MeshInstance3D).material_override = weiss
				var b: AABB = g.global_transform.affine_inverse() * (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
				von = von.min(b.position)
				bis = bis.max(b.end)
		var mitte := (von + bis) / 2.0
		c.size = maxf((bis.z - von.z) / 2.0, (bis.y - von.y) * 1.15) * 1.08
		c.position = mitte + Vector3(3, 0.0, 0)
		if id == "karpfen" or id == "uhu":  # von schräg oben, sonst sieht man nur eine Linie
			c.size *= 1.25
			c.position = mitte + Vector3(1.6, 2.2, 0)
		c.look_at(mitte)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var bild := v.get_texture().get_image()
		bild.convert(Image.FORMAT_RGBA8)
		bild.adjust_bcs(255.0, 1.0, 1.0)  # auch der weiche Rand wird ganz weiß, nur die Deckkraft bleibt
		bild.fix_alpha_edges()
		bild.generate_mipmaps()
		bilder[id] = ImageTexture.create_from_image(bild)
		g.queue_free()
	v.queue_free()
