extends SceneTree

func _initialize():
	call_deferred("verify_close")

func verify_close():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	var mixer=game.mixer
	mixer.driver_enabled=true
	mixer.level=[8,9,8,6,7,6]
	mixer.scene_audio(true)
	mixer.trigger(17,150,0.0)
	mixer.trigger(9,250,0.5)
	await create_timer(0.06).timeout
	assert(mixer.layers[2].playing and mixer.active.size()>=1 and mixer.waiting.size()==1)
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert(not mixer.active and not mixer.waiting and not mixer.driver_enabled)
	print("PASS clean shutdown with active and scheduled audio")
