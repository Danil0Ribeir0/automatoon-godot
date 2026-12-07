class_name GridBoard
extends Node3D

@export var cell_size: float = 1.0
@export var rail_piece_scene: PackedScene
@export var station_scene: PackedScene
@export var obstacle_scene: PackedScene
@export var switch_scene: PackedScene
@export var dead_end_scene: PackedScene
## Túnel do Spawn/Exit. Sem cena atribuída, desenha caixas coloridas.
@export var terminal_scene: PackedScene
## Alfabeto do jogo: cor de cada estação pelo símbolo.
@export var symbols: Array[SymbolDefinition] = []

@export_group("Cores")
@export var ground_color := Color(0.78, 0.84, 0.78)
@export var line_color := Color(0.15, 0.2, 0.15)
@export var spawn_color := Color(0.2, 0.6, 0.3)
@export var exit_color := Color(0.75, 0.25, 0.2)
@export var ghost_valid_color := Color(0.3, 1.0, 0.4)
@export var ghost_invalid_color := Color(1.0, 0.3, 0.3)
@export var error_color := Color(1.0, 0.2, 0.2, 0.5)

var _model: GridModel
var _pieces: Dictionary = {} # Vector2i -> RailPiece
var _station_views: Dictionary = {} # Vector2i -> StationView
var _obstacle_views: Dictionary = {} # Vector2i -> ObstacleView
var _switch_views: Dictionary = {} # Vector2i -> SwitchView
var _switch_preview: SwitchView
var _dead_end_views: Dictionary = {} # Vector2i -> DeadEndView
var _dead_end_preview: DeadEndView
var _symbol_lookup: Dictionary = {} # StringName -> SymbolDefinition
var _preview: StationView
var _error_marker: MeshInstance3D

@onready var _ground: MeshInstance3D = $Ground
@onready var _lines: MeshInstance3D = $Lines
@onready var _cells: Node3D = $Cells


func setup(model: GridModel) -> void:
	_model = model
	for def in symbols:
		_symbol_lookup[def.id] = def
	_model.cell_changed.connect(_on_cell_changed)
	_build_ground()
	_build_lines()
	_build_terminals()
	_create_preview()


func cell_to_world(cell: Vector2i) -> Vector3:
	return to_global(_cell_to_local(cell))


## Célula sob um ponto global, SEM checar limites. O modelo decide se é válida.
func world_to_cell(world_pos: Vector3) -> Vector2i:
	var local := to_local(world_pos)
	var half := Vector2(_model.size) * 0.5
	return Vector2i(
		floori(local.x / cell_size + half.x),
		floori(local.z / cell_size + half.y))


## Mostra ou esconde o fantasma de colocação (estado = BuildTool.Preview).
## Mostra ou esconde o fantasma de colocação (estado = BuildTool.Preview).
## `tool` = ToolRouter.ToolId: agulha e desvio morto têm fantasma próprio; o resto usa o da estação.
func show_preview(cell: Vector2i, state: int, tool: int = 1) -> void:
	var ghost: Node3D = _preview
	if tool == ToolRouter.ToolId.SWITCH and _switch_preview:
		ghost = _switch_preview
	elif tool == ToolRouter.ToolId.DEAD_END and _dead_end_preview:
		ghost = _dead_end_preview
	for other: Node3D in [_preview, _switch_preview, _dead_end_preview]:
		if other and other != ghost:
			other.visible = false
	if ghost == null:
		return
	if state == BuildTool.Preview.HIDDEN:
		ghost.visible = false
		return
	ghost.position = _cell_to_local(cell)
	ghost.call("apply_ghost", ghost_valid_color if state == BuildTool.Preview.VALID else ghost_invalid_color)
	ghost.visible = true


func pulse_station(cell: Vector2i) -> void:
	var view: StationView = _station_views.get(cell)
	if view:
		view.pulse()
	var sw_view: SwitchView = _switch_views.get(cell)
	if sw_view:
		sw_view.pulse()


