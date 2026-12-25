shader_type spatial;
// Mauerwerk aus Weltkoordinaten: Quader mit eigenen Tönen, vertieften Fugen und einem gekachelten Bild für die Feinheiten.
// Die Fugen blenden mit der Entfernung aus, damit nichts flimmert.
#include "res://grafik/licht.gdshaderinc"

uniform vec3 farbe : source_color = vec3(0.85, 0.78, 0.66);
uniform vec3 fuge : source_color = vec3(0.6, 0.52, 0.42);
uniform vec2 stein = vec2(1.1, 0.5);
uniform float fugenbreite = 0.012;
uniform float wechsel = 0.07;
uniform float rau = 0.85;
uniform float schmutz = 0.2;
uniform int bretter = 0; // 0 = Stein, 1 = Bretter liegend (entlang x), 2 = Bretter stehend, 3 = Dachziegel
uniform float regen = 0.09; // Laufspuren von Regenwasser an Wänden
uniform float mass = 2.2; // so viele Meter deckt das Bild ab
uniform float tief = 1.0; // Stärke der Unebenheiten
uniform float moos = 0.0;
uniform sampler2D bild_f : repeat_enable, filter_linear_mipmap_anisotropic; // Farbe um Grau 0,5, Höhe
uniform sampler2D bild_n : repeat_enable, filter_linear_mipmap_anisotropic; // Normale, Rauheit, Verdeckung

varying vec3 wn;

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 nn = normalize(wn);
	vec3 a = abs(nn);
	bool oben = a.y > 0.7;
	vec3 ax = oben || a.x <= a.z ? vec3(1, 0, 0) : vec3(0, 0, 1);
	vec3 ay = oben ? vec3(0, 0, 1) : vec3(0, 1, 0);
	if (bretter == 3 && a.y < 0.995 && a.y > 0.1) { // Dachfläche: quer und den Hang hinauf
		ax = normalize(cross(vec3(0, 1, 0), nn));
		ay = cross(nn, ax);
	}
	if (bretter == 2) {
		vec3 h = ax;
		ax = ay;
		ay = h;
	}
	vec2 p = vec2(dot(welt, ax), dot(welt, ay));
	vec2 q0 = p;
	vec2 g = oben && bretter == 0 ? stein.xx : stein;
	float breite = max(fwidth(p.x), fwidth(p.y)); // vor dem Versatz der Reihen messen
	float nahe = clamp(0.02 / max(breite, 1e-5), 0.0, 1.0);
	vec2 grad = vec2(0.0); // Gefälle der Oberfläche entlang ax und ay
	float mulde = 1.0;
	float linie;
	vec2 z;
	if (bretter == 3) { // flache Platten, darüber halbrunde Deckziegel, jede Reihe liegt auf der nächsten
		vec2 k = p / g;
		z = floor(k);
		vec2 f = fract(k) - vec2(0.5, 0.0);
		float rund = abs(f.x) * g.x / 0.085;
		if (rund < 1.0) grad.x = -sign(f.x) * rund / sqrt(1.05 - rund * rund) * 0.9;
		else grad.x = sign(f.x) * 0.10;
		float ueber = 1.0 - smoothstep(0.0, 0.09, 1.0 - f.y);
		mulde = (1.0 - 0.6 * smoothstep(1.35, 1.0, rund) * step(1.0, rund)) * (1.0 - 0.65 * ueber);
		grad.y = -0.12 + 0.9 * (1.0 - smoothstep(0.0, 0.05, f.y));
		linie = ueber * 0.7;
		z += step(rund, 1.0) * 71.0;
	} else {
		float reihe = floor(p.y / g.y + 0.001);
		p.x += mod(reihe, 2.0) * g.x * 0.5 + zufall(vec2(reihe, 3.0)) * 0.13 * g.x;
		z = vec2(floor(p.x / g.x), reihe);
		vec2 f = (p / g - z) * g;
		vec2 rand = min(f, g - f);
		float wackel = STUFE > 0 ? (rauschen(q0 * 13.0) - 0.5) * fugenbreite * 0.7 : 0.0;
		float d = min(rand.x, rand.y) + wackel;
		linie = 1.0 - smoothstep(fugenbreite * 0.6 - breite, fugenbreite * 1.1 + breite, d);
		linie *= clamp(fugenbreite * 3.0 / max(breite, 1e-5), 0.0, 1.0);
#if STUFE > 0
		// gebrochene Kanten der Quader
		float fase = fugenbreite * 1.9 + 0.004;
		float kante = (1.0 - smoothstep(fugenbreite * 0.7, fugenbreite + fase, d)) * nahe * step(0.0035, fugenbreite);
		vec2 seite = sign(f - g * 0.5);
		grad += (rand.x < rand.y ? vec2(seite.x, 0.0) : vec2(0.0, seite.y)) * kante * (1.0 - linie * 0.8) * -0.85;
#endif
		mulde = 1.0 - 0.55 * linie * step(0.0035, fugenbreite);
	}
	if (fugenbreite == 0.0) { // Fugen und Töne stecken schon im Bild
		linie = 0.0;
		mulde = 1.0;
		z = vec2(0.0);
	}
	float eigen = zufall(z + 17.0);
	float ton = (eigen - 0.5) * 2.0 * wechsel;
	float fleck = rauschen(q0 * 0.9) * 0.6 + rauschen(q0 * 3.7) * 0.4;
	vec3 c = farbe * (1.0 + ton + (fleck - 0.5) * 0.12);
	// jeder Stein zeigt eine andere Stelle des Bildes
	vec2 stelle = vec2(q0.x, -q0.y) / mass;
	vec2 uv = stelle + (fugenbreite > 0.0035 ? zufall2(z + 5.0) : vec2(0.0));
	vec2 dx = dFdx(stelle);
	vec2 dy = dFdy(stelle);
