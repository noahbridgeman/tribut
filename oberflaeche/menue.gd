class_name Menue
extends Control
## Alle Menüs. Sie liegen auf einer Mosaikwand, nur Hauptmenü und Endstand stehen frei über dem Bild.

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
enum { ALLGEMEIN, GRAFIK, STEUERUNG, CONTROLLER }  # Reiter der Einstellungen

var einst: Einstellungen
var _seite: Control
var _spalte := 104.0  # Breite der Beschriftungen auf dieser Seite
var _zeilenhoehe := 42.0
var wand := Mosaikwand.new()
var _schleier := ColorRect.new()
var _code: VBoxContainer  # Platz für den Code, den man weitergibt
var _meldung: Label


func _init(e: Einstellungen) -> void:
	einst = e
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Stil.thema()
	_schleier.set_anchors_preset(Control.PRESET_FULL_RECT)
	_schleier.color = Color(0.1, 0.05, 0.03, 0.3)
	_schleier.hide()
	add_child(_schleier)
	add_child(wand)


var _offene: VBoxContainer  # Liste auf der Online-Seite
var _oeffentlich := false
var neuere := ""  # Nummer einer neueren Version, wenn es eine gibt
var _neues: Neues  # nur auf der ersten Seite, rechts unten
var _reiter := NEU
var _frei := false  # Seite steht ohne Wand auf dem Bild
var waffenbilder := {}  # von der Wahl einmal aufgenommen
var rekorde: Rekorde
var bestenliste: Bestenliste
var _brett := {"belagerung": true, "karte": "", "stufe": "mittel", "groesse": 1}  # welche Bestenliste offen ist
var _rekordseite: Control  # solange sie zu sehen ist


## Räumt die alte Seite weg
func _raeume() -> void:
	_belegt = ""
	_belegt_knopf = ""
	_code = null
	_meldung = null
	_rekordseite = null
	if _offene:
		_offene = null
		liste_an.emit(false)
	if _neues:
		_neues.queue_free()
		_neues = null


## Neue Seite auf der Mosaikwand
func _neu(titel: String, breite := 420.0, spalte := 112.0) -> VBoxContainer:
	_raeume()
	_spalte = spalte
	_zeilenhoehe = 42.0
	_frei = false
	var v := VBoxContainer.new()
	v.theme = Stil.wandthema()
	v.add_theme_constant_override("separation", 2)
	if titel:
		var t := Steinwort.new(titel, Steinwort.Art.TAFEL).schild()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(t)
		_luft(v, 12)
	wand.zeige(v, breite)
	_seite = v
	show()
	return v


## Neue Seite frei auf dem Bild, links daneben steht nur das Band
func _neu_frei(breite: float) -> VBoxContainer:
	_raeume()
	_frei = true
	_schleier.hide()
	var v := VBoxContainer.new()
	v.theme = Stil.freithema()
	v.add_theme_constant_override("separation", 0)
	wand.zeige(v, breite, Mosaikwand.Art.FREI)
	_seite = v
	show()
	return v


