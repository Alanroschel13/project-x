extends Node3D

const WOOD := Color("56332a")
const TRIM := Color("926041")
const BRASS := Color("e3a345")
var groups := {}
var rng := RandomNumberGenerator.new()
var basic := StandardMaterial3D.new()

func piece(kind:String,p:Vector3,size:Vector3,tint:Color,rot:=Vector3.ZERO):
	if not groups.has(kind): groups[kind]=[]
	groups[kind].append([Transform3D(Basis.from_euler(rot).scaled_local(size),p),tint])

func box(x,y,z,w,h,d,c,roll:=0.0):
	piece("box",Vector3(x,y,z),Vector3(w,h,d),c,Vector3(0,0,roll))

func tree(x:float,z:float,h:float):
	box(x,h*.3,z,.28,h*.6,.28,WOOD)
	for i in 5:
		var w:=h*(.42-.052*i)
		for k in 5:
			if h>10 and k>1: continue
			var a:=k*TAU/5+i
			piece("cone",Vector3(x+cos(a)*w*.23,h*(.33+i*.13),z+sin(a)*w*.23),Vector3(w*.62,h*.25,w*.62),Color("144034").lerp(Color("478663"),i*.17),Vector3(.21*cos(a),a,.29))
		piece("cone",Vector3(x,h*(.36+i*.13),z),Vector3(w,h*.4,w),Color("174739").lerp(Color("659556"),i*.18))

func house(x:float,z:float,wall:Color,roof:Color):
	var s:=signf(x)
	var front:=x-s*2.56
	var roof_tiles:= "tile_blue" if roof.b>roof.r else "tile_red"
	box(x,1.7,z,5,3.4,6,wall)
	box(x,.28,z,5.25,.56,6.2,Color("73665a"))
	for j in [-1,1]:
		piece(roof_tiles,Vector3(x+j*1.49,4.25,z),Vector3(3.98,.24,7),Color.WHITE,Vector3(0,0,-j*.59))
		for k in 8:
			box(x+j*1.49,4.18,z-3.4+k*.98,4,.24,.12,WOOD,-j*.59)
		for k in 6:
			box(x,3.42+k*.315,z+j*3.01,5-k*.84,.32,.14,TRIM)
		box(x,4.38,z+j*3.12,.18,2.25,.18,WOOD)
		box(x,2.3,z+j*3.08,5.12,.15,.16,WOOD)
		for k in [-1,1]:
			box(x+k*1.25,1.52,z+j*3.1,1.05,1.25,.12,WOOD)
			box(x+k*1.25,1.52,z+j*3.17,.84,1,.04,Color("ffc666"))
			box(x+k*1.25,1.52,z+j*3.21,.08,1.05,.05,WOOD)
			box(x+k*1.25,1.52,z+j*3.21,.85,.08,.05,WOOD)
		box(front,1.58,z+j*1.96,.15,1.2,1.1,WOOD)
		box(front-s*.1,1.58,z+j*1.96,.1,1,.9,Color("ffbb54"))
		box(front-s*.15,1.58,z+j*1.96,.12,1,.09,WOOD)
		box(front-s*.15,1.58,z+j*1.96,.12,.08,1,WOOD)
	for k in [-3,-1,1,3]:
		box(front,1.6,z+k,.22,3.2,.2,WOOD)
	for y in [.6,2.55,3.14]:
		box(front,y,z,.24,.2,6.35,WOOD)
	box(front,1.15,z,.2,2.32,1.7,WOOD)
	for k in 7: box(front-s*.12,1.18,z-.66+k*.22,.1,2.14,.2,TRIM)
	box(front-s*.26,1.15,z+.37,.14,.14,.14,BRASS)
	box(front-s*.35,.08,z,.94,.16,2,Color("988379"))
	box(x,5.35,z,.32,.32,7.24,WOOD)
	box(x+.84,4.9,z+1.75,.66,2.35,.72,Color("745e52"))
	box(x+.84,6.05,z+1.75,.87,.24,.96,WOOD)

