shader_type canvas_item;

// title_diorama_compositor.gdshader (Passe 2 — Atmosfera, Contraste & Terror Psicológico)
// Compositor 16-bit pixel-crisp para a Tela Inicial viva de HUWAG (640x360, gl_compatibility):
// 1. Acima da linha d'água (TEXTURE = SurfaceWorldViewport): cena calma + tracking VHS manual.
// 2. Abaixo da linha d'água (y >= 208): água ~35% mais escura em índigo/petróleo profundo,
//    ondulação pixel-crisp contínua bem sutil, linha especular quebrada orgânica na margem
//    e pilares verticais tremeluzentes refletidos dos postes e janelas acesas.
// 3. Máscara radial temporária (2.65s) nas ondas clicadas revelando TruthWorldViewport
//    (chamas atrás da igreja, 3 capacetes, Huwag BFP/distorcido e WatchingEye submersos).
// 4. Ociosidade (~12s) corrompe e faz tremer APENAS o reflexo na água (acima permanece calmo).

uniform sampler2D truth_tex : filter_nearest;

uniform vec2 pixel_grid = vec2(640.0, 360.0);
uniform float waterline_uv_y : hint_range(0.40, 0.85) = 0.577778; // y = 208 / 360

// Estados narrativos e psicológicos
uniform float saturation : hint_range(0.0, 1.4) = 1.0;
uniform vec3 mood_tint = vec3(1.0, 1.0, 1.0);
uniform float corrupted_mix : hint_range(0.0, 1.0) = 0.0;
uniform float unfiltered_mix : hint_range(0.0, 1.0) = 0.0;
uniform float post_ending_mix : hint_range(0.0, 1.0) = 0.0;
uniform float focus_warmth : hint_range(-0.4, 0.4) = 0.0;

// Controles interativos (VHS scrub, ociosidade, apagão do poste e acessibilidade)
uniform float vhs_enabled : hint_range(0.0, 1.0) = 1.0;
uniform float flash_scale : hint_range(0.1, 1.0) = 1.0;
uniform float vhs_scrub : hint_range(0.0, 1.0) = 0.0;
uniform float idle_dissociation : hint_range(0.0, 1.0) = 0.0;
uniform float lamp_blackout : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.0;

// Energia das fontes de luz para reflexos verticais tremeluzentes na água (0 = apagado)
uniform float lamp_light_strength : hint_range(0.0, 1.6) = 1.0;
uniform float window_light_strength : hint_range(0.0, 1.2) = 0.8;
uniform float stage_shift_u = 0.0;

