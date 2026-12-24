class_name Brett
extends Node
## Schlanker Zugang zu einem öffentlichen Nachrichtenbrett (MQTT 3.1.1 über TLS), ohne Konto.
## Was dort steht, können alle lesen. Darum kommen hier nie Adressen im Klartext vorbei, siehe Treffpunkt.

signal bereit
signal nachricht(thema: String, inhalt: PackedByteArray)

const PORT := 8883
const MAX_PAKET := 4096
const MAX_JE_SEKUNDE := 80  # mehr Nachrichten verfallen, damit niemand das Spiel ausbremst
const PING := 25.0

enum { AUS, SUCHT, TCP, TLS, GRUSS, OFFEN }

var adresse := ""
var zustand := AUS
var _themen: Array[String] = []
var _frage := -1
var _tcp: StreamPeerTCP
var _tls: StreamPeerTLS
var _puffer := PackedByteArray()
var _seit := 0.0
var _ping := 0.0
var _still := 0.0
var _nr := 0
var _fenster := 0.0
var _im_fenster := 0


func _init(a := "") -> void:
	adresse = a


## Verbindet und hört die Themen ab. Bricht die Verbindung, versucht es sie nach fünf Sekunden neu.
func starte(themen: Array[String]) -> void:
	schliesse()
	_themen = themen
	_los()


## Hört andere Themen ab und benutzt eine offene Verbindung weiter.
func wechsle(themen: Array[String]) -> void:
	if zustand != OFFEN:
		starte(themen)
		return
	var weg := PackedByteArray()
	for t in _themen:
		weg += _text(t)
	_themen = themen
	_paket(0xA2, _naechste_nr() + weg)
	if zustand == OFFEN:
		_seit = 0.0
		zustand = GRUSS
		_abonniere()


func _naechste_nr() -> PackedByteArray:
	_nr = _nr % 65000 + 1
	return PackedByteArray([_nr >> 8, _nr & 255])


func _abonniere() -> void:
	var wunsch := PackedByteArray()
	for t in _themen:
		wunsch += _text(t) + PackedByteArray([0])
	_paket(0x82, _naechste_nr() + wunsch)


func _los() -> void:
	_puffer.clear()
	_seit = 0.0
	_frage = IP.resolve_hostname_queue_item(adresse, IP.TYPE_IPV4)
	zustand = SUCHT if _frage != IP.RESOLVER_INVALID_ID else AUS


func offen() -> bool:
	return zustand == OFFEN


func schliesse() -> void:
	if zustand == OFFEN:
		_tls.put_data(PackedByteArray([0xE0, 0]))
	_themen = []
	_weg()


func _weg() -> void:
	if _frage >= 0:
		IP.erase_resolve_item(_frage)
		_frage = -1
	if _tls:
		_tls.disconnect_from_stream()
	if _tcp:
		_tcp.disconnect_from_host()
	_tls = null
	_tcp = null
	_seit = 0.0
	zustand = AUS


func sende(thema: String, inhalt: PackedByteArray) -> void:
	if zustand == OFFEN:
		_paket(0x30, _text(thema) + inhalt)


static func _text(t: String) -> PackedByteArray:
	var b := t.to_utf8_buffer()
	return PackedByteArray([b.size() >> 8, b.size() & 255]) + b


func _paket(kopf: int, b: PackedByteArray) -> void:
	var aus := PackedByteArray([kopf])
	var n := b.size()
	while true:
		aus.append((n & 127) | (128 if n > 127 else 0))
		n >>= 7
		if n == 0:
			break
	if _tls.put_data(aus + b) != OK:
		_weg()


func _process(dt: float) -> void:
	_seit += dt
	if zustand == AUS:
		if _themen and _seit > 5.0:
			_los()
		return
	if zustand != OFFEN and _seit > 10.0:
		_weg()
		return
	match zustand:
		SUCHT:
			var s := IP.get_resolve_item_status(_frage)
			if s == IP.RESOLVER_STATUS_WAITING:
				return
			var ip := IP.get_resolve_item_address(_frage) if s == IP.RESOLVER_STATUS_DONE else ""
			IP.erase_resolve_item(_frage)
			_frage = -1
			_tcp = StreamPeerTCP.new()
			if ip.is_empty() or _tcp.connect_to_host(ip, PORT) != OK:
				_weg()
			else:
				zustand = TCP
		TCP:
			_tcp.poll()
			if _tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED:
				_tcp.set_no_delay(true)
				_tls = StreamPeerTLS.new()
				if _tls.connect_to_stream(_tcp, adresse, TLSOptions.client()) == OK:
					zustand = TLS
				else:
					_weg()
			elif _tcp.get_status() != StreamPeerTCP.STATUS_CONNECTING:
				_weg()
		TLS:
			_tls.poll()
			if _tls.get_status() == StreamPeerTLS.STATUS_CONNECTED:
				var id := "tribut" + Crypto.new().generate_random_bytes(8).hex_encode()
				_paket(0x10, _text("MQTT") + PackedByteArray([4, 2, 0, 60]) + _text(id))
				if _tls:
					zustand = GRUSS
			elif _tls.get_status() != StreamPeerTLS.STATUS_HANDSHAKING:
				_weg()
		GRUSS, OFFEN:
			_hoere(dt)


func _hoere(dt: float) -> void:
	_tls.poll()
	if _tls.get_status() != StreamPeerTLS.STATUS_CONNECTED:
		_weg()
		return
	_ping += dt
	_still += dt
	_fenster += dt
	if _fenster > 1.0:
		_fenster = 0.0
		_im_fenster = 0
	if zustand == OFFEN and _ping > PING:
		_ping = 0.0
		_paket(0xC0, PackedByteArray())
		if _tls == null:
			return
	if _still > PING * 2.5:
		_weg()
		return
	var n := mini(_tls.get_available_bytes(), 65536)
	if n > 0:
		_still = 0.0
		_puffer.append_array(_tls.get_data(n)[1])
	var ab := 0
	while _tls and _puffer.size() - ab >= 2:
		var laenge := 0
		var i := 1
		var fertig := false
		while i <= 4 and ab + i < _puffer.size():
			laenge |= (_puffer[ab + i] & 127) << (7 * (i - 1))
			i += 1
			if _puffer[ab + i - 1] < 128:
				fertig = true
				break
		if not fertig:
			if i > 4:
				_weg()
				return
			break
		if laenge > MAX_PAKET:
			_weg()
			return
		if _puffer.size() - ab < i + laenge:
			break
		_lies(_puffer[ab], _puffer.slice(ab + i, ab + i + laenge))
		ab += i + laenge
	if ab > 0 and not _puffer.is_empty():
		_puffer = _puffer.slice(ab)


func _lies(kopf: int, b: PackedByteArray) -> void:
	match kopf >> 4:
		2:
			if b.size() < 2 or b[1] != 0:
				_weg()
				return
			_abonniere()
		9:
			zustand = OFFEN
			_ping = 0.0
			bereit.emit()
		3:
			_im_fenster += 1
			if _im_fenster > MAX_JE_SEKUNDE or b.size() < 2 or kopf & 6:
				return
			var n := b[0] << 8 | b[1]
			if n > 128 or b.size() < 2 + n:
				return
			for z in b.slice(2, 2 + n):
				if z < 32 or z > 126:
					return
			nachricht.emit(b.slice(2, 2 + n).get_string_from_ascii(), b.slice(2 + n))
