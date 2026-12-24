extends Node2D

signal finished

const SKIP:=Rect2(1080,27,164,46)
const SIZE:=Vector2(1280,720)
const HOST=preload("res://Content/Prologue/generais.png")
const SHOTS:=[
	[7.5,"Freixo","O sino de Freixo guardava os nomes de quem vivia aqui.","",preload("res://Content/Prologue/freixo.webp")],
	[6.5,"A ordem de Veyr","Veyr fez soar o diapasão. Seus quatro generais avançaram.","“Cerquem a vila. Quero saber em quem esse poder dorme.”",HOST],
	[6.5,"O cerco","Brasa se enrolou numa bola de fogo e rompeu a paliçada.","Com um golpe de martelo, Sir Oren partiu a ponte.",HOST],
	[6.5,"A queda","Os frascos de Mael espalharam fogo pelos telhados.","Sob a névoa de Nerez, Veyr arrancou o sino. A vila desabou.",HOST],
	[8.0,"O despertar","Uma criança gritou sob as pedras. Você estendeu a mão.","Por um instante, o barulho do desabamento cessou.",preload("res://Content/Prologue/ruinas.webp")],
	[8.0,"O selo","Você viu a divindade selada dentro de si. Ela ainda dormia.","Uma centelha atravessou o ouro e ergueu a laje. A criança saiu.",preload("res://Content/Prologue/selo.png")],
	[5.5,"Duas naturezas","","",preload("res://Content/Prologue/selo.png")],
	[7.5,"A resposta do sino","Nas mãos de Veyr, o sino soou sozinho e disse seu nome.","“Encontrei você.”",HOST]
]
const LIGHT:=Color("f0e4c8")
const GOLD:=Color("f3c67f")
const INK:=Color("0d1822")
var shot:=0
var elapsed:=0.

var resident:=0
const SEAL:=5
const DECISION:=6
const REVEAL:=7
const OPTIONS:=[Rect2(45,590,570,99),Rect2(665,590,570,99)]
const VIOLET:=Color("d7afff")
var affinity:=0
var resonance:=AudioStreamPlayer.new()

func _ready():
	add_child(resonance)
	resonance.volume_db=-12.
	var tone:=AudioStreamWAV.new()
	tone.format=AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate=22050
	var samples:=PackedByteArray()
	samples.resize(tone.mix_rate*3*2)
	for i in tone.mix_rate*3:
		var t:=float(i)/tone.mix_rate
		var phase:=TAU*392.*t
		var wave:=.48*sin(phase)+.22*sin(phase*2.01)+.14*sin(phase*2.71)*exp(-3.*t)
		samples.encode_s16(i*2,roundi(32767.*wave*minf(t*90.,1.)*exp(-1.9*t)))
	tone.data=samples
	resonance.stream=tone

func start(index:int):
	resident=index
	affinity=0
	resonance.stop()
	shot=0
	elapsed=0.
	show()
	queue_redraw()

func deciding() -> bool:
	return shot==DECISION and affinity==0

func choose(value:int):
	affinity=value
	elapsed=0.
	queue_redraw()

func advance():
	if deciding(): return
	shot+=1
	if shot==REVEAL: resonance.play()
	if shot>=SHOTS.size():
		end()
		return
	elapsed=0.
	queue_redraw()

func end():
	resonance.stop()
	hide()
	finished.emit()

func tick(dt:float):
	if deciding(): return
	elapsed+=dt
	if elapsed>=float(SHOTS[shot][0]):
		advance()
	else:
		queue_redraw()

func handle(event:InputEvent):
	if event is InputEventScreenTouch and event.pressed:
		if SKIP.has_point(event.position): end()
		elif deciding():
			for i in OPTIONS.size():
				if OPTIONS[i].has_point(event.position): choose(i+1)
		else: advance()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE: end()
		elif deciding() and event.keycode in [KEY_1,KEY_2]: choose(event.keycode-KEY_1+1)
		elif event.keycode in [KEY_SPACE,KEY_ENTER]: advance()

