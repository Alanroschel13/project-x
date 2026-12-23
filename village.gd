extends Node3D

const WOOD:=Color("423029")
const OAK:=Color("76513a")
const STONE:=Color("757976")
const SLATE:=Color("3e5961")
const BRASS:=Color("b78b4c")
const AMBER:=Color("ffc87a")
const LEAF:=Color("53684b")
var groups:={}
var rng:=RandomNumberGenerator.new()

func piece(kind:String,p:Vector3,size:Vector3,tint:Color,rot:=Vector3.ZERO):
	if not groups.has(kind): groups[kind]=[]
	groups[kind].append([Transform3D(Basis.from_euler(rot).scaled_local(size),p),tint])

func box(p:Vector3,size:Vector3,color:Color):
	piece("beam",p,size,color)

func _ready():
	rng.seed=820
	setup_light()
	var ground:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(160,160)
	var material:=ShaderMaterial.new()
	material.shader=preload("res://village_ground.gdshader")
	material.set_shader_parameter("paving",preload("res://Content/StageArt/Stone.png"))
	plane.material=material
	ground.mesh=plane
	add_child(ground)
	build_settlement()
	build_valley()
	flush_batches()

func setup_light():
	var sky:=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("7294aa")
	sky.sky_horizon_color=Color("d1c7a8")
	sky.ground_horizon_color=Color("a4a18f")
	sky.ground_bottom_color=Color("45594f")
	sky.sun_angle_max=6.
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b7c9d6")
	env.ambient_light_energy=.43
	env.fog_enabled=true
	env.fog_light_color=Color("a6bab7")
	env.fog_density=.007
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-37,-48,0)
	sun.light_color=Color("ffdfb3")
	sun.light_energy=.87
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=38.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)

func build_settlement():
	# Preserva o corredor de movimento de x=-5,14 m a x=5,14 m.
	cottage(Vector3(-8.1,0,14.9),Vector3(4.2,2.8,5.6),Color("c3ad8d"),"slate")
	cottage(Vector3(8.5,0,9.7),Vector3(4.6,3.4,6.6),Color("bcb9a2"),"terra")
	cottage(Vector3(-8.7,0,-7.9),Vector3(5.1,3.6,5.5),Color("d0c2a2"),"terra")
	cottage(Vector3(8.0,0,-9.5),Vector3(4.5,2.65,5.5),Color("a7a48c"),"slate")
	cottage(Vector3(-11.8,1.25,-17.5),Vector3(4.7,3.2,6.1),Color("9a9c8e"),"slate")
	cottage(Vector3(11.4,1.5,18.5),Vector3(4.2,3.1,5.4),Color("9c9b89"),"slate")
	campanile(Vector3(-2.25,0,-23.1))
	plaza_landmarks()
	for side in [-1,1]:
		var x:=float(side)*5.84
		for i in 25:
			var z:=-21.5+i*1.75
			if absf(z-1.)<5. or (side==1 and z>10. and z<16.): continue
			var tone:=STONE.lerp(Color("a5a48b"),rng.randf_range(.02,.55))
			piece("stone",Vector3(x+rng.randf_range(-.12,.1),.21,z),Vector3(.75,.56,1.68),tone,Vector3(0,rng.randf_range(-.09,.09),0))
			piece("stone",Vector3(x,.47,z+.1),Vector3(.88,.16,1.8),tone.lightened(.12))
		for z in [-13.0,-4.9,6.8,13.0,18.4]:
			lantern(Vector3(x,0.,z))
		for z in [-4.1,4.8]:
			var sign_x:=float(side)
			box(Vector3(sign_x*6.2,.18,z),Vector3(1.12,.35,1.24),STONE)
			bush(Vector3(sign_x*6.2,.52,z),.73)
	# Dois marcos baixos sinalizam o abrigo, sem fechar a passagem.
	for x in [-5.5,5.5]:
		piece("stone",Vector3(x,.28,11.7),Vector3(.6,.56,.64),STONE)
		piece("amber",Vector3(x,.62,11.7),Vector3(.24,.21,.24),AMBER)
	for i in 12:
		var a:=TAU*i/12.
		var point:=Vector3(5.08*cos(a),.014,.65+4.67*sin(a))
		piece("stone",point,Vector3(.58,.035,.24),STONE.lightened(.16),Vector3(0,-a+PI/2.,0))

