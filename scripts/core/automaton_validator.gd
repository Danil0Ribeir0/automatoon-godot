class_name AutomatonValidator
extends RefCounted

## Valida UM trem. Não guarda estado: com vários trens, chame uma vez por trem.
static func validate(model: GridModel, word: Array[StringName]) -> ValidationResult:
	var result := ValidationResult.new()
	result.word_size = word.size()

	var cell := model.spawn_cell
	var entry := 0
	# Com trilhos em T o trem pode rodar num laço sem ler nada: se o mesmo estado
	# (célula, lado de entrada, vagão atual) se repetir, ele está preso.
	var seen := {}
	var max_steps := model.size.x * model.size.y * 4 * (word.size() + 1) + 2

	for _i in max_steps:
		var state := Vector4i(cell.x, cell.y, entry, result.consumed)
		if seen.has(state):
			return result.fail(ValidationResult.Failure.LOOP, cell)
		seen[state] = true
		var step := PathStep.new(cell, entry)
		result.steps.append(step)

		var next_wagon: StringName = word[result.consumed] if result.consumed < word.size() else &""

		# 0) Desvio morto: estado de rejeição. Lê o vagão X e o trem é barrado na hora.
		if model.has_dead_end(cell):
			if next_wagon != SymbolDefinition.TRAP:
				return result.fail(ValidationResult.Failure.DEAD_END_WITHOUT_X, cell)
			step.symbol = next_wagon
			step.wagon_index = result.consumed
			result.consumed += 1
			return result.fail(ValidationResult.Failure.DEAD_END, cell)

		# O vagão X só pode ir para um desvio morto.
		if next_wagon == SymbolDefinition.TRAP and (model.has_station(cell) or cell == model.exit_cell \
				or (model.has_switch(cell) and entry == model.get_switch(cell).trunk)):
			return result.fail(ValidationResult.Failure.X_OUTSIDE_DEAD_END, cell)

		# 1) Estação: consome o próximo vagão (cada passagem conta).
		if model.has_station(cell):
			var symbol := model.get_station(cell).symbol
			step.symbol = symbol
			if result.consumed >= word.size():
				return result.fail(ValidationResult.Failure.TOO_MANY_STATIONS, cell)
			if word[result.consumed] != symbol:
				result.expected_symbol = word[result.consumed]
				return result.fail(ValidationResult.Failure.WRONG_SYMBOL, cell)
			step.wagon_index = result.consumed
			result.consumed += 1

		# 1b) Estação-agulha pelo tronco: lê o vagão e escolhe o ramo por ele.
		# Sem vagão para ler, o trem para: aceito só se ela for de aceitação.
		var read: StringName = step.symbol
		var sw := model.get_switch(cell)
		if sw and entry == sw.trunk:
			if result.consumed >= word.size():
				result.halted_at_state = true
				if sw.accepting:
					result.success = true
					return result
				return result.fail(ValidationResult.Failure.NOT_ACCEPTING, cell)
			read = word[result.consumed]
			step.symbol = read
			step.wagon_index = result.consumed
			result.consumed += 1

		# 2) Chegou ao destino.
		if cell == model.exit_cell:
			if result.consumed < word.size():
				return result.fail(ValidationResult.Failure.MISSING_SYMBOLS, cell)
			result.success = true
			return result

		# 3) Próxima célula.
		var out := PathWalker.next_dir(model, cell, entry, read)
		if out == PathWalker.AMBIGUOUS:
			return result.fail(ValidationResult.Failure.AMBIGUOUS_STATION, cell)
		if out == 0:
			return result.fail(ValidationResult.Failure.BROKEN_TRACK, cell)
		step.exit_dir = out
		var offset: Vector2i = GridModel.DIR_OFFSETS[out]
		cell += offset
		entry = GridModel.OPPOSITE[out]

	return result.fail(ValidationResult.Failure.LOOP, cell)
