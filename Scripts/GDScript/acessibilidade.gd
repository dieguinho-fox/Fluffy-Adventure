
extends Control

const CONFIG_PATH := "user://config.cfg"

const MIN_WIDTH := 800
const MIN_HEIGHT := 600

# Resoluções comuns, organizadas da maior para a menor.
const COMMON_RESOLUTIONS: Array[Vector2i] = [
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

var resolutions: Array[Vector2i] = []
var loading_resolution := false


# ==============================
# READY
# ==============================
func _ready() -> void:

	# ==============================
	# CONTROLES: SOMENTE ANDROID
	# ==============================

	var is_android: bool = OS.get_name() == "Android"

	$VBoxContainer/Controles.visible = is_android

	if not is_android:
		Globals.controles_enabled = false

		print("🖥️ PC detectado: controles na tela desativados.")


	# ==============================
	# CONECTAR SINAL DE TELA CHEIA
	# ==============================

	var fullscreen_callable := Callable(
		self,
		"_on_tela_cheia_toggled"
	)

	if not $VBoxContainer/TelaCheia.toggled.is_connected(fullscreen_callable):
		$VBoxContainer/TelaCheia.toggled.connect(fullscreen_callable)


	# ==============================
	# RESOLUÇÕES
	# ==============================

	_populate_resolution_list()

	var resolution_option: OptionButton = $VBoxContainer/Resolucoes

	var resolution_callable := Callable(
		self,
		"_on_resolucoes_item_selected"
	)

	if not resolution_option.item_selected.is_connected(resolution_callable):
		resolution_option.item_selected.connect(resolution_callable)


	# ==============================
	# TELA CHEIA: SOMENTE PC
	# ==============================

	if is_android:

		$VBoxContainer/TelaCheia.visible = false
		$VBoxContainer/Resolucoes.visible = false
		$VBoxContainer/ResolucaoLabel.visible = false

		print("📱 Android detectado: opções de tela cheia e resolução ocultadas.")

	else:

		var config_fullscreen := ConfigFile.new()
		var fullscreen_err := config_fullscreen.load(CONFIG_PATH)

		if fullscreen_err == OK:

			var fullscreen_enabled: bool = bool(
				config_fullscreen.get_value(
					"video",
					"tela_cheia",
					false
				)
			)

			$VBoxContainer/TelaCheia.button_pressed = fullscreen_enabled

			if fullscreen_enabled:

				DisplayServer.window_set_mode(
					DisplayServer.WINDOW_MODE_FULLSCREEN
				)

			else:

				DisplayServer.window_set_mode(
					DisplayServer.WINDOW_MODE_WINDOWED
				)

			print(
				"🖥️ Tela cheia: ",
				"ATIVADA" if fullscreen_enabled else "DESATIVADA"
			)

		else:

			$VBoxContainer/TelaCheia.button_pressed = false

			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED
			)


	# ==============================
	# CARREGAR CONFIGURAÇÕES
	# ==============================

	var config := ConfigFile.new()
	var err := config.load(CONFIG_PATH)

	if err == OK:

		# ==============================
		# LEGENDAS
		# ==============================

		var legendas_enabled: bool = bool(
			config.get_value(
				"video",
				"legendas",
				true
			)
		)

		$VBoxContainer/Legendas.button_pressed = legendas_enabled

		print(
			"🎬 Legendas: ",
			"ATIVADAS" if legendas_enabled else "DESATIVADAS"
		)


		# ==============================
		# CONTROLES
		# ==============================

		if is_android:

			var controles_enabled: bool = bool(
				config.get_value(
					"gameplay",
					"controles",
					true
				)
			)

			$VBoxContainer/Controles.button_pressed = controles_enabled
			Globals.controles_enabled = controles_enabled

			print(
				"🎮 Controles na tela: ",
				"ATIVADOS" if controles_enabled else "DESATIVADOS"
			)

		else:

			$VBoxContainer/Controles.button_pressed = false
			Globals.controles_enabled = false


		# ==============================
		# TUTORIAIS
		# ==============================

		var tutoriais_enabled: bool = bool(
			config.get_value(
				"gameplay",
				"tutoriais",
				true
			)
		)

		$VBoxContainer/Tutoriais.button_pressed = tutoriais_enabled

		Globals.tutoriais_enabled = tutoriais_enabled

		print(
			"📖 Tutoriais: ",
			"ATIVADOS" if tutoriais_enabled else "DESATIVADOS"
		)


		# ==============================
		# RESOLUÇÃO SALVA
		# ==============================

		if not is_android:

			var saved_width: int = int(
				config.get_value(
					"video",
					"resolution_width",
					-1
				)
			)

			var saved_height: int = int(
				config.get_value(
					"video",
					"resolution_height",
					-1
				)
			)

			if saved_width > 0 and saved_height > 0:

				var saved_resolution := Vector2i(
					saved_width,
					saved_height
				)

				var saved_id: int = resolutions.find(saved_resolution)

				if saved_id != -1:

					_select_resolution(saved_id)

					if not _is_fullscreen():
						_apply_selected_resolution()

					print(
						"📂 Resolução carregada: ",
						saved_width,
						"x",
						saved_height
					)

				else:

					_select_current_resolution()

			else:

				_select_current_resolution()

	else:

		# ==============================
		# CONFIGURAÇÃO PADRÃO
		# ==============================

		$VBoxContainer/Legendas.button_pressed = true
		$VBoxContainer/Controles.button_pressed = is_android
		$VBoxContainer/Tutoriais.button_pressed = true

		if not is_android:

			$VBoxContainer/TelaCheia.button_pressed = false

			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED
			)

			Globals.controles_enabled = false

			_select_current_resolution()

		else:

			Globals.controles_enabled = true

		Globals.tutoriais_enabled = true

		_save_current_settings()


	_update_resolution_visibility()


