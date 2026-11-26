shader_type canvas_item;

// Shader pixel-crisp para a capa interativa da Clareira da Lagoa — Margem Rochosa (640x360, gl_compatibility).
// Preserva 100% da nitidez em rochas musgosas, passarela, mata e Huwag; ondula apenas os pixels frios da lagoa.

uniform vec2 tex_size = vec2(640.0, 360.0);
uniform float saturation : hint_range(0.0, 1.4) = 1.0;
uniform vec3 mood_tint = vec3(1.0, 1.0, 1.0);
uniform float water_wave_strength : hint_range(0.0, 2.0) = 1.0;
uniform vec2 ripple_uv = vec2(0.58, 0.76);
uniform float ripple_age = 99.0;
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.0;
uniform float vhs_enabled : hint_range(0.0, 1.0) = 1.0;

float detect_water(vec2 uv, vec3 c) {
	float in_basin_y = step(0.52, uv.y);
	float in_basin_x = step(0.24, uv.x);
	float blue_over_red = smoothstep(0.022, 0.062, c.b - c.r);
	float blue_over_green = smoothstep(0.008, 0.042, c.b - c.g);
	return in_basin_y * in_basin_x * blue_over_red * blue_over_green;
}

void fragment() {
	vec4 base_tex = texture(TEXTURE, UV);
	vec3 col = base_tex.rgb;
	float is_water = detect_water(UV, col);

	if (is_water > 0.05) {
		float idle_px = sin(UV.y * 112.0 + TIME * 1.75 + UV.x * 12.0) * 0.68 * water_wave_strength;

		float click_px = 0.0;
		float ring_glow = 0.0;
		if (ripple_age < 1.85) {
			vec2 delta_uv = (UV - ripple_uv) * vec2(1.0, 2.35);
			float dist = length(delta_uv);
			float front = ripple_age * 0.24;
			float fade = clamp(1.0 - ripple_age / 1.85, 0.0, 1.0);
			float env = exp(-abs(dist - front) * 32.0) * fade;
			click_px = sin((dist - front) * 96.0) * 2.3 * env;
			ring_glow = env;
		}

		float total_dx = round(idle_px + click_px) / tex_size.x;
		vec2 warped_uv = clamp(UV + vec2(total_dx, 0.0), vec2(0.0), vec2(1.0));
		vec3 warped_col = texture(TEXTURE, warped_uv).rgb;
		if (detect_water(warped_uv, warped_col) > 0.2) {
			col = warped_col;
		}

		if (ring_glow > 0.01) {
			vec3 rim_col = mix(vec3(0.32, 0.76, 0.90), vec3(0.92, 0.56, 0.26), pulse_amount * 0.65);
			col = mix(col, rim_col, clamp(ring_glow * 0.34 * is_water, 0.0, 0.40));
		}

		if (pulse_amount > 0.005) {
			if (vhs_enabled > 0.5) {
				float split = (1.0 / tex_size.x) * (1.0 + round(pulse_amount));
				float r_ch = texture(TEXTURE, clamp(warped_uv + vec2(split, 0.0), vec2(0.0), vec2(1.0))).r;
				float b_ch = texture(TEXTURE, clamp(warped_uv - vec2(split, 0.0), vec2(0.0), vec2(1.0))).b;
				col.r = mix(col.r, r_ch * 1.28 + 0.03, pulse_amount * 0.55 * is_water);
				col.b = mix(col.b, b_ch * 1.12, pulse_amount * 0.45 * is_water);
			}
			vec3 eerie_tint = vec3(col.r * 1.24 + 0.035, col.g * 0.80, col.b * 1.08);
			col = mix(col, eerie_tint, pulse_amount * 0.42 * is_water);
		}
	}

	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, saturation);
	col *= mood_tint;

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), base_tex.a);
}
