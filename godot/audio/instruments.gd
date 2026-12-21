extends RefCounted
## 少量可移调的乐器样本。基准音、时长和左右声像在此统一，整曲只保留音符。
const Air = preload("res://audio/airbeds.gd")
const RATE := Air.RATE
const VOICES := {
	"qin": [50, 3.10, -0.23], "qin_high": [62, 2.65, -0.17],
	"zheng": [67, 2.07, 0.21], "zhu": [59, 1.91, 0.14],
	"xiao": [71, 2.48, 0.17], "bell": [74, 2.80, -0.34],
	"drum": [38, 0.85, -0.03], "wood": [55, 0.28, 0.29],
	"iron": [50, 1.54, -0.16], "grind": [47, 1.83, 0.15],
	"thunder": [34, 2.20, 0.06],
}


static func hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)


static func transpose(voice: String, midi: int) -> float:
	if midi < 0:
		return 1.0
	var base: int = VOICES[voice][0]
	return pow(2.0, (midi - base) / 12.0)


static func render(voice: String) -> PackedByteArray:
	if voice in Air.NAMES:
		return _stereo(Air.render(voice), 0.0, true)
	var props: Array = VOICES[voice]
	var frames := roundi(float(props[1]) * RATE)
	var samples := PackedFloat32Array()
	samples.resize(frames)
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(voice.hash()) + 4188
	var root := hz(props[0])
	match voice:
		"qin", "qin_high", "zheng", "zhu":
			_pluck(samples, root, voice, rng)
		"xiao":
			_flute(samples, root, rng)
		"drum", "wood", "thunder":
			_skin(samples, root, voice, rng)
		"bell", "iron", "grind":
			_bronze(samples, root, voice, rng)
	return _stereo(samples, props[2], false)


## 琴弦用分数延迟回路衰减高次振动。琴偏软，筝偏亮，筑以短而硬的击弦起音。
static func _pluck(samples: PackedFloat32Array, root: float, voice: String, rng: RandomNumberGenerator) -> void:
	var zheng := voice == "zheng"
	var struck := voice == "zhu"
	var pitch_period := RATE / root
	var length := ceili(pitch_period)
	var weight := length - pitch_period
	var line := PackedFloat32Array()
	line.resize(length)
	var edge := 0.095 if zheng else (0.136 if struck else 0.028)
	for i in length:
		var a := TAU * i / length
		var low := 0.49 * sin(a) + 0.22 * sin(2.0 * a) + 0.13 * sin(3.0 * a)
		line[i] = low + edge * (sin(5.0 * a) + 0.38 * sin(9.0 * a) + rng.randf_range(-0.6, 0.6))
	var loss := pow(0.014, 1.0 / (float(samples.size()) / pitch_period))
	var sweep := 0.0
	var bite := 1.0
	for i in samples.size():
		var cursor := i % length
		var value := line[cursor]
		line[cursor] = lerpf(value, line[(cursor + 1) % length], weight) * loss
		var t := float(i) / RATE
		var bend := 1.002 + (0.023 if zheng else 0.006) * bite
		sweep += TAU * root * bend / RATE
		var overtone := 0.13 * sin(sweep * 2.002) + 0.04 * sin(sweep * 3.012)
		var pick := edge * bite * rng.randf_range(-1.0, 1.0)
		if struck:
			pick += 0.26 * sin(sweep * 4.03) * bite
		var ringing := 0.09 * sin(sweep) + overtone * (0.36 if zheng else 0.16)
		var gain := minf(1.0, i / (28.0 if struck else 73.0))
		samples[i] = (0.32 * value + ringing * exp(-2.1 * t) + pick * 0.58) * gain
		bite *= 0.9981


