extends SceneTree
## Hinweis auf eine neuere Version: Vergleich der Nummern und unsinnige Antworten. Mit „-- netz“ fragt er auch wirklich nach.
## Godot --headless --path . -s tests/test_neueste.gd [-- netz]

var _fehler := 0


func _init() -> void:
	_los.call_deferred()


func _los() -> void:
	for q: Array in [["0.11.3", "0.11.2", true], ["0.11.10", "0.11.9", true], ["0.12.0", "0.11.9", true], ["1.0.0", "0.99.99", true], ["0.11.2", "0.11.2", false], ["0.11.1", "0.11.2", false],
			["", "0.11.2", false], ["0.11", "0.11.2", false], ["a.b.c", "0.11.2", false], ["-1.0.0", "0.11.2", false], ["9999.0.0", "0.11.2", false]]:
		_pruefe(Neueste.neuer(q[0], q[1]) == q[2], "%s gegen %s" % [q[0], q[1]])
	for q: Array in [['{"tag_name":"v0.11.3"}', "0.11.3"], ['{"tag_name":"0.11.3"}', "0.11.3"], ['{"tag_name":5}', ""], ['{"tag_name":"v0.11.3 <b>"}', ""], ["[]", ""], ["", ""], ["<html>", ""], ['{"message":"rate limit"}', ""]]:
		_pruefe(Neueste.lies(q[0]) == q[1], "Antwort %s" % q[0])
	_pruefe(Neueste._teile(Neueste.eigene()).size() == 3, "eigene Nummer")
	if "netz" in OS.get_cmdline_user_args():
		var n := Neueste.new()
		root.add_child(n)
		n.frage()
		var a: Array = await n.request_completed
		print("Netz: Ergebnis %d, Code %d, neueste „%s“, eigene %s" % [a[0], a[1], Neueste.lies((a[3] as PackedByteArray).get_string_from_utf8()), Neueste.eigene()])
		_pruefe(a[0] == HTTPRequest.RESULT_SUCCESS and a[1] == 200, "Netz")
	print("FEHLER: %d" % _fehler if _fehler else "OK")
	quit(mini(_fehler, 1))


func _pruefe(gut: bool, was: String) -> void:
	if not gut:
		_fehler += 1
		print("FEHLER: ", was)
