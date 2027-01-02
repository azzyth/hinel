class_name WorldRoot
extends Node3D

## Orchestrates the 3D HD-2D world: data-driven 8-zone loader (zones.json), spawn_id placement,
## BiomeAtmosphereManager transitions & dynamic mood, camera bounds & trauma shake,
## and seamless handoff to ArenaController during combat.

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


func load_zone(target_zone_id: String, spawn_id: String = "default") -> void:
	var canonical_id: String = GameState.db.resolve_zone_id(target_zone_id)
	var zone_meta: Dictionary = GameState.db.get_zone(canonical_id)
	var scene_path: String = str(zone_meta.get("scene_path", "res://world/zones/bengkel_hinel.tscn"))
	var implemented: bool = bool(zone_meta.get("implemented", true))

	if not implemented or not ResourceLoader.exists(scene_path):
		var zname: String = str(zone_meta.get("name", canonical_id))
		var chap: String = str(zone_meta.get("chapter", "upcoming chapter"))
		GameState.emit_notice("%s (%s) is still under construction." % [zname, chap])
		return

	var atmo_mgr: Node = get_node_or_null("/root/BiomeAtmosphereManager")
	var atmo_path: String = str(zone_meta.get("atmosphere_profile_path", ""))
	var profile: BiomeAtmosphereProfile = null
	if atmo_mgr != null and atmo_mgr.has_method("load_profile"):
		profile = atmo_mgr.call("load_profile", atmo_path) as BiomeAtmosphereProfile

	var is_transition: bool = current_zone != null and is_instance_valid(current_zone)
	if is_transition and atmo_mgr != null and profile != null and atmo_mgr.has_method("play_transition_flash"):
		atmo_mgr.call("play_transition_flash", profile, str(zone_meta.get("name", canonical_id)))

	if player != null:
		player.clear_nearby_props()
	if current_zone != null and is_instance_valid(current_zone):
		current_zone.queue_free()
		current_zone = null

	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		push_error("[WorldRoot] Failed to load zone scene: %s" % scene_path)
		return

	var next_zone: ZoneBase = packed.instantiate() as ZoneBase
	next_zone.set_meta("zone_meta", zone_meta)
	_zone_holder.add_child(next_zone)
	current_zone = next_zone

	# Sync metadata from zones.json so scene titles/subtitles remain 100% data-driven
	next_zone.zone_id = canonical_id
	if not str(zone_meta.get("name", "")).is_empty():
		next_zone.zone_title = str(zone_meta.get("name", next_zone.zone_title))
	if not str(zone_meta.get("subtitle", "")).is_empty():
		next_zone.zone_subtitle = str(zone_meta.get("subtitle", next_zone.zone_subtitle))

	var resolved_spawn: String = spawn_id
	if resolved_spawn.is_empty():
		resolved_spawn = str(zone_meta.get("default_spawn", "default"))

	GameState.zone_id = canonical_id
	if resolved_spawn != "saved":
		GameState.spawn_id = resolved_spawn
	GameState.mark_zone_discovered(canonical_id)

	_add_sub_map_gates(next_zone, canonical_id, str(zone_meta.get("scenery", "")))

	var spawn_pos: Vector3 = next_zone.get_spawn_position(resolved_spawn)
	if resolved_spawn == "saved":
		spawn_pos = GameState.player_pos
	player.global_position = spawn_pos + Vector3(0.0, 0.1, 0.0)
	player.velocity = Vector3.ZERO
	player.set_safe_spawn_pos(player.global_position)
	companion.global_position = player.global_position + Vector3(-1.3, 0.0, -0.7)
	camera_rig.bounds_xz = next_zone.camera_bounds_xz
	camera_rig.in_combat_framing = false
	var scenery: String = str(zone_meta.get("scenery", ""))
	camera_rig.base_offset = Hd2dCameraRig.ROOM_OFFSET if scenery.is_empty() else PainterlyScenery.VISTA_OFFSET
	if not scenery.is_empty():
		next_zone.add_child(PainterlyScenery.build_vista(scenery, -2.4, float(hash(canonical_id) % 97)))
	camera_rig.snap_to_target()

	# Apply Per-Zone Dynamic Atmosphere Profile + Wind Engine + Dual-Tier Graphics scaling
	if atmo_mgr != null and profile != null and atmo_mgr.has_method("apply_zone_atmosphere"):
		atmo_mgr.call("apply_zone_atmosphere", profile, next_zone, is_transition and scenery.is_empty())
	elif PlatformGraphics != null:
		PlatformGraphics.apply_to_scene_root(self)

	if not scenery.is_empty():
		PainterlyScenery.apply_look(next_zone, scenery)

	# Offline-first auto-save + background cloud push on interactive zone transitions
	if is_transition and resolved_spawn != "saved" and DisplayServer.get_name() != "headless":
		GameState.save_game(true)

	zone_loaded.emit(next_zone.zone_title, next_zone.zone_subtitle)
	GameState.notify_zone_entered(canonical_id)


## Places a gate for every sub-map whose parent_zone is this zone, plus the spawn used on the way back.
func _add_sub_map_gates(zone: ZoneBase, parent_id: String, scenery: String) -> void:
	for z_var: Variant in GameState.db.zones:
		var child: Dictionary = z_var as Dictionary
		if str(child.get("parent_zone", "")) != parent_id:
			continue
		var cid: String = str(child.get("id", ""))
		var at: Array = (child.get("sub", {}) as Dictionary).get("gate_pos", [0.0, 0.0, 0.0]) as Array
		var pos: Vector3 = Vector3(float(at[0]), float(at[1]), float(at[2]))
		var gate: Node3D = PainterlyScenery.build_gate(scenery if not scenery.is_empty() else "dawn_city")
		gate.name = "Gate_" + cid
		gate.position = pos
		if pos.z > 2.0:
			gate.scale = Vector3(0.5, 0.5, 0.5) # keep foreground gates from covering the player
		zone.add_child(gate)
		zone.add_interactable(pos, "to-" + cid.replace("_", "-"), str(child.get("name", cid)), "zone", cid, {}, "default", 1.6, gate)
		zone.spawn_points["from_" + cid] = pos + Vector3(0.0, 0.0, 1.3 if pos.z < 2.0 else -1.3)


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
