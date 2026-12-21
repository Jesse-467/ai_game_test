extends RefCounted
## 保留早期乐句和声效的原始包络。后台仅制作 PCM 数据，音频资源和播放器在主线程创建。
const Score = preload("res://audio/score.gd")
const RATE := 22050


static func render(key: String) -> PackedByteArray:
	var notes := Score.arrange(key)
	if notes.is_empty():
		return PackedByteArray()
	var length := 0.0
	for note in notes:
		length = maxf(length, note[0] + note[3])
	var samples := PackedFloat32Array()
	samples.resize(ceili(length * RATE) + 2)
	for note in notes:
		_mix_note(samples, note)
	var pcm := PackedByteArray()
	pcm.resize(samples.size() * 2)
	for i in samples.size():
		pcm.encode_s16(i * 2, roundi(clampf(samples[i], -1, 1) * 32767))
	return pcm


static func _mix_note(samples: PackedFloat32Array, note: Array) -> void:
	var begin := roundi(note[0] * RATE)
	var count := roundi(note[3] * RATE)
	if note[5] == "bark":
		_bark(samples, begin, count, note)
		return
	var phase := 0.0
	var gain: float = note[4]
	var rate: float = float(note[1]) / RATE
	var sweep := pow(float(note[2]) / note[1], 1.0 / count)
	var decay := pow(0.001 / gain, 1.0 / count)
	var rng := RandomNumberGenerator.new()
	var prev := 0.0
	for i in count:
		phase = fposmod(phase + rate, 1.0)
		var wave := 0.0
		match note[5]:
			"sine": wave = sin(TAU * phase)
			"triangle": wave = 1.0 - 4.0 * absf(phase - 0.5)
			"square": wave = 1.0 if phase < 0.5 else -1.0
			"saw": wave = 2.0 * phase - 1.0
			"string": wave = 0.7 * sin(TAU * phase) + 0.2 * sin(2 * TAU * phase) + 0.1 * sin(5 * TAU * phase)
			"noise":
				prev = prev * 0.68 + rng.randf_range(-0.5, 0.5)
				wave = prev
		samples[begin + i] += wave * gain * minf(1.0, i / 18.0)
		rate *= sweep
		gain *= decay


## 两次犬吠各有短促起音与喉部共振。尾声降调并收窄，不用单一正弦扫频模拟。
static func _bark(samples: PackedFloat32Array, begin: int, count: int, note: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = begin + 7201
	var grain := 0.0
	var body := 0.0
	var phase := 0.0
	for i in count:
		var t := i / float(count)
		grain += 0.36 * (rng.randf_range(-1, 1) - grain)
		var swell := smoothstep(0.0, 0.062, t) * (1.0 - smoothstep(0.21, 1.0, t))
		var pitch := lerpf(note[1], note[2], smoothstep(0.11, 0.75, t))
		phase += TAU * pitch / RATE * (1.0 + grain * 0.17 + 0.068 * sin(t * 115.0))
		var throat := 0.32 * sin(phase) + 0.46 * sin(phase * 2) + 0.39 * sin(phase * 3)
		var jaw := 0.25 * sin(phase * 4) + 0.17 * sin(phase * 6)
		body += 0.53 * (throat + jaw + grain * 0.61 - body)
		samples[begin + i] += body * swell * note[4]
