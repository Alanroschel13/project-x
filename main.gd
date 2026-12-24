extends Node2D

const Battle = preload("res://battle.gd")
var view:=preload("res://view.gd").new()
const INK := Color("101f2b")
const GOLD := Color("ffca65")
const MINT := Color("64e5ce")
const RED := Color("ff775b")
const ORBS := [Vector2(870,634),Vector2(917,520),Vector2(1017,440),Vector2(1140,411)]
const PAD := Vector2(145,584)
const TREE_BUTTON:=Rect2(361,14,135,52)
const REFUND:=Rect2(42,25,212,56)
var evolving:=false
const Classes=preload("res://classes.gd")
const VILLAGERS=preload("res://Content/Prologue/moradores.png")
const PORTRAITS=[Rect2(236,70,360,360),Rect2(1080,109,360,360)]
const OUTFITS=[preload("res://Docs/ArtDirection/Concepts/homem.png"),preload("res://Docs/ArtDirection/Concepts/mulher.png")]
# As colunas da prancha seguem Tank, Archer, Warrior, Support, Magician.
const COLUMNS=[0,2,1,3,4]
const PREVIEW_MODE:=Rect2(18,16,185,42)
var show_model:=true
const CHANGE:=Rect2(746,16,202,41)
var villager:=0
var choosing_origin:=true
const GALLERY_BUTTON:=Rect2(492,16,165,48)
const BACK_BUTTON:=Rect2(1050,30,180,58)
const ENEMIES:=[
	["Veyr","O regente","Atacou Freixo em busca do poder dentro de você.","O sino revelou seu nome no instante do resgate.",Rect2(586,0,480,480)],
	["Brasa","A fera da paliçada","As escamas guardavam brasas vivas.","A fera se enrolou e atravessou a paliçada.",Rect2(0,110,392,392)],
	["Sir Oren","O guardião da ponte","Atrás da máscara de coruja, dois olhos azuis.","Um golpe do martelo cortou a rota de fuga.",Rect2(322,95,315,315)],
	["Mael","A alquimista","Seus frascos flutuavam sobre o mercado.","Quando se partiram, os telhados arderam.",Rect2(1030,122,352,352)],
	["Nerez","O oráculo de porcelana","Mariposas verdes anunciaram a névoa.","Em instantes, as ruas sumiram de vista.",Rect2(1350,118,320,320)]
]
var enemy_page:=-1
const TRAINING_BUTTON:=Rect2(785,13,82,40)
const PROLOGUE_BUTTON:=Rect2(1031,16,158,41)
var prologue:=preload("res://prologue.gd").new()
var story_path:="user://aether_story.cfg"
var story_seen:=false
var affinities:=[0,0]

var campaign:Battle
var selecting:=true
var selection:=1
var angle:=PI+.2
var game := Battle.new()
var fingers := {}
var walking := Vector2.ZERO
var attacking := false
var evading := false


func _ready() -> void:
	game.load_slot(1)
	add_child(view)
	add_child(prologue)
	prologue.z_index=10
	prologue.hide()
	prologue.finished.connect(finish_prologue)
	var story:=ConfigFile.new()
	if story.load(story_path)==OK:
		for i in 2:
			var value=story.get_value("opening","affinity%d"%i,0)
			if typeof(value)==TYPE_INT and value in [1,2]: affinities[i]=value
		var saved=story.get_value("opening","villager",-1)
		if typeof(saved)==TYPE_INT and saved in [0,1]:
			villager=saved
			story_seen=story.get_value("opening","freixo_seen",false)==true
			choosing_origin=not story_seen
	view.choose(selection,villager)
	view.preview(angle,0)
	if choosing_origin: view.hide()
	Engine.max_fps=60
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func button(p:Vector2) -> int:
	if p.distance_to(PAD)<130: return 6
	if game.safe() and p.y<100:
		for i in 3:
			if Rect2(873+128*i,16,122,70).has_point(p): return 7+i
	if p.distance_to(Vector2(1150,574))<94: return 5
	if p.distance_to(Vector2(1008,632))<66: return 4
	for i in 4:
		if p.distance_to(ORBS[i])<57: return i
	return -1

