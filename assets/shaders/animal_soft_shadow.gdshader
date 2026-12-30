shader_type canvas_item;
// Preserve the animal's artwork. Only the exact shadow swatches lose opacity.
uniform bool opaque_shadow = false;
uniform vec3 shadow_rgb = vec3(0.1254902, 0.1647059, 0.2196078);
uniform float shadow_strength : hint_range(0.0, 1.0) = 0.20;

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	if (distance(texel.rgb, shadow_rgb) < 0.012 && (opaque_shadow || texel.a < 0.50)) {
		COLOR.a *= shadow_strength;
	}
}
