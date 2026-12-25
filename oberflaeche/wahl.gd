class_name Wahl
extends Control
## Die tribut-Wahl: drei Karten Tempo, Leben und Waffe. Beide sehen sie, wählen darf nur eine Seite.

signal gewaehlt(reihe: int)

const KARTE := Vector2(232, 300)
const ABSTAND := 26.0
const PAPIER := Stil.KNOCHEN
const TINTE := Stil.TINTE
const ROT := Stil.WAND
const GRUEN := Color("1f6a4b")  # im Reverse-Modus geht es aufwärts
const HELL_AN := Color("ffb184")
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

var _fett := Stil.fett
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
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.05, 0.04, 0.5 * auf * (1.0 - _k)))
	draw_set_transform_matrix(_lage())
	var m := size / 2.0
	var oben := _feld(0).position.y
	_mitte(titel, m.x, oben - 26, 56, Color(Anzeige.HELL, auf))
	var maus := _lage().affine_inverse() * get_local_mouse_position()
	for r in 3:
		var a := auf
		if ergebnis and r != duell.reihe:
			a *= 1.0 - smoothstep(0.0, 0.25, _seit) * 0.85
		var f := _feld(r)
		f.position.y += (1.0 - auf) * 40.0
		var drauf := offen() and duell.waehlbar(r) and f.has_point(maus)
		if drauf or (ergebnis and r == duell.reihe):
			f.position.y -= 9.0
		_karte(r, f, a, drauf)
	var unten := _feld(0).end.y + 42
	if ergebnis:
		_mitte(ergebnis, m.x, unten + 4, 38, Color(Anzeige.HELL, smoothstep(0.0, 0.2, _seit)))
	elif darf:
		_mitte("%d" % ceili(duell.uhr), m.x, unten + 4, 36, Color(Anzeige.HELL, 0.85 * auf))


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
	var gewaehlt_ := ergebnis != "" and r == duell.reihe
	var ton := GRUEN if ri < 0 else ROT
	var grund := ton if gewaehlt_ else PAPIER
	var tinte := PAPIER if gewaehlt_ else TINTE
	var betont := PAPIER if gewaehlt_ else ton
	draw_rect(Rect2(f.position + Vector2(0, 7), f.size).grow(5.0), Color(0, 0, 0, 0.22 * a))
	draw_rect(f, Color(grund, a))
	draw_rect(Rect2(f.position, Vector2(f.size.x, 26)), Color(TINTE, a))
	Stil.maeander(self, Rect2(f.position + Vector2(6, 6), Vector2(f.size.x - 12, 14)), Color(HELL_AN if drauf else Stil.TON, a))
	if drauf:
		draw_rect(f.grow(3.0), PAPIER, false, 3.0)
	var x := f.get_center().x
	_mitte(Werte.REIHEN[r], x, f.position.y + 66, 42, Color(tinte, a))
	if darf and not tief:
		_mitte(str(r + 1), f.end.x - 20, f.position.y + 52, 22, Color(tinte, a * 0.55))
	var mitte := Vector2(x, f.position.y + 128)
	match r:
		Werte.TEMPO: _sandale(mitte, tinte, Stil.TIEF if gewaehlt_ else ton, a)
		Werte.LEBENSPUNKTE: _amphore(mitte, 1.0 - float(stufe if tief else stufe + ri) / Werte.TIEFSTE, tinte, Stil.TIEF if gewaehlt_ else ton, a)
		Werte.WAFFE: _waffe(mitte, f.size.x - 22, stufe if tief else stufe + ri, a)
	var y := f.position.y + 224
	if tief:
		_mitte("Maximum" if ri < 0 else "Tiefpunkt", x, y, 32, Color(tinte, a))
	else:
		var neu := stufe + ri
		match r:
			Werte.TEMPO:
				_mitte("%d → %d %%" % [roundi(Werte.TEMPO_STUFEN[stufe] * 100), roundi(Werte.TEMPO_STUFEN[neu] * 100)], x, y, 34, Color(betont, a))
				if minf(stufe, neu) >= 2 or duell.regeln.haken:
					_mitte(Werte.TEMPO_WEG[stufe] if ri > 0 else Werte.TEMPO_DAZU[neu], x, y + 25, 21, Color(tinte, a))
			Werte.LEBENSPUNKTE:
				_mitte("%d → %d" % [int(Werte.LEBEN_STUFEN[stufe]), int(Werte.LEBEN_STUFEN[neu])], x, y, 34, Color(betont, a))
				_mitte("Lebenspunkte", x, y + 25, 21, Color(tinte, a))
			Werte.WAFFE:
				_mitte(Werte.waffe(duell.waffe_der_stufe(neu))["name"], x, y, 34, Color(betont, a))
				_mitte("statt " + str(Werte.waffe(duell.waffe_der_stufe(stufe))["name"]), x, y + 25, 21, Color(tinte, a))
	for i in Werte.TIEFSTE:
		var p := Vector2(x + (i - 2) * 17.0, f.end.y - 24)
		var rest := Werte.TIEFSTE - stufe
		draw_rect(Rect2(p - Vector2(6, 6), Vector2(12, 12)), Color(tinte, a * (0.95 if i < rest else 0.18)))


