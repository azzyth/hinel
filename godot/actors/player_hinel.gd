class_name PlayerHinel
extends CharacterBody3D

## Playable Hinel Danka controller (skinned PBR model, 24fps mixed-cadence animation).
## Handles WASD exploration, chained Momentum Step dashes with teal-brass echo trails,
## precision Early Stop parry vs. Shield brace, 3-hit ML combo & active skill wheel triggers.

signal prompt_changed(text: String)
signal active_prop_changed(prop: InteractableProp)
signal command_attack_requested
signal command_shield_requested(active: bool)
signal skill_slot_requested(slot_index: int)
signal skill_cycle_requested
signal threshold_shift_requested
signal parry_succeeded(reflected_damage: int)
signal dash_momentum_changed(stacks: int)
signal damaged(amount: int)

const MOVE_SPEED: float = 5.6
const COMBAT_SPEED: float = 6.5
const DASH_SPEED: float = 16.0
const DASH_DURATION: float = 0.21
const DASH_COOLDOWN: float = 0.56
const DASH_AFTERIMAGE_INTERVAL: float = 0.048
const PARRY_WINDOW_DEFAULT: float = 0.26
const MOMENTUM_DECAY_SEC: float = 2.0
const GRAVITY: float = 20.0

var visual_slot: VisualRigSlot = null
var _interact_area: Area3D = null
var _nearby_props: Array[InteractableProp] = []
var _active_prop: InteractableProp = null

var input_locked: bool = false
var combat_mode: bool = false
var defending: bool = false
var invuln_timer: float = 0.0
var parry_window_timer: float = 0.0
var momentum_stacks: int = 0

var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _momentum_timer: float = 0.0
var _afterimage_timer: float = 0.0
var _afterimage_flip: bool = false
var _dash_dir: Vector3 = Vector3.FORWARD
var _last_facing: Vector3 = Vector3(0.0, 0.0, 1.0)
var _arena_bounds: Rect2 = Rect2() # optional XZ clamp in combat
var _last_safe_pos: Vector3 = Vector3.ZERO
var _has_safe_pos: bool = false


func set_safe_spawn_pos(pos: Vector3) -> void:
	_last_safe_pos = pos
	_has_safe_pos = true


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
	visual_slot.setup("", RigModel.new("mc"))

	# Brass hip lantern light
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
	momentum_stacks = 0
	parry_window_timer = 0.0
	if visual_slot != null:
		visual_slot.clear_look_target()
		visual_slot.set_combat_stance(false)
		visual_slot.set_shield_brace(false)
		visual_slot.set_overfit_stress(0.0)


func open_parry_window(duration: float = PARRY_WINDOW_DEFAULT) -> void:
	parry_window_timer = maxf(parry_window_timer, duration)


func reset_dash_cooldown() -> void:
	_dash_cd_timer = 0.0


func trigger_momentum_burst(dir_world: Vector3) -> void:
	_dash_timer = DASH_DURATION * 1.15
	_dash_cd_timer = 0.18
	_afterimage_timer = 0.01
	var flat: Vector3 = Vector3(dir_world.x, 0.0, dir_world.z)
	_dash_dir = flat.normalized() if flat.length_squared() > 0.01 else _last_facing
	_last_facing = _dash_dir
	momentum_stacks = mini(3, momentum_stacks + 1)
	_momentum_timer = MOMENTUM_DECAY_SEC
	dash_momentum_changed.emit(momentum_stacks)
	invuln_timer = maxf(invuln_timer, DASH_DURATION + 0.14)
	if visual_slot != null:
		visual_slot.set_cadence_burst(0.28)
		visual_slot.pop_squash(Vector3(1.28, 0.78, 1.28))
		visual_slot.flash_tint(Color(1.0, 0.85, 0.34), 0.18)
		visual_slot.spawn_afterimage(Color(1.0, 0.82, 0.30, 0.65), 0.28)


func is_invulnerable() -> bool:
	return invuln_timer > 0.0 or _dash_timer > 0.0


