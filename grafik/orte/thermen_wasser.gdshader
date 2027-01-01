shader_type spatial;
render_mode specular_disabled, cull_disabled;
// Wasser der Thermen aus geformten Flächen: Jede Facette hat ihre eigene Farbe. Die Bewegung kommt aus der Form, nicht aus einer Textur.
// COLOR.a sagt, was es ist: 0 und 0.4 fallende Stränge (fein, kräftig), 0.2 Schaumknollen, 0.6 Tropfen, 0.8 Ringe, 1 stehendes Wasser
uniform vec3 sonne = vec3(0.0, 0.42, 0.9); // Richtung zur Sonne
varying vec3 w;
varying vec3 lage;
varying vec4 roh;
varying float kamm;
float welle(vec2 p) {
	return 0.45 * sin(p.x * 3.1 + p.y * 1.7 + TIME * 1.1) + 0.35 * sin(p.y * 4.3 - p.x * 2.2 - TIME * 1.4) + 0.3 * sin(p.x * 6.1 + p.y * 5.2 + TIME * 1.9);
}
void vertex() {
	roh = COLOR;
	kamm = 0.0;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (COLOR.a < 0.1 || (COLOR.a > 0.3 && COLOR.a < 0.5)) {  // Wülste laufen an den Strängen hinunter
		float p = w.y * 5.2 + TIME * 13.0 + COLOR.g * 6.283;
		kamm = 0.6 * sin(p) + 0.4 * sin(p * 0.53 + COLOR.g * 17.0);
		float frei = smoothstep(0.0, 0.25, COLOR.r);
		VERTEX += NORMAL * kamm * (COLOR.a < 0.1 ? 0.017 : 0.046) * frei;
		float s = w.y * 2.3 + TIME * 6.5 + COLOR.g * 6.283;  // dazu schwingt der ganze Strang
		VERTEX.xz += vec2(sin(s), cos(s * 0.8)) * (COLOR.a < 0.1 ? 0.010 : 0.045) * frei * COLOR.r;
	} else if (COLOR.a < 0.3) {  // Knollen quellen auf, treiben nach außen und vergehen
		float t = fract(TIME * 0.85 + COLOR.r);
		float r = COLOR.b * 0.25;
		float wi = COLOR.g * 6.283;
		VERTEX += NORMAL * r * (sin(3.1416 * sqrt(t)) - 1.0) + vec3(cos(wi), 0.0, sin(wi)) * r * 2.6 * t;
	} else if (COLOR.a < 0.7) {  // Tropfen springen hoch und tauchen wieder ein
		float t = fract(TIME * (1.9 - 0.7 * COLOR.b) + COLOR.r);
		float r = COLOR.g * 6.283;
		VERTEX += vec3(cos(r) * 0.3 * t, 4.0 * (0.07 + 0.34 * COLOR.b) * t * (1.0 - t), sin(r) * 0.3 * t);
	} else if (COLOR.a < 0.9) {  // Ringe laufen nach außen und werden flacher
		float t = fract(TIME * 0.45 + COLOR.r);
		float wi = COLOR.g * 6.283;
		float viel = step(0.45, COLOR.b);
		float quer = (COLOR.b - 0.5 * viel) / 0.2;
		float rad = mix(0.04, 0.10, viel) + mix(0.24, 0.8, viel) * t * (1.0 + 0.1 * sin(wi * 3.0 + COLOR.r * 20.0)) + quer * mix(0.02, 0.055, viel) * (1.0 - t);
		VERTEX += vec3(cos(wi) * rad, (quer > 0.5 && quer < 1.5) ? 0.035 * (1.0 - t) * (0.5 + viel) : -0.02, sin(wi) * rad);
	} else {
		VERTEX.y += 0.017 * welle(w.xz);
	}
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lage = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}
void fragment() {
	vec3 n = normalize(cross(dFdx(lage), dFdy(lage)));
	n *= sign(dot(n, VIEW));
	vec3 nw = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 c = COLOR.rgb;
	NORMAL = n;
	if (roh.a < 0.1 || (roh.a > 0.3 && roh.a < 0.5)) {
		float hell = roh.b + 0.36 * smoothstep(0.35, 1.0, roh.r) + 0.55 * smoothstep(0.30, 0.55, kamm) * smoothstep(0.05, 0.3, roh.r);
		c = mix(vec3(0.05, 0.33, 0.40), vec3(0.22, 0.62, 0.66), smoothstep(0.0, 0.5, hell));
		c = mix(c, vec3(0.90, 0.93, 0.90), smoothstep(0.5, 1.0, hell));
		c *= 0.82 + 0.3 * nw.y;
		EMISSION = c * vec3(0.12, 0.20, 0.22);
	} else if (roh.a < 0.7) {
		c = mix(vec3(0.42, 0.72, 0.74), vec3(0.95, 0.95, 0.92), smoothstep(-0.2, 0.8, nw.y));
		EMISSION = c * vec3(0.10, 0.17, 0.19);
	} else if (roh.a < 0.9) {
		c = vec3(0.50, 0.78, 0.78);
		EMISSION = c * vec3(0.06, 0.13, 0.14);
	} else {
		// Der Abendhimmel spiegelt sich in jeder Facette anders
		vec3 kipp = normalize(vec3(nw.x * 2.6, 1.0, nw.z * 2.6));
		vec3 blick = normalize(w - CAMERA_POSITION_WORLD);
		vec3 r = reflect(blick, kipp);
		r.y = abs(r.y);
		float hin = max(dot(r, normalize(sonne)), 0.0);
		vec3 h = mix(vec3(0.86, 0.30, 0.10), vec3(0.24, 0.09, 0.20), smoothstep(0.05, 0.7, r.y));
		h = mix(h, vec3(1.0, 0.58, 0.20), pow(hin, 5.0));
		float fr = clamp(0.06 + 0.62 * pow(1.0 - max(dot(-blick, kipp), 0.0), 2.2), 0.0, 0.7);
		c *= 0.92 + 1.1 * dot(kipp.xz, vec2(0.55, -0.83));
		c *= 1.0 - fr;
		EMISSION = h * fr + vec3(1.0, 0.62, 0.26) * smoothstep(0.975, 0.99, hin) * 0.5;
		NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
