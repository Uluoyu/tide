extends "res://scenes/world/WorldSample.gd"

const P = Manager.Simulation.State.Places
const HOME = preload("res://assets/art/day/home.png")
const PEBBLE = preload("res://assets/art/day/pebblet.png")
const MAPS = {"farm":1,"beach":2,"mine_01":4,"home":0}
var s: Dictionary

func _ready() -> void:
	super()
	set_physics_process(false)

func sync(state: Dictionary) -> void:
	s = state
	feet = Vector2(s.x,s.y)
	minute = s.minute
	var phase: int = sim.window_index(s)
	window = sim.tides.schedule(s.seed,s.day)[phase]
	picked.clear()
	mined.clear()
	for i: int in 3:
		if s.today.shells & (1 << (3*phase+i)):
			picked.append(i)
		if s.today.mined & (1 << i):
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
	if index == 1 and (p.distance_to(P.YUN) < 16 or Rect2(335,139,40,26).has_point(p)):
		return false
	return super(p)

func target() -> String:
	var targets: Dictionary = {}
	match s.map:
		"farm":
			targets[P.YUN] = sim.day.dialogue(s)
			targets[P.FIELD] = sim.day.crop_action(s)
		"home": targets[P.BED] = "sleep"
		"beach":
			targets[P.BENCH] = "craft"
			var shell: int = P.spot(feet,shells)
			if shell >= 0 and not picked.has(shell) and sim.tide(s) == "low":
				targets[shells[shell]] = "gather"
		"mine_01":
			if not s.today.wild_gone:
				targets[P.FOE] = "encounter"
			var rock: int = P.spot(feet,P.ROCKS)
			if rock >= 0 and not mined.has(rock):
				targets[P.ROCKS[rock]] = "pick"
	for action: String in P.TRAVEL:
		if s.map == P.TRAVEL[action][0]:
			targets[P.TRAVEL[action][1]] = action
	var nearest: int = P.spot(feet,targets.keys())
	return targets.values()[nearest] if nearest != -1 else ""

func _hud(_ui: Canvas) -> void:
	pass # One shared HUD is drawn above maps and menus.

func _tag(p: Vector2, label: String, accent: Color = GOLD) -> void:
	var w: int = 12*label.length()+10
	panel(Rect2(p.x-floori(w/2.0),p.y-14,w,18),accent)
	centered(int(p.x),int(p.y),label,accent,11)

func _draw() -> void:
	if index == 0:
		draw_texture(HOME,Vector2.ZERO)
		_actor()
		_tag(Vector2(140,72),"睡觉")
		_tag(Vector2(240,224),"出门")
		return
	super()
	if index == 1 and feet.y < P.YUN.y:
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
			_tag(Vector2(190,131),"芸姨",AQUA)
			_tag(Vector2(237,116),"豆田")
			_tag(Vector2(142,224),"去浅滩")
			_tag(Vector2(355,132),"矿洞")
		2:
			_tag(Vector2(142,59),"回家园")
			_tag(Vector2(250,59),"制贝台",AQUA)
		4:
			_tag(Vector2(52,100),"回程梯")
			if not mined.has(P.CRYSTAL):
				_tag(Vector2(136,165),"结晶",AQUA)
			if not s.today.wild_gone:
				_tag(Vector2(336,112),"石砾仔")

func _garden() -> void:
	if feet.y >= P.YUN.y:
		_draw_yun(P.YUN)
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
	var p: Vector2 = P.FIELD
	draw_rect(Rect2(215,133,38,27),Color("80473b"))
	draw_rect(Rect2(217,134,34,23),Color("754352") if s.crop.wet else Color("c97d4d"))
	if s.crop.tilled:
		for i: int in 4:
			draw_rect(Rect2(219,136+5*i,30,2),Color("914b47"))
	if s.crop.planted:
		for i: int in range(-1,2):
			var root: Vector2 = p+Vector2(i*10,2)
			draw_line(root,root-Vector2(0,5+s.crop.age*4),Color("27503a"),2)
			for j: int in s.crop.age+1:
				var leaf: Vector2 = root+Vector2(3 if j%2 else -3,-5-j*4)
				draw_circle(leaf,4,Color("356549"))
				draw_circle(leaf-Vector2.ONE,3,Color("a9df54"))
			if sim.day.crop_action(s) == "harvest":
				diamond(root-Vector2(0,23),4,GOLD)
	if s.crop.wet:
		diamond(p+Vector2(14,-15),4,AQUA)

func _sea() -> void:
	super()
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
	for i: int in P.ROCKS.size():
		if mined.has(i):
			continue
		var p: Vector2 = P.ROCKS[i]
		draw_circle(p,13,DARK)
		draw_circle(p-Vector2(0,2),11,Color("817589"))
		for off: Vector2 in [Vector2(-6,-3),Vector2(4,-7),Vector2(3,3)]:
			diamond(p+off,6,Color("2384a5") if i == P.CRYSTAL else Color("b85d45"))
			diamond(p+off-Vector2.ONE,4,AQUA if i == P.CRYSTAL else GOLD)
	if not s.today.wild_gone:
		var pos: Vector2 = P.FOE+Vector2(roundi(4*sin(seconds*1.4)),roundi(2*sin(seconds*3)))
		draw_texture_rect_region(PEBBLE,Rect2(pos-Vector2(20,37),Vector2(40,40)),Rect2(0,0,80,80))
