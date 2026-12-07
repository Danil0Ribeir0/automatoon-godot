class_name SymbolDefinition
extends Resource

## Vagão X: marca o ponto em que a palavra já ficou inválida. Só o desvio morto
## o lê; 0 e 1 passam pelas estações.
const TRAP := &"X"

@export var id: StringName = &"0"
@export var color: Color = Color.WHITE
@export var platform_color: Color = Color(0.85, 0.85, 0.85)
