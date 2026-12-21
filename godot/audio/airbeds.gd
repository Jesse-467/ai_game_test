extends RefCounted
## 环境底声。滤波噪声、暂态水滴和风啸分轨，首端与循环外余音交叠，首尾的相位连续。
const RATE := 22050
const LOOP_FRAMES := RATE * 4
const CROSSING := 6615
const NAMES := ["wind", "rain", "embers", "water"]


static func render(kind: String) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 46211 + absi(kind.hash())
	var samples := PackedFloat32Array()
	samples.resize(LOOP_FRAMES + CROSSING)
	var high := 0.0
	var mid := 0.0
	var low := 0.0
	var resonator := 0.0
	var drop_gain := 0.0
	var drop_step := 0.0
	var until_drop := 0
	var is_fire := kind == "embers"
	for i in samples.size():
		var white := rng.randf_range(-1.0, 1.0)
		high += 0.37 * (white - high)
		mid += 0.061 * (white - mid)
		low += 0.008 * (white - low)
		var now := i / float(RATE)
		var swell := 0.69 + 0.18 * sin(now * 2.25) + 0.11 * sin(now * 4.71)
		if kind == "wind":
			resonator += TAU * (158.0 + 16.0 * swell + 49.0 * low) / RATE
			var whistle := 0.019 * sin(resonator) * swell * swell
			samples[i] = (0.38 * low + 0.075 * mid + 0.022 * high + whistle) * swell
		elif kind == "water":
			samples[i] = (low * 0.14 + mid * 0.18 + high * 0.083) * (0.75 + 0.20 * swell)
		else:
			if until_drop <= 0:
				drop_gain = rng.randf_range(0.025, 0.082) if is_fire else rng.randf_range(0.015, 0.049)
				drop_step = TAU * rng.randf_range(930.0, 3400.0) / RATE
				until_drop = rng.randi_range(680, 5400) if is_fire else rng.randi_range(88, 1460)
				resonator = 0.0
			until_drop -= 1
			resonator += drop_step
			if is_fire:
				drop_gain *= 0.989
				samples[i] = (0.37 * low + 0.061 * mid) * swell + high * drop_gain
			else:
				drop_gain *= 0.994
				drop_step *= 1.00007
				var bed := 0.045 * high + 0.085 * mid + 0.011 * (white - high)
				samples[i] = bed * (0.81 + swell * 0.14) + sin(resonator) * drop_gain
	for i in CROSSING:
		var mix := smoothstep(0.0, float(CROSSING), float(i))
		samples[i] = lerpf(samples[LOOP_FRAMES + i], samples[i], mix)
	samples.resize(LOOP_FRAMES)
	return samples
