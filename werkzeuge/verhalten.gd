extends SceneTree
## Misst an Mitschnitten, wie ein Mensch spielt, und stellt Bots daneben. Die Bots spielen dieselben Runden nach:
## gleiche Karte, Waffen und Stufen, gegen denselben Gegner.
## Godot --headless --path . -s werkzeuge/verhalten.gd -- <Ordner oder Datei> [Läufe je Runde]

const DT := 1.0 / 60.0
const LAENGSTENS := 90.0  # Sekunden je nachgespielter Runde
const RUNDEN := 60  # so viele werden höchstens nachgespielt
const M = preload("res://logik/mitschnitt.gd")
const BLICKFELD := 0.9  # so weit seitlich ist ein Gegner noch im Bild
## Kennzahl: [Beschriftung, Form]
const ZEILEN := {
	"runden": ["Runden", "%.0f"], "sieg": ["Gewonnen", "%.0f %%"], "dauer": ["Dauer einer Runde, Mitte", "%.1f s"],
	"vorher": ["Fadenkreuz daneben, wenn der Gegner auftaucht", "%.1f°"], "drauf": ["bis das Fadenkreuz sitzt", "%.2f s"],
	"reaktion": ["bis zum ersten Schuss", "%.2f s"], "reaktion_streu": ["Streuung davon (mittlere Hälfte)", "%.2f s"],
	"daneben": ["Fadenkreuz daneben beim Schießen", "%.1f°"], "drehen": ["schnelles Drehen (95 %)", "%.0f °/s"],
	"quote": ["Treffer je Schuss", "%.0f %%"], "kopf": ["davon Kopf", "%.0f %%"], "weite": ["Entfernung beim Schießen", "%.1f m"],
	"salve": ["Dauer einer Salve", "%.2f s"], "pause": ["Pause zwischen Salven", "%.2f s"], "angelegt": ["Zielt beim Schießen", "%.0f %%"],
	"seitlich": ["läuft im Kampf seitlich", "%.0f %%"], "wechsel": ["bleibt auf einer Seite", "%.2f s"], "steht_kampf": ["steht im Kampf still", "%.0f %%"],
	"steht_sonst": ["steht sonst still", "%.0f %%"], "sprint": ["sprintet ohne Gegner", "%.0f %%"], "geduckt": ["geduckt im Kampf", "%.0f %%"],
	"spruenge": ["Sprünge je Minute", "%.1f"], "rest": ["Magazin voll beim Nachladen", "%.0f %%"],
	"nachsetzen": ["setzt nach, wenn der Gegner verschwindet", "%.0f %%"], "wuerfe": ["Würfe und Rauch je Runde", "%.2f"],
}


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		print("Ordner oder Datei mit Mitschnitten fehlt")
		quit(1)
		return
	var alle := lade(a[0])
	var gut := alle.filter(vergleichbar)
	print("%d Runden gelesen, %d davon 1 gegen 1 und vergleichbar" % [alle.size(), gut.size()])
	if gut.is_empty():
		quit(1)
		return
	var tafel := {"Mensch": messe(gut)}
	for wie: String in Bot.STAERKEN:
		tafel[wie] = messe(spiele_nach(gut, wie, maxi(1, int(a[1])) if a.size() > 1 else 2))
	zeige(tafel)
	quit()


static func lade(pfad: String) -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	if FileAccess.file_exists(pfad):
		return Mitschnitt.lies(pfad)
	var namen := Array(DirAccess.get_files_at(pfad))
	namen.sort()
	for n: String in namen:
		if n.ends_with(".jsonl"):
			l.append_array(Mitschnitt.lies(pfad.path_join(n)))
	return l


## Zu viert, im Gungame und in der Belagerung läuft eine Runde anders ab
static func vergleichbar(r: Dictionary) -> bool:
	return int(r["spieler"]) == 2 and not int(r["modus"]) in [Regeln.GUNGAME, Regeln.BELAGERUNG] and r["bilder"].size() > 15 \
			and Karte.alle().has(r["karte"]) and r["waffen"].all(func(w: String) -> bool: return Werte.WAFFEN.has(w))


