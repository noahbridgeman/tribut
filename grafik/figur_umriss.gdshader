shader_type spatial;
render_mode unshaded, shadows_disabled;
stencil_mode read, compare_not_equal, 3;
// Linie um die ganze Figur, nur außen: dunkel, im gezeichneten Look leuchtend in Spielerfarbe und auf jede Entfernung gleich breit
#include "res://grafik/guete.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.14, 0.11, 0.09);
uniform vec3 spieler : source_color = vec3(0.9, 0.4, 0.2);
uniform float dicke = 0.006;

void vertex() {
#if LOOK == 1
	float weit = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * clamp(weit * 0.0042, 0.008, 0.09);
#else
	VERTEX += NORMAL * dicke;
#endif
}

void fragment() {
#if LOOK == 1
	ALBEDO = spieler * 1.5 + 0.06;
#else
	ALBEDO = farbe;
#endif
	ALPHA = 1.0; // nur durchsichtige Stoffe dürfen die Schablone lesen
}
