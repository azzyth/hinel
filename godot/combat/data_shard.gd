class_name DataShard
extends Area3D

## Collectible glowing teal Data Shard dropped during combat to recharge HINEL-0 Compute.

signal collected

var _mesh: MeshInstance3D = null
var _t: float = 0.0
var _life: float = 12.0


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
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.88, 0.76)
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.90, 0.78)
	mat.emission_energy_multiplier = 2.6
	_mesh.material_override = mat
	add_child(_mesh)

	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is PlayerHinel:
		if AudioManager:
			AudioManager.play_sfx("shard")
		GameState.restore_compute(1)
		GameState.emit_notice("Data Shard collected: +1 Compute")
		collected.emit()
		queue_free()


func _process(delta: float) -> void:
	_t += delta
	_life -= delta
	if _mesh:
		_mesh.rotate_y(delta * 2.6)
		_mesh.position.y = 0.55 + sin(_t * 4.0) * 0.14
	if _life <= 0.0:
		queue_free()
