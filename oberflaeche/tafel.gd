class_name Tafel
extends PanelContainer
## Die Tafel hinter jedem Menü: Stil.wand mit weichem Schatten. Schlicht ist sie nur eine dunkle, durchscheinende Fläche.


var _schatten := StyleBoxFlat.new()
var _schlicht := false


func _init(breite: float, schlicht := false) -> void:
	_schlicht = schlicht
	_schatten.bg_color = Stil.WAND
	_schatten.shadow_color = Color(0.06, 0.03, 0.02, 0.4)
	_schatten.shadow_size = 34
	_schatten.shadow_offset = Vector2(0, 8)
	custom_minimum_size.x = breite
	var s := StyleBoxEmpty.new()
	s.content_margin_left = 26 if schlicht else 30
	s.content_margin_right = s.content_margin_left
	s.content_margin_top = 26
	s.content_margin_bottom = 30
	add_theme_stylebox_override("panel", s)
	resized.connect(queue_redraw)


func _draw() -> void:
	if _schlicht:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Stil.TINTE, 0.82))
		return
	draw_style_box(_schatten, Rect2(Vector2.ZERO, size))
	Stil.wand(self, Rect2(Vector2.ZERO, size))
