class_name Menue
extends Control
## Alle Menüs. Sie stehen auf einer Steinplatte (Stele), nur Figurenwahl und Endstand liegen als dunkle Fläche über dem Bild.

signal ueben
signal eroeffnen(oeffentlich: bool)
signal tauschen  # Lobby: Teams neu einteilen
signal los
signal beitreten_offen(kennung: String)
signal liste_an(an: bool)
signal beitreten(code: String)
signal weiter
signal zum_menue
signal nochmal
signal geaendert
signal beenden
signal figurenwahl(an: bool)

enum { NEU, BEITRETEN, BOT }  # Reiter der Seite „Spielen“

var einst: Einstellungen
var _seite: Control
var _spalte := 104.0  # Breite der Beschriftungen auf dieser Seite
var stele := Stele.new()
var _mitte := HBoxContainer.new()  # für die dunklen Flächen
var _schleier := ColorRect.new()
var _code: Label
var _meldung: Label


func _init(e: Einstellungen) -> void:
	einst = e
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Stil.thema()
	_schleier.set_anchors_preset(Control.PRESET_FULL_RECT)
	_schleier.color = Color(0.1, 0.05, 0.03, 0.3)
	_schleier.hide()
	add_child(_schleier)
	add_child(stele)
	_mitte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mitte)
	_stelle_links()


func _stelle_links() -> void:
	_mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mitte.offset_left = 34
	_mitte.alignment = BoxContainer.ALIGNMENT_BEGIN


var _offene: VBoxContainer  # Liste auf der Online-Seite
var _oeffentlich := false
var neuere := ""  # Nummer einer neueren Version, wenn es eine gibt
var _neues: Neues  # nur auf der ersten Seite, rechts unten
var _reiter := NEU
var _schlicht := false  # Seite liegt als dunkle Fläche über dem Bild
var waffenbilder := {}  # von der Wahl einmal aufgenommen


## Räumt die alte Seite weg
func _raeume() -> void:
	_belegt = ""
	_belegt_knopf = ""
	_code = null
	_meldung = null
	if _offene:
		_offene = null
		liste_an.emit(false)
	if _neues:
		_neues.queue_free()
		_neues = null
	if _seite:
		_seite.hide()
		_seite.queue_free()
		_stelle_links()


## Neue Seite auf der Steinplatte
func _neu(titel: String, breite := 420.0, spalte := 112.0) -> VBoxContainer:
	_raeume()
	_spalte = spalte
	_schlicht = false
	var v := VBoxContainer.new()
	v.theme = Stil.steinthema()
	v.add_theme_constant_override("separation", 3)
	if titel:
		_titel(v, titel, 44)
		_luft(v, 4)
	stele.zeige(v, breite)
	_seite = v
	show()
	return v


## Neue Seite auf einer dunklen Fläche
func _neu_schlicht(breite: float) -> VBoxContainer:
	_raeume()
	_schlicht = true
	stele.hide()
	var p := Tafel.new(breite)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_mitte.add_child(p)
	_seite = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	p.add_child(v)
	show()
	return v


