class_name Menue
extends Control
## Alle Menüs. Wenig Text, große Knöpfe.

signal ueben
signal eroeffnen(oeffentlich: bool)
signal beitreten_offen(kennung: String)
signal liste_an(an: bool)
signal beitreten(code: String)
signal weiter
signal zum_menue
signal nochmal
signal geaendert
signal beenden
signal figurenwahl(an: bool)
signal karte_gewaehlt

const TINTE := Color("3a2c22")
const PAPIER := Color("f7efdf")
const ROT := Color("b2402b")

var einst: Einstellungen
var _seite: Control
var _mitte := CenterContainer.new()
var _schleier := ColorRect.new()
var _code: Label
var _meldung: Label


func _init(e: Einstellungen) -> void:
	einst = e
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = _thema()
	_schleier.set_anchors_preset(Control.PRESET_FULL_RECT)
	_schleier.color = Color(0.16, 0.11, 0.07, 0.32)
	add_child(_schleier)
	_mitte.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_mitte)


static func _kasten_stil(c: Color, rand := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(4)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 11
	s.content_margin_bottom = 11
	s.set_border_width_all(rand)
	s.border_color = ROT
	return s


static func _thema() -> Theme:
	var t := Theme.new()
	t.default_font = Anzeige.schrift(0.35)
	t.default_font_size = 19
	t.set_stylebox("normal", "Button", _kasten_stil(Color("ede0c8")))
	t.set_stylebox("hover", "Button", _kasten_stil(Color("fffaf0")))
	t.set_stylebox("pressed", "Button", _kasten_stil(Color("dcc9a6")))
	t.set_stylebox("focus", "Button", _kasten_stil(Color(0, 0, 0, 0), 2))
	for z in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(z, "Button", TINTE)
	t.set_color("font_color", "Label", TINTE)
	t.set_stylebox("normal", "LineEdit", _kasten_stil(Color("fffaf0")))
	t.set_stylebox("focus", "LineEdit", _kasten_stil(Color(0, 0, 0, 0), 2))
	t.set_color("font_color", "LineEdit", TINTE)
	t.set_color("caret_color", "LineEdit", TINTE)
	t.set_color("font_placeholder_color", "LineEdit", Color(TINTE, 0.45))
	return t

var _offene: VBoxContainer  # Liste auf der Online-Seite
var _oeffentlich := false


func _neu(titel: String, breite := 420.0) -> VBoxContainer:
	_belegt = ""
	if _offene:
		_offene = null
		liste_an.emit(false)
	if _seite:
		_seite.queue_free()
		_mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_schleier.show()
	_code = null
	_meldung = null
	var p := PanelContainer.new()
	var s := _kasten_stil(Color(PAPIER, 0.96))
	s.set_corner_radius_all(6)
	s.set_content_margin_all(30)
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.x = breite
	_mitte.add_child(p)
	_seite = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	if titel:
		_text(v, titel, 34)
	show()
	return v


func _text(v: Container, t: String, g := 17, farbe := TINTE) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", g)
	l.add_theme_color_override("font_color", farbe)
	v.add_child(l)
	return l


func _knopf(v: Container, t: String, f: Callable, haupt := false) -> Button:
	var b := Button.new()
	b.text = t
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if haupt:
		b.add_theme_stylebox_override("normal", _kasten_stil(ROT))
		b.add_theme_stylebox_override("hover", _kasten_stil(Color("c8523b")))
		b.add_theme_stylebox_override("pressed", _kasten_stil(Color("93301f")))
		for z in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(z, PAPIER)
		b.add_theme_font_size_override("font_size", 25)
	b.pressed.connect(func() -> void:
		Ton.spiele("klick", 0.7)
		f.call())
	v.add_child(b)
	return b


func _feld(v: Container, wert: String, hinweis: String, laenge: int) -> LineEdit:
	var f := LineEdit.new()
	f.text = wert
	f.placeholder_text = hinweis
	f.max_length = laenge
	f.alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.context_menu_enabled = false
	v.add_child(f)
	return f


func haupt() -> void:
	var v := _neu("", 620)
	_text(v, "tribut", 66, ROT)
	var r := einst.regeln
	var satz: Label
	var frisch := func() -> void: satz.text = r.satz()
	_auswahl(v, "Modus", Regeln.MODI, r.modus, func(x: int) -> void:
		r.modus = x
		haupt())
	if r.waehlt():
		_auswahl(v, "Progression", {0: "Balanced", 1: "Unfair"}, r.unfair, func(x: int) -> void:
			r.unfair = x
			frisch.call())
	var z := HBoxContainer.new()
	z.add_theme_constant_override("separation", 12)
	v.add_child(z)
	_knopf(z, "Karte: " + ("Zufall" if einst.karte == "zufall" else Karte.name_von(einst.karte)), karten)
	_knopf(z, "Regeln: " + r.kurz(), regeln)
	satz = _text(v, r.satz(), 16)
	_knopf(v, "Online", online.bind(""), true)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	_knopf(h, "Gegen Bot", gegen_bot)
	_knopf(h, "Figur", figur)
	_knopf(h, "Einstellungen", einstellungen.bind(haupt))
	_knopf(v, "Beenden", func() -> void: beenden.emit())


## Alle Karten mit kleinem Grundriss. Die Auswahl lädt die Karte gleich in den Hintergrund.
func karten() -> void:
	var v := _neu("Karte", 900)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for id: String in Karte.alle():
		var b := _knopf(g, "", func() -> void:
			einst.karte = id
			geaendert.emit()
			karte_gewaehlt.emit()
			haupt())
		b.custom_minimum_size = Vector2(200, 132)
		if id == einst.karte:
			b.add_theme_stylebox_override("normal", _kasten_stil(Color("dcc9a6"), 2))
		var p := Grundriss.new(id)
		p.position = Vector2(14, 10)
		p.size = Vector2(174, 88)
		b.add_child(p)
		var l := Label.new()
		l.text = Karte.name_von(id)
		l.add_theme_font_size_override("font_size", 16)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 102)
		l.size = Vector2(202, 24)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	_knopf(h, "Zufall", func() -> void:
		einst.karte = "zufall"
		geaendert.emit()
		karte_gewaehlt.emit()
		haupt())
	_knopf(h, "Zurück", haupt)


