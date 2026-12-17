
extends Node

@export_group("Configurações de atualização")
@export var popup_name: String = "PopUp"

const CURRENT_VERSION: String = "1.1.2"
const RELEASE_CHANNEL: String = "stable"

const MENU_SCENE_PATH: String = "res://cenas/menu.tscn"

const VERSION_URL: String = "https://raw.githubusercontent.com/dieguinho-fox/Fluffy-Adventure/refs/heads/main/latest_version.json"
const CHANGELOG_URL: String = "https://raw.githubusercontent.com/dieguinho-fox/Fluffy-Adventure/main/CHANGELOG.md"

const REQUEST_TIMEOUT: float = 20.0

var http: HTTPRequest

var verificacao_iniciada := false
var requisicao_em_andamento := false
var request_stage := ""

var latest_version := ""
var release_url := ""
var changelog_text := ""

var menu_instance: Node = null
var popup_instance: Control = null

var popup_pendente := false
var aviso_popup_emitido := false


func _ready() -> void:
	print("[UpdateManager] Autoload inicializado!")
	print("[UpdateManager] Popup configurado: ", popup_name)
	print("[UpdateManager] Aguardando menu.tscn...")


func _process(_delta: float) -> void:
	if menu_instance == null or not is_instance_valid(menu_instance):
		menu_instance = encontrar_menu(get_tree().root)

		if menu_instance != null:
			print("[UpdateManager] Menu encontrado!")
			print("[UpdateManager] Nome: ", menu_instance.name)
			print("[UpdateManager] Caminho: ", menu_instance.get_path())

	if menu_instance != null and not verificacao_iniciada:
		verificar_atualizacoes()

	if popup_pendente:
		procurar_popup()


func encontrar_menu(no: Node) -> Node:
	if no.scene_file_path == MENU_SCENE_PATH:
		return no

	for filho in no.get_children():
		var encontrado := encontrar_menu(filho)

		if encontrado != null:
			return encontrado

	return null


func verificar_atualizacoes() -> void:
	if verificacao_iniciada:
		return

	verificacao_iniciada = true

	print("[UpdateManager] Iniciando verificação...")

	http = HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT
	add_child(http)

	http.request_completed.connect(_on_request_completed)

	solicitar_versao()


func solicitar_versao() -> void:
	if requisicao_em_andamento or http == null:
		return

	request_stage = "version"
	requisicao_em_andamento = true

	print("[UpdateManager] Consultando versão...")

	var erro := http.request(
		VERSION_URL,
		PackedStringArray([
			"User-Agent: Fluffy-Adventure",
			"Cache-Control: no-cache"
		])
	)

	if erro != OK:
		requisicao_em_andamento = false
		_falha("Erro ao consultar versão: " + str(erro))


func solicitar_changelog() -> void:
	if requisicao_em_andamento or http == null:
		return

	request_stage = "changelog"
	requisicao_em_andamento = true

	print("[UpdateManager] Consultando changelog...")

	var erro := http.request(
		CHANGELOG_URL,
		PackedStringArray([
			"User-Agent: Fluffy-Adventure",
			"Cache-Control: no-cache"
		])
	)

	if erro != OK:
		requisicao_em_andamento = false
		_falha("Erro ao consultar changelog: " + str(erro))


func _on_request_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray
) -> void:
	requisicao_em_andamento = false

	print("[UpdateManager] Requisição concluída!")
	print("[UpdateManager] Etapa: ", request_stage)
	print("[UpdateManager] HTTP: ", response_code)

	if result != HTTPRequest.RESULT_SUCCESS:
		_falha("Falha na conexão: " + str(result))
		return

	if response_code != 200:
		_falha("Erro HTTP: " + str(response_code))
		return

	var resposta := body.get_string_from_utf8()

	match request_stage:
		"version":
			processar_versao(resposta)

		"changelog":
			processar_changelog(resposta)

		_:
			_falha("Etapa desconhecida.")


