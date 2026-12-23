extends "res://scenes/ui/SampleCanvas.gd"

const Manager = preload("res://autoload/GameManager.gd")
const Coast = preload("res://src/time/Coast.gd")
const WALKER = preload("res://assets/art/harbor/walker.png")
const GROUND = [null, preload("res://assets/art/studies/farm.png"),
	preload("res://assets/art/studies/beach.png"), preload("res://assets/art/studies/town.png"),
	preload("res://assets/art/studies/mine.png")]
const TREE = preload("res://assets/art/studies/tree.png")
const BLUE_TREE = preload("res://assets/art/studies/night_tree.png")
const HOUSE = preload("res://assets/art/studies/house.png")
const INN = preload("res://assets/art/studies/inn.png")
const TITLE = ["", "海风农场", "月牙浅滩", "灯塔街", "山崖矿洞"]
const YUN = Vector2(267,166)
const SAFE = Vector2(182,88)
const EXIT = Vector2(50,157)
const WALK = [1,0,2,0]
const ORE_SPOTS = Manager.Simulation.State.Places.ROCKS
const PLOTS = [Vector2(211,149),Vector2(234,149),Vector2(257,149),Vector2(211,127),Vector2(234,127),Vector2(257,127)]
const START = [Vector2.ZERO, Vector2(147,144), SAFE, Vector2(249,174), Vector2(184,163)]
const Canvas = preload("res://scenes/ui/SampleCanvas.gd")
const WALK_AREA = [Rect2(), Rect2(12,50,364,180), Rect2(9,70,462,158), Rect2(12,65,456,144), Rect2(34,78,412,135)]
const DIALOGUE = "潮水退下时，沿着白色泡沫走，就能找到月牙浅滩的潮池。听见海浪声变响，记得带上捡到的贝壳，早点回岸上来。"
var sim: Manager.Simulation = Manager.Simulation.new(Manager.Registry.time_config())
var window: Vector2i
var minute: int
var feet: Vector2
var facing: int = 0
var stride: float = 0.0
var tick: float = 0.0
var watered: Array[int] = []
var shells: Array[Vector2] = []
var picked: Array[int] = []
var rescues: int = 0
var talking: bool = false
var lit: bool = true
var ore: int = 0
var mined: Array[int] = []
var creature: Vector2 = Vector2(336,151)
var notice: String = ""
var notice_left: float = 0.0
var flash_at: Vector2
var scenery: Array[Dictionary] = []
var barriers: Array[Rect2] = []
var light: ShaderMaterial
var overlay: Canvas
var dialogue: Label

func _init(number: int) -> void:
	index = number
	shells.assign(Manager.Simulation.State.Places.SHELLS)
	minute = [0, 12, 200, 852, 545][index]
	feet = START[index]
	window = sim.tides.schedule(42, 1)[0]
	match index:
		1:
			_place(HOUSE, Vector2(145,128), Rect2(-56,-53,112,54))
			for p: Vector2 in [Vector2(37,102), Vector2(65,84), Vector2(263,68), Vector2(323,73), Vector2(313,143), Vector2(362,114), Vector2(42,270), Vector2(343,245)]:
				_place(TREE,p,Rect2(-8,-14,17,18))
			barriers.assign([Rect2(12,199,100,10),Rect2(170,210,187,9),Rect2(210,82,139,10),Rect2(16,121,53,9)])
		2:
			barriers.assign([Rect2(104,52,80,10),Rect2(328,43,68,10)])
		3:
			for p: Vector2 in [Vector2(145,149),Vector2(347,146)]:
				_place(INN,p,Rect2(-56,-53,112,54))
			_place(BLUE_TREE,Vector2(58,134),Rect2(-8,-14,17,18))
			_place(BLUE_TREE,Vector2(448,142),Rect2(-8,-14,17,18))
			for x: int in [36,236,412]:
				barriers.append(Rect2(x-5,163,11,14))
		4:
			barriers.assign([Rect2(264,62,45,22),Rect2(407,156,42,33),Rect2(145,195,47,19),Rect2(310,193,45,22)])
	scenery.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.base.y < b.base.y)

func _place(texture: Texture2D, point: Vector2, rect: Rect2) -> void:
	var anchor: Vector2 = Vector2(40,84) if texture == TREE or texture == BLUE_TREE else Vector2(66,105)
	scenery.append({"base":point, "image":texture, "pos":point-anchor, "block":Rect2(point+rect.position,rect.size)})

