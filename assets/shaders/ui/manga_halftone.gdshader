shader_type canvas_item;

// Sumi-Manga Zine dynamic comic panel background:
// Asymmetric dark-ink / comic-paper split, Ben-Day halftone dots, and subtle speedlines.
// Compatible with Forward Plus (Desktop) and GL Compatibility (Android).

uniform vec4 ink_color : source_color = vec4(0.078, 0.082, 0.094, 1.0);       // #141518
uniform vec4 charcoal_color : source_color = vec4(0.137, 0.145, 0.165, 1.0);  // #23252A
uniform vec4 paper_color : source_color = vec4(0.957, 0.937, 0.902, 1.0);     // #F4EFE6
uniform vec4 accent_color : source_color = vec4(0.851, 0.169, 0.169, 1.0);    // #D92B2B
uniform vec4 ochre_color : source_color = vec4(0.949, 0.663, 0.000, 1.0);     // #F2A900

uniform vec2 viewport_size = vec2(1280.0, 720.0);
uniform float split_x = 0.45;
uniform float split_slope = -0.16;
uniform float dot_spacing = 12.0;
uniform float speedline_strength = 0.18;
uniform float time_scale = 0.35;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 px = uv * viewport_size;

	// Diagonal split line separating left dark ink zone and right comic paper zone
	float divider = split_x + (uv.y - 0.5) * split_slope;
	float dist_div = uv.x - divider;

	// Rotated Ben-Day halftone grid (30 degrees)
	float ang = 0.52359877;
	float cs = cos(ang);
	float sn = sin(ang);
	vec2 rot_px = mat2(vec2(cs, -sn), vec2(sn, cs)) * px;
	vec2 cell = fract(rot_px / max(4.0, dot_spacing)) - 0.5;
	float dot_d = length(cell);

	// Radial manga speedlines focused on the right character showcase
	vec2 focus = vec2(0.73, 0.54);
	vec2 to_focus = uv - focus;
	float aspect = viewport_size.x / max(1.0, viewport_size.y);
	vec2 corr = vec2(to_focus.x * aspect, to_focus.y);
	float rad = length(corr);
	float theta = atan(corr.y, corr.x);
	float rays_a = sin(theta * 46.0 + TIME * time_scale * 1.4);
	float rays_b = sin(theta * 89.0 - TIME * time_scale * 0.9);
	float ray_mask = smoothstep(0.55, 0.96, rays_a * 0.6 + rays_b * 0.4);
	float edge_mask = smoothstep(0.28, 0.88, rad);
	float speedline = ray_mask * edge_mask * speedline_strength;

	vec3 col;
	if (dist_div < -0.014) {
		// Left Sumi-Charcoal zone with subtle halftone gradient
		float grad = clamp(uv.y * 0.65 + (uv.x / max(0.05, divider)) * 0.35, 0.0, 1.0);
		float r = mix(0.14, 0.36, grad);
		float dot_hit = step(dot_d, r);
		col = mix(ink_color.rgb, charcoal_color.rgb, dot_hit * 0.85 + (1.0 - grad) * 0.25);
		float stripe = step(0.985, fract((uv.x * 1.2 + uv.y * 0.55) * 9.0));
		col = mix(col, charcoal_color.rgb * 1.25, stripe * 0.35);
	} else if (dist_div < -0.008) {
		col = ink_color.rgb;
	} else if (dist_div < 0.006) {
		// Sharp Vermilion comic slash divider
		col = accent_color.rgb;
	} else if (dist_div < 0.012) {
		col = ink_color.rgb;
	} else {
		// Right Comic Paper showcase zone
		float near_div = 1.0 - smoothstep(0.012, 0.24, dist_div);
		float corner_tone = smoothstep(0.55, 1.05, uv.x * 0.7 + (1.0 - uv.y) * 0.55);
		float tone_weight = clamp(near_div * 0.65 + corner_tone * 0.55, 0.0, 1.0);
		float dot_r = tone_weight * 0.36;
		float dot_hit = step(dot_d, dot_r);

		vec3 base_paper = mix(paper_color.rgb, paper_color.rgb * vec3(0.96, 0.94, 0.90), uv.y * 0.5);
		col = mix(base_paper, ink_color.rgb, dot_hit * 0.14);
		col = mix(col, ink_color.rgb, speedline * 0.42);

		// Diagonal ochre ribbon accent in upper-right corner
		float ribbon = uv.x + (1.0 - uv.y) * 0.65;
		if (ribbon > 1.38 && ribbon < 1.44) {
			col = ochre_color.rgb;
		} else if ((ribbon >= 1.372 && ribbon <= 1.38) || (ribbon >= 1.44 && ribbon <= 1.448)) {
			col = ink_color.rgb;
		}
	}

	// Fine print paper grain (zero glow)
	float grain = (hash21(floor(px * 0.5)) - 0.5) * 0.026;
	col = clamp(col + grain, 0.0, 1.0);

	COLOR = vec4(col, 1.0);
}
