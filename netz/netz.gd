extends Node
## Verbindung zwischen zwei Spielern. Einer eröffnet und ist Gastgeber, der andere tritt per Code bei.
## noray vermittelt nur: Es bringt beide direkt zusammen und leitet notfalls weiter. Das Spiel läuft beim Gastgeber.
## Ohne Vermittler klappt es im selben WLAN über die Adresse des Gastgebers.

signal code_da(code: String, nur_wlan: bool)
signal bruch_da(runde: int, nr: int)
signal verbunden(name: String)
signal getrennt(grund: String)
signal stand_da(werte: PackedFloat64Array)
## enden: je Kugel [Ort, Normale, Art]. Leer = Hieb mit der Nahkampfwaffe
signal schuss_da(enden: Array)
signal wurf_da(kennung: int, art: int, ort: Vector3, tempo: Vector3)
signal ende_da(kennung: int, was: int, ort: Vector3, normale: Vector3)
signal wahl_da(runde: int, reihe: int)
signal schaden_da(runde: int, schaden: float, kopf: bool)
signal tod_da(runde: int, ertrunken: bool)
signal phase_da(p: Dictionary)
signal revanche_da
signal waffe_da(runde: int, waffe: int)
signal geladen_da(runde: int)
## Werte des Gegners für die Siegerehrung: Schüsse, Treffer, Kopftreffer, Schaden
signal werte_da(w: PackedInt32Array)

const FASSUNG := 4
const WLAN_PORT := 27555
const NORAY_PORT := 8890
const WERTE := 17
const MAX_KUGELN := 11

const M_KEINE := "Gerade keine Verbindung. Versuch es gleich noch einmal."
const M_NIEMAND := "Unter diesem Code wartet niemand."
const M_VOLL := "In diesem Duell spielen schon zwei."
const M_KURZ := "Der Code hat vier Zeichen."
const M_ABBRUCH := "Die Verbindung ist abgebrochen."
const M_FASSUNG := "Ihr habt verschiedene Versionen von tribut."

var vermittler := "127.0.0.1"
var mein_name := "Spieler"
var meine_figur := ["hoplit", "blau"]
var seine_figur := ["hoplit", "orange"]
var gastgeber := false
var gegner := 0
var wege := ["direkt", "weitergeleitet"]  # Reihenfolge der Versuche über noray
var weg := ""  # wie die Verbindung zustande kam: direkt, weitergeleitet, wlan

var _lauf := 0  # wächst bei jedem Abbruch, damit alte Abläufe sich beenden
var _oid := ""
var _schaden_fenster: Array[int] = []


func _ready() -> void:
	(multiplayer as SceneMultiplayer).server_relay = false  # Gäste erfahren nichts voneinander
	multiplayer.peer_connected.connect(_peer_da)
	multiplayer.peer_disconnected.connect(_peer_weg)
	multiplayer.connected_to_server.connect(func() -> void:
		_hallo.rpc_id(1, FASSUNG, mein_name, meine_figur[0], meine_figur[1]))
	multiplayer.server_disconnected.connect(func() -> void: _abbruch_gleich(M_ABBRUCH))
	Noray.on_connect_nat.connect(_noray_ruft.bind("direkt"))
	Noray.on_connect_relay.connect(_noray_ruft.bind("weitergeleitet"))


func aktiv() -> bool:
	return gegner != 0


func eroeffnen() -> void:
	trennen()
	gastgeber = true
	var lauf := _lauf
	var ok := await _anmelden(lauf)
	if lauf != _lauf:
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(Noray.local_port if ok else WLAN_PORT, 3) != OK:
		_abbruch(M_KEINE)
		return
	multiplayer.multiplayer_peer = peer
	code_da.emit(_oid if ok else _wlan_adresse(), not ok)