func _ready() -> void:
	if index in [3,4]:
		var mask: ColorRect = ColorRect.new()
		mask.size = Vector2(480,270)
		mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
		light = ShaderMaterial.new()
		light.shader = preload("res://assets/ui/light.gdshader")
		mask.material = light
		add_child(mask)
		_set_light()
	overlay = Canvas.new()
	overlay.draw.connect(_hud.bind(overlay))
	add_child(overlay)
	if index == 3:
		dialogue = Label.new()
		dialogue.theme = THEME
		dialogue.position = Vector2(52,196)
		dialogue.size = Vector2(389,49)
		dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dialogue.text = DIALOGUE
		dialogue.visible = false
		add_child(dialogue)

func _set_light() -> void:
	if light:
		light.set_shader_parameter("lamp",feet.round() + Vector2(8,-11))
		light.set_shader_parameter("town",index == 3)
		light.set_shader_parameter("radius",87.0 if lit else 26.0)
		light.set_shader_parameter("pulse",sin(seconds*3.7))

func can_walk(point: Vector2) -> bool:
	if not WALK_AREA[index].has_point(point):
		return false
	for obj: Dictionary in scenery:
		var rect: Rect2 = obj.block
		if rect.has_point(point):
			return false
	for rect: Rect2 in barriers:
		if rect.has_point(point):
			return false
	match index:
		2: return point.y < Coast.shoreline(point.x,minute,window) and not Coast.in_pool(point)
		3: return point.distance_to(YUN) > 10
		4:
			for i: int in ORE_SPOTS.size():
				if not mined.has(i) and point.distance_to(ORE_SPOTS[i]) < 13:
					return false
	return true

func _physics_process(delta: float) -> void:
	seconds += delta
	notice_left = maxf(0,notice_left-delta)
	if not talking:
		_walk(delta)
		if index == 2:
			tick += delta
			if tick >= 1.0:
				tick -= 1.0
				advance(1)
	_set_light()
	queue_redraw()
	overlay.queue_redraw()

func _walk(delta: float) -> void:
	var direction: Vector2 = Input.get_vector("move_left","move_right","move_up","move_down")
	if direction != Vector2.ZERO:
		var motion: Vector2 = direction * 83.0 * delta
		for step: Vector2 in [Vector2(motion.x,0), Vector2(0,motion.y)]:
			if can_walk((feet+step).round()):
				feet += step
		if absf(direction.x) > absf(direction.y):
			facing = 1 if direction.x < 0 else 2
		else:
			facing = 3 if direction.y < 0 else 0
		stride += delta
	else:
		stride = 0.0

func advance(amount: int) -> void:
	# Stop after the first tide, ready to restart on T. Check each crossed minute.
	for m: int in range(minute+1,mini(window.y+40,minute+amount)+1):
		minute = m
		if not can_walk(feet.round()):
			feet = SAFE
			rescues += 1
			_notify("海水涨上来了，你已回到岸边", SAFE)

func _notify(value: String, at: Vector2) -> void:
	notice = value
	notice_left = 1.65
	flash_at = at

func nearby(points: Array, used: Array[int]) -> int:
	var dist: float = 32.0
	var closest: int = -1
	for i: int in points.size():
		var delta: float = feet.distance_to(points[i])
		if delta < dist and not used.has(i):
			closest = i
			dist = delta
	return closest

func handle(key: Key) -> void:
	if index == 2 and key == KEY_T:
		if minute >= window.y + 40:
			request_scene.emit(2)
		else:
			advance(window.y - minute + 10 if minute < window.y else 10)
		return
	if index == 4 and key == KEY_L:
		lit = not lit
		_set_light()
	if talking and key in [KEY_E, KEY_ESCAPE]:
		talking = false
		dialogue.hide()
		return
	if key != KEY_E:
		return
	match index:
		1:
			var plot: int = nearby(PLOTS,[])
			if plot >= 0 and not watered.has(plot):
				watered.append(plot)
				_notify("潮汐豆  ·  已浇水",PLOTS[plot])
			elif plot >= 0:
				_notify("土壤还湿着呢",PLOTS[plot])
			else:
				_notify("往右走到豆苗旁",feet)
		2:
			var spot: int = nearby(shells,picked)
			if spot >= 0 and minute < window.y:
				picked.append(spot)
				_notify("贝壳 +1",shells[spot])
			else:
				_notify("等下次低潮" if minute >= window.y else "靠近发光的贝壳",feet)
		3:
			if feet.distance_to(YUN) < 39:
				talking = true
				dialogue.show()
			else:
				_notify("芸姨在路灯旁",feet)
		4:
			var spot: int = nearby(ORE_SPOTS,mined)
			if feet.distance_to(creature) < 36:
				request_scene.emit(5)
			elif feet.distance_to(EXIT) < 32:
				request_scene.emit(1)
			elif spot >= 0:
				mined.append(spot)
				ore += 1
				_notify("铜矿 +1",ORE_SPOTS[spot])
			else:
				_notify("靠近铜矿、潮灵或梯子",feet)