func _ready():
	rng.seed=820
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky:=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("478acf")
	sky.sky_horizon_color=Color("ffefd1")
	sky.sun_angle_max=8
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b3c8eb")
	env.ambient_light_energy=.38
	env.fog_enabled=true
	env.fog_light_color=Color("c2d7da")
	env.fog_density=.009
	env.adjustment_enabled=true
	env.adjustment_contrast=1.09
	env.adjustment_saturation=1.14
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-47,-32,0)
	sun.light_color=Color("ffe1ad")
	sun.light_energy=.77
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=32
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	var road:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(15,74)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("96959e")
	mat.albedo_texture=preload("res://Content/StageArt/Stone.png")
	mat.uv1_scale=Vector3(4,20,1)
	plane.material=mat
	road.mesh=plane
	add_child(road)
	box(0,-.13,0,150,.18,150,Color("75924a"))
	for side in [-1,1]:
		for i in 12:
			var pos:=Vector3(side*5.7,0,-10+i*1.65)
			piece("box",pos+Vector3.UP*1.74,Vector3(.14,3.48,.14),WOOD)
			piece("box",pos+Vector3.UP*3.35,Vector3(.16,.16,1.18),TRIM)
			for k in 5:
				var w:=.7-k*.123
				piece("box",pos+Vector3(0,3.24-k*.135,.5),Vector3(.045,.14,w),Color("0b5863") if i%2 else Color("d58821"))
		for j in range(-3,4):
			if j==0: continue
			var z:float=8.7*j+side*1.8
			for k in 9:
				piece("box",Vector3(side*7.58,2.88,z-1.65+.41*k),Vector3(1.9,.09,.415),Color("963525") if k%2 else Color("fbd899"),Vector3(0,0,side*.36))
				box(side*6.7,2.39,z-1.65+.41*k,.09,.31,.41,Color("963525") if k%2 else Color("fbd899"))
			for post in [-1,1]:
				box(side*6.72,1.28,z+post*1.67,.09,2.56,.09,WOOD)

		for j in range(-3,4):
			if j==0: continue
			house(side*11.1,j*8.7+side*1.8,Color("efcb90") if j%2 else Color("c7ddc6"),Color("b45935") if j%2 else Color("305d68"))
			tree(side*9,j*8.7+side*1.8+4.2,rng.randf_range(5,9))
		for j in 70:
			var z:=j*.85-30
			box(side*7.35,.04,z,.27,.2,.8,Color("afa18a"))
			for k in 3:
				var x:float=side*rng.randf_range(7.54,8.17)
				piece("rock",Vector3(x,.12,z),Vector3(.53,.63,.62),Color("49814a"))
				piece("rock",Vector3(x,.42,z),Vector3.ONE*.13,Color("f6b235") if j%2 else Color("e8dfff"))
		for j in 12:
			var z:=j*4.-22
			box(side*7.02,1.35,z,.13,2.7,.13,WOOD)
			box(side*6.76,2.64,z,.8,.12,.14,WOOD)
			box(side*6.51,2.27,z,.34,.52,.34,BRASS)
			box(side*6.51,2.27,z,.36,.33,.36,Color("ffe092"))
			piece("cone",Vector3(side*6.51,2.61,z),Vector3(.68,.32,.68),WOOD)
	for j in 48:
		var a:=TAU*j/48
		var r:=rng.randf_range(34,54)
		tree(cos(a)*r,sin(a)*r,rng.randf_range(4,13))
		if j%3==0:
			var h:=rng.randf_range(30,67)
			piece("cone",Vector3(cos(a)*58,0,sin(a)*58),Vector3(46,h,46),Color("596e78"))
			piece("cone",Vector3(cos(a)*58,h*.405,sin(a)*58),Vector3(9.3,h*.2,9.3),Color("f5f6e9"))
	for end in [-1,1]:
		var gate_z:=27.0 if end==1 else -27.0
		for j in [-1,1]:
			box(j*3,3,gate_z,1,6,1,WOOD)
			box(j*3,1,gate_z,1.45,2,1.45,Color("837767"))
			box(j*3,5,gate_z,1.3,.26,1.3,BRASS)
			tree(j*5.6,gate_z-end,8)
		box(0,5.6,gate_z,9,.6,1.5,WOOD)
		box(0,6,gate_z,9.6,.26,2,Color("265361"))
		for k in 9:
			box(k-4,5.6,gate_z,.14,.66,1.53,BRASS)
		for j in [-1,1]:
			for k in 9:
				box(j*3,2.4+k*.27,gate_z,1.02,.025,1.02,TRIM)
			box(j*3,1.95,gate_z,1.54,.12,1.54,TRIM)
			for y in [2.26,4.7]: box(j*3,y,gate_z,1.09,.135,1.09,BRASS)
		box(0,5,gate_z,.18,1.3,.18,WOOD)
		piece("cone",Vector3(0,4,gate_z),Vector3(1.9,2.1,1.9),BRASS)
		box(0,3,gate_z,2,.15,1.45,BRASS)
		box(0,2.82,gate_z,.32,.32,.32,WOOD)
		box(0,3.18,gate_z,1.72,.056,1.31,WOOD)
	lantern_square()
	basic.vertex_color_use_as_albedo=true
	basic.vertex_color_is_srgb=true
	for kind in groups:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		if kind=="box" or kind.begins_with("tile_"): batch.mesh=BoxMesh.new()
		elif kind=="rock": batch.mesh=PrismMesh.new()
		elif kind=="round":
			var cylinder:=CylinderMesh.new()
			cylinder.height=1
			cylinder.radial_segments=24
			cylinder.rings=0
			batch.mesh=cylinder
		else:
			var cone:=CylinderMesh.new()
			cone.top_radius=0
			cone.bottom_radius=.5
			cone.height=1
			cone.radial_segments=9
			batch.mesh=cone
		batch.mesh.material=basic
		if kind.begins_with("tile_"):
			var tiles:=StandardMaterial3D.new()
			tiles.albedo_texture=preload("res://Content/StageArt/Tiles.png")
			tiles.albedo_color=Color("739fae") if kind=="tile_blue" else Color("e1b59b")
			tiles.uv1_triplanar=true
			tiles.uv1_world_triplanar=true
			tiles.uv1_scale=Vector3(.31,.31,.31)
			batch.mesh.material=tiles
		batch.instance_count=groups[kind].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,groups[kind][i][0])
			batch.set_instance_color(i,groups[kind][i][1])
		var obj:=MultiMeshInstance3D.new()
		obj.multimesh=batch
		add_child(obj)


