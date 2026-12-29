class_name AttackTelegraph
extends Node3D

## Color-coded 3D ground telegraph for Negative Frontal attacks.
## Amber = Seen pattern; Teal = Unseen pattern. Detonates after windup and may spawn a Data Shard.

signal detonated(world_pos: Vector3, hit_player: bool, spawn_shard: bool)

var radius: float = 1.85
var windup_sec: float = 1.15
var damage: int = 8
var is_seen: bool = true
var spawn_shard_on_end: bool = true
var player_ref: PlayerHinel = null

var _elapsed: float = 0.0
var _inner_disc: MeshInstance3D = null
var _outer_ring: MeshInstance3D = null


func _ready() -> void:
	var col: Color = Color(1.0, 0.78, 0.25) if is_seen else Color(0.25, 0.88, 0.76)

	_outer_ring = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = maxf(0.1, radius - 0.12)
	torus.outer_radius = radius
	_outer_ring.mesh = torus
	_outer_ring.position = Vector3(0.0, 0.08, 0.0)
	var omat: StandardMaterial3D = StandardMaterial3D.new()
	omat.albedo_color = col
	omat.emission_enabled = true
	omat.emission = col
	omat.emission_energy_multiplier = 2.0
	_outer_ring.material_override = omat
	add_child(_outer_ring)

	_inner_disc = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.04
	_inner_disc.mesh = cyl
	_inner_disc.position = Vector3(0.0, 0.04, 0.0)
	_inner_disc.scale = Vector3(0.05, 1.0, 0.05)
	var imat: StandardMaterial3D = StandardMaterial3D.new()
	imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	imat.albedo_color = Color(col.r, col.g, col.b, 0.34)
	imat.emission_enabled = true
	imat.emission = col
	imat.emission_energy_multiplier = 1.4
	_inner_disc.material_override = imat
	add_child(_inner_disc)


func _process(delta: float) -> void:
	_elapsed += delta
	var ratio: float = clampf(_elapsed / maxf(0.05, windup_sec), 0.0, 1.0)
	if _inner_disc:
		_inner_disc.scale = Vector3(maxf(0.05, ratio), 1.0, maxf(0.05, ratio))

	if _elapsed >= windup_sec:
		var hit: bool = false
		if player_ref != null and is_instance_valid(player_ref):
			var p2: Vector2 = Vector2(player_ref.global_position.x, player_ref.global_position.z)
			var c2: Vector2 = Vector2(global_position.x, global_position.z)
			if p2.distance_to(c2) <= radius + 0.25:
				hit = player_ref.receive_hit(damage)
		detonated.emit(global_position, hit, spawn_shard_on_end)
		queue_free()