func plaza_landmarks():
	var well:=Vector3(6.42,0,2.55)
	for level in 4:
		for i in 12:
			var angle:=TAU*(i+(level%2)*.5)/12.
			var point:=well+Vector3(.67*cos(angle),.105+level*.20,.67*sin(angle))
			piece("beam",point,Vector3(.37,.194,.23),STONE.lerp(OAK,.11+(.025*i)),Vector3(0,-angle+PI/2.,0))
	piece("metal",well+Vector3.UP*.56,Vector3(1.13,.03,1.13),Color("314755"))
	for offset in [-.70,.70]:
		box(well+Vector3(offset,1.26,0),Vector3(.14,2.52,.16),OAK)
	box(well+Vector3.UP*2.12,Vector3(1.4,.12,.16),WOOD)
	for side in [-1,1]:
		piece("slate",well+Vector3(0,2.58,side*.40),Vector3(2.03,.11,1.03),Color.WHITE,Vector3(side*.58,0,0))
	# Caramanchão ao lado da praça, com entrada voltada para a estrada.
	var canopy:=Vector3(-7.56,0,1.9)
	for x in [-1.05,1.05]:
		for z in [-1.42,1.42]:
			box(canopy+Vector3(x,1.19,z),Vector3(.13,2.38,.15),OAK)
	for i in 7:
		var z:=.47*(i-3)
		piece("beam",canopy+Vector3(0,2.56,z),Vector3(2.46,.09,.465),Color("586f69") if i%2==0 else Color("a88b60"),Vector3(0,0,-.15))
	box(canopy+Vector3(-.46,.67,0),Vector3(.89,.15,2.19),OAK)
	box(canopy+Vector3(-.80,.33,0),Vector3(.14,.65,1.95),WOOD)
	for i in 4:
		var z:=.43*(i-1.5)
		piece("trunk",canopy+Vector3(-.49,.90,z),Vector3(.26,.32,.27),OAK.lerp(BRASS,.17*i))
	bush(Vector3(-6.24,.30,-.52),1.21)

func cottage(origin:Vector3,size:Vector3,plaster:Color,roof:String):
	var side:=signf(origin.x)
	var face:=origin.x-size.x*.5*side
	var crest:=.35*size.x
	var top:=origin.y+size.y
	box(origin+Vector3(0,size.y*.5,0),size,plaster)
	box(origin+Vector3(0,.20,0),Vector3(size.x+.19,.41,size.z+.21),STONE.darkened(.16))
	for gable in [-1,1]:
		for u in [-.5,0.,.5]:
			box(Vector3(origin.x+u*size.x*.62,origin.y+size.y*.50,origin.z+gable*(size.z*.5+.055)),Vector3(.13,size.y,.12),WOOD)
		for y in [.65,size.y*.62,size.y-.12]:
			box(Vector3(origin.x,origin.y+y,origin.z+gable*(size.z*.5+.061)),Vector3(size.x+.04,.115,.14),OAK)
		var window:=Vector3(origin.x,origin.y+size.y*.68,origin.z+gable*(size.z*.5+.145))
		box(window,Vector3(.75,.65,.13),WOOD)
		piece("amber",window+Vector3(0,0,gable*.073),Vector3(.54,.43,.028),Color("b99162"))
		for i in 9:
			var t:=float(i)/9.
			box(Vector3(origin.x,top+(i+.5)*crest/9.,origin.z+gable*size.z*.5),Vector3(size.x*(1.-t),crest/9.+.015,.16),OAK)
	for slope in [-1,1]:
		var span:=size.x*.5+.52
		var run:=sqrt(span*span+pow(crest+.32,2.))
		var tilt:=atan2(crest+.32,span)
		var pos:=Vector3(origin.x+slope*span*.5,top+(crest-.32)*.5,origin.z)
		piece(roof,pos,Vector3(run,.16,size.z+.75),Color.WHITE,Vector3(0,0,-slope*tilt))
		for edge in [-1,1]:
			piece("beam",pos+Vector3(0,-.075,edge*(size.z*.5+.37)),Vector3(run,.21,.15),WOOD,Vector3(0,0,-slope*tilt))
	box(Vector3(origin.x,top+crest+.04,origin.z),Vector3(.23,.20,size.z+.83),WOOD)
	for z in [-size.z*.5,0.,size.z*.5]:
		box(Vector3(face-.035*side,origin.y+size.y*.5,origin.z+z),Vector3(.19,size.y,.18),WOOD)
	for y in [.49,size.y-.12]:
		box(Vector3(face-.035*side,origin.y+y,origin.z),Vector3(.18,.16,size.z+.18),OAK)
	var door:=Vector3(face-.14*side,origin.y+1.07,origin.z+.22)
	box(door,Vector3(.14,2.15,1.13),WOOD)
	for i in 5:
		box(door+Vector3(-side*.086,0.,(i-2)*.198),Vector3(.06,1.98,.19),OAK.lerp(WOOD,.10*i))
	box(door+Vector3(-side*.15,-.1,.32),Vector3(.065,.095,.07),BRASS)
	box(door+Vector3(-side*.24,-.99,0),Vector3(.52,.16,1.4),STONE)
	for j in [-1,1]:
		var pos:=Vector3(face-side*.11,origin.y+1.68,origin.z+j*size.z*.33)
		box(pos,Vector3(.16,.91,.91),WOOD)
		piece("amber",pos+Vector3(-side*.091,0,0),Vector3(.025,.68,.66),Color("d3a268"))
		box(pos+Vector3(-side*.11,0,0),Vector3(.07,.70,.075),WOOD)
		box(pos+Vector3(-side*.11,0,0),Vector3(.07,.07,.70),WOOD)
		box(pos+Vector3(-side*.14,-.44,0),Vector3(.42,.12,1.12),STONE)
	var chimney:=Vector3(origin.x+side*size.x*.26,top+crest*.68,origin.z-size.z*.26)
	piece("stone",chimney,Vector3(.66,1.68,.76),STONE.darkened(.18))
	box(chimney+Vector3.UP*.84,Vector3(.85,.18,.91),STONE)

