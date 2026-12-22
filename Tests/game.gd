extends SceneTree

const Battle=preload("res://battle.gd")

func _initialize():
	var b=Battle.new()
	var arena=Battle.new()
	arena.advance()
	arena.enemy=Vector2(832,460)
	arena.hero=arena.enemy+Vector2(195,0)
	arena.strike=0.55
	for i in 240:
		var goal=Vector2(832,460)+Vector2.RIGHT.rotated(TAU*(i+1)/240.0)*195
		arena.tick(1./60.,(goal-arena.hero)*60/368,false,false)
		assert(arena.hero.distance_to(goal)<1.0)
	assert(arena.hp==100)
	b.folder="user://test_%d_"%Time.get_ticks_usec()
	b.load_slot(1)
	for n in range(1,6):
		b.advance()
		assert(b.wave==n)
		for frame in 1200:
			b.tick(1./60.,b.hero.direction_to(b.enemy) if b.hero.distance_to(b.enemy)>130 else Vector2.ZERO,true,false)
		assert(b.foe==0 and b.hp>0)
		b.save()
		assert(not b.dirty)
	assert(b.xp==200 and b.rank()==3)
	b.advance()
	for i in 2:
		b.action(1)
		b.action(2)
	b.save()
	var other=Battle.new()
	other.folder=b.folder
	other.load_slot(1)
	assert(other.hp==130 and other.xp==200 and other.power()==8)
	for i in [2,3]:
		other.load_slot(i)
		assert(other.hp==100 and other.xp==0)
	other.advance()
	for i in 1500: other.tick(1./60.,Vector2.ZERO,false,false)
	assert(other.hp==0)
	b.advance()
	b.enemy=b.hero
	b.foe=150
	b.hp=95
	b.rage=100
	for i in 4:
		b.action(i)
		assert(b.cooldown[i]>0)
	assert(b.rage==0 and b.hp==125 and b.foe==55 and b.guard>0)
	var file=FileAccess.open(b.path(),FileAccess.WRITE)
	file.store_string("[hero]\nversion=8\n")
	file.close()
	other.advance()
	other.load_slot(1)
	assert(other.blocked)
	other.advance()
	assert(other.wave==0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b.path()))
	print("PASS: cinco encontros, XP, equipamento, perfis, derrota, habilidades, formato inválido")
	quit()
