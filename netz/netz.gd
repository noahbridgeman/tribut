extends Node
## Verbindung zwischen zwei Spielern. Einer eröffnet und ist Gastgeber, der andere tritt per Code bei.
## Öffentliche Nachrichtenbretter bringen beide zusammen (Treffpunkt), danach läuft das Spiel direkt zwischen den Rechnern.
## Ein eigener noray-Vermittler geht auch, er leitet notfalls weiter.
## Ohne Internet klappt es im selben WLAN über die Adresse des Gastgebers.

signal code_da(code: String, nur_wlan: bool)
## Offene Duelle: [{kennung, name, karte, modus, passt}, …]
signal offene_da(liste: Array, verbunden: bool)
signal bruch_da(runde: int, nr: int)
signal verbunden(name: String)
signal getrennt(grund: String)
signal stand_da(werte: PackedFloat64Array)
## enden: je Kugel [Ort, Normale, Art]. Leer = Hieb mit der Nahkampfwaffe
signal schuss_da(enden: Array)
signal schlag_da
signal wurf_da(kennung: int, art: int, ort: Vector3, tempo: Vector3)
signal ende_da(kennung: int, was: int, ort: Vector3, normale: Vector3)
signal wahl_da(runde: int, reihe: int)
## art: 0 = Treffer, 1 = am Kopf, 2 = Faustschlag
signal schaden_da(runde: int, schaden: float, art: int)
## art: 0 = getötet, 1 = ertrunken, 2 = mit der Faust erschlagen
signal tod_da(runde: int, art: int)
signal phase_da(p: Dictionary)
signal flagge_da(runde: int, stand: float, wer: int)
signal revanche_da
signal waffe_da(runde: int, waffe: int)
signal geladen_da(runde: int)
signal kartenstimme_da(karte: int)
## Werte des Gegners für die Siegerehrung: Schüsse, Treffer, Kopftreffer, Schaden
signal werte_da(w: PackedInt32Array)

const FASSUNG := 18
const WLAN_PORT := 27555
const NORAY_PORT := 8890
const WERTE := 17

const M_KEINE := "Gerade keine Verbindung. Versuch es gleich noch einmal."
const M_NIEMAND := "Unter diesem Code wartet niemand."
const M_VOLL := "In diesem Duell spielen schon zwei."
const M_KURZ := "Der Code hat sechs Zeichen."
const M_ROUTER := "Eure Internetanschlüsse lassen keine direkte Verbindung zu."
const M_VORBEI := "Dieses Duell ist nicht mehr offen."
const M_ABBRUCH := "Die Verbindung ist abgebrochen."
const M_FASSUNG := "Ihr habt verschiedene Versionen von tribut."

var _geduldig := false
var vermittler := ""  # eigener noray-Server, leer = öffentliche Nachrichtenbretter
var internet := true  # aus = nur WLAN, für Tests
var mein_name := "Spieler"
var meine_figur := ["hoplit", "blau"]
var seine_figur := ["hoplit", "orange"]
var gastgeber := false
var gegner := 0
var wege := ["direkt", "weitergeleitet"]  # Reihenfolge der Versuche über noray
var weg := ""  # wie die Verbindung zustande kam: direkt, weitergeleitet, wlan

var _lauf := 0  # wächst bei jedem Abbruch, damit alte Abläufe sich beenden
var _oid := ""
var treff := Treffpunkt.new()
var _wach := 0.0
var _ruft := false  # tritt gerade einem offenen Duell bei
var _stun_ips: Array = []  # [Adresse, Port] der Dienste, die geantwortet haben
var _schaden_fenster: Array[int] = []


func _ready() -> void:
	add_child(treff)
	treff.ruf.connect(_treff_ruft)
	treff.liste_neu.connect(_zeige_offene)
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


## Öffentliche Duelle stehen mit Name, Karte und Modus in der Liste, die anderen findet man nur mit dem Code.
func eroeffnen(oeffentlich := false, karte := "rom", modus := 0) -> void:
	trennen()
	gastgeber = true
	var lauf := _lauf
	var ok := not oeffentlich and await _anmelden(lauf)
	if lauf != _lauf:
		return
	if not ok and internet:
		await _eroeffne_im_netz(oeffentlich, karte, modus, lauf)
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
	if code.length() == Treffpunkt.CODE_LAENGE and internet:
		var port := _freier_port(0)
		var meine := await _meine_ziele(port, lauf)
		if lauf != _lauf:
			return
		var ziele := await treff.rufe_code(code, meine)
		if lauf == _lauf:
			await _gehe_zu(ziele, port, M_NIEMAND, lauf)
		return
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


