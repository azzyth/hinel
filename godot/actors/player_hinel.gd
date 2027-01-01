class_name PlayerHinel
extends CharacterBody3D

## Playable 3D Stylized Cel-Shaded Hinel Danka controller.
## Handles WASD exploration, combat dodge dash with i-frames + afterimages,
## interaction prompts, and combat strike/shield relay commands to HINEL-0.

signal prompt_changed(text: String)
signal active_prop_changed(prop: InteractableProp)
signal command_attack_requested
signal command_shield_requested(active: bool)
signal damaged(amount: int)

const MOVE_SPEED: float = 5.6
const COMBAT_SPEED: float = 6.4
const DASH_SPEED: float = 15.5
const DASH_DURATION: float = 0.20
const DASH_COOLDOWN: float = 0.62
const DASH_AFTERIMAGE_INTERVAL: float = 0.055
const GRAVITY: float = 20.0

var visual_slot: VisualRigSlot = null
var _interact_area: Area3D = null
var _nearby_props: Array[InteractableProp] = []
var _active_prop: InteractableProp = null

var input_locked: bool = false
var combat_mode: bool = false
var defending: bool = false
var invuln_timer: float = 0.0

var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _afterimage_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _last_facing: Vector3 = Vector3(0.0, 0.0, 1.0)
var _arena_bounds: Rect2 = Rect2() # optional XZ clamp in combat


func _ready() -> void:
	collision_layer = 1 << 1 # layer 2 = player
	collision_mask = 1 << 0  # layer 1 = world
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.35
	floor_constant_speed = true

	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.65
	col.shape = cap
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

	visual_slot = VisualRigSlot.new()
	visual_slot.name = "VisualRigSlot"
	add_child(visual_slot)
	visual_slot.setup("hinel_danka", RigHinelDanka.new())

	# Fallback hip lantern light only if an external .glb replaced the procedural RigHinelDanka
	if visual_slot.active_rig == null:
		var lantern: OmniLight3D = OmniLight3D.new()
		lantern.position = Vector3(-0.25, 0.92, 0.22)
		lantern.light_color = Color(1.0, 0.824, 0.290)
		lantern.light_energy = 1.3
		lantern.omni_range = 6.0
		add_child(lantern)

	_interact_area = Area3D.new()
	_interact_area.collision_layer = 0
	_interact_area.collision_mask = 1 << 3 # layer 4 = interactables
	var scol: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 1.5
	scol.shape = sphere
	_interact_area.add_child(scol)
	_interact_area.area_entered.connect(_on_interact_entered)
	_interact_area.area_exited.connect(_on_interact_exited)
	add_child(_interact_area)


func set_arena_bounds(bounds_xz: Rect2) -> void:
	_arena_bounds = bounds_xz


func clear_arena_bounds() -> void:
	_arena_bounds = Rect2()


func is_invulnerable() -> bool:
	return invuln_timer > 0.0 or _dash_timer > 0.0


func receive_hit(damage: int) -> bool:
	if is_invulnerable():
		return false
	invuln_timer = 0.45
	if visual_slot != null:
		visual_slot.flash_tint(Color(1.0, 0.35, 0.3), 0.18)
		visual_slot.pop_squash(Vector3(1.25, 0.78, 1.25))
	if AudioManager:
		AudioManager.play_sfx("player_hurt")
	damaged.emit(damage)
	return true


