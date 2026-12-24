extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var node=load("res://main.tscn").instantiate()
	node.game.folder="user://class_test_%d_"%Time.get_ticks_usec()
	node.story_path="user://prologue_test_%d.cfg"%Time.get_ticks_usec()
	root.add_child(node)
	node.set_physics_process(false)
	assert(node.choosing_origin and not node.prologue.visible)
	var choice:=InputEventScreenTouch.new()
	choice.pressed=true
	choice.position=Vector2(965,640)
	node._input(choice)
	assert(node.villager==1 and node.prologue.resident==1)
	assert(node.selecting and node.prologue.visible)
	node._physics_process(7.6)
	assert(node.prologue.shot==1)
	var advance:=InputEventScreenTouch.new()
	advance.pressed=true
	advance.position=Vector2(640,410)
	node._input(advance)
	assert(node.prologue.shot==2)
	node._physics_process(6.6)
	assert(node.prologue.shot==3 and not node.story_seen)
	node._input(advance)
	assert(node.prologue.shot==4 and node.prologue.visible)
	node._physics_process(8.1)
	assert(node.prologue.shot==node.prologue.SEAL and not node.story_seen)
	assert(not node.prologue.resonance.playing)
	node._physics_process(8.1)
	node._physics_process(60.)
	node._input(advance)
	assert(node.prologue.deciding() and not node.prologue.resonance.playing)
	choice.position=node.prologue.OPTIONS[0].get_center()
	node._input(choice)
	assert(node.prologue.affinity==1)
	node._physics_process(5.6)
	assert(node.prologue.shot==node.prologue.REVEAL and not node.story_seen)
	assert(node.prologue.resonance.playing)
	node._physics_process(7.6)
	assert(not node.prologue.resonance.playing)
	assert(node.selecting and not node.prologue.visible and node.story_seen)
	var story:=ConfigFile.new()
	assert(story.load(node.story_path)==OK and story.get_value("opening","freixo_seen")==true)
	assert(story.get_value("opening","villager")==1 and story.get_value("opening","affinity1")==1)
	var initial=node.selection
	choice.position=node.GALLERY_BUTTON.get_center()
	node._input(choice)
	assert(node.enemy_page==0 and not node.view.visible)
	for i in 5:
		choice.position=node.gallery_tab(i).get_center()
		node._input(choice)
		assert(node.enemy_page==i and node.selecting)
	choice.position=node.BACK_BUTTON.get_center()
	node._input(choice)
	assert(node.enemy_page==-1 and node.view.visible and node.selection==initial and node.villager==1)
	var paths:=[]
	for i in [1,0,2,3,4]:
		assert(node.selecting)
		var tap:=InputEventScreenTouch.new()
		tap.pressed=true
		tap.position=Vector2(830,210+i*62)
		node._input(tap)
		node._physics_process(.016)
		assert(node.view.hero.job==i and node.villager==1 and node.view.hero.resident==1)
		var art=node.view.hero
		for side in 4:
			node.view.preview(side*PI/2,.016)
			assert(art.head.is_inside_tree() and art.blade.is_inside_tree())
			assert(node.view.cam.is_position_in_frustum(art.head.global_position))
			assert(node.view.cam.is_position_in_frustum(art.global_position))
			assert(art.global_basis.z.normalized().is_equal_approx(Vector3.BACK.rotated(Vector3.UP,side*PI/2)))
			assert(art.find_children("*","Sprite3D",true,false).is_empty())
		tap.position=Vector2(820,610)
		node._input(tap)
		var b=node.game
		assert(b.affinity==1)
		assert(not node.selecting and b.job==i and b.hp==b.Classes.HEALTH[i])
		assert(b.path() not in paths)
		paths.append(b.path())
		if i==4:
			b.mobs[1].pos=b.mobs[0].pos+Vector2(120,0)
		b.hero=Vector2(655,1450)
		b.tick(.016,Vector2.ZERO,true,false)
		assert((b.mobs[0].life<35)==(i in [2,3,4]))
		if i==4: assert(b.mobs[1].life==38)
		b.hero=Vector2(655,1140)
		b.delay=0
		var old:int=b.mobs[0].life
		b.tick(.016,Vector2.ZERO,true,false)
		assert(b.mobs[0].life<old)
		assert(not b.impacts.is_empty())
		assert(b.impact_serial>0 and b.impacts.back()[3]==b.mobs[0].kind)
		assert(b.mobs[0].flash>0. and not b.mobs[0].recoil.is_zero_approx())
		assert((b.swing>0)==(i in [0,1]))
		b.tick(.6,Vector2.ZERO,false,false)
		assert(b.impacts.is_empty() and b.swing==0)
		b.hero=b.START
		b.dirty=false
		tap.position=Vector2(74,60)
		node._input(tap)
	for i in 5:
		var b=node.Battle.new()
		b.folder=node.game.folder
		b.job=i
		b.xp=i*100
		b.dirty=true
		b.save()
		assert(not b.dirty)
	for i in 5:
		var b=node.Battle.new()
		b.folder=node.game.folder
		b.job=i
		b.load_slot(1)
		assert(b.xp==i*100)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(b.path()))
	assert(paths[0].ends_with("_1.cfg"))
	check_class_skills(node.Battle)
	var replay_touch:=InputEventScreenTouch.new()
	replay_touch.pressed=true
	replay_touch.position=node.PROLOGUE_BUTTON.get_center()
	node._input(replay_touch)
	assert(node.selecting and node.prologue.visible and node.prologue.shot==0)
	replay_touch.position=node.prologue.SKIP.get_center()
	node._input(replay_touch)
	assert(node.selecting and not node.prologue.visible and node.view.visible)
	choice.position=node.CHANGE.get_center()
	node._input(choice)
	assert(node.choosing_origin)
	choice.position=Vector2(320,640)
	node._input(choice)
	assert(node.prologue.visible and node.prologue.resident==0)
	for step in node.prologue.DECISION: node._input(advance)
	choice.position=node.prologue.OPTIONS[1].get_center()
	node._input(choice)
	assert(node.prologue.affinity==2)
	node._input(replay_touch)
	assert(story.load(node.story_path)==OK and story.get_value("opening","villager")==0)
	assert(story.get_value("opening","affinity0")==2 and story.get_value("opening","affinity1")==1)
	for mode in 3:
		var fight=node.Battle.new()
		fight.affinity=mode
		fight.rage=100
		fight.hero=fight.mobs[5].pos
		fight.action(3)
		assert(fight.mobs[5].life==[95,95,83][mode])
		assert(fight.guard==[0.,1.,0.][mode])
	node.enter()
	assert(node.view.hero.resident==0)
	check_tree(node,choice)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(node.story_path))
	print("PASS: prólogo, salto por toque, 5 classes, alcance e perfis separados")
	quit()


