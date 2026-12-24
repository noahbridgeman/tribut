class_name Wahl
extends Control
## Die tribut-Wahl: drei Karten Tempo, Leben und Waffe. Beide sehen sie, wählen darf nur eine Seite.

signal gewaehlt(reihe: int)

const KARTE := Vector2(232, 300)
const ABSTAND := 26.0
const PAPIER := Color("f3e8d2")
const TINTE := Color("33291f")
const ROT := Color("c23a28")
const VORLAUF := 0.9  # erst der Kill, dann die Karten
const SPERRE := 0.35  # so lange zählen Klicks nicht, damit kein Schuss wählt

var duell: Duell
var darf := false
var titel := ""
var ergebnis := ""
## Waffe: Bild. Einmal beim Laden aufgenommen.
var bilder := {}
## Während der Killcam rücken die Karten klein an den unteren Rand
var klein := false
var _k := 0.0

var _fett := Anzeige.schrift(0.7)
var _t := 0.0
var _seit := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func zeige(d: Duell, waehlt: bool, kopf: String) -> void:
	duell = d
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
	darf = false
	_seit = 0.0
	_t = maxf(_t, VORLAUF + 0.3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func offen() -> bool:
	return visible and darf and _t > VORLAUF + SPERRE


func versuche(r: int) -> void:
	if offen() and duell.waehlbar(r):
		gewaehlt.emit(r)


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
		for r in 3:
			if _feld(r).has_point(_lage().affine_inverse() * e.position):
				versuche(r)


func _feld(r: int) -> Rect2:
	var m := size / 2.0
	return Rect2(m.x + (r - 1) * (KARTE.x + ABSTAND) - KARTE.x / 2.0, m.y - KARTE.y / 2.0 + 24.0, KARTE.x, KARTE.y)


func _mitte(t: String, x: float, y: float, groesse: int, farbe: Color) -> void:
	draw_string(_fett, Vector2(x - 320, y), t, HORIZONTAL_ALIGNMENT_CENTER, 640, groesse, farbe)


func _draw() -> void:
	if duell == null or duell.opfer < 0 or _t < VORLAUF:
		return
	var auf := smoothstep(0.0, 0.25, _t - VORLAUF)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.05, 0.04, 0.42 * auf * (1.0 - _k)))
	draw_set_transform_matrix(_lage())
	var m := size / 2.0
	var oben := _feld(0).position.y
	_mitte(titel, m.x, oben - 34, 34, Color(Anzeige.HELL, auf))
	var maus := _lage().affine_inverse() * get_local_mouse_position()
	for r in 3:
		var a := auf
		if ergebnis and r != duell.reihe:
			a *= 1.0 - smoothstep(0.0, 0.25, _seit) * 0.85
		var f := _feld(r)
		f.position.y += (1.0 - auf) * 40.0
		var drauf := offen() and duell.waehlbar(r) and f.has_point(maus)
		if drauf or (ergebnis and r == duell.reihe):
			f = f.grow(7.0)
		_karte(r, f, a, drauf)
	var unten := _feld(0).end.y + 42
	if ergebnis:
		_mitte(ergebnis, m.x, unten, 26, Color(Anzeige.HELL, smoothstep(0.0, 0.2, _seit)))
	elif darf:
		_mitte("%d" % ceili(duell.uhr), m.x, unten, 22, Color(Anzeige.HELL, 0.85 * auf))


