shader_type canvas_item;

void fragment() {
	// Recolor saturated blue cloth, while preserving skin, wood and neutral armor.
	vec4 c = COLOR;
	float spread = c.b - min(c.r,c.g);
	if (c.b > c.r * 1.18 && c.b > c.g * 1.08 && spread > 0.10) {
		c.rgb = vec3(c.b, c.g * 0.72, c.r * 0.76);
	}
	COLOR = c;
}
