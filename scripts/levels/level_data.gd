class_name LevelData
extends Resource

## Trilhos a mais que o par ainda valendo 2 estrelas.
const TWO_STAR_MARGIN := 2

@export var title := ""
@export var grid_size: Vector2i = Vector2i(5, 5)
## Células com obstáculo: nada pode ser construído nelas.
@export var blocked_cells: Array[Vector2i] = []

@export_group("Estações")
@export var station_tool_enabled: bool = true
@export var available_symbols: Array[SymbolDefinition] = []
@export var fixed_stations: Array[StationPlacement] = []

@export_group("Agulhas")
@export var switch_tool_enabled := false
@export var fixed_switches: Array[SwitchPlacement] = []
## Quantas estações-agulha o jogador pode colocar (0 = sem limite). Com limite, a fase
## pede um AFD de verdade com N estados, em vez de "decorar" cada trem.
@export var switch_limit := 0

@export_group("Desvio morto")
## Ferramenta Desvio morto (tecla 4): ramal sem saída, o estado de rejeição do AFD.
@export var dead_end_tool_enabled := false
@export var fixed_dead_ends: Array[DeadEndPlacement] = []

@export_group("Tutorial")
## Caixa de explicação mostrada ao abrir a fase (só nas fases do tutorial).
@export var intro: TutorialCard

@export_group("Regras")
## true = trem que deve ser barrado só conta se o AUTÔMATO o barrar (desvio morto
## ou estação-agulha que não é de aceitação). Trilho quebrado, estação errada e
## laço viram acidente. É o AFD completo (mundo 3).
@export var reject_only_by_automaton := false

@export_group("Trem")
## Fase de um trem só (Mundo 1). Se `trains` tiver itens, ele é ignorado.
@export var train: TrainDefinition
## Fila de trens: todos precisam bater com o esperado (chegar ou ser barrado).
@export var trains: Array[TrainDefinition] = []

@export_group("Estrelas")
## Menor número de peças possível: trilhos + agulhas do jogador (★★★ até aqui).
## 0 = sempre 3 estrelas.
@export var par_rails := 0


func get_spawn_cell() -> Vector2i:
	return Vector2i(-1, floori(grid_size.y / 2.0))


func get_exit_cell() -> Vector2i:
	return Vector2i(grid_size.x, floori(grid_size.y / 2.0))


func get_symbol_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for def in available_symbols:
		ids.append(def.id)
	return ids


func get_trains() -> Array[TrainDefinition]:
	if not trains.is_empty():
		return trains
	var single: Array[TrainDefinition] = []
	if train:
		single.append(train)
	return single


func stars_for(rails: int) -> int:
	if par_rails <= 0 or rails <= par_rails:
		return 3
	if rails <= par_rails + TWO_STAR_MARGIN:
		return 2
	return 1
