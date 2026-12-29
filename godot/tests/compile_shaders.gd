extends SceneTree

## Forces compilation of every .gdshader file headless.
## Run: godot --headless --path godot --script res://tests/compile_shaders.gd


func _initialize() -> void:
	var paths: PackedStringArray = _find("res://", "gdshader")
	for path: String in paths:
		print("compiling ", path)
		var sh: Shader = load(path) as Shader
		if sh == null:
			push_error("SHADER ERROR: failed to load %s" % path)
			quit(1)
			return
		sh.get_shader_uniform_list()
	print("Compiled %d shaders cleanly." % paths.size())
	quit(0)


func _find(dir: String, ext: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == ext:
			found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			found.append_array(_find(dir.path_join(sub), ext))
	return found
