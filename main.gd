extends Node2D

const Battle = preload("res://battle.gd")
const BRIDGE = preload("res://Content/StageArt/Plaza.png")
const HERO = preload("res://Content/StageArt/Directions.png")
const BOSS = preload("res://Content/StageArt/Boss.png")
const ATLAS = preload("res://Content/StageArt/Enemies.png")
const INK := Color("101f2b")
const GOLD := Color("ffca65")
const MINT := Color("64e5ce")
const RED := Color("ff775b")
const ORBS := [Vector2(870,634),Vector2(917,520),Vector2(1017,440),Vector2(1140,411)]
const PAD := Vector2(145,584)
const SKILLS := ["Corte","Guarda","Cura","Ruptura"]
var game := Battle.new()
var fingers := {}
var walking := Vector2.ZERO
var attacking := false
var evading := false
var pressed := false

func _ready() -> void:
	game.load_slot(1)
	Engine.max_fps=60
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func button(p:Vector2) -> int:
	if p.distance_to(PAD)<130: return 6
	if not game.active():
		if Rect2(1050,529,208,142).has_point(p): return 5
		if Rect2(275,545,444,112).has_point(p): return int((p.x-275)/148)
		return -1
	if p.distance_to(Vector2(1150,574))<94: return 5
	if p.distance_to(Vector2(1008,632))<66: return 4
	for i in 4:
		if p.distance_to(ORBS[i])<57: return i
	return -1