static func _flute(samples: PackedFloat32Array, root: float, rng: RandomNumberGenerator) -> void:
	var phase := 0.0
	var breath := 0.0
	for i in samples.size():
		var t := i / float(RATE)
		breath += (rng.randf_range(-1.0, 1.0) - breath) * 0.24
		var depth := smoothstep(0.21, 0.67, t)
		var vibrato := 1.0 + 0.0041 * sin(31.0 * t) * depth
		phase += TAU * root / RATE * vibrato * (1.0 - 0.024 * exp(-25.0 * t))
		var envelope := smoothstep(0, 0.21, t) * (1.0 - smoothstep(1.12, 2.43, t))
		var core := sin(phase) + 0.19 * sin(phase * 2) + 0.064 * sin(phase * 3)
		samples[i] = (0.162 * core + 0.049 * breath) * envelope


static func _skin(samples: PackedFloat32Array, root: float, voice: String, rng: RandomNumberGenerator) -> void:
	var wood := voice == "wood"
	var thunder := voice == "thunder"
	var phase := 0.0
	var air := 0.0
	var rumble := 0.0
	for i in samples.size():
		var t := i / float(RATE)
		var rapid := exp(-28 * t)
		air += (rng.randf_range(-1, 1) - air) * (0.32 if wood else 0.13)
		rumble += (air - rumble) * 0.031
		if thunder:
			var roll := 0.64 + 0.23 * sin(t * 16.0) + 0.13 * sin(t * 23.2)
			samples[i] = (1.55 * rumble + 0.13 * air) * roll * smoothstep(0.0, 0.19, t) * exp(-1.35 * t)
			continue
		phase += TAU * root * (2.8 if wood else 1.0) * (1.0 + rapid * 0.79) / RATE
		var body := sin(phase) + 0.34 * sin(phase * 1.52) + 0.16 * sin(phase * 2.4)
		var decay := exp(-(28.0 if wood else 6.8) * t)
		var gain := minf(1.0, i / 49.0)
		samples[i] = ((0.22 if wood else 0.39) * body * decay + air * rapid * 0.4) * gain


static func _bronze(samples: PackedFloat32Array, root: float, voice: String, rng: RandomNumberGenerator) -> void:
	var dragging := voice == "grind"
	var bell := voice == "bell"
	var rough := 0.0
	var phase := 0.0
	for i in samples.size():
		var t := i / float(RATE)
		rough += (rng.randf_range(-1, 1) - rough) * 0.20
		var scrape := 0.71 + 0.19 * sin(13.4 * t) + 0.1 * sin(38.6 * t)
		var factor := 1.0 + (0.024 * rough + 0.031 * scrape if dragging else 0.0)
		phase += TAU * root * factor / RATE
		var tone := 0.58 * sin(phase) + 0.23 * sin(phase * 1.007)
		tone += 0.42 * sin(phase * 2.34) + 0.21 * sin(phase * 3.83) + 0.08 * sin(phase * 6.48)
		if dragging:
			var gain := smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(1.02, 1.80, t))
			samples[i] = (0.097 * tone + 0.26 * rough) * gain * scrape
		else:
			var ring := (0.137 if bell else 0.23) * tone * exp(-(1.8 if bell else 3.6) * t)
			samples[i] = (ring + rough * exp(-45.0 * t) * 0.32) * minf(1.0, i / 64.0)


## 左右早期反射错开。环境声额外采用连续的环形短延迟，首尾没有突然归零。
static func _stereo(samples: PackedFloat32Array, pan: float, looped: bool) -> PackedByteArray:
	var total := samples.size()
	var data := PackedByteArray()
	data.resize(total * 4)
	var a := 369 if looped else 1117
	var b := 607 if looped else 1801
	for i in total:
		var x := samples[i]
		var left := x * (0.85 - pan * 0.5)
		var right := x * (0.85 + pan * 0.5)
		if i >= a or looped:
			left += samples[posmod(i - a, total)] * 0.18
		if i >= b or looped:
			right += samples[posmod(i - b, total)] * 0.16
		var end := 1.0 if looped else minf(1.0, (total - 1 - i) / 1000.0)
		data.encode_s16(i * 4, roundi(clampf(left * end, -0.92, 0.92) * 32767.0))
		data.encode_s16(i * 4 + 2, roundi(clampf(right * end, -0.92, 0.92) * 32767.0))
	return data
