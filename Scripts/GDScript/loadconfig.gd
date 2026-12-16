
extends Node

const VIDEO_CONFIG_PATH := "user://config.cfg"
const AUDIO_CONFIG_PATH := "user://audio_mute.cfg"
const AUDIO_DEVICE_CONFIG_PATH := "user://audio_device.cfg"

const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"

# Resoluções utilizadas pelo sistema antigo.
# Mantidas para compatibilidade com resolution_id.
const LEGACY_RESOLUTIONS: Array[Vector2i] = [
	Vector2i(3840, 2160),
	Vector2i(2560, 1440),
	Vector2i(1920, 1080),
	Vector2i(1600, 900),
	Vector2i(1440, 900),
	Vector2i(1366, 768),
	Vector2i(1360, 768),
	Vector2i(1280, 1024),
	Vector2i(1280, 960),
	Vector2i(1280, 800),
	Vector2i(1280, 720),
	Vector2i(1152, 864),
	Vector2i(1024, 768),
	Vector2i(800, 600)
]

const FPS_VALUES: Array[int] = [
	30, 60, 75, 120, 144, 240, 0
]

const TEXTURE_FILTERS := [
	RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST,
	RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR
]

const MSAA_2D_VALUES := [
	Viewport.MSAA_DISABLED,
	Viewport.MSAA_2X,
	Viewport.MSAA_4X,
	Viewport.MSAA_8X
]


func _ready() -> void:
	print("⚙️ Carregando configurações...")

	_apply_video_settings()
	_apply_gameplay_settings()
	_apply_audio_settings()
	_apply_audio_device()

	print("✅ Todas as configurações foram aplicadas.")

	queue_free()


# =========================================================
# VÍDEO
# =========================================================

func _apply_video_settings() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(VIDEO_CONFIG_PATH)

	if err != OK and err != ERR_FILE_NOT_FOUND:
		push_error("Erro ao carregar config.cfg: %s" % err)

	var is_android: bool = OS.get_name() == "Android"

	# ---------------------------------------------------------
	# TELA CHEIA
	# ---------------------------------------------------------

	var fullscreen: bool = bool(
		cfg.get_value(
			"video",
			"tela_cheia",
			cfg.get_value("video", "fullscreen", false)
		)
	)

	if is_android:
		fullscreen = true

		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN
		)

		print("📱 Android detectado: tela cheia forçada.")

	elif fullscreen:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN
		)

	else:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_MAXIMIZED
		)

		_apply_saved_resolution(cfg)

	# ---------------------------------------------------------
	# VSYNC
	# ---------------------------------------------------------

	var vsync: bool = bool(
		cfg.get_value("video", "vsync", true)
	)

	if vsync:
		Engine.max_fps = 0

		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED
		)

	else:
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_DISABLED
		)

		_apply_fps_limit(
			int(cfg.get_value("video", "fps_limit", 6))
		)

	# ---------------------------------------------------------
	# FPS
	# ---------------------------------------------------------

	var fps_id: int = int(
		cfg.get_value("video", "fps_limit", 6)
	)

	fps_id = clampi(fps_id, 0, FPS_VALUES.size() - 1)

	if not vsync:
		_apply_fps_limit(fps_id)

	# ---------------------------------------------------------
	# FILTRO DE TEXTURA
	# ---------------------------------------------------------

	var filter_id: int = int(
		cfg.get_value("video", "texture_filter", 0)
	)

	filter_id = clampi(
		filter_id,
		0,
		TEXTURE_FILTERS.size() - 1
	)

	RenderingServer.viewport_set_default_canvas_item_texture_filter(
		get_viewport().get_viewport_rid(),
		TEXTURE_FILTERS[filter_id]
	)

	# ---------------------------------------------------------
	# ANTISSERRILHADO MSAA 2D
	# ---------------------------------------------------------

	var msaa_id: int = int(
		cfg.get_value("video", "msaa_2d", 0)
	)

	msaa_id = clampi(
		msaa_id,
		0,
		MSAA_2D_VALUES.size() - 1
	)

	get_viewport().msaa_2d = MSAA_2D_VALUES[msaa_id]

	print("🖥️ Configurações de vídeo aplicadas.")


# =========================================================
# RESOLUÇÃO
# =========================================================

func _apply_saved_resolution(cfg: ConfigFile) -> void:
	var screen_id: int = DisplayServer.window_get_current_screen()
	var screen_size: Vector2i = DisplayServer.screen_get_size(screen_id)

	var resolution := Vector2i.ZERO

	# ---------------------------------------------------------
	# Novo formato: largura e altura
	# ---------------------------------------------------------

	var saved_width: int = int(
		cfg.get_value("video", "resolution_width", -1)
	)

	var saved_height: int = int(
		cfg.get_value("video", "resolution_height", -1)
	)

	if saved_width > 0 and saved_height > 0:
		resolution = Vector2i(saved_width, saved_height)

	# ---------------------------------------------------------
	# Formato antigo: resolution_id
	# ---------------------------------------------------------

	elif cfg.has_section_key("video", "resolution_id"):
		var resolution_id: int = int(
			cfg.get_value("video", "resolution_id", 0)
		)

		resolution_id = clampi(
			resolution_id,
			0,
			LEGACY_RESOLUTIONS.size() - 1
		)

		resolution = LEGACY_RESOLUTIONS[resolution_id]

		print("📂 Resolução antiga encontrada. Compatibilidade ativada.")

	# ---------------------------------------------------------
	# Configuração padrão
	# ---------------------------------------------------------

	else:
		resolution = Vector2i(1280, 720)

	# ---------------------------------------------------------
	# Limitar resolução ao tamanho do monitor
	# ---------------------------------------------------------

	if resolution.x > screen_size.x or resolution.y > screen_size.y:
		var scale_x: float = float(screen_size.x) / float(resolution.x)
		var scale_y: float = float(screen_size.y) / float(resolution.y)

		var scale_factor: float = minf(scale_x, scale_y)

		resolution = Vector2i(
			roundi(resolution.x * scale_factor),
			roundi(resolution.y * scale_factor)
		)

		print("⚠️ Resolução reduzida para caber no monitor.")

	# Evita dimensões inválidas.
	resolution.x = maxi(resolution.x, 1)
	resolution.y = maxi(resolution.y, 1)

	# ---------------------------------------------------------
	# Aplicar e centralizar janela
	# ---------------------------------------------------------

	DisplayServer.window_set_size(resolution)

	var screen_position: Vector2i = DisplayServer.screen_get_position(
		screen_id
	)

	var window_position: Vector2i = screen_position + (
		screen_size - resolution
	) / 2

	DisplayServer.window_set_position(window_position)

	print(
		"🪟 Resolução aplicada: ",
		resolution.x,
		"x",
		resolution.y
	)