func processar_versao(conteudo: String) -> void:
	print("[UpdateManager] Processando versão...")

	var json := JSON.new()

	if json.parse(conteudo) != OK:
		_falha("Não foi possível interpretar latest_version.json.")
		return

	if not json.data is Dictionary:
		_falha("Formato inválido no arquivo de versão.")
		return

	var dados: Dictionary = json.data

	if not dados.has(RELEASE_CHANNEL):
		_falha("Canal não encontrado: " + RELEASE_CHANNEL)
		return

	var canal: Variant = dados[RELEASE_CHANNEL]

	if not canal is Dictionary:
		_falha("Dados do canal inválidos.")
		return

	latest_version = str(canal.get("version", "")).strip_edges()
	release_url = str(canal.get("url", "")).strip_edges()

	print("[UpdateManager] Instalada: ", CURRENT_VERSION)
	print("[UpdateManager] Publicada: ", latest_version)

	if latest_version.is_empty() or release_url.is_empty():
		_falha("Versão ou URL inválida.")
		return

	if comparar_versoes(latest_version, CURRENT_VERSION) <= 0:
		print("[UpdateManager] Nenhuma atualização disponível.")
		finalizar_requisicao()
		return

	print("[UpdateManager] Atualização disponível!")

	solicitar_changelog()


func processar_changelog(conteudo: String) -> void:
	print("[UpdateManager] Processando changelog...")

	changelog_text = conteudo.strip_edges()

	if changelog_text.is_empty():
		_falha("O changelog está vazio.")
		return

	print("[UpdateManager] Changelog recebido!")

	finalizar_requisicao()

	popup_pendente = true
	aviso_popup_emitido = false

	print("[UpdateManager] Procurando o nó: ", popup_name)


func comparar_versoes(versao_a: String, versao_b: String) -> int:
	var regex := RegEx.new()
	regex.compile("^v?(\\d+)\\.(\\d+)\\.(\\d+)")

	var match_a := regex.search(versao_a)
	var match_b := regex.search(versao_b)

	if match_a == null or match_b == null:
		push_warning("[UpdateManager] Formato de versão inválido.")
		return 0

	for i in range(1, 4):
		var numero_a := int(match_a.get_string(i))
		var numero_b := int(match_b.get_string(i))

		if numero_a > numero_b:
			return 1

		if numero_a < numero_b:
			return -1

	return 0


func procurar_popup() -> void:
	if not popup_pendente:
		return

	if menu_instance == null or not is_instance_valid(menu_instance):
		return

	if popup_name.strip_edges().is_empty():
		push_warning("[UpdateManager] O nome do popup está vazio.")
		popup_pendente = false
		return

	# Primeiro procura diretamente entre os filhos de menu.
	var popup_existente := menu_instance.get_node_or_null(
		NodePath(popup_name)
	)

	# Se não for filho direto, procura nos descendentes.
	if popup_existente == null:
		popup_existente = menu_instance.find_child(
			popup_name,
			true,
			false
		)

	if popup_existente == null:
		if not aviso_popup_emitido:
			print("[UpdateManager] Ainda não encontrou: ", popup_name)
			print("[UpdateManager] Filhos de menu:")

			for filho in menu_instance.get_children():
				print(" - ", filho.name)

			aviso_popup_emitido = true

		return

	if not popup_existente.has_method("configurar_atualizacao"):
		push_warning(
			"[UpdateManager] O nó encontrado não possui configurar_atualizacao()."
		)
		popup_pendente = false
		return

	var popup_control := popup_existente as Control

	if popup_control == null:
		push_warning("[UpdateManager] O popup encontrado não é um Control.")
		popup_pendente = false
		return

	popup_instance = popup_control
	popup_pendente = false

	popup_instance.call_deferred(
		"configurar_atualizacao",
		latest_version,
		changelog_text,
		release_url
	)

	popup_instance.call_deferred("show")

	print("[UpdateManager] Popup encontrado!")
	print("[UpdateManager] Caminho: ", popup_instance.get_path())


func _falha(mensagem: String) -> void:
	push_warning("[UpdateManager] " + mensagem)
	finalizar_requisicao()


func finalizar_requisicao() -> void:
	requisicao_em_andamento = false

	if http != null:
		http.queue_free()
		http = null

	print("[UpdateManager] Verificação finalizada.")
