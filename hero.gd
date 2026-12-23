extends Node3D

# Personagem esculpido a partir da arte (Tools/sculpt). O GLB traz as peças e
# as articulações com os mesmos nomes nas cinco classes; aqui ficam as poses.
const NAMES:=["tank","warrior","archer","support","mage"]
const MODELS:=[preload("res://Content/Heroes/tank.glb"),preload("res://Content/Heroes/warrior.glb"),preload("res://Content/Heroes/archer.glb"),preload("res://Content/Heroes/mage.glb"),preload("res://Content/Heroes/mage.glb")]
# Ângulos em graus. A pose parada repete a da ilustração frontal.
const STAND:=[
	{arm_r=[30,0,16],elbow_r=[34,0,-14],arm_l=[16,0,-16],elbow_l=[40,0,34],weapon=[0,14,0],head=[2,0,0],leg_r=[0,-14,10],leg_l=[0,14,-10]},
	{arm_r=[8,0,10],elbow_r=[18,0,0],arm_l=[6,0,-8],elbow_l=[18,0,0],weapon=[0,0,-8],head=[0,0,0],leg_r=[0,-8,5],leg_l=[0,8,-5]},
	{arm_r=[26,0,-14],elbow_r=[34,0,-26],arm_l=[30,0,-6],elbow_l=[34,0,4],weapon=[-24,0,118],offhand=[-10,0,-140],head=[0,0,0],leg_r=[0,-14,8],leg_l=[0,14,-8]},
	{arm_r=[8,0,24],elbow_r=[20,0,4],arm_l=[8,0,-24],elbow_l=[20,0,-4],weapon=[24,0,-148],offhand=[24,0,148],head=[4,0,0],leg_r=[4,-14,9],leg_l=[4,14,-9]},
	{arm_l=[30,0,-30],elbow_l=[66,0,0],arm_r=[36,0,30],elbow_r=[40,0,10],weapon=[0,0,-5],head=[0,0,0],leg_r=[0,-10,4],leg_l=[0,10,-4]}]
# Correndo, os braços seguem as poses laterais.
const RUN:=[
	{arm_r=[40,0,10],elbow_r=[44,0,-20],arm_l=[-20,0,-16],elbow_l=[50,0,10],weapon=[0,0,0]},
	{arm_r=[14,0,10],elbow_r=[52,0,-8],arm_l=[-24,0,-16],elbow_l=[52,0,0],weapon=[-62,0,10]},
	{arm_r=[26,0,-8],elbow_r=[52,0,-18],arm_l=[46,0,-6],elbow_l=[34,0,4],weapon=[-100,0,14],offhand=[0,-80,-14]},
	{arm_r=[-26,0,24],elbow_r=[30,0,0],arm_l=[-6,0,-24],elbow_l=[30,0,0],weapon=[-128,0,-16],offhand=[-110,0,16]},
	{arm_l=[30,0,-18],elbow_l=[62,0,0],arm_r=[-24,0,24],elbow_r=[34,0,0],weapon=[-16,0,-4]}]
const STRIDE_LENGTH:=[1.45,1.54,1.53,1.57,1.48]
const STANCE_FRACTION:=.57
const SWAY:=[.34,.55,.38,.45,.2]
var job:=1
var rig_root:Node3D
var body:Node3D
var head:Node3D
var cloth:Node3D
var blade:Node3D
var legs:Array[Node3D]=[]
var knees:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var elbows:Array[Node3D]=[]
var paint:=ShaderMaterial.new()
var rest:={}
var phase:=0.
var gait:=0.
var crouch:=0.
var clock:=0.
var previous_attack:=0.
var swing_time:=0.
var lean:=0.
const CLASS_SPEED=preload("res://classes.gd").SPEED

