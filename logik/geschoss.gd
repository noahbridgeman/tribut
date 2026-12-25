class_name Geschoss
extends RefCounted
## Fliegendes Messer, Bolzen, Rakete, Granate, Rauch oder Bratpfanne. Messer, Bolzen und Pfanne bleiben stecken und lassen sich aufheben.

enum { STECKT, FLEISCH, KNALL, WEG, NEBEL }

var kennung := 0
var nr := 0  # wer es abgeschossen hat
var art := Werte.BOLZEN
var ort := Vector3.ZERO
var tempo := Vector3.ZERO
var t := 0.0
var steckt := false
var matt := false  # abgeprallt: verletzt niemanden mehr
var mit := 0.0  # steckt oder liegt auf etwas, das so schnell entlang x fährt
## true: gehört dem anderen Rechner
var fern := false
