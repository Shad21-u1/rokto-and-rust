shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;

// World-space camera transform for exact world-aligned pixel lights without subpixel wobble
uniform vec2 cam_top_left = vec2(0.0, 0.0);
uniform vec2 cam_view_size = vec2(640.0, 360.0);

// Balanced gothic cathedral twilight ambient (cool recessed shadow so warm firelight & cool moonlight pop)
uniform vec3 ambient_tint = vec3(0.60, 0.57, 0.74);
uniform float berserk_tint : hint_range(0.0, 1.0) = 0.0;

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

	vec3 base_col = base.rgb;
	vec3 eff_ambient = ambient_tint;
	vec3 lit_peak = vec3(0.96) + accum_tint * 0.28;
	if (berserk_tint > 0.0) {
		float luma = dot(base.rgb, vec3(0.299, 0.587, 0.114));
		vec3 obsidian_noir = vec3(luma * 0.52, luma * 0.42, luma * 0.46);
		base_col = mix(base.rgb, obsidian_noir, berserk_tint * 0.82);
		eff_ambient = mix(ambient_tint, vec3(0.28, 0.03, 0.05), berserk_tint);
		lit_peak = mix(lit_peak, vec3(1.05, 0.34, 0.38) + accum_tint * 0.22, berserk_tint * 0.70);
	}
	vec3 light_factor = mix(eff_ambient, lit_peak, clamp(accum_light, 0.0, 1.0));
	COLOR = vec4(base_col * light_factor, base.a);
}