func _karte(r: int, f: Rect2, a: float, drauf: bool) -> void:
	var stufe: int = duell.spieler[duell.opfer].stufen[r]
	var ri := -1 if duell.besser() else 1  # im Reverse-Modus geht es aufwärts
	var ende := 0 if ri < 0 else Werte.TIEFSTE
	var tief := false
	# Beim Aufdecken ist die Stufe schon gesenkt: weiter den Schritt zeigen
	if duell.phase == Duell.ENTHUELLT and r == duell.reihe:
		stufe -= ri
	elif stufe == ende:
		tief = true
	if tief:
		a *= 0.55
	draw_rect(Rect2(f.position + Vector2(5, 7), f.size), Color(0, 0, 0, 0.35 * a))
	draw_rect(f, Color(PAPIER, a))
	draw_rect(f.grow(-7), Color(ROT if drauf else TINTE, a * (0.95 if drauf else 0.4)), false, 3.0 if drauf else 1.5)
	var x := f.get_center().x
	_mitte(Werte.REIHEN[r], x, f.position.y + 44, 26, Color(TINTE, a))
	if darf and not tief:
		draw_circle(f.position + Vector2(24, 24), 12.0, Color(TINTE, a))
		_mitte(str(r + 1), f.position.x + 24, f.position.y + 30, 15, Color(PAPIER, a))
	var mitte := Vector2(x, f.position.y + 128)
	match r:
		Werte.TEMPO: _stiefel(mitte, a)
		Werte.LEBENSPUNKTE: _herz(mitte, a)
		Werte.WAFFE: _waffe(mitte, f.size.x - 22, stufe if tief else stufe + ri, a)
	var y := f.position.y + 228
	if tief:
		_mitte("Maximum" if ri < 0 else "Tiefpunkt", x, y, 24, Color(TINTE, a))
	else:
		var neu := stufe + ri
		match r:
			Werte.TEMPO:
				_mitte("%d → %d %%" % [roundi(Werte.TEMPO_STUFEN[stufe] * 100), roundi(Werte.TEMPO_STUFEN[neu] * 100)], x, y, 26, Color(ROT, a))
				if minf(stufe, neu) >= 2 or duell.regeln.haken:
					_mitte(Werte.TEMPO_WEG[stufe] if ri > 0 else Werte.TEMPO_DAZU[neu], x, y + 26, 16, Color(TINTE, a))
			Werte.LEBENSPUNKTE:
				_mitte("%d → %d" % [int(Werte.LEBEN_STUFEN[stufe]), int(Werte.LEBEN_STUFEN[neu])], x, y, 26, Color(ROT, a))
				_mitte("Lebenspunkte", x, y + 26, 16, Color(TINTE, a))
			Werte.WAFFE:
				_mitte(Werte.waffe(duell.waffe_der_stufe(neu))["name"], x, y, 26, Color(ROT, a))
				_mitte("statt " + str(Werte.waffe(duell.waffe_der_stufe(stufe))["name"]), x, y + 26, 16, Color(TINTE, a))
	for i in Werte.TIEFSTE:
		var p := Vector2(x + (i - 2) * 16.0, f.end.y - 22)
		var rest := Werte.TIEFSTE - stufe
		draw_circle(p, 5.0, Color(TINTE, a * (0.9 if i < rest else 0.18)))


static func _form(m: Vector2, punkte: Array, g: float) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for p: Array in punkte:
		aus.append(m + Vector2(p[0], p[1]) * g)
	return aus


func _stiefel(m: Vector2, a: float) -> void:
	draw_colored_polygon(_form(m, [[-14, -46], [22, -46], [22, 2], [34, 14], [54, 20], [60, 30], [60, 38], [-16, 38], [-16, 10]], 1.0), Color(TINTE, a))
	draw_rect(Rect2(m + Vector2(-18, 40), Vector2(80, 8)), Color(TINTE, a))
	draw_rect(Rect2(m + Vector2(-18, -52), Vector2(44, 10)), Color(TINTE, a))
	for i in 3:
		var y := -26.0 + i * 24.0
		draw_line(m + Vector2(-70 + i * 8, y), m + Vector2(-30, y), Color(ROT, a), 6.0, true)


func _herz(m: Vector2, a: float) -> void:
	var p := PackedVector2Array()
	for i in 48:
		var w := TAU * i / 48.0
		p.append(m + Vector2(16.0 * pow(sin(w), 3.0), -(13.0 * cos(w) - 5.0 * cos(2 * w) - 2.0 * cos(3 * w) - cos(4 * w))) * 3.2)
	draw_colored_polygon(p, Color(TINTE, a))
	draw_colored_polygon(_form(m, [[8, -34], [-16, 6], [-1, 6], [-10, 40], [18, -4], [3, -4], [16, -32]], 1.0), Color(ROT, a))


func _waffe(m: Vector2, breit: float, stufe: int, a: float) -> void:
	var id := duell.waffe_der_stufe(stufe)
	if bilder.has(id):
		var h := breit * 0.5
		draw_texture_rect(bilder[id], Rect2(m - Vector2(breit, h) / 2.0, Vector2(breit, h)), false, Color(1, 1, 1, a))


## Nimmt jede Waffe einmal für ihre Karte auf. Läuft hinter der Ladedecke.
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
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color("fff1dc")
	w.environment.ambient_light_energy = 0.75
	v.add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.9, 0.9, 0)
	l.light_energy = 1.5
	v.add_child(l)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(c)
	c.current = true
	for id: String in Werte.WAFFEN:
		var g := WaffeModell.new(id, false)
		v.add_child(g)
		var von := Vector3.INF
		var bis := -Vector3.INF
		for n: Node in g.find_children("*", "MeshInstance3D", true, false):
			if (n as MeshInstance3D).is_visible_in_tree():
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
		bilder[id] = ImageTexture.create_from_image(v.get_texture().get_image())
		g.queue_free()
	v.queue_free()
