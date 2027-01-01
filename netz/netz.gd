extends Node
## Verbindung zwischen zwei oder vier Spielern. Einer eröffnet und ist Gastgeber (Nummer 0), die anderen treten per Code bei.
## Gäste sind nur mit dem Gastgeber verbunden. Er reicht weiter, was sie melden, und spielt die Bots auf freien Plätzen.
## Öffentliche Nachrichtenbretter bringen beide zusammen (Treffpunkt), danach läuft das Spiel direkt zwischen den Rechnern.
## Ein eigener noray-Vermittler geht auch, er leitet notfalls weiter.
## Ohne Internet klappt es im selben WLAN über die Adresse des Gastgebers.

signal code_da(code: String, nur_wlan: bool)
## Offene Duelle: [{kennung, name, karte, modus, passt}, …]
signal offene_da(liste: Array, verbunden: bool)
signal bruch_da(runde: int, nr: int)
signal verbunden(name: String)
## Zu viert: Wer sitzt wo? Siehe sitze. Los geht es mit verbunden, sobald der Gastgeber startet
signal lobby_da
## Zu viert: Dieser Mitspieler ist mitten in der Partie gegangen
signal gegangen(nr: int)
signal getrennt(grund: String)
## nr ist im Folgenden die Nummer des Spielers, von dem etwas kommt
signal stand_da(nr: int, werte: PackedFloat64Array)
## enden: je Kugel [Ort, Normale, Art]. Leer = Hieb mit der Nahkampfwaffe
signal schuss_da(nr: int, enden: Array)
signal schlag_da(nr: int)
signal wurf_da(nr: int, kennung: int, art: int, ort: Vector3, tempo: Vector3)
signal ende_da(nr: int, kennung: int, was: int, ort: Vector3, normale: Vector3)
signal wahl_da(nr: int, runde: int, reihe: int)
## art: 0 = Treffer, 1 = am Kopf, 2 = Faustschlag
signal schaden_da(von: int, an: int, runde: int, schaden: float, art: int)
## art: 0 = getötet, 1 = ertrunken, 2 = mit der Faust erschlagen
signal tod_da(nr: int, runde: int, art: int, von: int)
signal phase_da(p: Dictionary)
signal flagge_da(runde: int, stand: float, wer: int)
signal revanche_da(nr: int)
signal waffe_da(nr: int, runde: int, waffe: int)
signal geladen_da(nr: int, runde: int)
signal kartenstimme_da(nr: int, karte: int)
## Belagerung: Ein Bot kommt dazu
signal dazu_da(nr: int, runde: int, ort: Vector3, rest: int)
## Jemand hat eine Stelle oder einen Gegner markiert
signal zeichen_da(nr: int, runde: int, ort: Vector3)
## Werte eines anderen für die Siegerehrung: Schüsse, Treffer, Kopftreffer, Schaden
signal werte_da(nr: int, w: PackedInt32Array)

const FASSUNG := 23
const WLAN_PORT := 27555
const NORAY_PORT := 8890
const WERTE := 17

const M_KEINE := "Gerade keine Verbindung. Versuch es gleich noch einmal."
const M_NIEMAND := "Unter diesem Code wartet niemand."
const M_VOLL := "Dieses Duell ist schon voll."
const M_KURZ := "Der Code hat sechs Zeichen."
const M_ROUTER := "Eure Internetanschlüsse lassen keine direkte Verbindung zu."
const M_VORBEI := "Dieses Duell ist nicht mehr offen."
const M_ABBRUCH := "Die Verbindung ist abgebrochen."
const M_FASSUNG := "Ihr habt verschiedene Versionen von Tribun."

var _geduldig := false
var _ping_t := 0.0
var vermittler := ""  # eigener noray-Server, leer = öffentliche Nachrichtenbretter
var internet := true  # aus = nur WLAN, für Tests
var mein_name := "Spieler"
var meine_figur := ["hoplit", "blau"]
var gastgeber := false
var laeuft := false  # die Partie ist gestartet
var groesse := 2  # so viele Plätze hat sie
var mein_nr := 0
## Je Platz {name, gestalt, farbe}, beim Gastgeber auch peer. Leer = frei, dort spielt ein Bot
var sitze: Array[Dictionary] = []
var wege := ["direkt", "weitergeleitet"]  # Reihenfolge der Versuche über noray
var weg := ""  # wie die Verbindung zustande kam: direkt, weitergeleitet, wlan

