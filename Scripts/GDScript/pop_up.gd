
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


func _ready() -> void:
	content_label.bbcode_enabled = true
	deslogar_button.hide()

	baixar_button.pressed.connect(_on_baixar_pressed)
	lembrar_button.pressed.connect(_on_lembrar_pressed)
	ok_button.pressed.connect(_on_ok_pressed)

	content_label.meta_clicked.connect(_on_meta_clicked)

	print("[PopUp] Inicializado!")


func configurar_atualizacao(versao: String, descricao: String, url: String) -> void:
	update_version = versao
	changelog = descricao
	download_url = url

	print("[PopUp] Configurando atualização...")
	print("[PopUp] Versão: ", versao)
	print("[PopUp] Changelog recebido: ", descricao)

	var versao_exibida: String = versao

	if not versao_exibida.begins_with("v"):
		versao_exibida = "v" + versao_exibida

	type_label.text = "Atualização disponível\n" + versao_exibida

	content_label.clear()
	content_label.parse_bbcode(converter_markdown(changelog))

	print("[PopUp] Texto final: ", content_label.text)


func converter_markdown(texto: String) -> String:
	var resultado: String = ""
	var linhas: PackedStringArray = texto.split("\n")

	var regex_links := RegEx.new()
	regex_links.compile(r"\[([^\]]+)\]\((https?://[^)]+)\)")

	for linha in linhas:
		var atual: String = linha.strip_edges()

		if atual.is_empty():
			resultado += "\n"
			continue

		# Títulos
		if atual.begins_with("# "):
			resultado += "[b]" + atual.substr(2) + "[/b]\n"
			continue

		# Listas
		if atual.begins_with("* ") or atual.begins_with("- "):
			atual = "• " + atual.substr(2)

		# Links
		var correspondencias := regex_links.search_all(atual)

		for correspondencia in correspondencias:
			var texto_link: String = correspondencia.get_string(1)
			var endereco: String = correspondencia.get_string(2)

			var substituicao: String = "[url]" + endereco + "[/url]"
			atual = atual.replace(correspondencia.get_string(0), substituicao)

		resultado += atual + "\n"

	return resultado.strip_edges()


func _on_meta_clicked(meta: Variant) -> void:
	OS.shell_open(str(meta))


func _on_baixar_pressed() -> void:
	if download_url.is_empty():
		push_warning("[PopUp] Link da release vazio.")
		return

	OS.shell_open(download_url)


func _on_lembrar_pressed() -> void:
	queue_free()


func _on_ok_pressed() -> void:
	queue_free()