func receive_hit(damage: int) -> bool:
	if is_invulnerable():
		return false
	# Early Stop precision parry check before taking damage
	if combat_mode and parry_window_timer > 0.0:
		parry_window_timer = 0.0
		invuln_timer = 0.48
		if visual_slot != null:
			visual_slot.play_combat_action("parry_counter", 0.36, 0.24)
			visual_slot.flash_tint(Color(0.35, 0.98, 0.86), 0.22)
			visual_slot.pop_squash(Vector3(1.24, 0.82, 1.24))
		parry_succeeded.emit(damage)
		return false
	invuln_timer = 0.45
	if visual_slot != null:
		visual_slot.play_combat_action("flinch", 0.28, 0.55)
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
	if parry_window_timer > 0.0:
		parry_window_timer = maxf(0.0, parry_window_timer - delta)
	if _momentum_timer > 0.0:
		_momentum_timer = maxf(0.0, _momentum_timer - delta)
		if _momentum_timer <= 0.0 and momentum_stacks > 0:
			momentum_stacks = 0
			dash_momentum_changed.emit(0)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	if visual_slot != null:
		visual_slot.set_combat_stance(combat_mode)
		visual_slot.set_shield_brace(defending and combat_mode)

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

	# Dash with i-frames + Momentum Step chaining + teal-brass layered echo trails
	if Input.is_action_just_pressed("dash") and _dash_cd_timer <= 0.0 and _dash_timer <= 0.0:
		_dash_timer = DASH_DURATION
		_dash_cd_timer = DASH_COOLDOWN
		_afterimage_timer = DASH_AFTERIMAGE_INTERVAL
		_afterimage_flip = false
		_dash_dir = move_dir if move_dir.length_squared() > 0.01 else _last_facing
		_last_facing = _dash_dir
		if combat_mode:
			momentum_stacks = mini(3, momentum_stacks + 1)
			_momentum_timer = MOMENTUM_DECAY_SEC
			dash_momentum_changed.emit(momentum_stacks)
		invuln_timer = maxf(invuln_timer, DASH_DURATION + 0.07)
		if visual_slot != null:
			visual_slot.set_cadence_burst(0.24)
			visual_slot.pop_squash(Vector3(1.24, 0.80, 1.24))
			visual_slot.flash_tint(Color(0.55, 0.95, 0.88), 0.14)
			visual_slot.spawn_afterimage(Color(0.28, 0.92, 0.82, 0.58), 0.24)
		if AudioManager:
			AudioManager.play_sfx("dash")

	var is_dashing: bool = _dash_timer > 0.0
	if is_dashing:
		_dash_timer -= delta
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = DASH_AFTERIMAGE_INTERVAL
			_afterimage_flip = not _afterimage_flip
			if visual_slot != null:
				var echo_col: Color = Color(0.98, 0.80, 0.28, 0.52) if _afterimage_flip else Color(0.28, 0.92, 0.82, 0.56)
				visual_slot.spawn_afterimage(echo_col, 0.24)
		var spd_boost: float = 1.0 + float(momentum_stacks) * 0.07
		velocity.x = _dash_dir.x * DASH_SPEED * spd_boost
		velocity.z = _dash_dir.z * DASH_SPEED * spd_boost
	else:
		var spd: float = COMBAT_SPEED if combat_mode else MOVE_SPEED
		if defending and combat_mode:
			spd *= 0.58
		velocity.x = move_toward(velocity.x, move_dir.x * spd, 38.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * spd, 38.0 * delta)

	if visual_slot != null:
		var max_spd: float = COMBAT_SPEED if combat_mode else MOVE_SPEED
		var horiz_spd: float = Vector2(velocity.x, velocity.z).length()
		var speed_ratio: float = clampf(horiz_spd / maxf(0.1, max_spd), 0.0, 1.5)
		var face_vec: Vector3 = _dash_dir if is_dashing else _last_facing
		visual_slot.set_move_state(speed_ratio, Vector2(face_vec.x, face_vec.z), is_dashing)

	move_and_slide()

	# Record last grounded position and recover automatically if physics ever pushes Hinel below the floor
	if is_on_floor() and global_position.y > -0.5 and not is_dashing:
		_last_safe_pos = global_position
		_has_safe_pos = true
	elif global_position.y < -4.0:
		velocity = Vector3.ZERO
		if _has_safe_pos:
			global_position = _last_safe_pos + Vector3(0.0, 0.35, 0.0)
		else:
			global_position = Vector3(0.0, 0.4, 2.0)

	if _arena_bounds.size.x > 0.0 and _arena_bounds.size.y > 0.0:
		global_position.x = clampf(global_position.x, _arena_bounds.position.x, _arena_bounds.end.x)
		global_position.z = clampf(global_position.z, _arena_bounds.position.y, _arena_bounds.end.y)

	if combat_mode:
		if Input.is_action_just_pressed("shield"):
			open_parry_window(PARRY_WINDOW_DEFAULT)
		var want_shield: bool = Input.is_action_pressed("shield")
		if want_shield != defending:
			defending = want_shield
			command_shield_requested.emit(defending)
	else:
		if defending:
			defending = false
			command_shield_requested.emit(false)
		_update_active_prop()


func _unhandled_input(event: InputEvent) -> void:
	if input_locked:
		return
	if combat_mode:
		if TimeController != null and TimeController.slow_mo_active:
			return
		if event.is_action_pressed("attack"):
			get_viewport().set_input_as_handled()
			command_attack_requested.emit()
		elif event.is_action_pressed("skill_1"):
			get_viewport().set_input_as_handled()
			skill_slot_requested.emit(0)
		elif event.is_action_pressed("skill_2"):
			get_viewport().set_input_as_handled()
			skill_slot_requested.emit(1)
		elif event.is_action_pressed("skill_3"):
			get_viewport().set_input_as_handled()
			skill_slot_requested.emit(2)
		elif event.is_action_pressed("skill_4"):
			get_viewport().set_input_as_handled()
			skill_slot_requested.emit(3)
		elif event.is_action_pressed("skill_cycle"):
			get_viewport().set_input_as_handled()
			skill_cycle_requested.emit()
		elif event.is_action_pressed("threshold_shift"):
			get_viewport().set_input_as_handled()
			threshold_shift_requested.emit()
	else:
		if event.is_action_pressed("interact") and _active_prop != null and is_instance_valid(_active_prop):
			get_viewport().set_input_as_handled()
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