# ==============================
# DETECTAR RESOLUÇÕES
# ==============================
func _populate_resolution_list() -> void:

	resolutions.clear()

	var resolution_option: OptionButton = $VBoxContainer/Resolucoes

	resolution_option.clear()

	if OS.get_name() == "Android":
		return

	var screen: int = DisplayServer.window_get_current_screen()
	var screen_size: Vector2i = DisplayServer.screen_get_size(screen)

	for resolution in COMMON_RESOLUTIONS:

		if resolution.x > screen_size.x:
			continue

		if resolution.y > screen_size.y:
			continue

		if resolution.x < MIN_WIDTH or resolution.y < MIN_HEIGHT:
			continue

		resolutions.append(resolution)

	# Inclui o tamanho atual da janela caso não esteja na lista.
	var current_size: Vector2i = DisplayServer.window_get_size()

	if (
		current_size.x >= MIN_WIDTH
		and current_size.y >= MIN_HEIGHT
		and current_size.x <= screen_size.x
		and current_size.y <= screen_size.y
		and not resolutions.has(current_size)
	):
		resolutions.append(current_size)

	# Ordena da maior para a menor resolução.
	resolutions.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			return a.x * a.y > b.x * b.y
	)

	for resolution in resolutions:

		resolution_option.add_item(
			"%d × %d" % [resolution.x, resolution.y]
		)

	print("🖥️ %d resoluções disponíveis." % resolutions.size())


# ==============================
# SELECIONAR RESOLUÇÃO
# ==============================
func _select_resolution(id: int) -> void:

	if id < 0 or id >= resolutions.size():
		return

	loading_resolution = true

	$VBoxContainer/Resolucoes.select(id)

	loading_resolution = false


# ==============================
# RESOLUÇÃO ATUAL
# ==============================
func _select_current_resolution() -> void:

	if resolutions.is_empty():
		return

	var current_size: Vector2i = DisplayServer.window_get_size()

	var id: int = resolutions.find(current_size)

	if id == -1:
		id = 0

	_select_resolution(id)


# ==============================
# SELEÇÃO DO OPTIONBUTTON
# ==============================
func _on_resolucoes_item_selected(index: int) -> void:

	if loading_resolution:
		return

	if OS.get_name() == "Android":
		return

	if _is_fullscreen():
		return

	if index < 0 or index >= resolutions.size():
		return

	_apply_selected_resolution()
	_save_current_settings()


# ==============================
# APLICAR RESOLUÇÃO SELECIONADA
# ==============================
func _apply_selected_resolution() -> void:

	if OS.get_name() == "Android":
		return

	if _is_fullscreen():
		return

	var id: int = $VBoxContainer/Resolucoes.selected

	if id < 0 or id >= resolutions.size():
		return

	var resolution: Vector2i = resolutions[id]

	DisplayServer.window_set_size(resolution)

	# Centraliza a janela no monitor atual.
	var screen: int = DisplayServer.window_get_current_screen()
	var screen_position: Vector2i = DisplayServer.screen_get_position(screen)
	var screen_size: Vector2i = DisplayServer.screen_get_size(screen)

	var window_position: Vector2i = screen_position + (
		screen_size - resolution
	) / 2

	DisplayServer.window_set_position(window_position)

	print(
		"🪟 Resolução da janela alterada para: ",
		resolution.x,
		"x",
		resolution.y
	)