static func spiele_nach(runden: Array, wie: String, laeufe: int) -> Array[Dictionary]:
	var aus: Array[Dictionary] = []
	var karten := {}
	var schritt := maxi(1, ceili(runden.size() / float(RUNDEN)))
	for i in range(0, runden.size(), schritt):
		var r: Dictionary = runden[i]
		if not karten.has(r["karte"]):
			karten[r["karte"]] = Karte.lade(r["karte"])
		for lauf in laeufe:
			var ich := int(r["ich"])
			var d := Duell.new(karten[r["karte"]])
			d.zufall.seed = i * 100 + lauf
			d.regeln.flagge = int(r["flagge"])
			d.regeln.haken = int(r["haken"])
			d.ziel = 1
			d.beginne()
			for s in d.spieler:
				for k in 3:
					s.stufen[k] = int(r["stufen"][s.nr][k])
				s.haken_erlaubt = d.regeln.haken
				s.ruesten(r["waffen"][s.nr])
				s.max_leben = float(r["leben"][s.nr])
				s.leben = s.max_leben
			var gegner: String = r["gegner"] if Bot.STAERKEN.has(r["gegner"]) else "schwer"
			var bots := [Bot.new(d, ich, wie), Bot.new(d, 1 - ich, gegner)]
			bots[0].saat(i * 100 + lauf)
			bots[1].saat(i * 100 + lauf + 50)
			var m := Mitschnitt.new(d, ich, gegner)
			var t := 0.0
			while d.phase != Duell.ENDE and t < LAENGSTENS:
				t += DT
				for b: Bot in bots:
					b.denke(DT)
				d.tick(DT)
				m.nimm(DT)
			aus.append_array(m.runden)
	return aus


static func anteil(a: float, b: float) -> float:
	return 100.0 * a / b if b > 0.0 else NAN


static func stelle(l: Array, wo := 0.5) -> float:
	if l.is_empty():
		return NAN
	l.sort()
	return l[clampi(int(l.size() * wo), 0, l.size() - 1)]


## Wie weit das Fadenkreuz vom Rumpf weg ist: [seitlich, insgesamt], im Bogenmaß
static func abweichung(b: Array) -> Array:
	var h: float = Werte.AUGE - Werte.DUCK_TIEFE * b[M.DUCK] / 100.0
	var ziel: float = (Werte.HOEHE - Werte.DUCK_TIEFE * b[M.FDUCK] / 100.0) * 0.66
	var w := Vector3(b[M.FX] - b[M.X], b[M.FY] - b[M.Y], b[M.FZ] - b[M.Z]) / 100.0 + Vector3(0, ziel - h, 0)
	var p: float = b[M.PITCH] / 1000.0
	var y: float = b[M.YAW] / 1000.0
	return [absf(wrapf(atan2(-w.x, -w.z) - y, -PI, PI)), Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p)).angle_to(w)]


static func weite(b: Array) -> float:
	return Vector2(b[M.FX] - b[M.X], b[M.FZ] - b[M.Z]).length() / 100.0


static func messe(runden: Array) -> Dictionary:
	var e := {"runden": float(runden.size())}
	var l := {}
	for n in ["dauer", "vorher", "drauf", "reaktion", "daneben", "drehen", "weite", "salve", "pause", "wechsel", "rest"]:
		l[n] = []
	var z := {}
	for n in ["sieg", "schuss", "trifft", "kopf", "kampf", "seitlich", "steht_kampf", "geduckt", "sonst", "steht_sonst", "sprint", "feuer", "angelegt", "sprung",
			"sekunden", "verloren", "nach", "wurf"]:
		z[n] = 0.0
	for r: Dictionary in runden:
		_runde(r, l, z)
	for n: String in ["dauer", "drauf", "salve", "pause", "wechsel", "weite", "rest"]:
		e[n] = stelle(l[n])
	e["vorher"] = rad_to_deg(stelle(l["vorher"]))
	e["daneben"] = rad_to_deg(stelle(l["daneben"]))
	e["drehen"] = rad_to_deg(stelle(l["drehen"], 0.95))
	e["reaktion"] = stelle(l["reaktion"])
	e["reaktion_streu"] = stelle(l["reaktion"], 0.75) - stelle(l["reaktion"], 0.25)
	e["sieg"] = anteil(z["sieg"], runden.size())
	e["quote"] = anteil(z["trifft"], z["schuss"])
	e["kopf"] = anteil(z["kopf"], z["trifft"])
	e["angelegt"] = anteil(z["angelegt"], z["feuer"])
	for n in ["seitlich", "steht_kampf", "geduckt"]:
		e[n] = anteil(z[n], z["kampf"])
	for n in ["steht_sonst", "sprint"]:
		e[n] = anteil(z[n], z["sonst"])
	e["spruenge"] = z["sprung"] * 60.0 / z["sekunden"] if z["sekunden"] > 0.0 else NAN
	e["nachsetzen"] = anteil(z["nach"], z["verloren"])
	e["wuerfe"] = z["wurf"] / maxf(1.0, runden.size())
	return e


