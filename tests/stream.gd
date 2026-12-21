extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game := preload("res://main.tscn").instantiate()
	game.tuning = true
	root.add_child(game)
	var baseline := 0
	var memory := 0
	var start := Time.get_ticks_msec()
	for number in range(1, 501):
		game.player.reset_at(Vector2(180, -300 * number - 1))
		for frame in 8:
			await physics_frame
			if game.current_floor > number:
				break
		await process_frame
		if game.current_floor != number + 1 or game.floors.size() != 4:
			push_error("Stream stalled at %d" % number)
			quit(1)
			return
		if number == 50:
			baseline = int(Performance.get_monitor(Performance.OBJECT_COUNT))
			memory = int(Performance.get_monitor(Performance.MEMORY_STATIC))
	var objects := int(Performance.get_monitor(Performance.OBJECT_COUNT)) - baseline
	var growth := int(Performance.get_monitor(Performance.MEMORY_STATIC)) - memory
	print("500 exits in %d ms; after warm-up: %+d objects, %+d bytes" % [Time.get_ticks_msec() - start, objects, growth])
	quit(1 if objects > 250 or growth > 8388608 else 0)
