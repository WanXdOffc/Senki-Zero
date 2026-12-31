shader_type canvas_item;

// Arena-only Color Grading & Brightness shader (CanvasLayer 5, strictly BELOW HUD/text).
// Compatible with Godot 4.7 Forward+ & GL Compatibility (Android RAM 4GB safe).
//   grading_mode = 0 : NATURAL (zero tint; brightness only)
//   grading_mode = 1 : ANIME VIVID (fresh subtle saturation & crisp highlights)
//   grading_mode = 2 : CINEMATIC (per-map tint, upper fog, soft corner vignette)
//   grading_mode = 3 : MANGA INK (deeper contrast, punchy shadows, warm crimson accent)

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

uniform int grading_mode = 0;
uniform float brightness : hint_range(0.70, 1.30) = 1.0;

uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float tint_strength : hint_range(0.0, 0.35) = 0.06;
uniform vec4 vignette_color : source_color = vec4(0.05, 0.05, 0.06, 1.0);
uniform float vignette_strength : hint_range(0.0, 0.65) = 0.24;
uniform vec4 fog_color : source_color = vec4(0.85, 0.90, 0.95, 1.0);
uniform float fog_strength : hint_range(0.0, 0.35) = 0.0;

void fragment() {
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered * vec2(1.18, 1.08));
	float vig_mask = smoothstep(0.40, 0.90, dist);

	if (grading_mode == 1) {
		// ANIME VIVID
		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		float sat = max(col.r, max(col.g, col.b)) - min(col.r, min(col.g, col.b));
		col = mix(vec3(lum), col, 1.20 + 0.10 * (1.0 - sat));
		col = clamp((col - 0.5) * 1.06 + 0.52, 0.0, 1.0);
	} else if (grading_mode == 2) {
		// CINEMATIC (per-map tint + soft upper mist + vignette)
		float fog = (1.0 - smoothstep(0.0, 0.42, UV.y)) * fog_strength;
		col = mix(col, tint_color.rgb, clamp(tint_strength * 2.1, 0.0, 0.32));
		col = mix(col, fog_color.rgb, clamp(fog * 1.4, 0.0, 0.26));
		col = mix(col, vignette_color.rgb, clamp(vig_mask * vignette_strength * 1.6, 0.0, 0.48));
	} else if (grading_mode == 3) {
		// MANGA INK (deeper contrast, punchy shadows, subtle warm/vermilion drama)
		col = clamp((col - 0.5) * 1.18 + 0.48, 0.0, 1.0);
		float lum_m = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(lum_m), col, 1.08);
		vec3 warm_edge = vec3(0.95, 0.26, 0.18);
		col = mix(col, col * vec3(1.04, 0.99, 0.95), 0.35);
		col = mix(col, mix(vec3(0.06, 0.06, 0.08), warm_edge, 0.10), vig_mask * 0.34);
	}

	col = clamp(col * brightness, 0.0, 1.0);
	COLOR = vec4(col, 1.0);
}
