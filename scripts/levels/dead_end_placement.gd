class_name DeadEndPlacement
extends Resource

## Desvio morto pré-colocado pela fase.
@export var cell: Vector2i
## Único lado aberto (por onde o trem entra).
@export var open_dir: GridModel.Dir = GridModel.Dir.WEST
## true = travado; false = fica no lugar, mas o jogador pode girar.
@export var locked := true
