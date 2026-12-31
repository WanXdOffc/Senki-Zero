shader_type canvas_item;

// Turns any transparent cutout texture into a flat ink/vermilion manga silhouette.

uniform vec4 tint_color : source_color = vec4(0.851, 0.169, 0.169, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float alpha = step(0.18, tex.a) * tex.a * tint_color.a * COLOR.a;
	COLOR = vec4(tint_color.rgb, alpha);
}