func _draw():
	if not visible: return
	var settings:Array=SHOTS[shot]
	var art:Texture2D=settings[4]
	var p:=clampf(elapsed/float(settings[0]),0.,1.)
	var zoom:=1.01+p*.073
	if shot in [2,3]: zoom=1.73+.12*p
	if shot==REVEAL: zoom=2.05+.34*p
	var native:=art.get_size()
	var cover:=maxf(SIZE.x/native.x,SIZE.y/native.y)
	var scaled:=native*cover*zoom
	var offset:=(SIZE-scaled)*.5+Vector2((p-.5)*18.,0.)
	if shot==REVEAL: offset.y=270.-scaled.y*.18
	if shot in [SEAL,DECISION]: offset.y=91.-p*16.
	if shot==1: offset.y=92.-p*28.
	if shot in [2,3]:
		offset.x=0. if shot==2 else SIZE.x-scaled.x
		offset.y=310.-scaled.y*.266
	draw_rect(Rect2(Vector2.ZERO,SIZE),INK)
	draw_texture_rect(art,Rect2(offset,scaled),false)
	var fade:=minf(smoothstep(0.,.52,elapsed),smoothstep(0.,.46,float(settings[0])-elapsed))
	if shot==DECISION:
		fade=1. if deciding() else smoothstep(0.,.46,float(settings[0])-elapsed)
		if affinity!=0:
			draw_rect(Rect2(Vector2.ZERO,SIZE),Color(Color("ffaa34") if affinity==1 else Color("5012bb"),.22))
	draw_rect(Rect2(Vector2.ZERO,SIZE),Color(INK,1.-fade))
	draw_rect(Rect2(0,0,1280,92),Color(INK,.89))
	draw_rect(Rect2(0,519,1280,201),Color(INK,.93))
	draw_rect(Rect2(45,527,60,3),GOLD)
	text_at(Vector2(43,62),"PRÓLOGO · A QUEDA DE FREIXO",22,LIGHT)
	draw_rect(SKIP,Color("28353b"),true)
	draw_rect(SKIP,Color(GOLD,.62),false,1.)
	text_at(SKIP.position+Vector2(19,30),"Pular prólogo",18,LIGHT)
	if deciding():
		text_at(Vector2(45,565),"A guarda se aproxima. Como você protege os sobreviventes?",28,LIGHT)
		for i in OPTIONS.size():
			var box:Rect2=OPTIONS[i]
			var color:=GOLD if i==0 else VIOLET
			draw_rect(box,Color("142339"))
			draw_rect(box,color,false,2.)
			text_at(box.position+Vector2(20,39),["1   Luz · Erguer uma barreira","2   Trevas · Atacar a guarda"][i],25,color)
			text_at(box.position+Vector2(20,76),["Ruptura concede 1 s de proteção.","Ruptura causa 12 de dano extra."][i],20,LIGHT)
		return
	if shot==DECISION:
		var light:=affinity==1
		text_at(Vector2(44,579),"Luz" if light else "Trevas",38,GOLD if light else VIOLET)
		text_at(Vector2(45,625),"A barreira segurou as flechas até a última família passar." if light else "Sua sombra derrubou a guarda. As famílias escaparam.",26,LIGHT)
		text_at(Vector2(45,661),"No selo, a chama da divindade brilhou em ouro." if light else "No selo, a chama da divindade ficou violeta.",26,LIGHT)
		return
	text_at(Vector2(44,579),settings[1],38,GOLD)
	text_at(Vector2(45,625),settings[2],26,LIGHT)
	var line:String=settings[3]
	if shot==0:
		line=["Naquela manhã, você levava lenha para o forno da vila.","Naquela manhã, você levava maçãs para a feira."][resident]
	text_at(Vector2(45,661),line,26,LIGHT)
	text_at(Vector2(1060,676),"Toque para avançar",18,Color("b8cbc7"))
	for i in SHOTS.size():
		draw_rect(Rect2(45+14*i,691,8,5),GOLD if i==shot else Color("728181"))

func text_at(pos:Vector2,value:String,size:int,color:Color):
	draw_string(ThemeDB.fallback_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
