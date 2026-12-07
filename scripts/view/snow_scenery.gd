class_name SnowScenery
extends RuralScenery

## Cenário de Neve: mesmo terreno/cerca/trilhos do RuralScenery, coberto de neve,
## com cabana de troncos, lago congelado, boneco de neve, trenó, pinheiros
## nevados e montes de neve.

@export_group("Neve")
@export var snow_color := Color("f4f8fc")
@export var ice_color := Color("a9d6ee")
@export var log_color := Color("7a5534")
@export var carrot_color := Color("f08a2a")
@export var drift_count := 60

var _cabin_pos := Vector2.ZERO
var _lake_pos := Vector2.ZERO
var _snowman_pos := Vector2.ZERO
var _sled_pos := Vector2.ZERO


func _build_environment() -> void:
	super._build_environment()
	var env: Environment = get_node("WorldEnvironment").environment
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	sky_mat.sky_top_color = Color("8fb4d8")
	sky_mat.sky_horizon_color = Color("eaf2f8")
	sky_mat.ground_horizon_color = Color("eaf2f8")
	sky_mat.ground_bottom_color = Color("dfe8ef")
	env.fog_light_color = Color("eef4f8")


func _plan_landmarks() -> void:
	_cabin_pos = Vector2(-_fence.x - 3.0, -_fence.y - 2.6)
	_lake_pos = Vector2(_fence.x + 3.4, -_fence.y - 2.4)
	_snowman_pos = Vector2(-_fence.x - 2.2, _fence.y + 1.8)
	_sled_pos = Vector2(_fence.x + 2.4, _fence.y + 1.8)
	_reserve(_cabin_pos, 2.3)
	_reserve(_lake_pos, 2.6)
	_reserve(_snowman_pos, 1.0)
	_reserve(_sled_pos, 1.2)


func _build_farm() -> void:
	# Cabana de troncos com telhado nevado e chaminé.
	var c := _cabin_pos
	var yaw := 0.25
	for i in 5:
		_local("drum", c, yaw, Vector3(0, 0.12 + i * 0.22, -0.7), Vector3(0.11, 1.7, 0.11), log_color.darkened(i % 2 * 0.1),
				Basis(Vector3(0, 0, 1), PI * 0.5))
		_local("drum", c, yaw, Vector3(0, 0.12 + i * 0.22, 0.7), Vector3(0.11, 1.7, 0.11), log_color.darkened(i % 2 * 0.1),
				Basis(Vector3(0, 0, 1), PI * 0.5))
	_local("box", c, yaw, Vector3(0, 0.55, 0), Vector3(1.6, 1.1, 1.35), log_color.darkened(0.2))
	_local("box", c, yaw, Vector3(0, 0.45, 0.69), Vector3(0.35, 0.7, 0.04), Color(0.2, 0.13, 0.08))
	_local("box", c, yaw, Vector3(0.5, 0.65, 0.69), Vector3(0.3, 0.25, 0.04), window_color)
	_local("prism", c, yaw, Vector3(0, 1.45, 0), Vector3(1.95, 0.75, 1.65), snow_color)
	_local("box", c, yaw, Vector3(0.55, 1.75, -0.3), Vector3(0.22, 0.6, 0.22), rock_color.darkened(0.1))
	_local("box", c, yaw, Vector3(0.55, 2.07, -0.3), Vector3(0.28, 0.06, 0.28), snow_color)
	# Lenha empilhada ao lado.
	for i in 3:
		_local("drum", c, yaw, Vector3(-1.1, 0.08 + i * 0.13, 0.5 - i * 0.05), Vector3(0.07, 0.5, 0.07), log_color,
				Basis(Vector3(1, 0, 0), PI * 0.5))

	# Lago congelado com neve na borda.
	var l := _lake_pos
	_local("disc", l, 0.0, Vector3(0, 0.0, 0), Vector3(1.8, 1.0, 1.3), ice_color)
	for i in 9:
		var a := TAU * i / 9.0
		_local("blob", l, a, Vector3(cos(a) * 1.85, 0.05, sin(a) * 1.35), Vector3(0.55, 0.3, 0.45), _vary(snow_color, 0.03))

	# Boneco de neve.
	var s := _snowman_pos
	_local("ball", s, 0.0, Vector3(0, 0.3, 0), Vector3.ONE * 0.32, snow_color)
	_local("ball", s, 0.0, Vector3(0, 0.75, 0), Vector3.ONE * 0.23, snow_color)
	_local("ball", s, 0.0, Vector3(0, 1.08, 0), Vector3.ONE * 0.16, snow_color)
	_local("cone", s, 0.0, Vector3(0, 1.08, 0.2), Vector3(0.08, 0.25, 0.08), carrot_color, Basis(Vector3(1, 0, 0), PI * 0.5))
	_local("drum", s, 0.0, Vector3(0, 1.3, 0), Vector3(0.12, 0.18, 0.12), Color(0.12, 0.12, 0.13))
	_local("drum", s, 0.0, Vector3(0, 1.22, 0), Vector3(0.19, 0.02, 0.19), Color(0.12, 0.12, 0.13))

	# Trenó parado.
	var t := _sled_pos
	_local("box", t, 0.4, Vector3(0, 0.25, 0), Vector3(0.55, 0.06, 1.0), barn_color)
	_local("box", t, 0.4, Vector3(0, 0.4, -0.45), Vector3(0.55, 0.3, 0.06), barn_color.darkened(0.15))
	for x in [-0.25, 0.25]:
		_local("box", t, 0.4, Vector3(x, 0.08, 0.05), Vector3(0.04, 0.04, 1.2), Color(0.3, 0.3, 0.33))
		_local("box", t, 0.4, Vector3(x, 0.16, 0), Vector3(0.04, 0.16, 0.04), Color(0.3, 0.3, 0.33))