func _luft(v: Container, hoch: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = hoch
	v.add_child(c)


func _titel(v: Control, t: String, g: int) -> Label:
	var l := Label.new()
	l.text = Stil.gross(t)
	l.add_theme_font_override("font", Stil.stein)
	l.add_theme_font_size_override("font_size", g)
	v.add_child(l)
	return l


## Fließtext, links wie auf einer Inschrift
func _text(v: Control, t: String, g := 18) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", Stil.text)
	l.add_theme_font_size_override("font_size", g)
	v.add_child(l)
	return l


## Beschriftung einer Zeile
func _name(h: Container, t: String, breite: float) -> Label:
	var l := Label.new()
	l.text = t
	l.custom_minimum_size.x = breite
	h.add_child(l)
	return l


func _reihe(v: Container, abstand := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", abstand)
	v.add_child(h)
	return h


## Zeile mit Beschriftung, auf dem Stein mit feiner Linie darunter
func _zeile(v: Container, name_: String, abstand := 22) -> HBoxContainer:
	var h := _reihe(v, abstand)
	h.custom_minimum_size.y = 37
	h.draw.connect(func() -> void: h.draw_rect(Rect2(0, h.size.y, h.size.x, 1.5), Stil.RITZE))
	_name(h, name_, _spalte - abstand)
	return h


## Macht alle Knöpfe einer Zeile gleich breit
func _gleich(h: Container) -> void:
	for b in h.get_children():
		(b as Button).clip_text = true


func _knopf(v: Container, t: String, f: Callable, haupt_ := false) -> Button:
	var b := Button.new()
	b.text = Stil.gross(t)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", Stil.stein)
	if _schlicht:
		b.add_theme_font_size_override("font_size", 25 if haupt_ else 17)
		Stil.knopf(b, haupt_, 7.0)
	else:
		b.add_theme_font_size_override("font_size", 36 if haupt_ else 22)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		Stil.steinknopf(b, haupt_)
	b.pressed.connect(func() -> void:
		Ton.spiele("klick", 0.7)
		f.call())
	v.add_child(b)
	return b


## Letzte Zeile einer Seite: links der wichtige Knopf, rechts der Weg zurück
func _fuss(v: Container, t: String, f: Callable, zurueck := Callable(), zurueck_text := "Zurück") -> void:
	_luft(v, 8)
	var h := _reihe(v)
	_knopf(h, t, f, true)
	if zurueck.is_valid():
		var b := _knopf(h, zurueck_text, zurueck)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Zeile, die zu einer weiteren Seite führt: Name, Wert und Pfeil
func _weiter(v: Container, name_: String, wert: String, f: Callable) -> void:
	var b := _knopf(_zeile(v, name_), wert, f)
	b.text = wert
	b.remove_theme_font_override("font")
	b.remove_theme_font_size_override("font_size")
	b.draw.connect(func() -> void:
		var p := Vector2(b.size.x - 8.0, b.size.y / 2.0)
		b.draw_polyline(PackedVector2Array([p + Vector2(-5, -7), p + Vector2(2, 0), p + Vector2(-5, 7)]), Stil.ROT if b.is_hovered() else Stil.KERBE, 3.0, true))


func _feld(v: Container, wert: String, hinweis: String, laenge: int) -> LineEdit:
	var f := LineEdit.new()
	f.text = wert
	f.placeholder_text = hinweis
	f.max_length = laenge
	f.context_menu_enabled = false
	v.add_child(f)
	return f


func neuere_da(nummer: String) -> void:
	neuere = nummer
	if _neues and visible:
		haupt()


func haupt() -> void:
	var v := _neu("", 366)
	_schleier.hide()
	var name_ := _titel(v, "Tribun", 92)
	name_.add_theme_constant_override("line_spacing", 0)
	var linie := ColorRect.new()
	linie.color = Stil.RITZE
	linie.custom_minimum_size.y = 2
	v.add_child(linie)
	_luft(v, 14)
	_knopf(v, "Spielen", spielen, true).add_theme_font_size_override("font_size", 47)
	_luft(v, 6)
	for z: Array in [["Figur", figur], ["Waffen", waffen.bind(haupt)], ["Einstellungen", einstellungen.bind(haupt)], ["Beenden", func() -> void: beenden.emit()]]:
		_knopf(v, z[0], z[1]).add_theme_font_size_override("font_size", 32)
	_luft(v, 16)
	if neuere:
		var b := _knopf(v, "", func() -> void: OS.shell_open(Neueste.SEITE), true)
		b.text = "%s ist da, jetzt laden" % neuere
		b.add_theme_font_override("font", Stil.halb)
		b.add_theme_font_size_override("font_size", 20)
	_text(v, Neueste.eigene(), 17)
	_neues = Neues.new()
	add_child(_neues)


## Alles für eine Partie: selbst eröffnen, beitreten oder gegen Bots
func spielen(meldung := "") -> void:
	var v := _neu("Spielen", 730, 142)
	_schleier.hide()
	var reiter := _reihe(v, 34)
	var gruppe := ButtonGroup.new()
	for z: Array in [[NEU, "Neues Duell"], [BEITRETEN, "Beitreten"], [BOT, "Gegen Bot"]]:
		var b := _knopf(reiter, z[1], func() -> void:
			_reiter = z[0]
			spielen())
		b.size_flags_horizontal = Control.SIZE_FILL
		b.add_theme_font_size_override("font_size", 26)
		b.toggle_mode = true
		b.button_group = gruppe
		b.button_pressed = _reiter == z[0]
		Stil.steinknopf(b, false)
	_luft(v, 8)
	if meldung:
		_text(v, meldung, 19).add_theme_color_override("font_color", Stil.ROT)
	if _reiter == BEITRETEN:
		_beitreten(v)
		return
	var r := einst.regeln
	_weiter(v, "Karte", _kartenname(einst.karte), karten)
	_auswahl(v, "Modus", Regeln.MODI, r.modus, func(x: int) -> void:
		r.modus = x
		spielen.call_deferred())
	if r.waehlt():
		_auswahl(v, "Progression", {0: "Balanced", 1: "Unfair"}, r.unfair, func(x: int) -> void:
			r.unfair = x
			spielen.call_deferred())
	var belagerung := r.modus == Regeln.BELAGERUNG  # Größe und Stärke der Bots stehen dort fest
	if not belagerung:
		_auswahl(v, "Größe", GROESSEN, int(einst.zu_viert), func(x: int) -> void:
			einst.zu_viert = x == 1
			if einst.zu_viert and einst.bot == "ziel":
				einst.bot = "leicht"
			spielen.call_deferred())
	if belagerung and _reiter == BOT:
		pass
	elif _reiter == BOT:
		_auswahl(v, "Bots" if einst.zu_viert else "Gegner", {"leicht": "Leicht", "mittel": "Mittel", "schwer": "Schwer"} if einst.zu_viert else {"ziel": "Übungsziel", "leicht": "Leicht", "mittel": "Mittel", "schwer": "Schwer"}, einst.bot, func(x: String) -> void: einst.bot = x)
	else:
		_auswahl(v, "Sichtbar", {0: "Nur mit Code", 1: "Öffentlich"}, int(_oeffentlich), func(x: int) -> void: _oeffentlich = x == 1)
	_weiter(v, "Regeln", r.kurz(), regeln)
	if _reiter == NEU:
		_namensfeld(v)
	_luft(v, 4)
	_text(v, r.satz(), 18)
	if _reiter == BOT:
		_fuss(v, "Starten", func() -> void: ueben.emit(), haupt)
	else:
		_fuss(v, "Eröffnen", func() -> void: eroeffnen.emit(_oeffentlich), haupt)


func _namensfeld(v: Container) -> void:
	var f := _feld(_zeile(v, "Dein Name"), einst.name, "Dein Name", 12)
	f.custom_minimum_size.x = 260
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.text_changed.connect(func(t: String) -> void:
		einst.name = Netz.putze(t)
		geaendert.emit())


func _beitreten(v: Container) -> void:
	_namensfeld(v)
	var h := _zeile(v, "Code")
	var code := _feld(h, "", "Code", 15)
	code.custom_minimum_size.x = 260
	code.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	code.text_submitted.connect(func(t: String) -> void: beitreten.emit(t))
	_knopf(h, "Beitreten", func() -> void: beitreten.emit(code.text)).add_theme_color_override("font_color", Stil.ROT)
	_luft(v, 10)
	_titel(v, "Offene Duelle", 24)
	var rolle := ScrollContainer.new()
	rolle.custom_minimum_size.y = 210
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolle)
	_offene = VBoxContainer.new()
	_offene.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_offene.add_theme_constant_override("separation", 3)
	rolle.add_child(_offene)
	_text(_offene, "Suche …", 19)
	_luft(v, 8)
	_knopf(v, "Zurück", haupt)
	liste_an.emit(true)


## Zurück aus einem Netzspiel, mit dem Grund dafür
func online(meldung := "") -> void:
	_reiter = BEITRETEN
	spielen(meldung)


func gegen_bot() -> void:
	_reiter = BOT
	spielen()


## Alle Waffen im Vergleich
func waffen(zurueck: Callable) -> void:
	var v := _neu("Waffen", Waffentafel.BREITE + 60.0)
	v.add_child(Waffentafel.new(waffenbilder))
	_text(v, "Reichweite: voller Schaden bis zu dieser Entfernung, weit weg noch so viel Prozent. Kill: Treffer bei 100 Leben aus der Nähe.", 17)
	_text(v, "Mit jeder Waffe: kurzer Schlag auf %s, %d Schaden bis %s m. Granate: tötet bis %s m sicher und trifft bis %s m, Deckung schützt." % [einst.tastenname("schlagen"), int(Werte.SCHLAG), Waffentafel.komma(Werte.SCHLAG_WEIT), Waffentafel.komma(Werte.GRANATE_TOD), Waffentafel.komma(Werte.GRANATE_WEIT)], 17)
	_text(v, "Karpfen: %s halten schützt vorn den Oberkörper, %s wirft die Pfanne. Igel: deckt vorn alles außer den Füßen, im Sprint nur links, macht langsam." % [einst.tastenname("zielen"), einst.tastenname("granate")], 17)
	_fuss(v, "Zurück", zurueck)


static func _kartenname(id: String) -> String:
	return {"zufall": "Zufall", "wahl": "Beide wählen"}.get(id, "") if id in ["zufall", "wahl"] else Karte.name_von(id)


## Alle Karten mit einem Bild daraus.
## „Zufall“ füllt die letzte Reihe auf, „Beide wählen“ steht flach darunter. Ist die Reihe schon voll, teilen sich beide die flache.
func karten() -> void:
	var v := _neu("Karte", 0.0)
	var alle := Karte.angebot() + ["zufall", "wahl"]
	var bilder := Karte.angebot().size()
	var spalten := 4 if bilder <= 11 else 5
	var flach := bilder if bilder % spalten == 0 else bilder + 1
	var h: HBoxContainer
	for i in alle.size():
		if i == flach or i < flach and i % spalten == 0:
			h = _reihe(v)
		var id: String = alle[i]
		var b := Kartenfeld.new(id, _kartenname(id), id == einst.karte)
		b.pressed.connect(func() -> void:
			Ton.spiele("klick", 0.7)
			einst.karte = id
			geaendert.emit()
			spielen())
		if i >= flach:
			b.custom_minimum_size.y = 58
		if i >= bilder:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	_text(v, "Beide wählen: Vor jedem Duell wählt jeder eine Karte, das Los entscheidet. Gespielte Karten fallen weg, bis alle dran waren.", 17)
	_luft(v, 4)
	_knopf(v, "Zurück", spielen)


func regeln() -> void:
	var v := _neu("Regeln", 620, 172)
	var r := einst.regeln
	var gungame := r.modus == Regeln.GUNGAME
	var belagerung := r.modus == Regeln.BELAGERUNG
	if not gungame and not belagerung:
		_regler(v, "Siegpunkte" if r.mit_flagge() else "Siegkills", 1, 25, 1, r.ziel, "%d", func(x: float) -> void: r.ziel = int(x))
	if r.waehlt():
		_auswahl(v, "Kills bis tribut", {1: "1", 2: "2", 3: "3"}, r.takt, func(x: int) -> void: r.takt = x)
	if not belagerung:
		_auswahl(v, "Best of", {1: "1", 3: "3", 5: "5"}, r.serie, func(x: int) -> void: r.serie = x)
	if einst.karte != "wahl":  # sonst wählen ohnehin beide vor jedem Duell
		_auswahl(v, "Kartenwechsel", {0: "Nie", 2: "Jedes Duell"} if gungame else {0: "Nie", 1: "Jede Welle" if belagerung else "Jede Runde", 2: "Jedes Duell"}, Regeln.DUELL if gungame and r.wechsel else r.wechsel, func(x: int) -> void: r.wechsel = x)
	_auswahl(v, "Haken", {1: "An", 0: "Aus"}, r.haken, func(x: int) -> void: r.haken = x)
	if not belagerung:
		_auswahl(v, "Flagge", {1: "An", 0: "Aus"}, r.flagge, func(x: int) -> void:
			r.flagge = x
			regeln())
	if r.modus == Regeln.ARENA:
		_auswahl(v, "Waffe verbraucht", {1: "An", 0: "Aus"}, r.verbraucht, func(x: int) -> void: r.verbraucht = x)
	elif not gungame:
		_auswahl(v, "Waffen", {0: "Standard", 1: "Gemischt"}, r.gemischt, func(x: int) -> void: r.gemischt = x)
	if r.mit_flagge():
		_text(v, "Wer lange genug allein bei der Flagge steht, %s. Die Zeiten passen sich Karte und Tempo an." % ("bekommt die nächste Waffe" if gungame else "gewinnt die Runde"))
	_fuss(v, "Fertig", spielen)


## Jede Aktion frei belegbar: Knopf drücken, dann Taste oder Mausknopf.
func steuerung(zurueck: Callable) -> void:
	var v := _neu("Steuerung", 760, 190)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	for a: String in Einstellungen.TASTEN:
		if a == "haken" and not einst.regeln.haken:
			continue
		var h := HBoxContainer.new()
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(h)
		var l := Label.new()
		l.text = Einstellungen.TASTEN[a][0]
		l.custom_minimum_size.x = 118
		h.add_child(l)
		var b := Button.new()
		b.text = einst.tastenname(a)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		_belegbar(b, 3.0)
		b.pressed.connect(func() -> void:
			if _belegt == "":
				_belegt = a
				_belegt_ab = Time.get_ticks_msec()
				_danach = steuerung.bind(zurueck)
				b.text = "Taste drücken …")
		h.add_child(b)
	_umschalten(v, 0)
	_fuss(v, "Fertig", zurueck, func() -> void:
		einst.tasten_zurueck()
		geaendert.emit()
		steuerung(zurueck), "Standard")


## Halten oder umschalten. geraet: 0 = Tastatur und Maus, 1 = Controller
func _umschalten(v: Container, geraet: int) -> void:
	_auswahl(v, "Ducken, Rutschen", {0: "Halten", 1: "Umschalten"}, int(einst.ducken_umschalten[geraet]), func(x: int) -> void: einst.ducken_umschalten[geraet] = x == 1)
	_auswahl(v, "Zielen", {0: "Halten", 1: "Umschalten"}, int(einst.zielen_umschalten[geraet]), func(x: int) -> void: einst.zielen_umschalten[geraet] = x == 1)


## Was am Controller einstellbar ist, dazu die Belegung: Knopf anklicken, dann am Controller drücken. Start oder Esc bricht ab.
func controller(zurueck: Callable) -> void:
	var v := _neu("Controller", 760, 190)
	_regler(v, "Empfindlichkeit", 0.3, 2.5, 0.05, einst.stick, "%.2f", func(x: float) -> void: einst.stick = x)
	_auswahl(v, "Vibration", {1: "An", 0: "Aus"}, int(einst.vibration), func(x: int) -> void: einst.vibration = x == 1)
	_auswahl(v, "Hoch und runter", {0: "Normal", 1: "Umgekehrt"}, int(einst.stick_umgekehrt), func(x: int) -> void: einst.stick_umgekehrt = x == 1)
	_umschalten(v, 1)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 2)
	v.add_child(g)
	for a: String in Controller.STANDARD:
		if a == "haken" and not einst.regeln.haken:
			continue
		var h := _reihe(g)
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_name(h, Einstellungen.TASTEN[a][0], 118)
		var b := Button.new()
		var n: Array = Controller.NAMEN[einst.knoepfe[a]]
		var name_: String = n[0] if n[0] == n[1] else "%s / %s" % n
		b.text = name_
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		_belegbar(b, 2.0)
		b.pressed.connect(func() -> void:
			if _belegt_knopf == "":
				_belegt_knopf = a
				_danach = controller.bind(zurueck)
				b.text = "Knopf drücken …")
		h.add_child(b)
	_text(v, "Linker Stick läuft, rechter schaut. LS / L3 und RS / R3: Stick eindrücken. Sprint schaltet um. Start ist immer Pause.", 17)
	_fuss(v, "Fertig", zurueck, func() -> void:
		einst.knoepfe = Controller.STANDARD.duplicate()
		geaendert.emit()
		controller(zurueck), "Standard")