static func _form(m: Vector2, punkte: Array, g: float) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for p: Array in punkte:
		aus.append(m + Vector2(p[0], p[1]) * g)
	return aus


## Gefüllte Form mit glattem Rand
func _flaeche(punkte: PackedVector2Array, farbe: Color) -> void:
	draw_colored_polygon(punkte, farbe)
	punkte.append(punkte[0])
	draw_polyline(punkte, farbe, 1.2, true)


## Geflügelte Sandale des Hermes
func _sandale(m: Vector2, tinte: Color, rot: Color, a: float) -> void:
	m += Vector2(6, 4)
	_flaeche(_form(m, [[-40, 24], [-30, 17], [-6, 19], [24, 30], [58, 33], [64, 38], [60, 43], [-38, 43], [-42, 36]], 1.0), Color(tinte, a))  # Sohle
	_flaeche(_form(m, [[-34, 18], [-36, -30], [-12, -30], [-8, 4], [10, 18], [34, 24], [44, 30], [22, 30], [-6, 20]], 1.0), Color(tinte, a))  # Schaft
	for i in 3:
		var y := -20.0 + i * 14.0
		draw_line(m + Vector2(-35, y), m + Vector2(-11 + i * 3, y + 5), Color(rot, a), 4.0, true)
	draw_line(m + Vector2(12, 32), m + Vector2(24, 21), Color(rot, a), 4.0, true)
	for i in 4:  # Schwingen
		var l := 62.0 - i * 11.0
		var w := -2.55 - i * -0.2
		var d := Vector2.from_angle(w)
		var q := Vector2(-d.y, d.x) * 6.5
		var s := m + Vector2(-30, -8 + i * 8.0)
		_flaeche(PackedVector2Array([s - q * 0.6, s + d * l * 0.6 - q, s + d * l, s + d * l * 0.7 + q, s + q * 0.6]), Color(rot, a))


## Amphore, gefüllt bis zur Lebensstufe nach der Wahl
func _amphore(m: Vector2, voll: float, tinte: Color, rot: Color, a: float) -> void:
	var halb := [[-52, 17], [-46, 17], [-42, 11], [-26, 11], [-16, 24], [-2, 33], [12, 31], [28, 20], [40, 9], [44, 9], [47, 17], [52, 17]]
	var umriss := PackedVector2Array()
	for p: Array in halb:
		umriss.append(m + Vector2(p[1], p[0]))
	for i in range(halb.size() - 1, -1, -1):
		umriss.append(m + Vector2(-halb[i][1], halb[i][0]))
	for s: float in [-1.0, 1.0]:  # Henkel
		draw_polyline(PackedVector2Array([m + Vector2(s * 11, -37), m + Vector2(s * 27, -38), m + Vector2(s * 33, -28), m + Vector2(s * 25, -14)]), Color(tinte, a), 5.0, true)
	_flaeche(umriss, Color(tinte, a))
	var innen := PackedVector2Array()
	var oben := lerpf(34.0, -19.0, clampf(voll, 0.0, 1.0))
	var rand := func(y: float) -> float:
		for i in range(3, halb.size() - 3):
			if y <= halb[i + 1][0]:
				return maxf(1.0, lerpf(halb[i][1], halb[i + 1][1], inverse_lerp(halb[i][0], halb[i + 1][0], y)) - 5.0)
		return 4.0
	if voll > 0.0:
		for i in 13:
			var y := lerpf(oben, 36.0, i / 12.0)
			innen.append(m + Vector2(rand.call(y), y))
		for i in range(12, -1, -1):
			var y := lerpf(oben, 36.0, i / 12.0)
			innen.append(m + Vector2(-rand.call(y), y))
		_flaeche(innen, Color(rot, a))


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
