shader_type spatial;
render_mode unshaded, shadows_disabled;
stencil_mode read, compare_not_equal, 3;
// Dunkle Linie um die ganze Figur, nur außen
uniform vec3 farbe : source_color = vec3(0.14, 0.11, 0.09);
uniform float dicke = 0.006;

void vertex() {
	VERTEX += NORMAL * dicke;
}

void fragment() {
	ALBEDO = farbe;
	ALPHA = 1.0; // nur durchsichtige Stoffe dürfen die Schablone lesen
}
