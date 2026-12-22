extends Node3D

const SKIN := Color("b36036")
const DARK := Color("231924")
const TEAL := Color("135361")
const GOLD := Color("ffb52e")
const BOOT := Color("542f29")
var legs:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var cloth:=Node3D.new()
var phase:=0.0
var materials:={}
var shape:=SphereMesh.new()
var block:=BoxMesh.new()

func part(parent:Node3D,pos:Vector3,size:Vector3,col:Color,angle:=0.0,square:=false) -> MeshInstance3D:
	var limb:=MeshInstance3D.new()
	limb.mesh=block if square else shape
	if not materials.has(col):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=col
		mat.roughness=.65
		materials[col]=mat
	limb.material_override=materials[col]
	limb.scale=size
	limb.position=pos
	limb.rotation.z=angle
	parent.add_child(limb)
	return limb

func _ready():
	shape.radial_segments=12
	shape.rings=6
	part(self,Vector3(0,1,0),Vector3(.77,.84,.5),TEAL)
	part(self,Vector3(0,.84,0),Vector3(.75,.17,.53),BOOT)
	part(self,Vector3(0,.84,-.27),Vector3(.18,.14,.05),GOLD,0,true)
	for k in 3:
		part(self,Vector3(0,.62+k*.065,0),Vector3(.84-k*.04,.12,.56),TEAL.lightened(k*.07))
	part(self,Vector3(0,1.63,0),Vector3(.69,.71,.65),SKIN)
	part(self,Vector3(0,1.78,.065),Vector3(.82,.72,.78),DARK)
	for i in 14:
		var a:=i*TAU/14
		var lock:=part(self,Vector3(sin(a)*.334,1.76-.12*cos(a),cos(a)*.314),Vector3(.215,.44,.242),DARK.lightened(.022*(i%3)),sin(a)*.91)
		lock.rotation.x=-cos(a)*.88
	for i in 9:
		var a:=i*TAU/9
		var tuft:=part(self,Vector3(.29*sin(a),1.936,.08+.29*cos(a)),Vector3(.229,.49,.224),DARK.lightened(.022*(i%4)),sin(a)*1.15-.28)
		tuft.rotation.x=cos(a)*1.12
	for k in 3:
		for side in [-1,1]:
			part(self,Vector3(.155*side,1.205-k*.115,.235),Vector3(.37,.042,.058),Color("c38537"),.38*side,true)
	for i in 5:
		part(self,Vector3((i-2)*.126,2.045,0),Vector3(.2,.35,.47),DARK.lightened(.018*i),-.84)
	for s in [-1,1]:
		part(self,Vector3(s*.136,1.61,-.305),Vector3(.085,.14,.04),DARK)
		part(self,Vector3(s*.137,1.698,-.312),Vector3(.155,.034,.03),DARK,s*.28)
		part(self,Vector3(s*.35,1.52,0),Vector3(.105,.16,.11),SKIN)
		part(self,Vector3(s*.36,1.45,0),Vector3(.084,.115,.082),GOLD)
		var leg:=Node3D.new()
		add_child(leg)
		legs.append(leg)
		leg.position=Vector3(.18*s,.71,0)
		part(leg,Vector3(0,-.195,0),Vector3(.31,.495,.34),Color("e5c092"))
		part(leg,Vector3(0,-.48,0),Vector3(.26,.41,.295),BOOT)
		part(leg,Vector3(0,-.36,0),Vector3(.31,.108,.32),Color("996039"))
		part(leg,Vector3(0,-.61,-.07),Vector3(.288,.213,.444),BOOT)
		var arm:=Node3D.new()
		add_child(arm)
		arms.append(arm)
		arm.position=Vector3(s*.38,1.225,0)
		part(arm,Vector3(0,-.21,0),Vector3(.235,.52,.256),SKIN)
		part(arm,Vector3.ZERO,Vector3(.357,.285,.442),TEAL)
		part(arm,Vector3(0,-.059,0),Vector3(.36,.095,.44),GOLD)
		part(arm,Vector3(0,-.439,-.041),Vector3(.26,.3,.286),BOOT)
		part(arm,Vector3(0,-.59,-.09),Vector3(.21,.22,.224),SKIN)
		arm.rotation.z=.22*s
		if s==1:
			var blade:=Node3D.new()
			arm.add_child(blade)
			blade.position=Vector3(0,-.58,-.08)
			blade.rotation.x=-.93
			blade.rotation.z=-.14
			part(blade,Vector3.ZERO,Vector3(.077,.56,.077),BOOT,0,true)
			part(blade,Vector3(0,.198,0),Vector3(.52,.1,.14),GOLD,0,true)
			part(blade,Vector3(0,.805,0),Vector3(.26,1.12,.09),Color("efac49"),0,true)
			part(blade,Vector3(0,.81,.053),Vector3(.17,1.1,.032),Color("9a5626"),0,true)
			part(blade,Vector3(0,1.344,0),Vector3(.18,.18,.087),GOLD,PI/4,true)
	part(self,Vector3(0,1.35,0),Vector3(.89,.256,.72),GOLD,-.1)
	part(self,Vector3(0,1.42,0),Vector3(.81,.19,.68),Color("ff8e0c"),.14)
	add_child(cloth)
	cloth.position=Vector3(-.1,1.36,.29)
	for i in 2:
		part(cloth,Vector3(-.27,.046-i*.135,.103+i*.07),Vector3(.81-i*.18,.16,.08),GOLD if i==0 else Color("e37a0a"),-.28+i*.64)

func pose(dt:float,walking:bool,attack:float,rolling:bool):
	phase+=dt*11
	var amount:=sin(phase)*.62 if walking else 0.
	legs[0].rotation.x=amount
	legs[1].rotation.x=-amount
	arms[0].rotation.x=.24-amount
	arms[1].rotation.x=.36+amount*.42+minf(attack*4,1.4) if attack>0 else .36+amount*.42
	arms[1].rotation.y=clampf(attack*6-0.7,-.6,1.2) if attack>0 else 0.
	cloth.rotation.y=.81+.21*sin(phase*.57)
	position.y=absf(amount)*.11
	scale.y=.75 if rolling else 1.
