extends Node3D

var town:=preload("res://village.gd").new()
var hall:=preload("res://hall.gd").new()
var line:=MeshInstance3D.new()
var actors:Array[Node3D]=[]
var warnings:Array[MeshInstance3D]=[]
var labels:Array[Label3D]=[]
var bolt:=MeshInstance3D.new()
var cam:=Camera3D.new()
var hero:=preload("res://hero.gd").new()
var shield:=MeshInstance3D.new()
var yaw:=0.0
var camera_focus:=Vector3.ZERO
var camera_yaw:=0.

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
	add_child(town)
	add_child(hall)
	add_child(hero)
	add_child(cam)
	bolt.mesh=BoxMesh.new()
	var glow:=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Color("ffe68f")
	bolt.material_override=glow
	bolt.visible=false
	add_child(bolt)
	cam.fov=61
	cam.current=true
	ring(shield,.75,Color("52fced"))
	var strip:=BoxMesh.new()
	strip.size=Vector3(10.6,.02,.07)
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=Color("56ffe2")
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	strip.material=paint
	line.mesh=strip
	line.position=Vector3(0,.02,(preload("res://battle.gd").BORDER-460)/100)
	add_child(line)

func spawn(n:int):
	var actor:Node3D
	if n==1:
		actor=preload("res://crab.gd").new()
	else:
		var sprite:=Sprite3D.new()
		sprite.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.texture=preload("res://Content/StageArt/Boss.png") if n==5 else preload("res://Content/StageArt/Enemies.png")
		sprite.region_enabled=n!=5
		if n<5: sprite.region_rect=Rect2([0,0,627,0,598][n],627 if n>2 else 0,627,627)
		sprite.pixel_size=[0.,.0022,.0029,.0023,.0035,.0024][n]
		actor=sprite
	actors.append(actor)
	add_child(actor)
	var warning:=MeshInstance3D.new()
	warnings.append(warning)
	ring(warning,1.52,Color("ff3715"))
	var tag:=Label3D.new()
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size=32
	tag.outline_size=9
	tag.pixel_size=.006
	labels.append(tag)
	add_child(tag)

func orbit(dx:float):
	yaw=wrapf(yaw+dx,-PI,PI)

func point(p:Vector2) -> Vector3:
	return Vector3((p.x-832)/100.,0,(p.y-460)/100.)

func sync(b,dt:float):
	show_hall(false)
	cam.fov=61
	var h:=point(b.hero)
	bolt.visible=b.shot>0
	if bolt.visible:
		bolt.material_override.albedo_color=Color("60faff") if b.job==4 else Color("ffe68f")
		var start:=h+Vector3.UP*1.25
		var finish:=point(b.shot_end)+Vector3.UP*.7
		bolt.position=start.lerp(finish,1.-b.shot/.18)
		bolt.scale=Vector3(.035,.035,.64) if b.job==2 else Vector3(.17,.17,.26)
		bolt.look_at(finish)
	var last_heading:=hero.rotation.y
	var heading:=-atan2(b.facing.x,-b.facing.y)
	hero.position=h
	hero.visible=b.hp>0
	hero.rotation.y=heading if dt==0. else lerp_angle(last_heading,heading,1.-exp(-dt*22.))
	shield.visible=b.guard>0 and b.active()
	shield.position=h+Vector3.UP*.06
	if dt==0. or camera_focus.distance_to(h)>5.:
		camera_focus=h
		camera_yaw=yaw
	else:
		camera_focus=camera_focus.lerp(h,1.-exp(-dt*10.))
		camera_yaw=lerp_angle(camera_yaw,yaw,1.-exp(-dt*18.))
	var forward:=Vector3(sin(camera_yaw),0,-cos(camera_yaw))
	var desired:=camera_focus-forward*4.6+Vector3.UP*3.45
	desired.x=clampf(desired.x,-6.2,6.2)
	cam.position=desired
	cam.look_at(camera_focus+forward*1.8+Vector3.UP*.78)
	var turn_rate:=angle_difference(last_heading,hero.rotation.y)/dt if dt>0. else 0.
	hero.pose(dt,b.ground_speed/100.,b.delay,b.is_evading(),b.evade_progress(),turn_rate)
	for i in range(b.mobs.size(),actors.size()):
		actors[i].visible=false
		warnings[i].visible=false
	for i in b.mobs.size():
		var m=b.mobs[i]
		var n:int=m.kind
		if actors.size()<=i: spawn(n)
		var obj:=actors[i]
		var e:=point(m.pos)
		var dist:=h.distance_to(e)
		obj.visible=m.life>0 and dist<23
		warnings[i].visible=obj.visible and m.wind>0
		warnings[i].position=e+Vector3.UP*.05
		labels[i].visible=false
		if not obj.visible: continue
		var angry:bool=n==5 and m.life<=75
		var tag:=labels[i]
		tag.position=e+Vector3.UP*[0.,1.42,1.9,1.86,2.36,3.32][n]
		tag.text="Alvo %d"%(i+1) if b.training else b.NAMES[n]+(" II" if angry else "")
		tag.modulate=Color("ff8064") if m.chasing else Color("ffecac")
		tag.set_meta("show",dist<12)
		if n==1:
			obj.position=e
			obj.rotation.y=atan2(h.x-e.x,h.z-e.z)
			obj.animate(dt,clampf(1.0-m.wind/.55,0,1) if m.wind>0 else 0.0)
			obj.scale=Vector3.ONE*(.88 if m.flash>0 else 1.)
		else:
			obj.position=e+Vector3.UP*[0.,0.,.68,.96+.13*sin(b.clock*4),.88,1.43][n]
			obj.modulate=Color("ff9477") if angry or m.flash>0 else Color.WHITE

func choose(index:int):
	if hero.job==index: return
	remove_child(hero)
	hero.queue_free()
	hero=preload("res://hero.gd").new()
	hero.job=index
	add_child(hero)

func preview(angle:float,dt:float):
	show_hall(true)
	for list in [actors,warnings]:
		for obj in list: obj.visible=false
	shield.visible=false
	bolt.visible=false
	hero.visible=true
	hero.position=Vector3(0,0,10)
	hero.rotation.y=angle
	hero.pose(dt,0.,0.,false)
	cam.fov=40
	cam.position=Vector3(1.48,1.58,15.35)
	cam.look_at(Vector3(1.48,1.08,10))

func show_hall(open:bool):
	if hall.visible==open and line.visible!=open: return
	hall.visible=open
	line.visible=not open
	for child in town.get_children():
		if child is GeometryInstance3D: child.visible=not open