# ==============================
# VERIFICAR TELA CHEIA
# ==============================
func _is_fullscreen() -> bool:

	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()

	return (
		mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)


# ==============================
# VISIBILIDADE DA RESOLUÇÃO
# ==============================
func _update_resolution_visibility() -> void:

	if OS.get_name() == "Android":

		$VBoxContainer/Resolucoes.visible = false
		$VBoxContainer/ResolucaoLabel.visible = false

		return

	var visible_resolution: bool = not _is_fullscreen()

	$VBoxContainer/Resolucoes.visible = visible_resolution
	$VBoxContainer/ResolucaoLabel.visible = visible_resolution


# ==============================
# TELA CHEIA
# ==============================
func _on_tela_cheia_toggled(
	toggled_on: bool
) -> void:

	if OS.get_name() == "Android":
		return

	print(
		"🖥️ Tela cheia: ",
		"ATIVADA" if toggled_on else "DESATIVADA"
	)

	if toggled_on:

		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN
		)

	else:

		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_WINDOWED
		)

		# Aguarda o Godot concluir a troca para modo janela.
		call_deferred("_apply_selected_resolution")

	# Atualiza a visibilidade depois da mudança de modo.
	call_deferred("_update_resolution_visibility")

	_save_current_settings()


# ==============================
# LEGENDAS
# ==============================
func _on_legendas_toggled(
	toggled_on: bool
) -> void:

	print(
		"🎬 Legendas: ",
		"ON" if toggled_on else "OFF"
	)

	_save_current_settings()


# ==============================
# CONTROLES
# ==============================
func _on_controles_toggled(
	toggled_on: bool
) -> void:

	# Exclusivo do Android.
	if OS.get_name() != "Android":
		Globals.controles_enabled = false
		$VBoxContainer/Controles.button_pressed = false
		return

	Globals.controles_enabled = toggled_on

	print(
		"🎮 Controles: ",
		"ATIVADOS" if toggled_on else "DESATIVADOS"
	)

	_save_current_settings()


# ==============================
# TUTORIAIS
# ==============================
func _on_tutoriais_toggled(
	toggled_on: bool
) -> void:

	Globals.tutoriais_enabled = toggled_on

	print(
		"📖 Tutoriais: ",
		"ATIVADOS" if toggled_on else "DESATIVADOS"
	)

	_save_current_settings()


# ==============================
# SALVAR CONFIGURAÇÕES
# ==============================
func _save_current_settings() -> void:

	var config := ConfigFile.new()

	var load_err := config.load(CONFIG_PATH)

	if load_err != OK and load_err != ERR_FILE_NOT_FOUND:

		push_error(
			"Erro ao carregar config.cfg. Código: %s"
			% load_err
		)

		return


	# ==============================
	# VÍDEO
	# ==============================

	config.set_value(
		"video",
		"legendas",
		$VBoxContainer/Legendas.button_pressed
	)


	# ==============================
	# TELA CHEIA E RESOLUÇÃO
	# ==============================

	if OS.get_name() != "Android":

		config.set_value(
			"video",
			"tela_cheia",
			$VBoxContainer/TelaCheia.button_pressed
		)

		var id: int = $VBoxContainer/Resolucoes.selected

		if id >= 0 and id < resolutions.size():

			config.set_value(
				"video",
				"resolution_width",
				resolutions[id].x
			)

			config.set_value(
				"video",
				"resolution_height",
				resolutions[id].y
			)


	# ==============================
	# GAMEPLAY
	# ==============================

	# A preferência de controles só é salva no Android.
	if OS.get_name() == "Android":

		config.set_value(
			"gameplay",
			"controles",
			$VBoxContainer/Controles.button_pressed
		)

	config.set_value(
		"gameplay",
		"tutoriais",
		$VBoxContainer/Tutoriais.button_pressed
	)


	# ==============================
	# SALVAR
	# ==============================

	var save_err := config.save(CONFIG_PATH)

	if save_err == OK:

		print("💾 Configurações salvas.")

	else:

		push_error(
			"Erro ao salvar configurações. Código: %s"
			% save_err
		)


# ==============================
# VOLTAR
# ==============================
func _on_voltar_pressed() -> void:

	_save_current_settings()

	get_tree().change_scene_to_file(
		"res://cenas/menu.tscn"
	)
