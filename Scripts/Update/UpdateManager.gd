
extends Node

const CURRENT_VERSION: String = "1.0.0"
const RELEASE_CHANNEL: String = "stable"

const VERSION_URL: String = "https://raw.githubusercontent.com/dieguinho-fox/Fluffy-Adventure/refs/heads/main/latest_version.json"
const CHANGELOG_URL: String = "https://raw.githubusercontent.com/dieguinho-fox/Fluffy-Adventure/main/CHANGELOG.md"

const POPUP_SCENE: PackedScene = preload("res://cenas/Prefabs/pop_up.tscn")
const REQUEST_TIMEOUT: float = 20.0

var http: HTTPRequest

var verificacao_iniciada: bool = false
var requisicao_em_andamento: bool = false
var request_stage: String = ""

var latest_version: String = ""
var release_url: String = ""
var changelog_text: String = ""

var popup_instance: Control = null


func _ready() -> void:
	print("[UpdateManager] Autoload inicializado!")
	print("[UpdateManager] ID: ", get_instance_id())

	verificar_atualizacoes()


func verificar_atualizacoes() -> void:
	if verificacao_iniciada:
		return

	verificacao_iniciada = true

	print("[UpdateManager] Iniciando verificação única...")

	http = HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT
	add_child(http)

	http.request_completed.connect(_on_request_completed)

	solicitar_versao()


func solicitar_versao() -> void:
	if requisicao_em_andamento:
		return

	request_stage = "version"
	requisicao_em_andamento = true

	print("[UpdateManager] Consultando versão...")

	var erro: Error = http.request(
		VERSION_URL,
		PackedStringArray([
			"User-Agent: Fluffy-Adventure",
			"Cache-Control: no-cache"
		])
	)

	print("[UpdateManager] Resultado: ", erro)

	if erro != OK:
		requisicao_em_andamento = false
		_falha("Erro ao consultar versão: " + str(erro))


func solicitar_changelog() -> void:
	if requisicao_em_andamento:
		return

	request_stage = "changelog"
	requisicao_em_andamento = true

	print("[UpdateManager] Consultando changelog...")

	var erro_changelog: Error = http.request(
		CHANGELOG_URL,
		PackedStringArray([
			"User-Agent: Fluffy-Adventure",
			"Cache-Control: no-cache"
		])
	)

	print("[UpdateManager] Resultado do changelog: ", erro_changelog)

	if erro_changelog != OK:
		requisicao_em_andamento = false
		_falha("Erro ao consultar changelog: " + str(erro_changelog))


func _on_request_completed(
	result: int,
	response_code: int,
	headers: PackedStringArray,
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

	var resposta: String = body.get_string_from_utf8()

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
		print("[UpdateManager] Jogo atualizado!")
		finalizar_requisicao()
		return

	print("[UpdateManager] Atualização encontrada!")

	solicitar_changelog()


func processar_changelog(conteudo: String) -> void:
	print("[UpdateManager] Processando changelog...")

	changelog_text = conteudo.strip_edges()

	if changelog_text.is_empty():
		_falha("O changelog está vazio.")
		return

	print("[UpdateManager] Changelog recebido!")

	finalizar_requisicao()

	mostrar_popup(latest_version, changelog_text, release_url)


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


func mostrar_popup(versao: String, descricao: String, url: String) -> void:
	if popup_instance != null and is_instance_valid(popup_instance):
		return

	var cena_atual := get_tree().current_scene

	if cena_atual == null:
		push_warning("[UpdateManager] Cena atual não encontrada.")
		return

	popup_instance = POPUP_SCENE.instantiate() as Control

	if popup_instance == null:
		push_error("[UpdateManager] Não foi possível criar o popup.")
		return

	cena_atual.add_child(popup_instance)

	popup_instance.call(
		"configurar_atualizacao",
		versao,
		descricao,
		url
	)

	popup_instance.tree_exited.connect(_on_popup_closed)

	print("[UpdateManager] Popup exibido!")


func _on_popup_closed() -> void:
	popup_instance = null


func _falha(mensagem: String) -> void:
	push_warning("[UpdateManager] " + mensagem)
	finalizar_requisicao()


func finalizar_requisicao() -> void:
	requisicao_em_andamento = false

	if http != null:
		http.queue_free()
		http = null

	print("[UpdateManager] Verificação finalizada.")