## Liste offener Duelle an- oder ausschalten
func suche(an: bool) -> void:
	if not internet or multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		return
	if an:
		treff.suche()
	elif not _ruft:
		treff.schliesse()


func beitreten_offen(kennung: String) -> void:
	var e: Dictionary = treff.liste.get(kennung, {})
	trennen(true)
	gastgeber = false
	var lauf := _lauf
	if e.is_empty():
		_abbruch.call_deferred(M_VORBEI)
		return
	_ruft = true
	var port := _freier_port(0)
	var meine := await _meine_ziele(port, lauf)
	if lauf != _lauf:
		return
	var ziele := await treff.rufe_offenes(kennung, e["schluessel"], meine)
	if lauf == _lauf:
		await _gehe_zu(ziele, port, M_VORBEI, lauf)


func _zeige_offene() -> void:
	var aus := []
	for k: String in treff.liste:
		var e: Dictionary = treff.liste[k]
		aus.append({"kennung": k, "name": e["name"], "karte": e["karte"], "modus": e["modus"], "passt": e["fassung"] == FASSUNG})
	offene_da.emit(aus, treff.offen())


func _eroeffne_im_netz(oeffentlich: bool, karte: String, modus: int, lauf: int) -> void:
	var port := _freier_port(WLAN_PORT)
	var ziele := await _meine_ziele(port, lauf)
	if lauf != _lauf:
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, 3) != OK:
		_abbruch(M_KEINE)
		return
	multiplayer.multiplayer_peer = peer
	var code := "" if oeffentlich else Treffpunkt.neuer_code()
	if oeffentlich:
		await treff.oeffne_oeffentlich(mein_name, karte, modus, FASSUNG, ziele)
	else:
		treff.oeffne_mit_code(code, ziele)
	await _warte(func() -> bool: return lauf != _lauf or treff.offen(), 10.0)
	if lauf != _lauf:
		return
	if treff.offen():
		code_da.emit(code, false)
	else:  # kein Internet
		treff.schliesse()
		code_da.emit(_wlan_adresse(), true)


## Wunschport, sonst irgendein freier
func _freier_port(wunsch: int) -> int:
	var udp := PacketPeerUDP.new()
	if udp.bind(wunsch) != OK:
		udp.bind(0)
	var port := udp.get_local_port()
	udp.close()
	return port


## Unter diesen Adressen bin ich zu erreichen: im WLAN und von außen, IPv4 und IPv6
func _meine_ziele(port: int, lauf: int) -> Array:
	var ziele := []
	for a in IP.get_local_addresses():
		if _ist_wlan(a) and ziele.size() < 3:
			ziele.append([a, port])
	var fragen := []
	for d: Array in Stun.DIENSTE:
		for art: IP.Type in [IP.TYPE_IPV4, IP.TYPE_IPV6]:
			fragen.append([IP.resolve_hostname_queue_item(d[0], art), d[1], Crypto.new().generate_random_bytes(12), "", false])
	var udp := PacketPeerUDP.new()
	_stun_ips = []
	if udp.bind(port) == OK:
		var bis := Time.get_ticks_msec() + 2500
		var naechste := 0
		while Time.get_ticks_msec() < bis and lauf == _lauf and not fragen.all(func(f: Array) -> bool: return f[4]):
			for f: Array in fragen:
				if f[0] >= 0 and IP.get_resolve_item_status(f[0]) != IP.RESOLVER_STATUS_WAITING:
					f[3] = IP.get_resolve_item_address(f[0])
					IP.erase_resolve_item(f[0])
					f[0] = -1
					f[4] = f[3] == ""
					naechste = 0
			if Time.get_ticks_msec() >= naechste:
				naechste = Time.get_ticks_msec() + 400
				for f: Array in fragen:
					if f[3] and not f[4]:
						udp.set_dest_address(f[3], f[1])
						udp.put_packet(Stun.frage(f[2]))
			while udp.get_available_packet_count() > 0:
				var b := udp.get_packet()
				for f: Array in fragen:
					var z := Stun.lies(b, f[2]) if not f[4] else []
					if z:
						f[4] = true
						_stun_ips.append([f[3], f[1]])
						if not z in ziele:
							ziele.append(z)
			await get_tree().process_frame
		udp.close()
	for f: Array in fragen:
		if f[0] >= 0:
			IP.erase_resolve_item(f[0])
	return ziele


