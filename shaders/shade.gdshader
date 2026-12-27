shader_type canvas_item;
// The fog and the light over the floor. sight: per square, a byte, 1 in
// sight now; seen: 1 seen before; light: see light.gdshaderinc. The squares
// are only the rules': a pixel of floor is drawn in sight if the straight
// line from it to the hero is clear, so the edges of what he can't see are
// clean lines, not the squares' steps.

#include "res://shaders/light.gdshaderinc"
#include "res://shaders/sun.gdshaderinc"

uniform sampler2D sight : filter_nearest, repeat_disable;
uniform sampler2D seen : filter_nearest, repeat_disable;
uniform sampler2D light : filter_linear, repeat_disable;
uniform vec2 squares;
uniform sampler2D solid : filter_nearest, repeat_disable;  // per square, Duel.solid
uniform int stops = 0;  // the kinds of those (a bit each) he can't see past
uniform vec2 hero;  // where he's drawn, px from the top left square's
uniform vec4 mine = vec4(0.0);  // the shrub he's in, likewise (x0, y0, x1, y1)
uniform float far = 100000.0;  // px he can see
uniform float square_px = 4.0;
uniform float spread = 1.5;
uniform float greyed = 0.65;
uniform float dim_shade = 0.4;
uniform float dark_shade = 0.7;
uniform float dark_far = 40.0;  // px he sees dark ground within (Acts.DARK_SIGHT)
uniform float dim_far = 80.0;  // and dim (Acts.DIM_SIGHT)
uniform vec4 sunlight : source_color = vec4(1.0, 0.95, 0.78, 0.1);  // laid over the ground in the sun
uniform vec4 skylight : source_color = vec4(0.5, 0.62, 0.75, 0.05);
// A blast's glow on what it lights: where, how far, how strong (0 none).
uniform vec4 flash = vec4(0.0);
uniform vec4 flash_col : source_color = vec4(1.0, 0.66, 0.3, 0.42);

varying vec2 world;

void vertex() {
	world = VERTEX;
}

bool blocks(ivec2 q) {
	int kind = int(texelFetch(solid, q, 0).r * 255.0 + 0.5);
	if (((stops >> kind) & 1) == 0) {
		return false;
	}
	vec2 c = (vec2(q) + 0.5) * square_px;
	return !(c.x >= mine.x && c.y >= mine.y && c.x < mine.z && c.y < mine.w);
}

// Whether the line from p to the hero is clear: every square it crosses, one
// after another.
bool clear_to(vec2 p) {
	if (distance(p, hero) > far) {
		return false;
	}
	ivec2 q = ivec2(floor(p / square_px));
	ivec2 end = ivec2(floor(hero / square_px));
	vec2 d = hero - p;
	ivec2 way = ivec2(d.x < 0.0 ? -1 : 1, d.y < 0.0 ? -1 : 1);
	vec2 per = square_px / max(abs(d), vec2(0.0001));
	vec2 edge = (vec2(q) + vec2(way.x > 0 ? 1.0 : 0.0, way.y > 0 ? 1.0 : 0.0)) * square_px;
	vec2 next = abs(edge - p) / max(abs(d), vec2(0.0001));
	for (int i = 0; i < 200; i++) {
		if (q == end) {
			return true;
		}
		if (blocks(q)) {
			return false;
		}
		if (min(next.x, next.y) > 1.0) {
			return true;
		}
		if (next.x < next.y) {
			q.x += way.x;
			next.x += per.x;
		} else {
			q.y += way.y;
			next.y += per.y;
		}
	}
	return true;
}

// Whether he's seen p before: most of the floor round it, so its edges
// aren't the squares' either.
bool was_seen(vec2 p) {
	float n = 0.0;
	float yes = 0.0;
	for (int dx = -2; dx <= 2; dx++) {
		for (int dy = -2; dy <= 2; dy++) {
			vec2 at = p + vec2(float(dx), float(dy)) * 3.5;
			if (at.x < 0.0 || at.y < 0.0 || at.x >= squares.x * square_px || at.y >= squares.y * square_px) {
				continue;
			}
			ivec2 q = ivec2(at / square_px);
			if (texelFetch(solid, q, 0).r < 0.5 / 255.0) {
				n += 1.0;
				yes += texelFetch(seen, q, 0).r > 0.5 / 255.0 ? 1.0 : 0.0;
			}
		}
	}
	return yes * 2.0 >= n;
}

// Whether what stands in square q is in sight: a low wall all across if
// either side of it is.
bool thing_seen(ivec2 q) {
	if (texelFetch(sight, q, 0).r > 0.5 / 255.0) {
		return true;
	}
	if (int(texelFetch(solid, q, 0).r * 255.0 + 0.5) != 4) {
		return false;  // (4: Duel.LOW)
	}
	for (int i = 0; i < 4; i++) {
		ivec2 o = q + ivec2(i == 0 ? 1 : (i == 1 ? -1 : 0), i == 2 ? 1 : (i == 3 ? -1 : 0));
		if (o.x >= 0 && o.y >= 0 && o.x < int(squares.x) && o.y < int(squares.y)
				&& int(texelFetch(solid, o, 0).r * 255.0 + 0.5) == 4 && texelFetch(sight, o, 0).r > 0.5 / 255.0) {
			return true;
		}
	}
	return false;
}

void fragment() {
	vec2 p = floor(UV * squares * square_px) + 0.5;
	bool open = texture(solid, UV).r < 0.5 / 255.0;
	// (what stands there is seen a whole square at a time: it's square)
	bool now = open ? clear_to(p) : thing_seen(ivec2(p / square_px));
	float s = 0.0;
	float l = 2.0;
	if (now) {
		s = sun_value(world);
		l = light_level(light, UV, squares, spread, world, s);
		// (in the dark, only so far)
		float dd = distance(p, hero);
		if (open && ((l < 0.5 && dd > dark_far) || (l < 1.5 && dd > dim_far))) {
			now = false;
		}
	}
	if (!now) {
		bool before = open ? was_seen(p) : texture(seen, UV).r > 0.5 / 255.0;
		COLOR = vec4(0.0, 0.0, 0.0, before ? greyed : 1.0);
	} else {
		COLOR = vec4(0.0, 0.0, 0.0, l >= 1.5 ? 0.0 : (l >= 0.5 ? dim_shade : dark_shade));
		if (l >= 1.5 && s > 1.0) {
			COLOR = vec4(sunlight.rgb, sunlight.a * (s - 1.0));
		} else if (l >= 0.5 && s > 0.0) {
			// A shadow by day: the sky's still on it, not as black as a dim night.
			COLOR = vec4(skylight.rgb, skylight.a * min(s, 1.0));
		}
		if (flash.w > 0.0 && l >= 0.5) {
			float f = flash.w * clamp(1.0 - distance(world, flash.xy) / flash.z, 0.0, 1.0) * clamp(1.0 - s * 0.5, 0.0, 1.0);  // (nothing to add in the sun)
			ivec2 p = ivec2(mod(floor(world), 4.0));
			f = floor(f * 6.0 + (BAYER[p.y * 4 + p.x] + 0.5) / 16.0) / 6.0;
			COLOR = mix(COLOR, vec4(flash_col.rgb, flash_col.a * f), min(f * 2.0, 1.0));
		}
	}
}
