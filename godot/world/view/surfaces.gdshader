shader_type canvas_item;
render_mode unshaded;

uniform sampler2D land : filter_nearest, repeat_disable;
uniform vec2 region_size;
uniform float gutter = 18.0;
uniform int biome;
uniform int country;

float hash21(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1073, 0.0973));
	a += dot(a, a.yxz + 33.33);
	return fract((a.x + a.y) * a.z);
}

float smooth_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0*f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + 1.0), f.x), f.y);
}

int surface(vec2 cell) {
	if (any(lessThan(cell, vec2(0))) || any(greaterThanEqual(cell, region_size))) {
		return biome;
	}
	return int(round(texture(land, (floor(cell) + 0.5) / region_size).r * 255.0));
}

vec3 pigment(sampler2D page, int id, vec2 p) {
	vec2 origin = vec2(float(id % 3), float(id / 3));
	vec2 local = fract(p * (id == 4 ? 0.26 : 0.19));
	vec2 uv = (origin + mix(vec2(0.012), vec2(0.988), local)) / 3.0;
	return texture(page, uv).rgb;
}

void fragment() {
	// All texture decisions are made on the same pixel lattice.
	vec2 p = floor((UV * (region_size + 2.0*gutter) - gutter) * 30.0) / 30.0;
	float grain = hash21(p * 30.0);
	float wide = smooth_noise(p * 0.38);
	float medium = smooth_noise(p * 1.25);
	float broken = smooth_noise(p * 4.8);
	vec2 n = vec2(smooth_noise(p * 0.64), smooth_noise(p * 0.7 + 23.1)) - 0.5;
	vec2 edges = n * 0.49 + (broken - 0.5) * 0.21 + (grain - 0.5) * 0.09;
	int base = surface(p);
	int kind = surface(p + edges);
	if (base == 6 || base == 7 || base == 8 || kind == 6) { kind = base; }
	if (base == 4 || kind == 4) { kind = surface(p + edges * 0.42); }
	vec3 color = pigment(TEXTURE, kind, p);
	float patch = wide * 0.45 + medium * 0.25 + broken * 0.23 + grain * 0.07;
	if (kind == 0) {
		color = mix(color, vec3(0.38,0.46,0.25), 0.34);
		if (patch > 0.62) { color = mix(color, vec3(0.65,0.64,0.31), 0.3); }
	} else if (kind == 3 || kind == 2) {
		color = mix(color, kind == 3 ? vec3(0.76,0.61,0.395) : vec3(0.61,0.39,0.23), 0.50);
		if (kind == 3 && patch < 0.376) {
			color = mix(color, pigment(TEXTURE, biome, p), 0.35 + 0.45 * step(patch,0.32));
		}
		if (kind == 2 && patch > 0.62) {
			color = mix(color, vec3(0.35,0.375,0.19),0.42);
		}
	} else if (kind == 4) {
		color = mix(color, vec3(0.47,0.417,0.36),0.22);
		if (patch > 0.66) { color = mix(color, pigment(TEXTURE, 3, p),0.38); }
	} else if (kind == 5) {
		vec2 s = vec2(p.x - p.y, 0.5*(p.x + p.y));
		color = pigment(TEXTURE, kind, s);
		vec2 wave = floor(vec2(s.x*3.0, s.y*16.0));
		float light = 0.5 + 0.5*sin(hash21(wave)*81.0 + TIME * 3.0);
		if (light > 0.72 && hash21(wave+32.0) > 0.87) {
			color += vec3(0.55,0.75,0.66) * (light-0.72);
		}
	}
	if (biome == 1) {
		if (kind == 4 || kind == 3) {
			float snow = smoothstep(0.46,0.665,patch + (kind == 3 ? 0.09 : 0.0));
			color = mix(color, pigment(TEXTURE, 1, p),snow * 0.93);
		}
		color *= vec3(0.675,0.735,0.92);
	} else if (biome == 2) {
		color *= vec3(1.00,0.90,0.82);
	}
	float edge = min(min(p.x,region_size.x-p.x), min(p.y,region_size.y-p.y));
	float shade = 0.8 + 0.14 * medium + 0.15 * wide + floor(patch*7.0)*0.014;
	color *= shade * mix(0.37,1.0,smoothstep(-0.5,3.2,edge));
	COLOR = vec4(color, 1.0);
}
