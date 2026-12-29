extends Node

## Per-Zone Dynamic Biome Atmosphere, Wind Engine & Transition Curtain Autoload.
## Reads data-driven BiomeAtmosphereProfile (.tres) resources, drives global wind/wetness/tint
## shader parameters every frame with organic gusts, applies WorldEnvironment + DirectionalLight3D
## mood smoothly, scales Dual-Tier VFX via PlatformGraphics, and renders themed zone transitions.

signal atmosphere_applied(zone_id: String, preset_name: String)

var active_profile: BiomeAtmosphereProfile = null
var current_wind_dir: Vector2 = Vector2(1.0, 0.25)
var current_wind_strength: float = 0.20
var current_biome_tint: Vector3 = Vector3(1.0, 0.96, 0.90)
var current_wetness: float = 0.0

var _time_accum: float = 0.0
var _active_zone_root: Node = null
var _env_tween: Tween = null
var _curtain_layer: CanvasLayer = null
var _curtain_rect: ColorRect = null
var _curtain_label: Label = null
var _curtain_tween: Tween = null
var _profile_cache: Dictionary = {}
var _lut_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_transition_curtain()
	_push_shader_globals()
	var pg: Node = get_node_or_null("/root/PlatformGraphics")
	if pg != null and pg.has_signal("graphics_tier_changed"):
		pg.connect("graphics_tier_changed", _on_graphics_tier_changed)


func _setup_transition_curtain() -> void:
	_curtain_layer = CanvasLayer.new()
	_curtain_layer.name = "BiomeTransitionLayer"
	_curtain_layer.layer = 90
	add_child(_curtain_layer)

	_curtain_rect = ColorRect.new()
	_curtain_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain_rect.color = Color(0.08, 0.06, 0.05, 0.0)
	_curtain_rect.visible = false
	_curtain_layer.add_child(_curtain_rect)

	_curtain_label = Label.new()
	_curtain_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_curtain_label.offset_left = -260.0
	_curtain_label.offset_right = 260.0
	_curtain_label.offset_top = -24.0
	_curtain_label.offset_bottom = 24.0
	_curtain_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_curtain_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_curtain_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain_label.add_theme_font_size_override("font_size", 22)
	_curtain_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72, 1.0))
	_curtain_rect.add_child(_curtain_label)


func load_profile(profile_path: String) -> BiomeAtmosphereProfile:
	if profile_path.is_empty():
		return null
	if _profile_cache.has(profile_path):
		return _profile_cache[profile_path] as BiomeAtmosphereProfile
	if not ResourceLoader.exists(profile_path):
		return null
	var res: Resource = load(profile_path)
	if res is BiomeAtmosphereProfile:
		_profile_cache[profile_path] = res
		return res as BiomeAtmosphereProfile
	return null


func apply_zone_atmosphere(profile: BiomeAtmosphereProfile, zone_root: Node, animate: bool = true) -> void:
	if profile == null:
		return
	active_profile = profile
	_active_zone_root = zone_root

	current_wind_dir = profile.wind_direction.normalized() if profile.wind_direction.length() > 0.001 else Vector2(1.0, 0.0)
	current_wind_strength = profile.wind_strength
	current_biome_tint = Vector3(profile.color_tint.r, profile.color_tint.g, profile.color_tint.b)
	current_wetness = clampf(profile.biome_wetness, 0.0, 1.0)
	_push_shader_globals()

	if zone_root != null and is_instance_valid(zone_root):
		_apply_environment_and_sun(profile, zone_root, animate)
		_apply_god_rays(profile, zone_root)
		_apply_particle_scaling(zone_root)

	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_ambience_track"):
		am.call("set_ambience_track", profile.ambience_bus_track)

	atmosphere_applied.emit(profile.zone_id, profile.preset_name)


