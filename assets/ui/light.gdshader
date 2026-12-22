shader_type canvas_item;

uniform vec2 lamp;
uniform float radius;
uniform float pulse;
uniform bool town;

float halo(vec2 p, vec2 center, float size) {
	return 1.0 - smoothstep(0.0, size, distance(p, center));
}

void fragment() {
	vec2 p = floor(UV * vec2(480., 270.));
	if (town) {
		float lamps = halo(p,vec2(36.,135.),57.) + halo(p,vec2(236.,135.),57.) + halo(p,vec2(412.,135.),57.);
		float glow = halo(p,vec2(145.,125.),88.) + halo(p,vec2(347.,122.),88.);
		COLOR = vec4(1.,.67,.23, lamps * (.29 + pulse*.018) + glow*.14);
	} else {
		float light = halo(p,lamp,radius*1.65 + pulse*2.);
		float ambient = max(halo(p,vec2(50.,144.),81.),halo(p,vec2(336.,141.),60.));
		float brightness = max(light,ambient*.75);
		COLOR = vec4(.025,.042,.114,clamp(.77-brightness,.0,.77));
	}
}
