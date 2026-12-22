extends Node3D

const Form=preload("res://forms.gd")
const Classes=preload("res://classes.gd")
var job:=1
var SKIN := Color("b36036")
var DARK := Color("392b38")
var TEAL := Color("1f7082")
var GOLD := Color("ffb52e")
const BOOT := Color("723e2b")
var legs:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var cloth:=Node3D.new()
var phase:=0.0
var gait:=0.0
var crouch:=0.0
var clock:=0.0
var previous_attack:=0.0
var swing_time:=0.0
var knees:Array[Node3D]=[]
var elbows:Array[Node3D]=[]
var blade:=Node3D.new()
var body:=Node3D.new()
var head:=Node3D.new()
var materials:={}
var shape:=SphereMesh.new()
var block:=BoxMesh.new()

func part(parent:Node3D,pos:Vector3,size:Vector3,col:Color,angle:=0.0,square:=false) -> MeshInstance3D:
	var limb:=MeshInstance3D.new()
	limb.mesh=block if square else shape
	if not materials.has(col):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://enamel.gdshader")
		mat.set_shader_parameter("pigment",col)
		materials[col]=mat
	limb.material_override=materials[col]
	limb.scale=size
	limb.position=pos
	limb.rotation.z=angle
	parent.add_child(limb)
	return limb

