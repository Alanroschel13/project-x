extends SceneTree
const Battle=preload("res://battle.gd")

func _initialize():
	var dodge_test=Battle.new()
	var start:Vector2=dodge_test.hero
	dodge_test.tick(1./60.,Vector2.ZERO,false,true)
	assert(dodge_test.is_evading() and dodge_test.hero.y<start.y)
	for i in 12: dodge_test.tick(1./60.,Vector2.RIGHT,false,false)
	assert(is_equal_approx(dodge_test.hero.x,start.x))
	assert(dodge_test.hero.y<start.y-140.)
	var b=Battle.new()
	b.folder="user://test_%d_"%Time.get_ticks_usec()
	b.load_slot(1)
	for frame in 600: b.tick(1./60.,Vector2.ZERO,false,false)
	assert(b.safe() and b.hp==100 and b.mobs.size()==6)
	for frame in 135: b.tick(1./60.,Vector2.UP,false,false)
	assert(b.mobs[0].chasing and b.mobs[1].chasing)
	for frame in 140: b.tick(1./60.,Vector2.DOWN,false,false)
	assert(b.safe() and not b.mobs[0].chasing and not b.mobs[1].chasing)
	b.hero=Vector2(820,1100)
	for i in 2:
		b.mobs[i].pos=b.hero+Vector2(100 if i else -100,0)
		b.mobs[i].returning=false
		b.mobs[i].wind=.01
	b.tick(.02,Vector2.ZERO,false,false)
	assert(b.hp==60)
	b.rage=100
	b.action(3)
	assert(b.xp==45 and b.mobs[0].life==0 and b.mobs[1].life==0)
	var old=b.hero
	b.tick(.05,Vector2.RIGHT,true,false)
	assert(b.hero.x>old.x and b.xp==45)
	b.hero=b.START
	for i in 1600: b.tick(1./60.,Vector2.ZERO,false,false)
	assert(b.mobs[0].life==35 and b.xp==45)
	b.hero=b.mobs[5].home
	for frame in 1200:
		b.tick(1./60.,Vector2.ZERO,false,false)
		if b.safe(): break
	assert(b.safe() and b.hp==100 and b.xp==45)
	b.hero=b.mobs[5].home+Vector2.DOWN*100
	b.rage=100
	b.hp=60
	for i in 4:
		b.action(i)
		assert(b.cooldown[i]>0)
	assert(b.mobs[5].life==71 and b.hp==90 and b.guard>0)
	b.hero=b.START
	b.xp=200
	for i in 2:
		b.equipment(1)
		b.equipment(2)
	b.save()
	var other=Battle.new()
	other.folder=b.folder
	other.load_slot(1)
	assert(other.hp==130 and other.xp==200 and other.power()==8)
	for i in [2,3]:
		other.load_slot(i)
		assert(other.hp==100 and other.xp==0)
	var file=FileAccess.open(b.path(),FileAccess.WRITE)
	file.store_string("[hero]\nversion=8\n")
	file.close()
	other.load_slot(1)
	assert(other.blocked)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b.path()))
	print("PASS: exploração, grupo, fuga, dano simultâneo, área, XP, retorno, perfis")
	quit()
