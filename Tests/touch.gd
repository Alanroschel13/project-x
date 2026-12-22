extends SceneTree

func _initialize():
	var node=load("res://main.tscn").instantiate()
	node.game.folder="user://touch_test_%d_"%Time.get_ticks_usec()
	root.add_child(node)
	node.set_physics_process(false)
	var touch=InputEventScreenTouch.new()
	touch.position=Vector2(1140,600)
	touch.pressed=true
	node._input(touch)
	node._physics_process(1./60.)
	assert(node.game.wave==1)
	touch.index=1
	touch.position=Vector2(226,584)
	node._input(touch)
	touch.index=2
	touch.position=Vector2(1008,632)
	node._input(touch)
	node._physics_process(1./60.)
	assert(node.attacking and node.evading and node.game.hero.x>715)
	node._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(node.fingers.is_empty())
	print("PASS: multitoque e perda de foco")
	quit()
