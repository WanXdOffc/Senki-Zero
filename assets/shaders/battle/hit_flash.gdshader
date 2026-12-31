shader_type canvas_item;

// Lightweight Hit-Flash shader compatible with GL Compatibility (Android RAM 4GB).
// Respects sprite COLOR/modulate so phasing, transparency, and buff tints stay intact.

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.992, 0.961, 1.0); // #FFFDF5

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	COLOR = vec4(mix(base.rgb, flash_color.rgb, clamp(flash_amount, 0.0, 1.0)), base.a);
}
