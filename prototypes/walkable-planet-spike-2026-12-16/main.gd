# PROTOTYPE - NOT FOR PRODUCTION
# Question: can a 5 km spherical Mars built from the real MOLA map be walked all the way round at 60 fps?
# Date: 2026-12-16
extends Node3D

const SpikePlanet := preload("res://prototypes/walkable-planet-spike-2026-12-16/planet.gd")
const SpikePlayer := preload("res://prototypes/walkable-planet-spike-2026-12-16/player.gd")
const SOL_SECONDS := 600.0
const SKY_SHADER := """
shader_type sky;
uniform vec3 up_dir = vec3(0.0, 1.0, 0.0);
uniform float in_space = 0.0;
void sky() {
	float e = dot(EYEDIR, up_dir);
	float sun_up = dot(LIGHT0_DIRECTION, up_dir);
	float day = smoothstep(-0.12, 0.25, sun_up);
	vec3 zenith = mix(vec3(0.01, 0.01, 0.02), vec3(0.42, 0.30, 0.22), day);
	vec3 horizon = mix(vec3(0.03, 0.025, 0.03), vec3(0.80, 0.58, 0.40), day);
	vec3 dusk = vec3(0.35, 0.45, 0.65) * smoothstep(0.985, 1.0, dot(EYEDIR, LIGHT0_DIRECTION)) * (1.0 - day * 0.7);
	vec3 col = mix(horizon, zenith, smoothstep(-0.05, 0.6, e)) + dusk;
	col = mix(col, vec3(0.0), in_space);
	col += vec3(1.0, 0.92, 0.8) * 4.0 * smoothstep(0.9996, 0.99985, dot(EYEDIR, LIGHT0_DIRECTION));
	COLOR = col;
}
"""

var planet: SpikePlanet
var player: SpikePlayer
var sun := DirectionalLight3D.new()
var env := Environment.new()
var sky_mat := ShaderMaterial.new()
var hud := Label.new()
var planet_time := 0.0
var time_speed := 1.0
var start_sub_lon := 206.0
var frame_us: Array = []
var measuring := false
var _last_us := 0


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	planet = SpikePlanet.new()
	add_child(planet)
	planet.setup()
	var t1 := Time.get_ticks_msec()
	planet.add_site("home", 47.0, 176.0, 396.0, "crater")
	planet.add_site("polar", 86.0, 0.0, 384.0, "flat")
	planet.add_site("olympus", 18.4, 226.8, 384.0, "flat")
	planet.add_site("valles", -7.0, 290.0, 384.0, "flat")
	planet.add_site("jezero", 18.4, 77.5, 384.0, "flat")
	planet.build_base()
	print("SPIKE startup: mola decode %d ms, base chunks %d ms" % [t1 - t0, Time.get_ticks_msec() - t1])
	for s in planet.sites:
		_beacon(s)
	player = SpikePlayer.new()
	player.planet = planet
	add_child(player)
	planet.camera = player.camera
	var home: Dictionary = planet.sites[0]
	player.place(_site_point(home, 0.0, 150.0), -home["south"])
	sky_mat.shader = Shader.new()
	sky_mat.shader.code = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_density = 0.0004
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 250.0
	sun.light_energy = 1.3
	add_child(sun)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.position = Vector2(12, 10)
	hud.add_theme_color_override("font_color", Color.WHITE)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 4)
	layer.add_child(hud)
	var args := OS.get_cmdline_user_args()
	if "--tour" in args:
		var out := "user://spike"
		for a in args:
			if a.begins_with("--out="):
				out = a.substr(6)
		_tour(out)


func _site_point(s: Dictionary, x: float, z: float) -> Vector3:
	return (s["centre"] * planet.radius + s["east"] * x + s["south"] * z).normalized()


func _beacon(s: Dictionary) -> void:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.5
	cyl.bottom_radius = 1.5
	cyl.height = 80.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.8, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.8, 1.0)
	mat.emission_energy_multiplier = 2.0
	cyl.material = mat
	m.mesh = cyl
	var d: Vector3 = s["centre"]
	add_child(m)
	m.global_position = planet.surface_point(d) + d * 40.0
	m.global_basis = Basis(s["east"], d, s["south"])


