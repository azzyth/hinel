class_name Hd2dCameraRig
extends Node3D

## Damped HD-2D 3D camera rig following Hinel Danka with deadzone, look-ahead,
## zone bounds clamping, combat zoom framing, and real-time trauma screen shake.
## Tuned to FOV 40 deg & ~38 deg pitch so rooms fill the frame cleanly with zero empty floor bars.

var camera: Camera3D = null
var follow_target: Node3D = null
var bounds_xz: Rect2 = Rect2(-8.0, -6.0, 16.0, 12.0)
const ROOM_OFFSET: Vector3 = Vector3(0.0, 6.2, 7.9)
var base_offset: Vector3 = ROOM_OFFSET
var combat_offset: Vector3 = Vector3(0.0, 8.2, 10.2)
var in_combat_framing: bool = false

var _focus: Vector3 = Vector3.ZERO
var _lead: Vector3 = Vector3.ZERO
var _trauma: float = 0.0
var _shake_time: float = 0.0
var _last_usec: int = 0
var _whip_timer: float = 0.0
var _whip_duration: float = 0.24
var _whip_target: Vector3 = Vector3.ZERO
var _whip_zoom: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Camera runs on wall-clock _process() so Slow-Mo, hit-stop, and trauma shake stay silky smooth;
	# disable physics interpolation on the rig/camera to prevent Godot 4.8 out-of-physics warnings.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera = Camera3D.new()
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov = 40.0
	camera.near = 0.1
	camera.far = 120.0
	camera.current = true
	add_child(camera)
	_last_usec = Time.get_ticks_usec()
	_snap_camera()


func snap_to_target() -> void:
	if follow_target != null and is_instance_valid(follow_target):
		_focus = follow_target.global_position
		_lead = Vector3.ZERO
	_whip_timer = 0.0
	_snap_camera()


func add_trauma(amount: float) -> void:
	if GameState and GameState.reduce_shake:
		amount *= 0.25
	if _trauma <= 0.0:
		_last_usec = Time.get_ticks_usec()
	_trauma = minf(_trauma + maxf(0.0, amount), 1.0)


func trigger_whip_pan(target_world_pos: Vector3, zoom_punch: float = 4.5, duration: float = 0.26) -> void:
	if GameState and GameState.reduce_shake:
		zoom_punch *= 0.3
	_whip_target = target_world_pos
	_whip_zoom = clampf(zoom_punch, 0.0, 9.0)
	_whip_duration = maxf(0.08, duration)
	_whip_timer = _whip_duration


func _snap_camera() -> void:
	if camera == null:
		return
	var offset: Vector3 = combat_offset if in_combat_framing else base_offset
	var clamped: Vector3 = Vector3(
		clampf(_focus.x, bounds_xz.position.x, bounds_xz.end.x),
		_focus.y,
		clampf(_focus.z, bounds_xz.position.y, bounds_xz.end.y)
	)
	global_position = clamped + offset
	camera.look_at_from_position(global_position, clamped + Vector3(0.0, 1.15, -0.55), Vector3.UP)


func _process(delta: float) -> void:
	if camera == null:
		return
	var now: int = Time.get_ticks_usec()
	var real_dt: float = clampf(float(now - _last_usec) / 1_000_000.0, 0.0, 0.05)
	_last_usec = now

	if follow_target != null and is_instance_valid(follow_target):
		var tpos: Vector3 = follow_target.global_position
		var to: Vector3 = tpos - _focus
		var dz_x: float = 0.55
		var dz_z: float = 0.45
		_focus.x += clampf(absf(to.x) - dz_x, 0.0, INF) * signf(to.x) * (1.0 - exp(-9.0 * real_dt))
		_focus.z += clampf(absf(to.z) - dz_z, 0.0, INF) * signf(to.z) * (1.0 - exp(-9.0 * real_dt))
		_focus.y = lerpf(_focus.y, tpos.y, 1.0 - exp(-8.0 * real_dt))

		var vel_lead: Vector3 = Vector3.ZERO
		if follow_target is CharacterBody3D:
			var vel: Vector3 = (follow_target as CharacterBody3D).velocity
			vel_lead = Vector3(vel.x, 0.0, vel.z).normalized() * 0.75 if vel.length() > 0.5 else Vector3.ZERO
		_lead = _lead.lerp(vel_lead, 1.0 - exp(-6.0 * real_dt))

	var target_focus: Vector3 = _focus + _lead
	var whip_w: float = 0.0
	if _whip_timer > 0.0:
		_whip_timer = maxf(0.0, _whip_timer - real_dt)
		var u: float = _whip_timer / maxf(0.01, _whip_duration)
		whip_w = sin(u * PI)
		target_focus = target_focus.lerp(_whip_target, whip_w * 0.45)

	var clamped: Vector3 = Vector3(
		clampf(target_focus.x, bounds_xz.position.x, bounds_xz.end.x),
		target_focus.y,
		clampf(target_focus.z, bounds_xz.position.y, bounds_xz.end.y)
	)
	var desired_offset: Vector3 = combat_offset if in_combat_framing else base_offset
	var desired_pos: Vector3 = clamped + desired_offset
	var follow_rate: float = 20.0 if whip_w > 0.05 else 7.5
	global_position = global_position.lerp(desired_pos, 1.0 - exp(-follow_rate * real_dt))
	camera.fov = lerpf(camera.fov, 40.0 - _whip_zoom * whip_w, 1.0 - exp(-18.0 * real_dt))

	var shake_vec: Vector3 = Vector3.ZERO
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - 1.5 * real_dt)
		var mag: float = _trauma * _trauma * 0.55
		_shake_time += real_dt * 34.0
		shake_vec = Vector3(sin(_shake_time * 1.7), cos(_shake_time * 2.3), 0.0) * mag

	var look_point: Vector3 = clamped + Vector3(0.0, 1.15, -0.55)
	if global_position.distance_squared_to(look_point) > 0.01:
		camera.look_at_from_position(global_position + shake_vec, look_point, Vector3.UP)
	var _unused_delta: float = delta
