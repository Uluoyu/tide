extends "res://scenes/ui/SampleCanvas.gd"

const TITLE_ART = preload("res://assets/art/studies/battle.png")
const MAP_NAMES = {"farm":"海风农场","home":"海边小屋","beach":"月牙浅滩","mine_01":"矿洞一层"}
const PHASE = {"low":"低潮","ebbing":"退潮中","flooding":"涨潮中","high":"高潮"}
const PROMPT = {"home":"进入小屋","outside":"出门","farm":"回家园","beach":"去浅滩","mine":"进入矿洞","ladder":"回家园",
	"hoe":"锄头翻土","sow":"播种","water":"用水壶浇水","harvest":"收获","wet":"查看豆田","craft":"制作潮灵贝","pick":"用镐采矿",
	"gather":"拾贝","encounter":"挑战石砾仔","sleep":"上床休息"}
const LINES = {
	"teach":["这枚旧潮灵贝是你祖辈留下的。瞧，潮泡还认得你！","带上这颗结晶，低潮去捡三枚贝壳。岸上的制作台能做两枚潮灵贝。"],
	"remember":["你带回来的石砾仔呀，第一次见人就爱装成石头。","你一转身，它就偷偷往你脚边挪。我可看得一清二楚。"],
	"aid":["小家伙们累坏了。我先帮潮泡缓一口气，恢复 1 点生命。","今晚早点睡吧，睡一觉就能治好整队伙伴。"],
	"seed_help":["豆种都丢了？还好，我在窗台上晒了一把。","拿这颗种子回去吧。收豆时记得留一颗，明年就不用愁了。"],
	"hint":["潮灵贝用完啦？矿洞入口那块蓝晶石，明早还能再敲一块。","每次低潮都能捡到新贝壳，记得留点时间回岸。"],
	"chat":["走到海边，听听浪声。泡沫往回卷，就是潮水要涨了。","要是累了，就回小屋好好睡一觉吧。"]}
const REASONS = {"sleep":"一夜好梦","exhausted":"体力耗尽，已送回家","late":"凌晨两点，在外昏睡","wiped":"伙伴全员昏迷，潮水送你回了家"}
var host: Node
var s: Dictionary
var sim: RefCounted

