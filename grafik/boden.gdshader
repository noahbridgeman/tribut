shader_type spatial;
// Boden aller Karten. art: 0 Bruchplatten, 1 festgetretener Schnee, 2 Waldboden, 3 Sand, 4 Fliesen, 5 Straßenpflaster
#include "res://grafik/licht.gdshaderinc"

uniform vec3 platte : source_color = vec3(0.86, 0.77, 0.67);
uniform vec3 ritze : source_color = vec3(0.52, 0.53, 0.38);
uniform vec3 wiese : source_color = vec3(0.60, 0.69, 0.37);
uniform vec3 fleck : source_color = vec3(0.60, 0.69, 0.37); // zweite Farbe für Flecken, Moos und Fliesen
uniform vec2 feld = vec2(20.4, 13.4);
uniform float platz = 99.0; // Platten nur so weit von der Mitte (|x|), dahinter Garten
uniform int art = 0;
uniform float lauf = 0.0; // Der Boden läuft mit so vielen m/s nach -x
uniform float mass = 10.0;
uniform float tief = 1.0;
uniform sampler2D bild_f : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bild_n : repeat_enable, filter_linear_mipmap_anisotropic;


void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float gross = rauschen(welt.xz * 0.35);
	vec2 q = welt.xz + vec2(mod(TIME * lauf, 512.0), 0.0);
	vec2 dx = dFdx(welt.xz);
	vec2 dy = dFdy(welt.xz);
	float w0 = max(fwidth(welt.x), fwidth(welt.z));
	float nahe = clamp(0.03 / max(w0, 1e-5), 0.0, 1.0);
	float mittel = rauschen(q * 1.4);
	bool drin = abs(welt.x) < feld.x && abs(welt.z) < feld.y;
	bool garten = !drin || (art == 0 && abs(welt.x) > platz + (mittel - 0.5) * 1.2);
	vec2 grad = vec2(0.0);
	float mulde = 1.0;
	vec3 c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.3;
	if (garten) {
		float halm = rauschen(q * vec2(31.0, 17.0)) * 0.5 + rauschen(q * vec2(11.0, 37.0)) * 0.5;
		c = mix(wiese, fleck, drin ? smoothstep(0.45, 0.7, gross) * 0.5 : 0.0) * (0.80 + 0.30 * rauschen(welt.xz * 0.12)) * (0.92 + 0.14 * gross);
		c *= mix(1.0, 0.62 + 0.76 * halm, nahe);
		grad = vec2(halm - 0.5, rauschen(q * 23.0) - 0.5) * 0.9 * nahe;
		ROUGHNESS = 1.0;
		SPECULAR = 0.12;
	} else {
		vec2 uv = q / mass;
		vec2 z = vec2(0.0);
		float fuge = 0.0;
		vec2 kante = vec2(0.0);
		if (art == 4) { // verlegte Steine: jeder zeigt eine andere Stelle des Bildes
			vec2 g = vec2(0.6);
			vec2 p = q;
			z = floor(p / g);
			vec2 f = fract(p / g) * g;
			vec2 r = min(f, g - f);
			float halb = 0.0035;
			float d = min(r.x, r.y);
			fuge = (1.0 - smoothstep(halb, halb * 1.7 + w0, d)) * clamp(halb * 5.0 / max(w0, 1e-5), 0.0, 1.0);
			float rund = (1.0 - smoothstep(halb, halb + 0.006, d)) * nahe;
			kante = (r.x < r.y ? vec2(sign(f.x - g.x * 0.5), 0.0) : vec2(0.0, sign(f.y - g.y * 0.5))) * rund;
			uv += zufall2(z + 5.0);
		}
#if STUFE > 1 && LOOK == 0
		vec3 blick = normalize(CAMERA_POSITION_WORLD - welt);
		vec2 schub = blick.xz / max(blick.y, 0.3) * 0.05 * tief / mass * (art == 4 ? 0.0 : 1.0);
		float da = textureGrad(bild_f, uv, dx / mass, dy / mass).a - 0.6;
		da = mix(da, textureGrad(bild_f, uv + schub * da, dx / mass, dy / mass).a - 0.6, 0.6);
		uv += schub * da;
#endif
		vec4 bf = textureGrad(bild_f, uv, dx / mass, dy / mass);
		vec3 rel = bf.rgb * 2.0;
#if STUFE > 0
		vec4 bn = textureGrad(bild_n, uv, dx / mass, dy / mass);
		grad = -(bn.xy * 2.0 - 1.0) * tief;
		mulde = mix(1.0, bn.a, min(tief, 1.0));
		ROUGHNESS = clamp(0.82 + (bn.b - 0.5) * 0.5, 0.2, 1.0);
#endif
		if (art == 1) {
			float tritt = smoothstep(0.42, 0.72, mittel * 0.6 + rauschen(q * 3.1) * 0.4);
			c = mix(platte, ritze, tritt * 0.55);
			c = mix(c, fleck, smoothstep(0.66, 0.8, gross * 0.75 + mittel * 0.25) * 0.75) * rel;
			ROUGHNESS *= 0.8;
			SPECULAR = 0.5;
		} else if (art == 2) {
			float m = smoothstep(0.42, 0.62, gross * 0.7 + mittel * 0.3);
			c = bf.rgb * mix(vec3(1.0), platte * 1.3, 0.5) * 0.62;
			c = mix(c, fleck * (0.45 + 0.8 * bf.a) * (0.8 + 0.4 * rauschen(q * 19.0)), m * 0.8);
		} else if (art == 3) {
			c = mix(platte, ritze, smoothstep(0.4, 0.75, gross * 0.6 + mittel * 0.4) * 0.6) * rel;
		} else if (art == 4) {
			c = (mod(z.x + z.y, 2.0) < 0.5 ? platte : fleck) * (1.0 + (zufall(z) - 0.5) * 0.12 + (gross - 0.5) * 0.12) * rel;
			c = mix(c, ritze * 0.7, fuge * 0.8);
			grad = grad * 0.25 - kante * 0.35;
			ROUGHNESS = 0.24 + 0.22 * gross + 0.12 * mittel + 0.4 * fuge;
			SPECULAR = 0.5;
			mulde = 1.0 - 0.5 * fuge;
		} else if (art == 5) {
			c = platte * 0.78 * (1.0 + (gross - 0.5) * 0.3) * rel;
			float spur = smoothstep(0.17, 0.03, abs(abs(welt.z) - 0.75)); // Karrenspuren
			c *= 1.0 - 0.22 * spur;
			ROUGHNESS = mix(ROUGHNESS, 0.55, spur * 0.6);
		} else {
			c = platte * 0.72 * rel * (1.0 + (gross - 0.5) * 0.3);
			c = mix(c, ritze * (0.45 + 0.9 * gross), smoothstep(0.42, 0.2, bf.a) * 0.55); // Gras und Erde in den Ritzen
		}
#if STUFE > 0
		c *= mix(vec3(1.0), vec3(0.86, 0.82, 0.76), smoothstep(0.5, 0.8, rauschen(q * 0.55 + 3.0) * 0.7 + mittel * 0.3) * (art == 1 ? 0.0 : 0.7)); // Staub und Schmutz
#endif
	}
#if LOOK == 1
	grad *= 0.3;
#endif
	vec3 n = normalize(vec3(-grad.x, 1.0, -grad.y));
	vec4 l = raumlicht(welt, vec3(0, 1, 0), n);
	IRRADIANCE = l;
	ALBEDO = c;
	SPECULAR *= glanz_gedeckt(l) * mulde;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = mulde;
	AO_LIGHT_AFFECT = 0.45;
}