func campanile(base:Vector3):
	for layer in 17:
		var y:=.18+layer*.36
		var width:=3.72 if layer<2 else (3.33 if layer<15 else 3.58)
		var tint:=STONE.lerp(Color("a6a28d"),.25+.13*sin(layer*1.9))
		piece("tower",base+Vector3.UP*y,Vector3(width,.369,width*.94),tint,Vector3(0,PI/8,0))
		if layer in [2,5,9,13]:
			piece("tower",base+Vector3.UP*(y+.12),Vector3(width+.16,.115,width*.94+.16),tint.lightened(.09),Vector3(0,PI/8,0))
	for x in [-1.27,1.27]:
		for z in [-1.17,1.17]:
			box(base+Vector3(x,7.03,z),Vector3(.25,2.03,.25),WOOD)
	box(base+Vector3.UP*8.02,Vector3(3.65,.31,3.58),OAK)
	piece("spire",base+Vector3.UP*9.23,Vector3(4.32,2.39,4.32),SLATE,Vector3(0,PI/4,0))
	piece("bell",base+Vector3.UP*6.98,Vector3(1.52,1.4,1.52),BRASS)
	piece("metal",base+Vector3.UP*6.25,Vector3(1.57,.13,1.57),BRASS.lightened(.12))
	piece("metal",base+Vector3.UP*6.15,Vector3(.32,.37,.32),WOOD)
	box(base+Vector3.UP*7.79,Vector3(.18,.49,.18),WOOD)
	for offset in [-.58,.58]:
		box(base+Vector3(offset,3.9,1.47),Vector3(.32,1.18,.13),WOOD)
		piece("amber",base+Vector3(offset,3.96,1.55),Vector3(.16,.95,.025),Color("e5ad62"))
	piece("tower",base+Vector3.UP*.14,Vector3(5.38,.28,5.12),STONE.darkened(.24),Vector3(0,PI/8,0))
	piece("metal",base+Vector3.UP*10.48,Vector3(.19,.29,.19),BRASS)

func lantern(base:Vector3):
	box(base+Vector3.UP*1.01,Vector3(.16,2.04,.17),WOOD)
	box(base+Vector3(-signf(base.x)*.29,1.99,0),Vector3(.64,.14,.13),OAK)
	var lamp:=base+Vector3(-signf(base.x)*.49,1.69,0)
	piece("amber",lamp,Vector3(.29,.37,.29),AMBER)
	for height in [-.2,.2]:
		box(lamp+Vector3.UP*height,Vector3(.38,.085,.38),WOOD)
	for x in [-.143,.143]:
		for z in [-.143,.143]:
			box(lamp+Vector3(x,0,z),Vector3(.025,.38,.025),WOOD)

func bush(center:Vector3,scale_factor:float):
	for i in 4:
		var a:=TAU*i/4.
		var color:=LEAF.lerp(Color("8d8b57"),rng.randf_range(.1,.65))
		piece("canopy",center+Vector3(cos(a)*.44,.02*sin(a),sin(a)*.33)*scale_factor,Vector3(1.22,.82,1.14)*scale_factor,color)

func tree(base:Vector3,h:float):
	piece("trunk",base+Vector3.UP*h*.31,Vector3(h*.105,h*.62,h*.105),WOOD,Vector3(0,0,.09))
	for i in 4:
		var a:=i*2.4
		var width:=h*(.56-.072*i)
		piece("canopy",base+Vector3(cos(a)*h*.13,h*(.63+i*.095),sin(a)*h*.14),Vector3(width,h*.37,width),LEAF.lerp(Color("74865a"),i*.20),Vector3(.13,a,-.15))

