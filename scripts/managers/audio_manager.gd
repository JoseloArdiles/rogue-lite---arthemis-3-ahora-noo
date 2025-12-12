extends Node

## 🎵 AUDIO MANAGER V2 - Sistema centralizado de audio
## ✨ Con audio espacial 2D, música adaptativa y ducking
## Autoload: Agregar como "AudioManager" en Project Settings > Autoload

# ==================== CONSTANTES ====================
const BUS_MASTER = "Master"
const BUS_MUSIC = "Music"
const BUS_SFX = "SFX"

# ==================== CONFIGURACIÓN ====================
var config: AudioConfig = null

# ==================== POOLS DE PLAYERS ====================
var sfx_players: Array[AudioStreamPlayer] = []
var spatial_players: Array[AudioStreamPlayer2D] = []  # 🆕 Pool espacial
var music_player: AudioStreamPlayer = null
var ambient_player: AudioStreamPlayer = null
var ui_player: AudioStreamPlayer = null

# ==================== CACHE ====================
var sfx_cache: Dictionary = {}  # {sound_name: AudioStream}
var music_cache: Dictionary = {}

# ==================== ESTADO MÚSICA ====================
var current_music: String = ""
var is_music_fading: bool = false
var is_initialized: bool = false
var music_sequence_index: int = 0  # 🆕 Para secuencia game_theme → game_theme2
var is_boss_music_active: bool = false  # 🆕 Flag para música de boss

# ==================== 🆕 ESTADO DUCKING ====================
var is_ducked: bool = false
var original_music_volume: float = 0.0

# ==================== SEÑALES ====================
signal music_changed(new_music: String)
signal music_finished()
signal spatial_sound_played(sound_name: String, position: Vector2)

# ==================== SETUP ====================

func _ready() -> void:
	_load_config()
	_setup_audio_buses()
	_create_players()
	_create_spatial_pool()  # 🆕
	
	is_initialized = true
	print("🎵 AudioManager V2 initialized")
	print("  ├─ Spatial Audio: ", config.spatial_enabled)
	print("  ├─ Spatial Pool: ", config.spatial_pool_size)
	print("  └─ Sequential Music: ", config.enable_sequential_music)

func _load_config() -> void:
	var config_path = "res://resources/audio_config.tres"
	
	if ResourceLoader.exists(config_path):
		config = load(config_path)
		print("  ├─ Config loaded from file")
	else:
		config = AudioConfig.new()
		print("  ├─ Using default config")

func _setup_audio_buses() -> void:
	"""Configurar volúmenes de audio desde settings o defaults"""
	
	# ✅ PASO 1: Intentar cargar volúmenes guardados
	var saved_volumes = _load_saved_volumes()
	
	# ✅ PASO 2: Aplicar volúmenes (guardados o defaults)
	var master_db = saved_volumes.get("master_db", config.master_volume)
	var music_db = saved_volumes.get("music_db", config.music_volume)
	var sfx_db = saved_volumes.get("sfx_db", config.sfx_volume)
	
	# Aplicar al AudioServer
	AudioServer.set_bus_volume_db(
		AudioServer.get_bus_index(BUS_MASTER),
		master_db
	)
	
	var music_bus = AudioServer.get_bus_index(BUS_MUSIC)
	if music_bus != -1:
		AudioServer.set_bus_volume_db(music_bus, music_db)
		original_music_volume = music_db
	
	var sfx_bus = AudioServer.get_bus_index(BUS_SFX)
	if sfx_bus != -1:
		AudioServer.set_bus_volume_db(sfx_bus, sfx_db)
	
	print("  └─ Audio buses configured:")
	print("    ├─ Master: ", _db_to_percentage(master_db), "% (", master_db, " dB)")
	print("    ├─ Music: ", _db_to_percentage(music_db), "% (", music_db, " dB)")
	print("    └─ SFX: ", _db_to_percentage(sfx_db), "% (", sfx_db, " dB)")

