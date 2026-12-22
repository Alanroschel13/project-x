extends Node3D

const SHEETS=[preload("res://Content/StageArt/Front.png"),preload("res://Content/StageArt/Back.png"),preload("res://Content/StageArt/Side.png")]
const ORDER=[0,2,1,3,4]
const CUTS=[[0,478,859,1319,1729,2172],[0,457,854,1320,1737,2172],[0,444,855,1314,1710,2172]]
var job:=1
var figure:=Sprite3D.new()
var frames:Array[ImageTexture]=[]
var stride:=0.
var impulse:=0.
var last_delay:=0.

# Separate overlapping horizontal bounds along the clear gap between silhouettes.
func extract(row:int)->ImageTexture:
	var source:Image=SHEETS[row].get_image()
	if source.is_compressed(): source.decompress()
	var slot:int=ORDER[job]
	var cell:=Image.create(512,640,false,source.get_format())
	var center:int=(CUTS[row][slot]+CUTS[row][slot+1])/2
	for y in 640:
		var cuts:Array=CUTS[row].duplicate()
		if row==0 and y<405: cuts[4]=1690
		if row==1 and y>344: cuts[3]=roundi(1320-clampf((y-344)*.39,0,72))
		if row==2: cuts[3]=roundi(1316-clampf((y-300)*.48,0,58))
		var x:int=cuts[slot]
		cell.blit_rect(source,Rect2i(x,y,cuts[slot+1]-x,1),Vector2i(256+x-center,y))
	cell.generate_mipmaps()
	return ImageTexture.create_from_image(cell)

func _ready():
	for row in 3: frames.append(extract(row))
	add_child(figure)
	figure.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	figure.shaded=false
	figure.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	figure.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	figure.centered=false
	figure.offset=Vector2(-256,0)
	pose(0,0,false,0,false)

func pose(angle:float,dt:float,moving:bool,delay:float,dodge:bool):
	var row:=2 if absf(sin(angle))>.7071 else (0 if cos(angle)<0 else 1)
	figure.texture=frames[row]
	figure.flip_h=row==2 and sin(angle)>0
	figure.pixel_size=2.44/[576.,590.,479.][row]
	figure.offset.y=-30 if row==2 else 0
	stride=stride+dt*10 if moving else 0.
	if delay>last_delay: impulse=.21
	last_delay=delay
	impulse=maxf(0.,impulse-dt)
	var strike:=sin(PI*impulse/.21)
	figure.position=Vector3(-sin(angle)*strike*.32,.095*absf(sin(stride)), -cos(angle)*strike*.32)
	figure.position.y-=.16 if dodge else 0.
