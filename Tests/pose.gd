extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	for resident in 2:
		for job in 5: check_hero(job,resident)
	print("PASS: 10 modelos, passada por distância, repouso, ataque e esquiva a 30, 60 e 120 Hz")
	quit()

func check_hero(job:int,resident:int):
	var hero=preload("res://hero.gd").new()
	hero.job=job
	hero.resident=resident
	root.add_child(hero)
	assert(hero.rest.has("tail")==(resident==1))
	assert(hero.blade.get_child_count()>0)
	var original_scale:Vector3=hero.scale
	for fps in [30,60,120]:
		var dt:float=1.0/fps
		for i in fps:
			hero.pose(dt,3.68,0.,false)
			assert(hero.knees[0].rotation.x<0 and hero.knees[1].rotation.x<0)
			assert(hero.blade.global_transform.is_finite())
		for i in int(fps*.3):
			hero.pose(dt,0.,0.,true,.5)
		assert(hero.scale.is_equal_approx(original_scale))
		assert(hero.body.rotation.x<-.4)
		for i in fps:
			hero.pose(dt,0.,maxf(0,.48-i*dt),false)
		assert(is_zero_approx(hero.gait) and is_zero_approx(hero.crouch))
		assert(absf(hero.body.rotation.x)<.01)
	var stopped_phase:float=hero.phase
	hero.pose(.016,0.,0.,false)
	assert(is_equal_approx(stopped_phase,hero.phase))
	hero.pose(.1,1.5,0.,false)
	assert(is_equal_approx(hero.phase,fposmod(stopped_phase+.15/hero.STRIDE_LENGTH[job],1.)))
	for key in hero.rest:
		assert(hero.rest[key][0].scale.is_equal_approx(Vector3.ONE))
	hero.free()
