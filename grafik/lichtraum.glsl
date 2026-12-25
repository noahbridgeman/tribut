#[compute]
#version 450
// Umgebungslicht einer Karte als Raster im Raum: Jeder Punkt schickt Strahlen in alle Richtungen und sammelt Himmel,
// besonnte Wände und Lampen ein. Mehrere Durchgänge ergeben mehrfach zurückgeworfenes Licht.
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;

struct Kasten { vec4 a; vec4 b; vec4 farbe; }; // a.w: 1 = Zylinder um y, b.w: Drehung um die eigene Mitte
struct Lampe { vec4 ort; vec4 farbe; }; // ort.w = Reichweite
layout(set = 0, binding = 0, std430) readonly buffer K { Kasten kasten[]; };
layout(set = 0, binding = 1, std430) readonly buffer L { Lampe lampe[]; };
layout(set = 0, binding = 2, std140) uniform U {
	vec4 von; // w = Maß einer Zelle
	vec4 sonne; // Richtung zum Licht
	vec4 sonnenfarbe;
	vec4 oben;
	vec4 mitte;
	vec4 rand;
	vec4 grund;
	vec4 zahl; // Kästen, Lampen, Strahlen
	vec4 mass;
} u;
layout(set = 0, binding = 3, rgba16f) uniform restrict writeonly image3D aus_r;
layout(set = 0, binding = 4, rgba16f) uniform restrict writeonly image3D aus_g;
layout(set = 0, binding = 5, rgba16f) uniform restrict writeonly image3D aus_b;
layout(set = 0, binding = 6) uniform sampler3D ein_r;
layout(set = 0, binding = 7) uniform sampler3D ein_g;
layout(set = 0, binding = 8) uniform sampler3D ein_b;
layout(push_constant) uniform P { int gang; int schicht; int x; int y; } p;

// In das eigene Maß eines schrägen Kastens und zurück
vec3 drehe(vec3 v, float w) {
	float c = cos(w), s = sin(w);
	return vec3(v.x * c - v.z * s, v.y, v.x * s + v.z * c);
}

bool schneide(int i, vec3 o, vec3 inv, vec3 d, float bis, out float t, out vec3 n) {
	float w0 = kasten[i].b.w;
	if (w0 != 0.0) {
		vec3 m0 = (kasten[i].a.xyz + kasten[i].b.xyz) * 0.5;
		o = m0 + drehe(o - m0, w0);
		d = drehe(d, w0);
		inv = 1.0 / (d + vec3(equal(d, vec3(0.0))) * 1e-7);
	}
	vec3 t1 = (kasten[i].a.xyz - o) * inv;
	vec3 t2 = (kasten[i].b.xyz - o) * inv;
	vec3 lo = min(t1, t2);
	vec3 hi = max(t1, t2);
	float rein = max(lo.x, max(lo.y, lo.z));
	float raus = min(hi.x, min(hi.y, hi.z));
	if (rein > raus || raus < 0.0 || rein >= bis) return false;
	t = rein;
	n = rein == lo.x ? vec3(-sign(d.x), 0, 0) : (rein == lo.y ? vec3(0, -sign(d.y), 0) : vec3(0, 0, -sign(d.z)));
	if (w0 != 0.0) n = drehe(n, -w0);
	if (kasten[i].a.w > 0.5) {
		vec3 m = (kasten[i].a.xyz + kasten[i].b.xyz) * 0.5;
		float r = (kasten[i].b.x - kasten[i].a.x) * 0.45;
		vec2 q = o.xz - m.xz;
		float a = dot(d.xz, d.xz);
		float b = dot(q, d.xz);
		float w = b * b - a * (dot(q, q) - r * r);
		if (w < 0.0 || a < 1e-6) return false;
		float z = (-b - sqrt(w)) / a;
		if (z > raus) return false;
		if (z > rein) {
			t = z;
			n = normalize(vec3(q.x + d.x * z, 0.0, q.y + d.z * z));
		}
	}
	return t > 0.0;
}

bool verdeckt(vec3 o, vec3 d, float weit) {
	vec3 inv = 1.0 / (d + vec3(equal(d, vec3(0.0))) * 1e-7);
	float t;
	vec3 n;
	for (int i = 0; i < int(u.zahl.x); i++)
		if (schneide(i, o, inv, d, weit, t, n)) return true;
	return false;
}

vec3 himmel(vec3 d) {
	vec3 c = mix(u.rand.rgb, u.mitte.rgb, smoothstep(0.0, 0.22, d.y));
	c = mix(c, u.oben.rgb, smoothstep(0.15, 0.85, d.y));
	return mix(c, u.grund.rgb, smoothstep(0.0, -0.06, d.y));
}