# =========================================================
# FPS
# =========================================================

func _apply_fps_limit(id: int) -> void:
	id = clampi(id, 0, FPS_VALUES.size() - 1)

	Engine.max_fps = FPS_VALUES[id]

	print("⚡ Limite de FPS: ", Engine.max_fps)


# =========================================================
# GAMEPLAY
# =========================================================

func _apply_gameplay_settings() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(VIDEO_CONFIG_PATH)

	if err != OK and err != ERR_FILE_NOT_FOUND:
		push_error("Erro ao carregar configurações de gameplay: %s" % err)

	var is_android: bool = OS.get_name() == "Android"

	# ---------------------------------------------------------
	# CUTSCENES
	# ---------------------------------------------------------

	var cutscenes_disabled: bool = bool(
		cfg.get_value(
			"video",
			"cutscenes_disabled",
			false
		)
	)

	Globals.cutscenes_disabled = cutscenes_disabled

	# ---------------------------------------------------------
	# LEGENDAS
	# ---------------------------------------------------------

	var legendas_enabled: bool = bool(
		cfg.get_value(
			"video",
			"legendas",
			true
		)
	)

	Globals.legendas_enabled = legendas_enabled

	# ---------------------------------------------------------
	# TUTORIAIS
	# ---------------------------------------------------------

	var tutoriais_enabled: bool = bool(
		cfg.get_value(
			"gameplay",
			"tutoriais",
			true
		)
	)

	Globals.tutoriais_enabled = tutoriais_enabled

	# ---------------------------------------------------------
	# CONTROLES NA TELA
	# Somente Android
	# ---------------------------------------------------------

	if is_android:
		var controles_enabled: bool = bool(
			cfg.get_value(
				"gameplay",
				"controles",
				true
			)
		)

		Globals.controles_enabled = controles_enabled

	else:
		Globals.controles_enabled = false

	# ---------------------------------------------------------
	# LOGS
	# ---------------------------------------------------------

	print(
		"🎮 Controles: ",
		"ATIVADOS" if Globals.controles_enabled else "DESATIVADOS"
	)

	print(
		"📖 Tutoriais: ",
		"ATIVADOS" if Globals.tutoriais_enabled else "DESATIVADOS"
	)

	print(
		"🎞️ Cutscenes: ",
		"DESATIVADAS" if Globals.cutscenes_disabled else "ATIVADAS"
	)

	print(
		"💬 Legendas: ",
		"ATIVADAS" if Globals.legendas_enabled else "DESATIVADAS"
	)


# =========================================================
# ÁUDIO: MÚSICA E EFEITOS
# =========================================================

func _apply_audio_settings() -> void:
	var cfg := ConfigFile.new()

	var err := cfg.load(AUDIO_CONFIG_PATH)

	if err != OK:
		print("🔊 Configurações de áudio padrão aplicadas.")
		_set_audio_mute(BUS_MUSIC, false)
		_set_audio_mute(BUS_SFX, false)
		return

	var music_off: bool = bool(
		cfg.get_value("audio", "music_off", false)
	)

	var sound_off: bool = bool(
		cfg.get_value("audio", "sound_off", false)
	)

	_set_audio_mute(BUS_MUSIC, music_off)
	_set_audio_mute(BUS_SFX, sound_off)

	print("🔊 Configurações de áudio aplicadas.")


func _set_audio_mute(bus_name: String, muted: bool) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)

	if bus_index != -1:
		AudioServer.set_bus_mute(bus_index, muted)


# =========================================================
# ÁUDIO: DISPOSITIVO DE SAÍDA
# =========================================================

func _apply_audio_device() -> void:
	var cfg := ConfigFile.new()

	var err := cfg.load(AUDIO_DEVICE_CONFIG_PATH)

	if err != OK:
		AudioServer.set_output_device("")
		print("🔊 Usando saída de áudio padrão.")
		return

	var saved_device: String = str(
		cfg.get_value("audio", "output_device", "")
	)

	# ---------------------------------------------------------
	# Saída padrão
	# ---------------------------------------------------------

	if saved_device.is_empty():
		AudioServer.set_output_device("")
		print("🔊 Saída de áudio padrão selecionada.")
		return

	# ---------------------------------------------------------
	# Verificar se o dispositivo ainda existe
	# ---------------------------------------------------------

	var available_devices: PackedStringArray = (
		AudioServer.get_output_device_list()
	)

	if available_devices.has(saved_device):
		AudioServer.set_output_device(saved_device)

		print("🔊 Saída de áudio carregada: ", saved_device)

	else:
		AudioServer.set_output_device("")

		push_warning(
			"Saída de áudio não encontrada: "
			+ saved_device
			+ ". Usando a saída padrão."
		)
