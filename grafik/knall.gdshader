shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Ballen der Explosion: undurchsichtig und vom Licht der Karte geformt wie der Rauch der Rauchgranate.
// COLOR.rgb = Farbe des Qualms, COLOR.a = Glut (1 = weißglühend, 0 = nur noch Qualm)
varying flat vec4 ton;

void vertex() {
	ton = COLOR;
}

void fragment() {
	float glut = ton.a;
	float vorn = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float heiss = clamp(glut * 1.3 - (1.0 - vorn) * 0.95, 0.0, 1.0); // außen kühler, so bleibt jeder Ballen rund
	vec3 feuer = mix(vec3(0.75, 0.09, 0.01), vec3(1.25, 0.36, 0.03), smoothstep(0.0, 0.5, heiss));
	feuer = mix(feuer, vec3(1.7, 1.15, 0.36), smoothstep(0.5, 1.0, heiss));
	float an = smoothstep(0.0, 0.3, glut);
	ALBEDO = ton.rgb * (1.0 - an);
	ROUGHNESS = 1.0;
	EMISSION = mix(ton.rgb * 0.16, feuer, an);
}