func toggle_training():
	if game.training:
		game=campaign
		campaign=null
	elif game.safe() and game.active():
		campaign=game
		game=Battle.new()
		game.job=campaign.job
		game.affinity=campaign.affinity
		game.dark=campaign.dark
		game.light=campaign.light
		game.xp=campaign.xp
		game.blade=campaign.blade
		game.coat=campaign.coat
		game.hp=game.max_hp()
		game.setup_training()
	else:
		return
	fingers.clear()
	view.yaw=0
	view.hero.rotation.y=0
	view.sync(game,0.)
	queue_redraw()

func _input(event:InputEvent) -> void:
	if prologue.visible:
		prologue.handle(event)
		return
	if choosing_origin:
		if event is InputEventScreenTouch and event.pressed:
			choose_origin(int(event.position.x>=640))
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_1,KEY_2]: choose_origin(event.keycode-KEY_1)
		return
	if selecting:
		select_input(event)
		return
	if evolving:
		tree_input(event)
		return
	if game.safe() and game.active() and ((event is InputEventScreenTouch and event.pressed and TREE_BUTTON.has_point(event.position)) or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_B)):
		evolving=true
		fingers.clear()
		queue_redraw()
		return
	if (game.safe() or game.training) and (
		(event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_T)
		or (event is InputEventScreenTouch and event.pressed and TRAINING_BUTTON.has_point(event.position))
	):
		toggle_training()
		return
	if game.safe() and ((event is InputEventKey and event.pressed and event.keycode==KEY_C) or (event is InputEventScreenTouch and event.pressed and Rect2(10,8,340,90).has_point(event.position))):
		if not game.dirty:
			fingers.clear()
			selection=game.job
			selecting=true
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var id:=button(event.position)
			fingers[event.index]=[id,event.position]
			if id>=7: game.equipment(id-7)
			elif id in [0,1,2,3]: game.action(id)
		else:
			fingers.erase(event.index)
	if event is InputEventScreenDrag and fingers.has(event.index):
		fingers[event.index][1]=event.position
		if fingers[event.index][0]==-1:
			view.orbit(event.relative.x*.005)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_4:
			if game.safe(): game.equipment(event.keycode-KEY_1)
			else: game.action(event.keycode-KEY_1)

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		fingers.clear()