func _load_saved_volumes() -> Dictionary:
	"""Cargar volúmenes guardados del archivo de configuración"""
	var result = {}
	var config_file = ConfigFile.new()
	var err = config_file.load("user://settings.cfg")
	
	if err != OK:
		print("  ├─ No saved settings, using defaults")
		return result
	
	# ✅ CRÍTICO: Los settings se guardan como PORCENTAJE (0-100)
	# Necesitamos convertirlos a dB
	
	var master_pct = config_file.get_value("audio", "master_volume", -1)
	var music_pct = config_file.get_value("audio", "music_volume", -1)
	var sfx_pct = config_file.get_value("audio", "sfx_volume", -1)
	
	# Solo usar si son valores válidos (0-100)
	if master_pct >= 0 and master_pct <= 100:
		result["master_db"] = _percentage_to_db(master_pct)
		print("  ├─ Loaded Master: ", master_pct, "% → ", result["master_db"], " dB")
	
	if music_pct >= 0 and music_pct <= 100:
		result["music_db"] = _percentage_to_db(music_pct)
		print("  ├─ Loaded Music: ", music_pct, "% → ", result["music_db"], " dB")
	
	if sfx_pct >= 0 and sfx_pct <= 100:
		result["sfx_db"] = _percentage_to_db(sfx_pct)
		print("  ├─ Loaded SFX: ", sfx_pct, "% → ", result["sfx_db"], " dB")
	
	return result
		
func _percentage_to_db(percentage: float) -> float:
	"""Convertir porcentaje (0-100) a dB (-80 a 0)"""
	if percentage <= 0.0:
		return -80.0
	var linear = percentage / 100.0
	return 20.0 * log(linear) / log(10.0)
func _db_to_percentage(db: float) -> float:
	"""Convertir dB a porcentaje (0-100)"""
	if db <= -80.0:
		return 0.0
	var linear = pow(10.0, db / 20.0)
	return linear * 100.0	
func _create_players() -> void:
	# Music Player
	music_player = AudioStreamPlayer.new()
	music_player.bus = BUS_MUSIC
	music_player.name = "MusicPlayer"
	music_player.finished.connect(_on_music_finished)
	add_child(music_player)
	
	# Ambient Player
	ambient_player = AudioStreamPlayer.new()
	ambient_player.bus = BUS_SFX
	ambient_player.volume_db = config.ambient_volume_modifier
	ambient_player.name = "AmbientPlayer"
	add_child(ambient_player)
	
	# UI Player
	ui_player = AudioStreamPlayer.new()
	ui_player.bus = BUS_SFX
	ui_player.volume_db = config.ui_volume_modifier
	ui_player.name = "UIPlayer"
	add_child(ui_player)
	
	# SFX Pool (globales)
	for i in range(config.max_sfx_players):
		var player = AudioStreamPlayer.new()
		player.bus = BUS_SFX
		player.name = "SFXPlayer_%d" % i
		add_child(player)
		sfx_players.append(player)
	
	print("  ├─ Audio players created (Pool: %d)" % config.max_sfx_players)

# ==================== 🆕 POOL DE AUDIO ESPACIAL ====================

func _create_spatial_pool() -> void:
	if not config.spatial_enabled:
		print("  └─ Spatial audio disabled")
		return
	
	for i in range(config.spatial_pool_size):
		var player = AudioStreamPlayer2D.new()
		player.bus = BUS_SFX
		player.name = "SpatialPlayer_%d" % i
		
		# Configurar atenuación
		player.max_distance = config.spatial_max_distance
		player.attenuation = config.spatial_attenuation
		
		add_child(player)
		spatial_players.append(player)
	
	print("  └─ Spatial pool created: ", config.spatial_pool_size, " players")

func _get_available_spatial_player() -> AudioStreamPlayer2D:
	for player in spatial_players:
		if not player.playing:
			return player
	
	# Si todos ocupados, reemplazar el primero
	return spatial_players[0] if not spatial_players.is_empty() else null

# ==================== 🎵 MÚSICA ADAPTATIVA ====================

func play_music(music_name: String, fade_duration: float = -1.0, force_restart: bool = false) -> void:
	if fade_duration < 0:
		fade_duration = config.default_fade_duration
	
	# Si ya está sonando, no hacer nada
	if current_music == music_name and music_player.playing and not force_restart:
		return
	
	var stream = _get_sound(music_name, "music")
	if not stream:
		push_error("Music not found: ", music_name)
		return
	
	# Resetear índice de secuencia si es nueva música
	if music_name.contains("game_theme"):
		music_sequence_index = 0
	
	# Crossfade si hay música actual
	if music_player.playing and config.crossfade_music:
		await _crossfade_music(stream, fade_duration)
	else:
		if music_player.playing:
			await fade_out_music(fade_duration)
		
		music_player.stream = stream
		music_player.play()
		fade_in_music(fade_duration)
	
	current_music = music_name
	music_changed.emit(music_name)
	
	print("🎵 Playing music: ", music_name)

func stop_music(fade_duration: float = -1.0) -> void:
	if fade_duration < 0:
		fade_duration = config.default_fade_duration
	
	await fade_out_music(fade_duration)
	music_player.stop()
	current_music = ""
	is_boss_music_active = false
	print("🎵 Music stopped")