func _ready():
	SKIN=Classes.SKIN[job]
	TEAL=Classes.COLOR[job]
	DARK=Classes.HAIR[job]
	GOLD=Classes.TRIM[job]
	var width:float=[1.14,.96,.84,.88,.89][job]
	scale=Vector3(width*1.10,1.01,width*1.10)
	shape.radial_segments=12
	shape.rings=6
	add_child(body)
	body.position.y=.91
	body.add_child(head)
	head.position.y=.88
	head.scale=Vector3.ONE*1.12
	# Tapered breastplate and waist.
	Form.loft(body,[[0,-.104,0,.31,.19],[0,.1,0,.266,.186],[0,.39,0,.397,.234],[0,.54,0,.38,.19],[0,.64,0,.18,.15]],TEAL,16)
	Form.loft(body,[[0,.025,0,.31,.213],[0,.138,0,.301,.207]],BOOT,16)
	part(body,Vector3(0,.08,-.21),Vector3(.14,.104,.04),GOLD,0,true)
	for side in [-1,1]:
		part(body,Vector3(.143*side,.369,-.205),Vector3(.355,.055,.033),Color("c98d41"),-.48*side,true)
		part(body,Vector3(.15*side,.25,-.199),Vector3(.325,.023,.033),Color("b67a34"),-.40*side,true)
		var flap:=Node3D.new()
		body.add_child(flap)
		flap.position=Vector3(side*.224,.03,.127)
		flap.rotation.z=side*.22
		for i in 3:
			var y:=i*.09-.226
			Form.loft(flap,[[0,y,0,.157,.122],[0,y+.126,0,.135,.094]],TEAL.lightened(i*.04),8)
			Form.loft(flap,[[0,y,0,.159,.125],[0,y+.014,0,.157,.122]],Color("cc863d"),8)
		part(body,Vector3(side*.135,.32,.219),Vector3(.36,.071,.035),BOOT,side*.63,true)
	part(body,Vector3(0,.24,.25),Vector3(.12,.12,.03),GOLD,PI/4,true)
	part(body,Vector3(0,.24,.274),Vector3(.069,.069,.02),TEAL,PI/4,true)
	part(body,Vector3(-.252,.076,.199),Vector3(.182,.166,.127),BOOT,-.1,true)
	part(body,Vector3(-.252,.114,.267),Vector3(.184,.076,.022),Color("98512e"),-.1,true)
	part(body,Vector3(0,.307,-.239),Vector3(.087,.087,.022),GOLD,PI/4,true)
	part(body,Vector3(0,.307,-.254),Vector3(.052,.052,.015),TEAL,PI/4,true)
	build_head()
	for s in [-1,1]:
		var leg:=joint(self,Vector3(.181*s,.909,0))
		legs.append(leg)
		Form.loft(leg,[[0,-.405,0,.116,.123],[0,-.308,0,.157,.16],[0,-.17,0,.166,.164],[0,.03,0,.132,.14]],Color("ffe3b2") if job==1 else Color("594759"))
		var knee:=joint(leg,Vector3(0,-.39,0))
		knees.append(knee)
		part(knee,Vector3.ZERO,Vector3(.245,.213,.26),BOOT)
		Form.loft(knee,[[0,-.45,0,.112,.115],[0,-.28,0,.108,.11],[0,-.044,0,.144,.145]],BOOT)
		for h in [-.109,-.29]:
			part(knee,Vector3(0,h,0),Vector3(.292,.067,.298),Color("a8683a"))
		part(knee,Vector3(0,-.412,-.054),Vector3(.30,.235,.44),BOOT)
		part(knee,Vector3(0,-.48,-.054),Vector3(.30,.081,.441),Color("321e23"))
		var arm:=joint(body,Vector3(.386*s,.482,0))
		arms.append(arm)
		part(arm,Vector3(0,-.176,0),Vector3(.269,.35,.292),Color("ffe3b2") if job==1 else SKIN)
		Form.loft(arm,[[0,-.122,0,.181,.219],[0,-.006,0,.173,.2],[0,.079,0,.115,.14],[0,.109,0,.003,.003]],TEAL.lightened(.07))
		Form.loft(arm,[[0,-.128,0,.183,.22],[0,-.102,0,.184,.221]],GOLD)
		part(arm,Vector3(.093,-.052,.171),Vector3.ONE*.046,GOLD)
		for x in [-.09,0,.09]:
			part(arm,Vector3(x,-.052,-.211+absf(x)*.25),Vector3.ONE*.041,GOLD)
		var elbow:=joint(arm,Vector3(0,-.315,0))
		elbows.append(elbow)
		Form.loft(elbow,[[0,-.273,0,.083,.088],[0,-.064,0,.135,.129],[0,0,0,.094,.11]],BOOT)
		part(elbow,Vector3(0,-.079,0),Vector3(.274,.048,.264),Color("c2873d"))
		part(elbow,Vector3(0,-.302,0),Vector3(.19,.226,.221),Color("553024"))
		if s==1:
			elbow.add_child(blade)
			blade.position=Vector3(0,-.30,0)
			if job in [0,1,3]:
				part(blade,Vector3.ZERO,Vector3(.077,.56,.077),BOOT,0,true)
				part(blade,Vector3(0,.198,0),Vector3(.52,.1,.14),GOLD,0,true)
				Form.loft(blade,[[0,.22,0,.12,.04],[0,.34,0,.174,.062],[0,.39,0,.14,.05],[0,1.22,0,.143,.05],[0,1.535,0,.001,.001]],Color("ffd075"),4)
				for side in [-1,1]:
					Form.loft(blade,[[0,.24,.038*side,.012,.01],[0,.39,.043*side,.081,.019],[0,1.16,.043*side,.066,.019],[0,1.36,.023*side,.002,.002]],Color("ac5b25"),4)
					part(blade,Vector3(0,.195,.082*side),Vector3(.135,.135,.045),TEAL,PI/4,true)
					part(blade,Vector3(0,.195,.11*side),Vector3(.078,.078,.012),GOLD,PI/4,true)
	part(body,Vector3(0,.587,0),Vector3(.767,.211,.621),GOLD if job==1 else TEAL,-.12)
	part(body,Vector3(0,.637,0),Vector3(.697,.148,.576),Color("fc8b11") if job==1 else TEAL.lightened(.14),.14)
	build_kit()
	costume()
	body.add_child(cloth)
	if job!=1:
		cloth.position=Vector3(0,.55,.245)
		var hem:float=[-1.07,0.,-.87,-1.15,-1.21][job]
		Form.loft(cloth,[[0,hem,.265,.46,.083],[0,-.51,.14,.36,.077],[0,0,0,.305,.067]],TEAL,16)
		Form.loft(cloth,[[0,hem,.265,.467,.092],[0,hem+.047,.254,.462,.091]],Color("d09545"),16)
		for s in [-1,1]:
			part(cloth,Vector3(.084*s,hem+.231,.31),Vector3(.039,.272,.027),GOLD,-s*.66,true)
		part(cloth,Vector3(0,hem+.35,.283),Vector3(.127,.127,.037),GOLD,PI/4,true)
		return
	cloth.position=Vector3(-.115,.59,.248)
	Form.loft(cloth,[[-1.07,-.28,.33,.002,.003],[-.87,-.13,.265,.098,.024],
		[-.61,-.014,.128,.132,.037],[-.36,-.06,.092,.11,.032],[0,0,0,.07,.07]],GOLD,8,0)
	Form.loft(cloth,[[-.73,-.498,.12,.004,.003],[-.56,-.36,.12,.067,.03],
		[-.285,-.18,.105,.106,.03],[0,0,0,.08,.04]],Color("ee7809"),8,0)

