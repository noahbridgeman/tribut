class_name Bestenliste
extends Node
## Die gemeinsame Bestenliste bei Cloud Firestore (kostenloser Spark-Tarif). Ohne PROJEKT bleibt alles auf dem eigenen Rechner,
## ebenso außerhalb der fertigen App, sonst landen Testläufe in der echten Liste.
## Die Projektkennung ist nicht geheim. Was erlaubt ist, steht in werkzeuge/bestenliste.rules: lesen und neue Einträge, nie ändern oder löschen.
## Klappt etwas nicht, bleibt der Lauf offen und geht beim nächsten Mal mit.

signal geholt(brett: String)

const PROJEKT := "tribun-7b96b"  # Kennung aus der Firebase-Konsole
const HOLT := 50
const FRISCH := 30.0  # Sekunden, so lange fragt dasselbe Brett nicht noch einmal

var wurzel := "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents" % PROJEKT if PROJEKT and OS.has_feature("template") else ""
var fehler := false  # die letzte Abfrage kam nicht durch
var _rekorde: Rekorde
var _stand := {}  # Brett: wann zuletzt geholt
var _sendet := false


func _init(r: Rekorde) -> void:
	_rekorde = r


func an() -> bool:
	return wurzel != ""


func hole(brett: String) -> void:
	if not an() or _stand.has(brett) and Time.get_ticks_msec() / 1000.0 - _stand[brett] < FRISCH:
		return
	_stand[brett] = Time.get_ticks_msec() / 1000.0
	var a := await _frage("/bretter/%s/laeufe?pageSize=%d&orderBy=rang" % [brett, HOLT])
	fehler = a[0] != 200
	if fehler:
		_stand.erase(brett)
	else:
		_rekorde.fremde[brett] = lies(a[1], brett)
	geholt.emit(brett)


## Schickt alles Offene nacheinander. Läufe ohne Namen warten, bis es einen gibt.
func sende() -> void:
	if not an() or _sendet:
		return
	_sendet = true
	for e: Dictionary in _rekorde.offen.duplicate():
		if e["namen"][0] == Rekorde.OHNE_NAMEN:
			continue
		var a := await _frage("/bretter/%s/laeufe?documentId=%s" % [e["brett"], e["id"]], als_dokument(e))
		if a[0] in [200, 409]:  # 409 = war schon angekommen
			_rekorde.gesendet(e["id"])
			_stand.erase(e["brett"])
		elif a[0] != 403 and a[0] != 400:  # kein Netz oder Tagesmenge verbraucht: später
			break
	_sendet = false


func _frage(pfad: String, inhalt := "") -> Array:
	var h := HTTPRequest.new()
	h.timeout = 8.0
	h.body_size_limit = 200000
	h.max_redirects = 0
	add_child(h)
	var aus := [0, ""]
	if h.request(wurzel + pfad, ["User-Agent: tribut", "Content-Type: application/json"], HTTPClient.METHOD_POST if inhalt else HTTPClient.METHOD_GET, inhalt) == OK:
		var r: Array = await h.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS:
			aus = [r[1], (r[3] as PackedByteArray).get_string_from_utf8()]
	h.queue_free()
	return aus


static func als_dokument(e: Dictionary) -> String:
	var f := {}
	for k: String in ["rang", "zeit", "welle"]:
		f[k] = {"integerValue": str(e[k])}
	for k: String in ["karte", "version"]:
		f[k] = {"stringValue": e[k]}
	for k: String in ["namen", "waffen"]:
		f[k] = {"arrayValue": {"values": e[k].map(func(t: String) -> Dictionary: return {"stringValue": t})}}
	return JSON.stringify({"fields": f})


## Die Antwort von Firestore als geprüfte Einträge
static func lies(antwort: String, brett: String) -> Array:
	var j := JSON.new()
	var aus := []
	if j.parse(antwort) != OK or not j.data is Dictionary or not j.data.get("documents") is Array:
		return aus
	for dok: Variant in (j.data["documents"] as Array).slice(0, HOLT):
		if not dok is Dictionary or not dok.get("name") is String or not dok.get("fields") is Dictionary:
			continue
		var x := {"id": (dok["name"] as String).get_file(), "brett": brett}
		for k: String in dok["fields"]:
			x[k] = _wert(dok["fields"][k])
		var e := Rekorde.pruefe(x, brett)
		if e:
			aus.append(e)
	return aus


static func _wert(v: Variant) -> Variant:
	if not v is Dictionary:
		return null
	if v.get("integerValue") is String and (v["integerValue"] as String).is_valid_int():
		return int(v["integerValue"])
	if v.get("arrayValue") is Dictionary:
		var l: Variant = v["arrayValue"].get("values", [])
		return l.map(_wert) if l is Array else null
	return v.get("stringValue")
