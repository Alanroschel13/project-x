extends RefCounted

const HP := [0,35,50,40,85,150]
const XP := [0,20,25,25,40,90]
const COST := [15,20,25,40]
const CD := [2.,4.,6.,5.]
const NAMES := ["Abrigo","Caranguejo de Bronze","Lanceiro Oco","Mariposa de Sal","Mestre das Correntes","Sineiro"]
var xp := 0
var blade := 0
var coat := 0
var wave := 0
var hp := 100
var foe := 0
var rage := 30
var hero := Vector2(715,605)
var enemy := Vector2(950,305)
var facing := Vector2.UP
var strike := 2.0
var dodge := 0.0
var guard := 0.0
var delay := 0.0
var combo := 0
var cooldown := [0.,0.,0.,0.]
var dirty := false
var slot := 1
var blocked := false
var folder := "user://warrior_"

func rank() -> int:
	return 1 + floori(xp / 100.0)

func max_hp() -> int:
	return 100 + 5*(rank()-1) + coat*10

func power() -> int:
	return rank()-1 + blade*3

func path() -> String:
	return folder + str(slot) + ".cfg"

func load_slot(n:int) -> void:
	if dirty or wave != 0 or n < 1 or n > 3:
		return
	slot = n
	blocked = true
	var file := ConfigFile.new()
	if FileAccess.file_exists(path()):
		if file.load(path()) != OK or file.get_value("hero","version",0) != 1:
			return
		var p = file.get_value("hero","progress",[])
		if not p is Array or p.size()!=3:
			return
		for value in p:
			if typeof(value)!=TYPE_INT or value<0:
				return
		if p[0]>900 or maxi(p[1],p[2])>mini(2,floori(p[0]/100.0)):
			return
		xp=p[0]
		blade=p[1]
		coat=p[2]
	else:
		xp=0
		blade=0
		coat=0
	hp=max_hp()
	blocked=false

func save() -> void:
	if blocked or not dirty:
		return
	var file := ConfigFile.new()
	file.set_value("hero","version",1)
	file.set_value("hero","progress",[xp,blade,coat])
	var tmp := path()+".tmp"
	if file.save(tmp)==OK:
		dirty=DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(path()))!=OK

func active() -> bool:
	return wave>0 and hp>0 and foe>0

func advance() -> void:
	if active() or blocked:
		return
	if hp==0 or wave==5:
		wave=0
		hp=max_hp()
		foe=0
		return
	wave+=1
	hp=mini(max_hp(),hp+20)
	foe=HP[wave]
	hero=Vector2(715,605)
	enemy=[Vector2.ZERO,Vector2(950,305),Vector2(530,330),Vector2(1070,420),Vector2(765,315),Vector2(858,320)][wave]
	facing=hero.direction_to(enemy)
	rage=30
	strike=2
	delay=0
	guard=0
	dodge=0
	combo=0
	cooldown=[0.,0.,0.,0.]

func damage(amount:int) -> void:
	foe=maxi(0,foe-amount-power())
	if foe==0:
		xp=mini(900,xp+XP[wave])
		dirty=true

func action(i:int) -> void:
	if i<0 or i>3:
		return
	if wave==0:
		if i==0:
			if dirty: save()
			else: load_slot(slot%3+1)
		elif not blocked and i<=2:
			if i==1: blade=(blade+1)%mini(rank(),3)
			if i==2: coat=(coat+1)%mini(rank(),3)
			hp=max_hp()
			dirty=true
		return
	if not active() or cooldown[i]>0 or rage<COST[i] or dodge>0.9:
		return
	var dist := hero.distance_to(enemy)
	if (i==0 and dist>280) or (i==3 and dist>200) or (i==2 and hp==max_hp()):
		return
	if i==0 or i==3: facing=hero.direction_to(enemy)
	rage-=COST[i]
	cooldown[i]=CD[i]
	match i:
		0: damage(24)
		1: guard=1.5
		2: hp=mini(max_hp(),hp+30)
		3: damage(55)

func floor_point(p:Vector2) -> Vector2:
	var y:=clampf(p.y,210,738)
	var inset:=maxf(0,300-y)*0.85+maxf(0,y-640)*1.15
	return Vector2(clampf(p.x,365+inset,1299-inset),y)

func tick(dt:float,axis:Vector2,attack:bool,evade:bool) -> void:
	if not active(): return
	delay-=dt
	dodge-=dt
	strike-=dt
	guard-=dt
	for i in 4: cooldown[i]=maxf(0,cooldown[i]-dt)
	if evade and dodge<=0: dodge=1.2
	var rolling := dodge>0.9
	if axis.length()>0.1: facing=axis.normalized()
	hero=floor_point(hero+axis.limit_length()*dt*(768 if rolling else 368))
	if hero.distance_to(enemy)<60:
		var away:=enemy.direction_to(hero)
		hero=floor_point(enemy+60*(away if away!=Vector2.ZERO else Vector2.DOWN))
	if delay < -0.6: combo=0
	if attack and not rolling and delay<=0:
		facing=hero.direction_to(enemy)
		combo=combo%3+1
		delay=0.48 if combo==3 else 0.25
		if hero.distance_to(enemy)<=176:
			damage(26 if combo==3 else 12)
			rage=mini(100,rage+10)
	if foe==0: return
	var furious := wave==5 and foe<=75
	if strike>0.55 and hero.distance_to(enemy)>96:
		enemy=enemy.move_toward(hero,dt*(240 if furious else (264 if wave==3 else 152)))
	if strike<=0:
		if not rolling and guard<=0 and hero.distance_to(enemy)<=152:
			hp=maxi(0,hp-(35 if furious else (28 if wave==4 else 20)))
		strike=1.15 if furious else 1.8