vec3 raum(vec3 o, vec3 n) {
	vec3 q = (o + n * u.von.w * 0.6 - u.von.xyz) / u.mass.xyz;
	vec4 s = vec4(1.0, 2.0 * n);
	return max(vec3(dot(textureLod(ein_r, q, 0.0), s), dot(textureLod(ein_g, q, 0.0), s), dot(textureLod(ein_b, q, 0.0), s)), 0.0);
}

vec3 leuchtet(vec3 o, vec3 n, vec3 farbe) {
	vec3 e = vec3(0.0);
	float c = dot(n, u.sonne.xyz);
	if (c > 0.0 && !verdeckt(o, u.sonne.xyz, 200.0)) e += u.sonnenfarbe.rgb * c;
	for (int i = 0; i < int(u.zahl.y); i++) {
		vec3 w = lampe[i].ort.xyz - o;
		float l = length(w);
		if (l > lampe[i].ort.w) continue;
		w /= l;
		float k = max(dot(n, w), 0.0) * pow(max(1.0 - pow(l / lampe[i].ort.w, 4.0), 0.0), 2.0) / max(l, 0.25);
		if (k > 0.002 && !verdeckt(o, w, l - 0.35)) e += lampe[i].farbe.rgb * k;
	}
	if (p.gang > 0) e += raum(o, n);
	return e * farbe;
}

void main() {
	ivec3 z = ivec3(gl_GlobalInvocationID) + ivec3(0, 0, p.schicht);
	if (any(greaterThanEqual(z, imageSize(aus_r)))) return;
	vec3 o = u.von.xyz + (vec3(z) + 0.5) * u.von.w;
	// Punkte in Wänden rutschen zur nächsten Außenseite, damit die Mischung dort nicht dunkel wird
	for (int runde = 0; runde < 3; runde++) {
		bool drin = false;
		for (int i = 0; i < int(u.zahl.x); i++) {
			vec3 m0 = (kasten[i].a.xyz + kasten[i].b.xyz) * 0.5;
			float w0 = kasten[i].b.w;
			if (w0 != 0.0) o = m0 + drehe(o - m0, w0);
			vec3 a = o - kasten[i].a.xyz;
			vec3 b = kasten[i].b.xyz - o;
			if (any(lessThan(a, vec3(0.0))) || any(lessThan(b, vec3(0.0)))) {
				if (w0 != 0.0) o = m0 + drehe(o - m0, -w0);
				continue;
			}
			float m = min(min(min(a.x, b.x), min(a.z, b.z)), b.y);
			if (m == b.y) o.y += b.y + 0.04;
			else if (m == a.x) o.x -= a.x + 0.04;
			else if (m == b.x) o.x += b.x + 0.04;
			else if (m == a.z) o.z -= a.z + 0.04;
			else o.z += b.z + 0.04;
			if (w0 != 0.0) o = m0 + drehe(o - m0, -w0);
			drin = true;
		}
		if (!drin) break;
	}
	o.y = max(o.y, 0.04);
	mat3x4 sh = mat3x4(0.0);
	int zahl = int(u.zahl.z);
	for (int k = 0; k < zahl; k++) {
		float y = 1.0 - 2.0 * (float(k) + 0.5) / float(zahl);
		float w = float(k) * 2.399963;
		vec3 d = vec3(cos(w) * sqrt(1.0 - y * y), y, sin(w) * sqrt(1.0 - y * y));
		vec3 inv = 1.0 / (d + vec3(equal(d, vec3(0.0))) * 1e-7);
		float best = 400.0;
		vec3 n = vec3(0, 1, 0);
		vec3 farbe = vec3(-1.0);
		float t;
		vec3 q;
		for (int i = 0; i < int(u.zahl.x); i++) {
			if (schneide(i, o, inv, d, best, t, q)) {
				best = t;
				n = q;
				farbe = kasten[i].farbe.rgb;
			}
		}
		if (d.y < 0.0 && -o.y / d.y < best) {
			best = -o.y / d.y;
			n = vec3(0, 1, 0);
			farbe = u.grund.rgb;
		}
		vec3 l = farbe.r < 0.0 ? himmel(d) * u.oben.w : leuchtet(o + d * best + n * 0.01, n, farbe);
		vec4 s = vec4(1.0, d) / float(zahl);
		sh[0] += l.r * s;
		sh[1] += l.g * s;
		sh[2] += l.b * s;
	}
	imageStore(aus_r, z, sh[0]);
	imageStore(aus_g, z, sh[1]);
	imageStore(aus_b, z, sh[2]);
}