func _physics_process(dt:float) -> void:
	if prologue.visible:
		prologue.tick(dt)
		return
	if choosing_origin or enemy_page>=0 or evolving: return
	if selecting:
		view.preview(angle,dt)
		queue_redraw()
		return
	walking=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	attacking=Input.is_key_pressed(KEY_SPACE)
	evading=Input.is_key_pressed(KEY_SHIFT)
	for touch in fingers.values():
		match touch[0]:
			6: walking=((touch[1]-PAD)/80.0).limit_length()
			5: attacking=true
			4: evading=true
	if Input.is_key_pressed(KEY_Q): view.orbit(-dt*2)
	if Input.is_key_pressed(KEY_E): view.orbit(dt*2)
	game.tick(dt,walking.rotated(view.yaw),attacking,evading)
	if game.dirty and not game.blocked:
		if not has_meta("save_failed"):
			game.save()
			if game.dirty: set_meta("save_failed",true)
	elif not game.dirty and has_meta("save_failed"):
		remove_meta("save_failed")
	view.sync(game,dt)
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
	if choosing_origin:
		draw_texture_rect(VILLAGERS,Rect2(0,0,1280,720),false)
		panel(Rect2(400,14,480,50),Color("091725e8"))
		label(400,48,480,"Quem vive esta história?",26,GOLD)
		for i in 2:
			panel(Rect2(160+i*640,610,320,68),Color("091725ed"),GOLD)
			label(160+i*640,652,320,["1   ·   Morador","2   ·   Moradora"][i],25)
		return
	if selecting:
		draw_select()
		return
	if evolving:
		draw_tree()
		return
	draw_combat()
	if game.safe() and game.active():
		panel(TREE_BUTTON,INK,GOLD,10)
		label(361,47,135,"Evolução %d"%game.points(),18,GOLD)
	var rim:=Color("c4a06c")
	panel(Rect2(20,18,332,72),Color("0b1726dc"),rim,14)
	draw_circle(Vector2(62,54),42,INK,true,-1,true)
	draw_arc(Vector2(62,54),41,0,TAU,72,GOLD,2,true)
	draw_texture_rect_region(VILLAGERS,Rect2(34,22,56,56),PORTRAITS[villager])
	if game.safe(): label(15,89,94,"Classe",13,GOLD)
	label(106,45,112,"%s %d"%[Classes.TITLE[game.job],game.rank()],18,GOLD)
	label(216,45,122,"%d XP"%game.xp,17)
	draw_rect(Rect2(112,55,218,9),Color("384653"))
	draw_rect(Rect2(112,55,218.0*game.hp/game.max_hp(),9),MINT)
	draw_rect(Rect2(112,72,218,5),Color("384653"))
	draw_rect(Rect2(112,72,2.18*game.rage,5),GOLD)
	panel(Rect2(504,13,272,40),Color("0c1728cf"),rim,18)
	var district:="Vila dos Sinos"
	if game.training: district="Pátio de treino"
	elif game.safe(): district="Abrigo  ·  Zona segura"
	elif game.hero.y<300: district="Santuário do Sino"
	else: district="Praça das Lanternas"
	label(504,40,272,district,18,GOLD)
	if game.safe() or game.training:
		panel(TRAINING_BUTTON,INK,GOLD,10)
		label(TRAINING_BUTTON.position.x,40,TRAINING_BUTTON.size.x,"Voltar" if game.training else "Treino",18,GOLD)
	if game.training:
		panel(Rect2(378,646,425,48),INK)
		label(378,677,425,Classes.SPECIAL_HINT[game.job],19,GOLD)
	if game.safe():
		for i in 3:
			var x:=873+128*i
			panel(Rect2(x,16,122,70),Color("0b1726dc"),rim,14)
			label(x,58,122,["Perfil","Arma","Traje"][i]+" "+str([game.slot,game.blade+1,game.coat+1][i]),18)
	if game.blocked or game.dirty:
		label(320,140,640,"Confira o perfil de salvamento",21,RED)
	elif game.notice>0 or game.safe():
		panel(Rect2(407,645,466,46),Color("0b1726dd"))
		label(407,675,466,game.message if game.notice>0 else "Siga pela estrada para explorar",19,GOLD)
	for i in view.labels.size():
		var tag=view.labels[i]
		if not view.actors[i].visible or not tag.get_meta("show",false) or view.cam.is_position_behind(tag.position): continue
		var pos:Vector2=view.cam.unproject_position(tag.position)
		var m=game.mobs[i]
		var size:=16 if game.hero.distance_to(m.pos)>650 else 18
		var font:=ThemeDB.fallback_font
		var start:=pos-Vector2(font.get_string_size(tag.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5,0)
		draw_string_outline(font,start,tag.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,INK)
		draw_string(font,start,tag.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tag.modulate)
		draw_rect(Rect2(pos+Vector2(-38,15),Vector2(76,6)),INK)
		draw_rect(Rect2(pos+Vector2(-37,16),Vector2(74.0*m.life/game.HP[m.kind],4)),RED)
	if game.active():
		draw_circle(PAD,84,Color("0d1621ab"))
		draw_arc(PAD,84,0,TAU,60,MINT,3)
		draw_circle(PAD+walking.limit_length()*51,33,Color("193444da"),true,-1,true)
		draw_arc(PAD+walking.limit_length()*51,32,0,TAU,48,MINT,3,true)
		orb(Vector2(1150,574),83,"Atacar",GOLD)
		orb(Vector2(1008,632),58,"Esquiva" if game.dodge<=0 else "%.1f"%game.dodge,MINT)
		for i in 4:
			var ready:bool=game.cooldown[i]<=0 and game.rage>=game.COST[i]
			orb(ORBS[i],51,game.skill_name(i) if game.cooldown[i]<=0 else "%.1f s"%game.cooldown[i],GOLD if ready else Color("a4afbc"))
	elif game.hp<=0:
		panel(Rect2(402,298,476,84),INK,GOLD)
		label(402,349,476,"Voltando ao abrigo…",30,GOLD)

func pick(i:int):
	selection=posmod(i,5)
	angle=PI+.2
	view.choose(selection,villager)

func enter():
	choosing_origin=false
	prologue.hide()
	view.show()
	if game.job!=selection:
		var next:=Battle.new()
		next.folder=game.folder
		next.job=selection
		next.load_slot(game.slot)
		game=next
	game.affinity=affinities[villager]
	view.yaw=0
	view.hero.rotation.y=0
	view.sync(game,0.)
	selecting=false

func choose_origin(index:int):
	villager=index
	view.choose(selection,villager)
	show_model=true
	choosing_origin=false
	story_seen=false
	begin_prologue()

func begin_prologue():
	fingers.clear()
	view.hide()
	prologue.start(villager)
	queue_redraw()

func finish_prologue():
	view.show()
	if not story_seen or prologue.affinity!=0:
		if prologue.affinity!=0: affinities[villager]=prologue.affinity
		story_seen=true
		var story:=ConfigFile.new()
		story.set_value("opening","freixo_seen",true)
		story.set_value("opening","villager",villager)
		for i in 2: story.set_value("opening","affinity%d"%i,affinities[i])
		if story.save(story_path)!=OK:
			push_warning("Não foi possível salvar a preferência do prólogo.")
	queue_redraw()

func gallery_tab(i:int) -> Rect2:
	return Rect2(50+i*238,585,222,84)

func open_enemy(index:int):
	enemy_page=index
	view.visible=index<0
	queue_redraw()

func select_input(event:InputEvent):
	if enemy_page>=0:
		if event is InputEventScreenTouch and event.pressed:
			if BACK_BUTTON.has_point(event.position): open_enemy(-1)
			for i in ENEMIES.size():
				if gallery_tab(i).has_point(event.position): open_enemy(i)
		elif event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE,KEY_G: open_enemy(-1)
				KEY_LEFT: open_enemy(posmod(enemy_page-1,ENEMIES.size()))
				KEY_RIGHT: open_enemy(posmod(enemy_page+1,ENEMIES.size()))
		return
	if (event is InputEventScreenTouch and event.pressed and GALLERY_BUTTON.has_point(event.position)) or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_G):
		open_enemy(0)
		return
	if event is InputEventScreenDrag and event.position.x<700:
		show_model=true
		angle+=event.relative.x*.01
	elif event is InputEventScreenTouch and event.pressed:
		if PREVIEW_MODE.has_point(event.position):
			show_model=not show_model
			return
		if CHANGE.has_point(event.position):
			choosing_origin=true
			view.hide()
			queue_redraw()
			return
		if PROLOGUE_BUTTON.has_point(event.position):
			begin_prologue()
			return
		for i in 5:
			if Rect2(746,191+i*62,445,55).has_point(event.position): pick(i)
		if Rect2(744,584,445,75).has_point(event.position): enter()
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_UP,KEY_LEFT: pick(selection-1)
			KEY_DOWN,KEY_RIGHT: pick(selection+1)
			KEY_P:
				if not event.echo: begin_prologue()
			KEY_Q: show_model=true; angle-=.15
			KEY_E: show_model=true; angle+=.15
			KEY_ENTER,KEY_SPACE:
				if not event.echo: enter()
			_:
				if event.keycode>=KEY_1 and event.keycode<=KEY_5: pick(event.keycode-KEY_1)