## Feld mit einer Taste: unterstrichen, damit man sieht, dass man es anklicken kann
func _belegbar(b: Button, hoch: float) -> void:
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	Stil.steinknopf(b, false, hoch)
	b.draw.connect(func() -> void: b.draw_rect(Rect2(0, b.size.y - 1.5, b.size.x, 1.5), Stil.RITZE))


var _belegt_knopf := ""  # wartet auf einen Knopf am Controller
var _belegt := ""
var _belegt_ab := 0
var _danach: Callable


## Fängt die nächste Taste ab, solange eine Belegung wartet. Esc bricht ab.
func _input(e: InputEvent) -> void:
	if _belegt_knopf:
		var knopf := Controller.knopf_von(e)
		if knopf >= 0:
			einst.belege_knopf(_belegt_knopf, knopf)
			geaendert.emit()
		if knopf >= 0 or e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
			get_viewport().set_input_as_handled()
			_belegt_knopf = ""
			_danach.call()
		return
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


const GROESSEN := {0: "1 gegen 1", 1: "2 gegen 2"}


## Beschriftete Reihe von Knöpfen, von denen genau einer gilt. Schlüssel dürfen Zahlen oder Texte sein.
func _auswahl(v: Container, name_: String, werte: Dictionary, wert: Variant, f: Callable) -> HBoxContainer:
	var h := _zeile(v, name_)
	var gruppe := ButtonGroup.new()
	for k: Variant in werte:
		var b := Button.new()
		b.text = werte[k]
		b.toggle_mode = true
		b.button_group = gruppe
		b.button_pressed = k == wert
		Stil.steinknopf(b, false, 4.0)
		b.pressed.connect(func() -> void:
			Ton.spiele("klick", 0.6)
			f.call(k)
			geaendert.emit())
		h.add_child(b)
	return h


