extends RefCounted

const Classes=preload("res://classes.gd")
var job:=1
var affinity:=0
var dark:=0
var light:=0
const TALENTS:=[
	[["Gume sombrio","+6 de dano no terceiro golpe."],["Espinhos","Guarda causa 15 de dano ao redor."],["Voragem","Especial gera 8 de Fúria."],["Sifão","Cura drena 20 de dano do alvo."],["Eclipse","Ruptura alcança 3 m e ganha 18 de dano."]],
	[["Alento","Terceiro golpe recupera 4 PV."],["Bastião","Guarda dura mais 1 segundo."],["Aurora","Especial protege por pelo menos 1 s."],["Renovar","Cura restaura 20 PV adicionais."],["Alvorada","Ruptura cura 25 PV e protege por 2 s."]]
]

func points() -> int:
	return rank()-1-dark-light

func learn(side:int) -> bool:
	if not safe() or not active() or points()<=0 or side not in [0,1]: return false
	if (dark if side==0 else light)>=5: return false
	if side==0: dark+=1
	else: light+=1
	dirty=true
	return true

func skill_name(i:int) -> String:
	if i==0: return Classes.SPECIAL[job]
	if i==1:
		if dark>=2 and light>=2: return "Égide"
		if dark>=2: return "Espinhos"
		if light>=2: return "Bastião"
		return "Guarda"
	if i==2:
		if dark>=4 and light>=4: return "Elo"
		if dark>=4: return "Sifão"
		if light>=4: return "Renovar"
		return "Cura"
	if dark==5: return "Eclipse"
	if light==5: return "Alvorada"
	return "Ruptura"

var training:=false
const IMPACT_LIFE:=.56
const RECOIL_TIME:=.22
const SHOT_LIFE:=.18
var impacts:Array=[]
var impact_serial:=0
var received_serial:=0
var hurt_time:=0.
var shot_start:=Vector2.ZERO
var swing:=0.0
var special_time:=0.0
var special_center:=Vector2.ZERO
var effect_skill:=-1
var effect_time:=0.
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
const DODGE_DURATION:=.30
const DODGE_COOLDOWN:=1.2
const MOVE_ACCELERATION:=3200.
const MOVE_BRAKE:=4600.
var dodge := 0.0
var dodge_direction:=Vector2.UP
var move_velocity:=Vector2.ZERO
var ground_speed:=0.0

func is_evading() -> bool:
	return dodge>DODGE_COOLDOWN-DODGE_DURATION

func evade_progress() -> float:
	return clampf((DODGE_COOLDOWN-dodge)/DODGE_DURATION,0.,1.)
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
	return folder + ("" if job==1 else "support_" if job==3 else "class%d_"%job) + str(slot) + ".cfg"

func load_slot(n:int) -> void:
	if dirty or not safe() or n < 1 or n > 3:
		return
	slot = n
	blocked = true
	var file := ConfigFile.new()
	dark=0
	light=0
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
		var talents=file.get_value("hero","talents",[0,0])
		if not talents is Array or talents.size()!=2: return
		for level in talents:
			if typeof(level)!=TYPE_INT or level<0 or level>5: return
		if talents[0]+talents[1]>floori(p[0]/100.): return
		dark=talents[0]
		light=talents[1]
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
	if training or blocked or not dirty:
		return
	var file := ConfigFile.new()
	file.set_value("hero","version",1)
	file.set_value("hero","talents",[dark,light])
	file.set_value("hero","progress",[xp,blade,coat])
	var tmp := path()+".tmp"
	if file.save(tmp)==OK:
		dirty=DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(path()))!=OK

const START:=Vector2(832,1950)
const BORDER:=1630.0
const FIELD_MIN:=Vector2(318,-1490)
const PRACTICE_START:=Vector2(832,690)
const FIELD_MAX:=Vector2(1346,2410)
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
	var recoil:=Vector2.ZERO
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

func setup_training():
	training=true
	hero=PRACTICE_START
	rage=100
	mobs.resize(3)
	var offsets:=[Vector2(10,-192),Vector2(142,-263),Vector2(-95,-348)]
	for i in mobs.size():
		var m:=mobs[i]
		m.home=hero+offsets[i]
		m.reset()

func safe() -> bool:
	return not training and hero.y>=BORDER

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

func shoot(destination:Vector2):
	shot=SHOT_LIFE
	shot_start=hero
	shot_end=destination

