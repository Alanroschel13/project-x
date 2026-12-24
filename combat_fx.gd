extends MeshInstance3D

const Battle=preload("res://battle.gd")
const PALETTES:=[Color("ffb14b"),Color("ffb84f"),Color("99e981"),Color("a0ffbb"),Color("64eafd")]
const HEIGHT:=[0.,.72,1.04,1.31,1.25,1.72]
var effect_mesh:=ImmediateMesh.new()
var sound_bank:Array[AudioStreamWAV]=[]
var player:=AudioStreamPlayer.new()
var last_battle:Battle
var heard_impact:=0
var heard_damage:=0
var right:=Vector3.RIGHT
var up:=Vector3.UP

func _ready():
	mesh=effect_mesh
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=StandardMaterial3D.new()
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	ink.vertex_color_use_as_albedo=true
	ink.vertex_color_is_srgb=true
	material_override=ink
	add_child(player)
	player.max_polyphony=3
	player.volume_db=-12.
	for i in 6: sound_bank.append(make_sound(i))

func point(p:Vector2,height:=0.) -> Vector3:
	return Vector3((p.x-832.)*.01,height,(p.y-460.)*.01)

func present(b:Battle,cam:Camera3D):
	visible=true
	effect_mesh.clear_surfaces()
	play_feedback(b)
	var tint:Color=PALETTES[b.job]
	if b.dark>b.light: tint=Color("c07aff")
	elif b.light>b.dark: tint=Color("ffdb74")
	var recent:=false
	for event in b.impacts:
		if event[2]>Battle.IMPACT_LIFE-.26:
			recent=true
			break
	var class_area:=b.special_time>0. and b.effect_skill==0 and b.job in [0,3,4]
	var shared_area:=b.effect_time>0. and b.effect_skill>0
	if not recent and b.swing<=0. and b.shot<=0. and not class_area and not shared_area:
		return
	right=cam.global_basis.x
	up=cam.global_basis.y
	effect_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if b.swing>0.:
		slash(b,tint)
	if b.shot>0.:
		var life:=clampf(b.shot/Battle.SHOT_LIFE,0.,1.)
		var origin:=point(b.shot_start,1.17)
		var finish:=point(b.shot_end,.89)
		var width:=.25 if b.job==4 else .17
		if origin.distance_squared_to(finish)>.01:
			beam(origin,finish,width,Color(tint,life*.58))
			beam(origin.lerp(finish,.18),finish,width*.34,Color(Color("#fff5cd"),life))
	if class_area:
		var age:=1.-b.special_time/b.Classes.SPECIAL_DURATION
		var radius:float=[2.15,0.,0.,1.22,2.1][b.job]
		outline(point(b.special_center,.05),lerpf(.35,radius,age),.17*(1.-age)+.025,Color(tint,.92*(1.-age)))
	if class_area and b.job==3:
		var age:=1.-b.special_time/b.Classes.SPECIAL_DURATION
		impact(point(b.hero,.6+age),age,tint,false)
	if shared_area:
		var age:=1.-b.effect_time/.36
		var center:=point(b.hero,.05)
		match b.effect_skill:
			1: outline(center,lerpf(.65,1.3,age),.12,Color(Color("7feee5"),.8*(1.-age)))
			2:
				outline(center,lerpf(.9,.45,age),.17,Color(Color("94ed92"),.9*(1.-age)))
				impact(center+Vector3.UP*(.57+age*.94),age,Color("a0ffbb"),false)
			3:
				var radius:=3. if b.dark==5 else 2.
				outline(center,lerpf(.45,radius,age),.27*(1.-age)+.045,Color(tint,.96*(1.-age)))
				if b.light==5: impact(center+Vector3.UP*(.45+age),age,Color("fffab5"),true)
				outline(center,lerpf(.25,1.62,age),.076,Color(tint,.77*(1.-age)))
	for event in b.impacts:
		var time:=Battle.IMPACT_LIFE-float(event[2])
		if time<.26:
			var center:=point(event[0],HEIGHT[int(event[3])])
			impact(center,time/.26,tint,event[4])
	effect_mesh.surface_end()

func slash(b:Battle,tint:Color):
	var t:=1.-b.swing/.22
	var direction:=1. if b.combo%2 else -1.
	var origin:=point(b.hero,1.06)
	var size:=1.55 if b.job!=3 else 1.28
	for blade in (2 if b.job==3 else 1):
		var sign_x:=direction*(1.-2.*blade)
		for i in 15:
			var a:=(-2.+t*2.9+i*.116)*sign_x
			var z:=a+.116*sign_x
			var tone:=Color(tint,(1.-t)*sin(PI*(i+.5)/15.)*.9)
			arc_tile(origin,b.facing,a,z,size,.34*(1.-t),tone)
			arc_tile(origin,b.facing,a,z,size+.015,.085*(1.-t),Color(Color("#fff2c5"),tone.a))