func _luft(v: Container, hoch: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = hoch
	v.add_child(c)


## Zwischentitel
func _titel(v: Control, t: String, g: int) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", Stil.halb)
	l.add_theme_font_size_override("font_size", g)
	v.add_child(l)
	return l


## Fließtext
func _text(v: Control, t: String, g := 18) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", Stil.text)
	l.add_theme_font_size_override("font_size", g)
	if not _frei:
		l.add_theme_color_override("font_color", Stil.NEBEN)
	v.add_child(l)
	return l


## Beschriftung einer Zeile
func _name(h: Container, t: String, breite: float) -> Label:
	var l := Label.new()
	l.text = t
	l.custom_minimum_size.x = breite
	if not _frei:
		l.add_theme_color_override("font_color", Stil.NEBEN)
	h.add_child(l)
	return l


func _reihe(v: Container, abstand := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", abstand)
	v.add_child(h)
	return h


## Zeile mit Beschriftung und feiner Linie darunter
func _zeile(v: Container, name_: String, abstand := 18) -> HBoxContainer:
	var h := _reihe(v, abstand)
	h.custom_minimum_size.y = _zeilenhoehe
	h.draw.connect(func() -> void: h.draw_rect(Rect2(0, h.size.y, h.size.x, 1.5), Stil.RITZE))
	_name(h, name_, _spalte - abstand)
	return h


## Knopf: wichtige und freie sind aus Steinen gelegt, die übrigen nur Schrift
func _knopf(v: Container, t: String, f: Callable, haupt_ := false) -> Button:
	var b: Button
	if _frei:
		b = Steinwort.new(t, Steinwort.Art.FREI, "mittel" if haupt_ else "klein", 88.0 if haupt_ else 70.0)
	elif haupt_:
		b = Steinwort.new(t, Steinwort.Art.TAFEL)
	else:
		b = Button.new()
		b.text = t
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 22)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Stil.steinknopf(b, true)
	b.pressed.connect(func() -> void:
		Ton.spiele("klick", 0.7)
		f.call())
	v.add_child(b)
	return b


## Letzte Zeile einer Seite: links der wichtige Knopf, rechts der Weg zurück
func _fuss(v: Container, t: String, f: Callable, zurueck := Callable(), zurueck_text := "Zurück") -> void:
	_luft(v, 14)
	var h := _reihe(v, 40)
	_knopf(h, t, f, true)
	if zurueck.is_valid():
		_knopf(h, zurueck_text, zurueck)


## Zeile, die zu einer weiteren Seite führt: Name, Wert und Pfeil
func _weiter(v: Container, name_: String, wert: String, f: Callable) -> void:
	var b := _knopf(_zeile(v, name_), wert, f)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_FILL
	b.remove_theme_font_size_override("font_size")
	b.add_theme_color_override("font_color", Stil.KERBE)
	b.draw.connect(func() -> void:
		var p := Vector2(b.size.x - 8.0, b.size.y / 2.0)
		b.draw_polyline(PackedVector2Array([p + Vector2(-5, -7), p + Vector2(2, 0), p + Vector2(-5, 7)]), Stil.ROT, 2.5, true))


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
	var v := _neu_frei(540)
	var name_ := TextureRect.new()
	name_.texture = Mosaik.TRIBUN
	name_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	name_.custom_minimum_size = Mosaik.TRIBUN.get_size() * 0.36
	name_.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Mosaik.fein(name_)
	var grund := Control.new()  # wirft den Schatten, liegt also darunter
	grund.show_behind_parent = true
	grund.set_anchors_preset(Control.PRESET_FULL_RECT)
	grund.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grund.draw.connect(func() -> void: Mosaik.schatten(grund, Rect2(Vector2.ZERO, grund.size), 0.6))
	name_.add_child(grund)
	v.add_child(name_)
	_luft(v, 18)
	_knopf(v, "Spielen", spielen, true)
	for z: Array in [["Figur", figur], ["Waffen", waffen.bind(haupt)], ["Rekorde", zeige_rekorde], ["Einstellungen", einstellungen.bind(haupt)], ["Beenden", func() -> void: beenden.emit()]]:
		_knopf(v, z[0], z[1])
	_luft(v, 12)
	var h := _reihe(v, 26)
	_text(h, "Version " + Neueste.eigene(), 17).autowrap_mode = TextServer.AUTOWRAP_OFF
	if neuere:
		var b := Button.new()
		b.text = "%s ist da, jetzt laden" % neuere
		b.add_theme_font_size_override("font_size", 19)
		b.add_theme_stylebox_override("normal", Stil.kasten(Color(Stil.WAND, 0.92), 14.0, 4.0))
		b.add_theme_stylebox_override("hover", Stil.kasten(Stil.WAND.lightened(0.15), 14.0, 4.0))
		b.pressed.connect(func() -> void:
			Ton.spiele("klick", 0.7)
			OS.shell_open(Neueste.SEITE))
		h.add_child(b)
	_neues = Neues.new()
	add_child(_neues)


## Alles für eine Partie: selbst eröffnen, beitreten oder gegen Bots
func spielen(meldung := "") -> void:
	var v := _neu("Spielen", 560, 130)
	_schleier.hide()
	_reiter_zeile(v, {NEU: "Neues Duell", BEITRETEN: "Beitreten", BOT: "Gegen Bot"}, _reiter, func(x: int) -> void:
		_reiter = x
		spielen())
	if meldung:
		_text(v, meldung, 19).add_theme_color_override("font_color", Stil.ROT)
	if _reiter == BEITRETEN:
		_beitreten(v)
		return
	var r := einst.regeln
	_weiter(v, "Karte", _kartenname(einst.karte), karten)
	var zeile := v.get_child(-1)
	zeile.custom_minimum_size.y = 64
	var bild := Kartenfeld.klein(einst.karte)
	zeile.add_child(bild)
	zeile.move_child(bild, 1)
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


## Die Reiter einer Seite, der offene ist unterstrichen
func _reiter_zeile(v: Container, namen: Dictionary, offen: int, f: Callable) -> void:
	var h := _reihe(v, 26)
	var gruppe := ButtonGroup.new()
	for k: int in namen:
		var b := Button.new()
		b.text = namen[k]
		b.toggle_mode = true
		b.button_group = gruppe
		b.button_pressed = k == offen
		Stil.steinknopf(b, false)
		b.add_theme_color_override("font_color", Stil.NEBEN)
		b.pressed.connect(func() -> void:
			Ton.spiele("klick", 0.7)
			f.call(k))
		h.add_child(b)
	_luft(v, 8)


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
	_knopf(h, "Beitreten", func() -> void: beitreten.emit(code.text))
	_luft(v, 10)
	_titel(v, "Offene Duelle", 24)
	var rolle := ScrollContainer.new()
	rolle.custom_minimum_size.y = 180
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolle)
	_offene = VBoxContainer.new()
	_offene.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_offene.add_theme_constant_override("separation", 3)
	rolle.add_child(_offene)
	_text(_offene, "Suche …", 19)
	_luft(v, 14)
	_knopf(v, "Zurück", haupt, true)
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
	var v := _neu("Waffen", Waffentafel.BREITE)
	v.add_child(Waffentafel.new(waffenbilder))
	_text(v, "Reichweite: voller Schaden bis zu dieser Entfernung, weit weg noch so viel Prozent. Kill: Treffer bei 100 Leben aus der Nähe.", 16)
	_text(v, "Mit jeder Waffe: kurzer Schlag auf %s, %d Schaden bis %s m. Granate: tötet bis %s m sicher und trifft bis %s m, Deckung schützt." % [einst.tastenname("schlagen"), int(Werte.SCHLAG), Waffentafel.komma(Werte.SCHLAG_WEIT), Waffentafel.komma(Werte.GRANATE_TOD), Waffentafel.komma(Werte.GRANATE_WEIT)], 16)
	_text(v, "Karpfen: %s halten schützt vorn den Oberkörper, %s wirft die Pfanne. Igel: deckt alles außer den Füßen, im Sprint nur links, und bremst." % [einst.tastenname("zielen"), einst.tastenname("granate")], 16)
	_fuss(v, "Zurück", zurueck)


