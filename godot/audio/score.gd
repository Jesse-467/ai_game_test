extends RefCounted
## Notes use seconds, Hertz and amplitude. The first eight clips preserve
## the original oscillator envelopes, including delayed secondary attacks.
const NOTES := {
	"click": [[0, 520, 680, 0.06, 0.05, "triangle"]],
	"slash": [[0, 420, 110, 0.12, 0.09, "saw"], [0.04, 240, 90, 0.09, 0.05, "square"]],
	"heavyHit": [[0, 180, 55, 0.18, 0.12, "saw"], [0.035, 95, 45, 0.16, 0.10, "triangle"]],
	"heal": [[0, 523, 659, 0.12, 0.06, "sine"], [0.09, 659, 784, 0.16, 0.06, "sine"]],
	"arrayBreak": [[0, 620, 180, 0.12, 0.10, "saw"], [0.09, 220, 70, 0.22, 0.09, "square"]],
	"arrayActivate": [[0, 440, 554, 0.12, 0.07, "triangle"], [0.09, 659, 880, 0.18, 0.08, "triangle"]],
	"dog_bark": [[0, 272, 121, 0.221, 0.25, "bark"], [0.318, 246, 109, 0.269, 0.225, "bark"]],
	"sword_distant": [[0, 1187, 1174, 1.05, 0.042, "sine"], [0, 1762, 1752, 0.88, 0.016, "sine"],
		[0.16, 1182, 1172, 1.40, 0.013, "sine"]],
	"zhu_rally": [[0, 116, 72, 0.14, 0.06, "triangle"], [0.012, 196, 196, 0.77, 0.08, "string"],
		[0.099, 296, 294, 0.69, 0.085, "string"], [0.173, 331, 330, 0.77, 0.07, "string"],
		[0.266, 396, 392, 1.07, 0.09, "string"], [0.29, 783, 784, 0.97, 0.024, "sine"]],
	"SFX_ALARM_GONG": [[0, 180, 150, 1.2, 0.13, "string"], [0, 232, 229, 1.9, 0.09, "sine"],
		[0, 745, 555, 0.8, 0.04, "triangle"], [0.45, 188, 149, 1.7, 0.09, "string"]],
	"SFX_WHISTLE": [[0, 1340, 1890, 0.14, 0.06, "sine"], [0.09, 1810, 1640, 0.55, 0.07, "sine"]],
	"SFX_TWIG_SNAP": [[0, 760, 75, 0.11, 0.11, "noise"], [0.045, 280, 88, 0.1, 0.08, "triangle"]],
	"SFX_WATERWHEEL": [[0, 220, 60, 0.54, 0.1, "noise"], [0.1, 177, 116, 0.25, 0.07, "triangle"],
		[0.45, 396, 110, 1.2, 0.12, "noise"]],
	"SFX_HEAT_LETTER": [[0, 335, 73, 0.84, 0.05, "noise"], [0.3, 330, 395, 0.9, 0.08, "string"]],
	"SFX_TOKEN_CLICK": [[0, 970, 562, 0.08, 0.1, "square"], [0.3, 1266, 1264, 0.65, 0.06, "sine"],
		[0.305, 632, 632, 1.0, 0.07, "triangle"]],
	"SFX_EVIDENCE_BREAK": [[0, 165, 90, 0.14, 0.15, "triangle"], [0.07, 785, 988, 0.22, 0.1, "string"],
		[0.14, 1568, 1565, 0.7, 0.08, "sine"]],
	"SFX_CHEST_CLICK": [[0, 820, 490, 0.09, 0.07, "square"], [0.09, 440, 220, 0.1, 0.06, "triangle"]],
	"SFX_ALERT": [[0, 596, 792, 0.12, 0.06, "triangle"], [0.08, 850, 1122, 0.14, 0.082, "square"]],
	"SFX_SWORD_DRAW": [[0, 120, 950, 0.28, 0.08, "noise"], [0.04, 600, 1750, 0.14, 0.043, "saw"],
		[0.09, 1880, 1792, 0.49, 0.034, "sine"]],
	"SFX_FORMATION_ON": [[0, 330, 660, 0.39, 0.12, "string"], [0.16, 784, 1046, 0.34, 0.07, "triangle"]],
	"SFX_ARROW": [[0, 1537, 225, 0.23, 0.041, "sine"], [0.04, 160, 420, 0.18, 0.05, "noise"]],
	"SFX_DASH": [[0, 920, 101, 0.30, 0.1, "noise"], [0.05, 218, 60, 0.16, 0.085, "sine"]],
	"SFX_THUNDER": [[0, 315, 33, 1.4, 0.24, "noise"], [0, 144, 44, 1.25, 0.19, "saw"],
		[0.14, 75, 36, 1.45, 0.17, "sine"]],
	"SFX_CLASH": [[0, 707, 688, 0.4, 0.055, "sine"], [0, 150, 49, 0.14, 0.19, "noise"],
		[0.03, 1847, 1700, 0.33, 0.045, "sine"]],
	"SFX_WOOD_BREAK": [[0, 300, 170, 0.24, 0.22, "noise"], [0.045, 390, 60, 0.13, 0.084, "saw"],
		[0.109, 235, 85, 0.44, 0.17, "noise"]],
	"SFX_WIND": [[0, 285, 110, 0.75, 0.03, "noise"], [0.08, 440, 67, 0.8, 0.072, "noise"]],
	"SFX_HEAVY_STOMP": [[0, 156, 47, 0.40, 0.20, "sine"], [0.07, 66, 39, 0.48, 0.16, "sine"],
		[0, 880, 97, 0.13, 0.08, "noise"]],
	"SFX_FOOTSTEP_SNOW": [[0, 90, 55, 0.32, 0.08, "noise"], [0.35, 92, 55, 0.33, 0.07, "noise"],
		[0.63, 120, 67, 0.26, 0.06, "noise"], [0.70, 1220, 980, 0.17, 0.03, "sine"]]
}