func regeln() -> void:
	var v := _neu("Regeln", 640)
	var r := einst.regeln
	_regler(v, "Siegkills", 3, 25, 1, r.ziel, "%d", func(x: float) -> void: r.ziel = int(x))
	if r.waehlt():
		_auswahl(v, "Kills bis tribut", {1: "1", 2: "2", 3: "3"}, r.takt, func(x: int) -> void: r.takt = x)
	_auswahl(v, "Best of", {1: "1", 3: "3", 5: "5"}, r.serie, func(x: int) -> void: r.serie = x)
	_auswahl(v, "Kartenwechsel", {0: "Nie", 1: "Jede Runde", 2: "Jedes Duell"}, r.wechsel, func(x: int) -> void: r.wechsel = x)
	_auswahl(v, "Haken", {1: "An", 0: "Aus"}, r.haken, func(x: int) -> void: r.haken = x)
	if r.modus == Regeln.ARENA:
		_auswahl(v, "Waffe verbraucht", {1: "An", 0: "Aus"}, r.verbraucht, func(x: int) -> void: r.verbraucht = x)
	else:
		_auswahl(v, "Waffen", {0: "Standard", 1: "Gemischt"}, r.gemischt, func(x: int) -> void: r.gemischt = x)
	_knopf(v, "Fertig", haupt, true)


## Jede Aktion frei belegbar: Knopf drücken, dann Taste oder Mausknopf.
func steuerung(zurueck: Callable) -> void:
	var v := _neu("Steuerung", 760)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	for a: String in Einstellungen.TASTEN:
		var h := HBoxContainer.new()
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(h)
		var l := Label.new()
		l.text = Einstellungen.TASTEN[a][0]
		l.custom_minimum_size.x = 130
		h.add_child(l)
		var b := Button.new()
		b.text = einst.tastenname(a)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void:
			if _belegt == "":
				_belegt = a
				_belegt_ab = Time.get_ticks_msec()
				_danach = steuerung.bind(zurueck)
				b.text = "Taste drücken …")
		h.add_child(b)
	_knopf(v, "Standard", func() -> void:
		einst.tasten_zurueck()
		geaendert.emit()
		steuerung(zurueck))
	_knopf(v, "Fertig", zurueck, true)


var _belegt := ""
var _belegt_ab := 0
var _danach: Callable


## Fängt die nächste Taste ab, solange eine Belegung wartet. Esc bricht ab.
func _input(e: InputEvent) -> void:
	if _belegt == "":
		return
	var code := 0
	if e is InputEventKey and e.pressed and not e.echo:
		code = e.physical_keycode
	elif e is InputEventMouseButton and e.pressed and not e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and Time.get_ticks_msec() - _belegt_ab > 100:
		code = -e.button_index
	if code == 0:
		return
	get_viewport().set_input_as_handled()
	if code != KEY_ESCAPE:
		einst.belege(_belegt, code)
		geaendert.emit()
	_belegt = ""
	_danach.call()


func gegen_bot() -> void:
	var v := _neu("Gegen Bot", 520)
	_auswahl(v, "Gegner", {"ziel": "Übungsziel", "leicht": "Leicht", "mittel": "Mittel", "schwer": "Schwer"}, einst.bot, func(x: String) -> void: einst.bot = x)
	_knopf(v, "Start", func() -> void: ueben.emit(), true)
	_knopf(v, "Zurück", haupt)