var _lauf := 0  # wächst bei jedem Abbruch, damit alte Abläufe sich beenden
var _oid := ""
var treff := Treffpunkt.new()
var _wach := 0.0
var _ruft := false  # tritt gerade einem offenen Duell bei
var _stun_ips: Array = []  # [Adresse, Port] der Dienste, die geantwortet haben
var _schaden_fenster := {}  # Nummer des Schützen: Zeitpunkte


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
	return laeuft


## Spielt auf diesem Platz ein Mensch?
func mensch(nr: int) -> bool:
	return nr >= 0 and nr < sitze.size() and not sitze[nr].is_empty()


func namen() -> Array:
	return sitze.map(func(s: Dictionary) -> String: return s.get("name", "Bot"))


## Über wen die Antwortzeit gemessen wird, 0 = niemand
func gegenstelle() -> int:
	return 0 if not laeuft else 1 if not gastgeber else _gaeste()[0] if _gaeste() else 0


func _gaeste() -> Array:
	return sitze.filter(func(s: Dictionary) -> bool: return s.get("peer", 0) > 1).map(func(s: Dictionary) -> int: return s["peer"])


func _sitz_von(id: int) -> int:
	for nr in sitze.size():
		if sitze[nr].get("peer", 0) == id:
			return nr
	return -1


## Wartet der Gastgeber noch auf jemanden?
func _platz_frei() -> bool:
	if groesse == Belagerung.PLAETZE:
		return gastgeber and not laeuft and sitze[2].is_empty()
	return gastgeber and not laeuft and sitze.any(func(s: Dictionary) -> bool: return s.is_empty())


## Öffentliche Duelle stehen mit Name, Karte und Modus in der Liste, die anderen findet man nur mit dem Code.
func eroeffnen(oeffentlich := false, karte := "rom", modus := 0, plaetze := 2) -> void:
	trennen()
	gastgeber = true
	groesse = plaetze
	mein_nr = 0
	sitze.clear()
	for i in groesse:
		sitze.append({})
	sitze[0] = {"name": mein_name, "gestalt": meine_figur[0], "farbe": meine_figur[1], "peer": 1}
	var lauf := _lauf
	var ok := not oeffentlich and await _anmelden(lauf)
	if lauf != _lauf:
		return
	if not ok and internet:
		await _eroeffne_im_netz(oeffentlich, karte, modus, lauf)
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(Noray.local_port if ok else WLAN_PORT, groesse + 1) != OK:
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
		aus.append({"kennung": k, "name": e["name"], "karte": e["karte"], "modus": e["modus"], "passt": e["fassung"] == FASSUNG, "groesse": e["groesse"]})
	offene_da.emit(aus, treff.offen())


func _eroeffne_im_netz(oeffentlich: bool, karte: String, modus: int, lauf: int) -> void:
	var port := _freier_port(WLAN_PORT)
	var ziele := await _meine_ziele(port, lauf)
	if lauf != _lauf:
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, groesse + 1) != OK:
		_abbruch(M_KEINE)
		return
	multiplayer.multiplayer_peer = peer
	var code := "" if oeffentlich else Treffpunkt.neuer_code()
	if oeffentlich:
		await treff.oeffne_oeffentlich(mein_name, karte, modus, FASSUNG, ziele, groesse)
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
	if not _platz_frei() or peer == null:
		return
	weg = "direkt"
	for z: Array in ziele:
		PacketHandshake.over_enet_peer(peer, z[0], z[1], 8.0)


## Beim Warten hält ein kleines Paket alle zehn Sekunden den Weg durch den eigenen Router offen.
func _process(dt: float) -> void:
	_beruhige(dt)
	_wach += dt
	if _wach < 10.0:
		return
	_wach = 0.0
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if _platz_frei() and peer and peer.host:
		for s: Array in _stun_ips:
			peer.host.socket_send(s[0], s[1], Stun.frage(Crypto.new().generate_random_bytes(12)))