static func arrange(key: String) -> Array:
	if NOTES.has(key):
		return NOTES[key]
	var notes := []
	match key:
		"grass_rustle":
			for i in [0.0, 0.12, 0.17, 0.28, 0.57, 0.62]:
				notes.append([i, 960, 460, 0.22, 0.028, "noise"])
		"rock_fall":
			for i in [0.0, 0.04, 0.29, 0.42, 0.53, 0.67, 0.79]:
				notes.append([i, 113, 35, 0.3, 0.10 - i * 0.08, "noise"])
				notes.append([i, 132, 55, 0.14, 0.12 - i * 0.09, "triangle"])
		"cabinet_search":
			notes = [[0, 370, 149, 0.19, 0.046, "noise"], [0.10, 177, 89, 0.32, 0.061, "triangle"],
				[0.42, 155, 76, 0.19, 0.06, "noise"], [0.54, 940, 788, 0.32, 0.024, "sine"]]
		"guqin_distant":
			for pitch in [[0.0, 196], [0.39, 294], [0.86, 330], [1.56, 294], [2.0, 220]]:
				notes.append([pitch[0], pitch[1] * 1.006, pitch[1], 1.6, 0.071, "string"])
				notes.append([pitch[0] + 0.19, pitch[1] * 2, pitch[1] * 1.994, 1.35, 0.018, "sine"])
		"brook_distant":
			for i in 9:
				notes.append([i * 0.22, 1170, 1150, 0.88, 0.048, "noise"])
				var pitch: int = [754, 1264, 915, 1440, 702, 948, 780, 681, 1053][i]
				notes.append([0.12 + i * 0.19, pitch, pitch * 1.37, 0.091, 0.016, "sine"])
		"thunder_rain":
			notes = NOTES.SFX_THUNDER.duplicate()
			for i in 6:
				notes.append([i * 0.32, 420, 120, 1.28, 0.04, "noise"])
		"forest_tiger":
			for i in 5:
				notes.append([i * 0.12, 115 + i * 7, 46, 0.81, 0.045, "saw"])
				notes.append([i * 0.12, 242, 76, 0.62, 0.061, "noise"])
		"distant_hoof":
			for tick in [0.0, 0.11, 0.18, 0.43, 0.53, 0.61, 0.86, 0.96, 1.04]:
				notes.append([tick, 175, 51, 0.16, 0.075, "triangle"])
				notes.append([tick, 120, 41, 0.074, 0.05, "noise"])
		"gate_chain":
			for i in 7:
				notes.append([i * 0.067, 663 + (i % 3) * 90, 313, 0.10, 0.038, "triangle"])
			notes.append([0.4, 120, 49, 0.44, 0.15, "noise"])
			notes.append([0.4, 95, 47, 0.45, 0.12, "sine"])
		"beacon":
			notes = arrange("SFX_FIRE_CRACKLE")
			notes.append([0, 75, 126, 0.62, 0.094, "noise"])
		"gong":
			notes = NOTES.SFX_ALARM_GONG
		"victory", "levelUp":
			var victory := key == "victory"
			var chord := [523, 659, 784, 1046] if victory else [440, 554, 659, 880]
			for i in chord.size():
				notes.append([i * (0.11 if victory else 0.075), chord[i], chord[i], 0.18 if victory else 0.12,
					0.08 if victory else 0.06, "triangle" if victory else "sine"])
		"SFX_FIRE_CRACKLE":
			for i in [0.0, 0.09, 0.32, 0.56, 0.6, 0.95, 1.13, 1.16, 1.31]:
				notes.append([i, 410, 160, 0.09, 0.055, "noise"])
		"BGM_WAR_SPRING":
			for i in 16:
				var tone: int = [147, 220, 294, 330, 392, 330, 294, 220][i % 8]
				notes.append([i * 0.36, tone, tone - 1, 1.0, 0.11, "string"])
			for i in 13:
				notes.append([2.0 + i * 0.32, 132, 45, 0.42, 0.16 if i % 3 == 0 else 0.08, "sine"])
	return notes
