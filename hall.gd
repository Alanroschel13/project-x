extends Node3D

func solid(mesh:Mesh,at:Vector3,color:Color,lit:=false) -> MeshInstance3D:
	var piece:=MeshInstance3D.new()
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	if not lit: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	piece.mesh=mesh
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.material_override=mat
	piece.position=at
	add_child(piece)
	return piece

func _ready():
	var wall:=QuadMesh.new()
	wall.size=Vector2(22,12)
	var backdrop:=solid(wall,Vector3(0,1,6),Color.WHITE)
	var gradient:=GradientTexture2D.new()
	gradient.gradient=Gradient.new()
	gradient.gradient.colors=PackedColorArray([Color("38737a"),Color("081525")])
	gradient.fill=GradientTexture2D.FILL_RADIAL
	gradient.fill_from=Vector2(.5,.53)
	gradient.fill_to=Vector2(.682,.53)
	gradient.width=512
	gradient.height=512
	backdrop.material_override.albedo_texture=gradient
	for i in 3:
		var rim:=TorusMesh.new()
		rim.outer_radius=1.7+i*.12
		rim.inner_radius=rim.outer_radius-(.019 if i==1 else .006)
		rim.rings=96
		rim.ring_segments=6
		solid(rim,Vector3(-.47,1.05,8.3),Color("a48856")).rotation.x=PI/2
	for i in 24:
		var a:=TAU*i/24
		var gem:=BoxMesh.new()
		gem.size=Vector3.ONE*(.105 if i%3==0 else .051)
		solid(gem,Vector3(-.47+1.824*sin(a),1.05+1.824*cos(a),8.36),Color("ffcf7d")).rotation.z=PI/4-a
	for i in 3:
		var platform:=CylinderMesh.new()
		platform.top_radius=1.12+.04*i
		platform.bottom_radius=platform.top_radius
		platform.height=.06
		solid(platform,Vector3(0,-.03-i*.06,10),[Color("325460"),Color("eeaf52"),Color("172638")][i],true)
