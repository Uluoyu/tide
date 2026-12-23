extends "res://scenes/world/WorldSample.gd"

const P = Manager.Simulation.State.Places
const HOME = preload("res://assets/art/day/home.png")
const Mine = Manager.Simulation.Day.Mine
const State = Manager.Simulation.State
const MAPS = {"town":3,"farm":1,"beach":2,"mine_01":4,"home":0}
var s: Dictionary
var room: Dictionary

func _ready() -> void:
	super()
	set_physics_process(false)

func sync(state: Dictionary) -> void:
	s = state
	if index == 4:
		room = Mine.layout(s)
	feet = Vector2(s.x,s.y)
	minute = s.minute
	var phase: int = sim.window_index(s)
	window = sim.tides.schedule(s.seed,s.day)[phase]
	picked.clear()
	mined.clear()
	for i: int in 3:
		if s.today.shells & (1 << (3*phase+i)):
			picked.append(i)
		if Mine.mined(s,i):
			mined.append(i)
	if not can_walk(feet.round()):
		feet = P.ENTRANCES[s.map]
	_set_light()
	queue_redraw()

func update_world(delta: float, moving: bool) -> void:
	seconds += delta
	notice_left = maxf(0,notice_left-delta)
	if moving:
		_walk(delta * (0.55 if s.energy <= 20 else 1.0))
	else:
		stride = 0
	_set_light()
	queue_redraw()

func can_walk(p: Vector2) -> bool:
	if index == 0:
		return Rect2(100,111,280,96).has_point(p) and not Rect2(106,110,65,42).has_point(p) and not (p.y > 165 and (p.x < 138 or p.x > 341))
	if index == 4:
		if not WALK_AREA[4].has_point(p):
			return false
		for wall: Rect2 in room.walls:
			if wall.has_point(p):
				return false
		for i: int in 3:
			if i not in mined and p.distance_to(room.rocks[i]) < 12:
				return false
		return true
	if index == 1 and ((P.yun_home(s) and p.distance_to(P.YUN) < 16) or Rect2(335,139,40,26).has_point(p)):
		return false
	return super(p)

func target() -> String:
	var targets: Dictionary = {}
	match s.map:
		"farm":
			if P.yun_home(s):
				targets[P.YUN] = sim.day.dialogue(s)
			targets[P.SHIP] = "ship"
			for i: int in P.FIELDS.size():
				targets[P.FIELDS[i]] = sim.day.crop_action(s,i)
		"home":
			targets[P.BED] = "sleep"
			targets[P.BOX] = "box"
		"town":
			targets[P.SHOP] = "shop"
			targets[P.LAB] = "lab"
			if not P.yun_home(s):
				targets[P.resident(s,"yun")] = sim.day.dialogue(s)
			for id: String in ["man","lin"]:
				targets[P.resident(s,id)] = id
		"beach":
			targets[P.BENCH] = "craft"
			var shell: int = P.spot(feet,shells)
			if shell >= 0 and not picked.has(shell) and sim.tide(s) == "low":
				targets[shells[shell]] = "gather"
		"mine_01": targets = Mine.targets(s,room)
	for action: String in P.TRAVEL:
		if action not in P.PATHS and s.map == P.TRAVEL[action][0]:
			targets[P.TRAVEL[action][1]] = action
	var nearest: int = P.spot(feet,targets.keys())
	return targets.values()[nearest] if nearest != -1 else ""

func _actor() -> void:
	var col: int = WALK[int(stride*10)%4] if stride > 0 else 0
	var p: Vector2 = feet.round()
	draw_rect(Rect2(p-Vector2(9,2),Vector2(18,3)),Color("20204166"))
	draw_player(p,s.look,col,facing)
	if index == 4:
		draw_rect(Rect2(p+Vector2(7,-15),Vector2(6,9)),DARK)
		draw_rect(Rect2(p+Vector2(8,-14),Vector2(4,6)),GOLD)

func _villager() -> void:
	# Continue the east-west lane through the cobblestones to the street edge.
	for row: int in 4:
		for col: int in 4:
			var x: int = 422+col*16+(row%2)*8
			draw_rect(Rect2(x,152+row*8,15,7),Color("c9917644"))
	for x: int in range(202,302,12):
		var h: int = 83+roundi(8*sin((x-202)*PI/100))
		draw_line(Vector2(x,h),Vector2(x+12,h),DARK,2)
		draw_circle(Vector2(x,h+3),3,GOLD)
	if not P.yun_home(s):
		_draw_yun(P.resident(s,"yun"))
	draw_player(P.resident(s,"man"),2)
	draw_player(P.resident(s,"lin"),3)

func _hud(_ui: Canvas) -> void:
	pass

