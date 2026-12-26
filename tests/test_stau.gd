extends SceneTree
## Schickt Spielstände durch eine nachgestellte schlechte Leitung und misst, wie der Gegner aussieht.
## Aufruf: Godot --headless --path . -s tests/test_stau.gd
## Beide Seiten laufen im selben Programm, dazwischen steht eine Leitung mit Verzug, Schwankung und Hängern.

const DAUER := 25.0
const TEMPO := 6.0

## Name, Verzug und Schwankung in s, Verlust, Abstand und Länge der Hänger in s
const LEITUNGEN := [
	["ruhig", 0.003, 0.002, 0.0, 0.0, 0.0],
	["WLAN mit Hängern", 0.004, 0.02, 0.01, 1.7, 0.18],
	["lange Hänger", 0.004, 0.01, 0.0, 4.0, 0.7],
	["Internet unruhig", 0.03, 0.05, 0.02, 2.3, 0.25],
	["zeitweise voll", 0.003, 0.004, 0.0, 0.0, 0.0, 0.08],
]


class Leitung:
	var ein := PacketPeerUDP.new()  # Seite zum Gast
	var aus := PacketPeerUDP.new()  # Seite zum Gastgeber
	var art: Array
	var los: Array = []
	var wuerfel := RandomNumberGenerator.new()
	var hin := 0.0
	var her := 0.0
	var t0 := Time.get_ticks_usec() / 1e6

	func _init(a: Array, port: int, ziel: int) -> void:
		art = a
		wuerfel.seed = 7
		ein.bind(port, "127.0.0.1")
		aus.bind(0, "127.0.0.1")
		aus.set_dest_address("127.0.0.1", ziel)

	func lauf(t: float) -> void:
		for r in 2:
			var von: PacketPeerUDP = [ein, aus][r]
			while von.get_available_packet_count() > 0:
				var b := von.get_packet()
				if r == 0:
					ein.set_dest_address(ein.get_packet_ip(), ein.get_packet_port())
				if wuerfel.randf() < art[3]:
					continue
				var an := t + float(art[1]) + wuerfel.randf() * float(art[2])
				if art.size() > 6 and fmod(t - t0, 60.0) > 5.0:  # jemand lädt etwas herunter
					an += float(art[6])
				if art[4] > 0.0 and fmod(t, art[4]) < art[5]:  # Funkloch: alles kommt danach auf einmal
					an += float(art[5]) - fmod(t, art[4])
				an = maxf(an, hin if r == 0 else her)  # Reihenfolge bleibt
				if r == 0:
					hin = an
				else:
					her = an
				los.append([an, r, b])
		var rest := []
		for l: Array in los:
			if l[0] <= t:
				([aus, ein][l[1]] as PacketPeerUDP).put_packet(l[2])
			else:
				rest.append(l)
		los = rest


static func ort(t: float) -> float:
	return pingpong(t * TEMPO, 8.0)


var _port := 27990
var _offen := 0
var _gut := true


func _initialize() -> void:
	Engine.max_fps = 240
	for l: Array in LEITUNGEN:  # alle gleichzeitig
		_probe(l)
	while _offen > 0:
		await process_frame
	print("OK" if _gut else "FEHLER")
	quit(0 if _gut else 1)


func _probe(l: Array) -> void:
	_offen += 1
	_port += 1
	var port := _port
	var wirt := ENetConnection.new()
	wirt.create_host_bound("127.0.0.1", 0, 1, 4)
	var leitung := Leitung.new(l, port, wirt.get_local_port())
	var gast := ENetConnection.new()
	gast.create_host(1, 4)
	var p := gast.connect_to_host("127.0.0.1", port, 4)
	var gleiter := Gleiter.new()
	var start := Time.get_ticks_usec() / 1e6
	var senden := 0.0
	var fest_t := 0.0
	var bereit := false
	var gesendet := 0
	var da := 0
	var drossel := 32.0
	var war := INF
	var war_t := 0.0
	var sprung := 0.0
	var spruenge := 0
	var steht := 0.0
	var stand := 0.0
	var falsch := 0.0  # Zeit, in der ein eingefrorener Gegner noch getroffen werden konnte
	var summe := 0.0
	var zahl := 0
	var takt := 0.0
	while true:
		await process_frame
		var t := Time.get_ticks_usec() / 1e6
		if t - start > DAUER:
			break
		leitung.lauf(t)
		if t < takt:
			continue
		takt = maxf(takt + 1.0 / 60.0, t - 0.02)
		while true:
			var e := gast.service()
			if e[0] <= 0:
				break
			if e[0] == ENetConnection.EVENT_CONNECT:
				bereit = true
				p.throttle_configure(5000, 2, 0)  # wie in netz.gd
		while true:
			var e := wirt.service()
			if e[0] <= 0:
				break
			if e[0] == ENetConnection.EVENT_RECEIVE and e[3] == 1:
				var w: PackedFloat64Array = bytes_to_var((e[1] as ENetPacketPeer).get_packet())
				da += 1
				gleiter.dazu(w, t)
			elif e[0] == ENetConnection.EVENT_RECEIVE:
				(e[1] as ENetPacketPeer).get_packet()
		if not bereit:
			continue
		if t > senden:
			senden = t + 0.012
			gesendet += 1
			var v := TEMPO if fmod(t * TEMPO, 16.0) < 8.0 else -TEMPO
			p.send(1, var_to_bytes(PackedFloat64Array([t, ort(t), 0, 0, v, 0, 0, 0, 0, 0, 0, 100, 0, 1, 0, 0, 0])), 0)
		if t > fest_t:  # Treffer und anderes, das sicher ankommen muss
			fest_t = t + 0.2
			p.send(3, "x".to_ascii_buffer(), ENetPacketPeer.FLAG_RELIABLE)
		drossel = minf(drossel, p.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE))
		if gleiter.leer() or t - start < 3.0:
			continue
		var x: float = gleiter.lies(t)[1]
		if war != INF:
			var weg := absf(x - war)
			var mehr := weg - TEMPO * (t - war_t)
			sprung = maxf(sprung, mehr)
			spruenge += int(mehr > 0.3)
			stand = stand + t - war_t if weg < 0.001 else 0.0
			steht = maxf(steht, stand)
			if stand > 0.0 and not gleiter.stockt(t):
				falsch += t - war_t
		war = x
		war_t = t
		var nah := INF
		for i in 60:  # wie alt ist das Gezeigte
			if absf(ort(t - i * 0.01) - x) < 0.07:
				nah = i * 0.01
				break
		if nah != INF:
			summe += nah
			zahl += 1
	print("%-18s Stände %d von %d, Drossel bis %d/32, Sprünge %d, größter %.2f m, stand längstens %.2f s, treffbar eingefroren %.2f s, im Mittel %.0f ms alt" % [l[0], da, gesendet, drossel, spruenge, sprung, steht, falsch, summe / maxi(1, zahl) * 1000.0])
	# Lange Hänger lassen sich nicht verbergen, dann darf nur nichts mehr treffen
	if da < 100 or drossel < 32.0 or falsch > 0.15 or (l[5] < 0.3 and spruenge > 0) or (l[0] == "ruhig" and summe / zahl > 0.11):
		_gut = false
		print("  schlecht: ", l[0])
	_offen -= 1
	gast.destroy()
	wirt.destroy()
