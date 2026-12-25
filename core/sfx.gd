extends Node

const RATE := 22050

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _next := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(10):
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_streams["click"] = _make(0.06, 900.0, 700.0, 0.30, 0.0)
	_streams["dig"] = _make(0.07, 150.0, 90.0, 0.45, 0.70)
	_streams["break"] = _make(0.20, 220.0, 70.0, 0.45, 0.65)
	_streams["pickup"] = _make(0.11, 700.0, 1400.0, 0.25, 0.0)
	_streams["coin"] = _make(0.18, 1200.0, 1800.0, 0.25, 0.0)
	_streams["error"] = _make(0.18, 170.0, 120.0, 0.30, 0.15)
	_streams["forge"] = _make(0.40, 440.0, 880.0, 0.28, 0.0, true)
	_streams["chest"] = _make(0.35, 520.0, 1320.0, 0.28, 0.0, true)

func play(sound: String, pitch: float = 1.0) -> void:
	var stream: AudioStreamWAV = _streams.get(sound)
	if stream == null or _players.is_empty():
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = stream
	player.pitch_scale = pitch
	player.play()

func _make(duration: float, f0: float, f1: float, volume: float, noise_mix: float, chord: bool = false) -> AudioStreamWAV:
	var count := int(duration * float(RATE))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f0 * 13.0 + f1 * 7.0 + duration * 1000.0)
	var phase := 0.0
	var phase2 := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(RATE)
		var s := sin(phase)
		if chord:
			phase2 += TAU * freq * 1.5 / float(RATE)
			s = (s + 0.6 * sin(phase2)) * 0.6
		if noise_mix > 0.0:
			s = lerpf(s, rng.randf_range(-1.0, 1.0), noise_mix)
		var env := minf(1.0, t * 25.0) * pow(1.0 - t, 1.6)
		var sample := int(clampf(s * env * volume, -1.0, 1.0) * 32000.0)
		bytes.encode_s16(i * 2, sample)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	return wav