func _tag(p: Vector2, label: String, accent: Color = GOLD) -> void:
	var w: int = 11*label.length()+10
	var area: Rect2 = Rect2(p.x-floori(w/2.0),p.y-12,w,16)
	if area.intersects(Rect2(feet-Vector2(10,27),Vector2(20,28))):
		return
	_cut_rect(area,Color("472816ed"),3)
	centered(int(p.x),int(p.y),label,accent,11)

func _sign(action: String, at: Vector2, label: String) -> void:
	var direction: Vector2 = P.PATHS[action].direction
	var close: bool = P.nearby_path(s.map,feet) == action
	var tint: Color = GOLD if close else CREAM
	var width: int = 11*label.length()+28
	var area: Rect2 = Rect2(at-Vector2(floori(width/2.0),9),Vector2(width,18))
	if area.intersects(Rect2(feet-Vector2(10,27),Vector2(20,28))):
		area.position.x += (width+3) * (-1 if at.x > 240 else 1)
	timber(area,tint)
	text_at(int(area.position.x)+20,int(at.y)+4,label,INK,11)
	var tip: Vector2 = area.position+Vector2(10,9)+direction*roundi(sin(seconds*4))
	for i: int in 4:
		for side: int in [-1,1]:
			var point: Vector2 = tip+direction*(1-i)+direction.orthogonal()*side*i
			draw_rect(Rect2(point-Vector2.ONE,Vector2(3,3)),INK)

func _draw() -> void:
	if index == 0:
		draw_texture(HOME,Vector2.ZERO)
		_actor()
		_tag(Vector2(140,72),"睡觉")
		_chest(P.BOX,AQUA)
		_tag(Vector2(320,104),"潮灵箱",AQUA)
		_tag(Vector2(240,224),"出门")
		return
	super()
	if index == 1 and P.yun_home(s) and feet.y < P.YUN.y:
		_draw_yun(P.YUN)
	if index != 4:
		var dusk: float = clampf((minute-630)/180.0,0.0,1.0)
		draw_rect(Rect2(0,0,480,270),Color(1,0.42,0.17,sin(dusk*PI)*0.18))
		draw_rect(Rect2(0,0,480,270),Color(0.08,0.12,0.35,dusk*0.57))
		if index == 1 and dusk > 0:
			for x: int in [110,179]:
				draw_circle(Vector2(x,99),26,Color(1,0.65,0.22,dusk*0.14))
				draw_rect(Rect2(x-8,88,17,14),Color(1,0.82,0.44,dusk*0.85))
	match index:
		1:
			_tag(Vector2(145,65),"小屋")
			if P.yun_home(s):
				_tag(Vector2(184,133),"芸姨",AQUA)
			_sign("town",Vector2(41,110),"灯塔街")
			_tag(Vector2(295,201),"收购箱")
			_sign("beach",Vector2(141,219),"浅滩")
			_tag(Vector2(355,132),"矿洞")
		2:
			_sign("farm",Vector2(141,36),"农场")
			_tag(Vector2(250,59),"制贝台",AQUA)
		3:
			_tag(Vector2(145,95),"研究站",AQUA)
			_tag(Vector2(347,95),"杂货店")
			_sign("return_farm",Vector2(446,110),"农场")
			for id: String in ["yun","man","lin"]:
				if id != "yun" or not P.yun_home(s):
					_tag(P.resident(s,id)-Vector2(0,31),Manager.Simulation.Day.Town.NAMES[id],AQUA)
		4:
			_tag(Vector2(45,106),"回程")
			if s.depth in [1,5]:
				_tag(Vector2(91,72),"电梯",AQUA)
			for i: int in 2:
				if not Mine.gone(s,i):
					_tag(room.foes[i]-Vector2(0,34),sim.day.rules.species[room.species[i]].name)

func _chest(p: Vector2, tint: Color) -> void:
	draw_rect(Rect2(p-Vector2(13,18),Vector2(26,19)),DARK)
	draw_rect(Rect2(p-Vector2(12,16),Vector2(24,15)),Color("ac6643"))
	draw_rect(Rect2(p-Vector2(12,12),Vector2(24,3)),tint)
	diamond(p-Vector2(0,7),4,DARK)
	diamond(p-Vector2(0,7),2,tint)

func _garden() -> void:
	if P.yun_home(s) and feet.y >= P.YUN.y:
		_draw_yun(P.YUN)
	_chest(P.SHIP,GOLD)
	# Stone arch and timber lintel on the eastern cliff.
	for i: int in 7:
		var q: Vector2 = Vector2(355,165)+Vector2(cos(i*PI/6),-sin(i*PI/6))*20
		draw_circle(q,11,DARK)
		draw_circle(q,9,Color("747083"))
		draw_circle(q-Vector2(1,3),6,Color("ae9b8e"))
	draw_rect(Rect2(341,148,28,20),DARK)
	for x: int in [337,369]:
		draw_rect(Rect2(x,145,5,24),Color("955440"))
	draw_rect(Rect2(334,143,43,5),Color("d59356"))
	for i: int in 3:
		draw_rect(Rect2(345-i,163+i*4,20+2*i,2),MUTED)
	for plot: int in P.FIELDS.size():
		_plot(plot)