func local_hour(lon: float) -> float:
	var sub := start_sub_lon - planet_time / SOL_SECONDS * 360.0
	return fposmod(12.0 + (lon - sub) / 15.0, 24.0)


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	if measuring and _last_us > 0:
		frame_us.append(now - _last_us)
	_last_us = now
	if Input.is_key_pressed(KEY_T):
		planet_time += delta * 40.0
	planet_time += delta * time_speed
	planet.want_collision = not player.flying
	var sub := start_sub_lon - planet_time / SOL_SECONDS * 360.0
	var towards := SpikePlanet.dir_of(0.0, sub)
	sun.look_at_from_position(towards * 10.0, Vector3.ZERO, Vector3.UP)
	var up := player.global_position.normalized()
	var alt: float = player.altitude()
	var space := smoothstep(800.0, 6000.0, alt)
	sky_mat.set_shader_parameter("up_dir", up)
	sky_mat.set_shader_parameter("in_space", space)
	var day := smoothstep(-0.12, 0.25, towards.dot(up))
	env.ambient_light_color = Color(0.06, 0.05, 0.06).lerp(Color(0.55, 0.42, 0.33), day)
	env.ambient_light_energy = 0.35
	env.fog_light_color = Color(0.05, 0.04, 0.05).lerp(Color(0.78, 0.57, 0.40), day)
	env.fog_density = 0.0004 * (1.0 - space)
	var ll := SpikePlanet.lat_lon(up)
	var nearest := ""
	var best := INF
	for s in planet.sites:
		var arc: float = acos(clampf(up.dot(s["centre"]), -1.0, 1.0)) * planet.radius
		if arc < best:
			best = arc
			nearest = s["id"]
	hud.text = "%.2f°%s %.2f°E  alt %.0f m  local %.1f h  nearest %s %.0f m\nfps %d  chunks shown %d cached %d pending %d  rescues %d  %s\nWASD move, Shift sprint, Space jump/up, C down, F fly, T time, click to look" % [
		absf(ll.x), "N" if ll.x >= 0.0 else "S", ll.y, alt, local_hour(ll.y), nearest, best,
		Engine.get_frames_per_second(), planet.stats["shown"], planet.stats["cached"], planet.stats["pending"],
		player.rescues, "FLY" if player.flying else ""]


func _wait_settled(limit_s: float) -> float:
	var t0 := Time.get_ticks_msec()
	var still := 0
	while Time.get_ticks_msec() - t0 < limit_s * 1000.0:
		await get_tree().process_frame
		if planet.pending() == 0 and (player.flying or player.settled):
			still += 1
			if still > 20:
				break
		else:
			still = 0
	return (Time.get_ticks_msec() - t0) / 1000.0


