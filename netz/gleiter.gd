class_name Gleiter
extends RefCounted
## Zeigt den Gegner leicht verzögert und gleitend, auch wenn Pakete ungleichmäßig ankommen.

const VERZUG := 0.1
const HOECHSTENS := 0.12  # so lange wird bei Lücken weitergerechnet

var _puffer: Array[PackedFloat64Array] = []
var _versatz := INF  # kleinster beobachteter Abstand zwischen eigener Uhr und der des Senders


func leere() -> void:
	_puffer.clear()
	_versatz = INF


## w: [Senderzeit, x, y, z, vx, vy, vz, yaw, pitch, ducken, anlegen, leben, flaggen, runde, Haken x, y, z]
func dazu(w: PackedFloat64Array, jetzt: float) -> void:
	if _puffer and w[0] <= _puffer[-1][0]:
		return
	var v := jetzt - w[0]
	_versatz = v if _versatz == INF or absf(v - _versatz) > 2.0 else minf(v, _versatz + 0.0002)
	_puffer.append(w)
	if _puffer.size() > 40:
		_puffer.pop_front()


func leer() -> bool:
	return _puffer.is_empty()


func lies(jetzt: float) -> PackedFloat64Array:
	var t := jetzt - _versatz - VERZUG
	while _puffer.size() > 2 and _puffer[1][0] <= t:
		_puffer.pop_front()
	var a := _puffer[0]
	if _puffer.size() == 1 or t <= a[0]:
		return a
	var b := _puffer[1]
	if t > b[0]:  # Lücke: kurz mit der letzten Geschwindigkeit weiter
		var c := b.duplicate()
		var d := minf(t - b[0], HOECHSTENS)
		for i in range(1, 4):
			c[i] += b[i + 3] * d
		c[2] = maxf(c[2], 0.0)
		return c
	if a[13] != b[13] or Vector3(b[1] - a[1], b[2] - a[2], b[3] - a[3]).length() > 3.0:
		return b  # neue Runde: springen statt gleiten
	var f := (t - a[0]) / (b[0] - a[0])
	var e := b.duplicate()
	for i in range(1, 11):
		e[i] = lerp_angle(a[i], b[i], f) if i == 7 else lerpf(a[i], b[i], f)
	return e
