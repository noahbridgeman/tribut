class_name Flaeche
extends Control
## Trägt Menüs und Anzeige. Sie sind für 1280 × 720 gezeichnet und werden hier auf jede Bildgröße gebracht.


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_passe_an)
	_passe_an()


func _passe_an() -> void:
	var platz := get_viewport().get_visible_rect().size
	var k := minf(platz.x / Schaerfe.LAYOUT.x, platz.y / Schaerfe.LAYOUT.y)
	if k <= 0.0:
		return
	scale = Vector2(k, k)
	size = platz / k
	# Schrift in der Größe rastern, in der sie erscheint
	get_viewport().oversampling_override = k if get_window().content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT else 0.0
