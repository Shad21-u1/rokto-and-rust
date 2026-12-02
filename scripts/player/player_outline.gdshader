shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(0.95, 0.97, 1.0, 0.34);
uniform float outline_width = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a > 0.1) {
		COLOR = tex * COLOR;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
		float a = 0.0;
		a = max(a, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		a = max(a, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
		a = max(a, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		a = max(a, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);
		if (a > 0.1) {
			COLOR = vec4(outline_color.rgb, outline_color.a * a * COLOR.a);
		} else {
			COLOR = vec4(0.0);
		}
	}
}
