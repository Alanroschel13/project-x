extends RefCounted

# Each section describes a centre and the two radii across a sculpted profile.
static func loft(parent:Node3D,rows:Array,tone:Color,count:=10,axis:=1) -> MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	for row in rows:
		var ring:=PackedVector3Array()
		for k in count:
			var a:=TAU*k/count
			var off:=Vector3(cos(a)*row[3],0,sin(a)*row[4])
			if axis==0: off=Vector3(0,-off.x,off.z)
			if axis==2: off=Vector3(off.x,-off.z,0)
			ring.append(Vector3(row[0],row[1],row[2])+off)
		if prev.size():
			for k in count:
				var j:=(k+1)%count
				for v in [prev[k],prev[j],ring[k],ring[k],prev[j],ring[j]]:
					st.add_vertex(v)
		prev=ring
	st.generate_normals()
	st.index()
	var mesh:=MeshInstance3D.new()
	mesh.mesh=st.commit()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://enamel.gdshader")
	mat.set_shader_parameter("pigment",tone)
	mesh.material_override=mat
	parent.add_child(mesh)
	return mesh
