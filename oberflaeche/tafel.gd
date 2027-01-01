class_name Tafel
extends PanelContainer
## Dunkle, durchscheinende Fläche für alles, was über dem laufenden Bild liegt. Die Menüs selbst stehen auf der Stele.


func _init(breite: float, rand := 26.0) -> void:
	custom_minimum_size.x = breite
	var s := StyleBoxFlat.new()
	s.bg_color = Color(Stil.TINTE, 0.8)
	s.set_content_margin_all(rand)
	add_theme_stylebox_override("panel", s)
