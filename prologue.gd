extends Node2D

signal finished

const SKIP:=Rect2(1080,27,164,46)
const SIZE:=Vector2(1280,720)
const ART:=[
	preload("res://Content/Prologue/freixo.webp"),
	preload("res://Content/Prologue/veyr.webp"),
	preload("res://Content/Prologue/ruinas.webp")
]
const SHOTS:=[
	[7.5,"Freixo","O sino de Freixo guardava os nomes de quem vivia aqui.",""],
	[8.0,"Veyr, o Rei Sem Nome","Veyr veio buscar o sino. Arrancou-o das raízes","e deixou Freixo soterrada sob as próprias pedras."],
	[8.0,"O despertar","Uma criança gritou sob as pedras. Você estendeu a mão.","Pela primeira vez, uma luz brotou dos seus dedos e ergueu a laje."]
]
const LIGHT:=Color("f0e4c8")
const GOLD:=Color("f3c67f")
const INK:=Color("0d1822")
var shot:=0
var elapsed:=0.

var resident:=0

func start(index:int):
	resident=index
	shot=0
	elapsed=0.
	show()
	queue_redraw()

func advance():
	shot+=1
	if shot>=SHOTS.size():
		end()
		return
	elapsed=0.
	queue_redraw()

func end():
	hide()
	finished.emit()

func tick(dt:float):
	elapsed+=dt
	if elapsed>=float(SHOTS[shot][0]):
		advance()
	else:
		queue_redraw()

func handle(event:InputEvent):
	if event is InputEventScreenTouch and event.pressed:
		if SKIP.has_point(event.position): end()
		else: advance()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE: end()
		elif event.keycode in [KEY_SPACE,KEY_ENTER]: advance()

func _draw():
	if not visible: return
	var settings:Array=SHOTS[shot]
	var art:Texture2D=ART[shot]
	var p:=clampf(elapsed/float(settings[0]),0.,1.)
	var zoom:=1.01+p*.073
	var native:=art.get_size()
	var cover:=maxf(SIZE.x/native.x,SIZE.y/native.y)
	var scaled:=native*cover*zoom
	var offset:=(SIZE-scaled)*.5+Vector2((p-.5)*18.,0.)
	draw_rect(Rect2(Vector2.ZERO,SIZE),INK)
	draw_texture_rect(art,Rect2(offset,scaled),false)
	var fade:=minf(smoothstep(0.,.52,elapsed),smoothstep(0.,.46,float(settings[0])-elapsed))
	draw_rect(Rect2(Vector2.ZERO,SIZE),Color(INK,1.-fade))
	draw_rect(Rect2(0,0,1280,92),Color(INK,.89))
	draw_rect(Rect2(0,519,1280,201),Color(INK,.93))
	draw_rect(Rect2(45,527,60,3),GOLD)
	text_at(Vector2(43,62),"PRÓLOGO · A QUEDA DE FREIXO",22,LIGHT)
	text_at(Vector2(44,579),settings[1],38,GOLD)
	text_at(Vector2(45,625),settings[2],26,LIGHT)
	var line:String=settings[3]
	if shot==0:
		line=["Naquela manhã, você levava lenha para o forno da vila.","Naquela manhã, você levava maçãs para a feira."][resident]
	text_at(Vector2(45,661),line,26,LIGHT)
	text_at(Vector2(1060,676),"Toque para avançar",18,Color("b8cbc7"))
	draw_rect(SKIP,Color("28353b"),true)
	draw_rect(SKIP,Color(GOLD,.62),false,1.)
	text_at(SKIP.position+Vector2(19,30),"Pular prólogo",18,LIGHT)
	for i in SHOTS.size():
		draw_rect(Rect2(45+14*i,691,8,5),GOLD if i==shot else Color("728181"))

func text_at(pos:Vector2,value:String,size:int,color:Color):
	draw_string(ThemeDB.fallback_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
