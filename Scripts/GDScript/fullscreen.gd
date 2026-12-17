
extends Node

const CONFIG_PATH := "user://config.cfg"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("full_screen"):
		_toggle_fullscreen()


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()

	var fullscreen := (
		mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)

	if fullscreen:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_WINDOWED
		)

		_save_fullscreen_state(false)

		print("🖥️ Tela cheia desativada.")

	else:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN
		)

		_save_fullscreen_state(true)

		print("🖥️ Tela cheia ativada.")


func _save_fullscreen_state(enabled: bool) -> void:
	var cfg := ConfigFile.new()

	var err := cfg.load(CONFIG_PATH)

	if err != OK and err != ERR_FILE_NOT_FOUND:
		push_error("Erro ao carregar config.cfg: %s" % err)
		return

	cfg.set_value(
		"video",
		"tela_cheia",
		enabled
	)

	var save_err := cfg.save(CONFIG_PATH)

	if save_err != OK:
		push_error(
			"Erro ao salvar estado da tela cheia: %s"
			% save_err
		)
	else:
		print("💾 Estado da tela cheia salvo: ", enabled)
