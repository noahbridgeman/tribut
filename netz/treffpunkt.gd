class_name Treffpunkt
extends Node
## Bringt Spieler über öffentliche Nachrichtenbretter zusammen und führt die Liste offener Duelle.
## Mehrere Bretter laufen gleichzeitig, eines davon genügt.
## Adressen gehen nur verschlüsselt hinüber: bei Duellen mit Code mit einem Schlüssel aus dem Code,
## bei öffentlichen mit einem, den nur der Gastgeber öffnen kann.

signal ruf(ziele: Array)  # Gastgeber: Ein Gast möchte herein, [[Adresse, Port], …]
signal liste_neu

var bretter := ["broker.hivemq.com", "broker.emqx.io"]
const WURZEL := "tribut-duell/"
const ZEICHEN := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const CODE_LAENGE := 6
const MELDEN := 12.0  # so oft zeigt sich ein offenes Duell von selbst
const VERFALL := 30.0  # so lange bleibt es ohne Lebenszeichen in der Liste
const MAX_LISTE := 40
const MAX_ZIELE := 8
const MAX_INHALT := 1500

var liste := {}  # Kennung: {name, karte, modus, fassung, groesse, schluessel, zeit}
var _bretter: Array[Brett] = []
var _krypto := Crypto.new()
var _kennung := ""  # eigenes offenes Duell
var _geheim := PackedByteArray()  # Schlüssel aus dem Code
var _rsa: CryptoKey  # nur bei öffentlichen Duellen
var _anzeige := PackedByteArray()
var _ziele: Array = []
var _gesehen := {}
var _melde := 0.0
var _gemeldet := -99.0
var _gefragt := false
var _rufe: Array[float] = []
var _uhr := 0.0
var _gast := ""
var _antwort: Array = []
var _sucht := -1.0  # läuft, bis die Liste zum ersten Mal gezeigt wurde


func _process(dt: float) -> void:
	_uhr += dt
	if _anzeige:
		_melde += dt
		if _melde > MELDEN or (_gefragt and _uhr - _gemeldet > 2.0):
			_zeige_dich()
	if _sucht >= 0.0:
		_sucht += dt
		if (offen() and _sucht > 3.0) or _sucht > 10.0:
			_sucht = -1.0
			liste_neu.emit()
	var alt := liste.size()
	for k: String in liste.keys():
		if _uhr - liste[k]["zeit"] > VERFALL:
			liste.erase(k)
	if liste.size() != alt:
		liste_neu.emit()


func offen() -> bool:
	return _bretter.any(func(b: Brett) -> bool: return b.offen())


## Mit behalte bleiben die Bretter verbunden, der nächste Schritt geht dann schneller.
func schliesse(behalte := false) -> void:
	if _anzeige:
		_sende("liste/" + _kennung, PackedByteArray())
	if not behalte:
		for b in _bretter:
			b.schliesse()
			b.queue_free()
		_bretter.clear()
	liste.clear()
	_gesehen.clear()
	_rufe.clear()
	_kennung = ""
	_gast = ""
	_sucht = -1.0
	_geheim = PackedByteArray()
	_anzeige = PackedByteArray()
	_antwort = []
	_ziele = []
	_rsa = null


func _verbinde(themen: Array[String]) -> void:
	var voll: Array[String] = []
	for t in themen:
		voll.append(WURZEL + t)
	if _bretter.is_empty():
		for a: String in bretter:
			var b := Brett.new(a)
			add_child(b)
			_bretter.append(b)
			b.nachricht.connect(_kommt)
			b.bereit.connect(_brett_bereit)
	for b in _bretter:
		b.wechsle(voll)


func _brett_bereit() -> void:
	if _anzeige:
		_zeige_dich()
	elif _kennung.is_empty() and _gast.is_empty():
		_sende("frage", PackedByteArray([1]))


func _sende(thema: String, inhalt: PackedByteArray) -> void:
	for b in _bretter:
		b.sende(WURZEL + thema, inhalt)


# Gastgeber

static func neuer_code() -> String:
	var c := ""
	while c.length() < CODE_LAENGE:
		var z := Crypto.new().generate_random_bytes(1)[0]
		if z < 248:  # 8 * 31, damit jedes Zeichen gleich oft kommt
			c += ZEICHEN[z % ZEICHEN.length()]
	return c


func oeffne_mit_code(code: String, ziele: Array) -> void:
	schliesse()
	_ziele = ziele
	_aus_code(code)
	_verbinde(["ruf/" + _kennung])