func trennen(brett_bleibt := false) -> void:
	_lauf += 1
	_ruft = false
	treff.schliesse(brett_bleibt)
	_stun_ips = []
	laeuft = false
	sitze.clear()
	mein_nr = 0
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
	if not _platz_frei():
		return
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


## Steht ein Rechner beim Laden still, hält ENet die Leitung danach lange für träge und schickt Verlorenes erst nach
## vielen Sekunden noch einmal. Viele kurze Pings zeigen ihm in etwa einer Sekunde, wie schnell sie wirklich ist.
func _beruhige(dt: float) -> void:
	_ping_t -= dt
	if _ping_t > 0.0:
		return
	_ping_t = 0.03
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null:
		return
	for id: int in multiplayer.get_peers():
		if not gastgeber and id != 1:
			continue
		var p := enet.get_peer(id)
		if _traege(p):
			p.ping()


## So lange wartet ENet, bis es Verlorenes noch einmal schickt
func _traege(p: ENetPacketPeer) -> bool:
	return p.get_state() == ENetPacketPeer.STATE_CONNECTED and p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) + 4.0 * p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME_VARIANCE) > 600.0


## Nach dem Laden kurz warten, bis die Leitungen wieder richtig eingeschätzt sind. Ginge vorher etwas verloren, hinge das Duell.
func ruhig() -> void:
	await get_tree().create_timer(0.15).timeout
	await _warte(func() -> bool:
		var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		return enet == null or not Array(multiplayer.get_peers()).any(func(id: int) -> bool: return (gastgeber or id == 1) and _traege(enet.get_peer(id))), 2.0)


## Beim Laden einer Karte steht das Spiel einige Sekunden still und antwortet nicht. Das darf nicht als Abbruch gelten.
func geduld(an: bool) -> void:
	if an == _geduldig:
		return
	_geduldig = an
	for id in multiplayer.get_peers():
		_frist(id)


func _frist(id: int) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet and (gastgeber or id == 1) and id in multiplayer.get_peers():
		enet.get_peer(id).set_timeout(0, 30000 if _geduldig else 3000, 600000)  # Schluss ist nach sechs vergeblichen Versuchen. Die Höchstzeit ist lang, sonst fliegt raus, wem beim Laden ein einziges Paket verloren ging


func _peer_weg(id: int) -> void:
	var nr := _sitz_von(id) if gastgeber else -1
	if nr < 0:  # ein Abgewiesener. Verliert ein Gast den Gastgeber, meldet das server_disconnected
		return
	if groesse == 2:
		_abbruch_gleich(M_ABBRUCH)
		return
	sitze[nr] = {}
	if laeuft:
		_an_alle(&"_verlassen", nr, [])
		gegangen.emit(nr)
	else:
		_verteile()


## Von wem eine Nachricht wirklich kommt, -1 = ungültig. Dem Gastgeber sagt es die Leitung, nr ist dann egal.
func _von(nr := 0) -> int:
	if not laeuft:
		return -1
	var id := multiplayer.get_remote_sender_id()
	if gastgeber:
		return _sitz_von(id)
	return nr if id == 1 and nr >= 0 and nr < groesse and nr != mein_nr else -1


## Schickt eine Nachricht von Spieler nr an alle anderen Rechner. Gäste schicken sie dem Gastgeber, er reicht sie weiter.
func _an_alle(was: StringName, nr: int, werte: Array, ausser := 0) -> void:
	if not laeuft:
		return
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	for id: int in (_gaeste() if gastgeber else [1]):
		if id == ausser or enet == null or id not in multiplayer.get_peers():
			continue
		if enet.get_peer(id).get_state() == ENetPacketPeer.STATE_CONNECTED:  # gehen mehrere zugleich, stehen sie noch kurz in der Liste
			callv(&"rpc_id", [id, was, nr] + werte)


func _weiter(was: StringName, nr: int, werte: Array) -> void:
	if gastgeber and groesse > 2:
		_an_alle(was, nr, werte, multiplayer.get_remote_sender_id())