func _draw() -> void:
	draw_texture(GROUND[index],Vector2.ZERO)
	match index:
		1: _garden()
		2: _sea()
		3: _villager()
		4: _cave()
	var drawn: bool = false
	for obj: Dictionary in scenery:
		if not drawn and feet.y < obj.base.y:
			_actor()
			drawn = true
		var cover: bool = feet.y < obj.base.y and obj.base.y-feet.y < 90 and absf(feet.x-obj.base.x) < obj.image.get_width()*0.5
		var tint: Color = Color.WHITE
		if index == 3 and obj.image == INN and obj.base.x > 250:
			tint = Color(0.75,1.0,1.12)
		tint.a = 0.48 if cover else 1.0
		draw_texture(obj.image,obj.pos,tint)
		if obj.image == INN and obj.base.x > 250 and not cover:
			for stripe: int in 8:
				var stripe_color: Color = Color("a34459") if stripe%2 else Color("e8bb8b")
				draw_rect(Rect2(307+stripe*10,100,10,7),stripe_color)
				draw_circle(Vector2(312+stripe*10,107),5,stripe_color)
	if not drawn:
		_actor()
	if notice_left > 0.95:
		var t: float = (1.65-notice_left)/0.7
		if index == 4 and notice == "铜矿 +1":
			var hand: Vector2 = feet + Vector2(0,-12)
			var tip: Vector2 = hand.lerp(flash_at,0.8) - Vector2(0,absf(t-0.28)*34)
			draw_line(hand,tip,Color("b67750"),3)
			draw_line(tip-Vector2(5,4),tip+Vector2(5,4),MUTED,4)
		for i: int in 7:
			var arc: Vector2 = Vector2(12*cos(i*2.4)*t, -sin(PI*t)*(10+i*2))
			draw_rect(Rect2((flash_at+arc).round(),Vector2(2,3)),AQUA if index == 1 else GOLD)

func _actor() -> void:
	var p: Vector2 = feet.round()
	draw_rect(Rect2(p-Vector2(9,2),Vector2(18,3)),Color("20204166"))
	var col: int = WALK[int(stride*10)%4] if stride > 0 else 0
	draw_texture_rect_region(WALKER,Rect2(p-Vector2(16,28),Vector2(32,32)),Rect2(col*32,facing*32,32,32))
	if index == 4 and lit:
		draw_rect(Rect2(p+Vector2(7,-15),Vector2(6,9)),DARK)
		draw_rect(Rect2(p+Vector2(8,-14),Vector2(4,6)),GOLD)
		draw_rect(Rect2(p+Vector2(9,-13),Vector2(2,3)),CREAM)

func _garden() -> void:
	for i: int in PLOTS.size():
		var p: Vector2 = PLOTS[i]
		var wet: bool = watered.has(i)
		draw_rect(Rect2(p-Vector2(11,12),Vector2(22,20)),Color("87453f"))
		draw_rect(Rect2(p-Vector2(10,12),Vector2(20,18)),Color("74404a") if wet else Color("bf7046"))
		for j: int in 3:
			draw_rect(Rect2(p+Vector2(-8,j*6-10),Vector2(16,2)),Color("935859") if wet else Color("da9052"))
		draw_rect(Rect2(p-Vector2(1,7),Vector2(2,9)),Color("28513a"))
		for side: int in [-1,1]:
			var q: Vector2 = p + Vector2(3*side, -6+side)
			draw_circle(q,4,Color("32634a"))
			draw_circle(q-Vector2(1,1),3,Color("a8dd52"))
		if wet:
			diamond(p+Vector2(6,-12),3,AQUA)
	for i: int in 7:
		var y: int = 42 + i*29
		draw_rect(Rect2(450+int(sin(seconds+i)*9),y,11,1),CREAM)

func _sea() -> void:
	var shades: Array[Color] = [Color("f5b879"),CREAM,AQUA,Color("51cec4"),Color("33b1b9"),Color("2384a5")]
	for x: int in range(0,480,3):
		var y: int = Coast.shoreline(x,minute,window)
		var ripple: int = roundi(2*sin(x*0.19+seconds*3))
		var offsets: Array[int] = [0,3,6+ripple,13+ripple,24+ripple,46+ripple]
		for j: int in shades.size():
			draw_rect(Rect2(x,y+offsets[j],3,270-y-offsets[j]),shades[j])
		if x % 9 == 0:
			draw_rect(Rect2(x,y+12+ripple,3,1),CREAM)
	for i: int in 170:
		var x: int = (i*79+int(seconds*9))%480
		var y: int = 111 + i*37%154
		if y > Coast.shoreline(x,minute,window)+14:
			draw_rect(Rect2(x,y,3+i%9,1),Color("97e5d8"))
	if minute < window.x or minute >= window.y:
		return
	for i: int in shells.size():
		if picked.has(i):
			continue
		var p: Vector2 = shells[i]
		draw_circle(p,7,Color("ad5e52"))
		draw_circle(p-Vector2(0,1),6,CREAM)
		for a: int in [-4,0,4]:
			draw_line(p+Vector2(0,4),p+Vector2(a,-4),Color("f38469"),2)
		diamond(p+Vector2(6,-12),2+roundi(sin(seconds*5+i)),Color.WHITE)