## O trem entrou no desvio morto desta célula.
func bump_dead_end(cell: Vector2i) -> void:
	var view: DeadEndView = _dead_end_views.get(cell)
	if view:
		view.bump()


func show_error(cell: Vector2i) -> void:
	if _error_marker == null:
		var box := BoxMesh.new()
		box.size = Vector3(1.0, 0.02, 1.0) * cell_size
		var mat := StandardMaterial3D.new()
		mat.albedo_color = error_color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		box.material = mat
		_error_marker = MeshInstance3D.new()
		_error_marker.mesh = box
		add_child(_error_marker)
	_error_marker.position = _cell_to_local(cell) + Vector3(0, 0.015 * cell_size, 0)
	_error_marker.visible = true


func hide_error() -> void:
	if _error_marker:
		_error_marker.visible = false


func _cell_to_local(cell: Vector2i) -> Vector3:
	var half := Vector2(_model.size) * 0.5
	return Vector3(
		(cell.x + 0.5 - half.x) * cell_size,
		0.0,
		(cell.y + 0.5 - half.y) * cell_size)


# --- Peças e estações ------------------------------------------------------

func _on_cell_changed(cell: Vector2i) -> void:
	if _model.is_terminal(cell):
		return
	_sync_rail(cell)
	_sync_station(cell)
	_sync_obstacle(cell)
	_sync_switch(cell)
	_sync_dead_end(cell)


func _sync_rail(cell: Vector2i) -> void:
	if not _model.has_rail(cell):
		_free_view(_pieces, cell)
		return
	var piece: RailPiece = _pieces.get(cell)
	if piece == null:
		piece = _spawn_view(rail_piece_scene, cell) as RailPiece
		if piece == null:
			push_error("RailPiece.tscn: o nó raiz precisa ter rail_piece.gd anexado")
			return
		_pieces[cell] = piece
	piece.apply_shape(_model.get_shape(cell))


func _sync_station(cell: Vector2i) -> void:
	var station := _model.get_station(cell)
	if station == null:
		_free_view(_station_views, cell)
		return
	var view: StationView = _station_views.get(cell)
	if view == null:
		view = _spawn_view(station_scene, cell) as StationView
		if view == null:
			push_error("Station.tscn: o nó raiz precisa ter station_view.gd anexado")
			return
		_station_views[cell] = view
	view.apply(_symbol_lookup.get(station.symbol), _model.is_locked(cell))


func _sync_switch(cell: Vector2i) -> void:
	var sw := _model.get_switch(cell)
	if sw == null:
		_free_view(_switch_views, cell)
		return
	var view: SwitchView = _switch_views.get(cell)
	if view == null:
		view = _spawn_view(switch_scene, cell) as SwitchView
		if view == null:
			return
		_switch_views[cell] = view
	view.apply(sw, _symbol_lookup, _model.is_locked(cell))


func _sync_dead_end(cell: Vector2i) -> void:
	if not _model.has_dead_end(cell):
		_free_view(_dead_end_views, cell)
		return
	var view: DeadEndView = _dead_end_views.get(cell)
	if view == null:
		view = _spawn_view(dead_end_scene, cell) as DeadEndView
		if view == null:
			return
		_dead_end_views[cell] = view
	view.apply(_model.get_dead_end_dir(cell), _model.is_locked(cell))


func _sync_obstacle(cell: Vector2i) -> void:
	if not _model.is_blocked(cell) or _obstacle_views.has(cell):
		return
	var view := _spawn_view(obstacle_scene, cell)
	if view == null:
		return
	_obstacle_views[cell] = view
	if view.has_method("apply"):
		view.apply(cell)


