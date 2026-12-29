extends Node

## Dual-Tier Cross-Platform Graphics & Runtime Scaling Autoload for HINEL.
## Single Codebase, Dual-Tier architecture (PC GPU Forward+ vs Mobile/Lite):
## - Detects native platform via Godot Feature Tags (mobile/android/ios/web/pc)
## - Provides manual tier selector (Auto, PC Ultra, PC High, Mobile Balanced, Mobile Lite)
##   plus "Simulate Mobile Mode" toggle for testing Mobile UX/graphics on PC
## - Updates global shader parameter `is_mobile_tier`, WorldEnvironment, Camera DoF,
##   shadow atlas, GPUParticles3D amount_ratio/collision, clutter LOD, and viewport scaling.

signal graphics_tier_changed(tier: int, tier_label: String)
signal mobile_mode_changed(is_mobile: bool)

enum Tier {
	PC_ULTRA = 0,
	PC_HIGH = 1,
	MOBILE_BALANCED = 2,
	MOBILE_LITE = 3,
}

const MODE_KEYS: Array[String] = ["auto", "pc_ultra", "pc_high", "mobile_balanced", "mobile_lite"]
const MODE_LABELS: Dictionary = {
	"auto": "Auto",
	"pc_ultra": "PC Ultra (GPU)",
	"pc_high": "PC High",
	"mobile_balanced": "Mobile Balanced",
	"mobile_lite": "Mobile Lite",
}
const TIER_LABELS: Dictionary = {
	Tier.PC_ULTRA: "PC Ultra (GPU)",
	Tier.PC_HIGH: "PC High",
	Tier.MOBILE_BALANCED: "Mobile Balanced",
	Tier.MOBILE_LITE: "Mobile Lite",
}
const SETTINGS_PATH: String = "user://graphics_settings.json"

var selected_mode: String = "auto"
var simulate_mobile_mode: bool = false
var active_tier: int = Tier.PC_HIGH
var current_is_mobile_shader: bool = false

var _dof_attributes: CameraAttributesPractical = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	_recompute_and_apply(false)


func detect_native_mobile() -> bool:
	return (
		OS.has_feature("mobile")
		or OS.has_feature("android")
		or OS.has_feature("ios")
		or OS.has_feature("web")
	)


func is_mobile_ui_mode() -> bool:
	return simulate_mobile_mode or detect_native_mobile()


func is_mobile_graphics_tier() -> bool:
	return active_tier == Tier.MOBILE_BALANCED or active_tier == Tier.MOBILE_LITE


func get_platform_tag() -> String:
	return "mobile" if is_mobile_ui_mode() else "pc"


func get_active_tier_label() -> String:
	return str(TIER_LABELS.get(active_tier, "PC High"))


func get_procedural_texture_size() -> int:
	match active_tier:
		Tier.PC_ULTRA:
			return 1024
		Tier.PC_HIGH:
			return 512
		Tier.MOBILE_BALANCED:
			return 256
		_:
			return 128


func get_resolution_scale() -> float:
	match active_tier:
		Tier.PC_ULTRA, Tier.PC_HIGH:
			return 1.0
		Tier.MOBILE_BALANCED:
			return 0.85
		_:
			return 0.75


func set_graphics_mode(mode_key: String, persist: bool = true) -> void:
	var norm: String = mode_key.strip_edges().to_lower()
	if not MODE_KEYS.has(norm):
		norm = "auto"
	selected_mode = norm
	_recompute_and_apply(true)
	if persist:
		_save_settings()


func set_simulate_mobile_mode(enabled: bool, persist: bool = true) -> void:
	if simulate_mobile_mode == enabled:
		return
	simulate_mobile_mode = enabled
	_recompute_and_apply(true)
	mobile_mode_changed.emit(is_mobile_ui_mode())
	if persist:
		_save_settings()


func _resolve_tier() -> int:
	match selected_mode:
		"pc_ultra":
			return Tier.PC_ULTRA
		"pc_high":
			return Tier.PC_HIGH
		"mobile_balanced":
			return Tier.MOBILE_BALANCED
		"mobile_lite":
			return Tier.MOBILE_LITE
		_:
			if is_mobile_ui_mode():
				return Tier.MOBILE_BALANCED
			return Tier.PC_HIGH


func _recompute_and_apply(emit_signals: bool) -> void:
	active_tier = _resolve_tier()
	_apply_global_rendering()
	if is_inside_tree() and get_tree().current_scene != null:
		apply_to_scene_root(get_tree().current_scene)
	if emit_signals:
		graphics_tier_changed.emit(active_tier, get_active_tier_label())


