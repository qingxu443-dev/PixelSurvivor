extends SceneTree
func _initialize() -> void:
	var before := AudioServer.bus_count
	var idx := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(idx, "MUSIC_TEST")
	AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(idx, -6.0)
	print("BUS probe: before=%d after=%d name=%s vol=%.1f send=%s" % [before, AudioServer.bus_count, AudioServer.get_bus_name(idx), AudioServer.get_bus_volume_db(idx), AudioServer.get_bus_send(idx)])
	AudioServer.remove_bus(idx)
	print("BUS probe cleanup: count=%d" % AudioServer.bus_count)
	quit(0)
