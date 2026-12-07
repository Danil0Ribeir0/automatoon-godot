class_name SwitchPlacer
extends BuildTool

## Ferramenta Estação-agulha (tecla 3): clique em célula vazia/trilho coloca; clique
## numa peça gira (8 posições); a roda troca qual ramo é 0 e qual é 1; a tecla F
## marca/desmarca como estado de aceitação.

signal placement_rejected(cell: Vector2i)

## Posição inicial de toda agulha nova: tronco para o Oeste, desvio para o Norte.
var trunk := GridModel.Dir.WEST
var diverge := GridModel.Dir.NORTH
var straight_symbol := &"0"
## Máximo de estações-agulha do jogador (0 = sem limite).
var limit := 0

var _model: GridModel


func _init(model: GridModel) -> void:
	_model = model


func begin(cell: Vector2i) -> void:
	if _model.has_switch(cell):
		_model.rotate_switch(cell)
	elif _limit_reached() or not _model.place_switch(cell, trunk, diverge, straight_symbol):
		placement_rejected.emit(cell)


func flip_at(cell: Vector2i) -> bool:
	return _model.flip_switch(cell)


func toggle_accepting_at(cell: Vector2i) -> bool:
	return _model.toggle_switch_accepting(cell)


func preview(cell: Vector2i) -> int:
	if not _model.in_bounds(cell) or _model.has_switch(cell):
		return Preview.HIDDEN
	return Preview.VALID if _model.can_place_switch(cell) and not _limit_reached() else Preview.INVALID


func _limit_reached() -> bool:
	return limit > 0 and _model.player_switch_count() >= limit