## Die fünf Statuen stehen dahinter in der Welt, hier liegen nur die Knöpfe am unteren Rand.
func figur() -> void:
	var v := _neu_schlicht(860)
	_mitte.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_mitte.offset_top = -190
	_mitte.offset_bottom = -14
	_mitte.alignment = BoxContainer.ALIGNMENT_CENTER
	_schleier.hide()
	figurenwahl.emit(true)
	var h := _reihe(v)
	var gruppe := ButtonGroup.new()
	for id: String in Figur.GESTALTEN:
		var b := _knopf(h, Figur.GESTALTEN[id], func() -> void:
			einst.gestalt = id
			geaendert.emit())
		b.toggle_mode = true
		b.button_group = gruppe
		b.button_pressed = einst.gestalt == id
		Stil.knopf(b, false, 7.0)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 15)
	var f := _reihe(v, 10)  # Farben links, Fertig rechts daneben: So bleibt die Tafel flach und verdeckt keine Figur
	var farben := ButtonGroup.new()
	for id: String in Figur.FARBEN:
		var b := Button.new()
		b.custom_minimum_size = Vector2(46, 46)
		b.toggle_mode = true
		b.button_group = farben
		b.button_pressed = einst.farbe == id
		for z in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := Stil.kasten(Figur.FARBEN[id])
			s.set_border_width_all(4 if z in ["pressed", "hover_pressed"] else 3)
			s.border_color = Stil.KNOCHEN if z in ["pressed", "hover_pressed"] else Color(0, 0, 0, 0.3)
			s.set_corner_radius_all(23)
			b.add_theme_stylebox_override(z, s)
		b.pressed.connect(func() -> void:
			Ton.spiele("klick", 0.7)
			einst.farbe = id
			geaendert.emit())
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		f.add_child(b)
	_knopf(f, "Fertig", func() -> void:
		figurenwahl.emit(false)
		haupt(), true)


