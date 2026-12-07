class_name TutorialCard
extends Resource

## Caixa de explicação mostrada ao entrar numa fase do tutorial: a peça em 3D,
## o diagrama do autômato e dois textos curtos (como funciona no jogo / na teoria).

enum Illustration { STATION, SWITCH, DEAD_END }

@export var title := ""
## Como a peça funciona no jogo (curto: 2-3 frases).
@export_multiline var game_text := ""
## O conceito de autômatos por trás dela.
@export_multiline var theory_text := ""
@export var illustration: Illustration = Illustration.STATION