func _scatter() -> void:
	# Pinheiros nevados (bem mais que na fazenda).
	for _i in tree_count:
		var spot: Variant = _spot(0.55, true, true)
		if spot != null:
			_snowy_pine(spot, _rng.randf_range(0.8, 1.4))
	# Montes de neve.
	for _i in drift_count:
		var spot: Variant = _spot(0.35, false, true)
		if spot == null:
			continue
		var s := _rng.randf_range(0.5, 1.3)
		_put("blob", Vector3(spot.x, _ground_y(spot.x, spot.y) + 0.05 * s, spot.y), _rng.randf() * TAU,
				Vector3(1.2, 0.45, 1.0) * s, _vary(snow_color, 0.03))
	# Pedras com neve por cima.
	for _i in rock_count:
		var spot: Variant = _spot(0.3, false, true)
		if spot == null:
			continue
		var s := _rng.randf_range(0.7, 1.6)
		var y := _ground_y(spot.x, spot.y)
		var yaw := _rng.randf() * TAU
		_put("rock", Vector3(spot.x, y + 0.05 * s, spot.y), yaw, Vector3(1.0, 0.7, 1.1) * s, _vary(rock_color, 0.1))
		_put("rock", Vector3(spot.x, y + 0.14 * s, spot.y), yaw, Vector3(0.85, 0.3, 0.9) * s, snow_color)
	# Capim seco furando a neve.
	for _i in tuft_count:
		var spot: Variant = _spot(0.0, false, false)
		if spot == null:
			continue
		var s := _rng.randf_range(0.6, 1.1)
		_put("tuft", Vector3(spot.x, _ground_y(spot.x, spot.y) + 0.09 * s, spot.y), _rng.randf() * TAU,
				Vector3.ONE * s, _vary(Color("9c8f6a"), 0.1))


func _snowy_pine(p: Vector2, s: float) -> void:
	var y := _ground_y(p.x, p.y)
	var yaw := _rng.randf() * TAU
	_put("trunk", Vector3(p.x, y + 0.3 * s, p.y), yaw, Vector3.ONE * s, _vary(trunk_color))
	var green := _vary(pine_color, 0.1)
	for i in 3:
		var k := 1.0 - i * 0.22
		_put("cone", Vector3(p.x, y + (0.65 + i * 0.38) * s, p.y), yaw + i, Vector3.ONE * k * s, green)
		# Neve na parte de cima de cada camada.
		_put("cone", Vector3(p.x, y + (0.78 + i * 0.38) * s, p.y), yaw + i, Vector3.ONE * k * 0.6 * s, snow_color)