## Offene Duelle: [{kennung, name, karte, modus, passt, groesse}, …]
func zeige_offene(liste: Array, da := true) -> void:
	if _offene == null:
		return
	for k in _offene.get_children():
		_offene.remove_child(k)
		k.queue_free()
	if liste.is_empty():
		_text(_offene, "Gerade ist keins offen." if da else "Keine Verbindung zum Internet.", 19)
	for e: Dictionary in liste:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		_offene.add_child(h)
		var karte := _kartenname(e["karte"])
		var l := _text(h, "%s · %s · %s%s" % [e["name"], karte, Regeln.MODI[e["modus"]], " · 2 gegen 2" if e.get("groesse", 2) == 4 else ""], 20)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_stretch_ratio = 2.4
		var b := _knopf(h, "Beitreten" if e["passt"] else "Andere Version", func() -> void: beitreten_offen.emit(e["kennung"]))
		b.disabled = not e["passt"]


func warten(t: String) -> void:
	var v := _neu("Online")
	_code = _titel(v, "", 92)
	_code.add_theme_color_override("font_color", Stil.ROT)
	_code.hide()
	_meldung = _text(v, t, 20)
	_luft(v, 14)
	_knopf(v, "Abbrechen", func() -> void: zum_menue.emit())


var _lobby_code := ""
var _lobby_text := ""