func draw_gallery():
	var entry:Array=ENEMIES[enemy_page]
	draw_texture_rect(prologue.HOST,Rect2(0,0,1280,720),false)
	draw_rect(Rect2(0,0,1280,720),Color("080f1aeb"))
	panel(BACK_BUTTON,INK,GOLD,12)
	label(1050,67,180,"Voltar",22,GOLD)
	panel(Rect2(52,66,466,466),INK,GOLD,4)
	draw_texture_rect_region(prologue.HOST,Rect2(56,70,458,458),entry[4])
	label(540,166,690,"O   C E R C O   D E   F R E I X O",18,GOLD)
	label(540,268,690,entry[0],64)
	label(540,314,690,entry[1],28,GOLD)
	label(540,400,690,entry[2],23)
	label(540,439,690,entry[3],23)
	for i in ENEMIES.size():
		var tab:=gallery_tab(i)
		var active:=i==enemy_page
		panel(tab,GOLD if active else INK,GOLD if active else Color("516070"),12)
		draw_texture_rect_region(prologue.HOST,Rect2(tab.position+Vector2(10,10),Vector2(64,64)),ENEMIES[i][4])
		label(tab.position.x+75,634,140,ENEMIES[i][0],21,INK if active else Color.WHITE)

func draw_select():
	if enemy_page>=0:
		draw_gallery()
		return
	var accent:Color=Classes.TRIM[selection]
	draw_rect(Rect2(682,0,598,720),Color("081725f4"))
	draw_rect(Rect2(682,0,3,720),accent)
	panel(CHANGE,INK,GOLD,9)
	label(746,43,202,"Trocar protagonista",17,GOLD)
	panel(PROLOGUE_BUTTON,INK,GOLD,9)
	label(1031,43,158,"Ver prólogo",18,GOLD)
	label(713,76,501,"A  P O N T E  D O S  N O M E S",17,GOLD)
	label(710,130,504,"Escolha seu caminho",36)
	label(710,164,504,["Ver prólogo para escolher Luz ou Trevas","Luz · Ruptura concede 1 s de proteção","Trevas · Ruptura causa 12 de dano extra"][affinities[villager]],18,GOLD)
	for i in 5:
		var y:=191+62*i
		var chosen:=i==selection
		panel(Rect2(746,y,445,55),Classes.COLOR[i] if chosen else Color("172b39"),accent if chosen else Color("314251"),9)
		draw_texture_rect_region(VILLAGERS,Rect2(755,y+4,47,47),PORTRAITS[villager])
		label(808,y+36,148,Classes.TITLE[i],23)
		label(946,y+35,232,Classes.ROLE[i],18,Color.WHITE if chosen else Color("b5c4cd"))
	label(695,526,552,Classes.TRAIT[selection],18)
	label(695,555,552,Classes.SPECIAL_HINT[selection],17,accent)
	panel(Rect2(744,584,445,75),GOLD,Color("ffe7a2"),13)
	label(744,632,445,"Seguir este caminho",26,INK)
	if not show_model:
		draw_rect(Rect2(0,0,682,720),INK)
		var column:int=COLUMNS[selection]
		var edges:=[0,396,680,993,1304,1672]
		var width:int=edges[column+1]-edges[column]
		var target:=Rect2(341-width*.39,4,width*.78,785*.78)
		draw_texture_rect_region(OUTFITS[villager],target,Rect2(edges[column],0,width,785))
		draw_rect(target,accent,false,2)
	panel(GALLERY_BUTTON,INK,GOLD,10)
	label(492,47,165,"Antagonistas",18,GOLD)
	panel(PREVIEW_MODE,INK,GOLD,10)
	label(18,44,185,"Ver ilustração" if show_model else "Ver modelo 3D",18,GOLD)
	panel(Rect2(130,615,430,82),Color("0a192be8"),accent,14)
	label(130,649,430,Classes.WEAPON[selection],23,accent)
	label(130,679,430,"%d PV   ·   %s"%[Classes.HEALTH[selection],"Arraste para girar" if show_model else "Arte conceitual"],17)

