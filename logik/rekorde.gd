class_name Rekorde
extends RefCounted
## Die Bestenlisten auf diesem Rechner, dazu alles, was noch in die gemeinsame Liste soll (netz/bestenliste.gd).
## Ein Brett ist eine Liste: g1_rom_mittel = Gungame 1 gegen 1 im Forum gegen mittlere Bots, g2_… = 2 gegen 2, b1 und b2 = Belagerung allein und zu zweit.
## Der kleinere rang ist besser: im Gungame die Zeit in ms, in der Belagerung zählt erst die Welle, dann die Zeit.

const DATEI := "user://rekorde.json"
const JE_WELLE := 10_000_000  # ms, länger als jede Zeit
const MEISTE_WELLE := 999
const JE_BRETT := 30
const MEISTE_OFFEN := 60
const OHNE_NAMEN := "Spieler"
const STUFEN := {"leicht": "Leicht", "mittel": "Mittel", "schwer": "Schwer"}

var bretter := {}  # Brett: Einträge, der beste zuerst
var offen: Array = []  # noch nicht gesendet
var fremde := {}  # Brett: Einträge aus der gemeinsamen Liste, nur solange das Programm läuft
var _datei: String


func _init(datei := DATEI) -> void:
	_datei = datei
	lade()


static func brett_gungame(karte: String, stufe: String, zu_viert: bool) -> String:
	return "g%d_%s_%s" % [2 if zu_viert else 1, karte, stufe]


static func brett_belagerung(spieler: int) -> String:
	return "b%d" % clampi(spieler, 1, 2)


static func eintrag(brett: String, namen: Array, zeit: float, welle: int, karte: String, waffen: Array) -> Dictionary:
	var ms := clampi(roundi(zeit * 1000.0), 0, JE_WELLE - 1)
	var w := clampi(welle, 0, MEISTE_WELLE)
	return {"id": Crypto.new().generate_random_bytes(10).hex_encode(), "brett": brett, "rang": ms - w * JE_WELLE, "zeit": ms, "welle": w,
		"karte": karte, "namen": namen.duplicate(), "waffen": waffen.duplicate(), "version": str(ProjectSettings.get_setting("application/config/version"))}


## Aus Datei oder Netz: nur, was wie ein Eintrag aussieht, sonst leer. JSON kennt nur Kommazahlen, darum wird hier umgewandelt.
static func pruefe(x: Variant, brett := "") -> Dictionary:
	if not x is Dictionary:
		return {}
	var e := {}
	for f: String in ["id", "brett", "karte", "version"]:
		if not x.get(f) is String or x[f].length() > 40:
			return {}
		e[f] = x[f]
	for f: String in ["zeit", "welle"]:
		if not (x.get(f) is int or x.get(f) is float) or not is_finite(x[f]):
			return {}
		e[f] = int(x[f])
	for f: String in ["namen", "waffen"]:
		if not x.get(f) is Array or x[f].size() > Lauf.MEISTE_WAFFEN or not x[f].all(func(t: Variant) -> bool: return t is String):
			return {}
		e[f] = x[f].duplicate()
	if brett and e["brett"] != brett or e["zeit"] < 0 or e["zeit"] >= JE_WELLE or e["welle"] < 0 or e["welle"] > MEISTE_WELLE or not e["id"].is_valid_hex_number():
		return {}
	if not e["namen"].size() in [1, 2] or e["namen"].any(func(n: String) -> bool: return not _name_gut(n)):
		return {}
	e["waffen"] = e["waffen"].filter(func(w: String) -> bool: return Werte.WAFFEN.has(w))  # eine neuere Version kennt vielleicht mehr
	e["rang"] = e["zeit"] - e["welle"] * JE_WELLE
	return e


## Dieselbe Regel wie Netz.putze(): höchstens 12 Buchstaben und Ziffern
static func _name_gut(n: String) -> bool:
	return n.length() in range(1, 13) and Array(n.split("")).all(func(z: String) -> bool: return z.to_upper() != z.to_lower() or z.is_valid_int())


## Merkt sich den Lauf. senden: soll er auch in die gemeinsame Liste?
func dazu(e: Dictionary, senden := true) -> void:
	var l: Array = bretter.get_or_add(e["brett"], [])
	l.append(e)
	_ordne(l)
	if l.size() > JE_BRETT:
		l.resize(JE_BRETT)
	if senden:
		offen.append(e)
		if offen.size() > MEISTE_OFFEN:
			offen.pop_front()
	speichere()


## Eigene und gemeinsame Läufe zusammen, von jedem Spieler oder Paar nur der beste
func liste(brett: String) -> Array:
	var alle: Array = bretter.get(brett, []) + fremde.get(brett, [])
	_ordne(alle)
	var aus := []
	var wer := {}
	for e: Dictionary in alle:
		if not wer.has(_wer(e)):
			wer[_wer(e)] = true
			aus.append(e)
	return aus


## Platz dieses Laufs ab 1, oder 0, wenn dieselben Spieler schon besser waren
func platz(e: Dictionary) -> int:
	var l := liste(e["brett"])
	for i in l.size():
		if l[i]["id"] == e["id"]:
			return i + 1
	return 0


func bester(e: Dictionary) -> Dictionary:
	for x: Dictionary in liste(e["brett"]):
		if _wer(x) == _wer(e):
			return x
	return e


## Wer erst später einen Namen wählt, bekommt ihn auch für die Läufe davor. Gesendet sind die noch nicht.
func taufe(name: String) -> void:
	if name == OHNE_NAMEN:
		return
	var neu := false
	for e: Dictionary in offen:
		if e["namen"][0] == OHNE_NAMEN:
			e["namen"][0] = name
			neu = true
			for x: Dictionary in bretter.get(e["brett"], []):  # nach dem Laden sind es zwei Kopien
				if x["id"] == e["id"]:
					x["namen"] = e["namen"]
	if neu:
		speichere()


func gesendet(id: String) -> void:
	offen = offen.filter(func(e: Dictionary) -> bool: return e["id"] != id)
	speichere()


static func _wer(e: Dictionary) -> String:
	var n: Array = e["namen"].duplicate()
	n.sort()
	return " ".join(PackedStringArray(n)).to_lower()


static func _ordne(l: Array) -> void:
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["rang"] < b["rang"] or a["rang"] == b["rang"] and a["id"] < b["id"])


static func zeit_text(ms: int) -> String:
	return "%d:%02d,%d" % [ms / 60000, ms / 1000 % 60, ms / 100 % 10]


static func wert_text(e: Dictionary) -> String:
	return ("Welle %d · " % e["welle"] if e["welle"] else "") + zeit_text(e["zeit"])


func lade() -> void:
	if not FileAccess.file_exists(_datei):
		return
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(_datei)) != OK or not j.data is Dictionary:
		return
	var b: Variant = j.data.get("bretter")
	if b is Dictionary:
		for k: String in b:
			var l := _gute(b[k], k)
			if l:
				_ordne(l)
				bretter[k] = l
	offen = _gute(j.data.get("offen"))


static func _gute(l: Variant, brett := "") -> Array:
	return l.map(func(x: Variant) -> Dictionary: return pruefe(x, brett)).filter(func(e: Dictionary) -> bool: return not e.is_empty()) if l is Array else []


## Erst daneben schreiben, dann tauschen: Ein Absturz mittendrin kostet keine Rekorde.
func speichere() -> void:
	var f := FileAccess.open(_datei + ".neu", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"bretter": bretter, "offen": offen}))
	f.close()
	DirAccess.rename_absolute(_datei + ".neu", _datei)
