shader_type spatial;
// Wasser mit kleinen Wellen. tiefe < 1: Man sieht den Grund. Der Himmel spiegelt sich in flachem Winkel.

#define OHNE_SCHRAFFUR
#include "res://grafik/licht.gdshaderinc"

uniform vec3 flach : source_color = vec3(0.30, 0.66, 0.68);
uniform vec3 fern : source_color = vec3(0.10, 0.34, 0.44);
uniform vec3 himmel : source_color = vec3(0.78, 0.88, 0.90);
uniform float deckt = 1.0;
uniform float wellen = 1.0;
uniform vec2 strom = vec2(0.25, 0.1);


float hoehe(vec2 p) {
	return rauschen(p * 0.55 + strom * TIME) * 0.6 + rauschen(p * 1.7 - strom.yx * TIME * 1.6) * 0.28 + rauschen(p * 4.1 + strom * TIME * 2.2) * 0.12
#if STUFE > 0
		+ rauschen(p * 9.7 - strom * TIME * 3.1 + 4.0) * 0.045 + rauschen(p * 21.0 + strom.yx * TIME * 4.0) * 0.018
#endif
	;
}

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float weit = length(welt - CAMERA_POSITION_WORLD);
	float nah = 1.0 / (1.0 + weit * 0.035);
	float e = (STUFE > 0 ? 0.045 : 0.12) + weit * 0.004;
	float h = hoehe(welt.xz);
	vec3 n = normalize(vec3((h - hoehe(welt.xz + vec2(e, 0.0))) / e * wellen * nah, 1.6, (h - hoehe(welt.xz + vec2(0.0, e))) / e * wellen * nah));
	vec3 blick = normalize(CAMERA_POSITION_WORLD - welt);
	float f = pow(1.0 - max(dot(n, blick), 0.0), 4.0);
	vec3 c = mix(fern, flach, smoothstep(0.35, 0.75, h));
	c = mix(c, himmel, f * 0.75);
	c = mix(c, vec3(1.0), smoothstep(0.78, 0.86, h) * 0.3 * nah * step(0.99, deckt)); // Schaumkronen
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec4 l = raumlicht(welt, vec3(0, 1, 0), n);
	l.a *= 0.8;
	IRRADIANCE = l;
	ROUGHNESS = 0.05 + min(weit * 0.0015, 0.15); // in der Ferne verschwimmen die Wellen
	SPECULAR = 0.6 * glanz_gedeckt(l);
	ALPHA = mix(deckt, 1.0, f * 0.6);
}