static func _runde(r: Dictionary, l: Dictionary, z: Dictionary) -> void:
	var b: Array = r["bilder"]
	var ich := int(r["ich"])
	var w: Dictionary = Werte.waffe(r["waffen"][ich])
	var schiesst: bool = not w["nahkampf"]
	l["dauer"].append(b[-1][M.T] / 1000.0)
	z["sieg"] += r["sieg"]
	for x: Array in r["ereignisse"]:
		if not schiesst:
			break
		if x[1] == "schuss":
			z["schuss"] += x[2]
		elif x[1] == "trifft":
			z["trifft"] += 1
			z["kopf"] += x[3]
	var blind := 9999.0  # so lange ist der Gegner schon weg, in ms
	var auf := -1  # Zeit, zu der er auftauchte
	var sitzt := true
	var schoss := true
	var salve_ab := -1
	var salve_aus := -1
	var seite := 0
	var seite_ab := 0
	var sicht_ab := -1
	var weg := []  # Augenblicke, in denen der Gegner verschwand: [Zeit, wo er war, wie weit weg]
	for i in b.size():
		var c: Array = b[i]
		var t := int(c[M.T])
		var vor: Array = b[i - 1] if i else c
		var dt := t - int(vor[M.T])
		if dt > 200:  # Lücke: Pause oder Wiederkommen
			blind = 0.0
			auf = -1
			salve_ab = -1
			salve_aus = -1
			sicht_ab = -1
			seite = 0
			weg.clear()
			dt = 0
		var k := int(c[M.TASTEN])
		var kv := int(vor[M.TASTEN])
		var ab := abweichung(c)
		var sieht: bool = c[M.SICHT] == 1 and ab[0] < BLICKFELD
		z["sekunden"] += dt / 1000.0
		z["sprung"] += int(k & M.BODEN == 0 and kv & M.BODEN and k & M.SPRINGEN)
		z["wurf"] += int(kv & M.WERFEN and not k & M.WERFEN) + int(kv & M.RAUCH and not k & M.RAUCH)
		if dt > 0:
			l["drehen"].append(absf(wrapf((c[M.YAW] - vor[M.YAW]) / 1000.0, -PI, PI)) * 1000.0 / dt)
		if schiesst and k & M.LAEDT and not kv & M.LAEDT:
			l["rest"].append(100.0 * c[M.MUNITION] / w["magazin"])
		var steht := not k & (M.VOR | M.ZURUECK | M.LINKS | M.RECHTS)
		if sieht:
			if blind >= 500.0 and schiesst:
				auf = t
				sitzt = false
				schoss = false
				l["vorher"].append(ab[1])
			if blind > 0.0 or sicht_ab < 0:
				sicht_ab = t
			blind = 0.0
			z["kampf"] += 1
			z["steht_kampf"] += int(steht)
			z["geduckt"] += int(k & M.DUCKEN > 0)
			var s := int(k & M.RECHTS > 0) - int(k & M.LINKS > 0)
			z["seitlich"] += absi(s)
			if s != seite:
				if seite and seite_ab - sicht_ab > 200:  # gleich nach dem Auftauchen läuft er noch seinen alten Weg
					l["wechsel"].append((t - seite_ab) / 1000.0)
				seite = s
				seite_ab = t
		else:
			if vor[M.SICHT] == 1 and c[M.SICHT] == 0 and blind == 0.0 and i:
				weg.append([t, Vector2(vor[M.FX], vor[M.FZ]), weite(vor)])
			blind += dt
			seite = 0
			z["sonst"] += 1
			z["steht_sonst"] += int(steht)
			z["sprint"] += int(k & M.SPRINTET > 0)
		for g: Array in weg.duplicate():
			if t - g[0] >= 2000:
				weg.erase(g)
				z["verloren"] += 1
				z["nach"] += int(Vector2(c[M.X], c[M.Z]).distance_to(g[1]) / 100.0 < g[2] - 1.0)
		if not schiesst:
			continue
		var feuert := k & M.FEUERN > 0
		if auf >= 0 and t - auf <= 3000 and sieht:
			if not sitzt and ab[1] < 0.35 / maxf(weite(c), 1.0) + 0.01:
				sitzt = true
				l["drauf"].append((t - auf) / 1000.0)
			if not schoss and feuert:
				schoss = true
				l["reaktion"].append((t - auf) / 1000.0)
		elif blind >= 500.0:
			auf = -1
		if feuert:
			z["feuer"] += 1
			z["angelegt"] += int(k & M.ANGELEGT > 0)
			if sieht:
				l["daneben"].append(ab[1])
				l["weite"].append(weite(c))
			if salve_ab < 0:
				salve_ab = t
				if salve_aus >= 0 and t - salve_aus < 1500 and sieht:
					l["pause"].append((t - salve_aus) / 1000.0)
		elif salve_ab >= 0:
			if w["auto"]:
				l["salve"].append((t - salve_ab) / 1000.0)
			salve_ab = -1
			salve_aus = t


static func zeige(tafel: Dictionary) -> void:
	var kopf := "%-46s" % ""
	for n: String in tafel:
		kopf += "%12s" % n
	print(kopf)
	for k: String in ZEILEN:
		var zeile := "%-46s" % ZEILEN[k][0]
		for n: String in tafel:
			var x: float = tafel[n][k]
			zeile += "%12s" % ("–" if is_nan(x) else ZEILEN[k][1] % x)
		print(zeile)