func _villager() -> void:
	for i: int in 13:
		var u: int = 199+i*8
		var v: int = 77+roundi(sin(i*PI/12)*16)
		draw_line(Vector2(u,v),Vector2(u+8,77+roundi(sin((i+1)*PI/12)*16)),DARK,2)
		if i%2:
			draw_circle(Vector2(u,v+3),5,Color("ffb35733"))
			draw_circle(Vector2(u,v+3),2,GOLD)
	for i: int in 12:
		var twinkle: Vector2 = Vector2(5+(i*39)%469,222+(i*7)%16)
		draw_rect(Rect2(twinkle,Vector2(4+roundi(sin(seconds*2+i)*3),1)),MUTED)
	_draw_yun(YUN)

func _draw_yun(at: Vector2) -> void:
	draw_set_transform(at-YUN)
	draw_circle(YUN+Vector2(0,-12),9,DARK)
	draw_rect(Rect2(260,151,15,14),Color("b76c88"))
	draw_rect(Rect2(261,154,12,3),GOLD)
	draw_circle(YUN+Vector2(0,-21),10,DARK)
	draw_circle(YUN+Vector2(0,-22),9,Color("d7c6c4"))
	draw_circle(YUN+Vector2(6,-30),4,CREAM)
	draw_rect(Rect2(260,143,13,8),Color("ffbb84"))
	for x: int in [262,269]:
		draw_rect(Rect2(x,144,2,3),DARK)
	diamond(Vector2(267,124+roundi(sin(seconds*3))),4,GOLD)
	draw_set_transform(Vector2.ZERO)

func _cave() -> void:
	for i: int in ORE_SPOTS.size():
		if mined.has(i):
			continue
		var p: Vector2 = ORE_SPOTS[i]
		draw_circle(p,13,DARK)
		draw_circle(p-Vector2(0,2),11,Color("817589"))
		draw_circle(p-Vector2(2,5),8,Color("aea0a3"))
		for v: Vector2 in [Vector2(-6,-3),Vector2(4,-7),Vector2(3,3)]:
			diamond(p+v,5,Color("b85d45"))
			diamond(p+v-Vector2(1,1),3,GOLD)
	draw_field_creature(1,creature+Vector2(0,roundi(2*sin(seconds*3))),false)
	text_at(34,94,"出口",GOLD)
	if feet.distance_to(creature) < 36:
		diamond(creature-Vector2(0,37),4,GOLD)

func _hud(ui: Canvas) -> void:
	ui.panel(Rect2(8,7,154,25))
	ui.diamond(Vector2(21,19),5,GOLD)
	ui.text_at(32,24,TITLE[index])
	ui.text_at(112,24,sim.clock_text(minute),GOLD)
	var status: String
	var help: String
	match index:
		1:
			status = "已浇水   %d / 6" % watered.size()
			help = "WASD  移动      E  给豆苗浇水      0  码头      R  重置"
		2:
			var tide: String = "低潮  %d 分" % (window.y-minute) if minute < window.y else ("涨潮中" if minute < window.y+40 else "高潮")
			status = "%s    贝壳 %d/3" % [tide,picked.size()]
			help = "E  拾贝       T  %s       R  重置" % ("推进涨潮" if minute < window.y+40 else "回到低潮")
		3:
			status = "春夜   ·   晴"
			help = "WASD  移动       E  和芸姨说话       R  重置"
		4:
			status = "铜矿   %d / 3" % ore
			var action: String = "敲矿"
			if feet.distance_to(creature) < 36:
				action = "进入战斗"
			elif feet.distance_to(EXIT) < 32:
				action = "返回农场"
			help = "E  %s       L  提灯       右侧有潮灵       R  重置" % action
	ui.panel(Rect2(331,7,141,25))
	ui.centered(401,24,status,AQUA)
	if talking:
		ui.panel(Rect2(36,178,408,85))
		ui.text_at(52,194,"芸姨",GOLD,14)
		ui.text_at(376,249,"E   收起",MUTED,11)
	else:
		ui.nav_strip()
		ui.centered(274,255,help)
	if notice_left > 0 and not talking:
		var w: int = int(THEME.default_font.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)+26
		ui.panel(Rect2(240-floori(w/2.0),38,w,24),AQUA)
		ui.centered(240,54,notice)