static func putze(n: String) -> String:
	var aus := ""
	for z in n.strip_edges():
		if aus.length() < 12 and (z.to_upper() != z.to_lower() or z.is_valid_int()):
			aus += z
	return aus if aus else "Spieler"


## Der Gast stellt sich vor. Name und Reihenfolge der Angaben bleiben, damit auch andere Fassungen eine Absage bekommen.
@rpc("any_peer", "call_remote", "reliable", 3)
func _hallo(fassung: int, name_: String, gestalt := "", farbe := "") -> void:
	var id := multiplayer.get_remote_sender_id()
	if not gastgeber or _sitz_von(id) >= 0:
		return
	var nein := M_VOLL if not _platz_frei() else (M_FASSUNG if fassung != FASSUNG else "")
	if nein:
		if nein == M_FASSUNG and fassung < 19:
			nein = nein.replace("Tribun", "tribut")  # bis 1.1.0 hieß das Spiel so, nur diesen Text zeigt es an
		_abgelehnt.rpc_id(id, nein)
		await get_tree().create_timer(0.5).timeout
		var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if enet and id in multiplayer.get_peers():
			enet.disconnect_peer(id)
		return
	for nr: int in ([1] if groesse == 2 else [2, 1, 3] if groesse == 4 else [2]):  # der Erste kommt ins Team des Gastgebers
		if sitze[nr].is_empty():
			sitze[nr] = {"name": _eigener_name(putze(name_)), "gestalt": gestalt.left(16), "farbe": farbe.left(16), "peer": id}  # unbekannte Figuren fängt Figur ab
			break
	if groesse != 4:  # mehr kommen nicht
		los()
	else:
		_verteile()


## Heißen zwei gleich, bekommt der Zweite eine Zahl, sonst weiß niemand, wer gemeint ist
func _eigener_name(n: String) -> String:
	var aus := n
	var i := 2
	while namen().has(aus):
		aus = n.left(11) + str(i)
		i += 1
	return aus


## Der Gastgeber teilt die Teams neu ein: Jeder Gast rückt einen Platz weiter.
func tausche() -> void:
	if gastgeber and groesse == 4 and not laeuft:
		var s := sitze[1]
		sitze[1] = sitze[2]
		sitze[2] = sitze[3]
		sitze[3] = s
		_verteile()


func _als_text() -> PackedStringArray:
	var w := PackedStringArray()
	for s in sitze:
		w.append_array([s.get("name", ""), s.get("gestalt", ""), s.get("farbe", "")])
	return w


func _verteile() -> void:
	for id: int in _gaeste():
		if id in multiplayer.get_peers():
			_lobby.rpc_id(id, _als_text(), _sitz_von(id))
	lobby_da.emit()


## Der Gastgeber startet. Freie Plätze übernehmen Bots.
func los() -> void:
	if not gastgeber or laeuft or sitze.is_empty():
		return
	for id: int in _gaeste():
		if id in multiplayer.get_peers():
			_los.rpc_id(id, _als_text(), _sitz_von(id))
	laeuft = true
	treff.schliesse()  # nicht mehr in der Liste
	verbunden.emit(_anderer())


func _anderer() -> String:
	return namen()[1 - mein_nr] if groesse == 2 else "2 gegen 2" if groesse == 4 else namen()[2 - mein_nr]


func _nimm_sitze(w: PackedStringArray, nr: int) -> bool:
	if gastgeber or laeuft or not w.size() in [6, 12, Belagerung.PLAETZE * 3] or nr < 1 or nr >= w.size() / 3 or w[nr * 3].is_empty():
		return false
	groesse = w.size() / 3
	mein_nr = nr
	sitze.clear()
	for i in groesse:
		sitze.append({} if w[i * 3].is_empty() else {"name": putze(w[i * 3]), "gestalt": w[i * 3 + 1], "farbe": w[i * 3 + 2]})
	return true


@rpc("authority", "call_remote", "reliable", 3)
func _lobby(w: PackedStringArray, nr: int) -> void:
	if _nimm_sitze(w, nr):
		lobby_da.emit()


