shader_type canvas_item;

// Sharp diagonal-cut (skewed parallelogram) manga UI panel/button shader
// with crisp solid border and diagonal vermilion hover slash wipe.

uniform vec4 base_color : source_color = vec4(0.137, 0.145, 0.165, 1.0);    // #23252A
uniform vec4 hover_color : source_color = vec4(0.851, 0.169, 0.169, 1.0);   // #D92B2B
uniform vec4 border_color : source_color = vec4(0.078, 0.082, 0.094, 1.0);  // #141518
uniform vec4 stripe_color : source_color = vec4(0.949, 0.663, 0.000, 1.0);  // #F2A900

uniform vec2 panel_size = vec2(340.0, 62.0);
uniform float skew_px = 18.0;
uniform float border_px = 3.0;
uniform float accent_bar_px = 8.0;
uniform float hover_progress : hint_range(0.0, 1.0) = 0.0;
uniform float halftone_strength : hint_range(0.0, 0.5) = 0.12;

void fragment() {
	vec2 sz = max(panel_size, vec2(8.0, 8.0));
	vec2 p = UV * sz;

	// Skew horizontal edges: top shifts right by skew_px, bottom stays at 0
	float skew_offset = (1.0 - UV.y) * skew_px;
	float left_edge = skew_offset;
	float right_edge = sz.x - skew_px + skew_offset;

	if (p.x < left_edge || p.x > right_edge) {
		discard;
	}

	float d_left = p.x - left_edge;
	float d_right = right_edge - p.x;
	float d_top = p.y;
	float d_bottom = sz.y - p.y;
	float min_d = min(min(d_left, d_right), min(d_top, d_bottom));

	if (min_d < border_px) {
		COLOR = border_color;
	} else {
		float inner_w = max(1.0, (right_edge - left_edge) - border_px * 2.0);
		float nx = (d_left - border_px) / inner_w;

		float wipe_front = hover_progress * 1.28 - 0.14;
		float wipe_coord = nx - (UV.y - 0.5) * 0.18;
		float wiped = step(wipe_coord, wipe_front);

		vec3 fill = mix(base_color.rgb, hover_color.rgb, wiped);

		vec2 cell = fract(p / 7.0) - 0.5;
		float dot_hit = step(length(cell), 0.28);
		float tone_band = wiped * smoothstep(0.35, 1.0, nx);
		fill = mix(fill, border_color.rgb, dot_hit * tone_band * halftone_strength);

		if (d_left < border_px + accent_bar_px) {
			fill = mix(stripe_color.rgb, border_color.rgb, step(border_px + accent_bar_px - 2.0, d_left));
		}

		COLOR = vec4(fill, 1.0);
	}
}