func beitreten(code: String) -> void:
	trennen()
	gastgeber = false
	code = code.strip_edges()
	var lauf := _lauf
	if code.is_valid_ip_address():
		weg = "wlan"
		if not await _verbinde(code, WLAN_PORT, 0, lauf) and lauf == _lauf:
			_abbruch(M_NIEMAND)
		return
	code = code.to_upper()
	if code.length() != 4:
		_abbruch(M_KURZ)
		return
	if not await _anmelden(lauf):
		if lauf == _lauf:
			_abbruch(M_KEINE)
		return
	for art: String in wege:
		var ziel := await _frage_noray(code, art, lauf)
		if lauf != _lauf:
			return
		if ziel.is_empty():
			_abbruch(M_NIEMAND)
			return
		weg = art
		if await _handschlag(ziel[0], ziel[1]) and lauf == _lauf:
			if await _verbinde(ziel[0], ziel[1], Noray.local_port, lauf):
				return
		if lauf != _lauf:
			return
	_abbruch(M_KEINE)


func trennen() -> void:
	_lauf += 1
	gegner = 0
	weg = ""
	_schaden_fenster.clear()
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	Noray.disconnect_from_host()


func _abbruch(grund: String) -> void:
	trennen()
	getrennt.emit(grund)


## Aus Meldungen der Verbindung heraus nie sofort schließen: Godot arbeitet dann noch mit ihr und stürzt ab.
func _abbruch_gleich(grund: String) -> void:
	var lauf := _lauf
	(func() -> void:
		if lauf == _lauf:
			_abbruch(grund)).call_deferred()


func _wlan_adresse() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32)):
			return a
	return "127.0.0.1"


## Bei noray anmelden: Kennung holen und die eigene Adresse von außen bekannt machen.
func _anmelden(lauf: int) -> bool:
	_oid = ""
	if vermittler.is_empty() or not await _erreichbar(vermittler, NORAY_PORT) or lauf != _lauf:
		return false
	if await Noray.connect_to_host(vermittler, NORAY_PORT) != OK or lauf != _lauf:
		return false
	var da := [false, false]
	var a := func(_x: String) -> void: da[0] = true
	var b := func(_x: String) -> void: da[1] = true
	Noray.on_oid.connect(a)
	Noray.on_pid.connect(b)
	Noray.register_host()
	await _warte(func() -> bool: return da[0] and da[1], 4.0)
	Noray.on_oid.disconnect(a)
	Noray.on_pid.disconnect(b)
	if lauf != _lauf or not (da[0] and da[1]):
		return false
	_oid = Noray.oid
	return await Noray.register_remote() == OK and lauf == _lauf


## Kurze Probe mit Zeitgrenze, denn das Addon selbst wartet beliebig lange.
func _erreichbar(adresse: String, port: int) -> bool:
	var s := StreamPeerTCP.new()
	if s.connect_to_host(adresse, port) != OK:
		return false
	await _warte(func() -> bool:
		s.poll()
		return s.get_status() != StreamPeerTCP.STATUS_CONNECTING, 3.0)
	var ok := s.get_status() == StreamPeerTCP.STATUS_CONNECTED
	s.disconnect_from_host()
	return ok


func _frage_noray(code: String, art: String, lauf: int) -> Array:
	var ziel := []
	var f := func(adresse: String, port: int) -> void: ziel.assign([adresse, port])
	var sig: Signal = Noray.on_connect_nat if art == "direkt" else Noray.on_connect_relay
	sig.connect(f)
	if art == "direkt":
		Noray.connect_nat(code)
	else:
		Noray.connect_relay(code)
	await _warte(func() -> bool: return not ziel.is_empty() or lauf != _lauf, 4.0)
	sig.disconnect(f)
	return ziel


func _handschlag(adresse: String, port: int) -> bool:
	var udp := PacketPeerUDP.new()
	if udp.bind(Noray.local_port) != OK:
		return false
	udp.set_dest_address(adresse, port)
	var err: Error = await PacketHandshake.over_packet_peer(udp, 4.0)
	udp.close()
	return err == OK or err == ERR_BUSY


func _verbinde(adresse: String, port: int, von_port: int, lauf: int) -> bool:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(adresse, port, 0, 0, 0, von_port) != OK:
		return false
	multiplayer.multiplayer_peer = peer
	await _warte(func() -> bool:
		return lauf != _lauf or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTING, 6.0)
	return lauf == _lauf and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


## Der Gastgeber öffnet auf Zuruf seinen Router für den Gast.
func _noray_ruft(adresse: String, port: int, art: String) -> void:
	if not gastgeber or not (multiplayer.multiplayer_peer is ENetMultiplayerPeer):
		return
	if gegner == 0:
		weg = art
	PacketHandshake.over_enet_peer(multiplayer.multiplayer_peer, adresse, port, 4.0)