func draw_combat():
	var tint:Color=Classes.TRIM[game.job]
	if game.training and game.special_time<=0: draw_training_area(tint)
	if game.hurt_time>0.:
		var opacity:=game.hurt_time/.23*.42
		draw_rect(Rect2(0,0,1280,10),Color(RED,opacity))
		draw_rect(Rect2(0,710,1280,10),Color(RED,opacity))
	for event in game.impacts:
		var age:float=Battle.IMPACT_LIFE-event[2]
		var world:Vector3=view.point(event[0])+Vector3.UP*(2.15+age*1.7)
		if age<.25: draw_contact(event,age/.25,tint)
		if view.cam.is_position_behind(world): continue
		var at:=view.cam.unproject_position(world)-Vector2(18,0)
		var value:="-"+str(event[1])
		draw_string_outline(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,30,7,INK)
		draw_string(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,30,Color("ffdf82"))


func draw_contact(event:Array,age:float,tint:Color):
	var height:float=[0.,.82,1.19,1.4,1.45,1.92][event[3]]
	var world:=view.point(event[0])+Vector3.UP*height
	if view.cam.is_position_behind(world): return
	var center:=view.cam.unproject_position(world)
	var distance:=view.cam.global_position.distance_to(world)
	var size:=clampf(230./maxf(distance,1.),18.,44.)
	if event[4]: size*=1.28
	var fade:=1.-age
	var radius:=size*(.52+age*.83)
	draw_arc(center,radius,0.,TAU,24,Color(tint,fade*.76),maxf(1.,4.*fade),true)
	for i in 8:
		var angle:=TAU*i/8.+.18
		var dir:=Vector2.from_angle(angle)
		var start:=center+dir*radius*(.68 if i%2==0 else .81)
		var finish:=center+dir*(radius+size*fade*(.42 if i%2==0 else .27))
		draw_line(start,finish,Color(tint,fade*.94),maxf(1.,5.*fade),true)
		draw_line(start,start.lerp(finish,.61),Color(Color("fff4ce"),fade),maxf(1.,2.*fade),true)
	if age<.47:
		var star:=PackedVector2Array()
		for i in 12:
			var r:=size*(.66 if i%2==0 else .21)
			star.append(center+Vector2.from_angle(TAU*i/12.+.13)*r)
		draw_colored_polygon(star,Color(Color("fff6dc"),1.-age/.47))


