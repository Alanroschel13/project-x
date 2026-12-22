extends Node3D

var crab:=preload("res://crab.gd").new()
var cam:=Camera3D.new()
var hero:=preload("res://warrior.gd").new()
var foe:=Sprite3D.new()
var warning:=MeshInstance3D.new()
var shield:=MeshInstance3D.new()
var last_wave:=-1
var yaw:=0.0
var manual:=0.0

func ring(obj:MeshInstance3D,r:float,col:Color):
	var mesh:=TorusMesh.new()
	mesh.inner_radius=r-.07
	mesh.outer_radius=r
	mesh.rings=48
	mesh.ring_segments=6
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=col
	mesh.material=m
	obj.mesh=mesh
	add_child(obj)

func _ready():
	add_child(preload("res://village.gd").new())
	add_child(hero)
	add_child(crab)
	add_child(foe)
	add_child(cam)
	cam.fov=54
	cam.current=true
	foe.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	foe.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	foe.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ring(warning,1.52,Color("ff3715"))
	ring(shield,.75,Color("52fced"))

func orbit(dx:float):
	yaw+=dx
	manual=2.5

func point(p:Vector2) -> Vector3:
	return Vector3((p.x-832)/100.,0,(p.y-460)/100.)

func sync(b,dt:float,moving:bool,attack:bool):
	var h:=point(b.hero)
	var e:=point(b.enemy)
	var n:int=b.wave
	var dir:Vector3=h.direction_to(e)
	var bearing:=atan2(dir.x,-dir.z)
	if n!=last_wave:
		yaw=bearing if n else 0.0
		manual=0
		last_wave=n
		foe.texture=preload("res://Content/StageArt/Boss.png") if n==5 else preload("res://Content/StageArt/Enemies.png")
		foe.region_enabled=n!=5
		if n<5: foe.region_rect=Rect2([0,0,627,0,598][n],627 if n>2 else 0,627,627)
		foe.pixel_size=[0.,.0022,.0029,.0023,.0035,.0024][n]
	manual-=dt
	if b.active() and (manual<=0 or attack):
		yaw=lerp_angle(yaw,bearing,1-exp(-dt*6))
	var lens:=yaw-.53
	var forward:=Vector3(sin(lens),0,-cos(lens))
	var right:=Vector3(-forward.z,0,forward.x)
	hero.position=h
	hero.rotation.y=lerp_angle(hero.rotation.y,-yaw,1-exp(-dt*18))
	hero.pose(dt,moving and b.active(),b.delay,b.dodge>.9)
	crab.visible=b.active() and n==1
	crab.position=e
	crab.rotation.y=-bearing
	crab.animate(dt,clampf(1.0-b.strike/.55,0,1))
	foe.visible=b.active() and n!=1
	foe.position=e+Vector3.UP*[0.,.52,.68,.96,.88,1.43][n]
	foe.modulate=Color("ff9477") if n==5 and b.foe<=75 else Color.WHITE
	warning.visible=b.active() and b.strike<=.55
	warning.position=e+Vector3.UP*.05
	shield.visible=b.guard>0 and b.active()
	shield.position=h+Vector3.UP*.06
	var center:=h+right*1.78
	var close:=clampf((3.2-h.distance_to(e))*0.54,0,1) if b.active() else 0.
	cam.position=center-forward*3.22+Vector3.UP*(2.36+close*1.78)
	cam.position.x=clampf(cam.position.x,-6.45,6.45)
	cam.look_at(h+right*.36+forward*3.5+Vector3.UP*(.92-close*1.28))