func _physics_process(delta: float) -> void:
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
	if _dash_cd_timer > 0.0:
		_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	if input_locked:
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
		if visual_slot != null:
			visual_slot.set_move_state(0.0, Vector2(_last_facing.x, _last_facing.z), false)
		if _active_prop != null:
			_set_active_prop(null)
		move_and_slide()
		return

	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move_dir: Vector3 = Vector3(input_vec.x, 0.0, input_vec.y)
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()
		_last_facing = move_dir

	# Dash with i-frames + afterimage trail
	if Input.is_action_just_pressed("dash") and _dash_cd_timer <= 0.0 and _dash_timer <= 0.0:
		_dash_timer = DASH_DURATION
		_dash_cd_timer = DASH_COOLDOWN
		_afterimage_timer = DASH_AFTERIMAGE_INTERVAL
		_dash_dir = move_dir if move_dir.length_squared() > 0.01 else _last_facing
		_last_facing = _dash_dir
		invuln_timer = maxf(invuln_timer, DASH_DURATION + 0.06)
		if visual_slot != null:
			visual_slot.pop_squash(Vector3(1.22, 0.82, 1.22))
			visual_slot.flash_tint(Color(0.55, 0.95, 0.88), 0.14)
			visual_slot.spawn_afterimage()
		if AudioManager:
			AudioManager.play_sfx("dash")

	var is_dashing: bool = _dash_timer > 0.0
	if is_dashing:
		_dash_timer -= delta
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = DASH_AFTERIMAGE_INTERVAL
			if visual_slot != null:
				visual_slot.spawn_afterimage()
		velocity.x = _dash_dir.x * DASH_SPEED
		velocity.z = _dash_dir.z * DASH_SPEED
	else:
		var spd: float = COMBAT_SPEED if combat_mode else MOVE_SPEED
		if defending and combat_mode:
			spd *= 0.55
		velocity.x = move_toward(velocity.x, move_dir.x * spd, 34.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * spd, 34.0 * delta)

	if visual_slot != null:
		var max_spd: float = COMBAT_SPEED if combat_mode else MOVE_SPEED
		var horiz_spd: float = Vector2(velocity.x, velocity.z).length()
		var speed_ratio: float = clampf(horiz_spd / maxf(0.1, max_spd), 0.0, 1.5)
		var face_vec: Vector3 = _dash_dir if is_dashing else _last_facing
		visual_slot.set_move_state(speed_ratio, Vector2(face_vec.x, face_vec.z), is_dashing)

	move_and_slide()

	if _arena_bounds.size.x > 0.0 and _arena_bounds.size.y > 0.0:
		global_position.x = clampf(global_position.x, _arena_bounds.position.x, _arena_bounds.end.x)
		global_position.z = clampf(global_position.z, _arena_bounds.position.y, _arena_bounds.end.y)

	if combat_mode:
		var want_shield: bool = Input.is_action_pressed("shield")
		if want_shield != defending:
			defending = want_shield
			command_shield_requested.emit(defending)
		if Input.is_action_just_pressed("attack") and not TimeController.slow_mo_active:
			if visual_slot != null:
				visual_slot.trigger_attack_recoil()
			command_attack_requested.emit()
	else:
		if defending:
			defending = false
			command_shield_requested.emit(false)
		_update_active_prop()
		if Input.is_action_just_pressed("interact") and _active_prop != null:
			_active_prop.activate()


func _on_interact_entered(area: Area3D) -> void:
	if area is InteractableProp:
		var prop: InteractableProp = area as InteractableProp
		if not _nearby_props.has(prop):
			_nearby_props.append(prop)
		_update_active_prop()


func _on_interact_exited(area: Area3D) -> void:
	if area is InteractableProp:
		_nearby_props.erase(area as InteractableProp)
		_update_active_prop()


func clear_nearby_props() -> void:
	_nearby_props.clear()
	_set_active_prop(null)


func _set_active_prop(next_prop: InteractableProp) -> void:
	if next_prop == _active_prop:
		return
	if _active_prop != null and is_instance_valid(_active_prop):
		_active_prop.set_highlighted(false)
	_active_prop = next_prop
	if _active_prop != null and is_instance_valid(_active_prop):
		_active_prop.set_highlighted(true)
	prompt_changed.emit("[E] %s" % _active_prop.label if _active_prop != null else "")
	active_prop_changed.emit(_active_prop)


func _update_active_prop() -> void:
	if combat_mode or input_locked:
		_set_active_prop(null)
		return

	var best: InteractableProp = null
	var best_d: float = INF
	for i in range(_nearby_props.size() - 1, -1, -1):
		var p: InteractableProp = _nearby_props[i]
		if not is_instance_valid(p) or not p.visible:
			_nearby_props.remove_at(i)
			continue
		var d: float = global_position.distance_to(p.global_position)
		if d < best_d:
			best_d = d
			best = p

	_set_active_prop(best)