## Gleicher Kanal wie _phase, damit der Start immer vor der ersten Phase ankommt.
@rpc("authority", "call_remote", "reliable", 3)
func _los(w: PackedStringArray, nr: int) -> void:
	if _nimm_sitze(w, nr):
		laeuft = true
		verbunden.emit(_anderer())


@rpc("authority", "call_remote", "reliable", 3)
func _verlassen(nr: int) -> void:
	if _von(nr) > 0 and mensch(nr):
		sitze[nr] = {}
		gegangen.emit(nr)


@rpc("authority", "call_remote", "reliable")
func _abgelehnt(grund: String) -> void:
	grund = grund.replace("tribut", "Tribun")
	_abbruch_gleich(grund if grund in [M_VOLL, M_FASSUNG] else M_KEINE)


# Senden. nr ist man selbst oder beim Gastgeber auch einer seiner Bots.

func sende_stand(nr: int, w: PackedFloat64Array) -> void:
	_an_alle(&"_stand", nr, [w])


func sende_schuss(nr: int, enden: Array) -> void:
	var orte := PackedVector3Array()
	var normalen := PackedVector3Array()
	var arten := PackedByteArray()
	for e: Array in enden:
		orte.append(e[0])
		normalen.append(e[1])
		arten.append(e[2])
	_an_alle(&"_schuss", nr, [orte, normalen, arten])


func sende_schlag(nr: int) -> void:
	_an_alle(&"_schlag", nr, [])


func sende_bruch(nr: int, runde: int, was: int) -> void:
	_an_alle(&"_bruch", nr, [runde, was])


func sende_wurf(g: Geschoss) -> void:
	_an_alle(&"_wurf", g.nr, [g.kennung, g.art, g.ort, g.tempo])


func sende_ende(g: Geschoss, was: int, normale: Vector3) -> void:
	_an_alle(&"_ende", g.nr, [g.kennung, was, g.ort, normale])


## Der Gast bittet den Gastgeber um seine tribut-Wahl
func sende_wahl(runde: int, reihe: int) -> void:
	_an_alle(&"_wahl", mein_nr, [runde, reihe])


## Nur an den Getroffenen. Er zieht sich selbst die Lebenspunkte ab.
func sende_schaden(von: int, an: int, runde: int, sch: float, art: int) -> void:
	if not gastgeber:
		_an_alle(&"_schaden", von, [an, runde, sch, art])
	elif laeuft and mensch(an) and sitze[an]["peer"] in multiplayer.get_peers():
		_schaden.rpc_id(sitze[an]["peer"], von, an, runde, sch, art)


func sende_tod(nr: int, runde: int, art := 0, von := -1) -> void:
	_an_alle(&"_tod", nr, [runde, art, von])


## Arena: Der Gast nennt dem Gastgeber seine Waffe
func sende_waffe(runde: int, waffe: int) -> void:
	_an_alle(&"_waffe", mein_nr, [runde, waffe])


## Kartenwahl: Der Gast nennt dem Gastgeber seine Karte
func sende_kartenstimme(karte: int) -> void:
	_an_alle(&"_kartenstimme", mein_nr, [karte])


## Der Gast hat die Karte dieser Runde fertig geladen
func sende_geladen(runde: int) -> void:
	_an_alle(&"_geladen", mein_nr, [runde])


func sende_werte(s: Spieler) -> void:
	_an_alle(&"_werte", s.nr, [PackedInt32Array([s.schuesse, s.treffer, s.koepfe, roundi(s.schaden)])])


func sende_phase(p: Dictionary) -> void:
	if gastgeber:
		_an_alle(&"_phase", 0, [p])


func sende_flagge(runde: int, stand: float, wer: int) -> void:
	if gastgeber:
		_an_alle(&"_flagge", 0, [runde, stand, wer])


## Zu viert nur an den Mitspieler, zu zweit sieht es auch der Gegner
func sende_zeichen(nr: int, runde: int, ort: Vector3) -> void:
	if not gastgeber:
		_an_alle(&"_zeichen", nr, [runde, ort])
		return
	for i in sitze.size():
		var id: int = sitze[i].get("peer", 0)
		if laeuft and i != nr and id > 1 and (groesse == 2 or i % 2 == nr % 2) and id in multiplayer.get_peers():
			_zeichen.rpc_id(id, nr, runde, ort)


