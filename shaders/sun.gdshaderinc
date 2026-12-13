// The daylight at a world pixel, the same sum as scripts/daylight.gd (change
// both together): 0 dark, 1 dim (a shadow by day), 2 in the sun. The only
// differences are looks: gaps in the leaves' shadow, the bars of skylights
// and windows.

// The map's shapes, a texel each (a texture, as phones allow few uniforms).
// Rows: 0 rooms (x0, y0, x1, y1), 1 (1 outside, 0 under a roof); 2 boxes,
// 3 (height, room); 4 canopies (x, y, r, room); 5 openings, 6 (low, high,
// side: 0 roof, 1 east, -1 west, room).
uniform highp sampler2D shapes : filter_nearest, repeat_disable;
uniform ivec4 counts = ivec4(0);  // rooms, boxes, canopies, openings
uniform sampler2D leaves : filter_nearest, repeat_disable;  // TreeArt.shadows
uniform int leaf_cell = 81;
uniform float branch = 0.35;  // how much darker a branch's shadow is
uniform float canopy_up = 36.0;
uniform float soft = 4.0;
uniform float glow = 24.0;
uniform float day = 0.0;  // Daylight.strength
uniform float off = 0.0;  // Daylight.off

float sun_cover(vec2 p, vec4 r, float a, float b) {
	float x0 = r.x + min(a, b);
	float x1 = r.z + max(a, b);
	return clamp(min(min(p.x - x0, x1 - p.x), min(p.y - r.y, r.w - p.y)) / soft + 0.5, 0.0, 1.0);
}

// 1 on a window's bar: across the middle of a patch x0..x1 by y0..y1.
float sun_bar(vec2 p, float x0, float x1, float y0, float y1) {
	float wide = abs(x1 - x0) > 10.0 && abs(p.x - (x0 + x1) / 2.0) < 1.0 ? 1.0 : 0.0;
	return max(wide, abs(p.y - (y0 + y1) / 2.0) < 1.0 ? 1.0 : 0.0);
}

float sun_value(vec2 world) {
	if (day <= 0.0) {
		return 0.0;
	}
	vec2 p = floor(world) + 0.5;
	int room = -1;
	for (int i = 0; i < counts.x; i++) {
		vec4 r = texelFetch(shapes, ivec2(i, 0), 0);
		if (room < 0 && p.x >= r.x && p.y >= r.y && p.x < r.z && p.y < r.w) {
			room = i;
		}
	}
	if (room < 0) {
		return 0.0;
	}
	float me = float(room);
	float sh = 0.0;
	for (int i = 0; i < counts.y; i++) {
		vec4 of = texelFetch(shapes, ivec2(i, 3), 0);
		if (abs(of.y - me) < 0.5) {
			sh = max(sh, sun_cover(p, texelFetch(shapes, ivec2(i, 2), 0), 0.0, off * of.x));
		}
	}
	for (int i = 0; i < counts.z; i++) {
		vec4 tree = texelFetch(shapes, ivec2(i, 4), 0);
		if (abs(tree.w - me) < 0.5) {
			// Cut from the tree's own picture: leaves, the gaps in them, and
			// its branches, a little darker.
			ivec2 q = ivec2(floor(p - tree.xy - vec2(off * canopy_up, 0.0))) + leaf_cell / 2;
			if (q.x >= 0 && q.y >= 0 && q.x < leaf_cell && q.y < leaf_cell) {
				vec2 leaf = texelFetch(leaves, ivec2(i * leaf_cell + q.x, q.y), 0).rg;
				sh = max(sh, leaf.r + leaf.g * branch);
			}
		}
	}
	if (texelFetch(shapes, ivec2(room, 1), 0).x > 0.5) {
		return day * (2.0 - sh);
	}
	float v = 0.0;
	for (int i = 0; i < counts.w; i++) {
		vec4 o = texelFetch(shapes, ivec2(i, 6), 0);
		if (abs(o.w - me) >= 0.5) {
			continue;
		}
		vec4 r = texelFetch(shapes, ivec2(i, 5), 0);
		if (abs(o.z) < 0.5 || o.z * off < 0.0) {
			vec4 q = vec4(r.x + off * o.x, r.y, r.z + off * o.x, r.w);
			if (abs(o.z) > 0.5) {
				float a = r.x + off * o.x;
				float b = r.x + off * o.y;
				q = vec4(min(a, b), r.y, max(a, b), r.w);
			}
			float bar = o.x > 0.0 ? sun_bar(p, q.x, q.z, q.y, q.w) : 0.0;
			v = max(v, 2.0 * sun_cover(p, q, 0.0, 0.0) * max(1.0 - sh, 0.0) * (1.0 - 0.5 * bar));
		}
		if (abs(o.z) < 0.5) {
			r.xz += off * o.x;  // a skylight's glow goes with its patch
		}
		v = max(v, clamp((glow - distance(p, clamp(p, r.xy, r.zw))) / 8.0 + 0.5, 0.0, 1.0));
	}
	return v * day;
}