func _plot(plot: int) -> void:
	var p: Vector2 = P.FIELDS[plot]
	var crop: Dictionary = State.field(s,plot)
	draw_rect(Rect2(p-Vector2(19,16),Vector2(38,27)),Color("80473b"))
	draw_rect(Rect2(p-Vector2(17,15),Vector2(34,23)),Color("754352") if crop.wet else Color("c97d4d"))
	if crop.tilled:
		for i: int in 4:
			draw_rect(Rect2(p+Vector2(-15,-13+5*i),Vector2(30,2)),Color("914b47"))
	if crop.planted:
		for i: int in range(-1,2):
			var root: Vector2 = p+Vector2(i*10,2)
			draw_line(root,root-Vector2(0,5+crop.age*4),Color("27503a"),2)
			for j: int in crop.age+1:
				var leaf: Vector2 = root+Vector2(3 if j%2 else -3,-5-j*4)
				draw_circle(leaf,4,Color("356549"))
				draw_circle(leaf-Vector2.ONE,3,Color("a9df54"))
			if sim.day.crop_action(s,plot) == "harvest":
				diamond(root-Vector2(0,23),4,GOLD)
	if crop.wet:
		diamond(p+Vector2(14,-15),4,AQUA)

func _sea() -> void:
	super()
	# Clear the fence behind the north path and add a short plank ramp.
	for i: int in 7:
		var y: int = 36+i*6
		draw_rect(Rect2(111,y,60,6),Color("854833"))
		draw_rect(Rect2(112,y,58,5),Color("dc9653") if i%2 else Color("e4a967"))
		draw_rect(Rect2(112,y,58,1),GOLD)
		for x: int in [114,166]:
			draw_rect(Rect2(x,y+2,2,2),DARK)
	for x: int in [235,260]:
		draw_rect(Rect2(x,77,5,10),Color("73413c"))
	draw_rect(Rect2(230,69,40,11),DARK)
	draw_rect(Rect2(231,70,38,7),Color("c87b46"))
	diamond(Vector2(250,70),6,AQUA)
	if minute >= window.x-40 and minute < window.x:
		for p: Vector2 in shells:
			if p.y < Coast.shoreline(p.x,minute,window):
				draw_arc(p,5,0,PI,7,CREAM,2)

func _cave() -> void:
	for wall: Rect2 in room.walls:
		draw_rect(wall.grow(1),DARK)
		draw_rect(wall,Color("5d516a"))
		draw_rect(Rect2(wall.position,Vector2(wall.size.x,3)),Color("9a8ca1"))
	if s.depth in [1,5]:
		_chest(P.LIFT,AQUA if s.repair == 2 else GOLD)
	if Mine.hits(s) < 3:
		for j: int in 3-Mine.hits(s):
			diamond(room.vein+Vector2(9*j-9,0),9,DARK)
			diamond(room.vein+Vector2(9*j-9,-2),7,Color("ff8356"))
			diamond(room.vein+Vector2(9*j-9,-4),4,GOLD)
	for i: int in 3:
		var p: Vector2 = room.rocks[i]
		if mined.has(i):
			if i == room.ladder and s.depth < 5:
				draw_circle(p,13,DARK)
				for dx: int in [-6,6]:
					draw_rect(Rect2(p+Vector2(dx-1,-10),Vector2(3,21)),GOLD)
				for dy: int in [-7,0,7]:
					draw_rect(Rect2(p+Vector2(-6,dy),Vector2(12,2)),GOLD)
				_tag(p-Vector2(0,17),"下层",AQUA)
			continue
		draw_circle(p,13,DARK)
		draw_circle(p-Vector2(0,2),11,Color("817589"))
		for off: Vector2 in [Vector2(-6,-3),Vector2(4,-7),Vector2(3,3)]:
			diamond(p+off,6,Color("2384a5") if i == P.CRYSTAL else Color("b85d45"))
			diamond(p+off-Vector2.ONE,4,AQUA if i == P.CRYSTAL else GOLD)
	for i: int in 2:
		if not Mine.gone(s,i):
			var pos: Vector2 = room.foes[i]+Vector2(roundi(5*sin(seconds*1.4+i)),roundi(2*sin(seconds*3)))
			draw_spirit(sim.day.rules.species[room.species[i]].frame,pos,false,Color.WHITE,40)