static func _kartenname(id: String) -> String:
	return {"zufall": "Zufall", "wahl": "Beide wählen"}.get(id, "") if id in ["zufall", "wahl"] else Karte.name_von(id)


## Alle Karten mit einem Bild daraus.
func karten() -> void:
	var v := _kartenseite(Karte.angebot() + ["zufall", "wahl"], einst.karte, func(id: String) -> void:
		einst.karte = id
		geaendert.emit()
		spielen())
	_text(v, "Beide wählen: Vor jedem Duell wählt jeder eine Karte, das Los entscheidet. Gespielte Karten fallen weg, bis alle dran waren.", 17)
	_luft(v, 14)
	_knopf(v, "Zurück", spielen, true)


func _kartenseite(alle: Array, gewaehlt: String, f: Callable) -> VBoxContainer:
	var v := _neu("Karte", 0.0)
	var h: HBoxContainer
	for i in alle.size():
		if i % 5 == 0:
			h = _reihe(v, 6)
			_luft(v, 2)
		var id: String = alle[i]
		var b := Kartenfeld.new(id, _kartenname(id), id == gewaehlt)
		b.pressed.connect(func() -> void:
			Ton.spiele("klick", 0.7)
			f.call(id))
		h.add_child(b)
	_luft(v, 4)
	return v


