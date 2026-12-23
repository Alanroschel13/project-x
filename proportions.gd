extends RefCounted

# Refit das peças articuladas. As articulações permanecem com escala unitária
# para não distorcer a rotação dos membros nem o cálculo da passada.
const HEAD:=Vector3(.56,.56,.56)
const TORSO:=Vector3(.88,1.24,.88)
const LIMB:=Vector3(.82,1.35,.82)
const ARM:=Vector3(.82,1.25,.82)

static func pieces(joint:Node3D,factor:Vector3):
	for piece in joint.get_children():
		if piece is MeshInstance3D:
			piece.position*=factor
			piece.scale*=factor

static func apply(model:Node3D,job:int):
	var body:Node3D=model.find_child("body",true,false)
	var head:Node3D=model.find_child("head",true,false)
	var hip:Node3D=model.find_child("leg_l",true,false)
	body.position.y+=hip.position.y*(LIMB.y-1.)
	pieces(body,TORSO)
	head.position*=TORSO
	pieces(head,HEAD)
	var neck:Node3D=model.find_child("neck",true,false)
	neck.position*=TORSO
	pieces(neck,Vector3(.70,1.,.70))
	var cloth:Node3D=model.find_child("cloth",true,false)
	cloth.position*=TORSO
	pieces(cloth,Vector3(.66,.75,.66) if job in [3,4] else TORSO)
	for side in ["l","r"]:
		var leg:Node3D=model.find_child("leg_"+side,true,false)
		var knee:Node3D=model.find_child("knee_"+side,true,false)
		leg.position*=LIMB
		knee.position*=LIMB
		pieces(leg,LIMB)
		pieces(knee,LIMB)
		var arm:Node3D=model.find_child("arm_"+side,true,false)
		var elbow:Node3D=model.find_child("elbow_"+side,true,false)
		arm.position*=TORSO
		elbow.position*=ARM
		pieces(arm,ARM)
		pieces(elbow,ARM)
	for key in ["weapon","offhand"]:
		var weapon:Node3D=model.find_child(key,true,false)
		if weapon:
			weapon.position*=ARM
			pieces(weapon,Vector3.ONE*.86)
