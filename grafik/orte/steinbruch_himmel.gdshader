shader_type sky;
#include "res://grafik/guete.gdshaderinc"
#if STUFE > 0 // bei „Oberflächen: Einfach“ (Vorlage Sparsam) keine Wolken
render_mode use_quarter_res_pass;
#endif
// Klare Nacht über dem Steinbruch: tiefes Blau, am Rand ein Rest Violett, Sterne, Milchstraße, Mond und wabernde Dampfwolken
uniform vec3 oben : source_color = vec3(0.07, 0.09, 0.21);
uniform vec3 mitte : source_color = vec3(0.17, 0.18, 0.36);
uniform vec3 rand : source_color = vec3(0.42, 0.29, 0.42);
uniform vec3 mond = vec3(0.4, 0.5, -0.7);
float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float weich(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(i), z(i + vec2(1,0)), f.x), mix(z(i + vec2(0,1)), z(i + vec2(1,1)), f.x), f.y);
}
#if STUFE > 0
uniform sampler3D dampf : repeat_enable, filter_linear;
const float UNTEN = 62.0; // Höhe der Wolkenschicht in Metern
const float DICKE = 34.0;
float dichte(vec3 o, bool fein) {
	float y = (o.y - UNTEN) / DICKE;
	if (y < 0.0 || y > 1.0) return 0.0;
	o.x += TIME * 1.1; // die ganze Schicht zieht
	vec3 u = o / 210.0;
	float form = texture(dampf, vec3(u.x, 0.31 + TIME * 0.0012, u.z)).r;
	form = smoothstep(0.56, 0.76, form); // einzelne Wolken, dazwischen klarer Himmel
	form -= y * y * 0.6 + smoothstep(0.2, 0.0, y) * 0.3 + 0.12; // oben Kuppen, unten flach
	if (form <= -0.1) return 0.0;
	// Quellen: grobe Ballen steigen auf und schieben die feinen vor sich her
	vec3 w = o / 62.0 - vec3(0.0, TIME * 0.034, TIME * 0.012);
	float grob = texture(dampf, w).r;
	form += (grob - 0.5) * 0.95;
	if (fein) form += (texture(dampf, w * 2.7 + vec3(TIME * 0.026, -TIME * 0.045, grob * 0.22)).r - 0.5) * 0.3;
	return smoothstep(0.0, 0.6, form);
}
vec4 dampfwolken(vec3 d, float korn) {
	float von = UNTEN / d.y;
	float schritt = min(DICKE / d.y, 110.0) / 30.0;
	vec3 l = normalize(mond);
	float phase = 0.75 + 0.9 * pow(max(dot(d, l), 0.0), 6.0); // Ränder am Mond leuchten auf
	float durch = 1.0;
	vec3 summe = vec3(0.0);
	for (int k = 0; k < 30; k++) {
		vec3 o = d * (von + (float(k) + korn) * schritt);
		float e = dichte(o, true);
		if (e > 0.01) {
			float davor = dichte(o + l * 5.0, false) * 0.6 + dichte(o + l * 13.0, false);
			float licht = exp(-davor * 1.9);
			float y = (o.y - UNTEN) / DICKE;
			vec3 c = mix(vec3(0.085, 0.08, 0.19), vec3(0.15, 0.155, 0.32), y);
			c += vec3(0.25, 0.27, 0.42) * licht * phase;
			c += vec3(0.07, 0.03, 0.03) * (1.0 - y) * (1.0 - y); // von unten ein Rest Lampenschein
			float weg = exp(-e * schritt * 0.2);
			summe += c * (1.0 - weg) * durch;
			durch *= weg;
			if (durch < 0.03) break;
		}
	}
	float sicht = smoothstep(0.16, 0.36, d.y) * mix(0.3, 1.0, smoothstep(0.995, 0.86, dot(d, l))); // der Mond schimmert durch, zum Horizont hin im Dunst
	return vec4(summe * sicht, (1.0 - durch) * sicht);
}
#endif
void sky() {
#if STUFE > 0
	if (AT_QUARTER_RES_PASS) {
		vec4 w = vec4(0.0);
		if (!AT_CUBEMAP_PASS && EYEDIR.y > 0.16) w = dampfwolken(EYEDIR, fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584)))));
		COLOR = w.rgb;
		ALPHA = w.a;
	} else
#endif
	{
		vec3 d = EYEDIR;
		float h = max(d.y, 0.0);
		vec3 c = mix(mitte, oben, smoothstep(0.1, 0.65, h));
		c = mix(rand, c, smoothstep(-0.02, 0.3, d.y));
		vec2 p = vec2(atan(d.x, -d.z), asin(clamp(d.y, -1.0, 1.0)));
		float quer = dot(d, normalize(vec3(0.55, 0.45, 0.7)));
		float m = exp(-quer * quer * 26.0) * (0.4 + 0.6 * weich(d.xz * 9.0 + d.y * 5.0 + 20.0) * weich(d.xz * 21.0 + d.y * 13.0 + 43.0) * 2.0);
		c += vec3(0.20, 0.17, 0.30) * m * smoothstep(0.05, 0.4, h) * 0.45;
		float reihe = floor(p.y * 46.0);
		vec2 g = vec2(p.x * max(cos(reihe / 46.0), 0.1), p.y) * 46.0;
		vec2 i = floor(g);
		float w = z(i);
		vec2 o = vec2(z(i + 7.0), z(i + 19.0)) * 0.6 + 0.2;
		float s = smoothstep(0.03 + 0.09 * fract(w * 91.0), 0.0, length(fract(g) - o)) * step(0.80 - m * 0.2, w);
		c += mix(vec3(0.75, 0.83, 1.0), vec3(1.0, 0.86, 0.7), z(i + 3.0)) * s * smoothstep(0.04, 0.25, h);
		float a = acos(clamp(dot(d, normalize(mond)), -1.0, 1.0));
		float flecken = weich(d.xy * 60.0 + 4.0) * 0.6 + weich(d.xz * 110.0) * 0.4;
		c = mix(c, vec3(1.0, 0.95, 0.82) * (0.86 + 0.16 * smoothstep(0.35, 0.6, flecken)), smoothstep(0.052, 0.049, a));
		c += vec3(0.42, 0.42, 0.62) * exp(-a * 7.0) * 0.45;
#if STUFE > 0
		if (!AT_CUBEMAP_PASS) {
			vec4 w = QUARTER_RES_COLOR;
			c = c * (1.0 - w.a) + w.rgb;
		}
#endif
		COLOR = c;
	}
}
