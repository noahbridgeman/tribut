class_name Grundriss
extends Control
## Kleiner Plan einer Karte aus ihren Kästen: je höher, desto kräftiger.

var _k: Karte
var _farbe: Color


func _init(id: String, farbe := Stil.KNOCHEN) -> void:
	_k = Karte.lade(id)
	_farbe = farbe
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var g := minf(size.x / (_k.halb_x * 2.0), size.y / (_k.halb_z * 2.0))
	var m := size / 2.0
	draw_rect(Rect2(m - Vector2(_k.halb_x, _k.halb_z) * g, Vector2(_k.halb_x, _k.halb_z) * 2.0 * g), Color(_farbe, 0.55), false, 1.5)
	for i in _k.fest:
		if _k.arten[i] == "luft" or _k.von[i].y > 2.0:
			continue
		var a := _k.kern_von[i]
		var b := _k.kern_bis[i]
		var p := (a + b) * 0.5
		var ecken := PackedVector2Array()
		for q: Vector2 in [Vector2(a.x, a.z), Vector2(b.x, a.z), Vector2(b.x, b.z), Vector2(a.x, b.z)]:
			var o := (q - Vector2(p.x, p.z)).rotated(-_k.winkel[i]) + Vector2(p.x, p.z)
			ecken.append(m + o.clamp(-Vector2(_k.halb_x, _k.halb_z), Vector2(_k.halb_x, _k.halb_z)) * g)
		var flaeche := absf((ecken[2] - ecken[0]).cross(ecken[3] - ecken[1])) * 0.5
		if flaeche > 0.05:
			draw_colored_polygon(ecken, Color(_farbe, lerpf(0.25, 0.95, clampf(b.y / 3.0, 0.0, 1.0))))