func joint(parent:Node3D,at:Vector3) -> Node3D:
	var bone:=Node3D.new()
	parent.add_child(bone)
	bone.position=at
	return bone

func build_head():
	var hair:=joint(head,Vector3(0,-1.63,0))
	part(hair,Vector3(0,1.63,0),Vector3(.64,.66,.61),SKIN)
	part(hair,Vector3(0,1.8,.04),Vector3(.76,.67,.71),DARK)
	for layer in 2:
		var count:=12-layer*3
		for i in count:
			var a:=TAU*(i+.42*layer)/count
			var r:=Vector3(sin(a),0,cos(a))
			var t:=Vector3(r.z,0,-r.x)
			var end:=1.52+.086*sin(i*4.4)+.21*layer+.33*maxf(-r.z,0)
			var pt:=r*(.455+.078*cos(i*7.4))+t*.12
			var mid:=r*.37+t*.06
			var rows:=[[pt.x,end,pt.z,.002,.002],[mid.x,end+.117,mid.z,.129,.119],
				[r.x*.29,1.89+layer*.095,r.z*.29,.168,.147],
				[r.x*.15,2.042+layer*.062,r.z*.17,.107,.107],[0,2.07,0,.002,.002]]
			Form.loft(hair,rows,DARK.lightened(.078*((i+layer)%4)),7)
	for i in 5:
		var z:float=(i-2)*.109
		Form.loft(hair,[[-.31,1.98,z,.02,.02],[-.12,2.046,z,.128,.13],
			[.066,2.13,z,.097,.094],[.21,2.28-.064*i,z+.02,.002,.002]],DARK.lightened(.032*i),8,0)
	for s in [-1,1]:
		part(head,Vector3(s*.135,-.02,-.282),Vector3(.171,.094,.065),Color("fff3de"))
		part(head,Vector3(s*.125,-.019,-.309),Vector3(.10,.092,.044),Color("241525"))
		part(head,Vector3(s*.113,.006,-.329),Vector3.ONE*.017,Color.WHITE)
		part(head,Vector3(s*.139,.043,-.329),Vector3(.21,.057,.062),Color("392330"),s*.37)
		part(head,Vector3(s*.315,-.066,0),Vector3(.113,.17,.114),SKIN)
		part(head,Vector3(s*.326,-.162,0),Vector3(.074,.112,.079),GOLD)
	part(head,Vector3(0,-.138,-.277),Vector3(.115,.018,.039),DARK)

