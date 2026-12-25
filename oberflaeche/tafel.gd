class_name Tafel
extends PanelContainer
## Die Tafel hinter jedem Menü: Stil.wand mit weichem Schatten


var _schatten := StyleBoxFlat.new()


func _init(breite: float) -> void:
	_schatten.bg_color = Stil.WAND
	_schatten.shadow_color = Color(0.06, 0.03, 0.02, 0.4)
	_schatten.shadow_size = 34
	_schatten.shadow_offset = Vector2(0, 8)
	custom_minimum_size.x = breite
	var s := StyleBoxEmpty.new()
	s.content_margin_left = 30
	s.content_margin_right = 30
	s.content_margin_top = Stil.FRIES + 14
	s.content_margin_bottom = Stil.FRIES + 18
	add_theme_stylebox_override("panel", s)
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_style_box(_schatten, Rect2(Vector2.ZERO, size))
	Stil.wand(self, Rect2(Vector2.ZERO, size))