func _ready():
	var model:Node3D=MODELS[job].instantiate()
	add_child(model)
	preload("res://proportions.gd").apply(model,job)
	for key in ["root","body","head","cloth","weapon","offhand","arm_l","arm_r","elbow_l","elbow_r","leg_l","leg_r","knee_l","knee_r"]:
		var node:Node3D=model.find_child(key,true,false)
		if node==null and model.name==key: node=model
		if node==null and key=="offhand": continue
		assert(node!=null,"%s sem articulação %s"%[NAMES[job],key])
		rest[key]=[node,node.position]
	rig_root=rest.root[0]
	body=rest.body[0]
	head=rest.head[0]
	cloth=rest.cloth[0]
	blade=rest.weapon[0]
	for side in ["l","r"]:
		legs.append(rest["leg_"+side][0])
		knees.append(rest["knee_"+side][0])
		arms.append(rest["arm_"+side][0])
		elbows.append(rest["elbow_"+side][0])
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://ink.gdshader")
	paint.shader=preload("res://ink_art.gdshader")
	paint.next_pass=ink
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		var source:Material=mesh.mesh.surface_get_material(0)
		paint.set_shader_parameter("art",source.albedo_texture)
		if mesh.name.begins_with("head_eyes"):
			var eye:=ShaderMaterial.new()
			eye.shader=preload("res://ink_eye.gdshader")
			eye.set_shader_parameter("art",source.albedo_texture)
			mesh.material_override=eye
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else: mesh.material_override=paint
	pose(0.,0.,0.,false)

func turn(key:String,extra:=Vector3.ZERO):
	var a:Array=STAND[4 if job==3 else job].get(key,[0,0,0])
	var b:Array=RUN[4 if job==3 else job].get(key,a)
	var from:=Quaternion.from_euler(Vector3(a[0],a[1],a[2])*(PI/180.))
	var to:=Quaternion.from_euler(Vector3(b[0],b[1],b[2])*(PI/180.))
	rest[key][0].quaternion=from.slerp(to,gait)
	rest[key][0].rotation+=extra

func pose(dt:float,speed:float,attack:float,rolling:bool,roll_progress:=0.,turn_rate:=0.):
	var intensity:=clampf(speed/(CLASS_SPEED[job]/100.),0.,1.) if not rolling else 0.
	gait=move_toward(gait,intensity,dt*(9. if intensity>gait else 12.))
	crouch=move_toward(crouch,1. if rolling else 0.,dt*18)
	lean=lerpf(lean,clampf(turn_rate*.04,-.22,.22)*gait,1.-exp(-dt*12.))
	clock+=dt
	phase=fposmod(phase+(speed*dt/STRIDE_LENGTH[job]),1.)
	if attack>previous_attack+.02: swing_time=attack
	previous_attack=attack
	var progress:=1.-clampf(attack/maxf(.01,swing_time),0,1)
	var cut:=sin(PI*progress)
	var stride:=sin(TAU*phase)*gait
	var breath:=sin(clock*2.4)*(1.-gait)
	var dip:=sin(PI*roll_progress)*crouch if rolling else 0.
	# Lower the pelvis before solving the legs so the planted foot can extend.
	var pelvis_drop:=.095*gait+.022*gait*cos(TAU*2.*phase)+.18*dip
	rig_root.position=rest.root[1]-Vector3.UP*pelvis_drop
	for i in 2:
		pose_leg(i,pelvis_drop,dip)
	turn("arm_l",Vector3(.64*stride+.035*breath-.65*dip,0,.08*gait))
	turn("arm_r",Vector3(-.45*stride+.035*breath-.55*dip,0,-.08*gait))
	turn("elbow_l",Vector3(.18*absf(stride)+.75*dip,0,0))
	turn("elbow_r",Vector3(.14*absf(stride)+.75*dip,0,0))
	turn("head")
	if cut>0.: strike(progress,cut)
	aim("weapon",0 if job in [3,4] else 1,cut)
	aim("offhand",0,cut)
	body.rotation=Vector3(-.25*gait-.82*dip,.19*stride,lean+.066*stride)
	if job==1: body.rotation.y+=cut*(.48-progress)*2.
	elif job==0: body.rotation.x-=.32*cut
	elif job==2: body.rotation.y-=.4*cut
	body.position=rest.body[1]+Vector3(.035*stride,.017*breath+.022*gait*cos(TAU*2.*phase),0)
	head.rotation+=Vector3(.12*gait+.34*dip+.026*breath,-body.rotation.y*.62,-lean*.55)
	cloth.rotation=Vector3(-.06-SWAY[job]*gait-.27*dip-.055*sin(clock*3.1)-.14*stride,.08*sin(clock*2.3)+.18*stride-lean,.045*sin(clock*2.7)+.16*stride)

