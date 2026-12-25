#[compute]
#version 450
// Die Figuren als Abstandsfunktionen. figuren_bauen.gd macht daraus Netze.
// Vorn ist -z, Maße in Metern, Ursprung ist das jeweilige Gelenk aus grafik/figur.gd.

layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;
layout(set = 0, binding = 0, std430) buffer Feld { float feld[]; };
struct Ecke { vec4 ort; vec4 normale; vec4 stoff; };
layout(set = 0, binding = 1, std430) buffer Zahl { uint zahl; uint z1; uint z2; uint z3; };
layout(set = 0, binding = 2, std430) buffer Ecken { Ecke ecken[]; };
layout(push_constant, std430) uniform P { vec4 von; ivec3 n; int gang; int gestalt; int teil; int platz; int leer; } pc;

const int HOPLIT = 0, ATHENE = 1, CAESAR = 2, MEDUSA = 3, MINOTAUR = 4;
const int HELL = 0, DUNKEL = 1, FARBE = 2, GOLD = 3, SCHWARZ = 4;

float d;
int st;

float zufall(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float rausch(vec3 x) {
	vec3 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(zufall(i), zufall(i + vec3(1, 0, 0)), f.x), mix(zufall(i + vec3(0, 1, 0)), zufall(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(zufall(i + vec3(0, 0, 1)), zufall(i + vec3(1, 0, 1)), f.x), mix(zufall(i + vec3(0, 1, 1)), zufall(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float smax(float a, float b, float k) { return -smin(-a, -b, k); }
float ell(vec3 p, vec3 m, vec3 r) { p -= m; float k0 = length(p / r), k1 = length(p / (r * r)); return k0 * (k0 - 1.0) / max(k1, 1e-5); }
float kap(vec3 p, vec3 a, vec3 b, float ra, float rb) { vec3 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h) - mix(ra, rb, h); }
float box(vec3 p, vec3 m, vec3 h, float r) { vec3 q = abs(p - m) - h + r; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r; }
float ring(vec3 p, vec3 m, float r, float s) { p -= m; return length(vec2(length(p.xz) - r, p.y)) - s; }
mat2 dreh(float w) { float c = cos(w), s = sin(w); return mat2(c, -s, s, c); }

void neu(float e, int m) { if (e < d) { d = e; st = m; } }        // hart daran, mit eigenem Stoff
void weich(float e, float k) { d = smin(d, e, k); }               // verschmolzen
void mulde(float e, float k) { d = smax(d, -e, k); }              // herausgenommen

// Stofffalten rund um die Hochachse: gratig, nach unten tiefer, leicht verzogen
float falten(vec3 p, float n, float tief) {
	float a = atan(p.x, -p.z);
	a += (rausch(p * vec3(7.0, 3.0, 7.0)) - 0.5) * 0.5;
	float w = sin(a * n) * 0.6 + sin(a * n * 1.73 + 2.0) * 0.4;
	return (1.0 - abs(w)) * tief;
}

// ---------- Rumpf ----------
float nackt(vec3 p, float breit, bool frau, float schaerfe) {
	vec3 q = vec3(abs(p.x) / breit, p.y, p.z);
	float r = ell(q, vec3(0, 0.30, 0.0), vec3(0.158, 0.21, 0.116));
	r = smin(r, ell(q, vec3(0, 0.41, 0.005), vec3(0.185, 0.095, 0.1)), 0.05);
	r = smin(r, ell(q, vec3(0, 0.06, 0.0), vec3(frau ? 0.118 : 0.132, 0.17, 0.096)), 0.08);
	r = smin(r, ell(q, vec3(0.12, 0.30, 0.035), vec3(0.06, 0.15, 0.066)), 0.04);
	r = smin(r, ell(q, vec3(0.205, 0.447, 0.0), frau ? vec3(0.06, 0.066, 0.06) : vec3(0.074, 0.078, 0.072)), 0.03);
	r = smin(r, kap(q, vec3(0.01, 0.575, 0.02), vec3(0.17, 0.49, 0.012), 0.04, 0.036), 0.05);
	r = smin(r, kap(q, vec3(0, 0.46, 0.012), vec3(0, 0.66, -0.004), frau ? 0.052 : 0.062, frau ? 0.046 : 0.056), 0.035);
	r = smin(r, kap(q, vec3(0.012, 0.487, -0.078), vec3(0.15, 0.505, -0.04), 0.009, 0.01), 0.022);
	if (frau) {
		r = smin(r, ell(q, vec3(0.073, 0.348, -0.082), vec3(0.064, 0.062, 0.055)), 0.02);
	} else {
		r = smin(r, ell(q, vec3(0.082, 0.383, -0.082), vec3(0.088, 0.06, 0.042)), 0.016 / schaerfe);
		for (int i = 0; i < 3; i++) r = smin(r, ell(q, vec3(0.033, 0.262 - 0.056 * i, -0.104 + 0.006 * i), vec3(0.031, 0.026, 0.017)), 0.012 / schaerfe);
		r = smin(r, ell(q, vec3(0.036, 0.075, -0.082), vec3(0.036, 0.05, 0.02)), 0.02);
		r = smin(r, ell(q, vec3(0.105, 0.1, -0.03), vec3(0.042, 0.075, 0.062)), 0.025);
		for (int i = 0; i < 3; i++) r = smin(r, kap(q, vec3(0.115, 0.28 - 0.032 * i, -0.072), vec3(0.15, 0.30 - 0.032 * i, -0.02), 0.009, 0.007), 0.014);
		r = smax(r, -ell(q, vec3(0, 0.33, -0.128), vec3(0.006, 0.09, 0.012)), 0.014);
		r = smax(r, -length(q - vec3(0, 0.117, -0.108)) + 0.007, 0.01);
	}
	r = smax(r, -kap(q, vec3(0, 0.1, 0.118), vec3(0, 0.44, 0.128), 0.012, 0.012), 0.03); // Rückgrat
	r = smin(r, ell(q, vec3(0.085, 0.39, 0.08), vec3(0.06, 0.07, 0.028)), 0.03);
	return r;
}

void band(vec3 p, float koerper, float w, float halb, float hoch, int m) { // Riemen quer über den Körper
	vec3 q = p - vec3(0, 0.27, 0);
	q.xy *= dreh(w);
	float e = max(abs(koerper - 0.006) - hoch, abs(q.x) - halb);
	neu(smax(abs(koerper - 0.007) - hoch, abs(q.x) - halb, 0.006), m);
}

void rumpf(vec3 p) {
	bool frau = pc.gestalt == ATHENE || pc.gestalt == MEDUSA;
	float breit = frau ? 0.9 : (pc.gestalt == MINOTAUR ? 1.12 : 1.0);
	float k = nackt(p, breit, frau, 1.0);
	d = k;
	st = HELL;
	float a = atan(p.x, -p.z);
	vec3 q = vec3(abs(p.x), p.yz);
	if (pc.gestalt == HOPLIT) {
		float panzer = nackt(p, 1.0, false, 1.5) - 0.011;
		float arm = length((q - vec3(0.232, 0.435, 0.0)) * vec3(0.55, 1, 1)) - 0.092;
		float hals = length((p - vec3(0, 0.575, -0.03)) * vec3(0.8, 1, 0.75)) - 0.088;
		float unten = 0.012 + 0.018 * cos(a * 2.0) - p.y;
		float s = max(max(-arm, -hals), unten);
		neu(smax(panzer, s, 0.006), DUNKEL);
		neu(smax(panzer - 0.004, max(s, -s - 0.012), 0.005), GOLD); // Randwulst
		float zeichen = max(panzer - 0.005, abs(length(p.xy - vec2(0, 0.455)) - 0.032) - 0.009);
		neu(max(zeichen, p.z), FARBE);
		neu(max(max(panzer - 0.006, length(p.xy - vec2(0, 0.455)) - 0.014), p.z), GOLD);
		// Schulterklappen
		vec3 u = q - vec3(0.1, 0.5, -0.03);
		u.yz *= dreh(0.35);
		neu(smax(abs(panzer - 0.004) - 0.005, max(abs(q.x - 0.112) - 0.03, 0.44 - p.y + step(0.0, p.z) * 0.02), 0.006), HELL);
		neu(length(q - vec3(0.112, 0.452, -0.123)) - 0.011, GOLD);
		// Gurt und Rundschild auf dem Rücken
		vec3 s0 = p - vec3(0, 0.3, 0.165);
		float r = length(s0.xy);
		float woelb = 0.042 * (1.0 - smoothstep(0.0, 0.2, r)) + 0.004;
		float schild = max(r - 0.236, abs(s0.z - woelb * 0.7) - 0.009);
		neu(schild - 0.002, DUNKEL);
		neu(length(vec2(r - 0.229, s0.z - 0.006)) - 0.013, GOLD);
		float w = atan(s0.x, s0.y);
		float stern = 0.075 + 0.052 * abs(fract(w * 8.0 / 6.28318) - 0.5) * 2.0 * 1.6;
		if (d > schild - 0.0035 && st == DUNKEL && s0.z > 0.0 && (r < stern || abs(r - 0.188) < 0.013)) st = FARBE;
		neu(ell(s0, vec3(0, 0, 0.038), vec3(0.043, 0.043, 0.02)), GOLD);
	} else if (pc.gestalt == ATHENE || pc.gestalt == MEDUSA || pc.gestalt == CAESAR) {
		float hals = length((p - vec3(0, 0.6, -0.055)) * vec3(0.62, 1, 0.8)) - (frau ? 0.105 : 0.075);
		float arm = length((q - vec3(0.255 * breit, 0.43, 0.0)) * vec3(0.5, 1, 1)) - (frau ? 0.078 : 0.0);
		float f = falten(p + vec3(0, 0, 0.02), frau ? 15.0 : 12.0, 0.011) * smoothstep(0.52, 0.3, p.y);
		f += 0.006 * sin(p.y * 95.0 + a * 3.0 + rausch(p * 14.0) * 5.0) * smoothstep(0.10, 0.0, abs(p.y - 0.09)); // gerafft am Gürtel
		float tuch = k - 0.006 - f;
		neu(smax(tuch, max(-hals, frau ? -arm : -1.0), 0.008), HELL);
	}
	if (pc.gestalt == ATHENE) { // Ägis mit Schuppen, Schlangensaum und Gorgonenhaupt
		float rand = 0.375 - 0.05 * exp(-a * a * 4.0) + 0.014 * abs(sin(a * 5.0));
		vec2 s = vec2(a * 5.7 * 1.6, p.y * 44.0);
		s.x += step(1.0, mod(s.y, 2.0)) * 0.5;
		vec2 f = fract(s) - vec2(0.5, 0.0);
		float schuppe = 0.004 * smoothstep(0.75, 0.2, length(f * vec2(1.3, 0.8)));
		float hals = length((p - vec3(0, 0.6, -0.04)) * vec3(0.72, 1, 0.85)) - 0.09;
		float arm = length((q - vec3(0.262, 0.4, 0.0)) * vec3(0.5, 1, 1)) - 0.066;
		neu(smax(k - 0.017 - schuppe, max(max(rand - p.y, -hals), -arm), 0.006), FARBE);
		neu(max(abs(k - 0.018) - 0.007, abs(p.y - rand) - 0.006), GOLD);
		vec3 g = p - vec3(0, 0.405, -0.125);
		float kopf = ell(g, vec3(0), vec3(0.036, 0.042, 0.02));
		kopf = smin(kopf, length(vec2(length(g.xy) - 0.043, g.z - 0.004)) - 0.006 - 0.003 * sin(atan(g.x, g.y) * 14.0), 0.008);
		kopf = smax(kopf, -length(vec3(abs(g.x) - 0.013, g.y - 0.006, g.z + 0.019)) + 0.006, 0.004);
		kopf = smax(kopf, -ell(g, vec3(0, -0.016, -0.017), vec3(0.014, 0.004, 0.008)), 0.003);
		neu(kopf, GOLD);
		// Umhang im Rücken
		float u = 0.6 * (rausch(p * 6.0) - 0.5);
		float umh = max(abs(p.z - 0.118 - 0.03 * smoothstep(0.4, -0.05, p.y) - 0.008 * sin(p.x * 75.0 + u * 4.0)) - 0.007, abs(p.x) - 0.085 - 0.03 * smoothstep(0.45, 0.0, p.y));
		neu(smax(umh, max(p.y - 0.47, -0.02 - p.y), 0.008), FARBE);
	} else if (pc.gestalt == CAESAR) { // Panzerlose Tunika mit schwerer Schärpe
		vec3 s = p - vec3(0, 0.285, 0);
		s.xy *= dreh(-0.78);
		float w = atan(s.x, s.z);
		float schnur = 0.007 * abs(sin(s.y * 90.0 + sin(w * 3.0) * 1.2 + rausch(p * 9.0) * 2.0));
		neu(smax(k - 0.020 - schnur, abs(s.y) - 0.056 - 0.01 * sin(w * 2.0), 0.02), FARBE);
		// Überwurf auf der linken Schulter, fällt hinten herab
		float u = 0.6 * (rausch(p * 6.0) - 0.5);
		float x = p.x + 0.045;
		float umh = max(abs(p.z - 0.122 - 0.03 * smoothstep(0.4, -0.05, p.y) - 0.009 * sin(x * 70.0 + u * 4.0)) - 0.008, abs(x) - 0.1 - 0.035 * smoothstep(0.45, 0.0, p.y));
		neu(smax(umh, max(p.y - 0.44, -0.06 - p.y), 0.008), FARBE);
		neu(smax(abs(k - 0.018 - 0.006 * abs(sin(p.x * 80.0))) - 0.008, max(abs(p.x + 0.135) - 0.05, 0.41 - p.y), 0.01), FARBE);
		neu(ell(p, vec3(-0.115, 0.462, -0.098), vec3(0.021, 0.021, 0.012)), GOLD);
	} else if (pc.gestalt == MEDUSA) {
		band(p, k - 0.008, 0.62, 0.026, 0.008, FARBE);
		band(p, k - 0.010, -0.62, 0.026, 0.008, FARBE);
		neu(ell(p, vec3(0, 0.285, -0.135), vec3(0.03, 0.03, 0.014)), GOLD);
		float w = a * 1.0;
		neu(length(vec2(k - 0.02, p.y - 0.048 - 0.008 * sin(a * 6.0))) - 0.009, GOLD); // Schlangengürtel
	} else if (pc.gestalt == MINOTAUR) {
		float m = ell(p, vec3(0, 0.51, 0.055), vec3(0.18, 0.125, 0.11));
		float zotte = 0.010 * abs(sin(p.x * 60.0 + sin(p.y * 45.0) * 1.6)) + 0.012 * abs(sin(p.y * 38.0 + p.x * 14.0 + rausch(p * 20.0) * 3.0));
		neu(smin(d, m - zotte + 0.006, 0.02), DUNKEL);
		if (k < m - zotte) st = HELL;
		band(p, k, 0.72, 0.03, 0.008, FARBE);
		band(p, k - 0.002, -0.72, 0.03, 0.008, FARBE);
		neu(length(vec2(length(p.xy - vec2(0, 0.27)) - 0.036, p.z + 0.137)) - 0.0085, GOLD);
	}
}

// ---------- Kopf ----------
void gesicht(vec3 p, bool frau) {
	vec3 q = vec3(abs(p.x), p.yz);
	d = ell(q, vec3(0, 0.045, 0.02), vec3(0.083, 0.088, 0.1));
	weich(ell(q, vec3(0, -0.018, -0.02), vec3(frau ? 0.064 : 0.069, 0.098, 0.082)), 0.03);
	weich(ell(q, vec3(0, -0.075, -0.043), vec3(frau ? 0.038 : 0.047, 0.032, 0.045)), 0.025);
	weich(ell(q, vec3(0, -0.096, -0.079), vec3(0.018, 0.013, 0.014)), 0.02);
	weich(ell(q, vec3(0.047, -0.016, -0.069), vec3(0.024, 0.017, 0.019)), 0.022);
	weich(kap(q, vec3(0, -0.07, 0.012), vec3(0, -0.17, 0.02), frau ? 0.046 : 0.055, frau ? 0.048 : 0.058), 0.02);
	mulde(ell(q, vec3(0.034, 0.012, -0.106), vec3(0.023, 0.014, 0.020)), 0.014);
	weich(kap(q, vec3(0.013, 0.033, -0.0985), vec3(0.055, 0.031, -0.076), 0.008, 0.007), 0.012);
	weich(kap(q, vec3(0, 0.034, -0.099), vec3(0, -0.016, -0.119), 0.0075, 0.0115), 0.011); // Nase, gerade aus der Stirn
	weich(ell(q, vec3(0.0105, -0.021, -0.108), vec3(0.0075, 0.007, 0.011)), 0.007);
	mulde(length(q - vec3(0.0065, -0.030, -0.112)) - 0.003, 0.003);
	float auge = length(q - vec3(0.0335, 0.0095, -0.0765)) - 0.0185;
	weich(auge, 0.003);
	float lid = max(length(q - vec3(0.0335, 0.0095, -0.0765)) - 0.0212, -(ell(q, vec3(0.034, 0.0085, -0.097), vec3(0.0150, 0.0062, 0.02))));
	weich(lid, 0.004);
	weich(ell(q, vec3(0, -0.058, -0.092), vec3(0.026, 0.016, 0.013)), 0.014);
	weich(kap(q, vec3(0.003, -0.0515, -0.1055), vec3(0.021, -0.0565, -0.095), 0.0046, 0.002), 0.004);
	weich(kap(q, vec3(0, -0.0635, -0.104), vec3(0.017, -0.0595, -0.096), 0.0056, 0.002), 0.004);
	mulde(kap(q, vec3(0, -0.0572, -0.1105), vec3(0.022, -0.0580, -0.0985), 0.0013, 0.0008), 0.003);
	mulde(kap(q, vec3(0, -0.036, -0.112), vec3(0, -0.046, -0.110), 0.002, 0.0025), 0.005);
	float ohr = ell(q, vec3(0.083, -0.002, 0.012), vec3(0.010, 0.029, 0.018));
	ohr = smax(ohr, -ell(q, vec3(0.094, 0.0, 0.010), vec3(0.008, 0.019, 0.010)), 0.004);
	weich(ohr, 0.006);
	st = HELL;
}

float locken(vec3 p, float n) { // kurze Strähnen in Sicheln
	vec2 u = vec2(atan(p.x, -p.z) * n, (p.y * 1.0 + length(p.xz) * 0.5) * n * 7.5);
	u.x += 0.5 * floor(u.y);
	vec2 f = fract(u) - 0.5;
	return (1.0 - smoothstep(0.1, 0.62, length(f + vec2(0.12 * sin(f.y * 5.0), 0.0)))) + 0.35 * sin(f.x * 22.0 + f.y * 9.0) * 0.4;
}

float busch(vec3 p, float r0, float r1, float a0, float a1, float halb, float y) {
	vec2 q = vec2(-p.z, p.y - y);
	float a = atan(q.y, q.x);
	if (a < -1.2) a += 6.28318;
	float r = length(q);
	float strich = 0.0035 * abs(sin(a * 34.0)) + 0.0025 * abs(sin(a * 81.0 + r * 40.0));
	float dicke = halb * (0.75 + 0.35 * smoothstep(r0, r1, r));
	float e = max(max(r0 - r, r - r1 + strich * 2.5 * smoothstep(r0, r1, r)), abs(p.x) - dicke + strich);
	return max(e, max((a0 - a) * r, (a - a1) * r));
}

void helmform(vec3 p, out float voll) {
	vec3 q = vec3(abs(p.x), p.yz);
	voll = ell(q, vec3(0, 0.062, 0.008), vec3(0.112, 0.108, 0.132));
	float w = length(vec2(q.x / 0.108, (q.z - 0.004) / 0.126)) - 1.0;
	voll = smin(voll, max(w * 0.108, max(p.y - 0.06, -0.115 - p.y - 0.02 * smoothstep(0.05, -0.1, p.z))), 0.03);
	voll = smin(voll, max(length(vec2(q.x / 0.112, (q.z - 0.02) / 0.135)) * 0.112 - 0.112, abs(p.y + 0.105) - 0.012 ), 0.03);
}

void kopf(vec3 p) {
	vec3 q = vec3(abs(p.x), p.yz);
	float a = atan(p.x, -p.z);
	if (pc.gestalt == HOPLIT) {
		gesicht(p, false);
		st = SCHWARZ;
		d += 0.006;
		float hals = kap(p, vec3(0, -0.07, 0.012), vec3(0, -0.17, 0.02), 0.055, 0.058);
		neu(hals, HELL);
		float v;
		helmform(p, v);
		float schale = max(v, -(v + 0.011));
		schale = smax(schale, -0.128 - p.y, 0.004);
		// Augen als Mandeln, dazwischen der Nasenschutz, darunter der Spalt
		vec2 e = q.xy - vec2(0.042, 0.018 + (q.x - 0.042) * 0.12);
		float mandel = length(e * vec2(1.0, 1.75)) - 0.0275;
		float spalt = max(abs(q.x) - 0.0125 - 0.02 * smoothstep(-0.06, -0.13, p.y), p.y + 0.035);
		float nase = max(q.x - 0.0085 + 0.1 * (p.y + 0.03) * step(p.y, -0.03) * 0.0, -0.062 - p.y);
		float loch = min(mandel, min(spalt, max(q.x - 0.03, abs(p.y + 0.012) - 0.026)));
		loch = max(loch, -nase);
		loch = max(loch, p.z + 0.02);
		schale = smax(schale, -loch, 0.004);
		neu(schale, DUNKEL);
		neu(max(max(abs(v - 0.001) - 0.004, abs(loch - 0.004) - 0.0035), p.z + 0.02), GOLD);
		neu(max(abs(v - 0.002) - 0.004, abs(p.y - 0.062 - 0.022 * smoothstep(0.0, 1.0, abs(a)) + 0.03 * exp(-a * a * 9.0)) - 0.0035), GOLD); // Stirnbogen
		neu(max(abs(v - 0.001) - 0.004, abs(p.y + 0.121) - 0.005), GOLD);
		neu(busch(p, 0.108, 0.122, 0.6, 3.72, 0.012, 0.06), GOLD);
		neu(busch(p, 0.120, 0.212, 0.55, 3.75, 0.020, 0.06), FARBE);
	} else if (pc.gestalt == ATHENE) {
		gesicht(p, true);
		vec3 h = p - vec3(0, 0.045, 0.022);
		float haar = ell(p, vec3(0, 0.043, 0.026), vec3(0.094, 0.096, 0.106));
		float stirn = smoothstep(-0.035, -0.06, p.z) * (0.052 - p.y - 0.03 * abs(p.x) / 0.07);
		haar = haar - 0.0035 * sin(a * 30.0 + sin(p.y * 60.0) * 1.4) + max(stirn, 0.0) * 1.2;
		neu(smin(haar, d + 0.002, 0.003), DUNKEL);
		if (d > haar - 0.001) st = DUNKEL; else st = HELL;
		float zopf = kap(p, vec3(0, -0.01, 0.105), vec3(0, -0.2, 0.115), 0.036, 0.02) - 0.004 * sin(p.y * 120.0 + p.x * 90.0);
		neu(zopf, DUNKEL);
		neu(kap(q, vec3(0.082, 0.01, -0.01), vec3(0.07, -0.14, -0.005), 0.014, 0.008) - 0.003 * sin(p.y * 130.0), DUNKEL);
		// Helm in den Nacken geschoben
		vec3 k = p - vec3(0, 0.085, 0.03);
		k.yz *= dreh(-0.36);
		float v = ell(k, vec3(0), vec3(0.113, 0.1, 0.128));
		float unten = -0.022 - k.y;
		float s = max(max(v, -(v + 0.010)), unten);
		neu(s, DUNKEL);
		neu(max(abs(v) - 0.005, abs(unten + 0.004) - 0.005), GOLD);
		// hochgeschobenes Visier
		float vis = max(max(abs(ell(k, vec3(0, -0.004, -0.012), vec3(0.106, 0.092, 0.146))) - 0.005, k.z + 0.06), abs(k.y - 0.012) - 0.034);
		vis = max(vis, -(length(vec2(abs(k.x) - 0.036, (k.y - 0.012) * 1.7)) - 0.02));
		neu(vis, DUNKEL);
		neu(busch(p, 0.108, 0.121, 0.75, 3.5, 0.010, 0.082), GOLD);
		neu(busch(p, 0.119, 0.2, 0.75, 3.5, 0.018, 0.082), FARBE);
	} else if (pc.gestalt == CAESAR) {
		gesicht(p, false);
		mulde(kap(q, vec3(0.03, -0.024, -0.1), vec3(0.036, -0.058, -0.088), 0.002, 0.002), 0.008); // Falte neben der Nase
		float haar = ell(p, vec3(0, 0.046, 0.024), vec3(0.092, 0.095, 0.107));
		float stirn = smoothstep(-0.03, -0.06, p.z) * (0.062 - 0.006 * sin(a * 17.0) - p.y);
		float seite = max(0.0, -0.02 - p.y) * step(p.z, 0.02);
		haar = haar - 0.006 * locken(p - vec3(0, 0.046, 0.024), 5.0) + (max(stirn, 0.0) + seite) * 1.3;
		if (haar < d) { d = haar; st = DUNKEL; } else d = smin(d, haar, 0.002);
		for (int i = 0; i < 15; i++) for (int e = 0; e < 2; e++) { // Lorbeer
			float w = mix(0.18, 2.75, float(i) / 14.0) * (e == 0 ? 1.0 : -1.0);
			vec3 o = vec3(sin(w) * 0.103, 0.072 - 0.012 * abs(w) + 0.006 * float(i % 2 * 2 - 1), 0.022 - cos(w) * 0.121);
			vec3 l = p - o;
			l.xz *= dreh(-w);
			l.xy *= dreh((e == 0 ? 1.0 : -1.0) * (0.95 + 0.4 * float(i % 2)));
			neu(ell(l, vec3(0, 0.008, -0.003), vec3(0.0095, 0.025, 0.0045)), GOLD);
		}
	} else if (pc.gestalt == MEDUSA) {
		gesicht(p, true);
		float haar = ell(p, vec3(0, 0.05, 0.026), vec3(0.09, 0.092, 0.102));
		haar += max(0.0, smoothstep(-0.03, -0.06, p.z) * (0.06 - p.y)) * 1.3;
		haar -= 0.003 * sin(a * 24.0 + p.y * 70.0);
		if (haar < d) { d = haar; st = DUNKEL; }
		for (int i = 0; i < 17; i++) {
			float w = (float(i) / 16.0 - 0.5) * 4.3;
			float lage = float(i % 3);
			float y = lage == 0.0 ? 0.105 : (lage == 1.0 ? -0.01 : -0.11);
			float r = lage == 0.0 ? 0.148 : (lage == 1.0 ? 0.176 : 0.160);
			float z = i % 2 == 0 ? 0.3 : -0.3;
			vec3 vor = vec3(sin(w) * 0.05, 0.085, 0.02 + cos(w) * 0.05);
			float rohr = 1e3;
			for (int e = 1; e <= 9; e++) {
				float u = float(e) / 9.0;
				float ww = w + z * sin(u * 7.5) * (0.35 + 0.4 * u) * (abs(w) > 1.7 ? 0.35 : 1.0);
				float rr = mix(0.055, r, smoothstep(0.0, 0.75, u)) + 0.012 * sin(u * 9.0 + float(i));
				vec3 n = vec3(sin(ww) * rr, mix(0.09, y, smoothstep(0.15, 1.0, u)) + 0.018 * sin(u * 8.0 + float(i) * 1.7), 0.02 + cos(ww) * rr * 0.92);
				if (w * w > 5.0 && n.z < -0.02) n.z = mix(n.z, -0.02, 0.0);
				rohr = min(rohr, kap(p, vor, n, mix(0.0165, 0.0125, u), mix(0.016, 0.0115, u)));
				if (e == 9) {
					vec3 ri = normalize(n - vor + vec3(sin(ww), 0.2, cos(ww)) * 0.02);
					float ko = kap(p, n, n + ri * 0.024, 0.0165, 0.0085);
					vec3 s = normalize(cross(ri, vec3(0, 1, 0)));
					ko = min(ko, min(length(p - n - ri * 0.008 - s * 0.011 - vec3(0, 0.009, 0)), length(p - n - ri * 0.008 + s * 0.011 - vec3(0, 0.009, 0))) - 0.0045);
					neu(ko, FARBE);
				}
				vor = n;
			}
			rohr -= 0.0012 * sin(dot(p, vec3(320.0, 260.0, 300.0)));
			neu(rohr, DUNKEL);
		}
	} else {
		d = ell(q, vec3(0, 0.03, 0.02), vec3(0.092, 0.1, 0.106));
		st = HELL;
		weich(kap(p, vec3(0, -0.02, 0.03), vec3(0, -0.17, 0.05), 0.085, 0.1), 0.04);
		weich(kap(p, vec3(0, 0.0, -0.05), vec3(0, -0.056, -0.155), 0.072, 0.046), 0.04);
		weich(ell(q, vec3(0, -0.062, -0.18), vec3(0.05, 0.036, 0.03)), 0.02);
		weich(ell(q, vec3(0, -0.096, -0.14), vec3(0.034, 0.02, 0.05)), 0.016);
		mulde(kap(q, vec3(0, -0.086, -0.205), vec3(0.045, -0.080, -0.14), 0.0025, 0.002), 0.006);
		weich(ell(q, vec3(0.024, -0.05, -0.2), vec3(0.016, 0.013, 0.012)), 0.008);
		mulde(ell(q, vec3(0.024, -0.053, -0.212), vec3(0.008, 0.006, 0.012)), 0.005);
		mulde(ell(q, vec3(0.056, 0.014, -0.088), vec3(0.02, 0.014, 0.018)), 0.012);
		weich(kap(q, vec3(0.02, 0.043, -0.098), vec3(0.082, 0.036, -0.058), 0.014, 0.012), 0.016);
		weich(length(q - vec3(0.054, 0.013, -0.074)) - 0.0145, 0.003);
		float lid = max(length(q - vec3(0.054, 0.013, -0.074)) - 0.0172, -ell(q, vec3(0.057, 0.011, -0.09), vec3(0.0125, 0.0055, 0.02)));
		weich(lid, 0.004);
		for (int i = 0; i < 3; i++) mulde(kap(q, vec3(0.0, 0.01 - 0.018 * i, -0.112 - 0.018 * i), vec3(0.03, 0.013 - 0.018 * i, -0.102 - 0.018 * i), 0.0015, 0.001), 0.007);
		// Stirnlocken und Mähne
		float ma = ell(p, vec3(0, 0.085, 0.0), vec3(0.075, 0.055, 0.088));
		ma = min(ma, ell(p, vec3(0, 0.0, 0.085), vec3(0.085, 0.13, 0.06)));
		ma -= 0.010 * locken(p, 5.5);
		if (ma < d) { d = ma; st = DUNKEL; }
		// Ohren und Hörner
		vec3 o = q - vec3(0.125, 0.028, 0.022);
		o.xy *= dreh(-0.22);
		float ohr = ell(o, vec3(0), vec3(0.052, 0.022, 0.014));
		neu(smax(ohr, -ell(o, vec3(0.006, 0.0, -0.013), vec3(0.036, 0.012, 0.010)), 0.004), HELL);
		vec3 vor = vec3(0.066, 0.082, 0.005);
		for (int e = 1; e <= 10; e++) {
			float u = float(e) / 10.0;
			vec3 n = vec3(0.066 + 0.152 * sin(u * 1.75) , 0.082 + 0.03 * u + 0.165 * u * u, 0.005 - 0.07 * u * u);
			float rr = mix(0.034, 0.0045, pow(u, 1.1));
			float horn = kap(q, vor, n, mix(0.034, 0.0045, pow(u - 0.1, 1.1)), rr) - 0.0014 * sin(u * 60.0 + length(q - n) * 200.0) * step(u, 0.55);
			if (e <= 7) neu(horn, DUNKEL); else neu(horn, FARBE);
			vor = n;
		}
		neu(ring(q * vec3(1, 1, 1), vec3(0.066, 0.082, 0.005), 0.0, 0.0) , DUNKEL);
		vec3 g = p - vec3(0, -0.083, -0.208);
		neu(length(vec2(length(g.xy) - 0.018, g.z)) - 0.0036, GOLD); // Nasenring
	}
}

// ---------- Hüfte ----------
void huefte(vec3 p) {
	bool frau = pc.gestalt == ATHENE || pc.gestalt == MEDUSA;
	float b = frau ? 0.95 : 1.0;
	vec3 q = vec3(abs(p.x) / b, p.yz);
	float a = atan(p.x, -p.z);
	d = ell(q, vec3(0, 0.03, 0), vec3(0.142, 0.115, 0.105));
	st = HELL;
	weich(ell(q, vec3(0.068, -0.035, 0.05), vec3(0.075, 0.08, 0.07)), 0.03);
	weich(ell(q, vec3(0.09, -0.02, -0.01), vec3(0.075, 0.09, 0.085)), 0.03);
	float gurt = d;
	vec3 e = vec3(p.x / (0.166 * b), 0, p.z / 0.13);
	float r = length(e.xz);
	if (pc.gestalt == HOPLIT) {
		for (int lage = 0; lage < 2; lage++) { // zwei Reihen Lederstreifen
			float n = 18.0;
			float w = a * n / 6.28318 + 0.5 * float(lage);
			float nr = floor(w);
			float f = (fract(w) - 0.5);
			float unten = lage == 0 ? -0.15 : -0.09;
			float weit = (r - 1.0) * 0.145 + (p.y - 0.06) * 0.17 - 0.012 * float(lage);
			float s = max(abs(weit) - 0.0055, abs(f) * 6.28318 / n * 0.17 - 0.0265);
			s = smax(s, max(unten - p.y - 0.0, p.y - 0.08), 0.006);
			neu(s, mod(nr, 2.0) < 0.5 ? FARBE : DUNKEL);
			neu(length(vec3(weit - 0.004, f * 6.28318 / n * 0.17, p.y - unten - 0.02)) - 0.0075, GOLD);
		}
	} else if (pc.gestalt == MINOTAUR) {
		for (int i = 0; i < 2; i++) {
			float s = i == 0 ? -1.0 : 1.0;
			float w = 0.006 * sin(p.x * 95.0 + p.y * 6.0) * smoothstep(0.08, -0.1, p.y);
			float t = max(abs(p.z - s * (0.125 + 0.03 * smoothstep(0.08, -0.22, p.y)) - w) - 0.008, abs(p.x) - 0.088 - 0.012 * smoothstep(0.05, -0.2, p.y));
			neu(smax(t, max(p.y - 0.08, -0.235 - 0.03 * cos(p.x * 18.0) - p.y), 0.006), FARBE);
			neu(max(t - 0.003, abs(p.y + 0.215 + 0.03 * (cos(p.x * 18.0) - 1.0)) - 0.007), GOLD);
		}
		float fell = 0.006 * abs(sin(a * 22.0 + sin(p.y * 60.0) * 1.3));
		neu(max(gurt - 0.006 - fell, p.y + 0.03 - 0.02 * sin(a * 9.0)), DUNKEL);
	} else {
		float lang = frau ? -0.26 : -0.17;
		float weit = (r - 1.0) * 0.145 - 0.012 + p.y * (frau ? 0.13 : 0.17) - falten(p, frau ? 13.0 : 11.0, 0.02) * smoothstep(0.1, -0.12, p.y);
		float rock = smax(weit, max(lang - 0.012 * sin(a * 5.0) - p.y, p.y - 0.09), 0.006);
		neu(rock, HELL);
		if (pc.gestalt == CAESAR) {
			vec3 s = p - vec3(0, -0.01, 0);
			s.xy *= dreh(0.5);
			neu(smax(abs(weit - 0.008) - 0.012 - 0.005 * abs(sin(s.y * 100.0)), abs(s.y) - 0.03, 0.012), FARBE);
		}
	}
	float g = (r - 1.0) * 0.145 - 0.004;
	neu(smax(max(g - 0.006, -(g + 0.02)), abs(p.y - 0.085) - 0.021, 0.006), FARBE);
	neu(max(abs(g - 0.004) - 0.005, abs(abs(p.y - 0.085) - 0.021) - 0.0035), GOLD);
	neu(ell(p, vec3(0, 0.085, -0.142), vec3(0.026, 0.024, 0.012)), GOLD);
}

// ---------- Beine ----------
void schenkel(vec3 p) {
	bool frau = pc.gestalt == ATHENE || pc.gestalt == MEDUSA;
	float f = frau ? 0.9 : (pc.gestalt == MINOTAUR ? 1.2 : 1.0);
	vec3 q = p / vec3(f, 1, f);
	d = kap(q, vec3(0, 0.0, 0), vec3(0, -0.43, 0), 0.085, 0.052);
	st = HELL;
	weich(ell(q, vec3(0.03, -0.2, -0.035), vec3(0.042, 0.15, 0.042)), 0.02);
	weich(ell(q, vec3(-0.03, -0.24, -0.034), vec3(0.036, 0.14, 0.038)), 0.018);
	weich(ell(q, vec3(0, -0.2, 0.038), vec3(0.055, 0.16, 0.04)), 0.03);
	weich(ell(q, vec3(0.02, -0.375, -0.034), vec3(0.022, 0.035, 0.02)), 0.016);
	weich(ell(q, vec3(-0.024, -0.37, -0.034), vec3(0.022, 0.038, 0.02)), 0.016);
	weich(ell(q, vec3(0, -0.435, -0.022), vec3(0.034, 0.034, 0.034)), 0.02);
	d *= 0.9;
	if (pc.gestalt == MINOTAUR) {
		float a = atan(p.x, -p.z);
		float z = 0.011 * abs(sin(a * 9.0 + sin(p.y * 40.0) * 1.2)) + 0.009 * abs(sin(p.y * 42.0 + a * 2.0 + rausch(p * 25.0) * 3.0));
		d -= z;
		st = DUNKEL;
	}
	if (frau || pc.gestalt == CAESAR) {
		float unten = frau ? -0.47 : -0.35;
		float w = length(p.xz / vec2(0.95, 1.05));
		float tief = falten(p + vec3(0.01, 0, 0.0), frau ? 7.0 : 6.0, 0.02) * smoothstep(0.02, -0.25, p.y);
		float weit = w - mix(0.108, frau ? 0.138 : 0.145, smoothstep(0.0, unten, p.y)) - tief + 0.008;
		neu(smax(weit, max(unten - p.y, p.y - 0.05), 0.008), HELL);
		if (!frau) {
			neu(max(abs(weit - 0.001) - 0.004, abs(p.y - unten - 0.022) - 0.014), FARBE);
			neu(max(abs(weit - 0.002) - 0.004, abs(p.y - unten - 0.04) - 0.0035), GOLD);
		}
	}
}

void wade(vec3 p) {
	bool frau = pc.gestalt == ATHENE || pc.gestalt == MEDUSA;
	float a = atan(p.x, -p.z);
	d = kap(p, vec3(0, 0.0, 0), vec3(0, -0.4, 0.006), 0.05, 0.031);
	st = HELL;
	weich(ell(p, vec3(0, 0.0, -0.018), vec3(0.04, 0.045, 0.04)), 0.02);
	weich(ell(p, vec3(0.014, -0.13, 0.028), vec3(0.034, 0.095, 0.036)), 0.022);
	weich(ell(p, vec3(-0.016, -0.145, 0.026), vec3(0.032, 0.1, 0.036)), 0.02);
	weich(kap(p, vec3(0, -0.05, -0.032), vec3(0, -0.36, -0.018), 0.014, 0.012), 0.025);
	if (pc.gestalt == MINOTAUR) {
		float zotte = 0.012 * abs(sin(a * 8.0 + sin(p.y * 45.0))) + 0.008 * abs(sin(p.y * 40.0 + a * 3.0));
		float fell = kap(p, vec3(0, 0.0, 0), vec3(0, -0.2, 0.01), 0.062, 0.05) ;
		fell = smin(fell, kap(p, vec3(0, -0.2, 0.01), vec3(0, -0.385, -0.004), 0.044, 0.068), 0.03) - zotte;
		neu(fell, DUNKEL);
		vec3 q = p - vec3(0, -0.43, -0.022);
		float huf = max(length(q.xz / vec2(1.0, 1.25)) - mix(0.062, 0.084, smoothstep(0.045, -0.045, q.y)), abs(q.y) - 0.045);
		huf = smax(huf, -(max(abs(q.x) - 0.006, q.z + 0.03)), 0.01);
		neu(huf, SCHWARZ);
		return;
	}
	vec3 k = vec3(abs(p.x), p.yz);
	weich(ell(k, vec3(0.03, -0.4, 0.008), vec3(0.012, 0.016, 0.014)), 0.012); // Knöchel
	weich(ell(p, vec3(0, -0.435, 0.035), vec3(0.03, 0.03, 0.03)), 0.02);
	weich(kap(p, vec3(0, -0.405, -0.005), vec3(0.002, -0.443, -0.1), 0.032, 0.02), 0.025);
	weich(ell(p, vec3(0, -0.445, -0.06), vec3(0.04, 0.018, 0.07)), 0.02);
	for (int i = 0; i < 5; i++) {
		float x = -0.03 + 0.0155 * float(i);
		float l = i == 0 ? 0.0 : 0.007 * abs(float(i) - 1.0);
		weich(kap(p, vec3(x * 0.85, -0.445, -0.105), vec3(x, -0.452, -0.143 + l), 0.0105, i == 0 ? 0.0115 : 0.0085), 0.006);
	}
	// Sandale
	vec3 s = p - vec3(0, -0.4655, -0.045);
	float form = length(vec2(s.x / (0.046 - 0.006 * smoothstep(-0.02, 0.08, s.z)), max(abs(s.z) - 0.066, 0.0) / 0.046)) - 1.0;
	float fuss = d;
	neu(max(form * 0.044, abs(s.y) - 0.0085), DUNKEL);
	float riemen = min(abs(p.z + 0.093 - 0.1 * abs(p.x)), abs(p.z + 0.045 + 0.2 * abs(p.x))) - 0.008;
	neu(max(max(abs(fuss - 0.002) - 0.004, riemen), -p.y - 0.462), FARBE);
	neu(max(max(abs(fuss - 0.002) - 0.004, abs(p.y + 0.392 + 0.25 * p.z) - 0.008), 0.0 - 1.0), FARBE);
	if (!frau) { // Beinschiene mit Knieform
		float bein = fuss;
		float sch = max(bein - 0.009, -(bein + 0.001));
		float vorn = p.z - 0.012 + 0.02 * smoothstep(-0.12, -0.3, p.y);
		float rand = max(vorn, max(p.y - 0.05 + 0.3 * abs(p.x), -0.355 - p.y));
		neu(smax(sch, rand, 0.005), DUNKEL);
		neu(max(abs(bein - 0.008) - 0.0045, max(rand, -rand - 0.009)), GOLD);
		neu(max(abs(bein - 0.009) - 0.004, abs(length((p.xy - vec2(0, 0.0)) * vec2(1, 0.9)) - 0.026) - 0.003) + step(0.0, p.z), GOLD);
	} else { // langes Gewand
		float w = length((p.xz - vec2(0, 0.0)) / vec2(0.95, 1.05));
		float tief = falten(p + vec3(0.01, 0, 0.0), 7.0, 0.022) * mix(0.8, 1.2, smoothstep(0.0, -0.3, p.y));
		float weit = w - mix(0.128, 0.142, smoothstep(0.02, -0.3, p.y)) - tief + 0.008;
		float unten = -0.31 - 0.008 * sin(a * 5.0);
		neu(smax(weit, max(unten - p.y, p.y - 0.012), 0.008), HELL);
		neu(max(abs(weit - 0.001) - 0.004, abs(p.y - unten - 0.024) - 0.015), FARBE);
		neu(max(abs(weit - 0.002) - 0.004, abs(p.y - unten - 0.044) - 0.0035), GOLD);
	}
}

// ---------- Arme: entlang +y vom Gelenk weg, vorn/oben ist -z ----------
float dick() { return pc.gestalt == ATHENE || pc.gestalt == MEDUSA ? 0.84 : (pc.gestalt == MINOTAUR ? 1.17 : 1.0); }

void oberarm(vec3 p) {
	float f = dick();
	vec3 q = p / vec3(f, 1, f);
	d = kap(q, vec3(0), vec3(0, 0.265, 0), 0.05, 0.036);
	st = HELL;
	weich(ell(q, vec3(0, 0.035, 0), vec3(0.062, 0.075, 0.062)), 0.03);
	weich(ell(q, vec3(0.0, 0.15, -0.022), vec3(0.036, 0.075, 0.034)), 0.014);
	weich(ell(q, vec3(0.012, 0.14, 0.024), vec3(0.036, 0.085, 0.034)), 0.016);
	weich(ell(q, vec3(0, 0.262, 0.012), vec3(0.034, 0.03, 0.032)), 0.015);
	d *= 0.85;
	float haut = d;
	float a = atan(p.x, -p.z);
	if (pc.gestalt == HOPLIT) { // Lederstreifen am Ärmel
		float n = 9.0;
		float w = a * n / 6.28318;
		float s = max(abs(haut - 0.010 - p.y * 0.05) - 0.005, abs(fract(w) - 0.5) * 6.28318 / n * 0.065 - 0.019);
		neu(smax(s, max(-0.02 - p.y, p.y - 0.115), 0.005), mod(floor(w), 2.0) < 0.5 ? DUNKEL : HELL);
	} else if (pc.gestalt == CAESAR) {
		float e = haut - 0.010 - falten(p.xzy.xzy, 6.0, 0.012);
		neu(smax(max(e, -e - 0.012), max(-0.05 - p.y, p.y - 0.13), 0.006), HELL);
		neu(max(abs(e - 0.001) - 0.004, abs(p.y - 0.118) - 0.008), FARBE);
	} else {
		neu(max(abs(haut - 0.004) - 0.005, abs(p.y - 0.135) - 0.011), GOLD); // Reif
	}
	if (pc.gestalt == MINOTAUR) neu(smax(haut - 0.004 - 0.01 * abs(sin(a * 9.0 + sin(p.y * 50.0))), p.y - 0.07 + 0.012 * sin(a * 7.0), 0.01), DUNKEL);
}

void unterarm(vec3 p) {
	float f = dick();
	vec3 q = p / vec3(f, 1, f);
	d = kap(q, vec3(0), vec3(0, 0.23, 0), 0.037, 0.025);
	st = HELL;
	weich(ell(q, vec3(0.012, 0.065, -0.008), vec3(0.036, 0.07, 0.036)), 0.018);
	weich(ell(q, vec3(-0.014, 0.08, 0.006), vec3(0.03, 0.075, 0.033)), 0.018);
	d *= 0.85;
	float haut = d;
	// Faust: Handrücken und vier gekrümmte Finger, der Daumen darüber
	vec3 h = p - vec3(0, 0.272, 0);
	weich(box(h, vec3(0, -0.012, 0.0), vec3(0.019, 0.034, 0.036), 0.014), 0.014);
	for (int i = 0; i < 4; i++) {
		float z = -0.029 + 0.0195 * float(i);
		float kl = i == 3 ? 0.9 : 1.0;
		vec3 k0 = vec3(0.014, 0.016, z), k1 = vec3(0.004, 0.040 * kl, z), k2 = vec3(-0.026, 0.036 * kl, z), k3 = vec3(-0.036, 0.012, z);
		weich(kap(h, k0, k1, 0.0105, 0.0102), 0.006);
		weich(kap(h, k1, k2, 0.0102, 0.0096), 0.004);
		weich(kap(h, k2, k3, 0.0096, 0.0085), 0.004);
	}
	weich(kap(h, vec3(0.0, -0.02, -0.036), vec3(-0.028, 0.008, -0.043), 0.012, 0.0105), 0.008);
	weich(kap(h, vec3(-0.028, 0.008, -0.043), vec3(-0.042, 0.016, -0.026), 0.0105, 0.009), 0.005);
	float a = atan(p.x, -p.z);
	if (pc.gestalt == HOPLIT || pc.gestalt == ATHENE || pc.gestalt == MINOTAUR) { // Armschiene
		neu(smax(max(haut - 0.008, -haut - 0.002), abs(p.y - 0.15) - 0.06, 0.005), pc.gestalt == MINOTAUR ? FARBE : DUNKEL);
		neu(max(abs(haut - 0.007) - 0.0045, abs(abs(p.y - 0.15) - 0.057) - 0.0045), GOLD);
		if (pc.gestalt != MINOTAUR) for (int i = 0; i < 3; i++) neu(max(abs(haut - 0.008) - 0.003, abs(p.y - 0.12 - 0.03 * float(i) - 0.006 * cos(a * 2.0)) - 0.002), GOLD);
	} else if (pc.gestalt == MEDUSA) { // gewundene Schlange als Armreif
		float w = fract((p.y - 0.12) / 0.032 - a / 6.28318) - 0.5;
		neu(max(length(vec2(haut - 0.002, w * 0.032)) - 0.0075, abs(p.y - 0.16) - 0.05), GOLD);
	} else {
		neu(max(abs(haut - 0.003) - 0.005, abs(p.y - 0.2) - 0.012), GOLD);
	}
}

float form(vec3 p) {
	if (pc.teil == 0) rumpf(p);
	else if (pc.teil == 1) kopf(p);
	else if (pc.teil == 2) huefte(p);
	else if (pc.teil == 3) schenkel(p);
	else if (pc.teil == 4) wade(p);
	else if (pc.teil == 5) oberarm(p);
	else unterarm(p);
	return d;
}

vec3 gefaelle(vec3 p, float h) {
	const vec2 k = vec2(1, -1);
	return normalize(k.xyy * form(p + k.xyy * h) + k.yyx * form(p + k.yyx * h) + k.yxy * form(p + k.yxy * h) + k.xxx * form(p + k.xxx * h));
}

int platz(ivec3 c) { return c.x + pc.n.x * (c.y + pc.n.y * c.z); }

void main() {
	ivec3 c = ivec3(gl_GlobalInvocationID);
	float g = pc.von.w;
	if (any(greaterThanEqual(c, pc.n))) return;
	if (pc.gang == 0) {
		feld[platz(c)] = form(pc.von.xyz + vec3(c) * g);
		return;
	}
	if (any(greaterThanEqual(c, pc.n - 1))) return;
	float w[8];
	int innen = 0;
	for (int i = 0; i < 8; i++) {
		w[i] = feld[platz(c + ivec3(i & 1, (i >> 1) & 1, (i >> 2) & 1))];
		if (w[i] < 0.0) innen++;
	}
	if (innen == 0 || innen == 8) return;
	vec3 s = vec3(0);
	float zahl_ = 0.0;
	for (int i = 0; i < 8; i++) for (int ax = 0; ax < 3; ax++) {
		int j = i | (1 << ax);
		if (j == i || (w[i] < 0.0) == (w[j] < 0.0)) continue;
		vec3 a = vec3(i & 1, (i >> 1) & 1, (i >> 2) & 1);
		vec3 b = vec3(j & 1, (j >> 1) & 1, (j >> 2) & 1);
		s += mix(a, b, w[i] / (w[i] - w[j]));
		zahl_ += 1.0;
	}
	vec3 start = pc.von.xyz + (vec3(c) + s / zahl_) * g;
	vec3 p = start;
	for (int i = 0; i < 3; i++) p -= gefaelle(p, g * 0.25) * clamp(form(p), -g * 0.4, g * 0.4);
	p = clamp(p, start - g * 0.6, start + g * 0.6);
	vec3 nor = gefaelle(p, g * 0.35);
	form(p - nor * 0.0008);
	int m = st;
	float offen = 0.0;
	float gew = 0.0;
	for (int i = 1; i <= 5; i++) {
		float h = 0.004 * pow(1.9, float(i - 1));
		float x = 1.0 / float(i);
		offen += clamp(form(p + nor * h) / h, 0.0, 1.0) * x;
		gew += x;
	}
	int kanten = 0; // Kanten vom Ursprung der Zelle aus, 1 = innen liegt der Ursprung
	for (int ax = 0; ax < 3; ax++) {
		int j = 1 << ax;
		if ((w[0] < 0.0) != (w[j] < 0.0)) kanten |= (1 << ax) | (w[0] < 0.0 ? (8 << ax) : 0);
	}
	uint nr = atomicAdd(zahl, 1u);
	if (int(nr) >= pc.platz) return;
	ecken[nr].ort = vec4(p, intBitsToFloat(platz(c)));
	ecken[nr].normale = vec4(nor, intBitsToFloat(kanten));
	ecken[nr].stoff = vec4(float(m), offen / gew, 0, 0);
}
