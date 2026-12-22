extends SceneTree

var screen
var frame:=0
var order:=[1,2,0,3,4]
var folder:="user://show_%d_"%Time.get_ticks_usec()

func press(index:int,pos:Vector2):
	var tap:=InputEventScreenTouch.new()
	tap.index=index
	tap.position=pos
	tap.pressed=true
	screen._input(tap)

func _process(_dt:float)->bool:
	if frame>=600: return true
	var step:=frame%120-20
	var job:int=order[frame/120]
	if step==-20:
		if screen: screen.free()
		screen=load("res://main.tscn").instantiate()
		screen.game.folder=folder
		root.add_child(screen)
		screen.set_physics_process(false)
		press(0,Vector2(830,210+62*job))
	if step<14: screen.angle=PI-.22+TAU*(step+20)/34.
	if step==14:
		press(0,Vector2(820,610))
		press(1,screen.PAD+Vector2(-16,-78))
	if step==19: press(2,Vector2(1008,632))
	if step==24: screen.fingers.erase(2)
	if step==35: press(3,Vector2(1150,574))
	if step==(39 if job in [2,4] else 51): screen.fingers.erase(1)
	if step==76: press(4,screen.ORBS[0])
	for tick in 3: screen._physics_process(1./60)
	if step==99: print(job," XP ",screen.game.xp," HP ",screen.game.hp)
	frame+=1
	return false
