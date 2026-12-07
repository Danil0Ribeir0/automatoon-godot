extends Node

## Som do jogo (autoload "Audio"): uma trilha em laço para os 3 mundos, que segue
## tocando entre as cenas (menu, seleção de fases, fases), e efeitos curtos.
## O volume geral das Opções controla o bus Master, então vale para tudo.

const MUSIC := preload("res://assets/audio/music_loop.wav")
const SFX := {
	&"place": preload("res://assets/audio/sfx_place.wav"),
	&"remove": preload("res://assets/audio/sfx_remove.wav"),
	&"ui_hover": preload("res://assets/audio/ui_hover.wav"),
	&"ui_click": preload("res://assets/audio/ui_click.wav"),
}
const POOL_SIZE := 6

@export var music_db := -12.0
@export var sfx_db := -6.0

var _music: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last_played := {} # efeito -> instante: segura a "metralhadora" num traço rápido


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # continua com o jogo pausado (menu de pausa)
	_music = AudioStreamPlayer.new()
	_music.stream = _looped(MUSIC)
	_music.volume_db = music_db
	_music.finished.connect(_music.play) # garantia, caso o laço do arquivo não seja respeitado
	add_child(_music)
	_music.play()
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.volume_db = sfx_db
		add_child(player)
		_pool.append(player)


## Toca um efeito. `pitch_jitter` varia o tom um pouco para não cansar o ouvido.
func play(sfx: StringName, pitch_jitter := 0.0, min_gap := 0.035) -> void:
	var stream: AudioStream = SFX.get(sfx)
	if stream == null:
		push_warning("Audio: efeito desconhecido '%s'" % sfx)
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_played.get(sfx, -1.0)) < min_gap:
		return
	_last_played[sfx] = now
	var player := _pool[_next]
	_next = (_next + 1) % _pool.size()
	player.stream = stream
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func _looped(stream: AudioStream) -> AudioStream:
	var wav := stream as AudioStreamWAV
	if wav == null:
		return stream
	var copy := wav.duplicate() as AudioStreamWAV
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = int(copy.get_length() * copy.mix_rate)
	return copy