## Bestenlisten: Gungame je Karte, Stärke der Bots und Größe, Belagerung allein und zu zweit
func zeige_rekorde() -> void:
	rekorde.taufe(einst.name)
	bestenliste.sende()
	if not _brett.karte in Karte.angebot():
		_brett.karte = einst.karte if einst.karte in Karte.angebot() else Karte.angebot()[0]
	var v := _neu("Rekorde", Rekordtafel.BREITE, 130)
	_schleier.hide()
	var neu := func(f: String, x: Variant) -> void:
		_brett[f] = x
		zeige_rekorde.call_deferred()
	_reiter_zeile(v, {1: "Belagerung", 0: "Gungame"}, int(_brett.belagerung), func(x: int) -> void: neu.call("belagerung", x == 1))
	if _brett.belagerung:
		_auswahl(v, "Spieler", {1: "Allein", 2: "Zu zweit"}, _brett.groesse, func(x: int) -> void: neu.call("groesse", x))
	else:
		_weiter(v, "Karte", _kartenname(_brett.karte), func() -> void:
			var w := _kartenseite(Karte.angebot(), _brett.karte, func(id: String) -> void: neu.call("karte", id))
			_luft(w, 10)
			_knopf(w, "Zurück", zeige_rekorde, true))
		_auswahl(v, "Bots", Rekorde.STUFEN, _brett.stufe, func(x: String) -> void: neu.call("stufe", x))
		_auswahl(v, "Größe", GROESSEN, _brett.groesse - 1, func(x: int) -> void: neu.call("groesse", x + 1))
	_luft(v, 8)
	_rekordseite = VBoxContainer.new()
	v.add_child(_rekordseite)
	_fuelle_rekorde()
	_luft(v, 4)
	if einst.name == Rekorde.OHNE_NAMEN:
		_namensfeld(v)
	_text(v, ("Zeit bis zum Beginn der Welle, ohne die Wahl dazwischen." if _brett.belagerung else "Zeit bis zum Sieg gegen Bots, ohne Flagge.") + " Mit Haken zählt nichts." \
			+ (" Erst mit einem Namen kommst du in die gemeinsame Liste." if bestenliste.an() and einst.name == Rekorde.OHNE_NAMEN else ""), 16)
	_fuss(v, "Zurück", haupt)
	bestenliste.hole(_offenes_brett())


func _offenes_brett() -> String:
	return Rekorde.brett_belagerung(_brett.groesse) if _brett.belagerung else Rekorde.brett_gungame(_brett.karte, _brett.stufe, _brett.groesse == 2)


func _fuelle_rekorde() -> void:
	for c in _rekordseite.get_children():
		_rekordseite.remove_child(c)
		c.queue_free()
	_rekordseite.add_child(Rekordtafel.new(rekorde.liste(_offenes_brett()), einst.name, _brett.belagerung, waffenbilder))
	if not bestenliste.an() or bestenliste.fehler:
		_text(_rekordseite, "Gerade keine Verbindung. Du siehst nur die Läufe von diesem Rechner." if bestenliste.an() else "Läufe von diesem Rechner.", 16)


## Die gemeinsame Liste ist da oder kam nicht durch
func rekorde_geholt(brett: String) -> void:
	if _rekordseite and brett == _offenes_brett():
		_fuelle_rekorde()


func regeln() -> void:
	var v := _neu("Regeln", 500, 158)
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
	var v := _einstellungen(STEUERUNG, zurueck, 720, 170, 37)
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
	_text(v, "%s zweimal kurz nacheinander, beim zweiten Mal halten: taktischer Sprint." % einst.tastenname("sprint"), 17)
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
	var v := _einstellungen(CONTROLLER, zurueck, 720, 170, 30)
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
	_text(v, "Linker Stick läuft, rechter schaut. LS / L3 und RS / R3: Stick eindrücken. Im Sprint nochmal drücken: taktischer Sprint. Start ist immer Pause.", 17)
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
		Stil.steinknopf(b, false, 4.0 if _zeilenhoehe > 32.0 else 2.5)
		b.pressed.connect(func() -> void:
			Ton.spiele("klick", 0.6)
			f.call(k)
			geaendert.emit())
		h.add_child(b)
	return h