func play_transition_flash(profile: BiomeAtmosphereProfile, zone_display_name: String = "") -> void:
	if profile == null or _curtain_rect == null:
		return
	if DisplayServer.get_name() == "headless":
		return
	if _curtain_tween != null and _curtain_tween.is_valid():
		_curtain_tween.kill()

	var tint: Color = profile.transition_tint
	var style: String = profile.transition_style
	var accent: Color = Color(0.95, 0.88, 0.72, 1.0)
	match style:
		"neon_shutter":
			accent = Color(0.14, 1.0, 0.90, 1.0)
		"leaf_gust":
			accent = Color(0.55, 0.96, 0.65, 1.0)
		"void_ripple":
			accent = Color(0.84, 0.44, 1.0, 1.0)
		"steam_curtain":
			accent = Color(0.45, 0.90, 0.84, 1.0)
		"alpine_mist":
			accent = Color(0.98, 0.80, 0.60, 1.0)
		"forge_embers":
			accent = Color(1.0, 0.44, 0.22, 1.0)
		"singularity_tear":
			accent = Color(0.92, 0.34, 1.0, 1.0)

	_curtain_label.text = zone_display_name.to_upper()
	_curtain_label.add_theme_color_override("font_color", accent)
	_curtain_rect.color = Color(tint.r, tint.g, tint.b, 0.82)
	_curtain_label.modulate.a = 1.0
	_curtain_rect.visible = true

	var fade_dur: float = 0.55
	if style == "neon_shutter":
		fade_dur = 0.42
	elif style == "void_ripple" or style == "singularity_tear":
		fade_dur = 0.68

	_curtain_tween = create_tween()
	_curtain_tween.set_ignore_time_scale(true)
	_curtain_tween.tween_interval(0.12)
	_curtain_tween.tween_property(_curtain_rect, "color:a", 0.0, fade_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_curtain_tween.parallel().tween_property(_curtain_label, "modulate:a", 0.0, fade_dur * 0.85)
	_curtain_tween.tween_callback(func() -> void:
		_curtain_rect.visible = false
	)


func _apply_environment_and_sun(profile: BiomeAtmosphereProfile, zone_root: Node, animate: bool) -> void:
	var we: WorldEnvironment = _find_node_of_type(zone_root, "WorldEnvironment") as WorldEnvironment
	if we == null:
		we = WorldEnvironment.new()
		we.name = "WorldEnvironment"
		we.environment = Environment.new()
		zone_root.add_child(we)
	if we.environment == null:
		we.environment = Environment.new()
	var env: Environment = we.environment

	# Sky: Real-Time Cosmic Singularity Vortex Sky for Pusat Frontal, ProceduralSkyMaterial for all other zones
	var sky: Sky = Sky.new()
	if profile.preset_name == "cosmic_singularity" and ResourceLoader.exists("res://assets/shaders/biome/cosmic_vortex_sky.gdshader"):
		var vortex_mat: ShaderMaterial = ShaderMaterial.new()
		vortex_mat.shader = load("res://assets/shaders/biome/cosmic_vortex_sky.gdshader") as Shader
		sky.sky_material = vortex_mat
	else:
		var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = profile.sky_top_color
		sky_mat.sky_horizon_color = profile.sky_horizon_color
		sky_mat.ground_horizon_color = profile.sky_horizon_color.lerp(profile.sky_ground_color, 0.55)
		sky_mat.ground_bottom_color = profile.sky_ground_color
		sky_mat.sky_curve = 0.28
		sky_mat.ground_curve = 0.25
		sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = profile.ambient_light_color
	env.ambient_light_energy = profile.ambient_light_energy

	env.fog_enabled = profile.fog_enabled
	env.fog_light_color = profile.fog_light_color
	env.fog_density = profile.fog_density
	env.fog_aerial_perspective = profile.fog_aerial_perspective

	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = profile.volumetric_fog_density
	env.volumetric_fog_albedo = profile.volumetric_fog_albedo
	env.volumetric_fog_emission = profile.volumetric_fog_emission
	env.volumetric_fog_anisotropy = profile.volumetric_fog_anisotropy

	env.glow_enabled = true
	env.glow_intensity = profile.glow_intensity
	env.glow_bloom = profile.glow_bloom
	env.glow_hdr_threshold = profile.glow_hdr_threshold

	env.adjustment_enabled = true
	env.adjustment_brightness = profile.adjustment_brightness
	env.adjustment_contrast = profile.adjustment_contrast
	env.adjustment_saturation = profile.adjustment_saturation
	env.adjustment_color_correction = _get_tint_lut(profile.color_tint)

	# Refresh PlatformGraphics baseline metadata so PC <-> Mobile switching scales accurately from this biome!
	we.set_meta("base_ambient_energy", profile.ambient_light_energy)
	we.set_meta("base_fog_density", profile.fog_density)
	we.set_meta("base_vol_fog_density", profile.volumetric_fog_density)
	we.set_meta("base_glow_intensity", profile.glow_intensity)
	we.set_meta("base_glow_bloom", profile.glow_bloom)

	# Update Key Directional Sun Light
	var sun: DirectionalLight3D = _find_node_of_type(zone_root, "DirectionalLight3D") as DirectionalLight3D
	if sun != null:
		sun.light_color = profile.sun_color
		sun.light_energy = profile.sun_energy
		sun.rotation_degrees = profile.sun_rotation_deg

	# Let PlatformGraphics enforce PC Ultra/High vs Mobile Balanced/Lite constraints on top of the biome profile
	var pg: Node = get_node_or_null("/root/PlatformGraphics")
	if pg != null and pg.has_method("apply_to_scene_root"):
		pg.call("apply_to_scene_root", zone_root)

	# Smooth exposure & fog entrance settle on non-headless runs
	if animate and DisplayServer.get_name() != "headless":
		if _env_tween != null and _env_tween.is_valid():
			_env_tween.kill()
		var target_exp: float = env.tonemap_exposure
		env.tonemap_exposure = maxf(0.72, target_exp * 0.85)
		_env_tween = create_tween()
		_env_tween.set_ignore_time_scale(true)
		_env_tween.tween_property(env, "tonemap_exposure", target_exp, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _get_tint_lut(tint: Color) -> GradientTexture1D:
	var key: String = tint.to_html(false)
	if _lut_cache.has(key):
		return _lut_cache[key] as GradientTexture1D
	var soft_hi: Color = Color.WHITE.lerp(tint, 0.32)
	var soft_mid: Color = Color(0.5, 0.5, 0.5).lerp(tint * 0.52, 0.22)
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 1.0), soft_mid, soft_hi])
	var tex: GradientTexture1D = GradientTexture1D.new()
	tex.gradient = grad
	tex.width = 64
	_lut_cache[key] = tex
	return tex