func _apply_global_rendering() -> void:
	var mobile_shader: bool = is_mobile_graphics_tier()
	current_is_mobile_shader = mobile_shader
	RenderingServer.global_shader_parameter_set("is_mobile_tier", mobile_shader)

	var is_headless: bool = DisplayServer.get_name() == "headless"
	var vp: Viewport = get_viewport() if is_inside_tree() else null

	match active_tier:
		Tier.PC_ULTRA:
			Engine.max_fps = 0
			if not is_headless:
				RenderingServer.directional_shadow_atlas_set_size(4096, true)
				RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
			if vp != null:
				vp.scaling_3d_scale = 1.0
				vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
				vp.msaa_3d = Viewport.MSAA_4X
				vp.use_taa = not is_headless
				vp.positional_shadow_atlas_size = 4096
		Tier.PC_HIGH:
			Engine.max_fps = 0
			if not is_headless:
				RenderingServer.directional_shadow_atlas_set_size(2048, true)
				RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
			if vp != null:
				vp.scaling_3d_scale = 1.0
				vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
				vp.msaa_3d = Viewport.MSAA_2X
				vp.use_taa = false
				vp.positional_shadow_atlas_size = 2048
		Tier.MOBILE_BALANCED:
			Engine.max_fps = 60
			if not is_headless:
				RenderingServer.directional_shadow_atlas_set_size(1024, true)
				RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			if vp != null:
				vp.scaling_3d_scale = 0.85
				vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if is_headless else Viewport.SCALING_3D_MODE_FSR
				vp.msaa_3d = Viewport.MSAA_2X
				vp.use_taa = false
				vp.positional_shadow_atlas_size = 1024
		Tier.MOBILE_LITE:
			Engine.max_fps = 30
			if not is_headless:
				RenderingServer.directional_shadow_atlas_set_size(1024, true)
				RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			if vp != null:
				vp.scaling_3d_scale = 0.75
				vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.use_taa = false
				vp.positional_shadow_atlas_size = 1024


func apply_to_scene_root(root: Node) -> void:
	if root == null or not is_instance_valid(root):
		return
	_apply_recursive(root)


func _apply_recursive(node: Node) -> void:
	if node is WorldEnvironment:
		_apply_world_environment(node as WorldEnvironment)
	elif node is Camera3D:
		_apply_camera(node as Camera3D)
	elif node is OmniLight3D:
		_apply_omni_light(node as OmniLight3D)
	elif node is DirectionalLight3D:
		_apply_directional_light(node as DirectionalLight3D)
	elif node is GPUParticles3D:
		_apply_particles(node as GPUParticles3D)
	elif node is MeshInstance3D:
		_apply_clutter_lod(node as MeshInstance3D)

	for child: Node in node.get_children():
		_apply_recursive(child)


func _apply_world_environment(we: WorldEnvironment) -> void:
	if we.environment == null:
		return
	var env: Environment = we.environment
	# Snapshot baseline zone values once so switching PC <-> Mobile never drifts
	if not we.has_meta("base_ambient_energy"):
		we.set_meta("base_ambient_energy", env.ambient_light_energy)
		we.set_meta("base_fog_density", env.fog_density)
		we.set_meta("base_vol_fog_density", env.volumetric_fog_density)
		we.set_meta("base_glow_intensity", env.glow_intensity)
		we.set_meta("base_glow_bloom", env.glow_bloom)

	var base_amb: float = float(we.get_meta("base_ambient_energy", 0.65))
	var base_fog: float = float(we.get_meta("base_fog_density", 0.012))
	var base_vol: float = float(we.get_meta("base_vol_fog_density", 0.018))
	var base_glow: float = float(we.get_meta("base_glow_intensity", 0.58))
	var base_bloom: float = float(we.get_meta("base_glow_bloom", 0.25))

	var is_headless: bool = DisplayServer.get_name() == "headless"

	match active_tier:
		Tier.PC_ULTRA:
			env.tonemap_mode = Environment.TONE_MAPPER_AGX
			env.sdfgi_enabled = not is_headless
			env.ssr_enabled = not is_headless
			env.ssao_enabled = true
			env.ssil_enabled = true
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = base_vol
			env.fog_enabled = true
			env.fog_density = base_fog
			env.ambient_light_energy = base_amb
			env.glow_enabled = true
			env.glow_intensity = base_glow
			env.glow_bloom = base_bloom
		Tier.PC_HIGH:
			env.tonemap_mode = Environment.TONE_MAPPER_AGX
			env.sdfgi_enabled = false
			env.ssr_enabled = false
			env.ssao_enabled = true
			env.ssil_enabled = true
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = base_vol
			env.fog_enabled = true
			env.fog_density = base_fog
			env.ambient_light_energy = base_amb
			env.glow_enabled = true
			env.glow_intensity = base_glow
			env.glow_bloom = base_bloom
		Tier.MOBILE_BALANCED:
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.sdfgi_enabled = false
			env.ssr_enabled = false
			env.ssao_enabled = false
			env.ssil_enabled = false
			env.volumetric_fog_enabled = false
			env.fog_enabled = true
			env.fog_density = maxf(0.012, base_vol * 0.85)
			# Compensate ambient light when GI/SSIL are off so rooms remain warmly readable
			env.ambient_light_energy = base_amb * 1.42
			env.glow_enabled = true
			env.glow_intensity = base_glow * 0.65
			env.glow_bloom = 0.12
		Tier.MOBILE_LITE:
			env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			env.sdfgi_enabled = false
			env.ssr_enabled = false
			env.ssao_enabled = false
			env.ssil_enabled = false
			env.volumetric_fog_enabled = false
			env.fog_enabled = true
			env.fog_density = maxf(0.014, base_vol * 0.95)
			env.ambient_light_energy = base_amb * 1.55
			env.glow_enabled = false


