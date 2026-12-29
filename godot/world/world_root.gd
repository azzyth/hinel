class_name WorldRoot
extends Node3D

## Orchestrates the 3D HD-2D world: loads/swaps the 3 zones, positions Hinel & HINEL-0,
## coordinates camera bounds & trauma shake, and hands off seamlessly to ArenaController during combat.

signal zone_loaded(zone_title: String, zone_subtitle: String)
signal prompt_updated(text: String)
signal active_prop_changed(prop: InteractableProp)

var current_zone: ZoneBase = null
var player: PlayerHinel = null
var companion: CompanionHinel0 = null
var camera_rig: Hd2dCameraRig = null
var arena: Node3D = null

var _zone_holder: Node3D = null


func _ready() -> void:
	_zone_holder = Node3D.new()
	_zone_holder.name = "ZoneHolder"
	add_child(_zone_holder)

	player = PlayerHinel.new()
	player.name = "PlayerHinel"
	player.prompt_changed.connect(func(txt: String) -> void: prompt_updated.emit(txt))
	player.active_prop_changed.connect(func(prop: InteractableProp) -> void: active_prop_changed.emit(prop))
	add_child(player)

	companion = CompanionHinel0.new()
	companion.name = "CompanionHinel0"
	companion.follow_target = player
	add_child(companion)

	camera_rig = Hd2dCameraRig.new()
	camera_rig.name = "Hd2dCameraRig"
	camera_rig.follow_target = player
	add_child(camera_rig)

	GameState.zone_requested.connect(load_zone)
	GameState.battle_requested.connect(_on_battle_requested)
	GameState.battle_ended.connect(_on_battle_ended)
	if PlatformGraphics != null:
		PlatformGraphics.graphics_tier_changed.connect(func(_t: int, _lbl: String) -> void:
			PlatformGraphics.apply_to_scene_root(self)
		)


func set_world_input_locked(locked: bool) -> void:
	if player:
		player.input_locked = locked


func load_zone(target_zone_id: String, spawn_tag: String = "default") -> void:
	if player != null:
		player.clear_nearby_props()
	if current_zone != null and is_instance_valid(current_zone):
		current_zone.queue_free()
		current_zone = null

	var next_zone: ZoneBase = null
	match target_zone_id:
		"distrik-kuningan":
			next_zone = (load("res://world/zones/distrik_kuningan.tscn") as PackedScene).instantiate() as ZoneBase
		"ruang-mental":
			next_zone = (load("res://world/zones/ruang_mental.tscn") as PackedScene).instantiate() as ZoneBase
		_:
			next_zone = (load("res://world/zones/bengkel_hinel.tscn") as PackedScene).instantiate() as ZoneBase
			target_zone_id = "bengkel-hinel"

	_zone_holder.add_child(next_zone)
	current_zone = next_zone
	GameState.zone_id = target_zone_id

	var spawn_pos: Vector3 = next_zone.get_spawn_position(spawn_tag)
	if spawn_tag == "saved":
		spawn_pos = GameState.player_pos
	player.global_position = spawn_pos + Vector3(0.0, 0.1, 0.0)
	player.velocity = Vector3.ZERO
	companion.global_position = player.global_position + Vector3(-1.3, 0.0, -0.7)
	camera_rig.bounds_xz = next_zone.camera_bounds_xz
	camera_rig.in_combat_framing = false
	camera_rig.snap_to_target()
	if PlatformGraphics != null:
		PlatformGraphics.apply_to_scene_root(self)

	# Offline-first auto-save + background cloud push on zone transitions during active play
	if spawn_tag != "default" and spawn_tag != "saved" and DisplayServer.get_name() != "headless":
		GameState.save_game(true)

	zone_loaded.emit(next_zone.zone_title, next_zone.zone_subtitle)


func _on_battle_requested(enemy_id: String) -> void:
	if arena != null and arena.has_method("start_encounter"):
		camera_rig.in_combat_framing = true
		arena.call("start_encounter", enemy_id, player, companion, camera_rig)


func _on_battle_ended(_victory: bool, _enemy_id: String) -> void:
	camera_rig.in_combat_framing = false
	TimeController.reset_time()
	if current_zone != null:
		camera_rig.bounds_xz = current_zone.camera_bounds_xz


func _process(_delta: float) -> void:
	if player != null and not GameState.in_battle:
		GameState.player_pos = player.global_position
	if current_zone != null and camera_rig != null and not GameState.in_battle:
		camera_rig.bounds_xz = current_zone.camera_bounds_xz
