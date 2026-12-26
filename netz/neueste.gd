class_name Neueste
extends HTTPRequest
## Fragt einmal nach, ob es eine neuere Version gibt. Mitgeschickt wird nichts über den Spieler. Klappt es nicht, passiert nichts.
## Die Nummer kommt von der neuesten Version, die werkzeuge/veroeffentlichen.sh abgelegt hat.

signal neuere_da(nummer: String)

const ADRESSE := "https://api.github.com/repos/noahbridgeman/tribut/releases/latest"
const SEITE := "https://noahbridgeman.github.io/tribut/"


static func eigene() -> String:
	return ProjectSettings.get_setting("application/config/version")


func frage() -> void:
	timeout = 8.0
	body_size_limit = 200000
	max_redirects = 2
	request_completed.connect(func(ergebnis: int, code: int, _kopf: PackedStringArray, inhalt: PackedByteArray) -> void:
		var n := lies(inhalt.get_string_from_utf8()) if ergebnis == RESULT_SUCCESS and code == 200 else ""
		if neuer(n, eigene()):
			neuere_da.emit(n))
	request(ADRESSE, ["User-Agent: tribut", "Accept: application/json"])


## Die Nummer aus der Antwort, leer bei allem, was nicht wie 1.2.3 aussieht
static func lies(antwort: String) -> String:
	var j := JSON.new()
	if j.parse(antwort) != OK or not j.data is Dictionary or not j.data.get("tag_name") is String:
		return ""
	var n: String = (j.data["tag_name"] as String).trim_prefix("v")
	return n if _teile(n).size() == 3 else ""


static func neuer(a: String, b: String) -> bool:
	var x := _teile(a)
	var y := _teile(b)
	return x.size() == 3 and y.size() == 3 and x > y


static func _teile(n: String) -> Array:
	var t := Array(n.split("."))
	if t.size() != 3 or not t.all(func(z: String) -> bool: return z.length() in [1, 2, 3] and z.is_valid_int() and z[0] not in "+-"):
		return []
	return t.map(func(z: String) -> int: return int(z))