func hit(m:Mob,amount:int):
	if m.life<=0: return
	var damage:=mini(m.life,amount+power())
	if damage<=0: return
	impacts.append([m.pos,damage,IMPACT_LIFE,m.kind,special_time>0.])
	impact_serial+=1
	m.life-=damage
	m.flash=RECOIL_TIME
	m.recoil=hero.direction_to(m.pos)
	if m.recoil.is_zero_approx(): m.recoil=facing
	m.chasing=true
	m.returning=false
	if not m.life:
		m.wind=0
		m.chasing=false
		if training:
			m.respawn=1.6
			return
		m.respawn=45 if m.kind==5 else 25
		var previous_rank:=rank()
		xp=mini(900,xp+XP[m.kind])
		dirty=true
		message="%s   +%d XP"%[NAMES[m.kind],XP[m.kind]]
		notice=1.7
		if rank()>previous_rank:
			message="Nível %d · +1 ponto de evolução"%rank()
			notice=3.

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
			move_velocity=Vector2.ZERO
			ground_speed=0.
			notice=0
			special_time=0
			effect_time=0
			shot=0
			swing=0
			impacts.clear()
	elif not blocked:
		if i==1: blade=(blade+1)%mini(rank(),3)
		if i==2: coat=(coat+1)%mini(rank(),3)
		hp=max_hp()
		dirty=true

func action(i:int):
	if not active() or safe() or i<0 or i>3: return
	if cooldown[i]>0 or rage<COST[i] or is_evading(): return
	var radius:=300 if i==3 and dark==5 else 200
	var target:=nearest(Classes.SPECIAL_RANGE[job] if i==0 else radius)
	if (i==0 and job!=3 or i==3) and not target: return
	if i==2 and hp==max_hp(): return
	rage-=COST[i]
	cooldown[i]=6. if i==0 and job==3 else CD[i]
	effect_skill=i
	effect_time=.36
	match i:
		0:
			use_class_skill(target)
			if dark>=3: rage=mini(100,rage+8)
			if light>=3: guard=maxf(guard,1.)
		3:
			face_target(target)
			delay=.32
			special_time=Classes.SPECIAL_DURATION
			special_center=hero
			for m in mobs:
				if m.life>0 and m.pos.distance_to(hero)<=radius: hit(m,55+(12 if affinity==2 else 0)+(18 if dark==5 else 0))
			if affinity==1: guard=maxf(guard,1.)
			if light==5:
				guard=maxf(guard,2.)
				hp=mini(max_hp(),hp+25)
		1:
			guard=maxf(guard,2.5 if light>=2 else 1.5)
			if dark>=2:
				for m in mobs:
					if m.life>0 and m.pos.distance_to(hero)<=200: hit(m,15)
		2:
			hp=mini(max_hp(),hp+(50 if light>=4 else 30))
			if dark>=4 and target: hit(target,20)

func face_target(target:Mob):
	var direction:=hero.direction_to(target.pos)
	if direction!=Vector2.ZERO: facing=direction

func use_class_skill(target:Mob):
	if target: face_target(target)
	delay=.36
	special_time=Classes.SPECIAL_DURATION
	special_center=hero
	match job:
		0: # Impacto cancela ataques de inimigos comuns e protege o Tank.
			guard=maxf(guard,.55)
			for m in mobs:
				if m.life<=0 or hero.distance_to(m.pos)>Classes.SPECIAL_RANGE[job]: continue
				hit(m,21)
				if m.life>0 and m.kind!=5:
					m.wind=0
					m.rest=maxf(m.rest,.85)
		1: # Corte atinge o semicírculo à frente do Guerreiro.
			swing=.22
			for m in mobs:
				var offset:=m.pos-hero
				if m.life>0 and offset.length()<=Classes.SPECIAL_RANGE[job] and offset.dot(facing)>=0:
					hit(m,24)
		2: # Rajada atravessa alvos em uma faixa estreita.
			shoot(hero+facing*Classes.SPECIAL_RANGE[job])
			special_center=shot_end
			for m in mobs:
				var offset:=m.pos-hero
				var along:=offset.dot(facing)
				if m.life>0 and along>=0 and along<=Classes.SPECIAL_RANGE[job] and absf(offset.cross(facing))<=Classes.RAJADA_HALF_WIDTH:
					hit(m,28 if m==target else 18)
		3: # Amparo funciona mesmo sem alvo hostil.
			hp=mini(max_hp(),hp+35)
			guard=maxf(guard,2.)
			message="Amparo · vida restaurada e proteção por 2 s"
			notice=2.
		4: # Pulso detona no alvo e alcança quem estiver ao redor.
			shoot(target.pos)
			special_center=target.pos
			for m in mobs:
				if m.life>0 and m.pos.distance_to(special_center)<=Classes.PULSE_RADIUS:
					hit(m,32 if m==target else 20)

