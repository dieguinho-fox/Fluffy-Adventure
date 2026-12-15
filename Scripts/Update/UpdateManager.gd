
extends Node

const CURRENT_VERSION: String = "1.0.0"
const TEST_MODE: bool = false

const GITHUB_API: String = "https://api.github.com/repos/dieguinho-fox/Fluffy-Adventure/releases/latest"
const POPUP_SCENE: PackedScene = preload("res://cenas/Prefabs/pop_up.tscn")

const REQUEST_TIMEOUT: float = 15.0

var http: HTTPRequest = null
var popup_instance: Control = null


func _enter_tree() -> void:
	print("[UpdateManager] Entrou na árvore!")


func _ready() -> void:
	print("[UpdateManager] Inicializado!")
	check_for_updates()


func check_for_updates() -> void:
	if http != null:
		return

	print("Verificando atualizações do Fluffy Adventure...")

	http = HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT
	add_child(http)

	http.request_completed.connect(_on_request_completed)

	var headers: PackedStringArray = [
		"Accept: application/vnd.github+json",
		"User-Agent: Fluffy-Adventure"
	]

	var erro: Error = http.request(GITHUB_API, headers)

	if erro != OK:
		push_warning("Não foi possível iniciar a verificação: " + str(erro))
		_finalizar_requisicao()


func _on_request_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray
) -> void:

	print("Resultado da requisição: ", result)
	print("Código HTTP: ", response_code)

	if result != HTTPRequest.RESULT_SUCCESS:
		push_warning("Falha na conexão com o GitHub.")
		_finalizar_requisicao()
		return

	if response_code != 200:
		print("========== ERRO DO GITHUB ==========")
		print("HTTP: ", response_code)
		print("Resposta: ", body.get_string_from_utf8())
		print("Headers: ", _headers)
		print("===================================")
		
		push_warning("O GitHub retornou HTTP: " + str(response_code))
		_finalizar_requisicao()
		return

	var json: JSON = JSON.new()
	var json_text: String = body.get_string_from_utf8()

	if json.parse(json_text) != OK:
		push_warning("Não foi possível interpretar a resposta do GitHub.")
		_finalizar_requisicao()
		return

	if not json.data is Dictionary:
		push_warning("Resposta inválida do GitHub.")
		_finalizar_requisicao()
		return

	var release: Dictionary = json.data

	var latest_version: String = str(release.get("tag_name", "")).strip_edges()
	var release_url: String = str(release.get("html_url", "")).strip_edges()
	var release_body: String = str(release.get("body", ""))

	print("========== GITHUB RELEASE ==========")
	print("Tag: ", latest_version)
	print("URL: ", release_url)
	print("BODY BRUTO DO GITHUB:")
	print(release_body)
	print("TAMANHO DO BODY: ", release_body.length())
	print("===================================")

	if latest_version.is_empty():
		push_warning("A release não possui uma tag.")
		_finalizar_requisicao()
		return

	if bool(release.get("draft", false)) or bool(release.get("prerelease", false)):
		print("A release não é estável.")
		_finalizar_requisicao()
		return

	var comparacao: int = comparar_versoes(latest_version, CURRENT_VERSION)

	print("Versão instalada: ", CURRENT_VERSION)
	print("Comparação de versões: ", comparacao)

	if comparacao <= 0 and not TEST_MODE:
		print("O Fluffy Adventure já está atualizado.")
		_finalizar_requisicao()
		return

	if release_url.is_empty():
		push_warning("A release não possui um endereço.")
		_finalizar_requisicao()
		return

	if release_body.strip_edges().is_empty():
		push_warning("O GitHub retornou um changelog vazio.")

	if TEST_MODE:
		print("[UpdateManager] MODO DE TESTE ATIVADO!")

	mostrar_popup(latest_version, release_body, release_url)

	_finalizar_requisicao()


func comparar_versoes(versao_a: String, versao_b: String) -> int:
	var partes_a: PackedStringArray = versao_a.trim_prefix("v").split("-")
	var partes_b: PackedStringArray = versao_b.trim_prefix("v").split("-")

	var a: PackedStringArray = partes_a[0].split(".")
	var b: PackedStringArray = partes_b[0].split(".")

	var tamanho: int = maxi(a.size(), b.size())

	for i: int in range(tamanho):
		var numero_a: int = 0
		var numero_b: int = 0

		if i < a.size():
			if not a[i].is_valid_int():
				return 0
			numero_a = int(a[i])

		if i < b.size():
			if not b[i].is_valid_int():
				return 0
			numero_b = int(b[i])

		if numero_a > numero_b:
			return 1

		if numero_a < numero_b:
			return -1

	return 0


func mostrar_popup(versao: String, descricao: String, url: String) -> void:
	if popup_instance != null and is_instance_valid(popup_instance):
		return

	var cena_atual: Node = get_tree().current_scene

	if cena_atual == null:
		push_warning("Não foi possível encontrar a cena atual.")
		return

	popup_instance = POPUP_SCENE.instantiate() as Control

	if popup_instance == null:
		push_error("Não foi possível instanciar o popup.")
		return

	cena_atual.add_child(popup_instance)

	print("Enviando changelog para o popup...")
	print("Tamanho enviado: ", descricao.length())

	popup_instance.call("configurar_atualizacao", versao, descricao, url)

	popup_instance.tree_exited.connect(_on_popup_closed)


func _on_popup_closed() -> void:
	popup_instance = null


func _finalizar_requisicao() -> void:
	if http != null:
		http.queue_free()
		http = null
