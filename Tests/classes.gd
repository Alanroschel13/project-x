extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var node=load("res://main.tscn").instantiate()
	node.game.folder="user://class_test_%d_"%Time.get_ticks_usec()
	root.add_child(node)
	node.set_physics_process(false)
	var paths:=[]
	for i in [1,0,2,3,4]:
		assert(node.selecting)
		var tap:=InputEventScreenTouch.new()
		tap.pressed=true
		tap.position=Vector2(830,210+i*62)
		node._input(tap)
		node._physics_process(.016)
		assert(node.view.hero.job==i)
		var art=node.view.hero
		for side in 4:
			node.view.preview(side*PI/2,.016)
			assert(art.head.is_inside_tree() and art.blade.is_inside_tree())
			assert(art.global_basis.z.normalized().is_equal_approx(Vector3.BACK.rotated(Vector3.UP,side*PI/2)))
			assert(art.find_children("*","Sprite3D",true,false).is_empty())
		tap.position=Vector2(820,610)
		node._input(tap)
		var b=node.game
		assert(not node.selecting and b.job==i and b.hp==b.Classes.HEALTH[i])
		assert(b.path() not in paths)
		paths.append(b.path())
		if i==4:
			b.mobs[1].pos=b.mobs[0].pos+Vector2(120,0)
		b.hero=Vector2(655,1450)
		b.tick(.016,Vector2.ZERO,true,false)
		assert((b.mobs[0].life<35)==(i in [2,4]))
		if i==4: assert(b.mobs[1].life==38)
		b.hero=Vector2(655,1140)
		b.delay=0
		var old:int=b.mobs[0].life
		b.tick(.016,Vector2.ZERO,true,false)
		assert(b.mobs[0].life<old)
		assert(not b.impacts.is_empty())
		assert((b.swing>0)==(i in [0,1,3]))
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
	print("PASS: seleção por toque, 5 classes, alcance e perfis separados")
	quit()