func pose(dt:float,walking:bool,attack:float,rolling:bool):
	gait=move_toward(gait,1.0 if walking else 0.0,dt*9)
	crouch=move_toward(crouch,1.0 if rolling else 0.0,dt*12)
	clock+=dt
	phase+=dt*(9.8+3*crouch)*gait
	if attack>previous_attack+.02:
		swing_time=attack
	previous_attack=attack
	var progress:=1.-clampf(attack/maxf(.01,swing_time),0,1)
	var cut:=sin(PI*progress)
	var stride:=sin(phase)*gait
	var lift:=maxf(0.,cos(phase))*gait
	for i in 2:
		var sign_side:=2*i-1
		var bend:=.16+.9*crouch+.86*maxf(0.,cos(phase)*sign_side)*gait
		legs[i].rotation=Vector3(.5*bend+.48*stride*sign_side,0,sign_side*.09)
		knees[i].rotation.x=-bend
		arms[i].rotation.z=sign_side*(.22+.08*gait)
	arms[0].rotation.x=-.11+.48*stride+.5*cut
	arms[1].rotation.x=.08-.18*stride+1.13*cut
	arms[1].rotation.y=.19+cut*(progress-.5)*3.9
	elbows[0].rotation.x=.43+.6*gait
	elbows[1].rotation.x=.54+.23*gait
	blade.rotation=Vector3(-1.42-.54*cut,.19,-.99+.45*cut)
	if job in [2,4]:
		blade.rotation=Vector3(-.54+.25*cut,0,-.56)
		arms[1].rotation.x=.08+.28*cut
		elbows[1].rotation.x=.55
	body.rotation=Vector3(-.085*gait-.53*crouch,-.12+.123*stride+cut*(progress-.48)*2.1,.039*stride)
	body.position.y=.91+.006*sin(clock*3)-.028*lift
	head.rotation.y=-body.rotation.y*.52
	head.rotation.x=.015+.06*gait+.3*crouch
	cloth.rotation.y=.35+.132*sin(clock*4)+.74*gait
	cloth.rotation.z=.08+.082*sin(clock*5)-.26*gait
	if job!=1:
		cloth.rotation=Vector3(-.035-.36*gait-.04*sin(clock*4),.08*stride,.06*stride)
	position.y=-.122*crouch-.064*stride*stride

func build_kit():
	var left:=joint(elbows[0],Vector3(0,-.30,0))
	match job:
		0:
			blade.scale=Vector3.ONE*.71
			left.rotation.x=-.51
			for i in 3:
				var size:=1.-.1*i
				var plate:=joint(left,Vector3(-.06,.11,-.16-.045*i))
				plate.scale=Vector3(size,size,1)
				Form.loft(plate,[[0,-.62,0,.01,.02],[0,-.32,0,.36,.08],[0,.35,0,.43,.09],[0,.51,0,.02,.02]], [GOLD,BOOT,TEAL][i],8)
			part(left,Vector3(-.06,.15,-.365),Vector3(.24,.24,.04),GOLD,PI/4,true)
			for arm in arms: arm.scale=Vector3.ONE*1.12
			part(head,Vector3(0,.52,.21),Vector3(.33,.31,.36),DARK)
		2:
			for s in [-1,1]:
				var branch:=joint(blade,Vector3.ZERO)
				branch.scale.y=s
				Form.loft(branch,[[0,0,0,.043,.04],[.14,.39,0,.044,.044],[.19,.59,0,.037,.04],[.05,.85,0,.031,.025],[-.04,.96,0,.004,.003]],GOLD)
			part(blade,Vector3(-.049,0,0),Vector3(.012,1.9,.012),Color.WHITE,0,true)
			blade.scale=Vector3.ONE*.87
			var quiver:=joint(body,Vector3(-.04,.34,.27))
			quiver.rotation.z=-.52
			Form.loft(quiver,[[0,-.34,0,.088,.09],[0,.32,0,.13,.12]],BOOT)
			for i in 4:
				part(quiver,Vector3(i*.048-.07,.45,0),Vector3(.02,.44,.02),GOLD,0,true)
				part(quiver,Vector3(i*.048-.07,.66,0),Vector3(.047,.16,.05),TEAL)
			part(head,Vector3(0,.12,.47),Vector3(.34,.74,.33),DARK).rotation.x=-.62
		3:
			blade.scale=Vector3(.61,.49,.6)
			var second:=blade.duplicate()
			left.add_child(second)
			second.position=Vector3.ZERO
			second.rotation=Vector3(-1.4,0,1.04)
			part(head,Vector3(0,-.143,-.14),Vector3(.647,.285,.437),Color("24182e"))
			Form.loft(head,[[0,-.26,.17,.39,.3],[0,.14,.09,.56,.49],[0,.44,.07,.47,.445],[0,.68,.29,.004,.004]],TEAL)
		4:
			part(blade,Vector3(0,.14,0),Vector3(.064,1.87,.064),BOOT,0,true)
			for s in [-1,1]:
				part(blade,Vector3(.125*s,1.14,0),Vector3(.058,.39,.066),GOLD,-s*.48,true)
			Form.loft(blade,[[0,1.13,0,.001,.001],[0,1.35,0,.132,.132],[0,1.62,0,.003,.003]],GOLD,6)
			Form.loft(body,[[0,-.71,0,.46,.34],[0,-.62,0,.455,.33],[0,.045,0,.31,.222]],TEAL)
			Form.loft(body,[[0,-.715,0,.465,.346],[0,-.67,0,.463,.343]],GOLD)
			for s in [-1,1]:
				part(head,Vector3(.333*s,-.23,.15),Vector3(.167,.93,.235),DARK)

