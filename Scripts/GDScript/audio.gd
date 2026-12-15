
extends Control

@onready var music_off: CheckBox = $VBoxContainer/MusicOff
@onready var sound_off: CheckBox = $VBoxContainer/SoundOff
@onready var audio_output: OptionButton = $VBoxContainer/Saida

const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"

const CONFIG_PATH := "user://audio_device.cfg"
const CONFIG_SECTION := "audio"
const CONFIG_KEY := "output_device"

var device_list: Array[String] = []


func _ready() -> void:
	$VBoxContainer/MusicOff.grab_focus()

	_load_settings()

	music_off.toggled.connect(_on_music_off_toggled)
	sound_off.toggled.connect(_on_sound_off_toggled)

	_load_audio_devices()
	_load_saved_device()

	audio_output.item_selected.connect(_on_audio_output_selected)


# --------------------
# Toggle de Música
# --------------------
func _on_music_off_toggled(pressed: bool) -> void:
	var idx := AudioServer.get_bus_index(BUS_MUSIC)

	if idx != -1:
		AudioServer.set_bus_mute(idx, pressed)

	_save_settings()


# --------------------
# Toggle de Sons (SFX)
# --------------------
func _on_sound_off_toggled(pressed: bool) -> void:
	var idx := AudioServer.get_bus_index(BUS_SFX)

	if idx != -1:
		AudioServer.set_bus_mute(idx, pressed)

	_save_settings()


# --------------------
# Seleção de saída de áudio
# --------------------
func _load_audio_devices() -> void:
	audio_output.clear()
	device_list.clear()

	audio_output.add_item("Saída padrão", 0)
	device_list.append("")

	var outputs := AudioServer.get_output_device_list()

	for device in outputs:
		audio_output.add_item(device)
		device_list.append(device)


func _load_saved_device() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(CONFIG_PATH)

	if err != OK:
		audio_output.select(0)
		return

	var saved: String = cfg.get_value(
		CONFIG_SECTION,
		CONFIG_KEY,
		""
	)

	if saved == "":
		audio_output.select(0)
		return

	var index := device_list.find(saved)

	if index == -1:
		_show_audio_error()
		audio_output.select(0)
		AudioServer.set_output_device("")
		return

	audio_output.select(index)
	_apply_audio_device(saved)


func _on_audio_output_selected(index: int) -> void:
	if index == 0:
		AudioServer.set_output_device("")
		_save_audio_device("")
		return

	var selected_device := device_list[index]
	var current_devices := AudioServer.get_output_device_list()

	if not current_devices.has(selected_device):
		_show_audio_error()
		audio_output.select(0)
		AudioServer.set_output_device("")
		_save_audio_device("")
		return

	_apply_audio_device(selected_device)
	_save_audio_device(selected_device)


func _apply_audio_device(device: String) -> void:
	print("🔊 Mudando saída de áudio para: ", device)
	AudioServer.set_output_device(device)


func _save_audio_device(device: String) -> void:
	var cfg := ConfigFile.new()

	cfg.set_value(CONFIG_SECTION, CONFIG_KEY, device)
	cfg.save(CONFIG_PATH)


func _show_audio_error() -> void:
	var titulo := "Saída de Áudio"
	var mensagem := (
		"A saída de som selecionada não foi encontrada.\n"
		+ "Voltando para a saída padrão."
	)

	if OS.get_name() == "Windows":
		OS.alert(mensagem, titulo)
	else:
		push_warning(titulo + ": " + mensagem)


# --------------------
# Salvar / Carregar
# --------------------
func _save_settings() -> void:
	var cfg := ConfigFile.new()

	cfg.set_value("audio", "music_off", music_off.button_pressed)
	cfg.set_value("audio", "sound_off", sound_off.button_pressed)

	cfg.save("user://audio_mute.cfg")


func _load_settings() -> void:
	var cfg := ConfigFile.new()

	if cfg.load("user://audio_mute.cfg") == OK:
		music_off.button_pressed = cfg.get_value(
			"audio", "music_off", false
		)

		sound_off.button_pressed = cfg.get_value(
			"audio", "sound_off", false
		)

	_on_music_off_toggled(music_off.button_pressed)
	_on_sound_off_toggled(sound_off.button_pressed)


# --------------------
# Voltar
# --------------------
func _on_voltar_pressed() -> void:
	get_tree().change_scene_to_file("res://cenas/menu.tscn")
