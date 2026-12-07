class_name ValidationResult
extends RefCounted

enum Failure {
	NONE,
	BROKEN_TRACK,
	AMBIGUOUS_STATION,
	WRONG_SYMBOL,
	TOO_MANY_STATIONS,
	MISSING_SYMBOLS,
	LOOP,
	## Os vagões acabaram numa estação-agulha que não é de aceitação.
	NOT_ACCEPTING,
	## Entrou num desvio morto lendo o vagão X: barrado na hora, sem ler o resto.
	DEAD_END,
	## Entrou num desvio morto, mas o próximo vagão não era X.
	DEAD_END_WITHOUT_X,
	## O vagão X chegou a uma estação, estação-agulha ou à Chegada.
	X_OUTSIDE_DEAD_END,
}

var success := false
## Terminou parado numa estação-agulha (aceito ou não), e não na Chegada.
var halted_at_state := false
var failure: Failure = Failure.NONE
var error_cell := Vector2i.ZERO
## Símbolo que o trem esperava (só em WRONG_SYMBOL).
var expected_symbol: StringName = &""
var consumed := 0
var word_size := 0
## Percurso feito, do Spawn até o Exit ou até o ponto da falha.
var steps: Array[PathStep] = []


## Barrado pelo próprio autômato (estado de rejeição), e não por um acidente.
func rejected_by_automaton() -> bool:
	return failure == Failure.DEAD_END or failure == Failure.NOT_ACCEPTING


func fail(p_failure: Failure, cell: Vector2i) -> ValidationResult:
	failure = p_failure
	error_cell = cell
	return self
