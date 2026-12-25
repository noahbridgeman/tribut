// Blattwerk aus Karten mit gemalten Büscheln (grafik/stoffe/blaetter.webp). Die Normalen zeigen vom Kern der Krone weg,
// so wirkt die Krone rund. UV2.x: Schwingen im Wind.
#define OHNE_SCHRAFFUR
#include "res://grafik/licht.gdshaderinc"

uniform sampler2D bild : repeat_disable, filter_linear_mipmap;
uniform float wind = 1.0;

varying vec3 wn;
varying vec4 licht; // je Ecke statt je Punkt, das reicht bei Blättern

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = sin(TIME * 1.1 + w.x * 0.35 + w.z * 0.27) + 0.45 * sin(TIME * 2.7 + w.x * 1.9 + w.y * 1.3);
	float b = sin(TIME * 4.3 + w.x * 3.1 + w.z * 4.7 + w.y * 2.0);
	VERTEX += vec3(a * 0.05 + b * 0.012, b * 0.01, a * 0.032) * UV2.x * wind;
	welt = w;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	licht = raumlicht(welt, vec3(0.0), wn);
}

void fragment() {
	vec4 b = texture(bild, UV);
	vec2 px = max(abs(dFdx(UV)), abs(dFdy(UV))) * vec2(2048.0, 1024.0);
	float weit = max(0.0, log2(max(max(px.x, px.y), 1e-4))); // kleine Bildstufen werden sonst zu dünn
	ALPHA = clamp(b.a * (1.0 + weit * 0.3), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
#ifdef WEICH
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(2048.0, 1024.0);
#endif
	vec3 c = COLOR.rgb * b.rgb * 2.0;
	vec3 n = normalize(wn);
	vec4 l = licht;
	IRRADIANCE = l;
	ALBEDO = c;
	ROUGHNESS = 0.7;
	SPECULAR = 0.25 * glanz_gedeckt(l);
	BACKLIGHT = c * vec3(0.55, 0.6, 0.25);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
