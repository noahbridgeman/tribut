shader_type sky;
// Himmel mit eigener Tageszeit: Verlauf, Schein um die Sonne, gemalte Wolken und Sterne.
// Nichts bewegt sich, dadurch rechnet die Grafikkarte das Umgebungsbild nur einmal.
uniform vec3 oben : source_color = vec3(0.35, 0.60, 0.85);
uniform vec3 mitte : source_color = vec3(0.80, 0.90, 0.95);
uniform vec3 rand : source_color = vec3(0.98, 0.93, 0.86);
uniform vec3 schein : source_color = vec3(0.0); // Farbe am Horizont unter der Sonne
uniform float schein_eng = 4.0;
uniform vec3 sonne = vec3(0.0, 0.3, 1.0); // Richtung zur Sonne
uniform float bedeckt = 0.0; // 0 = klar, 1 = geschlossene Wolkendecke
uniform vec3 wolke_tief : source_color = vec3(0.5, 0.55, 0.65);
uniform vec3 wolke_hell : source_color = vec3(1.0);
uniform float sterne = 0.0;
uniform float scheibe = 0.0; // Halbmesser von Sonne oder Mond im Bogenmaß, 0 = nicht zu sehen
uniform vec3 scheibenfarbe : source_color = vec3(1.0);
uniform float schauer = 0.0; // Regenschleier weit draußen, nur gemalt
uniform float schauer_ort = 0.0; // seine Himmelsrichtung

float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float weich(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(i), z(i + vec2(1,0)), f.x), mix(z(i + vec2(0,1)), z(i + vec2(1,1)), f.x), f.y);
}
float ballen(vec2 p) {
	return weich(p) * 0.56 + weich(p * 2.1 + 5.0) * 0.27 + weich(p * 4.7 + 9.0) * 0.17;
}
void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 c = mix(mitte, oben, smoothstep(0.05, 0.6, h));
	c = mix(rand, c, smoothstep(-0.02, 0.22, d.y));
	vec2 zur = normalize(sonne.xz + vec2(1e-5));
	float seite = 0.5 + 0.5 * dot(normalize(d.xz + vec2(1e-5)), zur);
	float s = pow(seite, schein_eng);
	c = mix(c, schein, s * smoothstep(0.42, 0.0, h) * step(0.001, dot(schein, vec3(1.0))));
	if (sterne > 0.0) {
		vec2 g = vec2(atan(d.x, -d.z) * max(sqrt(1.0 - h * h), 0.1), asin(clamp(d.y, -1.0, 1.0))) * 42.0;
		vec2 i = floor(g);
		float w = z(i);
		float a = length(fract(g) - vec2(z(i + 7.0), z(i + 19.0)) * 0.6 - 0.2);
		c += vec3(0.8, 0.86, 1.0) * smoothstep(0.03 + 0.07 * fract(w * 91.0), 0.0, a) * step(0.86, w) * smoothstep(0.12, 0.45, h) * sterne;
	}
	if (scheibe > 0.0) {
		float a = acos(clamp(dot(d, normalize(sonne)), -1.0, 1.0));
		c = mix(c, scheibenfarbe, smoothstep(scheibe, scheibe * 0.93, a));
		c += scheibenfarbe * exp(-a * 9.0) * 0.35;
	}
	// Wolken auf einer flachen Decke, zum Horizont hin gestaucht
	vec2 p = d.xz / (h + 0.16) * 1.15 + 3.0;
	float n = ballen(p);
	float ab = mix(0.72, 0.18, bedeckt);
	float w = smoothstep(ab, ab + 0.10, n) * smoothstep(0.03, 0.13, h);
	float zu = ballen(p + zur * 0.22); // zur Sonne hin dünner: Rand leuchtet
	float licht = clamp((n - zu) * 3.2 + 0.42, 0.0, 1.0);
	licht = mix(licht, smoothstep(0.35, 0.65, licht), 0.6);
	vec3 wolke = mix(wolke_tief, wolke_hell, licht * (0.55 + 0.45 * s));
	wolke = mix(wolke, mix(rand, schein, s), smoothstep(0.26, 0.05, h) * 0.45);
	c = mix(c, wolke, w * 0.94);
	if (schauer > 0.0) {
		float x = atan(d.x, -d.z) - schauer_ort - h * 0.5; // der Wind drückt ihn schräg
		float schleier = smoothstep(0.36, 0.10, abs(x)) * (0.72 + 0.28 * weich(vec2(x * 38.0, 2.0))) * smoothstep(0.42, 0.16, h);
		c = mix(c, wolke_tief * 1.15, schleier * schauer);
	}
	COLOR = c;
}
