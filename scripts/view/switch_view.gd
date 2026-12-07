class_name SwitchView
extends Node3D

## Estação-agulha: o mesmo modelo da estação comum (assoalho, lampião, placa e
## enfeites nos cantos), mas em vez de um símbolo só ela mostra as DUAS saídas:
## - o número de cada símbolo no lado por onde o trem sai ao lê-lo;
## - bordas por lado: tronco em ferro, cada saída na cor do seu símbolo, lado
##   fechado sem borda;
## - anel duplo no centro quando é estado de aceitação.
## Pulsa quando lê um vagão, como a estação comum.

## Quanto o assoalho escurece quando a peça é da fase (travada).
@export_range(0.0, 1.0) var locked_darken := 0.45
## Opacidade do fantasma de colocação.
@export_range(0.1, 1.0) var ghost_alpha := 0.45
@export var trunk_color := Color(0.25, 0.25, 0.27)
@export var accepting_color := Color("f3e7b3")

const PAINT_Y := 0.047 # logo acima das tábuas
const NUMBER_AT := 0.35 # distância do centro até o número de cada saída
const TRIM_NAMES := {
	GridModel.Dir.NORTH: "TrimNorth", GridModel.Dir.EAST: "TrimEast",
	GridModel.Dir.SOUTH: "TrimSouth", GridModel.Dir.WEST: "TrimWest",
}

@onready var _deck: Node = get_node_or_null("Deck")
@onready var _trims: Node = get_node_or_null("SideTrims")

var _paint: Node3D # números das saídas, refeitos a cada apply()
var _rings: Array[MeshInstance3D] = []
var _deck_colors := {}
var _base_scale := Vector3.ONE
var _pulse_tween: Tween


func _ready() -> void:
	_base_scale = scale # o GridBoard define a escala antes de adicionar à árvore
	for mesh in _meshes_in(_deck):
		var mat := mesh.get_active_material(0) as StandardMaterial3D
		_deck_colors[mesh] = mat.albedo_color if mat else Color.WHITE
	_paint = Node3D.new()
	_paint.name = "Paint"
	add_child(_paint)
	# Estado de aceitação: dois anéis finos em volta do centro, como no diagrama.
	for radius in [0.36, 0.31]:
		var torus := TorusMesh.new()
		torus.inner_radius = radius - 0.016
		torus.outer_radius = radius
		torus.rings = 40
		torus.ring_segments = 6
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.position = Vector3(0, PAINT_Y + 0.004, 0)
		ring.scale = Vector3(1, 0.4, 1)
		ring.visible = false
		add_child(ring)
		_rings.append(ring)


func apply(sw: SwitchData, symbols: Dictionary, locked: bool) -> void:
	if _deck == null or _trims == null:
		push_error("Switch.tscn precisa dos nós 'Deck' e 'SideTrims'")
		return
	var straight_color := _symbol_color(sw.straight_symbol, symbols)
	var diverge_color := _symbol_color(sw.diverge_symbol(), symbols)

	# Bordas: tronco em ferro, saídas na cor do símbolo, lado fechado sem borda.
	for dir in TRIM_NAMES:
		var trim := _trims.get_node_or_null(TRIM_NAMES[dir]) as MeshInstance3D
		if trim == null:
			continue
		trim.visible = dir in [sw.trunk, sw.straight(), sw.diverge]
		if dir == sw.trunk:
			trim.material_override = _flat(trunk_color)
		elif dir == sw.straight():
			trim.material_override = _flat(straight_color)
		elif dir == sw.diverge:
			trim.material_override = _flat(diverge_color)

	for mesh in _meshes_in(_deck):
		mesh.material_override = _flat(_deck_colors[mesh].darkened(locked_darken)) if locked else null

	for child in _paint.get_children():
		child.free() # já: o ícone do HUD mede o modelo logo depois
	_number(sw.straight(), sw.straight_symbol, straight_color)
	_number(sw.diverge, sw.diverge_symbol(), diverge_color)

	for ring in _rings:
		ring.visible = sw.accepting
		ring.material_override = _flat(accepting_color.darkened(locked_darken * 0.5) if locked else accepting_color)


## Fantasma: a estrutura inteira numa só cor translúcida (verde = pode, vermelho = não pode).
func apply_ghost(tint: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint.r, tint.g, tint.b, ghost_alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 0.35
	for mesh in _meshes_in(self):
		mesh.material_override = mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for label in find_children("*", "Label3D", true, false):
		label.visible = false


## Pulso de leitura: cresce e volta, só por escala.
func pulse(factor := 1.2, duration := 0.25) -> void:
	if _pulse_tween:
		_pulse_tween.kill()
	scale = _base_scale * factor
	_pulse_tween = create_tween()
	_pulse_tween.tween_property(self, "scale", _base_scale, duration) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Números das saídas ---------------------------------------------------

## Disco com o número do símbolo na saída do ramo.
func _number(dir: int, symbol: StringName, color: Color) -> void:
	var pos := _vec(dir) * NUMBER_AT + Vector3(0, PAINT_Y + 0.006, 0)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.075
	disc.bottom_radius = 0.075
	disc.height = 0.01
	disc.radial_segments = 16
	disc.rings = 0
	var node := MeshInstance3D.new()
	node.mesh = disc
	node.material_override = _flat(color)
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint.add_child(node)
	var label := Label3D.new()
	label.text = String(symbol)
	label.pixel_size = 0.0035
	label.font_size = 56
	label.outline_size = 14
	label.rotation_degrees.x = -90.0 # deitado, legível de cima
	label.position = pos + Vector3(0, 0.01, 0)
	_paint.add_child(label)


# --- Utilitários -----------------------------------------------------------

func _symbol_color(symbol: StringName, symbols: Dictionary) -> Color:
	var definition: SymbolDefinition = symbols.get(symbol)
	return definition.color if definition else Color.MAGENTA


func _meshes_in(root: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if root == null:
		return found
	for child in root.get_children():
		if child is MeshInstance3D:
			found.append(child)
		found.append_array(_meshes_in(child))
	return found


static func _vec(dir: int) -> Vector3:
	var o: Vector2i = GridModel.DIR_OFFSETS[dir]
	return Vector3(o.x, 0.0, o.y)


func _flat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	return mat
