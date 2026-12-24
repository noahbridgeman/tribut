class_name Stun
extends RefCounted
## Fragt öffentliche Dienste, unter welcher Adresse dieser Rechner von außen zu sehen ist (RFC 5389).

const DIENSTE := [["stun.l.google.com", 19302], ["stun.cloudflare.com", 3478]]
const KENNUNG := 0x2112A442


static func frage(nr: PackedByteArray) -> PackedByteArray:
	return PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42]) + nr


## [Adresse, Port] oder leer, wenn die Antwort nicht passt
static func lies(b: PackedByteArray, nr: PackedByteArray) -> Array:
	if b.size() < 20 or b[0] != 1 or b[1] != 1 or b.slice(8, 20) != nr:
		return []
	var i := 20
	while i + 4 <= b.size():
		var art := b[i] << 8 | b[i + 1]
		var n := b[i + 2] << 8 | b[i + 3]
		if i + 4 + n > b.size():
			return []
		if art == 0x20 and n >= 8:
			var port := (b[i + 6] << 8 | b[i + 7]) ^ (KENNUNG >> 16)
			if b[i + 5] == 1:
				return ["%d.%d.%d.%d" % [b[i + 8] ^ 0x21, b[i + 9] ^ 0x12, b[i + 10] ^ 0xA4, b[i + 11] ^ 0x42], port]
			if b[i + 5] == 2 and n >= 20:
				var teile: Array[String] = []
				for k in range(0, 16, 2):
					teile.append("%x" % ((b[i + 8 + k] ^ b[4 + k]) << 8 | (b[i + 9 + k] ^ b[5 + k])))
				return [":".join(teile), port]
		i += 4 + n + (4 - n % 4) % 4
	return []