func _apply_god_rays(profile: BiomeAtmosphereProfile, zone_root: Node) -> void:
	var is_mobile: bool = false
	var pg: Node = get_node_or_null("/root/PlatformGraphics")
	if pg != null and pg.has_method("is_mobile_graphics_tier"):
		is_mobile = bool(pg.call("is_mobile_graphics_tier"))
	_apply_god_rays_recursive(zone_root, profile, is_mobile)


func _apply_god_rays_recursive(node: Node, profile: BiomeAtmosphereProfile, is_mobile: bool) -> void:
	if node is MeshInstance3D and node.is_in_group("god_ray_shaft"):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.material_override is ShaderMaterial:
			var sm: ShaderMaterial = mi.material_override as ShaderMaterial
			sm.set_shader_parameter("ray_color", profile.god_ray_color)
			var op: float = profile.god_ray_opacity * (0.78 if is_mobile else 1.0)
			sm.set_shader_parameter("opacity", op)
	for child: Node in node.get_children():
		_apply_god_rays_recursive(child, profile, is_mobile)


func _apply_particle_scaling(zone_root: Node) -> void:
	var ratio: float = get_particle_tier_ratio()
	_scale_particles_recursive(zone_root, ratio)


func get_particle_tier_ratio() -> float:
	var pg: Node = get_node_or_null("/root/PlatformGraphics")
	if pg == null:
		return 1.0
	var tier: int = int(pg.get("active_tier"))
	match tier:
		0: # PC_ULTRA
			return 1.0
		1: # PC_HIGH
			return 0.75
		2: # MOBILE_BALANCED
			return 0.35
		_: # MOBILE_LITE
			return 0.20


func _scale_particles_recursive(node: Node, ratio: float) -> void:
	if node is GPUParticles3D:
		var p: GPUParticles3D = node as GPUParticles3D
		if not p.has_meta("base_amount_ratio"):
			p.set_meta("base_amount_ratio", p.amount_ratio)
		var base_r: float = float(p.get_meta("base_amount_ratio", 1.0))
		p.amount_ratio = clampf(base_r * ratio, 0.10, 1.0)
	for child: Node in node.get_children():
		_scale_particles_recursive(child, ratio)


func _on_graphics_tier_changed(_tier: int, _label: String) -> void:
	if active_profile != null and _active_zone_root != null and is_instance_valid(_active_zone_root):
		_apply_god_rays(active_profile, _active_zone_root)
		_apply_particle_scaling(_active_zone_root)


func _push_shader_globals() -> void:
	RenderingServer.global_shader_parameter_set("global_wind_dir", current_wind_dir)
	RenderingServer.global_shader_parameter_set("global_wind_strength", current_wind_strength)
	RenderingServer.global_shader_parameter_set("biome_tint_color", current_biome_tint)
	RenderingServer.global_shader_parameter_set("biome_wetness", current_wetness)


func _process(delta: float) -> void:
	if active_profile == null:
		return
	_time_accum += delta
	var freq: float = maxf(0.1, active_profile.wind_gust_frequency)
	var amp: float = active_profile.wind_gust_amplitude
	# Multi-octave organic gust (primary wave + harmonic swell + slow lull)
	var gust: float = (
		sin(_time_accum * freq * TAU * 0.25) * 0.58
		+ sin(_time_accum * freq * 2.37 + 1.3) * 0.28
		+ cos(_time_accum * freq * 0.61 + 2.5) * 0.14
	)
	current_wind_strength = maxf(0.0, active_profile.wind_strength + gust * amp)
	RenderingServer.global_shader_parameter_set("global_wind_strength", current_wind_strength)


func _find_node_of_type(root: Node, type_name: String) -> Node:
	if root.get_class() == type_name:
		return root
	for child: Node in root.get_children():
		var found: Node = _find_node_of_type(child, type_name)
		if found != null:
			return found
	return null
