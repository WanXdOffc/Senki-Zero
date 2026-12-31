shader_type canvas_item;

// Lightweight Godot 4.7 character shader (Forward+ & GL Compatibility Android safe).
// Zero reserved keywords, zero neighbor taps, zero region_uv complexity.
//   LOW    (quality_mode = 0): Pure pass-through + Hit-Flash
//   MEDIUM (quality_mode = 1): Crisp linear/mipmap pass-through + Hit-Flash
//   HD     (quality_mode = 2): Mild contrast/vibrance + subtle atmospheric rim tint + Hit-Flash

uniform int quality_mode = 2;
uniform int is_hd_effect = 0;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.992, 0.961, 1.0);

uniform vec4 rim_color : source_color = vec4(1.0, 0.949, 0.722, 1.0);
uniform float rim_strength : hint_range(0.0, 0.5) = 0.16;

uniform float vibrance : hint_range(0.0, 0.5) = 0.12;
uniform float contrast : hint_range(0.8, 1.3) = 1.06;

void fragment() {
	vec4 tex_col = texture(TEXTURE, UV);
	vec3 rgb = tex_col.rgb;

	if (quality_mode >= 2 && is_hd_effect == 0 && tex_col.a > 0.05) {
		rgb = clamp((rgb - 0.5) * contrast + 0.5, 0.0, 1.0);
		float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
		float sat = max(rgb.r, max(rgb.g, rgb.b)) - min(rgb.r, min(rgb.g, rgb.b));
		rgb = mix(vec3(lum), rgb, 1.0 + vibrance * (1.0 - sat));
		float rim_mask = smoothstep(0.35, 0.95, lum) * rim_strength;
		rgb = clamp(rgb + rim_color.rgb * rim_mask, 0.0, 1.0);
	}

	vec3 final_rgb = rgb * COLOR.rgb;
	float final_a = tex_col.a * COLOR.a;
	final_rgb = mix(final_rgb, flash_color.rgb, clamp(flash_amount, 0.0, 1.0));
	COLOR = vec4(final_rgb, final_a);
}
