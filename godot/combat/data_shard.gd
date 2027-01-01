class_name DataShard
extends Area3D

## Collectible Data Shard dropped during combat to recharge HINEL-0 Compute.
## Supports Chapter 2 states: veiled (salt-fog until unveiled), corrupted (amber-crimson outlier),
## clean (teal, with Clean Manifest healing & resonance), and boss Backflow Surge pull.

signal collected(is_corrupted: bool)
signal absorbed_by_boss

var is_veiled: bool = false
var is_corrupted: bool = false
var pull_target: Vector3 = Vector3.ZERO
var pull_speed: float = 0.0
var player_ref: PlayerHinel = null

var _mesh: MeshInstance3D = null
var _mat: StandardMaterial3D = null
var _t: float = 0.0
var _life: float = 12.0
var _collected_done: bool = false


func _ready() -> void:
	collision_layer = 1 << 5 # layer 6 = pickups
	collision_mask = 1 << 1  # layer 2 = player
	monitoring = true
	monitorable = true

	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 0.75
	col.shape = sph
	add_child(col)

	_mesh = MeshInstance3D.new()
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(0.42, 0.65, 0.42)
	_mesh.mesh = prism
	_mesh.position = Vector3(0.0, 0.55, 0.0)
	_mat = StandardMaterial3D.new()
	_mesh.material_override = _mat
	add_child(_mesh)

	_refresh_visual()
	body_entered.connect(_on_body_entered)


func set_veiled(veiled: bool) -> void:
	is_veiled = veiled
	_refresh_visual()


func unveil() -> void:
	if not is_veiled:
		return
	is_veiled = false
	_refresh_visual()


func set_corrupted(corrupted: bool) -> void:
	is_corrupted = corrupted
	_refresh_visual()


func set_pull(target: Vector3, speed: float) -> void:
	pull_target = target
	pull_speed = maxf(0.0, speed)


func _refresh_visual() -> void:
	if _mat == null:
		return
	if is_veiled:
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.albedo_color = Color(0.55, 0.58, 0.62, 0.45)
		_mat.emission_enabled = true
		_mat.emission = Color(0.45, 0.50, 0.56)
		_mat.emission_energy_multiplier = 0.35
	elif is_corrupted:
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		_mat.albedo_color = Color(0.95, 0.28, 0.22, 1.0)
		_mat.emission_enabled = true
		_mat.emission = Color(0.98, 0.38, 0.18)
		_mat.emission_energy_multiplier = 2.8
	else:
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		_mat.albedo_color = Color(0.28, 0.88, 0.76, 1.0)
		_mat.emission_enabled = true
		_mat.emission = Color(0.25, 0.90, 0.78)
		_mat.emission_energy_multiplier = 2.6


func _on_body_entered(body: Node3D) -> void:
	if _collected_done or is_veiled:
		return
	if body is PlayerHinel:
		_collected_done = true
		if AudioManager:
			AudioManager.play_sfx("shard")
		GameState.restore_compute(1)
		if is_corrupted:
			GameState.emit_notice("Outlier Shard purged: +1 Compute")
			collected.emit(true)
		else:
			var unlocked: Array = GameState.robot.get("unlocked_techniques", []) as Array
			var mult: float = CombatMath.data_shard_multiplier(unlocked, GameState.db.techniques_by_id)
			if mult > 1.0:
				GameState.heal_robot_amount(2)
				GameState.emit_notice("Clean Shard collected: +1 Compute, +2 HP")
			else:
				GameState.emit_notice("Data Shard collected: +1 Compute")
			collected.emit(false)
		queue_free()


func _process(delta: float) -> void:
	if _collected_done:
		return
	_t += delta
	_life -= delta
	if _mesh:
		_mesh.rotate_y(delta * 2.6)
		_mesh.position.y = 0.55 + sin(_t * 4.0) * 0.14

	if is_veiled and player_ref != null and is_instance_valid(player_ref):
		var my_pos: Vector3 = global_position if is_inside_tree() else position
		var pl_pos: Vector3 = player_ref.global_position if player_ref.is_inside_tree() else player_ref.position
		var dist_xz: float = Vector2(my_pos.x - pl_pos.x, my_pos.z - pl_pos.z).length()
		if dist_xz <= 2.6:
			unveil()

	if pull_speed > 0.0:
		var cur: Vector3 = global_position if is_inside_tree() else position
		var goal: Vector3 = Vector3(pull_target.x, cur.y, pull_target.z)
		var next_pos: Vector3 = cur.move_toward(goal, pull_speed * delta)
		if is_inside_tree():
			global_position = next_pos
		else:
			position = next_pos
		var rem_dist: float = Vector2(next_pos.x - pull_target.x, next_pos.z - pull_target.z).length()
		if rem_dist < 0.9:
			_collected_done = true
			absorbed_by_boss.emit()
			queue_free()
			return

	if _life <= 0.0:
		queue_free()
