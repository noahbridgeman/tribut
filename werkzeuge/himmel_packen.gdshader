shader_type canvas_item;
render_mode blend_disabled;
// Obere Hälfte eines Rundumbilds, Helligkeit nach 0 bis 1 gestaucht: y = c / (1 + c), danach Wurzel
uniform sampler2D bild : filter_linear, repeat_enable;
uniform float kraft = 1.0;

void fragment() {
	vec3 c = min(texture(bild, vec2(UV.x, UV.y * 0.5)).rgb * kraft, vec3(40.0));
	COLOR = vec4(sqrt(c / (1.0 + c)), 1.0);
}