func _warte(fertig: Callable, grenze: float) -> void:
	var ende := Time.get_ticks_msec() + int(grenze * 1000.0)
	while not fertig.call() and Time.get_ticks_msec() < ende:
		await get_tree().process_frame


func _peer_da(id: int) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet and (gastgeber or id == 1):
		enet.get_peer(id).set_timeout(0, 3000, 8000)


func _peer_weg(id: int) -> void:
	if id == gegner:
		_abbruch_gleich(M_ABBRUCH)


func _echt() -> bool:
	return gegner != 0 and multiplayer.get_remote_sender_id() == gegner


static func putze(n: String) -> String:
	var aus := ""
	for z in n.strip_edges():
		if aus.length() < 12 and (z.to_upper() != z.to_lower() or z.is_valid_int()):
			aus += z
	return aus if aus else "Spieler"


## Gleicher Kanal wie _phase, damit die Begrüßung immer vor der ersten Phase ankommt.
@rpc("any_peer", "call_remote", "reliable", 3)
func _hallo(fassung: int, name_: String, gestalt := "", farbe := "") -> void:
	var id := multiplayer.get_remote_sender_id()
	if gastgeber:
		var nein := M_VOLL if gegner != 0 and gegner != id else (M_FASSUNG if fassung != FASSUNG else "")
		if nein:
			_abgelehnt.rpc_id(id, nein)
			await get_tree().create_timer(0.5).timeout
			var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
			if enet and id in multiplayer.get_peers():
				enet.disconnect_peer(id)
			return
		if gegner == id:
			return
		gegner = id
		_hallo.rpc_id(id, FASSUNG, mein_name, meine_figur[0], meine_figur[1])
	elif id == 1:
		if gegner != 0:
			return
		gegner = 1
	else:
		return
	seine_figur = [gestalt, farbe]  # unbekannte Werte fängt Figur ab
	verbunden.emit(putze(name_))


@rpc("authority", "call_remote", "reliable")
func _abgelehnt(grund: String) -> void:
	_abbruch_gleich(grund if grund in [M_VOLL, M_FASSUNG] else M_KEINE)


# Senden

func sende_stand(w: PackedFloat64Array) -> void:
	if aktiv():
		_stand.rpc_id(gegner, w)


func sende_schuss(enden: Array) -> void:
	if not aktiv():
		return
	var orte := PackedVector3Array()
	var normalen := PackedVector3Array()
	var arten := PackedByteArray()
	for e: Array in enden:
		orte.append(e[0])
		normalen.append(e[1])
		arten.append(e[2])
	_schuss.rpc_id(gegner, orte, normalen, arten)


func sende_bruch(runde: int, nr: int) -> void:
	if aktiv():
		_bruch.rpc_id(gegner, runde, nr)


func sende_wurf(g: Geschoss) -> void:
	if aktiv():
		_wurf.rpc_id(gegner, g.kennung, g.art, g.ort, g.tempo)


func sende_ende(g: Geschoss, was: int, normale: Vector3) -> void:
	if aktiv():
		_ende.rpc_id(gegner, g.kennung, was, g.ort, normale)


## Der Gast bittet den Gastgeber um seine tribut-Wahl
func sende_wahl(runde: int, reihe: int) -> void:
	if aktiv():
		_wahl.rpc_id(gegner, runde, reihe)


func sende_schaden(runde: int, sch: float, kopf: bool) -> void:
	if aktiv():
		_schaden.rpc_id(gegner, runde, sch, kopf)


func sende_tod(runde: int, ertrunken := false) -> void:
	if aktiv():
		_tod.rpc_id(gegner, runde, ertrunken)


## Arena: Der Gast nennt dem Gastgeber seine Waffe
func sende_waffe(runde: int, waffe: int) -> void:
	if aktiv():
		_waffe.rpc_id(gegner, runde, waffe)


## Der Gast hat die Karte dieser Runde fertig geladen
func sende_geladen(runde: int) -> void:
	if aktiv():
		_geladen.rpc_id(gegner, runde)


func sende_werte(s: Spieler) -> void:
	if aktiv():
		_werte.rpc_id(gegner, PackedInt32Array([s.schuesse, s.treffer, s.koepfe, roundi(s.schaden)]))


