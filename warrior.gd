extends Node3D

const Form=preload("res://forms.gd")
const SKIN := Color("b36036")
const DARK := Color("392b38")
const TEAL := Color("1f7082")
const GOLD := Color("ffb52e")
const BOOT := Color("723e2b")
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
	shape.radial_segments=12
	shape.rings=6
	part(self,Vector3(0,1,0),Vector3(.77,.84,.5),TEAL)
	part(self,Vector3(0,.84,0),Vector3(.75,.17,.53),BOOT)
	part(self,Vector3(0,.84,-.27),Vector3(.18,.14,.05),GOLD,0,true)
	for k in 3:
		var y:=.49+.095*k
		var w:=.46-.024*k
		Form.loft(self,[[0,y,0,w,.31],[0,y+.016,0,w,.31],[0,y+.15,0,w-.07,.23]],TEAL.lightened(k*.025),14)
		Form.loft(self,[[0,y,0,w+.003,.313],[0,y+.012,0,w+.003,.313]],Color("d89647"),14)
	part(self,Vector3(0,1.63,0),Vector3(.64,.66,.61),SKIN)
	part(self,Vector3(0,1.8,.04),Vector3(.76,.67,.71),DARK)
	for layer in 2:
		var count:=12-layer*3
		for i in count:
			var a:=TAU*(i+.42*layer)/count
			var r:=Vector3(sin(a),0,cos(a))
			var t:=Vector3(r.z,0,-r.x)
			var end:=1.47+.095*sin(i*4.4)+.21*layer+.24*maxf(-r.z,0)
			var pt:=r*(.405+.058*cos(i*7.4))+t*.17
			var mid:=r*.333+t*.06
			var rows:=[[pt.x,end,pt.z,.002,.002],[mid.x,end+.117,mid.z,.106,.098],
				[r.x*.29,1.89+layer*.095,r.z*.29,.151,.133],
				[r.x*.15,2.042+layer*.062,r.z*.17,.107,.107],[0,2.07,0,.002,.002]]
			Form.loft(self,rows,DARK.lightened(.04*((i+layer)%4)),7)
	for i in 5:
		var z:float=(i-2)*.109
		Form.loft(self,[[-.31,1.98,z,.02,.02],[-.12,2.046,z,.128,.13],
			[.066,2.13,z,.097,.094],[.21,2.24-.035*i,z+.02,.002,.002]],DARK.lightened(.032*i),8,0)
	# Leather cross-belt and brass clasp.
	part(self,Vector3(.02,1.092,.251),Vector3(.69,.092,.044),BOOT,.65,true)
	part(self,Vector3(0,1.08,.285),Vector3(.14,.14,.026),GOLD,PI/4,true)
	part(self,Vector3(0,1.08,.306),Vector3(.092,.092,.025),TEAL,PI/4,true)
	part(self,Vector3(-.265,.799,.216),Vector3(.205,.183,.145),BOOT,-.1,true)
	part(self,Vector3(-.265,.83,.29),Vector3(.207,.084,.025),Color("98512e"),-.1,true)
	for s in [-1,1]:
		part(self,Vector3(s*.136,1.61,-.305),Vector3(.085,.14,.04),DARK)
		part(self,Vector3(s*.137,1.698,-.312),Vector3(.155,.034,.03),DARK,s*.28)
		part(self,Vector3(s*.35,1.52,0),Vector3(.105,.16,.11),SKIN)
		part(self,Vector3(s*.36,1.45,0),Vector3(.084,.115,.082),GOLD)
		for row in 3:
			part(self,Vector3(s*.201,.544+row*.092,.271),Vector3(.028,.028,.027),GOLD)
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
		part(arm,Vector3(.127*s,.024,.132),Vector3(.054,.054,.054),GOLD)
		part(arm,Vector3(0,-.395,-.044),Vector3(.272,.051,.296),Color("bf883e"))
		part(arm,Vector3(0,-.519,-.044),Vector3(.251,.041,.259),Color("bf883e"))
		arm.rotation.z=.22*s
		if s==1:
			var blade:=Node3D.new()
			arm.add_child(blade)
			blade.position=Vector3(0,-.58,-.08)
			blade.rotation.x=-.93
			blade.rotation.z=-.14
			part(blade,Vector3.ZERO,Vector3(.077,.56,.077),BOOT,0,true)
			part(blade,Vector3(0,.198,0),Vector3(.52,.1,.14),GOLD,0,true)
			Form.loft(blade,[[0,.22,0,.12,.04],[0,.34,0,.174,.062],[0,.39,0,.14,.05],[0,1.22,0,.143,.05],[0,1.535,0,.001,.001]],Color("ffd075"),4)
			for side in [-1,1]:
				Form.loft(blade,[[0,.24,.038*side,.012,.01],[0,.39,.043*side,.081,.019],[0,1.16,.043*side,.066,.019],[0,1.36,.023*side,.002,.002]],Color("ac5b25"),4)
				part(blade,Vector3(0,.195,.082*side),Vector3(.135,.135,.045),TEAL,PI/4,true)
				part(blade,Vector3(0,.195,.11*side),Vector3(.078,.078,.012),GOLD,PI/4,true)
	part(self,Vector3(0,1.35,0),Vector3(.89,.256,.72),GOLD,-.1)
	part(self,Vector3(0,1.42,0),Vector3(.81,.19,.68),Color("ff8e0c"),.14)
	add_child(cloth)
	cloth.position=Vector3(-.1,1.36,.29)
	Form.loft(cloth,[[-1.07,-.28,.33,.002,.003],[-.87,-.13,.265,.098,.024],
		[-.61,-.014,.128,.132,.037],[-.36,-.06,.092,.11,.032],[0,0,0,.07,.07]],GOLD,8,0)
	Form.loft(cloth,[[-.73,-.498,.12,.004,.003],[-.56,-.36,.12,.067,.03],
		[-.285,-.18,.105,.106,.03],[0,0,0,.08,.04]],Color("ee7809"),8,0)

func pose(dt:float,walking:bool,attack:float,rolling:bool):
	phase+=dt*11
	var amount:=sin(phase)*.62 if walking else 0.
	legs[0].rotation.x=amount
	legs[1].rotation.x=-amount
	arms[0].rotation.x=.24-amount
	arms[1].rotation.x=.36+amount*.42+minf(attack*4,1.4) if attack>0 else .36+amount*.42
	arms[1].rotation.y=clampf(attack*6-0.7,-.6,1.2) if attack>0 else 0.
	cloth.rotation.y=.31+.12*sin(phase*.38)
	cloth.rotation.z=.075*sin(phase*.49)
	position.y=absf(amount)*.11
	scale.y=.75 if rolling else 1.
