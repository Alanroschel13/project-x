extends SceneTree

func _initialize():
	call_deferred("capture")

func capture():
	var screen=load("res://main.tscn").instantiate()
	screen.game.folder="user://turn_test_"
	root.add_child(screen)
	screen.set_physics_process(false)
	for i in 5:
		screen.pick(i)
		for side in 4:
			screen.view.preview(PI-.22+side*PI/2,.016)
			screen.queue_redraw()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../Turn%d%d.png"%[i,side])
	quit()
