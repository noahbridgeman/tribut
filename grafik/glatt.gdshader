shader_type spatial;
// Ein Stoff ohne Fugen: Säulen, Balken, Bronze, Ton, Felsen. Das Bild liegt von drei Seiten auf und geht an Rundungen weich über.
#include "res://grafik/licht.gdshaderinc"

uniform vec3 farbe : source_color = vec3(0.9);
uniform float rau = 0.8;
uniform float metall = 0.0;
uniform float mass = 1.6;
uniform float tief = 1.0;
uniform float kraft = 0.0; // leuchtet von selbst
uniform bool satt = false; // Farbton der Ecken ist wie im Farbwähler gemeint
uniform bool faser = false; // Holz: UV.x nennt die Achse der Maserung, UV.y verschiebt das Bild je Balken
uniform sampler2D bild_f : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bild_n : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 wn;

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (satt) COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 nn = normalize(wn);
	vec3 w = pow(abs(nn), vec3(6.0));
	w /= w.x + w.y + w.z;
#if STUFE < 2
	w = step(vec3(max(w.x, max(w.y, w.z))), w);
#endif
	vec3 q = welt / mass;
	vec3 dx = dFdx(q);
	vec3 dy = dFdy(q);
	int achse = faser ? int(UV.x + 0.5) : -1;
	if (faser) q += zufall(vec2(floor(UV.y * 997.0), 3.0)) * 7.0;
	bvec3 l3 = bvec3(achse == 1, achse == 2, achse == 1); // auf dieser Seite Bild drehen
	vec4 bf = vec4(0.0);
	vec4 bn = vec4(0.0);
	vec3 kipp = vec3(0.0);
	if (w.x > 0.02) {
		vec4 t;
		bf += textureGrad(bild_f, l3.x ? q.yz : q.zy, l3.x ? dx.yz : dx.zy, l3.x ? dy.yz : dy.zy) * w.x;
#if STUFE > 0
		t = textureGrad(bild_n, l3.x ? q.yz : q.zy, l3.x ? dx.yz : dx.zy, l3.x ? dy.yz : dy.zy);
		bn += t * w.x;
		kipp += (l3.x ? vec3(0.0, t.x - 0.5, t.y - 0.5) : vec3(0.0, t.y - 0.5, t.x - 0.5)) * w.x;
#endif
	}
	if (w.y > 0.02) {
		bf += textureGrad(bild_f, l3.y ? q.zx : q.xz, l3.y ? dx.zx : dx.xz, l3.y ? dy.zx : dy.xz) * w.y;
#if STUFE > 0
		vec4 t = textureGrad(bild_n, l3.y ? q.zx : q.xz, l3.y ? dx.zx : dx.xz, l3.y ? dy.zx : dy.xz);
		bn += t * w.y;
		kipp += (l3.y ? vec3(t.y - 0.5, 0.0, t.x - 0.5) : vec3(t.x - 0.5, 0.0, t.y - 0.5)) * w.y;
#endif
	}
	if (w.z > 0.02) {
		bf += textureGrad(bild_f, l3.z ? q.yx : q.xy, l3.z ? dx.yx : dx.xy, l3.z ? dy.yx : dy.xy) * w.z;
#if STUFE > 0
		vec4 t = textureGrad(bild_n, l3.z ? q.yx : q.xy, l3.z ? dx.yx : dx.xy, l3.z ? dy.yx : dy.xy);
		bn += t * w.z;
		kipp += (l3.z ? vec3(t.y - 0.5, t.x - 0.5, 0.0) : vec3(t.x - 0.5, t.y - 0.5, 0.0)) * w.z;
#endif
	}
	vec3 n = nn;
	float mulde = 1.0;
	float rauh = rau;
#if STUFE > 0
	n = normalize(nn + kipp * (LOOK == 1 ? 0.6 : 2.0) * tief);
	mulde = mix(1.0, bn.a, min(tief, 1.0));
	rauh = clamp(rau + (bn.b - 0.5) * 0.5, 0.08, 1.0);
#endif
	vec3 c = farbe * COLOR.rgb;
	c *= mix(vec3(1.0), bf.rgb * 2.0, 0.9);
	float gross = rauschen(welt.xz * 0.7 + welt.y * 0.9);
	c *= 0.93 + 0.14 * gross;
	if (metall < 0.3) c *= mix(vec3(0.74, 0.68, 0.6), vec3(1.0), smoothstep(0.0, 0.5, welt.y + (gross - 0.5) * 0.4));
	vec4 l = raumlicht(welt, nn, n);
	IRRADIANCE = l;
	ALBEDO = c;
	METALLIC = metall;
	ROUGHNESS = rauh;
	SPECULAR = 0.45 * glanz_gedeckt(l) * mulde;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = mulde;
	AO_LIGHT_AFFECT = 0.4;
	EMISSION = farbe * COLOR.rgb * kraft;
}