## Beschriftete Reihe von Knöpfen, von denen genau einer gilt. Schlüssel dürfen Zahlen oder Texte sein.
func _auswahl(v: Container, name_: String, werte: Dictionary, wert: Variant, f: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	var l := Label.new()
	l.text = name_
	l.custom_minimum_size.x = 150
	h.add_child(l)
	var gruppe := ButtonGroup.new()
	for k: Variant in werte:
		var b := Button.new()
		b.text = werte[k]
		b.toggle_mode = true
		b.button_group = gruppe
		b.button_pressed = k == wert
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		for z in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := _kasten_stil(ROT if "pressed" in z else (Color("fffaf0") if z == "hover" else Color("ede0c8")))
			s.set_content_margin_all(7)
			b.add_theme_stylebox_override(z, s)
		b.add_theme_color_override("font_pressed_color", PAPIER)
		b.add_theme_color_override("font_hover_pressed_color", PAPIER)
		b.pressed.connect(func() -> void:
			Ton.spiele("klick", 0.6)
			f.call(k)
			geaendert.emit())
		h.add_child(b)
	return h


## Die fünf Statuen stehen dahinter in der Welt, hier liegen nur die Knöpfe am unteren Rand.
func figur() -> void:
	var v := _neu("", 860)
	_mitte.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_mitte.offset_top = -250
	_schleier.hide()
	figurenwahl.emit(true)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var gruppe := ButtonGroup.new()
	for id: String in Figur.GESTALTEN:
		var b := _knopf(h, Figur.GESTALTEN[id], func() -> void:
			einst.gestalt = id
			geaendert.emit())
		b.toggle_mode = true
		b.button_group = gruppe
		b.button_pressed = einst.gestalt == id
		b.add_theme_stylebox_override("pressed", _kasten_stil(Color("dcc9a6"), 2))
	var f := HBoxContainer.new()
	f.alignment = BoxContainer.ALIGNMENT_CENTER
	f.add_theme_constant_override("separation", 12)
	v.add_child(f)
	var farben := ButtonGroup.new()
	for id: String in Figur.FARBEN:
		var b := Button.new()
		b.custom_minimum_size = Vector2(46, 46)
		b.toggle_mode = true
		b.button_group = farben
		b.button_pressed = einst.farbe == id
		for z in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := _kasten_stil(Figur.FARBEN[id], 4 if z in ["pressed", "hover_pressed"] else 0)
			s.border_color = TINTE
			s.set_corner_radius_all(23)
			b.add_theme_stylebox_override(z, s)
		b.pressed.connect(func() -> void:
			Ton.spiele("klick", 0.7)
			einst.farbe = id
			geaendert.emit())
		f.add_child(b)
	_knopf(v, "Fertig", func() -> void:
		figurenwahl.emit(false)
		haupt(), true)


func online(meldung := "") -> void:
	var v := _neu("Online", 620)
	var name_ := _feld(v, einst.name, "Dein Name", 12)
	name_.text_changed.connect(func(t: String) -> void:
		einst.name = Netz.putze(t)
		geaendert.emit())
	_auswahl(v, "Neues Duell", {0: "Nur mit Code", 1: "Öffentlich"}, int(_oeffentlich), func(x: int) -> void: _oeffentlich = x == 1)
	_knopf(v, "Duell eröffnen", func() -> void: eroeffnen.emit(_oeffentlich), true)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var code := _feld(h, "", "Code", 15)
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code.text_submitted.connect(func(t: String) -> void: beitreten.emit(t))
	_knopf(h, "Beitreten", func() -> void: beitreten.emit(code.text))
	if meldung:
		_text(v, meldung, 17, ROT)
	_text(v, "Offene Duelle", 22)
	var rolle := ScrollContainer.new()
	rolle.custom_minimum_size.y = 168
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolle)
	_offene = VBoxContainer.new()
	_offene.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_offene.add_theme_constant_override("separation", 8)
	rolle.add_child(_offene)
	_text(_offene, "Suche …")
	_knopf(v, "Zurück", haupt)
	liste_an.emit(true)


## Offene Duelle: [{kennung, name, karte, modus, passt}, …]
func zeige_offene(liste: Array, da := true) -> void:
	if _offene == null:
		return
	for k in _offene.get_children():
		_offene.remove_child(k)
		k.queue_free()
	if liste.is_empty():
		_text(_offene, "Gerade ist keins offen." if da else "Keine Verbindung zum Internet.")
	for e: Dictionary in liste:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		_offene.add_child(h)
		var karte := "Zufall" if e["karte"] == "zufall" else Karte.name_von(e["karte"])
		var l := _text(h, "%s · %s · %s" % [e["name"], karte, Regeln.MODI[e["modus"]]])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_stretch_ratio = 2.4
		var b := _knopf(h, "Beitreten" if e["passt"] else "Andere Version", func() -> void: beitreten_offen.emit(e["kennung"]))
		b.disabled = not e["passt"]
		b.add_theme_color_override("font_disabled_color", Color(TINTE, 0.6))


