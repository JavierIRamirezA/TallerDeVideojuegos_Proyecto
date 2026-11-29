shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(1.0, 0.95, 0.25, 1.0);
uniform vec4 bottom_color : source_color = vec4(1.0, 0.28, 0.05, 1.0);
uniform float text_height_px = 44.0;

varying float local_y;

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float brightness = max(COLOR.r, max(COLOR.g, COLOR.b));
	if (brightness > 0.2) {
		float t = clamp(local_y / max(text_height_px, 1.0), 0.0, 1.0);
		t = floor(t * 4.0) / 3.0;
		vec3 grad = mix(top_color.rgb, bottom_color.rgb, t);
		COLOR = vec4(grad, tex.a * COLOR.a);
	} else {
		COLOR = vec4(COLOR.rgb, tex.a * COLOR.a);
	}
}