extends Node2D

const Battle = preload("res://battle.gd")
var view:=preload("res://view.gd").new()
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
	add_child(view)
	view.sync(game,0,false,false)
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
		if fingers[event.index][0]==-1:
			view.orbit(event.relative.x*.005)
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
		if Input.is_key_pressed(KEY_Q): view.orbit(-dt*2)
		if Input.is_key_pressed(KEY_E): view.orbit(dt*2)
		game.tick(dt,walking.rotated(view.yaw),attacking,evading)
	elif attacking and not pressed:
		game.advance()
	pressed=attacking
	if game.dirty and not game.active() and not game.blocked:
		if not has_meta("save_failed"):
			game.save()
			if game.dirty: set_meta("save_failed",true)
	elif not game.dirty and has_meta("save_failed"):
		remove_meta("save_failed")
	view.sync(game,dt,walking.length()>.1,attacking)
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

func orb(p:Vector2,r:float,title:String,accent:Color) -> void:
	draw_circle(p+Vector2(0,3),r+2,Color("090f1980"),true,-1,true)
	draw_circle(p,r,Color("101b28d9"),true,-1,true)
	draw_arc(p,r,0,TAU,72,accent,2,true)
	draw_arc(p,r-6,0,TAU,72,Color(accent,.28),1,true)
	if title=="Atacar":
		draw_set_transform(p+Vector2(0,-14),.72)
		draw_colored_polygon(PackedVector2Array([Vector2(-8,12),Vector2(-8,-22),Vector2(0,-37),Vector2(8,-22),Vector2(8,12)]),accent)
		draw_line(Vector2(-17,12),Vector2(17,12),accent,5,true)
		draw_line(Vector2(0,12),Vector2(0,30),accent,6,true)
		draw_set_transform(Vector2.ZERO)
		label(p.x-r,p.y+44,r*2,title,19,accent)
	else:
		label(p.x-r,p.y+6,r*2,title,18,accent)

func _draw() -> void:
	var rim:=Color("c4a06c")
	panel(Rect2(20,18,332,72),Color("0b1726dc"),rim,14)
	draw_circle(Vector2(62,54),42,INK,true,-1,true)
	draw_arc(Vector2(62,54),41,0,TAU,72,GOLD,2,true)
	draw_texture_rect_region(preload("res://Content/StageArt/Directions.png"),Rect2(23,14,78,78),Rect2(714,54,397,397))
	label(106,45,112,"Nv. %d"%game.rank(),18,GOLD)
	label(216,45,122,"%d XP"%game.xp,17)
	draw_rect(Rect2(112,55,218,9),Color("384653"))
	draw_rect(Rect2(112,55,218.0*game.hp/game.max_hp(),9),MINT)
	draw_rect(Rect2(112,72,218,5),Color("384653"))
	draw_rect(Rect2(112,72,2.18*game.rage,5),GOLD)
	panel(Rect2(504,13,272,40),Color("0c1728cf"),rim,18)
	label(504,40,272,"Vila dos Sinos   ·   %d/5"%game.wave if game.wave else "Vila dos Sinos",18,GOLD)
	panel(Rect2(916,18,344,65),Color("0b1726dc"),rim,14)
	if game.wave:
		label(916,48,344,game.NAMES[game.wave]+("  II" if game.wave==5 and game.foe<=75 else ""),20)
		draw_rect(Rect2(940,60,296,8),Color("384653"))
		draw_rect(Rect2(940,60,296.0*game.foe/game.HP[game.wave],8),RED)
	else:
		label(916,57,344,"Perfil %d   ·   %d PV"%[game.slot,game.hp])
	if game.active():
		draw_circle(PAD,84,Color("0d1621ab"))
		draw_arc(PAD,84,0,TAU,60,MINT,3)
		draw_circle(PAD+walking.limit_length()*51,33,Color("193444da"),true,-1,true)
		draw_arc(PAD+walking.limit_length()*51,32,0,TAU,48,MINT,3,true)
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