func warten(t: String) -> void:
	var v := _neu("Online")
	_code = _text(v, "", 54, ROT)
	_code.hide()
	_meldung = _text(v, t)
	_knopf(v, "Abbrechen", func() -> void: zum_menue.emit())


func zeige_code(code: String, wlan: bool) -> void:
	if _code == null:
		return
	if code.is_empty():
		_meldung.text = "Dein Duell steht in der Liste.\nEs geht los, sobald jemand beitritt."
		return
	_code.text = code
	_code.add_theme_font_size_override("font_size", 34 if wlan else 54)
	_code.show()
	_meldung.text = "Gerade kein Internet.\nIm selben WLAN klappt es mit dieser Adresse als Code." if wlan else "Schick deinem Gegner diesen Code."
	var b := _knopf(_code.get_parent(), "Code kopieren", func() -> void: DisplayServer.clipboard_set(code))
	b.get_parent().move_child(b, 3)


func pause(online_: bool) -> void:
	var v := _neu("Einstellungen" if online_ else "Pause", 680)
	_regler_alle(v)
	_knopf(v, "Steuerung", steuerung.bind(pause.bind(online_)))
	_knopf(v, "Weiterspielen", func() -> void: weiter.emit(), true)
	_knopf(v, "Zum Menü", func() -> void: zum_menue.emit())


func einstellungen(zurueck: Callable) -> void:
	var v := _neu("Einstellungen", 680)
	_regler_alle(v)
	_knopf(v, "Steuerung", steuerung.bind(einstellungen.bind(zurueck)))
	_text(v, "Eigener Vermittler (noray), sonst leer lassen", 15)
	var f := _feld(v, einst.vermittler, "Adresse", 80)
	f.text_changed.connect(func(t: String) -> void:
		einst.vermittler = t.strip_edges()
		geaendert.emit())
	_knopf(v, "Zurück", zurueck)


func _regler_alle(v: Container) -> void:
	_regler(v, "Sichtfeld", 80, 120, 1, einst.sichtfeld, "%d°", func(x: float) -> void: einst.sichtfeld = x)
	_regler(v, "Empfindlichkeit", 0.1, 3, 0.05, einst.maus, "%.2f", func(x: float) -> void: einst.maus = x)
	_regler(v, "Lautstärke", 0, 100, 1, einst.laut * 100.0, "%d %%", func(x: float) -> void: einst.laut = x / 100.0)
	_auswahl(v, "Auflösung", Schaerfe.WAHL, einst.zeilen, func(x: int) -> void: einst.zeilen = x)
	_auswahl(v, "Bildrate", {0: "Maximal", 1: "Fest 60"}, int(einst.fest60), func(x: int) -> void: einst.fest60 = x == 1)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	_knopf(h, "Vollbild", func() -> void:
		var voll := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if voll else DisplayServer.WINDOW_MODE_FULLSCREEN))
	var b := _knopf(h, "", func() -> void: pass)
	var zeig := func() -> void: b.text = "Bildrate zeigen: " + ("an" if einst.zeig_bilder else "aus")
	zeig.call()
	b.pressed.connect(func() -> void:
		einst.zeig_bilder = not einst.zeig_bilder
		zeig.call()
		geaendert.emit())


func _regler(v: Container, name_: String, von: float, bis: float, schritt: float, wert: float, form: String, f: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var l := Label.new()
	l.text = name_
	l.custom_minimum_size.x = 150
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = von
	s.max_value = bis
	s.step = schritt
	s.value = wert
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var z := Label.new()
	z.text = form % wert
	z.custom_minimum_size.x = 64
	z.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(z)
	s.value_changed.connect(func(x: float) -> void:
		z.text = form % x
		f.call(x)
		geaendert.emit())


## werte: [[Beschriftung, Wert], …]
func ende(titel: String, stand: String, werte: Array, knopf: String) -> void:
	var v := _neu(titel, 480)
	_text(v, stand, 52, ROT)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(g)
	for z: Array in werte:
		for i in 2:
			var l := Label.new()
			l.text = z[i]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if i else HORIZONTAL_ALIGNMENT_LEFT
			l.custom_minimum_size.x = 130
			g.add_child(l)
	_meldung = _text(v, "", 15)
	_knopf(v, knopf, func() -> void: nochmal.emit(), true)
	_knopf(v, "Zum Menü", func() -> void: zum_menue.emit())


func melde(t: String) -> void:
	if _meldung:
		_meldung.text = t
