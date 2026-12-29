class_name BiomeAtmosphereProfile
extends Resource

## Data-driven per-zone atmosphere, lighting, fog, wind, color-grading, and VFX profile.
## Stored as .tres resources under res://world/atmosphere/profiles/.

@export var zone_id: String = "bengkel_hinel"
@export var preset_name: String = "warm_atelier"

@export_group("Sky & Ambient")
@export var sky_top_color: Color = Color(0.14, 0.16, 0.14, 1.0)
@export var sky_horizon_color: Color = Color(0.55, 0.45, 0.30, 1.0)
@export var sky_ground_color: Color = Color(0.08, 0.06, 0.05, 1.0)
@export var ambient_light_color: Color = Color(0.38, 0.29, 0.22, 1.0)
@export_range(0.0, 3.0, 0.05) var ambient_light_energy: float = 0.58

@export_group("Key Sun Light")
@export var sun_color: Color = Color(1.0, 0.85, 0.58, 1.0)
@export_range(0.0, 4.0, 0.05) var sun_energy: float = 0.85
@export var sun_rotation_deg: Vector3 = Vector3(-38.0, -48.0, 0.0)

@export_group("Fog & Volumetric Fog")
@export var fog_enabled: bool = true
@export var fog_light_color: Color = Color(0.24, 0.19, 0.14, 1.0)
@export_range(0.0, 0.15, 0.001) var fog_density: float = 0.011
@export_range(0.0, 1.0, 0.05) var fog_aerial_perspective: float = 0.25
@export_range(0.0, 0.12, 0.001) var volumetric_fog_density: float = 0.018
@export var volumetric_fog_albedo: Color = Color(0.56, 0.46, 0.34, 1.0)
@export var volumetric_fog_emission: Color = Color(0.10, 0.08, 0.05, 1.0)
@export_range(-0.9, 0.9, 0.05) var volumetric_fog_anisotropy: float = 0.40

@export_group("Glow & Color Grading")
@export_range(0.0, 3.0, 0.05) var glow_intensity: float = 0.62
@export_range(0.0, 1.0, 0.02) var glow_bloom: float = 0.24
@export_range(0.2, 2.5, 0.05) var glow_hdr_threshold: float = 1.04
@export_range(0.5, 1.6, 0.02) var adjustment_brightness: float = 1.02
@export_range(0.5, 1.6, 0.02) var adjustment_contrast: float = 1.06
@export_range(0.5, 1.6, 0.02) var adjustment_saturation: float = 1.08
@export var color_tint: Color = Color(1.0, 0.95, 0.88, 1.0)

@export_group("Wind & Surface Wetness")
@export var wind_direction: Vector2 = Vector2(0.85, 0.35)
@export_range(0.0, 3.0, 0.05) var wind_strength: float = 0.20
@export_range(0.1, 4.0, 0.05) var wind_gust_frequency: float = 0.55
@export_range(0.0, 1.5, 0.05) var wind_gust_amplitude: float = 0.08
@export_range(0.0, 1.0, 0.05) var biome_wetness: float = 0.0

@export_group("God-Rays & Biome VFX")
@export var god_ray_color: Color = Color(1.0, 0.89, 0.60, 1.0)
@export_range(0.0, 1.0, 0.02) var god_ray_opacity: float = 0.34
@export var god_ray_angle: Vector3 = Vector3(18.0, 0.0, -34.0)
@export var particle_preset_id: String = "warm_atelier"

@export_group("Audio & Zone Transition")
@export var ambience_bus_track: String = "atelier_warm"
@export var transition_tint: Color = Color(0.16, 0.11, 0.06, 1.0)
@export var transition_style: String = "warm_fade"