func _spawn_view(scene: PackedScene, cell: Vector2i) -> Node3D:
	if scene == null:
		push_error("GridBoard: cena não atribuída no Inspetor (célula %s)" % cell)
		return null
	var view: Node3D = scene.instantiate()
	view.position = _cell_to_local(cell)
	view.scale = Vector3.ONE * cell_size
	_cells.add_child(view)
	return view


func _free_view(views: Dictionary, cell: Vector2i) -> void:
	if views.has(cell):
		views[cell].queue_free()
		views.erase(cell)


# --- Fantasma --------------------------------------------------------------

func _create_preview() -> void:
	if station_scene == null:
		push_error("GridBoard: 'Station Scene' não atribuída; o preview não será criado")
		return
	_preview = station_scene.instantiate() as StationView
	if _preview == null:
		push_error("Station.tscn: o nó raiz precisa ter station_view.gd anexado")
		return
	_preview.name = "PlacementPreview"
	_preview.scale = Vector3.ONE * cell_size
	_preview.visible = false
	add_child(_preview)
	if switch_scene:
		_switch_preview = switch_scene.instantiate() as SwitchView
		if _switch_preview:
			_switch_preview.name = "SwitchPreview"
			_switch_preview.scale = Vector3.ONE * cell_size
			_switch_preview.visible = false
			add_child(_switch_preview)
			_switch_preview.apply(SwitchData.new(GridModel.Dir.WEST, GridModel.Dir.NORTH, &"0"), _symbol_lookup, false)
	if dead_end_scene:
		_dead_end_preview = dead_end_scene.instantiate() as DeadEndView
		if _dead_end_preview:
			_dead_end_preview.name = "DeadEndPreview"
			_dead_end_preview.scale = Vector3.ONE * cell_size
			_dead_end_preview.visible = false
			add_child(_dead_end_preview)
			_dead_end_preview.apply(GridModel.Dir.WEST, false)


# --- Visual do tabuleiro ---------------------------------------------------

func _build_terminals() -> void:
	_add_terminal(_model.spawn_cell, spawn_color, "Partida")
	_add_terminal(_model.exit_cell, exit_color, "Chegada")


func _add_terminal(cell: Vector2i, color: Color, title: String) -> void:
	if terminal_scene == null:
		_add_marker(cell, color)
		return
	# Abrigo aberto: um trilho reto dentro da célula do terminal, na direção da grid.
	var rail := _spawn_view(rail_piece_scene, cell) as RailPiece
	if rail:
		var dir := _model.get_shape(cell)
		rail.apply_shape(GridModel.HORIZONTAL if dir & GridModel.HORIZONTAL else GridModel.VERTICAL)
	var view := terminal_scene.instantiate() as Node3D
	view.position = _cell_to_local(cell)
	view.scale = Vector3.ONE * cell_size
	add_child(view)
	if view.has_method("apply"):
		view.apply(_model.get_shape(cell), color, title) # formato do terminal = direção da grid


func _add_marker(cell: Vector2i, color: Color) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.8, 0.4, 0.8) * cell_size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	var marker := MeshInstance3D.new()
	marker.mesh = box
	marker.position = _cell_to_local(cell) + Vector3(0, 0.2 * cell_size, 0)
	add_child(marker)


func _build_ground() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(_model.size) * cell_size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ground_color
	mesh.material = mat
	_ground.mesh = mesh


func _build_lines() -> void:
	var half := Vector2(_model.size) * cell_size * 0.5
	var y := 0.01
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for x in range(_model.size.x + 1):
		var px := x * cell_size - half.x
		im.surface_add_vertex(Vector3(px, y, -half.y))
		im.surface_add_vertex(Vector3(px, y, half.y))
	for z in range(_model.size.y + 1):
		var pz := z * cell_size - half.y
		im.surface_add_vertex(Vector3(-half.x, y, pz))
		im.surface_add_vertex(Vector3(half.x, y, pz))
	im.surface_end()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = line_color
	_lines.material_override = mat
	_lines.mesh = im