// 8 ondas ativas no espelho d'água: xy = centro UV (0..1), z = idade (0..2.70s), w = força (0..1)
uniform vec4 ripple_0 = vec4(0.0, 0.0, 99.0, 0.0);
uniform vec4 ripple_1 = vec4(0.0, 0.0, 99.0, 0.0);
uniform vec4 ripple_2 = vec4(0.0, 0.0, 99.0, 0.0);
uniform vec4 ripple_3 = vec4(0.0, 0.0, 99.0, 0.0);
uniform vec4 ripple_4 = vec4(0.0, 0.0, 99.0, 0.0);
uniform vec4 ripple_5 = vec4(0.0, 0.0, 99.0, 0.0);
uniform vec4 ripple_6 = vec4(0.0, 0.0, 99.0, 0.0);
uniform vec4 ripple_7 = vec4(0.0, 0.0, 99.0, 0.0);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void eval_ripple(vec4 rp, vec2 uv, inout vec2 disp_px, inout float reveal_acc, inout float crest_acc) {
	if (rp.w <= 0.005 || rp.z < 0.0 || rp.z > 2.75) {
		return;
	}
	// Duração de 2.65s para cliques fortes; rastro suave de hover decai mais rápido
	float max_dur = mix(1.35, 2.65, clamp((rp.w - 0.35) / 0.65, 0.0, 1.0));
	if (rp.z > max_dur) {
		return;
	}
	float life = clamp(1.0 - rp.z / max_dur, 0.0, 1.0);
	float fade_env = smoothstep(0.0, 0.08, rp.z) * pow(life, 0.68);

	// Perspectiva elíptica 3/4 da superfície da água (proporção ~3:1 horizontal:vertical)
	vec2 diff = vec2((uv.x - rp.x) * (pixel_grid.x / pixel_grid.y), (uv.y - rp.y) * 5.0);
	float dist = length(diff);

	// Expansão radial fluida com desaceleração natural (ease-out)
	float t_norm = clamp(rp.z / max_dur, 0.0, 1.0);
	float max_radius = mix(0.14, 0.38, rp.w);
	float radius = 0.015 + max_radius * (1.0 - pow(1.0 - t_norm, 2.1));
	float ring_delta = dist - radius;

	// Anel principal de onda + segundo anel interno
	float band = exp(-abs(ring_delta) * 44.0);
	float inner_band = exp(-abs(dist - radius * 0.64) * 36.0) * 0.50;
	float osc = sin(ring_delta * 150.0 - rp.z * 14.0);

	vec2 dir = dist > 0.0005 ? (diff / dist) : vec2(0.0, 1.0);
	float amp = (band + inner_band) * osc * rp.w * fade_env;
	disp_px += vec2(dir.x * 4.2, dir.y * 1.8) * amp;

	// Máscara radial temporária: tudo dentro do disco em expansão revela a camada oculta
	float radial_disc = smoothstep(radius + 0.022, max(0.0, radius - 0.045), dist);
	float local_rev = clamp((radial_disc * 0.94 + band * 0.45) * rp.w * fade_env, 0.0, 1.0);
	reveal_acc = max(reveal_acc, local_rev);

	// Crista especular pixel-crisp quebrada na borda da onda
	float shimmer = step(0.40, sin(uv.x * 110.0 + rp.z * 8.0));
	float crest = step(0.64, band * (0.5 + 0.5 * osc)) * shimmer * rp.w * fade_env;
	crest_acc = max(crest_acc, crest);
}

float eval_light_pillar(vec2 uv, float center_u, float width_u, float depth, float height_span, float phase) {
	float sway = sin(uv.y * 190.0 - TIME * 3.1 + phase) * 0.0045 * (0.3 + depth * 1.4);
	float dx = abs(uv.x - (center_u + stage_shift_u) + sway);
	float spread = width_u * (1.0 + depth * 1.35);
	float col_mask = smoothstep(spread, 0.0, dx);
	float vert_falloff = smoothstep(height_span, 0.0, depth);
	// Quebra em barras horizontais pixeladas tremeluzentes (estética 16-bit)
	float row_px = floor(uv.y * pixel_grid.y);
	float flick_bar = 0.52 + 0.48 * step(0.28, sin(row_px * 1.35 - TIME * 4.4 + phase + hash12(vec2(row_px, floor(TIME * 7.0))) * 1.8));
	return col_mask * vert_falloff * flick_bar;
}

