extends SceneTree
## Treffpunkt und Adressabfrage: Unsinn und Angriffe von Fremden. Godot --headless --path . -s tests/test_treff.gd

var fehler := 0


func soll(ok: bool, was: String) -> void:
	if not ok:
		fehler += 1
		print("FALSCH: ", was)


func _init() -> void:
	_los.call_deferred()


func _los() -> void:
	var T: GDScript = load("res://netz/treffpunkt.gd")
	var S: GDScript = load("res://netz/stun.gd")
	var k := Crypto.new()
	var g := k.generate_random_bytes(32)
	var b: PackedByteArray = T.verpacke(g, {"g": "x", "z": [["1.2.3.4", 5000]]})
	soll(T.entpacke(g, b).get("g") == "x", "hin und zurück")
	soll(not "1.2.3.4" in b.get_string_from_ascii(), "Adresse steht nicht im Klartext")
	soll(T.entpacke(k.generate_random_bytes(32), b).is_empty(), "falscher Schlüssel")
	for i in b.size():
		var c := b.duplicate()
		c[i] ^= 1
		if not T.entpacke(g, c).is_empty():
			soll(false, "verändertes Byte %d" % i)
	for n in [0, 1, 63, 64, 80, 1499, 1600]:
		soll(T.entpacke(g, k.generate_random_bytes(n)).is_empty(), "Zufall %d" % n)

	soll(T.pruefe_ziele([["8.8.8.8", 5000], ["2001:db8::1", 6000.0], ["192.168.1.5", 27555]]).size() == 3, "gute Adressen")
	for z in [null, 5, "x", {}, [1], [[]], [["8.8.8.8"]], [["8.8.8.8", "5000"]], [["8.8.8.8", 80]], [["8.8.8.8", 70000]], [["8.8.8.8", NAN]],
			[["example.com", 5000]], [["127.0.0.1", 5000]], [["0.0.0.0", 5000]], [["224.0.0.1", 5000]], [["255.255.255.255", 5000]],
			[["192.168.1.255", 5000]], [["169.254.1.1", 5000]], [["::1", 5000]], [["fe80::1", 5000]], [["ff02::1", 5000]], [["::ffff:127.0.0.1", 5000]], [[null, null]]]:
		soll(T.pruefe_ziele(z).is_empty(), "schlechte Adresse %s" % str(z))
	var viele := []
	for i in 500:
		viele.append(["8.8.8.%d" % (i % 250), 5000])
	soll(T.pruefe_ziele(viele).size() == 8, "höchstens acht")

	var rsa := k.generate_rsa(1024)
	var pub := rsa.save_to_string(true)
	var kennung: String = T._kennung_von(pub)
	var gut := {"n": "Ajax", "k": "rom", "m": 1, "v": 4, "s": pub}
	var e: Dictionary = T.lies_eintrag(kennung, JSON.stringify(gut).to_utf8_buffer())
	soll(e.get("name") == "Ajax" and e.get("karte") == "rom" and e.get("modus") == 1, "guter Eintrag")
	soll(T.lies_eintrag("0123456789abcdef", JSON.stringify(gut).to_utf8_buffer()).is_empty(), "fremde Kennung")
	for schlecht: Dictionary in [{"n": 5}, {"n": null}, {"k": "../../x"}, {"k": []}, {"m": 9}, {"m": "1"}, {"m": -1}, {"v": "4"}, {"s": 3}, {"s": "x"}, {"m": 1e300}]:
		var d := gut.duplicate()
		d.merge(schlecht, true)
		soll(T.lies_eintrag(kennung, JSON.stringify(d).to_utf8_buffer()).is_empty(), "schlechter Eintrag %s" % str(schlecht))
	var frech := gut.duplicate()
	frech["n"] = ("[b]<x>\n\u202e" + "W".repeat(60)).uri_encode()
	e = T.lies_eintrag(kennung, JSON.stringify(frech).to_utf8_buffer())
	soll(not e.is_empty() and e["name"].length() <= 12 and not "[" in e["name"] and not "\n" in e["name"], "frecher Name")
	var umlaut := gut.duplicate()
	umlaut["n"] = "Jürgen".uri_encode()
	soll(T.lies_eintrag(kennung, JSON.stringify(umlaut).to_utf8_buffer()).get("name") == "Jürgen", "Umlaut im Namen")
	for n in [0, 1, 40, 1500, 5000]:
		soll(T.lies_eintrag(kennung, k.generate_random_bytes(n)).is_empty(), "Eintrag aus Zufall")
	soll(T.lies_eintrag(kennung, ("[".repeat(1400)).to_utf8_buffer()).is_empty(), "tief verschachtelt")

	# Ein ganzer Ruf ohne Netz
	var t: Node = T.new()
	root.add_child(t)
	var rufe := []
	t.ruf.connect(func(z: Array) -> void: rufe.append(z))
	t._ziele = [["8.8.4.4", 4000]]
	t._rsa = k.generate_rsa(2048)
	t._kennung = "00112233aabbccdd"
	var offen := CryptoKey.new()
	offen.load_from_string(t._rsa.save_to_string(true), true)
	var ruf: PackedByteArray = k.encrypt(offen, g) + T.verpacke(g, {"g": "aaaabbbbccccdddd", "z": [["8.8.8.8", 5000]]})
	t._kommt("tribut-duell/ruf/00112233aabbccdd", ruf)
	t._kommt("tribut-duell/ruf/00112233aabbccdd", ruf)
	soll(rufe.size() == 1, "Ruf zählt genau einmal, war %d" % rufe.size())
	soll(ruf.size() <= 1500, "Ruf passt")
	for i in 40:
		t._kommt("tribut-duell/ruf/00112233aabbccdd", k.encrypt(offen, g) + T.verpacke(g, {"g": "%016x" % i, "z": [["8.8.8.8", 5000]]}))
	soll(rufe.size() > 10 and rufe.size() <= 20, "Flut begrenzt, war %d" % rufe.size())
	t.schliesse()
	for i in 200:
		var key := "%016x" % i
		t.liste[key] = {"zeit": 0.0} if t.liste.size() < 40 else {}
		if t.liste[key].is_empty():
			t.liste.erase(key)
	t._eintrag(kennung, JSON.stringify(gut).to_utf8_buffer())
	soll(t.liste.size() == 40, "Liste begrenzt")
	soll(T.neuer_code().length() == 6 and T.neuer_code() != T.neuer_code(), "Codes")

	# Adressabfrage
	var nr := k.generate_random_bytes(12)
	var kopf := PackedByteArray([1, 1, 0, 12, 0x21, 0x12, 0xA4, 0x42]) + nr
	var antwort := kopf + PackedByteArray([0, 0x20, 0, 8, 0, 1, 0x32, 0x10, 0x21 ^ 9, 0x12 ^ 8, 0xA4 ^ 7, 0x42 ^ 6])
	soll(S.lies(antwort, nr) == ["9.8.7.6", 0x3210 ^ 0x2112], "Adressabfrage")
	soll(S.lies(antwort, k.generate_random_bytes(12)).is_empty(), "fremde Antwort")
	for n in antwort.size():
		soll(S.lies(antwort.slice(0, n), nr).is_empty(), "abgeschnitten %d" % n)
	soll(S.lies(kopf + PackedByteArray([0, 0x20, 255, 255, 0, 1]), nr).is_empty(), "falsche Länge")

	# Nachrichtenbrett: zerstückelte und kaputte Pakete
	var br: Node = load("res://netz/brett.gd").new("x")
	var da := []
	br.nachricht.connect(func(th: String, i: PackedByteArray) -> void: da.append([th, i]))
	br._lies(0x30, PackedByteArray([0, 1, 65, 7, 8]))
	soll(da == [["A", PackedByteArray([7, 8])]], "Nachricht lesen")
	for n in 300:
		br._lies(0x30, k.generate_random_bytes(n % 60))
	br.free()
	print("OK: alle Prüfungen bestanden" if fehler == 0 else "FEHLER: %d" % fehler)
	quit(1 if fehler else 0)
