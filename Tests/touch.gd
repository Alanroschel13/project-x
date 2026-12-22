extends SceneTree

func _initialize():
	call_deferred("run")

func run():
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
	var previous=node.view.yaw
	node.view.orbit(0.5)
	node.view.sync(node.game,0.1,false,false)
	assert(absf(node.view.yaw-previous-0.5)<0.01)
	assert(node.view.cam.is_position_in_frustum(node.view.hero.position+Vector3.UP))
	assert(node.view.cam.is_position_in_frustum(node.view.crab.position))
	assert(node.view.crab.visible and not node.view.foe.visible)
	node.game.strike=0.1
	node.view.sync(node.game,0.01,false,false)
	assert(node.view.warning.visible and node.view.crab.claws[0].rotation.x < -0.4)
	for i in range(2,6):
		node.game.foe=0
		node.game.advance()
		node.view.sync(node.game,0.01,false,false)
		assert(node.game.wave==i and node.view.foe.visible and not node.view.crab.visible)
		assert(node.view.cam.is_position_in_frustum(node.view.foe.position))
	print("PASS: multitoque e perda de foco")
	quit()
