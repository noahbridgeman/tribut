// Feste Lampen einer Karte: dieselbe Formel wie Godots OmniLight3D ohne Schatten, aber je Zelle stehen nur die Lampen an, die dort
// auch hinreichen. Godot geht je Bildpunkt eine viel längere Liste durch. Gefüllt von lampennetz.gd.
uniform vec4 lampe_ort[64]; // w = 1 / Reichweite
uniform vec4 lampe_licht[64]; // w = Abfall
uniform highp sampler3D lampen_netz : filter_nearest, repeat_disable; // je Fach vier Nummern ab 1, 0 = Ende. Fächer liegen entlang x
uniform vec4 lampen_von = vec4(0.0, 0.0, 0.0, 1.0); // w = 1 / Zelle
uniform ivec3 lampen_mass = ivec3(0);
uniform int lampen_fach = 0; // Fächer je Zelle, 0 = keine festen Lampen

// n in Weltrichtung. durch: wie viel Licht durch ein Blatt scheint. deckel: nah an der Lampe läuft die Helligkeit weich aus
vec3 lampenlicht(vec3 ort, vec3 n, vec3 durch, bool deckel) {
	vec3 summe = vec3(0.0);
	ivec3 z = ivec3(floor((ort - lampen_von.xyz) * lampen_von.w));
	if (any(lessThan(z, ivec3(0))) || any(greaterThanEqual(z, lampen_mass))) {
		return summe;
	}
	for (int f = 0; f < lampen_fach; f++) {
		vec4 vier = texelFetch(lampen_netz, ivec3(z.x * lampen_fach + f, z.y, z.z), 0) * 255.0;
		for (int k = 0; k < 4; k++) {
			int i = int(vier[k] + 0.5) - 1;
			if (i < 0) {
				return summe;
			}
			vec3 hin = lampe_ort[i].xyz - ort;
			float d = length(hin);
			float a = d * lampe_ort[i].w;
			a *= a;
			a = max(1.0 - a * a, 0.0);
			if (a > 0.0) {
				float s = max(dot(n, hin / d), 0.0);
				vec3 l = lampe_licht[i].rgb * (a * a * pow(max(d, 0.0001), -lampe_licht[i].w)) * (s + (1.0 - s) * durch);
				if (deckel) {
					float h = max(l.r, max(l.g, l.b));
					if (h > 0.8) {
						l *= (0.8 + 0.7 * (1.0 - exp((0.8 - h) / 0.7))) / h;
					}
				}
				summe += l;
			}
		}
	}
	return summe;
}
