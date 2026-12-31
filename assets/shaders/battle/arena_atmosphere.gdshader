shader_type canvas_item;

uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float tint_strength : hint_range(0.0, 0.35) = 0.06;
uniform vec4 vignette_color : source_color = vec4(0.05, 0.05, 0.06, 1.0);
uniform float vignette_strength : hint_range(0.0, 0.65) = 0.24;
uniform vec4 fog_color : source_color = vec4(0.85, 0.90, 0.95, 1.0);
uniform float fog_strength : hint_range(0.0, 0.35) = 0.0;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered * vec2(1.18, 1.08));
	float vig = smoothstep(0.38, 0.88, dist) * vignette_strength;
	float fog = (1.0 - smoothstep(0.0, 0.42, UV.y)) * fog_strength;

	vec3 col = mix(tint_color.rgb, fog_color.rgb, clamp(fog * 2.5, 0.0, 1.0));
	col = mix(col, vignette_color.rgb, clamp(vig * 2.2, 0.0, 1.0));

	float alpha = clamp(tint_strength + fog + vig, 0.0, 0.52);
	COLOR = vec4(col, alpha);
}
