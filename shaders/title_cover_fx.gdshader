shader_type canvas_item;

// Shader pixel-crisp para a capa da praça/rua de Agdangan (640x360 nativo, gl_compatibility).
// Preserva 100% da nitidez de blocos; aplica brisa sutil apenas nas copas tropicais das laterais,
// pulso psicológico e gradação por Ato, mantendo a Torre da Cruz Luminosa e a Igreja intactas.

uniform vec2 tex_size = vec2(640.0, 360.0);
uniform vec2 pixel_grid = vec2(640.0, 360.0);
uniform vec2 window_uv_min = vec2(0.0, 0.0);
uniform vec2 window_uv_max = vec2(1.0, 1.0);
uniform float wind_strength : hint_range(0.0, 2.5) = 1.0;
uniform float saturation : hint_range(0.0, 1.4) = 1.0;
uniform vec3 mood_tint = vec3(1.0, 1.0, 1.0);
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.0;
uniform float vhs_enabled : hint_range(0.0, 1.0) = 1.0;
uniform float corrupted_mix : hint_range(0.0, 1.0) = 0.0;

float detect_foliage_sway(vec2 uv, vec3 c) {
	// Somente coqueiros e árvores tropicais nas laterais, preservando Torre, Igreja, casas, postes e céu
	float side_band = step(uv.x, 0.23) + step(0.77, uv.x);
	float y_band = step(0.16, uv.y) * step(uv.y, 0.78);
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	float is_green = step(c.r * 1.03 + 0.015, c.g);
	float not_bright_sky = 1.0 - smoothstep(0.55, 0.72, luma);
	return clamp(side_band, 0.0, 1.0) * y_band * is_green * not_bright_sky;
}

void fragment() {
	vec2 snapped_uv = (floor(UV * pixel_grid) + 0.5) / pixel_grid;
	vec4 base_tex = texture(TEXTURE, snapped_uv);
	vec3 col = base_tex.rgb;

	// 1. Brisa sutil nas palmeiras e copas laterais (quantizada em texels inteiros 640x360)
	float foliage = detect_foliage_sway(snapped_uv, col);
	if (foliage > 0.25 && wind_strength > 0.05) {
		float sway = sin(snapped_uv.y * 54.0 + TIME * 1.85 + snapped_uv.x * 10.0) * 0.68 * wind_strength;
		float dx = round(sway) / pixel_grid.x;
		vec2 wind_uv = clamp(snapped_uv + vec2(dx, 0.0), vec2(0.0), vec2(1.0));
		if (detect_foliage_sway(wind_uv, texture(TEXTURE, wind_uv).rgb) > 0.15) {
			col = texture(TEXTURE, wind_uv).rgb;
		}
	}

	// 2. Pulso psicológico / aberração cromática discreta (pílulas ou Ato 2 Dose Alta)
	float active_pulse = clamp(pulse_amount + corrupted_mix * 0.28, 0.0, 1.0);
	if (active_pulse > 0.01) {
		if (vhs_enabled > 0.5) {
			float split = (1.0 / pixel_grid.x) * (1.0 + step(0.65, pulse_amount));
			float wave_tear = step(0.75, sin(snapped_uv.y * 140.0 + TIME * 11.0)) * pulse_amount;
			vec2 r_uv = clamp(snapped_uv + vec2(split + wave_tear * (1.0 / pixel_grid.x), 0.0), vec2(0.0), vec2(1.0));
			vec2 b_uv = clamp(snapped_uv - vec2(split, 0.0), vec2(0.0), vec2(1.0));
			col.r = mix(col.r, texture(TEXTURE, r_uv).r * 1.12, active_pulse * 0.42);
			col.b = mix(col.b, texture(TEXTURE, b_uv).b * 1.16, active_pulse * 0.42);
		}
		// Tom índigo-violeta frio surreal na Dose Alta / pulso
		vec3 surreal_col = vec3(col.r * 0.94 + 0.03, col.g * 0.84, col.b * 1.14 + 0.04);
		col = mix(col, surreal_col, clamp(corrupted_mix * 0.36 + pulse_amount * 0.32, 0.0, 0.55));
	}

	// 3. Dessaturação e tint de Ato (Ato 3 Sem Filtro -> monocromático cru)
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, saturation);
	col *= mood_tint;

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), base_tex.a);
}