## Der Schlüssel braucht einen Moment, darum rechnet ihn ein Nebenfaden.
func oeffne_oeffentlich(name_: String, karte: String, modus: int, fassung: int, ziele: Array, groesse := 2) -> void:
	schliesse()
	_ziele = ziele
	var fach := []
	var faden := WorkerThreadPool.add_task(func() -> void: fach.append(Crypto.new().generate_rsa(2048)))
	while not WorkerThreadPool.is_task_completed(faden):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(faden)
	if _ziele != ziele:  # inzwischen abgebrochen
		return
	_rsa = fach[0]
	var offen_ := _rsa.save_to_string(true)
	_kennung = _kennung_von(offen_)
	_anzeige = JSON.stringify({"n": name_.uri_encode(), "k": karte, "m": modus, "v": fassung, "g": groesse, "s": offen_}).to_utf8_buffer()
	_verbinde(["ruf/" + _kennung, "frage"])


func _zeige_dich() -> void:
	_melde = 0.0
	_gefragt = false
	_gemeldet = _uhr
	_sende("liste/" + _kennung, _anzeige)


func _gerufen(b: PackedByteArray) -> void:
	# Nicht mehr als zwanzig Rufe in zehn Sekunden, sonst könnte jemand uns als Schleuder benutzen
	while _rufe and _uhr - _rufe[0] > 10.0:
		_rufe.pop_front()
	if _rufe.size() >= 20:
		return
	var geheim := _geheim
	if _rsa:
		if b.size() < 256 + 64:
			return
		_rufe.append(_uhr)
		geheim = _krypto.decrypt(_rsa, b.slice(0, 256))
		b = b.slice(256)
		if geheim.size() != 32:
			return
	var d := entpacke(geheim, b)
	var gast := str(d.get("g", ""))
	if not _kennung_gut(gast):
		return
	if _gesehen.has(gast):  # die Antwort ging wohl verloren
		_sende("antwort/" + gast, verpacke(geheim, {"g": gast, "z": _ziele}))
		return
	if not _rsa:
		_rufe.append(_uhr)
	if _gesehen.size() > 500:
		_gesehen.clear()
	_gesehen[gast] = true
	var ziele := pruefe_ziele(d.get("z"))
	if ziele.is_empty():
		return
	_sende("antwort/" + gast, verpacke(geheim, {"g": gast, "z": _ziele}))
	ruf.emit(ziele)


# Gast

func suche() -> void:
	schliesse()
	_sucht = 0.0
	_verbinde(["liste/+"])


## Ruft den Gastgeber und liefert seine Adressen, leer = niemand da.
func rufe_code(code: String, ziele: Array) -> Array:
	schliesse()
	_aus_code(code)
	return await _rufe_an(_kennung, _geheim, PackedByteArray(), ziele)


func rufe_offenes(kennung: String, schluessel: String, ziele: Array) -> Array:
	schliesse(true)
	var rsa := CryptoKey.new()
	if rsa.load_from_string(schluessel, true) != OK:
		return []
	var geheim := _krypto.generate_random_bytes(32)
	return await _rufe_an(kennung, geheim, _krypto.encrypt(rsa, geheim), ziele)


func _rufe_an(kennung: String, geheim: PackedByteArray, vorn: PackedByteArray, ziele: Array) -> Array:
	_geheim = geheim
	_gast = _krypto.generate_random_bytes(8).hex_encode()
	var ich := _gast
	_verbinde(["antwort/" + _gast])
	var bis := _uhr + 12.0
	var naechster := 0.0
	while _uhr < bis and _antwort.is_empty() and _gast == ich:
		if offen() and _uhr >= naechster:
			naechster = _uhr + 1.5
			_sende("ruf/" + kennung, vorn + verpacke(geheim, {"g": _gast, "z": ziele}))
		await get_tree().process_frame
	return _antwort.duplicate() if _gast == ich else []


# Empfangen: Hier kann jeder Fremde schreiben, darum wird alles geprüft

func _kommt(thema: String, b: PackedByteArray) -> void:
	if b.size() > MAX_INHALT or not thema.begins_with(WURZEL):
		return
	var t := thema.substr(WURZEL.length())
	if t == "frage":
		_gefragt = true  # Antwort höchstens alle zwei Sekunden
	elif t == "ruf/" + _kennung and _kennung and _ziele:
		_gerufen(b)
	elif t == "antwort/" + _gast and _gast and _antwort.is_empty():
		var d := entpacke(_geheim, b)
		if str(d.get("g", "")) == _gast:
			_antwort = pruefe_ziele(d.get("z"))
	elif t.begins_with("liste/") and _kennung.is_empty() and _gast.is_empty():
		_eintrag(t.substr(6), b)


func _eintrag(kennung: String, b: PackedByteArray) -> void:
	if b.is_empty():
		if liste.erase(kennung):
			liste_neu.emit()
		return
	var e := lies_eintrag(kennung, b)
	if e.is_empty() or (not liste.has(kennung) and liste.size() >= MAX_LISTE):
		return
	e["zeit"] = _uhr
	var neu := not liste.has(kennung)
	liste[kennung] = e
	if neu:
		liste_neu.emit()


