shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float radius = length(UV - vec2(0.5)) * 2.0;
	COLOR.a *= 1.0 - smoothstep(0.25, 1.0, radius);
}
