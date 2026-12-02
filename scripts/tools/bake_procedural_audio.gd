extends SceneTree

const AudioManagerScript := preload("res://scripts/autoload/audio_manager.gd")
const GENERATED_AUDIO_DIR := "res://assets/audio/generated"


func _init() -> void:
	call_deferred("_run")


func _save_wav(wav: AudioStreamWAV, filename: String) -> bool:
	if wav == null:
		push_error("AudioStreamWAV nulo ao gerar %s" % filename)
		return false
	var res_path := "%s/%s" % [GENERATED_AUDIO_DIR, filename]
	var err: int = ResourceSaver.save(wav, res_path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("Falha ao salvar %s (erro=%d)" % [res_path, err])
		return false
	var loaded := ResourceLoader.load(res_path, "", ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamWAV
	if loaded == null or loaded.data.is_empty():
		push_error("Falha na verificação de leitura de %s" % res_path)
		return false
	if loaded.loop_mode != wav.loop_mode or loaded.loop_end != wav.loop_end:
		push_error("Loop mismatch em %s (esperado=%d/%d obtido=%d/%d)" % [
			res_path, wav.loop_mode, wav.loop_end, loaded.loop_mode, loaded.loop_end
		])
		return false
	return true


func _make_combat_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = CombatSfx.MIX_RATE
	wav.stereo = false
	wav.data = samples
	return wav


func _run() -> void:
	var abs_dir := ProjectSettings.globalize_path(GENERATED_AUDIO_DIR)
	var mk_err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK and not DirAccess.dir_exists_absolute(abs_dir):
		push_error("Não foi possível criar diretório %s (err=%d)" % [abs_dir, mk_err])
		quit(1)
		return

	var am: Node = AudioManagerScript.new()
	var ok := true

	var am_specs: Dictionary = {
		# Ambiências em loop
		"amb_morning_ambience.res": am.call("_synth_morning_ambience"),
		"amb_afternoon_ambience.res": am.call("_synth_afternoon_ambience"),
		"amb_night_ambience.res": am.call("_synth_night_ambience"),
		"amb_forest_ambience.res": am.call("_synth_forest_ambience"),
		"amb_corrupted_ambience.res": am.call("_synth_corrupted_ambience"),
		"amb_fire_hazard.res": am.call("_synth_fire_hazard_ambience"),
		"amb_act3_ambience.res": am.call("_synth_act3_ambience"),
		# SFX do AudioManager
		"sfx_ui_move.res": am.call("_synth_tone", 0.045, 220.0, 260.0, 0.22, false, 0.0),
		"sfx_ui_select.res": am.call("_synth_ui_select"),
		"sfx_ui_back.res": am.call("_synth_tone", 0.09, 240.0, 165.0, 0.26, false, 0.04),
		"sfx_ui_dialogue.res": am.call("_synth_tone", 0.032, 196.0, 220.0, 0.16, false, 0.02),
		"sfx_eye_open.res": am.call("_synth_tone", 0.18, 92.0, 148.0, 0.20, false, 0.45),
		"sfx_heartbeat_muffled.res": am.call("_synth_tone", 0.24, 62.0, 40.0, 0.28, false, 0.05),
		"sfx_footstep.res": am.call("_synth_footstep"),
		"sfx_vhs_glitch.res": am.call("_synth_vhs_glitch"),
		"sfx_water_splash.res": am.call("_synth_water_splash"),
		"sfx_fire_douse.res": am.call("_synth_fire_douse"),
		"sfx_santelmo_cry.res": am.call("_synth_santelmo_cry"),
		"sfx_santelmo_defeat.res": am.call("_synth_santelmo_defeat"),
		"sfx_boss_telegraph.res": am.call("_synth_boss_telegraph"),
		"sfx_boss_roar.res": am.call("_synth_boss_roar"),
		"sfx_act3_shatter.res": am.call("_synth_act3_shatter"),
		"sfx_melee_hit.res": am.call("_synth_melee_hit"),
		"sfx_swing_miss.res": am.call("_synth_swing_whoosh"),
		"sfx_player_hurt.res": am.call("_synth_player_hurt"),
		"sfx_cat_meow.res": am.call("_synth_cat_meow", false),
		"sfx_cat_meow_distorted.res": am.call("_synth_cat_meow", true),
	}

	var count := 0
	for fname in am_specs.keys():
		if not _save_wav(am_specs[fname] as AudioStreamWAV, fname):
			ok = false
		else:
			count += 1

	am.free()

	var combat_specs: Dictionary = {
		"combat_axe_swing_1.res": _make_combat_wav(CombatSfx._synth_axe_swing(0.18, 280.0, 92.0, 2100.0, 440.0, 1480.0, 104729, 0.86)),
		"combat_axe_swing_2.res": _make_combat_wav(CombatSfx._synth_axe_swing(0.17, 330.0, 112.0, 2500.0, 520.0, 1740.0, 208411, 0.90)),
		"combat_axe_swing_3.res": _make_combat_wav(CombatSfx._synth_axe_swing(0.24, 235.0, 62.0, 1850.0, 290.0, 1220.0, 319907, 0.95)),
		"combat_melee_hit.res": _make_combat_wav(CombatSfx._synth_melee_hit(false)),
		"combat_melee_hit_heavy.res": _make_combat_wav(CombatSfx._synth_melee_hit(true)),
		"combat_water_cast.res": _make_combat_wav(CombatSfx._synth_water_cast()),
		"combat_player_hurt.res": _make_combat_wav(CombatSfx._synth_player_hurt()),
	}

	for cfname in combat_specs.keys():
		if not _save_wav(combat_specs[cfname] as AudioStreamWAV, cfname):
			ok = false
		else:
			count += 1

	print("[bake_procedural_audio] Gerados %d recursos em %s (ok=%s)" % [count, GENERATED_AUDIO_DIR, str(ok)])
	quit(0 if ok else 1)