func sende_phase(p: Dictionary) -> void:
	if aktiv() and gastgeber:
		_phase.rpc_id(gegner, p)


func sende_revanche() -> void:
	if aktiv():
		_revanche.rpc_id(gegner)


# Empfangen: alles prüfen, bevor es ins Spiel kommt

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _stand(w: PackedFloat64Array) -> void:
	if not _echt() or w.size() != WERTE:
		return
	for v in w:
		if not is_finite(v) or absf(v) > 1e7:
			return
	stand_da.emit(w)


@rpc("any_peer", "call_remote", "unreliable", 2)
func _schuss(orte: PackedVector3Array, normalen: PackedVector3Array, arten: PackedByteArray) -> void:
	if not _echt() or orte.size() > MAX_KUGELN or orte.size() != normalen.size() or orte.size() != arten.size():
		return
	var enden := []
	for i in orte.size():
		if not _ort_gut(orte[i]) or not normalen[i].is_finite() or arten[i] > 2:
			return
		enden.append([orte[i], normalen[i].limit_length(1.0), int(arten[i])])
	schuss_da.emit(enden)


static func _ort_gut(p: Vector3) -> bool:
	return p.is_finite() and p.length() < 200.0


@rpc("any_peer", "call_remote", "reliable", 3)
func _wurf(kennung: int, art: int, ort: Vector3, tempo: Vector3) -> void:
	if _echt() and Werte.FLUG.has(art) and _ort_gut(ort) and tempo.is_finite():
		wurf_da.emit(kennung, art, ort, tempo)


@rpc("any_peer", "call_remote", "reliable", 3)
func _ende(kennung: int, was: int, ort: Vector3, normale: Vector3) -> void:
	if _echt() and was >= 0 and was <= Geschoss.NEBEL and _ort_gut(ort) and normale.is_finite():
		ende_da.emit(kennung, was, ort, normale.normalized() if normale.length() > 0.01 else Vector3.UP)


@rpc("any_peer", "call_remote", "reliable", 3)
func _wahl(runde: int, reihe: int) -> void:
	if _echt() and gastgeber and reihe >= 0 and reihe < 3:
		wahl_da.emit(runde, reihe)


@rpc("any_peer", "call_remote", "reliable", 3)
func _schaden(runde: int, sch: float, kopf: bool) -> void:
	if not _echt() or not is_finite(sch) or sch <= 0.0 or sch > 210.0:
		return
	# Mehr Treffer pro Sekunde, als die Waffe schießen kann, zählen nicht
	var jetzt := Time.get_ticks_msec()
	while _schaden_fenster and jetzt - _schaden_fenster[0] > 2000:
		_schaden_fenster.pop_front()
	if _schaden_fenster.size() >= 28:
		return
	_schaden_fenster.append(jetzt)
	schaden_da.emit(runde, sch, kopf)


@rpc("any_peer", "call_remote", "reliable", 3)
func _tod(runde: int, ertrunken: bool) -> void:
	if _echt() and gastgeber:
		tod_da.emit(runde, ertrunken)


@rpc("any_peer", "call_remote", "reliable", 3)
func _waffe(runde: int, waffe: int) -> void:
	if _echt() and gastgeber:
		waffe_da.emit(runde, waffe)


@rpc("any_peer", "call_remote", "reliable", 3)
func _geladen(runde: int) -> void:
	if _echt() and gastgeber:
		geladen_da.emit(runde)


@rpc("any_peer", "call_remote", "reliable", 3)
func _werte(w: PackedInt32Array) -> void:
	if _echt() and w.size() == 4:
		for i in 4:
			w[i] = clampi(w[i], 0, 999999)
		werte_da.emit(w)


@rpc("authority", "call_remote", "reliable", 3)
func _phase(p: Dictionary) -> void:
	if not _echt() or gastgeber:
		return
	if Duell.nachricht_gut(p):
		phase_da.emit(p)


@rpc("any_peer", "call_remote", "reliable", 3)
func _revanche() -> void:
	if _echt():
		revanche_da.emit()


@rpc("any_peer", "call_remote", "reliable", 3)
func _bruch(runde: int, nr: int) -> void:
	if _echt() and nr >= 0 and nr < 64:
		bruch_da.emit(runde, nr)
