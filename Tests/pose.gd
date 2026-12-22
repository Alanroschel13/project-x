extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var hero=preload("res://warrior.gd").new()
	root.add_child(hero)
	var original_scale:Vector3=hero.scale
	for fps in [30,60,120]:
		var dt:float=1.0/fps
		for i in fps:
			hero.pose(dt,true,0,false)
			assert(hero.knees[0].rotation.x<0 and hero.knees[1].rotation.x<0)
			assert(hero.blade.global_transform.is_finite())
		for i in int(fps*.3):
			hero.pose(dt,true,0,true)
		assert(hero.scale.is_equal_approx(original_scale))
		assert(hero.body.rotation.x<-.4)
		for i in fps:
			hero.pose(dt,false,maxf(0,.48-i*dt),false)
		assert(is_zero_approx(hero.gait) and is_zero_approx(hero.crouch))
		assert(absf(hero.body.rotation.x)<.01)
	print("PASS: articulações, esquiva, ataque e repouso a 30, 60 e 120 Hz")
	quit()
