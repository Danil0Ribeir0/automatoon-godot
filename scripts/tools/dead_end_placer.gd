class_name DeadEndPlacer
extends BuildTool

## Ferramenta Desvio morto (tecla 4): clique em célula vazia/trilho coloca um
## para-choque virado para o trilho vizinho; clique num desvio morto gira o lado aberto.

signal placement_rejected(cell: Vector2i)

var _model: GridModel


func _init(model: GridModel) -> void:
	_model = model


func begin(cell: Vector2i) -> void:
	if _model.has_dead_end(cell):
		_model.rotate_dead_end(cell)
	elif not _model.place_dead_end(cell, _guess_open_dir(cell)):
		placement_rejected.emit(cell)


func preview(cell: Vector2i) -> int:
	if not _model.in_bounds(cell) or _model.has_dead_end(cell):
		return Preview.HIDDEN
	return Preview.VALID if _model.can_place_dead_end(cell) else Preview.INVALID


## Abre para o primeiro vizinho que já aponta para cá (o fim de um ramal);
## senão, para o Oeste (de onde o trem costuma vir).
func _guess_open_dir(cell: Vector2i) -> int:
	for dir in [GridModel.Dir.WEST, GridModel.Dir.NORTH, GridModel.Dir.SOUTH, GridModel.Dir.EAST]:
		var neighbor: Vector2i = cell + GridModel.DIR_OFFSETS[dir]
		if _model.opens_to(neighbor, GridModel.OPPOSITE[dir]):
			return dir
	return GridModel.Dir.WEST