func sende_dazu(nr: int, runde: int, ort: Vector3, rest: int) -> void:
	if gastgeber:
		_an_alle(&"_dazu", nr, [runde, ort, rest])


func sende_revanche() -> void:
	_an_alle(&"_revanche", mein_nr, [])


# Empfangen: alles prüfen, bevor es ins Spiel kommt und an andere weitergeht

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _stand(nr: int, w: PackedFloat64Array) -> void:
	nr = _von(nr)
	if nr < 0 or w.size() != WERTE:
		return
	for v in w:
		if not is_finite(v) or absf(v) > 1e7:
			return
	_weiter(&"_stand", nr, [w])
	stand_da.emit(nr, w)


@rpc("any_peer", "call_remote", "unreliable", 2)
func _schuss(nr: int, orte: PackedVector3Array, normalen: PackedVector3Array, arten: PackedByteArray) -> void:
	nr = _von(nr)
	if nr < 0 or orte.size() > Werte.MEISTE_KUGELN or orte.size() != normalen.size() or orte.size() != arten.size():
		return
	var enden := []
	for i in orte.size():
		if not _ort_gut(orte[i]) or not normalen[i].is_finite() or arten[i] > 3:
			return
		enden.append([orte[i], normalen[i].limit_length(1.0), int(arten[i])])
	_weiter(&"_schuss", nr, [orte, normalen, arten])
	schuss_da.emit(nr, enden)


var _schlag_zeit := {}


@rpc("any_peer", "call_remote", "unreliable", 2)
func _schlag(nr: int) -> void:
	nr = _von(nr)
	var jetzt := Time.get_ticks_msec()
	if nr >= 0 and jetzt - _schlag_zeit.get(nr, -1000) > 400:  # öfter kann niemand schlagen
		_schlag_zeit[nr] = jetzt
		_weiter(&"_schlag", nr, [])
		schlag_da.emit(nr)


static func _ort_gut(p: Vector3) -> bool:
	return p.is_finite() and p.length() < 200.0


@rpc("any_peer", "call_remote", "reliable", 3)
func _wurf(nr: int, kennung: int, art: int, ort: Vector3, tempo: Vector3) -> void:
	nr = _von(nr)
	if nr >= 0 and Werte.FLUG.has(art) and _ort_gut(ort) and tempo.is_finite():
		_weiter(&"_wurf", nr, [kennung, art, ort, tempo])
		wurf_da.emit(nr, kennung, art, ort, tempo)


@rpc("any_peer", "call_remote", "reliable", 3)
func _ende(nr: int, kennung: int, was: int, ort: Vector3, normale: Vector3) -> void:
	nr = _von(nr)
	if nr >= 0 and was >= 0 and was <= Geschoss.NEBEL and _ort_gut(ort) and normale.is_finite():
		_weiter(&"_ende", nr, [kennung, was, ort, normale])
		ende_da.emit(nr, kennung, was, ort, normale.normalized() if normale.length() > 0.01 else Vector3.UP)


@rpc("any_peer", "call_remote", "reliable", 3)
func _wahl(_nr: int, runde: int, reihe: int) -> void:
	if gastgeber and _von() >= 0 and reihe >= 0 and reihe < 3:
		wahl_da.emit(_von(), runde, reihe)


@rpc("any_peer", "call_remote", "reliable", 3)
func _schaden(von: int, an: int, runde: int, sch: float, art: int) -> void:
	von = _von(von)
	if von < 0 or an < 0 or an >= groesse or an % 2 == von % 2 or art < 0 or art > 2 or not is_finite(sch) or sch <= 0.0 or sch > 210.0:
		return
	# Mehr Treffer pro Sekunde, als die Waffe schießen kann, zählen nicht. Zu viert kann eine Explosion zwei auf einmal treffen
	var jetzt := Time.get_ticks_msec()
	var fenster: Array = _schaden_fenster.get_or_add(von, [])
	while fenster and jetzt - fenster[0] > 2000:
		fenster.pop_front()
	if fenster.size() >= 28:
		return
	fenster.append(jetzt)
	if gastgeber and an != 0 and mensch(an):
		sende_schaden(von, an, runde, sch, art)
	elif gastgeber or an == mein_nr:
		schaden_da.emit(von, an, runde, sch, art)