func pause_music() -> void:
	music_player.stream_paused = true

func resume_music() -> void:
	music_player.stream_paused = false

func fade_in_music(duration: float) -> void:
	if is_music_fading:
		return
	
	is_music_fading = true
	music_player.volume_db = -80.0
	
	var tween = create_tween()
	tween.tween_property(music_player, "volume_db", 0.0, duration)
	await tween.finished
	
	is_music_fading = false

func fade_out_music(duration: float) -> void:
	if is_music_fading:
		return
	
	is_music_fading = true
	
	var tween = create_tween()
	tween.tween_property(music_player, "volume_db", -80.0, duration)
	await tween.finished
	
	is_music_fading = false

func _crossfade_music(new_stream: AudioStream, duration: float) -> void:
	var old_player = music_player
	
	music_player = AudioStreamPlayer.new()
	music_player.bus = BUS_MUSIC
	music_player.stream = new_stream
	music_player.volume_db = -80.0
	music_player.finished.connect(_on_music_finished)
	add_child(music_player)
	music_player.play()
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(music_player, "volume_db", 0.0, duration)
	tween.tween_property(old_player, "volume_db", -80.0, duration)
	
	await tween.finished
	
	old_player.stop()
	old_player.queue_free()

# ==================== 🆕 MÚSICA SECUENCIAL ====================

func _on_music_finished() -> void:
	if is_boss_music_active:
		# Boss music siempre loop
		if config.loop_music and not current_music.is_empty():
			music_player.play()
		return
	
	# Secuencia game_theme → game_theme2
	if config.enable_sequential_music and current_music == "game_theme":
		music_sequence_index += 1
		print("🎵 Music sequence: game_theme → game_theme2")
		play_music("game_theme2", 2.0)
		return
	
	# Loop normal
	if config.loop_music and not current_music.is_empty():
		music_player.play()
	else:
		music_finished.emit()

# ==================== 🆕 MÚSICA DE BOSS ====================

func play_boss_music(phase: int = 1, fade_duration: float = 2.0) -> void:
	is_boss_music_active = true
	
	var boss_track = "boss_theme" if phase == 1 else "boss_theme2"
	
	print("🎵 Boss music: ", boss_track, " (Phase ", phase, ")")
	play_music(boss_track, fade_duration)

func stop_boss_music(fade_duration: float = 2.0) -> void:
	is_boss_music_active = false
	await stop_music(fade_duration)

func return_to_normal_music(fade_duration: float = 2.0) -> void:
	is_boss_music_active = false
	play_music("game_theme", fade_duration)

# ==================== 🆕 DUCKING (Bajar música) ====================

func duck_music() -> void:
	if is_ducked:
		return
	
	is_ducked = true
	
	var target_volume = config.ducking_volume
	var tween = create_tween()
	tween.tween_property(music_player, "volume_db", target_volume, config.ducking_duration)

func unduck_music() -> void:
	if not is_ducked:
		return
	
	is_ducked = false
	
	var tween = create_tween()
	tween.tween_property(music_player, "volume_db", 0.0, config.ducking_duration)

# ==================== 📊 SFX (GLOBALES) ====================