func update_mob(m:Mob,dt:float):
	m.flash-=dt
	if m.life==0:
		m.respawn-=dt
		if training:
			if m.respawn<=0: m.reset()
			return
		if m.respawn<=0 and hero.distance_to(m.home)>500: m.reset()
		return
	if training: return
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
			if dist<=152 and not is_evading() and guard<=0:
				hp=maxi(0,hp-(35 if furious else (28 if m.kind==4 else 20)))
				hurt_time=.23
				received_serial+=1
			m.rest=.6 if furious else 1.25
	elif dist>111:
		m.pos=m.pos.move_toward(hero,dt*(240 if furious else (264 if m.kind==3 else 152)))
		for other in mobs:
			if other!=m and other.life>0 and m.pos.distance_to(other.pos)<88:
				m.pos+=other.pos.direction_to(m.pos)*dt*95
	elif m.rest<=0:
		m.wind=.55

func tick(dt:float,axis:Vector2,attack:bool,evade:bool):
	ground_speed=0.
	hurt_time=maxf(0.,hurt_time-dt)
	if blocked: return
	for i in range(impacts.size()-1,-1,-1):
		impacts[i][2]-=dt
		if impacts[i][2]<=0: impacts.remove_at(i)
	if hp==0:
		move_velocity=Vector2.ZERO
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
	special_time=maxf(0.,special_time-dt)
	effect_time=maxf(0.,effect_time-dt)
	shot-=dt
	clock+=dt
	notice-=dt
	delay-=dt
	guard-=dt
	dodge-=dt
	for i in 4: cooldown[i]=maxf(0,cooldown[i]-dt)
	var input_vector:=axis.limit_length()
	if input_vector.length()<.12: input_vector=Vector2.ZERO
	if evade and dodge<=0:
		dodge=DODGE_COOLDOWN
		dodge_direction=input_vector.normalized() if input_vector!=Vector2.ZERO else facing
		move_velocity=Vector2.ZERO
	var rolling:=is_evading()
	var previous_position:=hero
	if rolling:
		facing=dodge_direction
		var speed:=lerpf(920.,440.,evade_progress())
		hero+=dodge_direction*speed*dt
	else:
		var desired_velocity:Vector2=input_vector*Classes.SPEED[job]
		move_velocity=move_velocity.move_toward(desired_velocity,dt*(MOVE_BRAKE if desired_velocity.is_zero_approx() else MOVE_ACCELERATION))
		if input_vector!=Vector2.ZERO and delay<.1: facing=input_vector.normalized()
		hero+=move_velocity*dt
	hero=hero.clamp(FIELD_MIN,FIELD_MAX)
	if training:
		hero=hero.clamp(Vector2(335,-280),Vector2(1329,990))
		rage=100
	elif safe(): hp=max_hp()
	if dt>0. and not rolling: ground_speed=hero.distance_to(previous_position)/dt
	if delay<-.6: combo=0
	if attack and not safe() and not rolling and delay<=0:
		combo=combo%3+1
		if job in [0,1]: swing=.22
		delay=Classes.RECOVERY[job]*(1.92 if combo==3 and job==1 else 1.0)
		var target:=nearest(Classes.RANGE[job])
		if target:
			face_target(target)
			if job in [2,3,4]:
				shoot(target.pos)
			if job==4:
				for victim in mobs:
					if victim!=target and victim.life>0 and victim.pos.distance_to(target.pos)<170:
						hit(victim,12)
			var damage:int=26 if combo==3 and job==1 else Classes.DAMAGE[job]
			if combo==3:
				if dark>=1: damage+=6
				if light>=1: hp=mini(max_hp(),hp+4)
			hit(target,damage)
			rage=mini(100,rage+10)
	for m in mobs:
		update_mob(m,dt)
		if hp==0:
			revive=2.0
			break
