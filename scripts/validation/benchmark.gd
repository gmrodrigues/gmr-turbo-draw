extends SceneTree

const BenchmarkRunner = preload("res://scripts/validation/benchmark_runner.gd")

func _initialize() -> void:
	root.add_child.call_deferred(BenchmarkRunner.new())