func draw_skill_ring(center:Vector2,radius:float,tint:Color):
	var points:=PackedVector2Array()
	for i in 41:
		var angle:=TAU*i/40.
		var world:=view.point(center+Vector2.from_angle(angle)*radius)+Vector3.UP*.1
		if view.cam.is_position_behind(world): return
		points.append(view.cam.unproject_position(world))
	draw_polyline(points,tint,5.,true)


func draw_training_area(tint:Color):
	var target:=game.nearest(Classes.SPECIAL_RANGE[game.job])
	var direction:Vector2=game.facing
	if target and target.pos!=game.hero: direction=game.hero.direction_to(target.pos)
	var origin:Vector2=game.hero
	var reach:float=Classes.SPECIAL_RANGE[game.job]
	var line_color:=Color(tint,.58)
	match game.job:
		0:
			draw_skill_ring(origin,reach,line_color)
		1:
			var outline:=PackedVector2Array([origin])
			for i in 25: outline.append(origin+direction.rotated(-PI/2+PI*i/24.)*reach)
			outline.append(origin)
			draw_ground_outline(outline,line_color)
		2:
			var side:=direction.orthogonal()*Classes.RAJADA_HALF_WIDTH
			var end:=origin+direction*reach
			draw_ground_outline(PackedVector2Array([origin-side,end-side,end+side,origin+side,origin-side]),line_color)
		3:
			draw_skill_ring(origin,reach,line_color)
		4:
			if target: draw_skill_ring(target.pos,Classes.PULSE_RADIUS,line_color)

