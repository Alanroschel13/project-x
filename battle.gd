extends RefCounted

const Classes=preload("res://classes.gd")
var job:=1
var impacts:Array=[]
var swing:=0.0
var shot:=0.0
var shot_end:=Vector2.ZERO
const HP := [0,35,50,40,85,150]
const XP := [0,20,25,25,40,90]
const COST := [15,20,25,40]
const CD := [2.,4.,6.,5.]
const NAMES := ["Abrigo","Caranguejo de Bronze","Lanceiro Oco","Mariposa de Sal","Mestre das Correntes","Sineiro"]
var xp := 0
var blade := 0
var coat := 0
var hp := 100
var rage := 30
var hero := Vector2(832,1950)
var facing := Vector2.UP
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
	return Classes.HEALTH[job] + 5*(rank()-1) + coat*10

func power() -> int:
	return rank()-1 + blade*3

func path() -> String:
	return folder + ("" if job==1 else "class%d_"%job) + str(slot) + ".cfg"

func load_slot(n:int) -> void:
	if dirty or not safe() or n < 1 or n > 3:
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

const START:=Vector2(832,1950)
const BORDER:=1630.0
class Mob:
	var kind:int
	var home:Vector2
	var pos:Vector2
	var life:int
	var chasing:=false
	var returning:=false
	var wind:=0.0
	var rest:=0.0
	var respawn:=0.0
	var flash:=0.0
	func _init(k:int,p:Vector2):
		kind=k
		home=p
		pos=p
		life=HP[k]
	func reset():
		life=HP[kind]
		pos=home
		chasing=false
		returning=false
		wind=0
		rest=0
		flash=0
		respawn=0

var mobs:Array[Mob]=[]
var clock:=0.0
var revive:=0.0
var message:=""
var notice:=0.0

func _init():
	for row in [[1,655,1050],[2,978,948],[3,1200,342],[1,490,55],[4,810,-513],[5,832,-1260]]:
		mobs.append(Mob.new(row[0],Vector2(row[1],row[2])))

func safe() -> bool:
	return hero.y>=BORDER

func active() -> bool:
	return hp>0 and not blocked

func nearest(radius:float) -> Mob:
	var best:Mob
	for m in mobs:
		var d:=hero.distance_to(m.pos)
		if m.life>0 and d<=radius:
			radius=d
			best=m
	return best

func hit(m:Mob,amount:int):
	impacts.append([m.pos,mini(m.life,amount+power()),.56])
	m.life=maxi(0,m.life-amount-power())
	m.flash=.14
	m.chasing=true
	m.returning=false
	if not m.life:
		m.wind=0
		m.chasing=false
		m.respawn=45 if m.kind==5 else 25
		xp=mini(900,xp+XP[m.kind])
		dirty=true
		message="%s   +%d XP"%[NAMES[m.kind],XP[m.kind]]
		notice=1.7

func equipment(i:int):
	if not safe() or hp<=0: return
	if i==0:
		if dirty: save()
		else:
			load_slot(slot%3+1)
			for m in mobs: m.reset()
			rage=30
			cooldown=[0.,0.,0.,0.]
			guard=0
			delay=0
			dodge=0
			notice=0
	elif not blocked:
		if i==1: blade=(blade+1)%mini(rank(),3)
		if i==2: coat=(coat+1)%mini(rank(),3)
		hp=max_hp()
		dirty=true

func action(i:int):
	if not active() or safe() or i<0 or i>3: return
	if cooldown[i]>0 or rage<COST[i] or dodge>.9: return
	var target:=nearest(maxi(280,Classes.RANGE[job]) if i==0 else 200)
	if (i==0 or i==3) and not target: return
	if i==2 and hp==max_hp(): return
	rage-=COST[i]
	cooldown[i]=CD[i]
	match i:
		0,3:
			facing=hero.direction_to(target.pos)
			delay=.32
			for m in mobs:
				if m.life<=0: continue
				var offset:=m.pos-hero
				if i==3 and offset.length()<=200: hit(m,55)
				elif i==0 and offset.length()<=maxi(280,Classes.RANGE[job]) and facing.dot(offset.normalized())>=0: hit(m,24)
		1: guard=1.5
		2: hp=mini(max_hp(),hp+30)

func update_mob(m:Mob,dt:float):
	m.flash-=dt
	if m.life==0:
		m.respawn-=dt
		if m.respawn<=0 and hero.distance_to(m.home)>500: m.reset()
		return
	var dist:=m.pos.distance_to(hero)
	if m.chasing and (safe() or dist>720 or hero.distance_to(m.home)>890):
		m.chasing=false
		m.returning=true
		m.wind=0
	if m.returning:
		m.pos=m.pos.move_toward(m.home,dt*330)
		if m.pos==m.home: m.reset()
		return
	if not m.chasing:
		if not safe() and dist<435:
			m.chasing=true
		else:
			var t:=clock*.67+m.kind
			m.pos=m.pos.move_toward(m.home+Vector2(cos(t)*89,sin(t)*62),dt*65)
			return
	var furious:=m.kind==5 and m.life<=75
	m.rest-=dt
	if m.wind>0:
		m.wind-=dt
		if m.wind<=0:
			if dist<=152 and dodge<=.9 and guard<=0:
				hp=maxi(0,hp-(35 if furious else (28 if m.kind==4 else 20)))
			m.rest=.6 if furious else 1.25
	elif dist>111:
		m.pos=m.pos.move_toward(hero,dt*(240 if furious else (264 if m.kind==3 else 152)))
		for other in mobs:
			if other!=m and other.life>0 and m.pos.distance_to(other.pos)<88:
				m.pos+=other.pos.direction_to(m.pos)*dt*95
	elif m.rest<=0:
		m.wind=.55

func tick(dt:float,axis:Vector2,attack:bool,evade:bool):
	if blocked: return
	if hp==0:
		revive-=dt
		if revive<=0:
			hero=START
			hp=max_hp()
			rage=30
			facing=Vector2.UP
			for m in mobs:
				if m.life>0: m.reset()
		return
	swing=maxf(0.,swing-dt)
	for i in range(impacts.size()-1,-1,-1):
		impacts[i][2]-=dt
		if impacts[i][2]<=0: impacts.remove_at(i)
	shot-=dt
	clock+=dt
	notice-=dt
	delay-=dt
	guard-=dt
	dodge-=dt
	for i in 4: cooldown[i]=maxf(0,cooldown[i]-dt)
	if evade and dodge<=0: dodge=1.2
	var rolling:=dodge>.9
	if axis.length()>.12 and (delay<.1 or rolling): facing=axis.normalized()
	hero=(hero+axis.limit_length()*dt*(768 if rolling else Classes.SPEED[job])).clamp(Vector2(318,-1490),Vector2(1346,2410))
	if safe(): hp=max_hp()
	if delay<-.6: combo=0
	if attack and not safe() and not rolling and delay<=0:
		combo=combo%3+1
		if job in [0,1,3]: swing=.22
		delay=Classes.RECOVERY[job]*(1.92 if combo==3 and job==1 else 1.0)
		var target:=nearest(Classes.RANGE[job])
		if target:
			facing=hero.direction_to(target.pos)
			if job in [2,4]:
				shot=.18
				shot_end=target.pos
			if job==4:
				for victim in mobs:
					if victim!=target and victim.life>0 and victim.pos.distance_to(target.pos)<170:
						hit(victim,12)
			hit(target,26 if combo==3 and job==1 else Classes.DAMAGE[job])
			rage=mini(100,rage+10)
	for m in mobs:
		update_mob(m,dt)
		if hp==0:
			revive=2.0
			break