func _apply_camera(cam: Camera3D) -> void:
	if active_tier == Tier.PC_ULTRA and DisplayServer.get_name() != "headless":
		if _dof_attributes == null:
			_dof_attributes = CameraAttributesPractical.new()
			_dof_attributes.dof_blur_far_enabled = true
			_dof_attributes.dof_blur_far_distance = 22.0
			_dof_attributes.dof_blur_far_transition = 14.0
			_dof_attributes.dof_blur_amount = 0.055
			_dof_attributes.dof_blur_near_enabled = false
		cam.attributes = _dof_attributes
	else:
		if cam.attributes == _dof_attributes:
			cam.attributes = null


func _apply_omni_light(light: OmniLight3D) -> void:
	if not light.has_meta("base_shadow_enabled"):
		light.set_meta("base_shadow_enabled", light.shadow_enabled)
	var base_shadow: bool = bool(light.get_meta("base_shadow_enabled", false))
	light.shadow_enabled = base_shadow and not is_mobile_graphics_tier()


func _apply_directional_light(light: DirectionalLight3D) -> void:
	if not light.has_meta("base_shadow_enabled"):
		light.set_meta("base_shadow_enabled", light.shadow_enabled)
	var base_shadow: bool = bool(light.get_meta("base_shadow_enabled", true))
	# Keep 1 key directional shadow on PC & Mobile Balanced; optionally simplify on Mobile Lite
	light.shadow_enabled = base_shadow
	if is_mobile_graphics_tier():
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	else:
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS


func _apply_particles(p: GPUParticles3D) -> void:
	if not p.has_meta("base_amount_ratio"):
		p.set_meta("base_amount_ratio", p.amount_ratio)
	var base_ratio: float = float(p.get_meta("base_amount_ratio", 1.0))

	match active_tier:
		Tier.PC_ULTRA:
			p.amount_ratio = base_ratio
		Tier.PC_HIGH:
			p.amount_ratio = clampf(base_ratio * 0.85, 0.1, 1.0)
		Tier.MOBILE_BALANCED:
			p.amount_ratio = clampf(base_ratio * 0.30, 0.1, 1.0)
		Tier.MOBILE_LITE:
			p.amount_ratio = clampf(base_ratio * 0.25, 0.1, 1.0)

	if p.process_material is ParticleProcessMaterial:
		var pm: ParticleProcessMaterial = p.process_material as ParticleProcessMaterial
		if not p.has_meta("base_collision_mode"):
			p.set_meta("base_collision_mode", pm.collision_mode)
		if is_mobile_graphics_tier():
			pm.collision_mode = ParticleProcessMaterial.COLLISION_DISABLED
		else:
			pm.collision_mode = int(p.get_meta("base_collision_mode", ParticleProcessMaterial.COLLISION_DISABLED)) as ParticleProcessMaterial.CollisionMode


func _apply_clutter_lod(mi: MeshInstance3D) -> void:
	if not mi.is_in_group("clutter_lod"):
		return
	match active_tier:
		Tier.PC_ULTRA, Tier.PC_HIGH:
			mi.visibility_range_end = 0.0
			mi.visibility_range_end_margin = 0.0
		Tier.MOBILE_BALANCED:
			mi.visibility_range_end = 20.0
			mi.visibility_range_end_margin = 2.0
		Tier.MOBILE_LITE:
			mi.visibility_range_end = 14.5
			mi.visibility_range_end_margin = 1.5


func _save_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	var payload: Dictionary = {
		"selected_mode": selected_mode,
		"simulate_mobile_mode": simulate_mobile_mode,
	}
	f.store_string(JSON.stringify(payload, "  "))
	f.close()


func _load_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var d: Dictionary = raw as Dictionary
	var m: String = str(d.get("selected_mode", "auto"))
	if MODE_KEYS.has(m):
		selected_mode = m
	simulate_mobile_mode = bool(d.get("simulate_mobile_mode", false))
