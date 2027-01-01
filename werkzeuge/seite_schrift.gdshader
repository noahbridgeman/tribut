shader_type canvas_item;
// Was eine Menüseite zeichnet, wird mit dem Meißel in die Platte gehauen: ein V-Schnitt mit scharfer Mittellinie.
// Jede Stelle sucht die nächste Kante und weiß so, auf welcher Wand sie liegt. In der Kerbe läuft der Marmor der Platte weiter,
// darauf liegt matte, abgeriebene Farbe. Das Licht kommt von links oben.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D stein : source_color, filter_linear_mipmap;
uniform vec2 ecke = vec2(0.0); // gerechneter Teil des Bildschirms in Einheiten: wo er beginnt ...
uniform vec2 flaeche = vec2(1280.0, 720.0); // ... und wie groß er ist
uniform vec2 stein_ab = vec2(0.0); // Bildschirm zu Stein: Anfang ...
uniform vec2 stein_je = vec2(0.00078); // ... und Anteil des Steins je Einheit
uniform vec3 licht_farbe = vec3(1.0);

const vec2 LICHT = vec2(-0.55, -0.835); // dorther, y zeigt nach unten
const int RICHTUNGEN = 32;
const float SCHRITT = 0.7;
const int WEIT = 20; // Schritte, nach außen länger, zusammen 28 Einheiten

float zufall(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 17.0);
}

float rauschen(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(zufall(i), zufall(i + vec2(1.0, 0.0)), f.x), mix(zufall(i + vec2(0.0, 1.0)), zufall(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Die erste Hälfte geht einmal grob herum, die zweite liegt dazwischen
float winkel(int i) {
	int h = RICHTUNGEN / 2;
	return (float(i % h) + (i < h ? 0.25 : 0.75)) * TAU / float(h);
}

// Wie weit es hier in eine Richtung und zurück zusammenhängt
float gedeckt(vec2 uv, vec2 je, float halb) {
	float lang = 0.0;
	for (int s = -1; s <= 1; s += 2) {
		for (int k = 1; k <= 24; k++) {
			if (textureLod(screen_texture, uv + je * float(s * k) * 4.0, 0.0).a < halb) { break; }
			lang += 4.0;
		}
	}
	return lang;
}

void fragment() {
	vec2 ort = ecke + SCREEN_UV * flaeche;
	vec2 je = 1.0 / flaeche;
	// Die Hand ist nicht ganz ruhig
	vec2 uv = SCREEN_UV + (vec2(rauschen(ort * 0.33), rauschen(ort * 0.33 + 40.0)) - 0.5) * 0.32 * je + (vec2(rauschen(ort * 1.1 + 9.0), rauschen(ort * 1.1 + 70.0)) - 0.5) * 0.14 * je;
	vec4 t = textureLod(screen_texture, uv, 0.0);
	vec3 marmor = texture(stein, stein_ab + ort * stein_je).rgb * licht_farbe;
	if (t.a < 0.004) {
		// Die Kante unten rechts ist fein gebrochen und fängt hier und da Licht
		float innen = textureLod(screen_texture, uv + LICHT * 0.75 * je, 0.0).a;
		COLOR = vec4(1.0, 0.985, 0.95, innen * 0.42 * smoothstep(0.35, 0.8, rauschen(ort * 0.45 + 20.0)));
	} else {
		vec3 farbe = t.rgb / t.a;
		float halb = t.a * 0.5;
		// Was waagerecht und senkrecht weit reicht, ist ein Bild und kein Buchstabe. Zarte Flächen sind der Grund von Eingabefeldern.
		bool bild = t.a < 0.2 || gedeckt(SCREEN_UV, vec2(je.x, 0.0), halb) > 84.0 && gedeckt(SCREEN_UV, vec2(0.0, je.y), halb) > 72.0;
		float weg[32];
		float nah = 99.0;
		for (int i = 0; i < RICHTUNGEN && !bild; i++) {
			float w = winkel(i);
			vec2 d = vec2(cos(w), sin(w)) * je;
			float r = 99.0;
			float vor = 0.0;
			for (int k = 1; k <= WEIT; k++) {
				float q = float(k) * SCHRITT * (1.0 + 0.05 * float(k));
				if (i >= RICHTUNGEN / 2 && vor > nah + 3.5) { break; } // zu weit weg, um noch mitzureden
				if (textureLod(screen_texture, SCREEN_UV + d * q, 0.0).a < halb) {
					float a = vor;
					for (int j = 0; j < 3; j++) {
						float m = (a + q) * 0.5;
						if (textureLod(screen_texture, SCREEN_UV + d * m, 0.0).a < halb) { q = m; } else { a = m; }
					}
					r = (a + q) * 0.5;
					break;
				}
				vor = q;
			}
			weg[i] = r;
			nah = min(nah, r);
		}
		float breit = 99.0;
		vec2 zur_kante = vec2(0.0);
		for (int i = 0; i < RICHTUNGEN; i++) {
			float w = winkel(i);
			if (i < RICHTUNGEN / 4) { breit = min(breit, weg[i] + weg[i + RICHTUNGEN / 4]); }
			zur_kante += vec2(cos(w), sin(w)) * exp(-(weg[i] - nah) * 2.0);
		}
		if (!bild) {
			vec2 k = normalize(zur_kante + vec2(1e-5));
			float gross = smoothstep(1.5, 6.0, breit); // feine Schrift bleibt dunkler und ruhiger
			float tiefe = clamp(nah / max(breit * 0.5, 0.5), 0.0, 1.0);
			// Meißelspuren quer zur Kante, jede ein wenig anders geneigt
			float laengs = dot(ort, vec2(-k.y, k.x));
			float hieb = rauschen(vec2(laengs * 0.5, dot(ort, k) * 0.07)) - 0.5;
			float fein = rauschen(ort * 1.9) - 0.5;
			float wand = dot(-k, LICHT) + hieb * 0.3 + fein * 0.14;
			float hell = mix(mix(0.62, 0.84, smoothstep(-0.6, 0.8, wand)), mix(0.3, 1.0, smoothstep(-0.9, 1.0, wand)), gross);
			hell *= 1.0 - 0.22 * tiefe * gross; // unten kommt weniger Licht an
			// Farbe: am Rand und an hohen Stellen abgerieben, in der Tiefe hält sie
			float rest = mix(0.92, 0.5 + 0.22 * tiefe + (rauschen(ort * 0.13 + 5.0) - 0.5) * 0.4 + fein * 0.3, gross);
			farbe = mix(marmor * 0.72, farbe * (0.5 + 0.7 * marmor), clamp(rest, 0.0, 1.0)) * hell * 1.3;
		} else {
			// Bilder und Flächen liegen vertieft: nur oben links fällt Schatten hinein
			float schatten = 1.0 - textureLod(screen_texture, uv + LICHT * 2.2 * je, 0.0).a / t.a;
			farbe *= 1.0 - 0.5 * clamp(schatten, 0.0, 1.0);
		}
		COLOR = vec4(farbe, t.a);
	}
}