## Klopft bei allen Adressen an und verbindet sich mit der ersten, die antwortet.
func _gehe_zu(ziele: Array, port: int, keiner: String, lauf: int) -> void:
	if ziele.is_empty():
		_abbruch(keiner if treff.offen() else M_KEINE)
		return
	treff.schliesse()
	var offen := await _klopfe(ziele, port, lauf)
	for z: Array in offen:
		if lauf != _lauf:
			return
		weg = "wlan" if _ist_wlan(z[0]) else "direkt"
		if await _verbinde(z[0], z[1], port, lauf):
			return
	if lauf == _lauf:
		_abbruch(M_ROUTER)


func _klopfe(ziele: Array, port: int, lauf: int) -> Array:
	var offen := []
	var udp := PacketPeerUDP.new()
	if udp.bind(port) != OK:
		return offen
	var bis := Time.get_ticks_msec() + 7000
	var naechste := 0
	while Time.get_ticks_msec() < bis and lauf == _lauf:
		if Time.get_ticks_msec() >= naechste:
			naechste = Time.get_ticks_msec() + 100
			for z: Array in ziele + offen:
				udp.set_dest_address(z[0], z[1])
				udp.put_packet("$-w-".to_ascii_buffer())
		while udp.get_available_packet_count() > 0:
			var b := udp.get_packet()
			var von := [udp.get_packet_ip(), udp.get_packet_port()]
			# Der Port darf abweichen, manche Router vergeben je Ziel einen neuen
			if b.size() == 4 and b[0] == 36 and not von in offen and offen.size() < 4 and ziele.any(func(z: Array) -> bool: return _gleich(z[0], von[0])):
				offen.append(von)
				bis = mini(bis, Time.get_ticks_msec() + 500)
		await get_tree().process_frame
	udp.close()
	offen.sort_custom(func(a: Array, b: Array) -> bool: return _ist_wlan(a[0]) and not _ist_wlan(b[0]))
	return offen


## IPv6 lässt sich verschieden schreiben
static func _gleich(a: String, b: String) -> bool:
	return a == b or (":" in a and ":" in b and _lang(a) == _lang(b))


static func _lang(a: String) -> String:
	var h := a.to_lower().split("::")
	var vorn := h[0].split(":", false)
	var hinten := h[1].split(":", false) if h.size() > 1 else PackedStringArray()
	while vorn.size() + hinten.size() < 8:
		vorn.append("0")
	var aus := PackedStringArray()
	for t in vorn + hinten:
		aus.append(t.lpad(4, "0"))
	return ":".join(aus)


## Ein Gast hat sich gemeldet: Pakete an seine Adressen öffnen unseren Router für ihn.
func _treff_ruft(ziele: Array) -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if not gastgeber or gegner != 0 or peer == null:
		return
	weg = "direkt"
	for z: Array in ziele:
		PacketHandshake.over_enet_peer(peer, z[0], z[1], 8.0)


## Beim Warten hält ein kleines Paket alle zehn Sekunden den Weg durch den eigenen Router offen.
func _process(dt: float) -> void:
	_wach += dt
	if _wach < 10.0:
		return
	_wach = 0.0
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if gastgeber and gegner == 0 and peer and peer.host:
		for s: Array in _stun_ips:
			peer.host.socket_send(s[0], s[1], Stun.frage(Crypto.new().generate_random_bytes(12)))


func trennen(brett_bleibt := false) -> void:
	_lauf += 1
	_ruft = false
	treff.schliesse(brett_bleibt)
	_stun_ips = []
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
		if _ist_wlan(a):
			return a
	return "127.0.0.1"


static func _ist_wlan(a: String) -> bool:
	return a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32))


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
	_frist(id)
	# ENet lässt sonst absichtlich Spielstände weg, sobald die Antwortzeit schwankt. Der Gegner ruckelt dann erst recht.
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet and (gastgeber or id == 1):
		enet.get_peer(id).throttle_configure(5000, 2, 0)


