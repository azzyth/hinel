extends Node

## Single owner of Engine.time_scale: coordinates Tactical Slow-Mo (0.1x) and overlapping hit-stops.
## Uses real unscaled microseconds (Time.get_ticks_usec) so slow-mo never stalls recovery.

signal slow_mo_changed(active: bool)

const SLOW_MO_SCALE: float = 0.1
const NORMAL_SCALE: float = 1.0

var slow_mo_active: bool = false
var _hit_stop_until_usec: int = 0
var _hit_stop_scale: float = 0.05


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_slow_mo(active: bool) -> void:
	if slow_mo_active == active:
		return
	slow_mo_active = active
	_apply_effective_scale()
	slow_mo_changed.emit(slow_mo_active)
	if AudioManager:
		AudioManager.set_slow_mo_filter(slow_mo_active)
		AudioManager.play_sfx("slow_mo_on" if slow_mo_active else "slow_mo_off")


func toggle_slow_mo() -> void:
	set_slow_mo(not slow_mo_active)


func hit_stop(duration_sec: float = 0.06, slow_scale: float = 0.04) -> void:
	if duration_sec <= 0.0:
		return
	var now: int = Time.get_ticks_usec()
	var target_end: int = now + ceili(duration_sec * 1_000_000.0)
	_hit_stop_until_usec = maxi(_hit_stop_until_usec, target_end)
	_hit_stop_scale = minf(_hit_stop_scale, clampf(slow_scale, 0.0, 0.5)) if _hit_stop_until_usec > now else clampf(slow_scale, 0.0, 0.5)
	_apply_effective_scale()


func reset_time() -> void:
	slow_mo_active = false
	_hit_stop_until_usec = 0
	Engine.time_scale = NORMAL_SCALE
	if AudioManager:
		AudioManager.set_slow_mo_filter(false)


func _process(_delta: float) -> void:
	if _hit_stop_until_usec > 0 and Time.get_ticks_usec() >= _hit_stop_until_usec:
		_hit_stop_until_usec = 0
		_hit_stop_scale = 0.05
		_apply_effective_scale()


func _apply_effective_scale() -> void:
	var base: float = SLOW_MO_SCALE if slow_mo_active else NORMAL_SCALE
	if _hit_stop_until_usec > Time.get_ticks_usec():
		Engine.time_scale = minf(base, _hit_stop_scale)
	else:
		Engine.time_scale = base


func _exit_tree() -> void:
	Engine.time_scale = NORMAL_SCALE