func play_sfx(sound_name: String, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var stream = _get_sound(sound_name, "sfx")
	if not stream:
		push_warning("SFX not found: ", sound_name)
		return
	
	var player = _get_available_sfx_player()
	if not player:
		push_warning("No available SFX players")
		return
	
	player.stream = stream
	player.volume_db = volume_db
	
	if config.enable_random_pitch:
		player.pitch_scale = pitch_scale + randf_range(-config.pitch_variation, config.pitch_variation)
	else:
		player.pitch_scale = pitch_scale
	
	player.play()

func play_sfx_random(sound_names: Array[String], volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if sound_names.is_empty():
		return
	
	var random_sound = sound_names.pick_random()
	play_sfx(random_sound, volume_db, pitch_scale)

func _get_available_sfx_player() -> AudioStreamPlayer:
	for player in sfx_players:
		if not player.playing:
			return player
	
	return sfx_players[0]

# ==================== 🆕 SFX ESPACIALES ====================

func play_sfx_at_position(
	sound_name: String,
	position: Vector2,
	volume_db: float = 0.0,
	category: String = "impact",
	max_distance_override: float = -1.0
) -> void:
	if not config.spatial_enabled:
		# Fallback a sonido global
		play_sfx(sound_name, volume_db)
		return
	
	var stream = _get_sound(sound_name, "sfx")
	if not stream:
		return
	
	var player = _get_available_spatial_player()
	if not player:
		return
	
	player.stream = stream
	player.global_position = position
	player.volume_db = volume_db + config.get_adjusted_volume(category)
	
	# Configurar distancia máxima
	if max_distance_override > 0:
		player.max_distance = max_distance_override
	else:
		player.max_distance = config.get_max_distance(category)
	
	player.play()
	
	spatial_sound_played.emit(sound_name, position)

# ==================== 🎹 UI SOUNDS ====================

func play_ui_sound(sound_name: String, volume_override: float = -999.0) -> void:
	if not config.enable_ui_sounds:
		return
	
	var stream = _get_sound(sound_name, "sfx")
	if not stream:
		return
	
	ui_player.stream = stream
	
	if volume_override != -999.0:
		ui_player.volume_db = volume_override
	else:
		ui_player.volume_db = config.ui_volume_modifier
	
	ui_player.play()

func play_ui_hover() -> void:
	if config.ui_hover_enabled:
		play_ui_sound("ui/menu_hover")

func play_ui_click() -> void:
	play_ui_sound("ui/menu_click")

func play_ui_back() -> void:
	play_ui_sound("ui/menu_back")

func play_ui_confirm() -> void:
	play_ui_sound("ui/menu_confirm")

func play_ui_error() -> void:
	play_ui_sound("ui/menu_error")

# ==================== 🌫️ AMBIENT ====================

func play_ambient(sound_name: String, loop: bool = true, volume_db: float = -999.0) -> void:
	if not config.enable_ambient_sounds:
		return
	
	var stream = _get_sound(sound_name, "sfx")
	if not stream:
		return
	
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
	elif stream is AudioStreamOggVorbis:
		stream.loop = loop
	
	ambient_player.stream = stream
	
	if volume_db != -999.0:
		ambient_player.volume_db = volume_db
	else:
		ambient_player.volume_db = config.ambient_volume_modifier
	
	ambient_player.play()

func stop_ambient(fade_duration: float = 1.0) -> void:
	if not ambient_player.playing:
		return
	
	var tween = create_tween()
	tween.tween_property(ambient_player, "volume_db", -80.0, fade_duration)
	await tween.finished
	ambient_player.stop()

# ==================== 🎯 HELPERS ESPECÍFICOS DEL JUEGO ====================

# COMBATE
func play_impact_sound(damage: int, is_critical: bool = false) -> void:
	var volume = config.impact_volume_modifier
	
	if is_critical:
		play_sfx("impact/hit_critical", volume)
	elif damage >= 3:
		play_sfx("impact/hit_heavy", volume)
	elif damage >= 2:
		play_sfx_random(["impact/hit_medium_1", "impact/hit_medium_2"], volume)
	else:
		play_sfx_random(["impact/hit_light_1", "impact/hit_light_2", "impact/hit_light_3"], volume)

func play_weapon_swing(character_type: String) -> void:
	var volume = config.weapon_volume_modifier
	
	match character_type:
		"knight":
			play_sfx_random([
				"combat/knight/sword_swing_1",
				"combat/knight/sword_swing_2",
				"combat/knight/sword_swing_3"
			], volume)
		"archer":
			play_sfx("combat/archer/bow_draw", volume)
			await get_tree().create_timer(0.1).timeout
			play_sfx("combat/archer/arrow_shoot", volume)
		"cleric":
			play_sfx("combat/cleric/cup_throw", volume)

func play_heal_sound(is_critical: bool = false) -> void:
	if is_critical:
		play_sfx("combat/cleric/heal_critical")
	else:
		play_sfx("combat/cleric/heal_receive")

# RONDAS
func play_round_start() -> void:
	duck_music()
	play_sfx("rounds/round_start", 3.0)
	await get_tree().create_timer(2.0).timeout
	unduck_music()

func play_round_complete() -> void:
	play_sfx("rounds/round_complete", 3.0)

func play_round_failed() -> void:
	play_sfx("rounds/round_failed", 3.0)

func play_boss_warning() -> void:
	duck_music()
	play_sfx("rounds/boss_warning", 5.0)
	await get_tree().create_timer(1.5).timeout
	unduck_music()

func play_victory() -> void:
	play_sfx("rounds/victory_fanfare", 5.0)

func play_game_over() -> void:
	play_sfx("rounds/game_over_sting", 3.0)
# COMUNICACIÓN
func play_message_send() -> void:
	play_sfx("communication/message_send", -3.0)

func play_message_receive() -> void:
	play_sfx("communication/message_receive", -3.0)
# 🆕 DOWNED SYSTEM
func play_downed_sound() -> void:
	play_sfx("downed/player_downed", config.vol_downed)

func play_revive_complete() -> void:
	play_sfx("downed/revive_complete", config.vol_downed)

func play_bleedout_death() -> void:
	play_sfx("downed/bleedout_death", config.vol_downed + 3.0)

# ==================== 🗂️ GESTIÓN DE CACHE ====================

func _get_sound(sound_name: String, category: String) -> AudioStream:
	var cache_key = category + "/" + sound_name
	
	if sfx_cache.has(cache_key):
		return sfx_cache[cache_key]
	
	var base_path = "res://audio/" + category + "/" + sound_name
	var extensions = [".wav", ".ogg", ".mp3"]
	
	for ext in extensions:
		var full_path = base_path + ext
		
		if ResourceLoader.exists(full_path):
			var stream = load(full_path) as AudioStream
			
			if stream:
				sfx_cache[cache_key] = stream
				return stream
	
	push_error("❌ Audio file not found: ", base_path)
	return null

func preload_sounds(sound_list: Array[String], category: String) -> void:
	print("📦 Preloading %d sounds from %s..." % [sound_list.size(), category])
	
	for sound_name in sound_list:
		_get_sound(sound_name, category)
	
	print("  ✅ Preload complete")

func clear_cache() -> void:
	sfx_cache.clear()
	music_cache.clear()
	print("🗑️ Audio cache cleared")

# ==================== 🛑 CONTROL GLOBAL ====================

func stop_all_sfx() -> void:
	for player in sfx_players:
		player.stop()
	
	for player in spatial_players:
		player.stop()
	
	ui_player.stop()

func stop_all() -> void:
	stop_all_sfx()
	music_player.stop()
	ambient_player.stop()
	current_music = ""
	is_boss_music_active = false

func mute_all(muted: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS_MASTER), muted)

func set_master_volume(volume_db: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_MASTER), volume_db)
	config.master_volume = volume_db

