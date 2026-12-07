class_name DeadEndView
extends Node3D

## Desvio morto: um toco de trilho que termina num para-choque listrado com
## lanterna vermelha e a placa X (só o vagão X vem para cá). O modelo é feito com o lado aberto para +X (Leste);
## `apply` gira para o lado aberto da peça.

## Quanto a base escurece quando a peça é da fase (travada).
@export_range(0.0, 1.0) var locked_darken := 0.45
## Opacidade do fantasma de colocação.
@export_range(0.1, 1.0) var ghost_alpha := 0.45

@onready var _base: MeshInstance3D = get_node_or_null("Base")
@onready var _lantern: MeshInstance3D = get_node_or_null("Lamp/Lantern")

var _base_color := Color.WHITE
var _base_scale := Vector3.ONE
var _bump_tween: Tween


func _ready() -> void:
	_base_scale = scale # o GridBoard define a escala antes de adicionar à árvore
	if _base:
		var mat := _base.get_active_material(0) as StandardMaterial3D
		_base_color = mat.albedo_color if mat else Color.WHITE


func apply(open_dir: int, locked: bool) -> void:
	var o: Vector2i = GridModel.DIR_OFFSETS.get(open_dir, Vector2i(1, 0))
	rotation.y = atan2(-o.y, o.x) # +X local passa a apontar para o lado aberto
	if _base:
		_base.material_override = _flat(_base_color.darkened(locked_darken)) if locked else null


## Fantasma: a peça inteira numa só cor translúcida (verde = pode, vermelho = não pode).
func apply_ghost(tint: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint.r, tint.g, tint.b, ghost_alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 0.35
	for mesh in find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for label in find_children("*", "Label3D", true, false):
		label.visible = false


## O trem bateu: a peça treme e a lanterna pisca.
func bump() -> void:
	if _bump_tween:
		_bump_tween.kill()
	scale = _base_scale * 1.15
	_bump_tween = create_tween()
	_bump_tween.tween_property(self, "scale", _base_scale, 0.3) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if _lantern:
		var mat := _lantern.get_active_material(0) as StandardMaterial3D
		if mat:
			var flash := mat.duplicate() as StandardMaterial3D
			_lantern.material_override = flash
			flash.emission_energy_multiplier = 4.0
			_bump_tween.parallel().tween_property(flash, "emission_energy_multiplier", 1.2, 0.6)


func _flat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	return mat