@rpc("any_peer", "call_remote", "reliable", 3)
func _tod(nr: int, runde: int, art: int, von: int) -> void:
	nr = _von(nr)
	if nr >= 0 and art >= 0 and art <= 2 and von >= -1 and von < groesse:
		_weiter(&"_tod", nr, [runde, art, von])
		tod_da.emit(nr, runde, art, von)


@rpc("any_peer", "call_remote", "reliable", 3)
func _waffe(_nr: int, runde: int, waffe: int) -> void:
	if gastgeber and _von() >= 0:
		waffe_da.emit(_von(), runde, waffe)


@rpc("any_peer", "call_remote", "reliable", 3)
func _kartenstimme(_nr: int, karte: int) -> void:
	if gastgeber and _von() >= 0:
		kartenstimme_da.emit(_von(), karte)


@rpc("any_peer", "call_remote", "reliable", 3)
func _geladen(_nr: int, runde: int) -> void:
	if gastgeber and _von() >= 0:
		geladen_da.emit(_von(), runde)


@rpc("any_peer", "call_remote", "reliable", 3)
func _werte(nr: int, w: PackedInt32Array) -> void:
	nr = _von(nr)
	if nr >= 0 and w.size() == 4:
		for i in 4:
			w[i] = clampi(w[i], 0, 999999)
		_weiter(&"_werte", nr, [w])
		werte_da.emit(nr, w)


@rpc("authority", "call_remote", "reliable", 3)
func _phase(_nr: int, p: Dictionary) -> void:
	if laeuft and not gastgeber and Duell.nachricht_gut(p):
		phase_da.emit(p)


@rpc("authority", "call_remote", "reliable", 3)
func _flagge(_nr: int, runde: int, stand: float, wer: int) -> void:
	if laeuft and not gastgeber and is_finite(stand) and absf(stand) <= 1.0 and wer >= Duell.NIEMAND and wer <= Duell.BEIDE:
		flagge_da.emit(runde, stand, wer)


## Im selben Kanal wie _tod und _phase, damit die Reihenfolge stimmt
@rpc("authority", "call_remote", "reliable", 3)
func _dazu(nr: int, runde: int, ort: Vector3, rest: int) -> void:
	if laeuft and not gastgeber and groesse == Belagerung.PLAETZE and nr % 2 == 1 and nr > 0 and nr < groesse and _ort_gut(ort) and rest >= 0 and rest < 100:
		dazu_da.emit(nr, runde, ort, rest)


var _zeichen_zeit := {}


@rpc("any_peer", "call_remote", "reliable", 3)
func _zeichen(nr: int, runde: int, ort: Vector3) -> void:
	nr = _von(nr)
	var jetzt := Time.get_ticks_msec()
	if nr < 0 or not _ort_gut(ort) or jetzt - _zeichen_zeit.get(nr, -1000) < Werte.ZEICHEN_PAUSE * 500.0:  # öfter kann niemand, die Leitung darf etwas schwanken
		return
	_zeichen_zeit[nr] = jetzt
	if gastgeber and groesse > 2:
		sende_zeichen(nr, runde, ort)
	if groesse == 2 or nr % 2 == mein_nr % 2:
		zeichen_da.emit(nr, runde, ort)


@rpc("any_peer", "call_remote", "reliable", 3)
func _revanche(nr: int) -> void:
	nr = _von(nr)
	if nr >= 0:
		_weiter(&"_revanche", nr, [])
		revanche_da.emit(nr)


@rpc("any_peer", "call_remote", "reliable", 3)
func _bruch(nr: int, runde: int, was: int) -> void:
	nr = _von(nr)
	if nr >= 0 and was >= 0 and was < 64:
		_weiter(&"_bruch", nr, [runde, was])
		bruch_da.emit(runde, was)
