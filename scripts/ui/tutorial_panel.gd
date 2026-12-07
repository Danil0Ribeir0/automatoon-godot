class_name TutorialPanel
extends CanvasLayer

## Caixa do tutorial: aparece ao abrir a fase, congela o jogo e fecha com "Entendi"
## (ou Enter/Espaço/Esc). Mostra a peça em 3D girando, o diagrama do autômato e os
## textos do TutorialCard ("No jogo" / "Na teoria"). Só exibe: quem abre é o LevelManager.

signal closed

const PIECES := {
	TutorialCard.Illustration.STATION: preload("res://scenes/stations/Station.tscn"),
	TutorialCard.Illustration.SWITCH: preload("res://scenes/switches/Switch.tscn"),
	TutorialCard.Illustration.DEAD_END: preload("res://scenes/dead_ends/DeadEnd.tscn"),
}
const SYMBOL_0 := preload("res://resources/symbols/symbol_0.tres")
const SYMBOL_1 := preload("res://resources/symbols/symbol_1.tres")
const TEXT_WIDTH := 560.0
## Margem mínima entre a caixa e a borda da janela (a caixa encolhe para caber).
const SCREEN_MARGIN := 16.0

var _root: Control
var _card: Control
var _title: Label
var _game_text: Label
var _theory_text: Label
var _diagram: AutomatonDiagram
var _viewport: SubViewport
var _pivot: Node3D
var _piece: Node3D


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.hide()


func is_open() -> bool:
	return _root.visible


func open(card: TutorialCard) -> void:
	_title.text = card.title
	_game_text.text = card.game_text
	_theory_text.text = card.theory_text
	_diagram.illustration = card.illustration
	_show_piece(card.illustration)
	_root.show()
	_fit.call_deferred()
	get_tree().paused = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.25)


func close() -> void:
	if not is_open():
		return
	_root.hide()
	get_tree().paused = false
	closed.emit()


func _process(delta: float) -> void:
	if _pivot and is_open():
		_pivot.rotation.y += delta * 0.6


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		close()


func _show_piece(kind: int) -> void:
	if _piece:
		_piece.queue_free()
	_piece = (PIECES[kind] as PackedScene).instantiate()
	_pivot.add_child(_piece)
	match kind:
		TutorialCard.Illustration.STATION:
			_piece.call("apply", SYMBOL_0, false)
		TutorialCard.Illustration.SWITCH:
			var sw := SwitchData.new(GridModel.Dir.WEST, GridModel.Dir.NORTH, &"0", true)
			_piece.call("apply", sw, {&"0": SYMBOL_0, &"1": SYMBOL_1}, false)
		TutorialCard.Illustration.DEAD_END:
			_piece.call("apply", GridModel.Dir.WEST, false)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP # nada de clique na grid por trás
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.06, 0.1, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	_card = MenuStyle.card(18)
	center.add_child(_card)
	_card.resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	_card.add_child(column)

	# Título + ✕ sempre à vista no canto.
	var header := HBoxContainer.new()
	column.add_child(header)
	_title = MenuStyle.label("", 30)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	var close_button := MenuStyle.link("✕", 26)
	close_button.custom_minimum_size = Vector2(40, 40)
	close_button.tooltip_text = "Fechar (Esc)"
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var view := SubViewportContainer.new()
	view.custom_minimum_size = Vector2(170, 140)
	view.stretch = true
	row.add_child(view)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.size = Vector2i(170, 140)
	view.add_child(_viewport)
	_build_stage()
	_diagram = AutomatonDiagram.new()
	_diagram.custom_minimum_size = Vector2(360, 140)
	row.add_child(_diagram)

	column.add_child(_section("No jogo"))
	_game_text = _body()
	column.add_child(_game_text)
	column.add_child(_section("Na teoria"))
	_theory_text = _body()
	column.add_child(_theory_text)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	column.add_child(spacer)
	var ok := MenuStyle.button("Entendi", "Enter", 200)
	ok.custom_minimum_size.y = 50
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(close)
	column.add_child(ok)


## Palco da peça 3D: câmera de cima em diagonal, luz e luz ambiente próprias.
func _build_stage() -> void:
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 0.95)
	env.ambient_light_energy = 0.6
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_viewport.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	_viewport.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 40.0
	camera.transform = Transform3D(Basis(), Vector3(0, 1.25, 1.45)).looking_at(Vector3(0, 0.15, 0), Vector3.UP)
	_viewport.add_child(camera)
	_pivot = Node3D.new()
	_viewport.add_child(_pivot)


## Encolhe a caixa (só por escala, centralizada) se ela não couber na janela.
func _fit() -> void:
	if _card == null or _card.size == Vector2.ZERO:
		return
	var room := get_viewport().get_visible_rect().size - Vector2.ONE * SCREEN_MARGIN * 2.0
	var k := minf(1.0, minf(room.x / _card.size.x, room.y / _card.size.y))
	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2.ONE * k


func _section(text: String) -> Label:
	var label := MenuStyle.label(text, 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _body() -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.98))
	return label