## Die Kennung ist der Fingerabdruck des Schlüssels. So kann niemand ein fremdes Duell auf sich umleiten.
static func lies_eintrag(kennung: String, b: PackedByteArray) -> Dictionary:
	if not _kennung_gut(kennung) or b.size() > MAX_INHALT:
		return {}
	var d: Variant = _json(b)
	if not d is Dictionary:
		return {}
	for f: String in ["n", "k", "s"]:
		if not d.get(f) is String:
			return {}
	if not d.get("m") is float or not d.get("v") is float:
		return {}
	var modus := int(d["m"])
	if not Regeln.MODI.has(modus) or not (d["k"] in ["zufall", "wahl"] or d["k"] in Karte.alle()):
		return {}
	if _kennung_von(d["s"]) != kennung:
		return {}
	return {"name": Netz.putze((d["n"] as String).left(120).uri_decode()), "karte": d["k"], "modus": modus, "fassung": int(d["v"]), "groesse": 4 if d.get("g") is float and int(d["g"]) == 4 else 2, "schluessel": d["s"]}


## Nur echte Adressen und übliche Ports, höchstens acht
static func pruefe_ziele(z: Variant) -> Array:
	var aus := []
	if not z is Array:
		return aus
	for e: Variant in (z as Array).slice(0, MAX_ZIELE):
		if not e is Array or e.size() != 2 or not e[0] is String or not (e[1] is float or e[1] is int):
			continue
		var a: String = e[0]
		var port := int(e[1])
		if a.length() > 45 or not a.is_valid_ip_address() or port < 1024 or port > 65535 or not _adresse_gut(a):
			continue
		aus.append([a, port])
	return aus


static func _adresse_gut(a: String) -> bool:
	if ":" in a:
		var k := a.to_lower()
		return (k[0] == "2" or k[0] == "3") and not "." in k  # nur weltweit gültige
	var t := a.split(".")
	var eins := int(t[0])
	return eins > 0 and eins != 127 and eins < 224 and not (eins == 169 and int(t[1]) == 254) and int(t[3]) != 255


static func _json(b: PackedByteArray) -> Variant:
	for z in b:  # nur einfaches ASCII, Namen sind umschrieben
		if z < 32 or z > 126:
			return null
	var j := JSON.new()  # meldet Unsinn von Fremden nicht als Fehler
	return j.data if j.parse(b.get_string_from_ascii()) == OK else null


static func _kennung_gut(k: String) -> bool:
	return k.length() == 16 and k.is_valid_hex_number()


static func _kennung_von(schluessel: String) -> String:
	return schluessel.sha256_text().left(16)


# Verschlüsseln

## Langsam mit Absicht, damit sich Codes aus der Kennung nicht durchprobieren lassen
func _aus_code(code: String) -> void:
	var h := ("tribut|" + code).sha256_buffer()
	for i in 20000:
		var c := HashingContext.new()
		c.start(HashingContext.HASH_SHA256)
		c.update(h)
		h = c.finish()
	_geheim = h
	_kennung = ("ort|" + h.hex_encode()).sha256_text().left(16)


static func verpacke(geheim: PackedByteArray, d: Dictionary) -> PackedByteArray:
	var b := JSON.stringify(d).to_utf8_buffer()
	var rest := 16 - b.size() % 16
	for i in rest:
		b.append(rest)
	var k := Crypto.new()
	var iv := k.generate_random_bytes(16)
	var a := AESContext.new()
	a.start(AESContext.MODE_CBC_ENCRYPT, _teil(geheim, "aes"), iv)
	var aus := iv + a.update(b)
	a.finish()
	return aus + k.hmac_digest(HashingContext.HASH_SHA256, _teil(geheim, "mac"), aus)


## Leer, wenn etwas verändert wurde oder der Schlüssel nicht passt
static func entpacke(geheim: PackedByteArray, b: PackedByteArray) -> Dictionary:
	if geheim.size() != 32 or b.size() < 64 or b.size() > MAX_INHALT or b.size() % 16:
		return {}
	var k := Crypto.new()
	var vorn := b.slice(0, -32)
	if not k.constant_time_compare(k.hmac_digest(HashingContext.HASH_SHA256, _teil(geheim, "mac"), vorn), b.slice(-32)):
		return {}
	var a := AESContext.new()
	a.start(AESContext.MODE_CBC_DECRYPT, _teil(geheim, "aes"), vorn.slice(0, 16))
	var t := a.update(vorn.slice(16))
	a.finish()
	var rest := t[t.size() - 1]
	if rest < 1 or rest > 16:
		return {}
	var d: Variant = _json(t.slice(0, -rest))
	return d if d is Dictionary else {}


static func _teil(geheim: PackedByteArray, wofuer: String) -> PackedByteArray:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, geheim, wofuer.to_utf8_buffer())