void fragment() {
	vec2 snapped_uv = (floor(UV * pixel_grid) + 0.5) / pixel_grid;
	float eff_vhs = vhs_enabled * (1.0 - post_ending_mix) * (1.0 - unfiltered_mix * 0.85);
	// Ociosidade afeta APENAS a água; acima da linha d'água só o tracking VHS manual / pulso age
	float upper_vhs_drive = clamp(vhs_scrub + pulse_amount * 0.40 * flash_scale, 0.0, 1.0);
	float water_psyche_drive = clamp(max(vhs_scrub, idle_dissociation) + pulse_amount * 0.42 * flash_scale, 0.0, 1.0);

	// 1. Tracking VHS horizontal (acima só quando o usuário puxa Scroll/Q/E ou Corrompido)
	vec2 stage_uv = snapped_uv;
	float tracking_band_mask = 0.0;
	float active_vhs_here = (snapped_uv.y < waterline_uv_y)
		? clamp(upper_vhs_drive + corrupted_mix * 0.18, 0.0, 1.0)
		: clamp(water_psyche_drive + corrupted_mix * 0.24, 0.0, 1.0);

	if (eff_vhs > 0.05 && active_vhs_here > 0.02) {
		float band_y = fract(TIME * (0.11 + vhs_scrub * 0.24) + vhs_scrub * 0.65);
		float bd = abs(snapped_uv.y - band_y);
		bd = min(bd, 1.0 - bd);
		tracking_band_mask = smoothstep(0.075 + active_vhs_here * 0.05, 0.0, bd) * active_vhs_here;

		float row_id = floor(snapped_uv.y * 180.0);
		float tick = floor(TIME * 20.0);
		float jitter_n = hash12(vec2(row_id, tick)) - 0.5;
		float shift_px = round(jitter_n * 11.0 * tracking_band_mask);

		float block_id = floor(snapped_uv.y * 24.0);
		float tear_r = hash12(vec2(block_id + 4.7, tick));
		if (tear_r > 1.0 - active_vhs_here * 0.22 * flash_scale) {
			shift_px += round((hash12(vec2(block_id, tick + 2.0)) - 0.5) * 14.0 * active_vhs_here);
		}
		stage_uv.x = clamp(snapped_uv.x + shift_px / pixel_grid.x, 0.001, 0.999);
	}

	float chroma_px = round(clamp(active_vhs_here * 2.0 + corrupted_mix * 0.9, 0.0, 3.0) * eff_vhs * flash_scale);
	vec2 chroma_off = vec2(chroma_px / pixel_grid.x, 0.0);

	vec3 col = vec3(0.0);
	float can_hallucinate = (1.0 - step(0.5, unfiltered_mix)) * (1.0 - step(0.5, post_ending_mix));

	if (snapped_uv.y < waterline_uv_y) {
		// =====================================================================
		// ACIMA DA LINHA D'ÁGUA: Cena de Agdangan (permanece calma na ociosidade)
		// =====================================================================
		vec3 surf_c;
		if (chroma_px > 0.5) {
			surf_c.r = texture(TEXTURE, clamp(stage_uv + chroma_off, vec2(0.001), vec2(0.999))).r;
			surf_c.g = texture(TEXTURE, stage_uv).g;
			surf_c.b = texture(TEXTURE, clamp(stage_uv - chroma_off, vec2(0.001), vec2(0.999))).b;
		} else {
			surf_c = texture(TEXTURE, stage_uv).rgb;
		}

		if (can_hallucinate > 0.5 && vhs_scrub > 0.12) {
			vec3 truth_c = texture(truth_tex, stage_uv).rgb;
			float sky_bleed = clamp(tracking_band_mask * 0.85 + smoothstep(0.35, 0.96, vhs_scrub) * 0.52, 0.0, 0.88);
			surf_c = mix(surf_c, truth_c, sky_bleed);
		}
		col = surf_c;
	} else {
		// =====================================================================
		// ABAIXO DA LINHA D'ÁGUA: Espelho Índigo/Petróleo Escuro que "Mente"
		// =====================================================================
		float water_span = max(0.001, 1.0 - waterline_uv_y);
		float depth = clamp((snapped_uv.y - waterline_uv_y) / water_span, 0.0, 1.0);
		float row_px = floor((snapped_uv.y - waterline_uv_y) * pixel_grid.y);
		float col_px = floor(snapped_uv.x * pixel_grid.x);

		// Ondulação pixel-crisp contínua bem sutil
		float calm_motion = 1.0 - unfiltered_mix * 0.84;
		float wave_a = sin(snapped_uv.y * 175.0 - TIME * 2.10 + snapped_uv.x * 10.0);
		float wave_b = cos(snapped_uv.y * 96.0 + TIME * 1.40 - snapped_uv.x * 16.0);
		vec2 ambient_px = vec2(
			round((wave_a * 0.90 + wave_b * 0.42) * (0.28 + depth * 0.82) * calm_motion),
			round(wave_b * 0.35 * depth * calm_motion)
		);

		// Tremor horizontal exclusivo do reflexo durante ociosidade (~12s+)
		vec2 idle_tremor_px = vec2(0.0);
		if (can_hallucinate > 0.5 && idle_dissociation > 0.02) {
			float itick = floor(TIME * 14.0);
			float line_r = hash12(vec2(floor(row_px * 0.5), itick));
			float twitch = step(0.70 - idle_dissociation * 0.32, line_r) * (hash12(vec2(row_px, itick + 5.1)) - 0.5);
			idle_tremor_px.x = round((sin(row_px * 0.85 + TIME * 8.5) * 1.6 + twitch * 7.5) * idle_dissociation);
		}

		// Soma até 8 máscaras radiais temporárias das ondas clicadas/deslizadas
		vec2 ripple_px = vec2(0.0);
		float ripple_reveal = 0.0;
		float ripple_crest = 0.0;
		eval_ripple(ripple_0, snapped_uv, ripple_px, ripple_reveal, ripple_crest);
		eval_ripple(ripple_1, snapped_uv, ripple_px, ripple_reveal, ripple_crest);
		eval_ripple(ripple_2, snapped_uv, ripple_px, ripple_reveal, ripple_crest);
		eval_ripple(ripple_3, snapped_uv, ripple_px, ripple_reveal, ripple_crest);
		eval_ripple(ripple_4, snapped_uv, ripple_px, ripple_reveal, ripple_crest);
		eval_ripple(ripple_5, snapped_uv, ripple_px, ripple_reveal, ripple_crest);
		eval_ripple(ripple_6, snapped_uv, ripple_px, ripple_reveal, ripple_crest);
		eval_ripple(ripple_7, snapped_uv, ripple_px, ripple_reveal, ripple_crest);

		vec2 total_px = ambient_px + idle_tremor_px + round(ripple_px);
		float mirror_y = waterline_uv_y - (snapped_uv.y - waterline_uv_y) * 0.90;
		vec2 mirror_uv = vec2(
			clamp(stage_uv.x + total_px.x / pixel_grid.x, 0.002, 0.998),
			clamp(mirror_y + total_px.y / pixel_grid.y, 0.004, waterline_uv_y - 0.003)
		);
		mirror_uv = (floor(mirror_uv * pixel_grid) + 0.5) / pixel_grid;

		vec3 calm_refl = texture(TEXTURE, mirror_uv).rgb;
		vec3 truth_refl = texture(truth_tex, mirror_uv).rgb;
		vec2 sub_uv = clamp(snapped_uv + vec2(round((ripple_px.x + idle_tremor_px.x) * 0.5) / pixel_grid.x, 0.0), vec2(0.002), vec2(0.998));
		vec3 submerged_layer = texture(truth_tex, sub_uv).rgb;

		// Em repouso (sem clique/ociosidade/Dose Alta), a água MENTE perfeitamente (0% vazamento)
		float truth_mix = clamp(
			ripple_reveal * 0.96 +
			corrupted_mix * 0.66 +
			vhs_scrub * 0.90 +
			idle_dissociation * 0.92 +
			lamp_blackout * 0.58,
			0.0, 0.97
		) * can_hallucinate;

		vec3 combined_truth = max(truth_refl, submerged_layer * smoothstep(0.10, 0.42, truth_mix));
		vec3 refl_col = mix(calm_refl, combined_truth, truth_mix);

		// Água ~35% mais escura com absorção índigo/petróleo profundo
		vec3 water_bed = vec3(0.016, 0.034, 0.064);
		vec3 water_tint = vec3(0.54, 0.68, 0.84);
		if (post_ending_mix > 0.5) {
			water_bed = vec3(0.044, 0.088, 0.132);
			water_tint = vec3(0.76, 0.82, 0.90);
		} else if (unfiltered_mix > 0.5) {
			water_bed = vec3(0.032, 0.035, 0.042);
			water_tint = vec3(0.60, 0.62, 0.66);
		} else if (corrupted_mix > 0.5 || idle_dissociation > 0.35) {
			float ci = max(corrupted_mix, idle_dissociation * 0.85);
			water_bed = mix(water_bed, vec3(0.022, 0.015, 0.058), ci);
			water_tint = mix(water_tint, vec3(0.62, 0.54, 0.92), ci * 0.75);
		}

		float fresnel_keep = mix(0.58, 0.30, depth);
		// Quando a máscara radial/corrupção revela a verdade, destaca brasas, capacetes e olhos na água escura
		float reveal_luma_boost = 1.0 + truth_mix * 0.54;
		col = mix(water_bed, refl_col * water_tint * reveal_luma_boost, fresnel_keep);

		// Pilares verticais tremeluzentes de luz âmbar quente dos 3 postes (x=136, x=424, x=568) e janelas
		// (apagam dramaticamente no curto-circuito e enfraquecem na dissociação de 12s)
		float calm_pillar_fade = clamp(1.0 - max(ripple_reveal * 0.65, idle_dissociation * 0.78), 0.15, 1.0);
		if (lamp_light_strength > 0.02 && unfiltered_mix < 0.5) {
			float p_main = eval_light_pillar(snapped_uv, 428.0 / 640.0, 0.036, depth, 0.86, 0.4);
			float p_left = eval_light_pillar(snapped_uv, 136.0 / 640.0, 0.028, depth, 0.72, 2.7);
			float p_right = eval_light_pillar(snapped_uv, 568.0 / 640.0, 0.025, depth, 0.66, 4.9);
			float c_main = eval_light_pillar(snapped_uv, 428.0 / 640.0, 0.012, depth, 0.52, 0.9);
			float c_left = eval_light_pillar(snapped_uv, 136.0 / 640.0, 0.009, depth, 0.42, 3.1);
			float c_right = eval_light_pillar(snapped_uv, 568.0 / 640.0, 0.008, depth, 0.38, 5.3);
			vec3 lamp_amber = mix(vec3(1.0, 0.68, 0.24), vec3(0.70, 0.58, 1.0), max(corrupted_mix, idle_dissociation * 0.8));
			vec3 lamp_core = mix(vec3(1.0, 0.90, 0.58), vec3(0.88, 0.82, 1.0), max(corrupted_mix, idle_dissociation * 0.8));
			float aura_sum = (p_main * 0.56 + p_left * 0.42 + p_right * 0.34) * lamp_light_strength * calm_pillar_fade;
			float core_sum = (c_main * 0.34 + c_left * 0.24 + c_right * 0.20) * lamp_light_strength * calm_pillar_fade;
			col += lamp_amber * aura_sum + lamp_core * core_sum;
		}
		if (window_light_strength > 0.02 && unfiltered_mix < 0.5) {
			float w_sari = eval_light_pillar(snapped_uv, 186.0 / 640.0, 0.024, depth, 0.44, 1.3);
			float w_h1 = eval_light_pillar(snapped_uv, 359.0 / 640.0, 0.015, depth, 0.42, 3.4);
			float w_h2 = eval_light_pillar(snapped_uv, 411.0 / 640.0, 0.015, depth, 0.42, 5.1);
			vec3 win_col = mix(vec3(1.0, 0.66, 0.26), vec3(0.68, 0.58, 0.96), max(corrupted_mix, idle_dissociation * 0.8));
			col += win_col * (w_sari * 0.26 + (w_h1 + w_h2) * 0.24) * window_light_strength * calm_pillar_fade;
		}

		// Sombra de contato sob o meio-fio + linha especular quebrada orgânica (suaviza o corte reto)
		if (row_px < 4.5) {
			float curb_shadow = smoothstep(0.0, 3.0, row_px);
			col *= mix(0.42, 1.0, curb_shadow);
			// Fragmentos especulares irregulares na linha d'água (mais quentes sob os postes)
			float seg_n = sin(col_px * 0.23 + TIME * 1.15) * cos(col_px * 0.08 - TIME * 0.7);
			float grain_n = hash12(vec2(floor(col_px * 0.25), floor(TIME * 2.5)));
			float glint_mask = step(0.46, seg_n * 0.5 + 0.5) * step(0.42, grain_n);
			float near_lamp = smoothstep(0.09, 0.0, abs(snapped_uv.x - (424.0 / 640.0 + stage_shift_u)))
				+ smoothstep(0.07, 0.0, abs(snapped_uv.x - (136.0 / 640.0 + stage_shift_u))) * 0.7;
			if ((row_px >= 1.0 && row_px <= 2.5 && glint_mask > 0.5) || (row_px >= 2.5 && row_px <= 3.5 && glint_mask > 0.5 && near_lamp > 0.25)) {
				vec3 rim_cool = mix(vec3(0.24, 0.40, 0.56), vec3(0.48, 0.42, 0.74), max(corrupted_mix, idle_dissociation * 0.7));
				vec3 rim_warm = vec3(0.92, 0.74, 0.42);
				vec3 rim_c = mix(rim_cool, rim_warm, clamp(near_lamp * lamp_light_strength, 0.0, 0.85));
				col = mix(col, rim_c, 0.52);
			}
		} else if (mod(row_px, 7.0) < 1.0 && wave_a > 0.62) {
			col += vec3(0.018, 0.032, 0.048) * (1.0 - depth * 0.65) * calm_motion;
		}

		// Crista especular pixel-crisp das ondas interativas
		if (ripple_crest > 0.05) {
			vec3 crest_col = mix(vec3(0.40, 0.58, 0.78), vec3(0.70, 0.58, 0.96), max(corrupted_mix, truth_mix * 0.72));
			if (unfiltered_mix > 0.5) {
				crest_col = vec3(0.48, 0.51, 0.56);
			}
			col = mix(col, crest_col, clamp(ripple_crest * 0.48 * flash_scale, 0.0, 0.48));
		}
	}

	// 2. Aquecimento/esfriamento sutil guiado pelo foco do teclado/menu
	if (abs(focus_warmth) > 0.005) {
		if (focus_warmth > 0.0) {
			col *= mix(vec3(1.0), vec3(1.08, 1.02, 0.95), focus_warmth);
		} else {
			col *= mix(vec3(1.0), vec3(0.86, 0.89, 0.96), -focus_warmth);
		}
	}

	// 3. Gradação Modo Corrompido (índigo-abissal; na ociosidade só afeta a água!)
	float active_corrupt = (snapped_uv.y < waterline_uv_y)
		? clamp(corrupted_mix + (upper_vhs_drive * 0.30 * can_hallucinate), 0.0, 1.0)
		: clamp(corrupted_mix + (water_psyche_drive * 0.48 * can_hallucinate), 0.0, 1.0);
	if (active_corrupt > 0.01 && unfiltered_mix < 0.5 && post_ending_mix < 0.5) {
		float luma_c = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 cold_ash = mix(col, vec3(luma_c * 1.04 + 0.02), 0.36);
		vec3 indigo_grade = cold_ash * mix(vec3(0.50, 0.46, 0.74), vec3(0.92, 0.88, 1.08), clamp(luma_c * 1.4, 0.0, 1.0));
		col = mix(col, indigo_grade, active_corrupt * 0.55);
	}

	// 4. Gradação Ato 3 Sem Filtro (monocromático cru, gasto e silencioso)
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, saturation);
	if (unfiltered_mix > 0.01) {
		vec3 raw_gray = vec3((luma - 0.5) * 0.88 + 0.45) * vec3(0.93, 0.95, 0.98);
		col = mix(col, raw_gray, unfiltered_mix * 0.92);
	}
	col *= mood_tint;

	// 5. Scanlines CRT/VHS sutis e vinheta cinematográfica
	if (eff_vhs > 0.05) {
		float scan = mod(floor(snapped_uv.y * pixel_grid.y), 2.0);
		float scan_alpha = 0.04 + active_vhs_here * 0.05;
		col *= (1.0 - scan * scan_alpha * eff_vhs);

		if (tracking_band_mask > 0.02) {
			float grain = (hash12(snapped_uv * pixel_grid + vec2(TIME * 37.0, TIME * 19.0)) - 0.5) * 0.16;
			col += vec3(grain * tracking_band_mask * flash_scale);
		}
	}

	vec2 vig_uv = snapped_uv * 2.0 - 1.0;
	float vig = clamp(1.0 - dot(vig_uv, vig_uv) * (0.18 - post_ending_mix * 0.08), 0.70, 1.0);
	col *= vig;

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
