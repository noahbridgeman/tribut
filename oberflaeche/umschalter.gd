class_name Umschalter
extends RefCounted
## Eine Taste, die man hält oder mit jedem Druck an- und ausschaltet.

var an := false
var _alt := false


## Einmal je Bild: Ist die Taste gerade unten? Zurück kommt, ob die Aktion läuft.
func nimm(unten: bool, umschalten: bool) -> bool:
	if not umschalten:
		an = unten
	elif unten and not _alt:
		an = not an
	_alt = unten
	return an


func aus() -> void:
	an = false