## Die fünf Statuen stehen dahinter in der Welt, man wählt sie durch Anklicken. Unten kommt das Band herein.
func figur() -> void:
	_raeume()
	_frei = false
	_schleier.hide()
	angeschaut = -1
	figurenwahl.emit(true)
	var c := Control.new()
	c.theme = Stil.wandthema()
	var gruppe := ButtonGroup.new()
	var felder: Array[Button] = []  # unsichtbar, je eins über einer Statue
	for id: String in Figur.GESTALTEN:
		var b := Button.new()
		var nr := felder.size()
		b.accessibility_name = Figur.GESTALTEN[id]
		b.toggle_mode = true
		b.button_group = gruppe
		b.button_pressed = einst.gestalt == id
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for z: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(z, StyleBoxEmpty.new())
		b.pressed.connect(func() -> void:
			Ton.spiele("klick", 0.7)
			einst.gestalt = id
			geaendert.emit())
		for hin: Signal in [b.mouse_entered, b.focus_entered]:
			hin.connect(func() -> void: angeschaut = nr)
		for weg: Signal in [b.mouse_exited, b.focus_exited]:
			weg.connect(func() -> void:
				if angeschaut == nr:
					angeschaut = -1)
		c.add_child(b)
		felder.append(b)
	var farben := HBoxContainer.new()
	farben.add_theme_constant_override("separation", 7)
	c.add_child(farben)
	var farbgruppe := ButtonGroup.new()
	for id: String in Figur.FARBEN:
		var b := Farbstein.new(id)
		b.button_group = farbgruppe
		b.button_pressed = einst.farbe == id
		b.pressed.connect(func() -> void:
			Ton.spiele("klick", 0.7)
			einst.farbe = id
			geaendert.emit())
		farben.add_child(b)
	var fertig := Steinwort.new("Fertig", Steinwort.Art.FLACH)
	fertig.pressed.connect(func() -> void:
		Ton.spiele("klick", 0.7)
		figurenwahl.emit(false)
		haupt())
	c.add_child(fertig)
	c.resized.connect(func() -> void:
		var breit := Figurenhalle.spalte(wand.size)
		for i in felder.size():
			felder[i].size = Vector2(breit, wand.size.y - c.size.y - BAND_HOCH)
			felder[i].position = Vector2(c.size.x / 2.0 + (i - 2.5) * breit, c.size.y - wand.size.y)
		var links := maxf(30.0, c.size.x / 2.0 - 610.0)
		farben.position = Vector2(links, 17)
		fertig.position = Vector2(c.size.x - links - fertig.size.x, 12))
	wand.zeige(c, 0.0, Mosaikwand.Art.QUER)
	_seite = c
	show()


const BAND_HOCH := 100.0  # so viel vom Bild verdeckt das liegende Band
var angeschaut := -1  # auf diese Statue zeigt man gerade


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
	var v := _neu("Online", 460)
	_code = VBoxContainer.new()
	_code.add_theme_constant_override("separation", 8)
	v.add_child(_code)
	_meldung = _text(v, t, 20)
	_luft(v, 14)
	_knopf(v, "Abbrechen", func() -> void: zum_menue.emit(), true)


var _lobby_code := ""
var _lobby_text := ""


## Zu viert: Wer ist da, wer spielt mit wem? Der Gastgeber (ich = 0) teilt ein und startet, freie Plätze übernehmen Bots.
func lobby(sitze: Array[Dictionary], ich: int) -> void:
	var v := _neu("2 gegen 2", 560)
	if ich == 0 and _lobby_code:
		_codetafel(v, _lobby_code, "klein")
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
		_knopf(v, "Abbrechen", func() -> void: zum_menue.emit(), true)


func zeige_code(code: String, wlan: bool) -> void:
	_lobby_code = code
	_lobby_text = "Dein Duell steht in der Liste." if code.is_empty() else "Gerade kein Internet. Im selben WLAN klappt es mit dieser Adresse als Code." if wlan else "Schick den anderen diesen Code."
	if _code == null:
		return
	if code.is_empty():
		_meldung.text = "Dein Duell steht in der Liste.\nEs geht los, sobald jemand beitritt."
		return
	for c in _code.get_children():
		c.queue_free()
	_meldung.text = "Gerade kein Internet.\nIm selben WLAN klappt es mit dieser Adresse als Code." if wlan else "Schick deinem Gegner diesen Code."
	_codetafel(_code, code, "gross")