func check_class_skills(battle:Script):
	for job in 5:
		if job==3:
			check_support(battle)
			continue
		var b=battle.new()
		b.job=job
		b.rage=100
		b.hero=Vector2(832,1000)
		var origin:Vector2=b.hero
		var near:Vector2=origin+Vector2.RIGHT*[110,110,270,320,310][job]
		var offsets:=[Vector2(80,-140),Vector2(-120,0),Vector2(460,40),Vector2(350,90),Vector2(365,120)]
		b.mobs[0].pos=near
		b.mobs[1].pos=origin+offsets[job]
		b.mobs[2].pos=origin+Vector2(-500,300)
		b.mobs[5].pos=origin+Vector2(160,-88) if job==0 else Vector2(832,-1260)
		b.mobs[0].wind=.5
		b.mobs[5].wind=.5
		b.action(0)
		assert(b.mobs[0].life==35-[21,24,28,36,32][job] or (job==3 and b.mobs[0].life==0))
		assert(b.mobs[1].life==50-[21,0,18,0,20][job])
		assert(b.mobs[2].life==40)
		assert(b.rage==85 and b.cooldown[0]>0 and b.special_time>0)
		assert((b.shot>0)==(job in [2,4]))
		if job==0: assert(b.mobs[0].wind==0 and b.mobs[5].wind==.5 and b.guard>0)
		if job==3: assert(is_equal_approx(b.hero.distance_to(near),82.))
		else: assert(b.hero==origin)
		b.action(0)
		assert(b.rage==85)
		b.tick(.4,Vector2.ZERO,false,false)
		assert(b.special_time==0)
		var empty=battle.new()
		empty.job=job
		empty.hero=Vector2(1320,-400)
		empty.mobs.clear()
		empty.action(0)
		assert(empty.rage==30 and empty.cooldown[0]==0)

func check_support(battle:Script):
	var b=battle.new()
	b.job=3
	b.hero=Vector2(832,1000)
	b.hp=20
	b.rage=100
	b.mobs.clear()
	var origin:Vector2=b.hero
	b.action(0)
	assert(b.hp==55 and b.guard==2. and b.rage==85)
	assert(b.cooldown[0]==6. and b.hero==origin and b.special_time>0)
	b.action(0)
	assert(b.hp==55 and b.rage==85)
	b.cooldown[0]=0.
	b.hp=b.max_hp()-1
	b.action(0)
	assert(b.hp==b.max_hp())
	b.cooldown[0]=0.
	b.rage=14
	b.guard=0.
	b.action(0)
	assert(b.rage==14 and b.guard==0.)
	assert("support_" in b.path() and "class3_" not in b.path())
	b.rage=100
	b.hp=0
	b.action(0)
	assert(b.hp==0 and b.rage==100)
	b.hp=b.max_hp()
	b.hero=b.START
	b.action(0)
	assert(b.rage==100)

func check_tree(node,touch):
	var b=node.game
	b.xp=99
	b.mobs[0].reset()
	assert(not b.learn(0))
	b.hit(b.mobs[0],100)
	assert(b.rank()==2 and b.points()==1)
	touch.position=node.TREE_BUTTON.get_center()
	node._input(touch)
	assert(node.evolving)
	touch.position=node.talent_rect(0,2).get_center()
	node._input(touch)
	assert(b.dark==0)
	touch.position=node.talent_rect(0,0).get_center()
	node._input(touch)
	assert(b.dark==1 and not b.dirty and not b.learn(1))
	var reloaded=node.Battle.new()
	reloaded.folder=b.folder
	reloaded.job=b.job
	reloaded.load_slot(b.slot)
	assert(reloaded.dark==1 and reloaded.light==0 and reloaded.points()==0)
	touch.position=node.REFUND.get_center()
	node._input(touch)
	assert(b.points()==1 and b.dark==0)
	touch.position=node.BACK_BUTTON.get_center()
	node._input(touch)
	assert(not node.evolving)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b.path()))
	for side in 2:
		var fight=node.Battle.new()
		fight.xp=500
		for tier in 5: assert(fight.learn(side))
		assert(not fight.learn(side))
		fight.hp=40
		fight.rage=100
		var target= fight.mobs[5]
		fight.hero=target.pos+Vector2(250 if side==0 else 150,0)
		fight.action(3)
		if side==0:
			assert(target.life==72 and fight.hp==40)
		else:
			assert(target.life==90 and fight.hp==65 and fight.guard==2.)