## Beim Laden einer Karte steht das Spiel einige Sekunden still und antwortet nicht. Das darf nicht als Abbruch gelten.
func geduld(an: bool) -> void:
	if an == _geduldig:
		return
	_geduldig = an
	if gegner != 0:
		_frist(gegner)


func _frist(id: int) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet and (gastgeber or id == 1) and id in multiplayer.get_peers():
		enet.get_peer(id).set_timeout(0, 30000 if _geduldig else 3000, 60000 if _geduldig else 8000)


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
		treff.schliesse()  # nicht mehr in der Liste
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


func sende_schlag() -> void:
	if aktiv():
		_schlag.rpc_id(gegner)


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


func sende_schaden(runde: int, sch: float, art: int) -> void:
	if aktiv():
		_schaden.rpc_id(gegner, runde, sch, art)


func sende_tod(runde: int, art := 0) -> void:
	if aktiv():
		_tod.rpc_id(gegner, runde, art)


## Arena: Der Gast nennt dem Gastgeber seine Waffe
func sende_waffe(runde: int, waffe: int) -> void:
	if aktiv():
		_waffe.rpc_id(gegner, runde, waffe)


## Kartenwahl: Der Gast nennt dem Gastgeber seine Karte
func sende_kartenstimme(karte: int) -> void:
	if aktiv():
		_kartenstimme.rpc_id(gegner, karte)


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


func sende_flagge(runde: int, stand: float, wer: int) -> void:
	if aktiv() and gastgeber:
		_flagge.rpc_id(gegner, runde, stand, wer)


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
	if not _echt() or orte.size() > Werte.MEISTE_KUGELN or orte.size() != normalen.size() or orte.size() != arten.size():
		return
	var enden := []
	for i in orte.size():
		if not _ort_gut(orte[i]) or not normalen[i].is_finite() or arten[i] > 3:
			return
		enden.append([orte[i], normalen[i].limit_length(1.0), int(arten[i])])
	schuss_da.emit(enden)


var _schlag_zeit := 0


@rpc("any_peer", "call_remote", "unreliable", 2)
func _schlag() -> void:
	var jetzt := Time.get_ticks_msec()
	if _echt() and jetzt - _schlag_zeit > 400:  # öfter kann niemand schlagen
		_schlag_zeit = jetzt
		schlag_da.emit()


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
func _schaden(runde: int, sch: float, art: int) -> void:
	if not _echt() or art < 0 or art > 2 or not is_finite(sch) or sch <= 0.0 or sch > 210.0:
		return
	# Mehr Treffer pro Sekunde, als die Waffe schießen kann, zählen nicht
	var jetzt := Time.get_ticks_msec()
	while _schaden_fenster and jetzt - _schaden_fenster[0] > 2000:
		_schaden_fenster.pop_front()
	if _schaden_fenster.size() >= 28:
		return
	_schaden_fenster.append(jetzt)
	schaden_da.emit(runde, sch, art)


@rpc("any_peer", "call_remote", "reliable", 3)
func _tod(runde: int, art: int) -> void:
	if _echt() and gastgeber and art >= 0 and art <= 2:
		tod_da.emit(runde, art)


@rpc("any_peer", "call_remote", "reliable", 3)
func _waffe(runde: int, waffe: int) -> void:
	if _echt() and gastgeber:
		waffe_da.emit(runde, waffe)


@rpc("any_peer", "call_remote", "reliable", 3)
func _kartenstimme(karte: int) -> void:
	if _echt() and gastgeber:
		kartenstimme_da.emit(karte)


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


@rpc("authority", "call_remote", "reliable", 3)
func _flagge(runde: int, stand: float, wer: int) -> void:
	if _echt() and not gastgeber and is_finite(stand) and absf(stand) <= 1.0 and wer >= Duell.NIEMAND and wer <= Duell.BEIDE:
		flagge_da.emit(runde, stand, wer)


@rpc("any_peer", "call_remote", "reliable", 3)
func _revanche() -> void:
	if _echt():
		revanche_da.emit()


@rpc("any_peer", "call_remote", "reliable", 3)
func _bruch(runde: int, nr: int) -> void:
	if _echt() and nr >= 0 and nr < 64:
		bruch_da.emit(runde, nr)
