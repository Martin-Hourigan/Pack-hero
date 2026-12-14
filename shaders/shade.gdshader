shader_type canvas_item;
// The fog and the light over the floor. sight: per square, a byte, 1 in
// sight now; seen: 1 seen before; light: see light.gdshaderinc.

#include "res://shaders/light.gdshaderinc"
#include "res://shaders/sun.gdshaderinc"

uniform sampler2D sight : filter_nearest, repeat_disable;
uniform sampler2D seen : filter_nearest, repeat_disable;
uniform sampler2D light : filter_linear, repeat_disable;
uniform vec2 squares;
uniform float spread = 1.5;
uniform float greyed = 0.65;
uniform float dim_shade = 0.4;
uniform float dark_shade = 0.7;
uniform vec4 sunlight : source_color = vec4(1.0, 0.95, 0.78, 0.1);  // laid over the ground in the sun
uniform vec4 skylight : source_color = vec4(0.5, 0.62, 0.75, 0.05);
// A blast's glow on what it lights: where, how far, how strong (0 none).
uniform vec4 flash = vec4(0.0);
uniform vec4 flash_col : source_color = vec4(1.0, 0.66, 0.3, 0.42);

varying vec2 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	if (texture(sight, UV).r < 0.5 / 255.0) {
		COLOR = vec4(0.0, 0.0, 0.0, texture(seen, UV).r < 0.5 / 255.0 ? 1.0 : greyed);
	} else {
		float s = sun_value(world);
		float l = light_level(light, UV, squares, spread, world, s);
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