func draw_ground_outline(outline:PackedVector2Array,tint:Color):
	var points:=PackedVector2Array()
	for point in outline:
		var world:=view.point(point)+Vector3.UP*.1
		if view.cam.is_position_behind(world): return
		points.append(view.cam.unproject_position(world))
	draw_polyline(points,tint,2.5,true)

func talent_rect(side:int,tier:int) -> Rect2:
	return Rect2(63+604*side,165+99*tier,550,79)

func tree_input(event:InputEvent):
	var side:=-1
	var refund:=false
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE,KEY_B: evolving=false
			KEY_LEFT: side=0
			KEY_RIGHT: side=1
	elif event is InputEventScreenTouch and event.pressed:
		if BACK_BUTTON.has_point(event.position): evolving=false
		elif REFUND.has_point(event.position): refund=true
		else:
			for i in 2:
				var tier:=game.dark if i==0 else game.light
				if tier<5 and talent_rect(i,tier).has_point(event.position): side=i
	if refund and game.dark+game.light>0:
		game.dark=0
		game.light=0
		game.dirty=true
	if side>=0: game.learn(side)
	if game.dirty: game.save()
	queue_redraw()

func draw_tree():
	draw_texture_rect(prologue.SHOTS[prologue.SEAL][4],Rect2(0,0,1280,720),false)
	draw_rect(Rect2(0,0,1280,720),Color("080e20eb"))
	panel(BACK_BUTTON,INK,GOLD,10)
	label(1050,67,180,"Voltar",21,GOLD)
	panel(REFUND,INK,Color("8393a8"),10)
	label(42,61,212,"Redistribuir",20)
	label(275,48,730,"Evolução do selo",32)
	label(275,82,730,"Nível %d    ·    %d pontos disponíveis    ·    %d / 100 XP"%[game.rank(),game.points(),game.xp%100] if game.rank()<10 else "Nível máximo    ·    %d pontos disponíveis"%game.points(),19,GOLD)
	for side in 2:
		var level:=game.dark if side==0 else game.light
		var hue:=Color("c699ff") if side==0 else GOLD
		var x:=63+604*side
		label(x,142,550,("TREVAS" if side==0 else "LUZ")+"   %d / 5"%level,24,hue)
		draw_line(Vector2(x+36,190),Vector2(x+36,601),Color(hue,.52),3.)
		for i in 5:
			var rect:=talent_rect(side,i)
			var y:=rect.position.y
			var available:=i==level and game.points()>0
			var owned:=i<level
			var border:=hue if available or owned else Color("465166")
			panel(rect,Color("35244a" if side==0 else "44331e") if owned else Color("101c30"),border,13)
			draw_circle(Vector2(x+36,y+39),20,border)
			label(x+12,y+46,48,"+" if available else str(i+1),22,INK)
			draw_string(ThemeDB.fallback_font,Vector2(x+73,y+31),Battle.TALENTS[side][i][0],0,-1,21,hue)
			draw_string(ThemeDB.fallback_font,Vector2(x+73,y+60),Battle.TALENTS[side][i][1],0,-1,17,Color.WHITE)
			if owned: label(x+430,y+30,110,"Ativo",16,hue)
	label(80,688,1120,"Falha ao salvar. Volte e confira o perfil." if game.dirty else "Ganhe 1 ponto por nível. Toque em + para aprender. Redistribuir devolve os pontos.",18,RED if game.dirty else Color.WHITE)
