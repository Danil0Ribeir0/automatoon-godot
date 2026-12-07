class_name AutomatonDiagram
extends Control

## Mini-diagrama do autômato de cada peça do tutorial, no estilo do fundo animado:
## estados em círculo creme (aceitação = anel duplo), transições com o símbolo na
## cor do vagão, e a armadilha em vermelho.

const CREAM := Color("f3e7b3")
const ZERO := Color("ee7330")
const ONE := Color("3d9bf5")
const TRAP := Color("e0453a")
const FILL := Color(0.05, 0.14, 0.23)
const R := 20.0

var illustration: int = TutorialCard.Illustration.STATION:
	set(value):
		illustration = value
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	match illustration:
		TutorialCard.Illustration.STATION:
			var a := Vector2(w * 0.2, h * 0.45)
			var b := Vector2(w * 0.52, h * 0.45)
			var c := Vector2(w * 0.84, h * 0.45)
			_start(a)
			_edge(a, b, "0", ZERO)
			_edge(b, c, "1", ONE)
			_state(a, "q0")
			_state(b, "q1")
			_state(c, "q2", true)
			_caption("palavra 01: cada estação é uma transição")
		TutorialCard.Illustration.SWITCH:
			var q := Vector2(w * 0.28, h * 0.45)
			var q0 := Vector2(w * 0.78, h * 0.17)
			var q1 := Vector2(w * 0.78, h * 0.73)
			_start(q)
			_edge(q, q0, "0", ZERO)
			_edge(q, q1, "1", ONE)
			_state(q, "q")
			_state(q0, "p")
			_state(q1, "r", true)
			_caption("δ(q, 0) = p   ·   δ(q, 1) = r")
		TutorialCard.Illustration.DEAD_END:
			var q0 := Vector2(w * 0.22, h * 0.45)
			var ok := Vector2(w * 0.62, h * 0.22)
			var trap := Vector2(w * 0.62, h * 0.66)
			_start(q0)
			_edge(q0, ok, "1", ONE)
			_edge(q0, trap, "0", ZERO)
			_loop_side(ok, "0,1", CREAM)
			_loop_side(trap, "0,1", TRAP)
			_state(q0, "q0")
			_state(ok, "q1", true)
			_state(trap, "X", false, TRAP)
			_caption("armadilha: errou uma vez, nunca mais é aceito")


func _state(p: Vector2, label: String, accepting := false, color := CREAM) -> void:
	draw_circle(p, R, FILL)
	draw_arc(p, R, 0, TAU, 40, color, 2.5, true)
	if accepting:
		draw_arc(p, R - 6.0, 0, TAU, 40, color, 1.8, true)
	_text(p, label, 16, color)


func _edge(a: Vector2, b: Vector2, label: String, color: Color) -> void:
	var dir := (b - a).normalized()
	var from := a + dir * R
	var tip := b - dir * R
	draw_line(from, tip - dir * 8.0, color, 3.0, true)
	RailSketch.arrow_head(self, tip, dir, color, 11.0)
	var mid := (from + tip) * 0.5 + dir.orthogonal() * 15.0
	draw_circle(mid, 11.0, color)
	_text(mid, label, 14, Color.WHITE)


## Seta de início, vinda da esquerda.
func _start(p: Vector2) -> void:
	var tip := p - Vector2(R, 0)
	draw_line(tip - Vector2(34, 0), tip - Vector2(8, 0), CREAM, 2.5, true)
	RailSketch.arrow_head(self, tip, Vector2.RIGHT, CREAM, 10.0)


## Laço sobre o estado (lê e continua no mesmo estado).
func _loop(p: Vector2, label: String, color: Color) -> void:
	var c := p - Vector2(0, R + 8)
	draw_arc(c, 13.0, deg_to_rad(150), deg_to_rad(390), 24, color, 2.5, true)
	var end := c + Vector2(cos(deg_to_rad(30)), sin(deg_to_rad(30))) * 13.0
	RailSketch.arrow_head(self, end + Vector2(-2, 6), Vector2(-0.3, 1).normalized(), color, 9.0)
	_text(c - Vector2(0, 24), label, 13, color)


## Laço à direita do estado.
func _loop_side(p: Vector2, label: String, color: Color) -> void:
	var c := p + Vector2(R + 8, 0)
	draw_arc(c, 13.0, deg_to_rad(-120), deg_to_rad(120), 24, color, 2.5, true)
	var end := c + Vector2(cos(deg_to_rad(120)), sin(deg_to_rad(120))) * 13.0
	RailSketch.arrow_head(self, end + Vector2(-5, 1), Vector2(-1, -0.3).normalized(), color, 9.0)
	_text(c + Vector2(30, 0), label, 13, color)


func _caption(text: String) -> void:
	_text(Vector2(size.x * 0.5, size.y - 10.0), text, 14, Color(CREAM, 0.85))


func _text(center: Vector2, text: String, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, center + Vector2(-ts.x * 0.5, ts.y * 0.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
