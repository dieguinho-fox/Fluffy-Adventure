
extends Control

@onready var content_label: RichTextLabel = $ColorRect/Content_Label
@onready var type_label: Label = $ColorRect/MarginContainer/label_margin/type_label

@onready var baixar_button: Button = $baixar
@onready var lembrar_button: Button = $lembrar
@onready var ok_button: Button = $Ok
@onready var deslogar_button: Button = $Deslogar

var update_version: String = ""
var changelog: String = ""
var download_url: String = ""

const TITULO_TAMANHO: int = 50
const LINK_COR: String = "#0089ff"

const VELOCIDADE_RODAGEM: float = 50.0
const SENSIBILIDADE_ARRASTE: float = 1.0

var arrastando := false
var inicio_arraste := Vector2.ZERO
var valor_scroll_inicio: float = 0.0
var movimento_arraste := false


func _ready() -> void:
	baixar_button.focus_mode = Control.FOCUS_ALL
	baixar_button.call_deferred("grab_focus")

	content_label.bbcode_enabled = true
	content_label.scroll_active = true
	content_label.scroll_following = false
	content_label.fit_content = false
	content_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content_label.mouse_filter = Control.MOUSE_FILTER_STOP

	content_label.meta_clicked.connect(_on_meta_clicked)

	deslogar_button.hide()

	baixar_button.pressed.connect(_on_baixar_pressed)
	lembrar_button.pressed.connect(_on_lembrar_pressed)
	ok_button.pressed.connect(_on_ok_pressed)

	print("[PopUp] Inicializado!")


func configurar_atualizacao(versao: String, descricao: String, url: String) -> void:
	update_version = versao
	changelog = descricao
	download_url = url

	var versao_exibida: String = update_version

	if not versao_exibida.begins_with("v"):
		versao_exibida = "v" + versao_exibida

	type_label.text = "Atualização disponível\n" + versao_exibida

	content_label.clear()
	content_label.parse_bbcode(converter_markdown(changelog))

	content_label.scroll_to_line(0)

	# Aguarda o Godot atualizar o tamanho do conteúdo antes de diagnosticar.
	call_deferred("_diagnosticar_rolagem")

	print("[PopUp] Atualização configurada!")
	print("[PopUp] Versão: ", versao_exibida)
	print("[PopUp] Changelog: ", changelog.length(), " caracteres")


func _diagnosticar_rolagem() -> void:
	var barra: VScrollBar = content_label.get_v_scroll_bar()

	print("[PopUp] ===== Diagnóstico da rolagem =====")
	print("[PopUp] Tamanho do RichTextLabel: ", content_label.size)
	print("[PopUp] Quantidade de linhas: ", content_label.get_line_count())

	if barra != null:
		print("[PopUp] Barra visível: ", barra.visible)
		print("[PopUp] Valor máximo: ", barra.max_value)
		print("[PopUp] Página: ", barra.page)
		print("[PopUp] Limite de rolagem: ", barra.max_value - barra.page)
	else:
		print("[PopUp] Barra vertical não encontrada!")

	print("[PopUp] ==================================")


func _input(event: InputEvent) -> void:
	var barra: VScrollBar = content_label.get_v_scroll_bar()

	if barra == null:
		return

	var area_label: Rect2 = content_label.get_global_rect()

	# ROLAGEM COM A RODINHA DO MOUSE.
	if event is InputEventMouseButton:
		if area_label.has_point(event.position):
			if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
				barra.value -= VELOCIDADE_RODAGEM
				get_viewport().set_input_as_handled()
				return

			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
				barra.value += VELOCIDADE_RODAGEM
				get_viewport().set_input_as_handled()
				return

			# Começa o arraste com o botão esquerdo.
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					arrastando = true
					movimento_arraste = false
					inicio_arraste = event.position
					valor_scroll_inicio = barra.value
				else:
					arrastando = false

	# ARRASTE COM O MOUSE.
	if event is InputEventMouseMotion and arrastando:
		var distancia: float = event.position.y - inicio_arraste.y

		if absf(distancia) > 5.0:
			movimento_arraste = true

		if movimento_arraste:
			barra.value = valor_scroll_inicio - distancia * SENSIBILIDADE_ARRASTE
			get_viewport().set_input_as_handled()

	# INÍCIO DO TOQUE NA TELA.
	if event is InputEventScreenTouch:
		if event.pressed and area_label.has_point(event.position):
			arrastando = true
			movimento_arraste = false
			inicio_arraste = event.position
			valor_scroll_inicio = barra.value

		elif not event.pressed:
			arrastando = false

	# ARRASTE COM O DEDO.
	if event is InputEventScreenDrag and arrastando:
		var distancia: float = event.position.y - inicio_arraste.y

		if absf(distancia) > 5.0:
			movimento_arraste = true

		if movimento_arraste:
			barra.value = valor_scroll_inicio - distancia * SENSIBILIDADE_ARRASTE
			get_viewport().set_input_as_handled()


func converter_markdown(texto: String) -> String:
	var resultado: String = ""

	var regex_links := RegEx.new()
	regex_links.compile(r"\[([^\]]+)\]\((https?://[^)]+)\)")

	var linhas: PackedStringArray = texto.split("\n")

	for linha in linhas:
		var atual: String = linha.strip_edges()

		if atual.is_empty():
			resultado += "\n"
			continue

		# Títulos Markdown.
		if atual.begins_with("# "):
			var titulo: String = escapar_bbcode(atual.substr(2))
			resultado += "[font_size=" + str(TITULO_TAMANHO) + "][b]" + titulo + "[/b][/font_size]\n"
			continue

		# Listas Markdown.
		if atual.begins_with("* ") or atual.begins_with("- "):
			atual = "• " + atual.substr(2)

		# Conversão de links Markdown.
		var correspondencias: Array[RegExMatch] = regex_links.search_all(atual)

		var texto_convertido: String = ""
		var posicao: int = 0

		for correspondencia in correspondencias:
			var inicio: int = correspondencia.get_start()
			var fim: int = correspondencia.get_end()

			texto_convertido += escapar_bbcode(atual.substr(posicao, inicio - posicao))

			var nome_link: String = escapar_bbcode(correspondencia.get_string(1))
			var endereco: String = correspondencia.get_string(2)

			texto_convertido += "[url=" + endereco + "][color=" + LINK_COR + "]" + nome_link + "[/color][/url]"

			posicao = fim

		texto_convertido += escapar_bbcode(atual.substr(posicao))

		resultado += texto_convertido + "\n"

	return resultado.strip_edges()


func escapar_bbcode(texto: String) -> String:
	return texto.replace("[", "[lb]").replace("]", "[rb]")


func _on_meta_clicked(meta: Variant) -> void:
	var endereco: String = str(meta)

	if endereco.begins_with("http://") or endereco.begins_with("https://"):
		OS.shell_open(endereco)


func _on_baixar_pressed() -> void:
	if download_url.strip_edges().is_empty():
		push_warning("[PopUp] URL da atualização vazia.")
		return

	var erro: Error = OS.shell_open(download_url)

	if erro != OK:
		push_error("[PopUp] Não foi possível abrir a página: " + str(erro))


func _on_lembrar_pressed() -> void:
	queue_free()


func _on_ok_pressed() -> void:
	queue_free()
