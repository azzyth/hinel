extends Node

## Renders real Forward+ GPU screenshots of all 3 overhauled 3D zones for visual QA.

const OUT_DIR: String = "C:/Users/PONGO AMD/.gemini/antigravity/brain/9f38e344-fda2-45ba-88c3-faaed382885e/scratch"


func _ready() -> void:
	await _capture_all()
	get_tree().quit(0)


func _capture_all() -> void:
	var main_scene: PackedScene = load("res://main.tscn") as PackedScene
	var main: Node = main_scene.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame

	var title_ui: Control = main.get("title_ui") as Control
	var hud_ui: Control = main.get("hud_ui") as Control
	var world: WorldRoot = main.get("world") as WorldRoot
	title_ui.visible = false
	hud_ui.visible = true

	# 1. Bengkel HINEL (centered to showcase all hero props + Hinel + HINEL-0)
	world.load_zone("bengkel_hinel", "default")
	world.player.global_position = Vector3(-0.3, 0.0, 1.5)
	world.companion.global_position = Vector3(1.1, 0.0, 0.8)
	world.camera_rig.snap_to_target()
	await _wait_frames(8)
	_save_shot("zone_bengkel_hinel.png")

	# 2. Distrik Kuningan (centered near Cog Monument / Marta / Bob)
	world.load_zone("distrik_kuningan", "default")
	world.player.global_position = Vector3(-1.4, 0.0, -0.8)
	world.companion.global_position = Vector3(-2.6, 0.0, -1.4)
	world.camera_rig.snap_to_target()
	await _wait_frames(8)
	_save_shot("zone_distrik_kuningan.png")

	# 3. Ruang Mental (centered facing Syntax Altar + Chalk Monoliths + Scrap Hound)
	world.load_zone("ruang_mental", "default")
	world.player.global_position = Vector3(0.0, 0.0, 1.6)
	world.companion.global_position = Vector3(-1.3, 0.0, 1.0)
	world.camera_rig.snap_to_target()
	await _wait_frames(8)
	_save_shot("zone_ruang_mental.png")

	# 4. Pelabuhan Data (centered facing Teal Pump Tower, Cargo Crane, Valves & Ocean)
	world.load_zone("pelabuhan_data", "default")
	world.player.global_position = Vector3(-1.6, 0.0, 1.6)
	world.companion.global_position = Vector3(-3.0, 0.0, 1.0)
	world.camera_rig.snap_to_target()
	await _wait_frames(8)
	_save_shot("zone_pelabuhan_data.png")

	# 5. Hutan Keputusan (centered showing emerald wind forest, god-rays, Decision Shrines & Mother Tree)
	world.load_zone("hutan_keputusan", "default")
	world.player.global_position = Vector3(-0.6, 0.0, 1.4)
	world.companion.global_position = Vector3(-2.0, 0.0, 0.8)
	world.camera_rig.snap_to_target()
	await _wait_frames(8)
	_save_shot("zone_hutan_keputusan.png")

	# 6. Puncak Gradien (centered showing Brass Observatory, Local Minimum Basin & alpine snow contours)
	world.load_zone("puncak_gradien", "default")
	world.player.global_position = Vector3(-0.5, 0.0, 1.4)
	world.companion.global_position = Vector3(-1.9, 0.0, 0.8)
	world.camera_rig.snap_to_target()
	await _wait_frames(8)
	_save_shot("zone_puncak_gradien.png")

	# 7. Benteng Besi (centered showing 5 Wanted ML Pioneers Wall, Blast Furnaces & Backprop Nodes)
	world.load_zone("benteng_besi", "default")
	world.player.global_position = Vector3(-0.6, 0.0, 1.0)
	world.companion.global_position = Vector3(-2.0, 0.0, 0.6)
	world.camera_rig.snap_to_target()
	await _wait_frames(8)
	_save_shot("zone_benteng_besi.png")

	# 8. Pusat Frontal (Finale Singularity Vortex Sky, Orbital Shards & Grand Synthesis Arena)
	world.load_zone("pusat_frontal", "default")
	world.player.global_position = Vector3(0.4, 0.0, 1.2)
	world.companion.global_position = Vector3(-1.2, 0.0, 0.6)
	world.camera_rig.snap_to_target()
	await _wait_frames(8)
	_save_shot("zone_pusat_frontal.png")

	main.queue_free()
	await _wait_frames(2)


func _wait_frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _save_shot(filename: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	var full: String = OUT_DIR + "/" + filename
	var err: Error = img.save_png(full)
	print("Saved %s (err=%d, %dx%d)" % [full, err, img.get_width(), img.get_height()])