func _draw() -> void:
	s = host.game.state
	sim = host.game.sim
	var mode: String = host.mode
	if mode == "battle":
		return
	if mode in ["title","new"]:
		_title()
	elif mode == "play":
		_status()
	elif mode == "talk":
		panel(Rect2(16,175,448,88))
		text_at(31,193,"芸姨",GOLD,14)
		text_at(312,193,"E  听完     Esc  稍后再聊",MUTED,11)
		var lines: Array = LINES[host.conversation]
		text_at(31,214,lines[0])
		text_at(31,233,lines[1])
		text_at(31,253,"今日低潮    "+_forecast(s.day),AQUA,11)
	else:
		draw_rect(Rect2(0,0,480,270),Color("101f36ac"))
		match mode:
			"bag","team": _bag(mode == "team")
			"summary": _summary()
			"craft": _craft()
			"pause": _box("暂停","今日低潮    "+_forecast(s.day),"F5  保存进度       Q  返回标题       Esc  继续")
			"sleep": _box("今天就到这里吗？","明日低潮    "+_forecast(s.day+1),"E  睡觉、治疗并保存         Esc  取消")
			"leave": _box("返回标题？","未保存的进度将丢失。","E  确认        Esc  返回")
	if host.timeout > 0 and mode in ["play","pause","title"]:
		var y: int = 235 if mode == "title" else 38
		var w: int = int(THEME.default_font.get_string_size(host.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)+26
		panel(Rect2(240-floori(w/2.0),y,w,24),AQUA)
		centered(240,y+16,host.notice)

func _title() -> void:
	draw_rect(Rect2(0,0,480,270),Color("203b58"))
	draw_texture_rect_region(TITLE_ART,Rect2(0,0,480,216),Rect2(0,0,480,216))
	for x: int in range(0,480,3):
		var edge: int = 209+roundi(3*sin(x*0.09+seconds*1.3))
		for i: int in 4:
			var colors: Array[Color] = [CREAM,Color("70c9c2"),Color("347d97"),DARK]
			draw_rect(Rect2(x,edge+[0,2,5,11][i],3,62),colors[i])
	for i: int in 12:
		var p: Vector2 = Vector2((i*89+int(seconds*6))%480,110+((i*19)%65))
		draw_rect(Rect2(p,Vector2(5+i%4,1)),CREAM)
	var y: int = 69+roundi(sin(seconds*1.8)*2)
	for off: Vector2i in [Vector2i(0,4),Vector2i(-2,0),Vector2i(2,0),Vector2i(0,-2)]:
		centered(240+off.x,y+off.y,"潮 汐 镇",DARK,40)
	centered(240,y,"潮 汐 镇",CREAM,40)
	panel(Rect2(164,y+12,152,22))
	centered(240,y+27,"T I D A L    T O W N",AQUA,11)
	draw_field_creature(0,Vector2(100,201+roundi(sin(seconds*3)*2)),false,2)
	panel(Rect2(143,154,194,65))
	if host.has_save:
		centered(240,179,"Enter    继续旅程",GOLD,15)
		centered(240,204,"N    新的旅程",MUTED)
	else:
		centered(240,181,"Enter    开始旅程",GOLD,16)
		centered(240,204,"春 01    ·    海风农场",AQUA,11)
	if host.timeout <= 0:
		centered(240,249,"WASD  移动      E  互动      B  背包      Esc  暂停",MUTED,11)
		text_at(419,249,"v0.1.0",AQUA,11)
	if host.mode == "new":
		_box("开启新的旅程？","下次保存时将替换当前单档。","E  开始新游戏       Esc  返回")

func _forecast(day: int) -> String:
	var w: Array = sim.tides.schedule(s.seed,day)
	return "%s – %s     %s – %s" % [sim.clock_text(w[0].x),sim.clock_text(w[0].y),sim.clock_text(w[1].x),sim.clock_text(w[1].y)]

func _status() -> void:
	panel(Rect2(7,7,166,25))
	text_at(15,24,MAP_NAMES[s.map],CREAM,11)
	text_at(70,24,sim.date_text(s.day),MUTED,11)
	text_at(123,24,sim.clock_text(s.minute),GOLD)
	panel(Rect2(178,7,119,25))
	text_at(187,24,"疲惫" if s.energy <= 20 else "体力",GOLD if s.energy <= 20 else CREAM,11)
	draw_rect(Rect2(215,16,41,6),Color("3c5264"))
	draw_rect(Rect2(215,16,floori(41.0*s.energy/s.energy_max),6),GOLD if s.energy <= 20 else AQUA)
	centered(276,24,str(s.energy),CREAM,11)
	panel(Rect2(302,7,171,25))
	var next: String = "明日 "+sim.clock_text(sim.tides.schedule(s.seed,s.day+1)[0].x)
	var warning: bool = false
	for w: Vector2i in sim.tides.schedule(s.seed,s.day):
		if s.minute < w.x:
			next = "低潮 "+sim.clock_text(w.x)
			break
		if s.minute < w.y:
			next = "还剩 %d 分" % (w.y-s.minute)
			warning = w.y-s.minute <= 15
			break
	centered(387,24,PHASE[sim.tide(s)]+"   ·   "+next,GOLD if warning else AQUA)
	var action: String = host.world.target()
	var prompt: String = "E  "+PROMPT.get(action,"和芸姨交谈") if action != "" else "E  靠近互动"
	var info: String = "B  背包     Esc  暂停"
	if s.map == "beach":
		info = "贝壳 ×%d    T  岸上等潮" % s.bag.shell
	elif s.map == "mine_01":
		info = "结晶 ×%d    铜矿 ×%d" % [s.bag.tide_crystal,s.bag.copper]
	if s.minute >= 1140:
		info = "快回家，02:00 会昏倒！"
	panel(Rect2(7,238,466,25))
	text_at(18,255,"WASD  移动",MUTED,11)
	centered(195,255,prompt,GOLD)
	centered(383,255,info,AQUA,11)

func _box(title: String, line: String, keys: String) -> void:
	panel(Rect2(55,76,370,119))
	centered(240,105,title,GOLD,17)
	centered(240,137,line)
	centered(240,174,keys,AQUA)

func _craft() -> void:
	panel(Rect2(81,48,318,175))
	centered(240,76,"岸边制贝台",GOLD,17)
	var recipe: Dictionary = sim.day.rules.recipe
	var y: int = 104
	for item: String in recipe.materials:
		text_at(131,y,sim.day.rules.items[item])
		text_at(286,y,"%d / %d" % [s.bag[item],recipe.materials[item]],AQUA if s.bag[item] >= recipe.materials[item] else GOLD)
		y += 21
	draw_line(Vector2(115,139),Vector2(365,139),MUTED)
	centered(240,163,"潮灵贝 ×%d    ·    持有 %d / 99" % [recipe.result.count,s.bag.shell_capsule],GOLD)
	centered(240,201,"E  制作       Esc  返回" if s.recipe else "尚未学会配方，请先找芸姨。",AQUA)

func _bag(team: bool) -> void:
	panel(Rect2(42,23,396,224))
	text_at(65,51,"伙伴与图鉴" if team else "随身背包",GOLD,16)
	text_at(283,50,"体力 %d / %d   %d 金" % [s.energy,s.energy_max,s.money],AQUA,11)
	if team:
		for i: int in s.party.size():
			var pet: Dictionary = s.party[i]
			var x: int = 63+185*(i%2)
			var y: int = 79+25*floori(i/2.0)
			text_at(x,y,"%d   %s" % [i+1,sim.day.rules.species[pet.species].name])
			text_at(x+85,y,"HP %d / %d" % [pet.hp,pet.max_hp],AQUA if pet.hp else GOLD,11)
		if s.party.is_empty():
			centered(240,104,"去家门口找芸姨，领回旧潮灵贝。")
		centered(240,161,"图鉴    潮泡 · %s       石砾仔 · %s" % [_dex(s.dex.tide_bubble),_dex(s.dex.pebblet)],AQUA)
		if not s.first_catch.is_empty():
			centered(240,191,"首捕    第 %d 天    石砾仔    %s" % [s.first_catch.day,s.first_catch.creature_uid],GOLD)
	else:
		var i: int = 0
		for id: String in sim.day.rules.items:
			var x: int = 66+186*(i%2)
			var y: int = 78+22*floori(i/2.0)
			text_at(x,y,sim.day.rules.items[id])
			text_at(x+91,y,"× %d" % s.bag[id],AQUA)
			i += 1
		text_at(66,148,"锄头  ·  水壶  ·  镐"+("  ·  旧潮灵贝  ·  制贝配方" if s.recipe else ""),GOLD)
		text_at(66,172,"豆田    "+("生长 %d / %d 天" % [s.crop.age,sim.day.rules.crop.growth_days] if s.crop.planted else "等待播种"))
		text_at(66,195,"低潮    "+_forecast(s.day),AQUA)
	centered(240,229,"Tab  切换背包与队伍      B  收起",MUTED,11)

func _dex(code: int) -> String:
	return ["未知","见过","已拥有"][code]

func _summary() -> void:
	var report: Dictionary = host.summary
	var day: Dictionary = report.today
	panel(Rect2(40,29,400,211))
	centered(240,60,REASONS[s.reason],GOLD,16)
	centered(240,88,"第 %d 天    拾贝 %d    采矿 %d    制贝 %d    收豆 %d" % [report.day,_bits(day.shells),_bits(day.mined),day.crafted,day.harvest])
	var extra: String = "伙伴们都恢复了精神。" if s.reason == "sleep" else "体力 %d    金币 −%d" % [s.energy,report.cost]
	if day.caught or report.caught:
		extra += "    石砾仔加入队伍！"
	centered(240,111,extra,AQUA)
	if s.reason == "wiped":
		var loss: String = "损失  "+"、".join(report.lost) if not report.lost.is_empty() else "物品无损失"
		centered(240,133,loss+"    找芸姨急救",GOLD,11)
	centered(240,160,sim.date_text(s.day)+"    06:00     低潮    "+_forecast(s.day),CREAM)
	centered(240,188,"进度已自动保存" if host.saved else "保存失败，请在安全位置按 F5 重试。",AQUA if host.saved else GOLD)
	centered(240,220,"E   开始新的一天",GOLD)

func _bits(value: int) -> int:
	var total: int = 0
	while value:
		total += value & 1
		value >>= 1
	return total