## Zu viert: Wer ist da, wer spielt mit wem? Der Gastgeber (ich = 0) teilt ein und startet, freie Plätze übernehmen Bots.
func lobby(sitze: Array[Dictionary], ich: int) -> void:
	var v := _neu("2 gegen 2", 560)
	if ich == 0 and _lobby_code:
		var h := _reihe(v)
		var c := _titel(h, _lobby_code, 60 if _lobby_code.length() < 8 else 34)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_font_override("font", Stil.halb)
		c.add_theme_color_override("font_color", Stil.ROT)
		_knopf(h, "Code kopieren", func() -> void: DisplayServer.clipboard_set(_lobby_code)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ich == 0 and _lobby_text:
		_text(v, _lobby_text)
	var teams := _reihe(v, 24)
	for t: int in [ich % 2, 1 - ich % 2]:
		var spalte := VBoxContainer.new()
		spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		teams.add_child(spalte)
		_titel(spalte, "Dein Team" if t == ich % 2 else "Gegner", 26)
		for nr: int in [t, t + 2]:
			var s := sitze[nr]
			var l := _text(spalte, "Frei, sonst Bot" if s.is_empty() else str(s["name"]) + (" (du)" if nr == ich else ""), 21)
			l.modulate.a = 0.6 if s.is_empty() else 1.0
	if ich == 0:
		_luft(v, 8)
		_knopf(v, "Teams tauschen", func() -> void: tauschen.emit())
		_fuss(v, "Los", func() -> void: los.emit(), func() -> void: zum_menue.emit(), "Abbrechen")
	else:
		_luft(v, 8)
		_text(v, "Es geht los, sobald %s startet." % sitze[0].get("name", ""), 20)
		_knopf(v, "Abbrechen", func() -> void: zum_menue.emit())


func zeige_code(code: String, wlan: bool) -> void:
	_lobby_code = code
	_lobby_text = "Dein Duell steht in der Liste." if code.is_empty() else "Gerade kein Internet. Im selben WLAN klappt es mit dieser Adresse als Code." if wlan else "Schick den anderen diesen Code."
	if _code == null:
		return
	if code.is_empty():
		_meldung.text = "Dein Duell steht in der Liste.\nEs geht los, sobald jemand beitritt."
		return
	_code.add_theme_font_override("font", Stil.halb)
	_code.text = code
	_code.add_theme_font_size_override("font_size", 44 if wlan else 92)
	_code.show()
	_meldung.text = "Gerade kein Internet.\nIm selben WLAN klappt es mit dieser Adresse als Code." if wlan else "Schick deinem Gegner diesen Code."
	var b := _knopf(_code.get_parent(), "Code kopieren", func() -> void: DisplayServer.clipboard_set(code))
	b.get_parent().move_child(b, 3)


func pause(online_: bool) -> void:
	var v := _neu("Einstellungen" if online_ else "Pause", 640, 164)
	_schleier.show()
	_regler_alle(v)
	_luft(v, 8)
	var h := _reihe(v, 26)
	_knopf(h, "Grafik", grafik.bind(pause.bind(online_)))
	_knopf(h, "Steuerung", steuerung.bind(pause.bind(online_)))
	_knopf(h, "Controller", controller.bind(pause.bind(online_)))
	_knopf(h, "Waffen", waffen.bind(pause.bind(online_)))
	_schmal(h)
	_fuss(v, "Weiterspielen", func() -> void: weiter.emit(), func() -> void: zum_menue.emit(), "Zum Menü")


func einstellungen(zurueck: Callable) -> void:
	var v := _neu("Einstellungen", 640, 164)
	_regler_alle(v)
	_luft(v, 8)
	var h := _reihe(v, 26)
	_knopf(h, "Grafik", grafik.bind(einstellungen.bind(zurueck)))
	_knopf(h, "Steuerung", steuerung.bind(einstellungen.bind(zurueck)))
	_knopf(h, "Controller", controller.bind(einstellungen.bind(zurueck)))
	_schmal(h)
	_luft(v, 8)
	_text(v, "Eigener Vermittler (noray), sonst leer lassen", 17)
	var f := _feld(v, einst.vermittler, "Adresse", 80)
	f.text_changed.connect(func(t: String) -> void:
		einst.vermittler = t.strip_edges()
		geaendert.emit())
	_fuss(v, "Fertig", zurueck)


## Knöpfe nur so breit wie ihre Schrift
func _schmal(h: Container) -> void:
	for b: Button in h.get_children():
		b.size_flags_horizontal = Control.SIZE_FILL


func _regler_alle(v: Container) -> void:
	_regler(v, "Sichtfeld", 80, 120, 1, einst.sichtfeld, "%d°", func(x: float) -> void: einst.sichtfeld = x)
	_regler(v, "Empfindlichkeit", 0.1, 3, 0.05, einst.maus, "%.2f", func(x: float) -> void: einst.maus = x)
	_regler(v, "Lautstärke", 0, 100, 1, einst.laut * 100.0, "%d %%", func(x: float) -> void: einst.laut = x / 100.0)
	_regler(v, "Umgebung", 0, 100, 1, einst.umgebung * 100.0, "%d %%", func(x: float) -> void: einst.umgebung = x / 100.0)


## Alles zur Grafik. Die Vorlage setzt alle Werte darunter, jeder lässt sich danach einzeln ändern.
func grafik(zurueck: Callable) -> void:
	var v := _neu("Grafik", 900, 150)
	var vorlagen := {}
	for id: String in Guete.VORLAGEN:
		vorlagen[id] = Guete.VORLAGEN[id][0]
	_auswahl(v, "Vorlage", vorlagen, Guete.vorlage(einst.grafik), func(x: String) -> void:
		einst.grafik = Guete.VORLAGEN[x][1].duplicate()
		grafik.call_deferred(zurueck))
	_auswahl(v, "Auflösung", Schaerfe.WAHL, einst.zeilen, func(x: int) -> void: einst.zeilen = x)
	for f: String in ["schatten", "flaechen", "kanten"]:
		_grafikfeld(v, f, zurueck)
	for paar: Array in [["skala", "hochrechnen"], ["ecken", "schein"], ["luft", "streulicht"]]:
		var h := _reihe(v, 30)
		for f: String in paar:
			_halb(_grafikfeld(h, f, zurueck))
	# Unter Windows bleibt beim einfachen Vollbild ein Rand von einem Bildpunkt
	var ganz := DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if OS.get_name() == "Windows" else DisplayServer.WINDOW_MODE_FULLSCREEN
	var voll := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	_auswahl(v, "Vollbild", {0: "Aus", 1: "An"}, int(voll), func(x: int) -> void:
		DisplayServer.window_set_mode(ganz if x else DisplayServer.WINDOW_MODE_WINDOWED))
	var h := _reihe(v, 30)
	_halb(_auswahl(h, "Bildrate", {0: "Maximal", 1: "Fest 60"}, int(einst.fest60), func(x: int) -> void: einst.fest60 = x == 1))
	_halb(_auswahl(h, "Bildrate zeigen", {0: "Aus", 1: "An"}, int(einst.zeig_bilder), func(x: int) -> void: einst.zeig_bilder = x == 1))
	_fuss(v, "Fertig", zurueck)


## Zwei Auswahlreihen nebeneinander, beide genau halb so breit
func _halb(h: HBoxContainer) -> void:
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _grafikfeld(v: Container, f: String, zurueck: Callable) -> HBoxContainer:
	return _auswahl(v, Guete.FELDER[f][0], Guete.FELDER[f][1], einst.grafik[f], func(x: int) -> void:
		var vorher := Guete.vorlage(einst.grafik)
		einst.grafik[f] = x
		if Guete.vorlage(einst.grafik) != vorher:  # die Zeile „Vorlage“ stimmt nicht mehr
			grafik.call_deferred(zurueck))


func _regler(v: Container, name_: String, von: float, bis: float, schritt: float, wert: float, form: String, f: Callable) -> void:
	var h := _zeile(v, name_)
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


## Schmal und durchscheinend, dahinter fliegt die Kamera über die Karte. werte: [[Beschriftung, Wert], …]
func ende(titel: String, stand: String, werte: Array, knopf: String) -> void:
	var v := _neu_schlicht(310)
	_schleier.hide()
	_titel(v, titel, 32 if titel.length() < 10 else 24)  # „Serie gewonnen“ passt sonst nicht
	_titel(v, stand, 76).add_theme_font_override("font", Stil.halb)
	for z: Array in werte:
		var linie := ColorRect.new()
		linie.color = Color(Stil.KNOCHEN, 0.22)
		linie.custom_minimum_size.y = 1
		v.add_child(linie)
		var h := _reihe(v)
		_name(h, z[0], 0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_name(h, z[1], 0)
	_meldung = _text(v, "", 17)
	_knopf(v, knopf, func() -> void: nochmal.emit(), true)
	var b := _knopf(v, "Zum Menü", func() -> void: zum_menue.emit())
	for zustand: Array in [["normal", 0.12], ["hover", 0.24], ["pressed", 0.34]]:
		b.add_theme_stylebox_override(zustand[0], Stil.kasten(Color(Stil.KNOCHEN, zustand[1]), 16.0, 9.0))


func melde(t: String) -> void:
	if _meldung:
		_meldung.text = t