func arc_tile(origin:Vector3,facing:Vector2,a:float,b:float,radius:float,width:float,tint:Color):
	var d:=facing.rotated(a)
	var e:=facing.rotated(b)
	var aa:=Vector3(d.x,sin(a)*.33,d.y)
	var bb:=Vector3(e.x,sin(b)*.33,e.y)
	quad(origin+aa*radius,origin+bb*radius,origin+bb*(radius-width),origin+aa*(radius-width),tint)

func impact(center:Vector3,age:float,tint:Color,special:bool):
	var strength:=1.26 if special else 1.
	var fade:=1.-age
	var core:=maxf(0.,1.-age*2.8)
	if core>0.:
		var r:=strength*(.28+.45*age)
		quad(center+up*r,center+right*r*.66,center-up*r,center-right*r*.66,Color(Color("#fff4cd"),core*.93))
	for i in 8:
		var angle:=i*TAU/8.+.27
		var direction:=right*cos(angle)+up*sin(angle)
		var side:=right*-sin(angle)+up*cos(angle)
		var r:=strength*(.34+age*.83)
		var tip:=center+direction*r
		var tail:=tip-direction*(.14+.21*fade)
		vertex(tip,Color(tint,0.))
		vertex(tail+side*.038*fade,Color(tint,fade*.91))
		vertex(tail-side*.038*fade,Color(tint,fade*.91))
	outline(Vector3(center.x,.049,center.z),strength*(.24+age*.94),.064*fade+.012,Color(tint,fade*.68))

func outline(center:Vector3,radius:float,width:float,tint:Color):
	for i in 24:
		var a:=TAU*i/24.
		var b:=TAU*(i+1)/24.
		var d:=Vector3(cos(a),0,sin(a))
		var e:=Vector3(cos(b),0,sin(b))
		quad(center+d*radius,center+e*radius,center+e*(radius-width),center+d*(radius-width),tint)

func beam(origin:Vector3,finish:Vector3,width:float,tint:Color):
	var side:=(finish-origin).cross(right.cross(up)).normalized()*width
	if side.is_zero_approx(): side=up*width
	quad(origin-side*.28,origin+side*.28,finish+side,finish-side,tint)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color):
	vertex(a,tint)
	vertex(b,tint)
	vertex(c,tint)
	vertex(a,tint)
	vertex(c,tint)
	vertex(d,tint)

func vertex(pos:Vector3,tint:Color):
	effect_mesh.surface_set_color(tint)
	effect_mesh.surface_add_vertex(pos)

func play_feedback(b:Battle):
	if last_battle!=b:
		last_battle=b
		heard_impact=b.impact_serial
		heard_damage=b.received_serial
		return
	if heard_damage!=b.received_serial:
		heard_damage=b.received_serial
		play_sound(5,false)
	if heard_impact!=b.impact_serial:
		heard_impact=b.impact_serial
		play_sound(b.job,b.special_time>0.)

func play_sound(index:int,special:bool):
	player.stream=sound_bank[index]
	player.pitch_scale=.91 if special else 1.
	player.play()

func make_sound(index:int) -> AudioStreamWAV:
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=22050
	var rate:=float(stream.mix_rate)
	var data:=PackedByteArray()
	var duration:float=[.19,.15,.16,.13,.29,.16][index]
	var count:=roundi(duration*rate)
	data.resize(count*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1259+index
	var frequency:float=[132.,228.,540.,860.,390.,105.][index]
	var previous_noise:=0.
	for i in count:
		var t:=i/rate
		var progress:=t/duration
		var noise:=rng.randf_range(-1.,1.)
		var transient:=lerpf(noise,noise-previous_noise,.61)*exp(-t*(30. if index!=4 else 47.))
		previous_noise=noise
		var phase:=TAU*frequency*t*(1.-.39*progress)
		var tone:=sin(phase)*.40+sin(phase*2.73)*.19
		if index==4: tone+=sin(TAU*587.*t)*.27
		var envelope:=minf(t*780.,1.)*pow(1.-progress,2.2)
		var sample:=clampf((tone+transient*.62)*envelope,-1.,1.)
		data.encode_s16(i*2,roundi(sample*26000.))
	stream.data=data
	return stream
