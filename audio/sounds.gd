extends Node

const RATE := 22050

var jump := AudioStreamPlayer.new()
var coin := AudioStreamPlayer.new()
var clear := AudioStreamPlayer.new()
var death := AudioStreamPlayer.new()
var _game


func setup(game) -> void:
	_game = game
	_voice(jump, [[300, 840, 0.115]], -14)
	_voice(coin, [[1175, 1175, 0.053], [1760, 1760, 0.19]], -12)
	_voice(clear, [[587, 587, 0.07], [740, 740, 0.07], [880, 880, 0.07], [1175, 1175, 0.26]], -11)
	_voice(death, [[440, 330, 0.10], [294, 220, 0.11], [196, 65, 0.34]], -9)
	game.player.jumped.connect(_play.bind(jump))
	game.coin_collected.connect(_play.bind(coin))
	game.floor_completed.connect(_play.bind(clear).unbind(1))
	game.run_ended.connect(_on_death)


func _play(voice: AudioStreamPlayer) -> void:
	if _game.progress.data.settings.get("Sound", true):
		voice.play()


func _on_death() -> void:
	stop()
	_play(death)


func unlock() -> void:
	_play(clear)


func stop() -> void:
	for voice in [jump, coin, clear, death]:
		voice.stop()


# Render each phrase once as mono PCM. Each note is [start Hz, end Hz, seconds].
func _voice(voice: AudioStreamPlayer, notes: Array, gain_db: float) -> void:
	var pcm := PackedByteArray()
	for note in notes:
		var frames := roundi(RATE * note[2])
		var offset := pcm.size()
		pcm.resize(offset + frames * 2)
		var phase := 0.0
		for i in frames:
			var t := float(i) / (frames - 1)
			phase += TAU * lerpf(note[0], note[1], t) / RATE
			var envelope := minf(i / (0.003 * RATE), 1.0) * (1.0 - t) * (1.0 - t)
			var sample := 0.72 * sin(phase) + 0.2 * sin(phase * 2) + 0.08 * sin(phase * 3)
			pcm.encode_s16(offset + i * 2, roundi(sample * envelope * 32767))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	voice.stream = clip
	voice.volume_db = gain_db
	add_child(voice)
