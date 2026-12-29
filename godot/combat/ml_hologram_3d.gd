class_name MlHologram3D
extends Node3D

## Floating 3D holographic ML grid & Shifter cluster cores displayed inside the battle arena.

var _plane: MeshInstance3D = null
var _cluster_nodes: Array[MeshInstance3D] = []
var _active_cluster_idx: int = 0
var _t: float = 0.0
var _show_clusters: bool = false


func _ready() -> void:
	_plane = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(5.4, 3.2)
	_plane.mesh = quad
	_plane.position = Vector3(0.0, 2.2, -1.6)
	var sh: Shader = load("res://assets/shaders/hologram_grid.gdshader") as Shader
	var smat: ShaderMaterial = ShaderMaterial.new()
	smat.shader = sh
	_plane.material_override = smat
	add_child(_plane)

	var cols: Array[Color] = [
		Color(0.28, 0.88, 0.76),
		Color(1.0, 0.80, 0.28),
		Color(0.80, 0.35, 0.96),
	]
	for i in 3:
		var orb: MeshInstance3D = MeshInstance3D.new()
		var sph: SphereMesh = SphereMesh.new()
		sph.radius = 0.42
		sph.height = 0.84
		orb.mesh = sph
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = cols[i]
		mat.emission_enabled = true
		mat.emission = cols[i]
		mat.emission_energy_multiplier = 2.0
		orb.material_override = mat
		orb.visible = false
		add_child(orb)
		_cluster_nodes.append(orb)


func set_cluster_mode(enabled: bool, active_idx: int = 0) -> void:
	_show_clusters = enabled
	_active_cluster_idx = clampi(active_idx, 0, 2)
	for i in _cluster_nodes.size():
		_cluster_nodes[i].visible = enabled
		var s: float = 1.35 if i == _active_cluster_idx else 0.85
		_cluster_nodes[i].scale = Vector3(s, s, s)


func _process(delta: float) -> void:
	_t += delta
	if _show_clusters:
		for i in _cluster_nodes.size():
			var ang: float = _t * 1.15 + float(i) * (TAU / 3.0)
			_cluster_nodes[i].position = Vector3(cos(ang) * 2.6, 1.85 + sin(_t * 2.0 + float(i)) * 0.25, sin(ang) * 1.4)
