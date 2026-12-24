class_name Grundriss
extends Control
## Kleiner Plan einer Karte aus ihren Kästen: je höher, desto dunkler.

var _k: Karte


func _init(id: String) -> void:
	_k = Karte.lade(id)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var g := minf(size.x / (_k.halb_x * 2.0), size.y / (_k.halb_z * 2.0))
	var m := size / 2.0
	draw_rect(Rect2(m - Vector2(_k.halb_x, _k.halb_z) * g, Vector2(_k.halb_x, _k.halb_z) * 2.0 * g), Color("dccaa8") if not _k.toedlich else Color("8fbcc4"))
	for i in _k.fest:
		if _k.arten[i] == "luft" or _k.von[i].y > 2.0:
			continue
		var a := Vector2(maxf(_k.von[i].x, -_k.halb_x), maxf(_k.von[i].z, -_k.halb_z))
		var b := Vector2(minf(_k.bis[i].x, _k.halb_x), minf(_k.bis[i].z, _k.halb_z))
		if b.x > a.x and b.y > a.y:
			draw_rect(Rect2(m + a * g, (b - a) * g), Color("c0a780").lerp(Color("5c4634"), clampf(_k.bis[i].y / 3.2, 0.0, 1.0)))