## Der Code, den man weitergibt. Was es nicht aus Steinen gibt, etwa eine lange Adresse, steht als Schrift da.
func _codetafel(v: Container, code: String, sorte: String) -> void:
	if Mosaik.kann(code, sorte) and code == code.to_upper() and code.length() < 8:
		v.add_child(Steinwort.new(code, Steinwort.Art.KASTEN, sorte).schild())
	else:
		_titel(v, code, 40).add_theme_color_override("font_color", Stil.ROT)
	_knopf(v, "Code kopieren", func() -> void: DisplayServer.clipboard_set(code))


func pause(online_: bool) -> void:
	var v := _neu("Einstellungen" if online_ else "Pause", 500, 150)
	_schleier.show()
	_regler_alle(v)
	_luft(v, 8)
	var h := _reihe(v, 26)
	_knopf(h, "Grafik", grafik.bind(pause.bind(online_)))
	_knopf(h, "Steuerung", steuerung.bind(pause.bind(online_)))
	_knopf(h, "Controller", controller.bind(pause.bind(online_)))
	_knopf(h, "Waffen", waffen.bind(pause.bind(online_)))
	_fuss(v, "Weiterspielen", func() -> void: weiter.emit(), func() -> void: zum_menue.emit(), "Zum Menü")


func einstellungen(zurueck: Callable) -> void:
	var v := _einstellungen(ALLGEMEIN, zurueck, 500, 150)
	_regler_alle(v)
	var h := _auswahl(v, "Aufzeichnen", {0: "Aus", 1: "An"}, int(einst.mitschnitt), func(x: int) -> void: einst.mitschnitt = x == 1)
	_knopf(h, "Ordner zeigen", func() -> void:
		DirAccess.make_dir_recursive_absolute(Mitschnitt.ORDNER)
		OS.shell_open(ProjectSettings.globalize_path(Mitschnitt.ORDNER)))
	_text(v, "Ab dem nächsten Duell hält das Spiel fest, wie du spielst, damit Bots menschlicher werden. Alles bleibt auf deinem Rechner.", 15)
	_luft(v, 8)
	_text(v, "Eigener Vermittler (noray), sonst leer lassen", 17)
	var f := _feld(v, einst.vermittler, "Adresse", 80)
	f.text_changed.connect(func(t: String) -> void:
		einst.vermittler = t.strip_edges()
		geaendert.emit())
	_fuss(v, "Fertig", zurueck)


## Kopf aller Seiten der Einstellungen: Titel und Reiter. „Fertig“ führt von jeder dorthin, wo man hergekommen ist.
func _einstellungen(offen: int, zurueck: Callable, breite: float, spalte: float, zeile := 42.0) -> VBoxContainer:
	var v := _neu("Einstellungen", breite, spalte)
	_zeilenhoehe = zeile
	_reiter_zeile(v, {ALLGEMEIN: "Allgemein", GRAFIK: "Grafik", STEUERUNG: "Steuerung", CONTROLLER: "Controller"}, offen, func(x: int) -> void:
		var seiten: Array[Callable] = [einstellungen, grafik, steuerung, controller]
		seiten[x].call(zurueck))
	return v


func _regler_alle(v: Container) -> void:
	_regler(v, "Sichtfeld", 80, 120, 1, einst.sichtfeld, "%d°", func(x: float) -> void: einst.sichtfeld = x)
	_regler(v, "Empfindlichkeit", 0.1, 3, 0.05, einst.maus, "%.2f", func(x: float) -> void: einst.maus = x)
	_regler(v, "Lautstärke", 0, 100, 1, einst.laut * 100.0, "%d %%", func(x: float) -> void: einst.laut = x / 100.0)
	_regler(v, "Umgebung", 0, 100, 1, einst.umgebung * 100.0, "%d %%", func(x: float) -> void: einst.umgebung = x / 100.0)