func build_valley():
	for side in [-1,1]:
		for i in 12:
			var z:=-32.+i*5.8
			var x:float=side*rng.randf_range(13.0,18.0)
			var h:=rng.randf_range(1.4,3.5)
			piece("canopy",Vector3(x,-.85,z),Vector3(12.,h*2.,13.),Color("52604b"),Vector3(0,i*.7,0))
			tree(Vector3(x+side*rng.randf_range(.7,3.),h*.36,z),rng.randf_range(4.,8.))
			piece("stone",Vector3(side*rng.randf_range(10.9,14.9),.34,z+1.7),Vector3(2.7,1.93,3.1),STONE.darkened(.17),Vector3(.13,i*.61,.19))
			if i%2==0: bush(Vector3(side*7.3,.27,z+1.5),1.25)
	for i in 210:
		var side:=1. if i%2 else -1.
		var x:=side*rng.randf_range(3.8,11.0)
		var z:=rng.randf_range(-24.,23.)
		if absf(z-.65)<5. and absf(x)<5.7: continue
		var height:=rng.randf_range(.11,.30)
		for blade in 3:
			var angle:=rng.randf_range(0.,TAU)
			var offset:=Vector3(cos(angle),0.,sin(angle))*.09*blade
			piece("grass",Vector3(x,height*.5,z)+offset,Vector3(.11,height,.11),LEAF.lerp(Color("9b965c"),rng.randf_range(.19,.57)),Vector3(.19,angle,.17))
	for i in 25:
		var angle:=TAU*i/25.
		var center:=Vector3(sin(angle)*rng.randf_range(41.,54.),-4.,cos(angle)*rng.randf_range(42.,62.))
		var h:=rng.randf_range(15.,32.)
		var color:=Color("586e74").lerp(Color("7e9694"),rng.randf_range(.04,.69))
		piece("stone",center+Vector3.UP*h*.27,Vector3(rng.randf_range(13.,20.),h,rng.randf_range(13.,23.)),color,Vector3(rng.randf_range(-.28,.28),angle,rng.randf_range(-.38,.38)))
		tree(center*.68+Vector3.UP*3.0,rng.randf_range(5.,11.))

func flush_batches():
	var basic:=ShaderMaterial.new()
	basic.shader=preload("res://village_surface.gdshader")
	for kind in groups:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		batch.mesh=batch_mesh(kind)
		batch.mesh.material=basic
		if kind in ["slate","terra"]:
			var tiles:=StandardMaterial3D.new()
			tiles.albedo_texture=preload("res://Content/StageArt/Tiles.png")
			tiles.albedo_color=Color("809684") if kind=="slate" else Color("a49579")
			tiles.roughness=.92
			tiles.uv1_triplanar=true
			tiles.uv1_world_triplanar=true
			tiles.uv1_scale=Vector3(.37,.37,.37)
			batch.mesh.material=tiles
		elif kind=="amber":
			var glow:=StandardMaterial3D.new()
			glow.vertex_color_use_as_albedo=true
			glow.vertex_color_is_srgb=true
			glow.emission_enabled=true
			glow.emission=Color("e5a04b")
			glow.emission_energy_multiplier=.28
			batch.mesh.material=glow
		batch.instance_count=groups[kind].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,groups[kind][i][0])
			batch.set_instance_color(i,groups[kind][i][1])
		var obj:=MultiMeshInstance3D.new()
		obj.multimesh=batch
		add_child(obj)
	groups.clear()

func batch_mesh(kind:String)->PrimitiveMesh:
	if kind in ["stone","canopy"]:
		var shape:=SphereMesh.new()
		shape.radial_segments=7 if kind=="stone" else 9
		shape.rings=3 if kind=="stone" else 4
		shape.radius=.5
		shape.height=1.
		return shape
	if kind in ["trunk","metal","bell","spire","tower"]:
		var profile:=CylinderMesh.new()
		profile.height=1.
		profile.bottom_radius=.5
		profile.top_radius=.25 if kind=="bell" else (.045 if kind=="spire" else (.5 if kind=="tower" else .42))
		profile.radial_segments=4 if kind=="spire" else (6 if kind=="trunk" else (8 if kind=="tower" else 12))
		profile.rings=0
		return profile
	if kind=="grass":
		var blade:=PrismMesh.new()
		blade.size=Vector3(1.,1.,.32)
		return blade
	return BoxMesh.new()
