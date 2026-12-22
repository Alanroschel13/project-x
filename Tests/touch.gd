extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var node=load("res://main.tscn").instantiate()
	node.game.folder="user://touch_test_%d_"%Time.get_ticks_usec()
	root.add_child(node)
	node.set_physics_process(false)
	node.enter()
	check_training(node)
	var touch=InputEventScreenTouch.new()
	touch.pressed=true
	touch.position=Vector2(145,490)
	node._input(touch)
	for frame in 100: node._physics_process(1./60.)
	assert(not node.game.safe())
	touch.index=1
	touch.position=Vector2(1140,600)
	node._input(touch)
	touch.index=2
	touch.position=Vector2(1008,632)
	node._input(touch)
	node._physics_process(1./60.)
	assert(node.attacking and node.evading and node.game.hero.y<1400)
	node._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(node.fingers.is_empty())
	node.view.orbit(0.5)
	for i in 180: node._physics_process(1./60.)
	assert(absf(node.view.yaw-0.5)<0.01)
	assert(node.view.actors.size()==6 and node.view.actors[0].visible)
	assert(node.view.cam.is_position_in_frustum(node.view.hero.position+Vector3.UP))
	print("PASS: multitoque, foco, câmera independente e monstros simultâneos")
	quit()


func check_training(node):
	var campaign=node.game
	var start:Vector2=campaign.hero
	var xp:int=campaign.xp
	var enter_touch:=InputEventScreenTouch.new()
	enter_touch.pressed=true
	enter_touch.position=node.TRAINING_BUTTON.get_center()
	node._input(enter_touch)
	assert(node.game.training and node.game!=campaign)
	var practice=node.game
	var target=practice.mobs[0]
	var position:Vector2=target.pos
	var skill_touch:=InputEventScreenTouch.new()
	skill_touch.pressed=true
	skill_touch.position=node.ORBS[0]
	node._input(skill_touch)
	assert(target.life<practice.HP[1] and practice.xp==xp)
	practice.hit(target,1000)
	assert(target.life==0 and not practice.dirty)
	for i in 105: node._physics_process(1./60.)
	assert(target.life==practice.HP[1] and target.pos==position)
	node._input(enter_touch)
	assert(node.game==campaign and not node.game.training)
	assert(node.game.hero==start and node.game.xp==xp and node.fingers.is_empty())