func set_music_volume(volume_db: float) -> void:
	var bus_idx = AudioServer.get_bus_index(BUS_MUSIC)
	if bus_idx != -1:
		AudioServer.set_bus_volume_db(bus_idx, volume_db)
		config.music_volume = volume_db
		original_music_volume = volume_db

func set_sfx_volume(volume_db: float) -> void:
	var bus_idx = AudioServer.get_bus_index(BUS_SFX)
	if bus_idx != -1:
		AudioServer.set_bus_volume_db(bus_idx, volume_db)
		config.sfx_volume = volume_db

# ==================== 📊 DEBUG ====================

func print_status() -> void:
	print("═══════════════════════════════════")
	print("🎵 AudioManager Status")
	print("  Music: ", current_music if not current_music.is_empty() else "None")
	print("  Boss Music: ", is_boss_music_active)
	print("  Ducked: ", is_ducked)
	print("  Active SFX: ", _get_active_sfx_count())
	print("  Active Spatial: ", _get_active_spatial_count())
	print("  Cache Size: ", sfx_cache.size())
	print("═══════════════════════════════════")

func _get_active_sfx_count() -> int:
	var count = 0
	for player in sfx_players:
		if player.playing:
			count += 1
	return count

func _get_active_spatial_count() -> int:
	var count = 0
	for player in spatial_players:
		if player.playing:
			count += 1
	return count


## Establecer volumen maestro (0-100)
func set_master_volume_percentage(percentage: float) -> void:
	var db = _percentage_to_db(percentage)
	set_master_volume(db)

## Establecer volumen de música (0-100)
func set_music_volume_percentage(percentage: float) -> void:
	var db = _percentage_to_db(percentage)
	set_music_volume(db)

## Establecer volumen de SFX (0-100)
func set_sfx_volume_percentage(percentage: float) -> void:
	var db = _percentage_to_db(percentage)
	set_sfx_volume(db)

## Obtener volumen maestro (0-100)
func get_master_volume_percentage() -> float:
	var db = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(BUS_MASTER))
	return _db_to_percentage(db)

## Obtener volumen de música (0-100)
func get_music_volume_percentage() -> float:
	var bus_idx = AudioServer.get_bus_index(BUS_MUSIC)
	if bus_idx == -1:
		return 70.0
	var db = AudioServer.get_bus_volume_db(bus_idx)
	return _db_to_percentage(db)

## Obtener volumen de SFX (0-100)
func get_sfx_volume_percentage() -> float:
	var bus_idx = AudioServer.get_bus_index(BUS_SFX)
	if bus_idx == -1:
		return 90.0
	var db = AudioServer.get_bus_volume_db(bus_idx)
	return _db_to_percentage(db)
