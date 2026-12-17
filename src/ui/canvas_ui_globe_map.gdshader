// Globe view of the planet map (story 060): an orthographic sphere filling the rect, textured from the
// equirectangular ground image, fogged where the player has not been and darkened on the side the sun is not on.
// The view turns exactly as `GlobeRules.view_of` does (longitude `lon0` faces the viewer, tipped `tilt` degrees),
// so markers drawn with `GlobeScreen.globe_point` sit on the same spots.
// Target: every desktop renderer; one ground and one fog sample per pixel, no loops.
shader_type canvas_item;

const float DEG = 0.017453292519943295;
// Fraction of the radius over which the limb fades to space (anti-aliased edge).
const float EDGE_SOFT = 0.02;
// Darkest the limb gets toward the sphere's edge, as a factor on the ground colour.
const float LIMB_DARK = 0.55;

group_uniforms images;
uniform sampler2D ground_map : source_color, filter_linear, repeat_enable;
uniform sampler2D fog_map : filter_nearest, repeat_enable;
group_uniforms view;
uniform float lon0 = 0.0;
uniform float tilt = 20.0;
group_uniforms light;
uniform vec2 sun_lat_lon = vec2(0.0, 0.0);
uniform float night_shade : hint_range(0.0, 1.0) = 0.25;
uniform vec4 fog_color : source_color = vec4(0.1, 0.07, 0.06, 1.0);
group_uniforms;

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	q.y = -q.y;
	float r2 = dot(q, q);
	float inside = 1.0 - smoothstep(1.0 - EDGE_SOFT, 1.0, sqrt(r2));
	vec3 v = vec3(q, sqrt(max(1.0 - r2, 0.0)));
	// Undo the tilt about the screen's x axis (the inverse of GlobeRules.view_of): Y is up the planet's axis, Z toward
	// longitude lon0 on the equator, X east of it.
	float t = tilt * DEG;
	float Y = cos(t) * v.y + sin(t) * v.z;
	float Z = -sin(t) * v.y + cos(t) * v.z;
	float X = v.x;
	float lat = asin(clamp(Y, -1.0, 1.0));
	float lon = lon0 * DEG + atan(X, Z);
	vec2 map_uv = vec2(fract(lon / (360.0 * DEG)), 0.5 - lat / (180.0 * DEG));
	vec3 ground = texture(ground_map, map_uv).rgb;
	float fog = texture(fog_map, map_uv).a;
	// Sunlight: the sub-solar point in the same frame, compared with this point's direction.
	float sl = sun_lat_lon.x * DEG;
	float sd = sun_lat_lon.y * DEG - lon0 * DEG;
	vec3 sun = vec3(cos(sl) * sin(sd), sin(sl), cos(sl) * cos(sd));
	float day = smoothstep(-0.05, 0.1, dot(sun, vec3(X, Y, Z)));
	vec3 color = mix(ground, fog_color.rgb, fog * fog_color.a);
	color *= mix(night_shade, 1.0, day) * mix(LIMB_DARK, 1.0, v.z);
	COLOR = vec4(color, inside);
}