func _input(event:InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var id:=button(event.position)
			fingers[event.index]=[id,event.position]
			if id in [0,1,2,3]: game.action(id)
		else:
			fingers.erase(event.index)
	if event is InputEventScreenDrag and fingers.has(event.index):
		fingers[event.index][1]=event.position
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_4:
			game.action(event.keycode-KEY_1)

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		fingers.clear()

func _physics_process(dt:float) -> void:
	walking=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	attacking=Input.is_key_pressed(KEY_SPACE)
	evading=Input.is_key_pressed(KEY_SHIFT)
	for touch in fingers.values():
		match touch[0]:
			6: walking=((touch[1]-PAD)/80.0).limit_length()
			5: attacking=true
			4: evading=true
	if game.active():
		game.tick(dt,walking,attacking,evading)
	elif attacking and not pressed:
		game.advance()
	pressed=attacking
	if game.dirty and not game.active() and not game.blocked:
		if not has_meta("save_failed"):
			game.save()
			if game.dirty: set_meta("save_failed",true)
	elif not game.dirty and has_meta("save_failed"):
		remove_meta("save_failed")
	queue_redraw()

func panel(r:Rect2,c:Color,border:=Color.TRANSPARENT,radius:=18) -> void:
	var style:=StyleBoxFlat.new()
	style.bg_color=c
	style.border_color=border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func label(x:float,y:float,w:float,s:String,size:=23,col:=Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER,w,size,col)

func fighter(hero:bool) -> void:
	var n:=game.wave
	var p:=game.hero if hero else game.enemy
	var side:=not hero and game.hero.x>game.enemy.x
	var tex:Texture2D=HERO if hero else (BOSS if n==5 else ATLAS)
	var span:float=146 if hero else [0,134,154,115,162,172][n]
	var pivot:=Vector2(0.36,0.93) if hero else Vector2(0.5,[0.,0.86,0.89,0.98,0.90,0.97][n])
	var uv:=Rect2(0,0,1254,1254)
	if hero:
		var d:=game.facing
		var cell:= (0 if d.y<0 else 1) if absf(d.y)>absf(d.x) else (2 if d.x<0 else 3)
		uv=Rect2(627*(cell%2),627*floori(cell/2.0),627,627)
		pivot=Vector2([0.49,0.48,0.54,0.46][cell],[0.84,0.86,0.85,0.85][cell])
	if not hero and n<5:
		uv=Rect2([0,0,627,0,598][n],627 if n>2 else 0,627,627)
	draw_set_transform(p-camera(),0,Vector2(1,0.23))
	draw_circle(Vector2.ZERO,span*0.34,Color(0,0,0,0.4))
	draw_set_transform(p-camera(),0,Vector2(-1 if side else 1,1))
	var tint:=Color.WHITE
	if hero and game.dodge>0.9: tint=MINT
	if not hero and n==5 and game.foe<=75: tint=Color("ff977c")
	draw_texture_rect_region(tex,Rect2(-pivot*span,Vector2.ONE*span),uv,tint)
	draw_set_transform(Vector2.ZERO)

func camera() -> Vector2:
	if not game.active(): return Vector2(192,108)
	return (game.hero.lerp(game.enemy,0.22)-Vector2(640,405)).clamp(Vector2.ZERO,Vector2(384,216))

func orb(p:Vector2,r:float,title:String,accent:Color) -> void:
	draw_circle(p,r,Color("101f2be8"))
	draw_arc(p,r,0,TAU,48,accent,3)
	label(p.x-r,p.y+7,r*2,title,20,accent)

func _draw() -> void:
	draw_texture_rect(BRIDGE,Rect2(-camera(),Vector2(1664,936)),false)
	panel(Rect2(16,10,424,90),Color("101f2bec"))
	panel(Rect2(842,10,422,80),Color("101f2bec"))
	panel(Rect2(495,10,290,82),Color("101f2bdf"))
	label(26,42,205,"GUERREIRO",24,GOLD)
	label(230,42,192,"Nv. %d   ·   %d XP"%[game.rank(),game.xp],20)
	draw_rect(Rect2(38,58,380,13),Color("384653"))
	draw_rect(Rect2(38,58,380.0*game.hp/game.max_hp(),13),MINT)
	draw_rect(Rect2(38,81,3.8*game.rage,7),GOLD)
	label(418,45,444,"Praça dos Sinos",25)
	label(418,82,444,"ABRIGO" if not game.wave else "ENCONTRO   %d / 5"%game.wave,18,GOLD)
	if game.wave:
		label(846,44,412,game.NAMES[game.wave]+("  II" if game.wave==5 and game.foe<=75 else ""))
		draw_rect(Rect2(862,60,380,13),Color("384653"))
		draw_rect(Rect2(862,60,380.0*game.foe/game.HP[game.wave],13),RED)
	else:
		label(846,64,412,"Perfil %d   ·   %d PV"%[game.slot,game.hp])
	if game.active():
		if game.strike<0.55:
			draw_circle(game.enemy-camera(),152,Color("cf271155"))
			draw_arc(game.enemy-camera(),152,0,TAU,64,RED,5)
		fighter(game.hero.y<game.enemy.y)
		fighter(game.hero.y>=game.enemy.y)
		if game.guard>0: draw_arc(game.hero-camera()-Vector2(0,60),84,0,TAU,48,MINT,5)
		if game.delay>0.15:
			var angle:=game.facing.angle()
			draw_arc(game.hero-camera(),156,angle-1.15,angle+1.15,32,GOLD,6)
		draw_circle(PAD,84,Color("0d1621ab"))
		draw_arc(PAD,84,0,TAU,60,MINT,3)
		draw_circle(PAD+walking.limit_length()*51,33,MINT)
		orb(Vector2(1150,574),83,"Atacar",GOLD)
		orb(Vector2(1008,632),58,"Esquiva" if game.dodge<=0 else "%.1f"%game.dodge,MINT)
		for i in 4:
			var ready:bool=game.cooldown[i]<=0 and game.rage>=game.COST[i]
			orb(ORBS[i],51,SKILLS[i] if game.cooldown[i]<=0 else "%.1f s"%game.cooldown[i],GOLD if ready else Color("a4afbc"))
	else:
		var title:="Silencie o Sineiro"
		var sub:="Cada badalada apaga um nome. O próximo é o seu."
		if game.wave:
			title="Caminho livre" if game.wave<5 else "O sino se cala"
			sub="+%d XP   ·   Avance para recuperar até 20 PV"%game.XP[game.wave]
			if game.wave==5: sub="+90 XP   ·   Uma voz sob a ponte chama seu nome."
			if game.hp<=0:
				title="Derrota"
				sub="Volte ao abrigo para recuperar suas forças."
		panel(Rect2(241,218,798,186),Color("101f2bf2"),GOLD)
		label(241,298,798,title,41,GOLD)
		label(241,356,798,sub)
		if not game.wave:
			for i in 3:
				var x:=275+148*i
				panel(Rect2(x,545,138,112),INK,MINT)
				label(x,592,138,["Perfil","Espada","Traje"][i])
				label(x,628,138,str([game.slot,game.blade+1,game.coat+1][i]),21,GOLD)
	if game.active(): return
	panel(Rect2(1050,529,208,142),GOLD)
	var text:="Atacar" if game.active() else ("Voltar" if game.wave==5 or game.hp==0 else "Avançar")
	label(1050,610,208,text,29,INK)
	if game.dirty or game.blocked:
		label(0,698,1280,"Falha ao salvar. Tente de novo em Perfil." if game.dirty else "Perfil ilegível. Selecione outro.",21,RED)
