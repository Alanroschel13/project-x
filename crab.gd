extends Node3D
const Form=preload("res://forms.gd")
const COPPER:=Color("b87238")
const EDGE:=Color("ffc469")
const SHELL:=Color("257f88")
const JOINT:=Color("291e2c")
var claws:Array[Node3D]=[]
var cycle:=0.

func segment(parent:Node3D,a:Vector3,b:Vector3,width:float,tone:Color):
	var length:=a.distance_to(b)
	var obj:=Form.loft(parent,[[0,0,0,width*.53,width*.53],[0,length*.17,0,width,width],[0,length*.78,0,width*.81,width*.81],[0,length,0,width*.24,width*.24]],tone,8)
	obj.position=a
	obj.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _ready():
	Form.loft(self,[[0,.145,0,.03,.03],[0,.26,0,.48,.4],[0,.53,0,.55,.46],[0,.54,0,.04,.04]],JOINT,14)
	Form.loft(self,[[0,.47,0,.58,.48],[0,.58,0,.54,.45],[0,.78,0,.32,.28],[0,.81,0,.01,.01]],SHELL,14)
	Form.loft(self,[[0,.43,0,.605,.505],[0,.48,0,.604,.5],[0,.51,0,.575,.48]],EDGE,14)
	Form.loft(self,[[0,.595,0,.537,.446],[0,.616,0,.52,.434]],COPPER,14)
	for i in 7:
		var a:=i*.43-1.29
		var pt:=Vector3(sin(a)*.509,.56,cos(a)*.424)
		segment(self,pt,pt+Vector3(sin(a),0,cos(a))*.067,.034,EDGE)
	for i in [-1,0,1]:
		segment(self,Vector3(i*.19,.68,0),Vector3(i*.305,1.12-abs(i)*.16,-.07),.124,Color("82e7e7"))
	for s in [-1,1]:
		for i in 3:
			var elbow:=Vector3(.76*s,.46,-.42+.36*i)
			segment(self,Vector3(.32*s,.32,0),elbow,.11,SHELL)
			segment(self,elbow,elbow+Vector3(.17*s,-.47,.09*i-.1),.092,COPPER)
		segment(self,Vector3(.21*s,.34,.432),Vector3(.07*s,.385,.475),.071,Color("ff831a"))
		var claw:=Node3D.new()
		add_child(claw)
		claws.append(claw)
		claw.position=Vector3(s*.39,.365,.32)
		segment(claw,Vector3.ZERO,Vector3(s*.23,-.085,.295),.114,JOINT)
		Form.loft(claw,[[s*.23,-.09,.165,.03,.03],[s*.23,-.07,.34,.202,.214],[s*.204,-.04,.52,.228,.171],[s*.13,-.014,.708,.119,.091],[s*-.04,-.047,.84,.005,.004]],COPPER,10,2)
		Form.loft(claw,[[s*.207,-.05,.432,.23,.219],[s*.207,-.05,.47,.23,.207]],EDGE,10,2)
		segment(claw,Vector3(.13*s,-.135,.45),Vector3(-.084*s,-.113,.704),.069,EDGE)

func animate(dt:float,windup:float):
	cycle+=dt*5
	for i in 2:
		claws[i].rotation.x=-.12*sin(cycle+i)-.72*windup