func costume():
	var brass:=Color("f5ad42")
	var leather:=Color("4c2927")
	var ivory:=Color("ffdda2")
	for s in [-1,1]:
		var skirt:=joint(body,Vector3(.164*s,.042,-.16))
		skirt.rotation.z=.32*s
		Form.loft(skirt,[[0,-.27,-.075,.16,.061],[0,0,0,.132,.06]],TEAL)
		Form.loft(skirt,[[0,-.276,-.075,.164,.064],[0,-.247,-.07,.164,.064]],brass)
		part(skirt,Vector3(0,-.192,-.125),Vector3.ONE*.049,brass)
		part(body,Vector3(s*.215,.075,-.157),Vector3(.116,.14,.088),leather,.1*s,true)
		part(body,Vector3(s*.215,.075,-.21),Vector3.ONE*.058,brass,PI/4,true)
		part(head,Vector3(s*.19,-.073,-.243),Vector3(.048,.012,.019),Color("ba5440"),s*.35)
	for knee in knees:
		part(knee,Vector3(0,-.282,-.141),Vector3(.096,.082,.032),brass,PI/4,true)
	for elbow in elbows:
		for y in [-.09,-.17,-.25]:
			part(elbow,Vector3(0,y,0),Vector3(.236,.06,.238),leather)
	match job:
		0:
			for i in 13:
				var a:=TAU*i/13
				part(body,Vector3(.386*cos(a),.58,.251*sin(a)),Vector3(.24,.27,.21),ivory,a)
			for i in 7:
				var x:float=(i-3)*.066
				Form.loft(head,[[x,-.345+absf(x)*.65,-.235,.004,.004],[x,-.2,-.234,.072,.09],[x,-.113,-.215,.062,.073]],DARK.lightened(.04*(i%2)))
		2:
			for i in 8:
				var radius:=.235-.014*i
				part(head,Vector3(.25+.05*(i%2),.12-.115*i,.409+.03*i),Vector3(radius,.224,radius),DARK.lightened(.06*(i%2)),.46*(1-2*(i%2)))
			for i in 3:
				part(head,Vector3(.35+i*.049,.285-i*.052,-.222),Vector3(.095,.237,.108),TEAL.lightened(.15*i),-.48*i)
		3:
			for s in [-1,1]:
				Form.loft(head,[[.28*s,-.25,-.16,.11,.115],[.416*s,.12,-.194,.118,.174],[.247*s,.44,-.18,.184,.18],[0,.65,.06,.045,.06]],TEAL)
			part(head,Vector3(0,-.152,-.238),Vector3(.593,.225,.255),Color("291933"))
		4:
			part(head,Vector3(0,.46,.31),Vector3(.572,.524,.544),DARK)
			part(head,Vector3(0,.328,.302),Vector3(.63,.158,.572),TEAL)
			for s in [-1,1]:
				Form.loft(body,[[.19*s,-.70,-.305,.054,.037],[.055*s,.015,-.224,.024,.022]],ivory)
				Form.loft(head,[[.31*s,-.73,.57,.005,.005],[.25*s,-.44,.434,.171,.139],[.21*s,.21,.22,.205,.217]],DARK)