func lantern_square():
	var stone:=Color("667681")
	var dark_stone:=Color("384c59")
	var teal:=Color("2a7777")
	var cloth:=Color("25776d")
	var gold:=Color("f5c169")
	# Floor inlay sits flush with the existing walkable axis.
	piece("round",Vector3(0,.012,.65),Vector3(11.3,.025,11.3),dark_stone)
	piece("round",Vector3(0,.025,.65),Vector3(10.9,.025,10.9),stone)
	piece("round",Vector3(0,.037,.65),Vector3(8.9,.025,8.9),dark_stone)
	piece("round",Vector3(0,.049,.65),Vector3(8.55,.025,8.55),stone)
	for i in 12:
		var a:=TAU*i/12
		piece("box",Vector3(cos(a)*4.62,.052,.65+sin(a)*4.62),Vector3(.48,.022,.13),gold,Vector3(0,-a,0))
	for i in 8:
		var a:=TAU*i/8
		piece("box",Vector3(sin(a)*2.1,.063,.65+cos(a)*2.1),Vector3(.078,.026,1.6),gold,Vector3(0,a,0))
	for side in [-1,1]:
		var x:float=side*7.1
		for z in [-3.6,4.9]:
			box(x,.23,z,1.28,.46,1.28,stone)
			piece("round",Vector3(x,1.04,z),Vector3(.55,1.7,.55),dark_stone)
			piece("round",Vector3(x,1.97,z),Vector3(.97,.25,.97),TRIM)
			piece("round",Vector3(x,2.16,z),Vector3(.48,.38,.48),gold)
			piece("cone",Vector3(x,2.44,z),Vector3(.65,.23,.65),dark_stone)
			piece("box",Vector3(x,2.73,z),Vector3(.14,1.7,.13),WOOD)
		box(x,3.52,.65,.22,.2,8.8,WOOD)
		for i in 7:
			var z:=i*1.17-2.88
			var hang:=.18*sin(PI*i/6.)
			box(x,3.37-hang,z,.06,.24,.06,WOOD)
			piece("round",Vector3(x,3.04-hang,z),Vector3(.43,.49,.43),gold if i%2 else teal)
			piece("round",Vector3(x,2.78-hang,z),Vector3(.25,.07,.25),TRIM)
		var tent_x:float=side*10.
		for z in [-2.7,2.7]:
			box(tent_x,1.54,z,.16,3.1,.16,WOOD)
			box(tent_x,1.25,z,3.65,2.5,.15,cloth.darkened(.35))
		for end in [-1,1]:
			piece("box",Vector3(tent_x+end*.98,2.88,0),Vector3(2.22,.12,5.65),cloth,Vector3(0,0,-end*.51))
			box(tent_x+end*1.89,1.08,0,.12,2.15,5.55,cloth.darkened(.2))
			box(tent_x+end*1.92,2.11,0,.12,.15,5.61,gold)
		for i in 7:
			var offset:=i*.71-2.2
			box(side*11.94,.83,offset,.2,1.66,.58,TRIM)
			piece("cone",Vector3(side*11.94,1.8,offset),Vector3(.39,.28,.39),WOOD)
		# Planting and training props stay outside the combat lane.
		for z in [-5.1,5.6]:
			box(side*6.25,.1,z,1,.22,1.07,dark_stone)
			piece("rock",Vector3(side*6.25,.47,z),Vector3(.99,.72,.95),Color("356755"))
			for i in 5:
				var a:=TAU*i/5.
				piece("rock",Vector3(side*6.25+cos(a)*.35,.58,z+sin(a)*.32),Vector3(.16,.28,.17),Color("d6b35c"))