func pose_leg(index:int,pelvis_drop:float,dip:float):
	var leg:=legs[index]
	var knee:=knees[index]
	var cycle:=fposmod(phase+index*.5,1.)
	var lift:=0.
	var step:=0.
	var span:float=STRIDE_LENGTH[job]*STANCE_FRACTION
	if cycle<STANCE_FRACTION:
		# In stance, the foot moves back by the same distance the hero advances.
		step=span*(cycle/STANCE_FRACTION-.5)
	else:
		var recovery:=(cycle-STANCE_FRACTION)/(1.-STANCE_FRACTION)
		step=span*(.5-smoothstep(0.,1.,recovery))
		lift=.28*sin(PI*recovery)
	var upper:=absf(knee.position.y)
	var lower:=maxf(.2,leg.position.y-upper)
	var vertical:=maxf(.08,leg.position.y-pelvis_drop-lift*gait-.08*dip)
	var depth:=step*gait+(.16 if index==0 else -.19)*dip
	var reach:=clampf(Vector2(vertical,depth).length(),absf(upper-lower)+.002,upper+lower-.002)
	var joint_angle:=acos(clampf((reach*reach-upper*upper-lower*lower)/(2.*upper*lower),-1.,1.))
	var knee_angle:=-joint_angle
	var hip_angle:=atan2(-depth,vertical)-atan2(lower*sin(knee_angle),upper+lower*cos(knee_angle))
	var activity:=clampf(gait*2.+dip,0.,1.)
	turn("leg_l" if index==0 else "leg_r")
	leg.rotation=Vector3(lerpf(leg.rotation.x+.06,hip_angle,activity),leg.rotation.y*(1.-activity),leg.rotation.z*(1.-activity))
	knee.rotation.x=lerpf(-.12,knee_angle,activity)

# A arma parada é orientada no espaço do corpo; no golpe acompanha a mão.
func aim(key:String,side:int,cut:float):
	if not rest.has(key): return
	turn(key)
	var node:Node3D=rest[key][0]
	var hand:=(arms[side].basis*elbows[side].basis).orthonormalized()
	var held:=hand.inverse()*node.basis.orthonormalized()
	var swung:Basis=held if job in [0,3,4] else hand.inverse()*Basis.from_euler(Vector3(0,-1.45,0) if side==0 else Vector3(-1.5,0,.1)) if job==2 else Basis.from_euler(Vector3(-1.35,0,0))
	node.basis=held.slerp(swung,cut)

# Golpe por classe: corte, tiro ou explosão do cajado.
func strike(progress:float,cut:float):
	match job:
		0:
			arms[1].rotation=arms[1].rotation.lerp(Vector3(1.5,.1,-.25),cut)
			elbows[1].rotation=elbows[1].rotation.lerp(Vector3(.05,0,0),cut)
		1:
			var raise:=sin(PI*clampf(progress*2.,0,1))*(1. if progress<.5 else 0.)
			arms[1].rotation=arms[1].rotation.lerp(Vector3(1.5+.9*raise,(.5-progress)*1.9,.1),cut)
			elbows[1].rotation=elbows[1].rotation.lerp(Vector3(.25,0,0),cut)
			if job==3: arms[0].rotation=arms[0].rotation.lerp(Vector3(1.4,(progress-.5)*1.9,-.1),cut)
		2:
			arms[0].rotation=arms[0].rotation.lerp(Vector3(1.45,0,.15),cut)
			elbows[0].rotation=elbows[0].rotation.lerp(Vector3(.1,0,0),cut)
			arms[1].rotation=arms[1].rotation.lerp(Vector3(.75,-.2,.25),cut)
			elbows[1].rotation=elbows[1].rotation.lerp(Vector3(1.05,0,-.35),cut)
		3,4:
			arms[1].rotation.x+=.8*cut
			arms[0].rotation.x+=.9*cut