## Alles zur Grafik. Die Vorlage setzt alle Werte darunter, jeder lässt sich danach einzeln ändern.
func grafik(zurueck: Callable) -> void:
	var v := _einstellungen(GRAFIK, zurueck, 500, 156, 29)
	var vorlagen := {}
	for id: String in Guete.VORLAGEN:
		vorlagen[id] = Guete.VORLAGEN[id][0]
	_auswahl(v, "Vorlage", vorlagen, Guete.vorlage(einst.grafik), func(x: String) -> void:
		einst.grafik = Guete.VORLAGEN[x][1].duplicate()
		grafik.call_deferred(zurueck))
	_auswahl(v, "Auflösung", Schaerfe.WAHL, einst.zeilen, func(x: int) -> void: einst.zeilen = x)
	for f: String in ["skala", "hochrechnen", "kanten", "schatten", "ecken", "flaechen", "luft"]:
		_grafikfeld(v, f, zurueck)
	_daneben(_grafikfeld(v, "streulicht", zurueck), _grafikfeld(v, "schein", zurueck))
	# Unter Windows bleibt beim einfachen Vollbild ein Rand von einem Bildpunkt
	var ganz := DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if OS.get_name() == "Windows" else DisplayServer.WINDOW_MODE_FULLSCREEN
	var voll := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	_auswahl(v, "Vollbild", {0: "Aus", 1: "An"}, int(voll), func(x: int) -> void:
		DisplayServer.window_set_mode(ganz if x else DisplayServer.WINDOW_MODE_WINDOWED))
	_daneben(_auswahl(v, "Bildrate", {0: "Maximal", 1: "Fest 60"}, int(einst.fest60), func(x: int) -> void: einst.fest60 = x == 1),
		_auswahl(v, "anzeigen", {0: "Aus", 1: "An"}, int(einst.zeig_bilder), func(x: int) -> void: einst.zeig_bilder = x == 1))
	_fuss(v, "Fertig", zurueck)


## Hängt eine zweite kurze Auswahl hinten an die Zeile
func _daneben(h: HBoxContainer, dazu: HBoxContainer) -> void:
	dazu.get_parent().remove_child(dazu)
	for c: Control in dazu.get_children():
		dazu.remove_child(c)
		if c is Label:
			c.custom_minimum_size.x = 0
			var luft := Control.new()
			luft.custom_minimum_size.x = 4
			h.add_child(luft)
		h.add_child(c)
	dazu.queue_free()


func _grafikfeld(v: Container, f: String, zurueck: Callable) -> HBoxContainer:
	return _auswahl(v, Guete.FELDER[f][0], Guete.FELDER[f][1], einst.grafik[f], func(x: int) -> void:
		var vorher := Guete.vorlage(einst.grafik)
		einst.grafik[f] = x
		if Guete.vorlage(einst.grafik) != vorher:  # die Zeile „Vorlage“ stimmt nicht mehr
			grafik.call_deferred(zurueck))


func _regler(v: Container, name_: String, von: float, bis: float, schritt: float, wert: float, form: String, f: Callable) -> void:
	var h := _zeile(v, name_)
	var s := Regler.new()
	s.min_value = von
	s.max_value = bis
	s.step = schritt
	s.value = wert
	h.custom_minimum_size.y = maxf(h.custom_minimum_size.y, _zeilenhoehe * 1.5)
	h.add_child(s)
	var z := Label.new()
	z.text = (form % wert).replace(".", ",")
	z.custom_minimum_size.x = 64
	z.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(z)
	s.value_changed.connect(func(x: float) -> void:
		z.text = (form % x).replace(".", ",")
		f.call(x)
		geaendert.emit())


## Frei auf dem Bild, dahinter fliegt die Kamera über die Karte. werte: [[Beschriftung, Wert], …]
func ende(titel: String, stand: String, werte: Array, knopf: String) -> void:
	var v := _neu_frei(330)
	_luft(v, 14)
	v.add_child(Steinwort.new(titel, Steinwort.Art.FREI, "klein", 66.0).schild())
	_luft(v, 8)
	v.add_child(Steinwort.new(stand, Steinwort.Art.PRUNK, "gross").schild())
	_luft(v, 10)
	for z: Array in werte:
		var h := _reihe(v)
		h.custom_minimum_size.y = 36
		h.draw.connect(func() -> void: h.draw_rect(Rect2(0, h.size.y - 1.5, h.size.x, 1.5), Color(Stil.KNOCHEN, 0.25)))
		_name(h, z[0], 0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_name(h, z[1], 0)
	_luft(v, 8)
	_meldung = _text(v, "", 18)
	_knopf(v, knopf, func() -> void: nochmal.emit(), knopf.length() < 10)
	_knopf(v, "Zum Menü", func() -> void: zum_menue.emit())


func melde(t: String) -> void:
	if _meldung:
		_meldung.text = t