#if STUFE > 1 && LOOK == 0
	vec3 blick = normalize(CAMERA_POSITION_WORLD - welt);
	vec2 schub = vec2(dot(blick, ax), -dot(blick, ay)) / max(dot(blick, nn), 0.35) * 0.045 * tief / mass;
	float da = textureGrad(bild_f, uv, dx, dy).a - 0.6;
	da = mix(da, textureGrad(bild_f, uv + schub * da, dx, dy).a - 0.6, 0.6);
	uv += schub * da;
#endif
	vec4 bf = textureGrad(bild_f, uv, dx, dy);
	vec3 rel = bf.rgb * 2.0;
#if STUFE > 0
	vec4 bn = textureGrad(bild_n, uv, dx, dy);
	grad -= (bn.xy * 2.0 - 1.0) * tief * (1.0 - linie * 0.5) * vec2(1.0, -1.0);
	mulde *= mix(1.0, bn.a, min(tief, 1.0));
	float rauh = clamp(rau + (bn.b - 0.5) * 0.45, 0.12, 1.0);
#else
	float rauh = rau;
#endif
	c *= rel;
	c = mix(c, fuge * (0.55 + 0.5 * bf.a), linie * 0.75);
	if (!oben) {
		float spur = smoothstep(0.52, 0.86, rauschen(vec2(q0.x * 2.3, welt.y * 0.22))) * (0.6 + 0.4 * rauschen(vec2(q0.x * 9.0, welt.y * 0.6)));
		c *= 1.0 - regen * spur * 1.5;
		float fuss = 1.0 - smoothstep(0.0, 0.9, welt.y + (fleck - 0.5) * 0.7);
		c *= mix(vec3(1.0), vec3(0.72, 0.66, 0.58), schmutz * 2.0 * fuss);
	}
#if STUFE > 0
	if (moos > 0.0) {
		float m = smoothstep(0.55, 0.75, rauschen(q0 * 0.7 + 9.0) * 0.6 + (1.0 - bf.a) * 0.4 + linie * 0.2 + (oben ? 0.08 : 0.0)) * moos;
		c = mix(c, vec3(0.13, 0.16, 0.05) * (0.6 + bf.a), m * 0.7);
		rauh = mix(rauh, 1.0, m);
	}
#endif
	c *= 1.0 + 0.16 * (1.0 - COLOR.a) * (bretter == 0 ? 1.0 : 0.4); // ausgeblichene Kanten
#if LOOK == 1
	grad *= 0.3;
#endif
	vec3 n = normalize(nn - ax * grad.x - ay * grad.y);
	vec4 l = raumlicht(welt, nn, n);
	IRRADIANCE = l;
	ALBEDO = c * COLOR.rgb;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = rauh;
	SPECULAR = 0.45 * glanz_gedeckt(l) * mulde;
	AO = mulde;
	AO_LIGHT_AFFECT = 0.45;
}
