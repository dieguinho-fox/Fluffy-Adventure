
extends CanvasLayer

var player: CharacterBody2D = null
var pause_button: CanvasItem = null
var jump_button: CanvasItem = null
var dash_button: CanvasItem = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	pause_button = find_child("ui_pause", true, false) as CanvasItem
	jump_button = find_child("ui_jump", true, false) as CanvasItem
	dash_button = find_child("ui_dash_", true, false) as CanvasItem

	# Compatibilidade com o nome alternativo do botão de dash.
	if not is_instance_valid(dash_button):
		dash_button = find_child("ui_dash", true, false) as CanvasItem

	procurar_player()
	atualizar_controles()


func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		procurar_player()

	atualizar_controles()


func procurar_player() -> void:
	var encontrado := get_tree().get_first_node_in_group("player")

	if encontrado is CharacterBody2D:
		player = encontrado as CharacterBody2D


func atualizar_controles() -> void:
	# Os controles só devem aparecer no Android.
	if OS.get_name() != "Android":
		visible = false
		return

	if not is_instance_valid(player):
		visible = false
		return

	if player.is_dead:
		visible = false
		return

	visible = Globals.controles_enabled

	# Estes botões não serão utilizados nesta versão.
	if is_instance_valid(jump_button):
		jump_button.hide()

	if is_instance_valid(dash_button):
		dash_button.hide()

	# O botão de pausa segue as regras do próprio jogador.
	if is_instance_valid(pause_button):
		pause_button.visible = (
			Globals.controles_enabled
			and player.pode_pausar()
		)
