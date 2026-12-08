extends SceneTree

const BenchmarkRunner = preload("res://scripts/validation/benchmark_runner.gd")

func _initialize() -> void:
	if "--references" in OS.get_cmdline_user_args():
		root.add_child.call_deferred(load("res://scripts/validation/reference_benchmark.gd").new())
	elif "--lighting-integrated" in OS.get_cmdline_user_args():
		root.add_child.call_deferred(load("res://scripts/validation/lighting_editor_benchmark.gd").new())
	elif "--lighting" in OS.get_cmdline_user_args():
		root.add_child.call_deferred(load("res://scripts/validation/lighting_benchmark.gd").new())
	else:
		root.add_child.call_deferred(BenchmarkRunner.new())
