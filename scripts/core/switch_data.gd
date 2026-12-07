class_name SwitchData
extends RefCounted

## Estação-agulha (um estado do AFD): tronco + ramo reto (oposto ao tronco) +
## ramo de desvio (a 90°). Entrando pelo tronco, o trem LÊ (consome) o próximo
## vagão e segue o ramo desse símbolo: δ(q, a) numa peça só. Entrando por um
## ramo, sai pelo tronco sem ler (junção: várias transições chegando ao mesmo estado).
## Os vagões acabaram ao entrar pelo tronco: o trem PARA aqui. É aceito se a
## estação-agulha for de aceitação (anel duplo), como o estado final de um AFD.

var trunk: int
var diverge: int
## Símbolo do ramo reto; o desvio leva o outro.
var straight_symbol: StringName
## Estado de aceitação: o trem que termina os vagões aqui é aceito.
var accepting := false


func _init(p_trunk: int, p_diverge: int, p_straight_symbol: StringName, p_accepting := false) -> void:
	trunk = p_trunk
	diverge = p_diverge
	straight_symbol = p_straight_symbol
	accepting = p_accepting


func straight() -> int:
	return GridModel.OPPOSITE[trunk]


func openings() -> int:
	return trunk | straight() | diverge


func diverge_symbol() -> StringName:
	return &"1" if straight_symbol == &"0" else &"0"


## Ramo escolhido pelo símbolo lido no tronco. Vazio (só nas estimativas de rota
## do construtor de trilhos, nunca na validação) = ramo reto.
func branch_for(symbol: StringName) -> int:
	if symbol.is_empty() or symbol == straight_symbol:
		return straight()
	return diverge
