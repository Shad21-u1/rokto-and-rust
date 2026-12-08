shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;

// World-space camera transform for exact world-aligned pixel lights without subpixel wobble
uniform vec2 cam_top_left = vec2(0.0, 0.0);
uniform vec2 cam_view_size = vec2(640.0, 360.0);

// Balanced gothic cathedral twilight ambient (cool recessed shadow so warm firelight & cool moonlight pop)
uniform vec3 ambient_tint = vec3(0.60, 0.57, 0.74);

// Up to 16 light sources: xy = world pos, z = outer radius_2, w = intensity (0..1)
uniform int light_count = 0;
uniform vec4 light_pos_rad[16];
// Light colors + inner radius ratio: rgb = tint, a = radius_0 fraction
uniform vec4 light_colors[16];

void fragment() {
	vec4 base = texture(screen_tex, SCREEN_UV);
	vec2 world_pos = cam_top_left + SCREEN_UV * cam_view_size;

	float accum_light = 0.0;
	vec3 accum_tint = vec3(0.0);

	for (int i = 0; i < 16; i++) {
		if (i >= light_count) {
			break;
		}
		vec4 lp = light_pos_rad[i];
		vec4 lc = light_colors[i];
		float r2 = max(lp.z, 1.0);
		float r1 = r2 * 0.64;
		float r0 = r2 * clamp(lc.a, 0.15, 0.55);

		float dist = distance(world_pos, lp.xy);
		if (dist < r2) {
			// Soft feathered Ruin Valley 3-ring falloff blended smoothly into ambient light
			float b0 = 1.0 - smoothstep(r0 * 0.72, r0 * 1.08, dist);
			float b1 = 1.0 - smoothstep(r1 * 0.65, r1 * 1.10, dist);
			float b2 = 1.0 - smoothstep(r2 * 0.55, r2, dist);
			float w = clamp(b0 * 0.50 + b1 * 0.34 + b2 * 0.24, 0.0, 1.0) * lp.w;
			accum_light = max(accum_light, w);
			accum_tint = max(accum_tint, lc.rgb * w);
		}
	}

	vec3 light_factor = mix(ambient_tint, vec3(0.96) + accum_tint * 0.28, clamp(accum_light, 0.0, 1.0));
	COLOR = vec4(base.rgb * light_factor, base.a);
}