func _measure(seconds: float) -> Dictionary:
	frame_us.clear()
	measuring = true
	_last_us = 0
	var t0 := Time.get_ticks_msec()
	var max_pending := 0
	while Time.get_ticks_msec() - t0 < seconds * 1000.0:
		await get_tree().process_frame
		max_pending = maxi(max_pending, planet.pending())
	measuring = false
	var v: Array = frame_us.duplicate()
	v.sort()
	var sum := 0
	for x in v:
		sum += x
	var n := maxi(v.size(), 1)
	return {"frames": v.size(), "avg_ms": sum / 1000.0 / n, "p99_ms": v[int(n * 0.99) - 1] / 1000.0 if v.size() > 0 else 0.0,
		"max_ms": v[-1] / 1000.0 if v.size() > 0 else 0.0, "max_pending": max_pending}


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _tour(out: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(out)
	var home: Dictionary = planet.sites[0]
	var olympus: Dictionary = planet.sites[2]
	var stations: Array = [
		{"name": "01_home_ground", "kind": "stand", "d": _site_point(home, 0.0, 150.0), "head": -home["south"], "pitch": -0.08},
		{"name": "02_home_walk_over_rim", "kind": "walk", "d": _site_point(home, 0.0, -200.0), "head": -home["south"], "secs": 20.0},
		{"name": "03_polar_site", "kind": "stand", "d": _site_point(planet.sites[1], 0.0, 80.0), "head": Vector3.UP, "pitch": -0.05},
		{"name": "04_far_side_walk", "kind": "walk", "d": SpikePlanet.dir_of(-47.0, 356.0), "head": Vector3.UP, "secs": 10.0},
		{"name": "05_south_pole_walk", "kind": "walk", "d": SpikePlanet.dir_of(-89.7, 10.0), "head": SpikePlanet.dir_of(0.0, 10.0), "secs": 10.0},
		{"name": "06_north_pole_walk", "kind": "walk", "d": SpikePlanet.dir_of(89.7, 90.0), "head": Vector3.UP, "secs": 10.0},
		{"name": "07_olympus_site_walk", "kind": "walk", "d": olympus["centre"], "head": -olympus["south"], "secs": 10.0},
		{"name": "08_tharsis_150m_up", "kind": "view", "from": SpikePlanet.dir_of(12.0, 236.0), "alt": 150.0, "at": SpikePlanet.dir_of(18.65, 226.2)},
		{"name": "09_home_1500m_up", "kind": "view", "from": _site_point(home, 0.0, 600.0), "alt": 1500.0, "at": SpikePlanet.dir_of(60.0, 176.0)},
		{"name": "10_valles_700m_up", "kind": "view", "from": SpikePlanet.dir_of(-16.0, 292.0), "alt": 700.0, "at": SpikePlanet.dir_of(-8.0, 290.0)},
		{"name": "11_whole_planet", "kind": "view", "from": SpikePlanet.dir_of(15.0, 250.0), "alt": 9000.0, "at": Vector3.ZERO, "hour": 15.5},
		{"name": "13_walk_out_of_home_120s", "kind": "walk", "d": _site_point(home, 0.0, 0.0), "head": -home["south"], "secs": 120.0, "pitch": -0.12},
		{"name": "12_hop_home_to_olympus", "kind": "fly", "a": home["centre"], "b": olympus["centre"], "alt": 300.0, "secs": 12.0},
	]
	var lines: Array = ["station | settle s | frames | avg ms | p99 ms | max ms | max pending | shown | walk"]
	await get_tree().create_timer(1.0).timeout
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.substr(7)
	for st in stations:
		if only != "" and not str(st["name"]).begins_with(only):
			continue
		var walk_note := ""
		player.auto_walk = false
		time_speed = 0.0
		var key_dir: Vector3 = st.get("d", st.get("from", st.get("a", Vector3.UP)))
		var lon: float = SpikePlanet.lat_lon(key_dir).y
		planet_time = (start_sub_lon - (lon - (float(st.get("hour", 10.5)) - 12.0) * 15.0)) / 360.0 * SOL_SECONDS
		match st["kind"]:
			"stand", "walk":
				player.flying = false
				player.pitch = st.get("pitch", -0.05)
				player.place(st["d"], st["head"])
			"view":
				var p: Vector3 = st["from"]
				var target: Vector3 = st["at"]
				if target != Vector3.ZERO:
					target = planet.surface_point(target)
				player.place_free(planet.surface_point(p) + p * float(st["alt"]), target)
			"fly":
				player.place_free(planet.surface_point(st["a"]) + st["a"] * float(st["alt"]), planet.surface_point(st["b"]))
		var settle: float = await _wait_settled(25.0)
		var m: Dictionary
		if st["kind"] == "walk":
			var start := player.global_position
			var r0 := player.rescues
			player.auto_walk = true
			m = await _measure(float(st["secs"]))
			player.auto_walk = false
			var arc := acos(clampf(start.normalized().dot(player.global_position.normalized()), -1.0, 1.0)) * planet.radius
			walk_note = "%.0f m in %.0f s, rescues %d, alt %.2f" % [arc, st["secs"], player.rescues - r0, player.altitude()]
		elif st["kind"] == "fly":
			var a: Vector3 = st["a"]
			var b: Vector3 = st["b"]
			var tween_t := [0.0]
			var fly_secs: float = st["secs"]
			var mover := func(dt: float) -> void: pass
			frame_us.clear()
			measuring = true
			_last_us = 0
			var t0 := Time.get_ticks_msec()
			var max_pending := 0
			planet.stats["lod_max_ms"] = 0.0
			while true:
				var k := (Time.get_ticks_msec() - t0) / 1000.0 / fly_secs
				if k >= 1.0:
					break
				var d := a.slerp(b, k)
				player.place_free(planet.surface_point(d) + d * float(st["alt"]), planet.surface_point(a.slerp(b, minf(k + 0.05, 1.0))))
				await get_tree().process_frame
				max_pending = maxi(max_pending, planet.pending())
			measuring = false
			var v: Array = frame_us.duplicate()
			v.sort()
			var sum := 0
			for x in v:
				sum += x
			m = {"frames": v.size(), "avg_ms": sum / 1000.0 / maxi(v.size(), 1), "p99_ms": v[int(v.size() * 0.99) - 1] / 1000.0,
				"max_ms": v[-1] / 1000.0, "max_pending": max_pending}
			walk_note = "great-circle %.0f m in %.0f s, LOD bookkeeping max %.1f ms" % [acos(a.dot(b)) * planet.radius, fly_secs, planet.stats["lod_max_ms"]]
		else:
			m = await _measure(3.0)
		print("SKYDIAG space=%s up=%s fog=%.5f" % [sky_mat.get_shader_parameter("in_space"), sky_mat.get_shader_parameter("up_dir"), env.fog_density])
		await _shot("%s/%s.png" % [out, st["name"]])
		var line := "%s | %.1f | %d | %.2f | %.2f | %.2f | %d | %d | %s" % [st["name"], settle, m["frames"], m["avg_ms"],
			m["p99_ms"], m["max_ms"], m["max_pending"], planet.stats["shown"], walk_note]
		print("SPIKE ", line)
		lines.append(line)
	lines.append("chunks built %d, average build %.1f ms (worker thread)" % [planet.stats["built"],
		planet.stats["build_ms"] / maxi(planet.stats["built"], 1)])
	lines.append("GPU: %s / %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	var f := FileAccess.open(out + "/results.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("SPIKE done")
	get_tree().quit()
