extends "res://scenes/ui/WeekMenus.gd"

const TITLE_ART = preload("res://assets/art/studies/battle.png")
const MAP_NAMES = {"town":"灯塔街","farm":"海风农场","home":"海边小屋","beach":"月牙浅滩","mine_01":"矿洞一层"}
const PHASE = {"low":"低潮","ebbing":"退潮中","flooding":"涨潮中","high":"高潮"}
const PROMPT = {"shop":"杂货店","lab":"研究站","box":"潮灵箱","ship":"收购箱",
	"lin":"和林叔交谈","man":"和阿满交谈","vein":"开采铜矿脉","descend":"前往下层","lift":"乘电梯","home":"进入小屋","outside":"出门","mine":"进入矿洞","ladder":"回家园",
	"hoe":"锄头翻土","sow":"播种","water":"用水壶浇水","harvest":"收获","wet":"查看豆田","craft":"制作潮灵贝","pick":"用镐采矿",
	"gather":"拾贝","encounter":"挑战潮灵","sleep":"上床休息"}
const LINES = {
	"teach":["祖辈留下的旧潮灵贝里，朱点鲤还等着你呢。瞧那点朱砂！","低潮捡三枚贝壳，配这颗结晶能做两枚潮灵贝。矿洞里还有结晶。"],
	"remember":["你带回来的石狮仔呀，第一次见人就爱装成石雕。","你一转身，它就偷偷往你脚边挪。我可看得一清二楚。"],
	"remember_evolution":["还记得头一回跟你回家的石狮仔吗？那时它还躲在矿架底下。","如今都会踩绣球了。可我一摇铜铃，它还是先竖起左耳。"],
	"aid":["小家伙们累坏了。我先帮你的老搭档缓一口气，恢复 1 点生命。","今晚早点睡吧，睡一觉就能治好整队伙伴。"],
	"seed_help":["豆种都丢了？还好，我在窗台上晒了一把。","拿这颗种子回去吧。收豆时记得留一颗，明年就不用愁了。"],
	"hint":["潮灵贝用完啦？矿洞入口那块蓝晶石，明早还能再敲一块。","每次低潮都能捡到新贝壳，记得留点时间回岸。"],
	"chat":["老辈人说，鲤鱼跃过龙门就能行云布雨，石狮长出金鬃就能镇海。","攒些潮汐结晶，按 Tab 翻开潮灵谱，就能帮伙伴进化了。"]}
const REASONS = {"sleep":"一夜好梦","exhausted":"体力耗尽，已送回家","late":"凌晨两点，在外昏睡","wiped":"伙伴全员昏迷，潮水送你回了家"}
func _talk() -> void:
	var r: Dictionary = sim.day.rules
	var lines: Array = LINES[host.conversation].duplicate()
	if host.conversation == "teach":
		lines[0] = s.player+"，快看！旧潮灵贝里的"+r.species[s.starter].name+"还认得你。"
	elif host.conversation == "remember" and s.first_catch.species != "pebblet":
		lines = ["第一次带回家的"+r.species[s.first_catch.species].name+"，你还记得吗？","它在门边瞧了好久，直到你招手才敢进来。"]
	elif host.conversation == "remember_evolution" and s.first_catch.species != "pebblet":
		lines = ["你的"+r.species[s.first_catch.species].name+"都长成"+r.species[State.find_pet(s,s.first_catch.creature_uid).species].name+"啦！","我一招手，它还像头一回进门那样，先回头看看你。"]
	_dialogue("yun",lines,"E 听完")

func _dialogue(id: String, lines: Array, confirm: String) -> void:
	timber(Rect2(16,166,448,96))
	wood_slot(Rect2(25,158,107,25),true)
	text_at(36,175,Town.NAMES[id]+"   ·   "+Town.bond(s,id),RUST,13)
	text_at(295,186,confirm+"      Esc 返回",UMBER,11)
	text_at(31,204,lines[0],INK)
	text_at(31,224,lines[1],INK)
	draw_rect(Rect2(31,232,418,1),RIM)
	text_at(31,249,host.notice if host.timeout > 0 else "G  赠送"+sim.day.rules.items[Town.GIFTS[id]]+"     ·     今日低潮  "+_forecast(s.day),PINE,11)

func _resident() -> void:
	var prices: Dictionary = sim.day.rules.market
	if host.npc == "man":
		_dialogue("man",["店里有豆种和潮灵贝，柜台也收铜矿。","豆子浇够四天水就熟了。放进农场收购箱，隔天收钱。"],"E 聊天")
	elif s.repair == 0:
		_dialogue("lin",["矿洞电梯的铜线断了，你愿意帮我带几块铜矿吗？","交来 %d 块铜矿，我付你 %d 金。敲开铜矿石还能找到下层梯。" % [prices.repair,prices.reward]],"E 接委托")
	elif s.repair == 1:
		_dialogue("lin",["带够铜矿了吗？  已有 %d / %d 块。" % [s.bag.copper,prices.repair],"矿洞里的铜矿脉敲三次就能取出三块铜。"],"E 交付铜矿")
	else:
		_dialogue("lin",["电梯已经修好了！走一次下层梯到五层，就能通车。","每层西边都有回程梯，别忘了留点体力回家。"],"E 聊天")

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
		_talk()
	elif mode == "resident":
		_resident()
	else:
		draw_rect(Rect2(0,0,480,270),Color("101f36ac"))
		match mode:
			"create": _create()
			"calendar": _calendar()
			"log": _log()
			"shop": _shop()
			"box": _storage()
			"dex": _dex()
			"ship": _box("农场收购箱","潮汐豆 ×%d     每颗 %d 金     今晚待结 %d 颗" % [s.bag.bean,sim.day.rules.market.bean,s.today.shipped],"E  投入一颗       Esc  返回")
			"lab": _box("灯塔街研究站","每日 06:00–20:00 免费治疗   ·   潮灵箱全天开放","E  治疗全队       B  潮灵箱       Esc  返回")
			"bag": _bag()
			"team": _team()
			"evolve","evolved": _evolution(mode == "evolved")
			"summary": _summary()
			"craft": _craft()
			"pause": _box("暂停","今日低潮    "+_forecast(s.day),"F5  保存进度       Q  返回标题       Esc  继续")
			"sleep": _box("今天就到这里吗？","明日低潮    "+_forecast(s.day+1),"E  睡觉、治疗并保存         Esc  取消")
			"leave": _box("返回标题？","未保存的进度将丢失。","E  确认        Esc  返回")
	if host.timeout > 0 and mode in ["play","pause","title"]:
		var y: int = 235 if mode == "title" else (196 if mode == "play" and host.world.feet.y < 110 else 72)
		var w: int = int(THEME.default_font.get_string_size(host.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)+26
		timber(Rect2(240-floori(w/2.0),y,w,24))
		centered(240,y+16,host.notice,INK)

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
		centered(240+off.x,y+off.y,"潮 汐 镇",INK,40)
	centered(240,y,"潮 汐 镇",CREAM,40)
	timber(Rect2(154,y+12,172,22))
	waves(162,y+21)
	waves(302,y+21)
	centered(240,y+27,"T I D A L    T O W N",PINE,11)
	draw_spirit(sim.day.rules.species.tide_bubble.frame,Vector2(94,190+roundi(sin(seconds*3)*3)),true)
	draw_spirit(sim.day.rules.species.pebblet.frame,Vector2(352,122))
	timber(Rect2(145,150,190,69))
	wood_slot(Rect2(154,159,172,28),true)
	keycap(189,173,"Enter",CREAM)
	centered(262,178,"继续旅程" if host.has_save else "开始旅程",INK,14)
	if host.has_save:
		keycap(204,202,"N")
		centered(253,206,"新的旅程",INK,11)
	else:
		centered(240,206,"春 01    ·    海风农场",PINE,11)
	if host.timeout <= 0:
		centered(240,249,"WASD  移动      E  互动      B  背包      Esc  暂停",CREAM,11)
		text_at(419,249,"v0.2.0",AQUA,11)
	if host.mode == "new":
		draw_rect(Rect2(0,0,480,270),Color("101f36ac"))
		_box("开启新的旅程？","下次保存时将替换当前单档。","E  开始新游戏       Esc  返回")

func _forecast(day: int) -> String:
	var w: Array = sim.tides.schedule(s.seed,day)
	return "%s – %s     %s – %s" % [sim.clock_text(w[0].x),sim.clock_text(w[0].y),sim.clock_text(w[1].x),sim.clock_text(w[1].y)]

func _status() -> void:
	var tired: bool = s.energy <= 20
	var late: bool = s.minute >= 1140
	var place: String = "矿洞 %d 层" % s.depth if s.map == "mine_01" else MAP_NAMES[s.map]
	var left: int = 190 if host.world.feet.x < 121 and host.world.feet.y < 80 else 7
	timber(Rect2(left,7,101,42))
	waves(left+9,17)
	text_at(left+33,23,place,INK,12)
	text_at(left+7,40,"疲惫" if tired else "体力",RUST if tired else UMBER,10)
	meter(Rect2(left+31,33,37,6),s.energy,s.energy_max,CORAL if tired else LEAF)
	centered(left+83,40,str(s.energy),INK,10)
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
	# Keep the clock clear of the player on the northern edge of the map.
	var x: int = 176 if host.world.feet.x > 319 and host.world.feet.y < 101 else 332
	timber(Rect2(x,7,141,59))
	var sun: Vector2 = Vector2(x+18,21)
	if s.minute < 720:
		for i: int in 8:
			draw_rect(Rect2(sun+(Vector2.RIGHT.rotated(i*PI/4)*8).round()-Vector2.ONE,Vector2(2,2)),WOOD)
		draw_circle(sun,6,WOOD)
		draw_circle(sun,5,Color("ffcd36"))
	else:
		draw_circle(sun,7,Color("505278"))
		draw_circle(sun-Vector2(3,2),6,PAPER)
	text_at(x+34,25,sim.date_text(s.day),INK,12)
	centered(x+101,26,sim.clock_text(s.minute),RUST if late else INK,15)
	draw_rect(Rect2(x+9,31,123,1),HONEY)
	centered(x+29,45,PHASE[sim.tide(s)],RUST if warning else PINE,11)
	centered(x+94,45,next,RUST if warning else INK,11)
	draw_circle(Vector2(x+17,55),5,RIM)
	draw_circle(Vector2(x+17,54),4,Color("ffbd26"))
	draw_rect(Rect2(x+16,51,2,4),CREAM)
	text_at(x+29,59,"%d 金" % s.money,INK,11)
	if late:
		text_at(x+81,59,"尽快回家",RUST,10)
	_shortcuts()

func _shortcut_icon(i: int, x: int, y: int) -> void:
	match i:
		0: _item_icon("pack",x,y)
		1: _item_icon("shell_capsule",x,y)
		2:
			_cut_rect(Rect2(x-6,y-7,12,14),RIM,1)
			draw_rect(Rect2(x-5,y-6,10,11),CREAM)
			draw_rect(Rect2(x-3,y-3,6,1),UMBER)
			draw_rect(Rect2(x-3,y-1,5,1),UMBER)
			diamond(Vector2(x+3,y+4),3,Color("c74029"))
		3:
			_cut_rect(Rect2(x-7,y-6,14,13),RUST,1)
			draw_rect(Rect2(x-6,y-3,12,9),CREAM)
			for dx: int in [-4,0,4]:
				draw_rect(Rect2(x+dx-1,y-7,2,3),INK)
				draw_rect(Rect2(x+dx-1,y,2,2),PINE)
		4:
			_cut_rect(Rect2(x-6,y-7,13,15),INK,2)
			draw_rect(Rect2(x-5,y-6,11,12),PINE)
			draw_rect(Rect2(x-4,y+6,10,1),CREAM)
			diamond(Vector2(x+1,y-1),3,GOLD)

func _shortcuts() -> void:
	var action: String = host.world.target()
	var path: String = P.nearby_path(s.map,host.world.feet)
	if action != "":
		timber(Rect2(7,238,112,25),HONEY)
		keycap(23,251,"E")
		centered(73,255,PROMPT.get(action,"和芸姨交谈"),INK,11)
	elif path != "":
		timber(Rect2(7,238,112,25),HONEY)
		var arrow: String = {Vector2.RIGHT:"→",Vector2.LEFT:"←",Vector2.DOWN:"↓",Vector2.UP:"↑"}[P.PATHS[path].direction]
		var verb: String = "前往" if s.map == "farm" else "返回"
		centered(63,255,arrow+"  "+verb+MAP_NAMES[P.TRAVEL[path][2]],INK,11)
	timber(Rect2(125,231,230,35),HONEY)
	var keys: Array = ["B","Tab","J","C","X"]
	var names: Array = ["背包","队伍","委托","日历","图鉴"]
	for i: int in 5:
		var x: int = 130+44*i
		wood_slot(Rect2(x,234,44,29),false,true)
		_shortcut_icon(i,x+11,248)
		centered(x+30,246,keys[i],PINE,10)
		centered(x+30,258,names[i],INK,10)
	if s.minute >= 1140:
		timber(Rect2(361,238,112,25))
		centered(417,255,"02:00 会昏倒",RUST,11)
	elif s.map == "beach":
		timber(Rect2(361,238,112,25))
		_item_icon("shell",376,251)
		text_at(385,255,"×%d" % s.bag.shell,INK,10)
		centered(440,255,"T 等潮" if host.world.feet.y <= P.WAIT_Y else "回岸等潮",PINE,10)
	elif s.map == "mine_01":
		timber(Rect2(361,238,112,25))
		_item_icon("tide_crystal",376,251)
		text_at(386,255,"×%d" % s.bag.tide_crystal,INK,10)
		_item_icon("copper",429,251)
		text_at(439,255,"×%d" % s.bag.copper,INK,10)

func _box(title: String, line: String, keys: String) -> void:
	timber(Rect2(55,76,370,119))
	centered(240,105,title,RUST,17)
	centered(240,137,host.notice if host.mode in ["lab","ship"] and host.timeout > 0 else line,INK)
	draw_rect(Rect2(74,151,332,1),RIM)
	centered(240,174,keys,PINE)

func _craft() -> void:
	timber(Rect2(81,48,318,175))
	centered(240,76,"岸边制贝台",RUST,17)
	var recipe: Dictionary = sim.day.rules.recipe
	var y: int = 104
	for item: String in recipe.materials:
		_item_icon(item,120,y-5)
		text_at(140,y,sim.day.rules.items[item],INK)
		text_at(286,y,"%d / %d" % [s.bag[item],recipe.materials[item]],PINE if s.bag[item] >= recipe.materials[item] else RUST)
		y += 21
	draw_line(Vector2(115,139),Vector2(365,139),RIM)
	centered(240,163,"潮灵贝 ×%d    ·    持有 %d / 99" % [recipe.result.count,s.bag.shell_capsule],RUST)
	centered(240,201,"E  制作       Esc  返回" if s.recipe else "尚未学会配方，请先找芸姨。",PINE)

func _team() -> void:
	var rules: Dictionary = sim.day.rules
	var selected: int = host.partner
	timber(Rect2(9,9,462,252))
	text_at(23,34,"潮灵谱",RUST,17)
	text_at(98,33,"已收录  %d / %d" % [s.dex.values().count(2),s.dex.size()],PINE)
	text_at(355,33,"潮汐结晶  × %d" % s.bag.tide_crystal,RUST)
	draw_line(Vector2(20,44),Vector2(460,44),RIM)
	if s.party.is_empty():
		draw_spirit(rules.species[s.starter].frame,Vector2(240,137))
		centered(240,168,"去家门口找芸姨，领回旧潮灵贝里的伙伴。",INK)
		centered(240,246,"Tab  背包      B  收起",UMBER,11)
		return
	for i: int in s.party.size():
		var pet: Dictionary = s.party[i]
		var y: int = 52+i*27
		if i == selected:
			wood_slot(Rect2(18,y,122,24),true)
		if i == s.preferred:
			diamond(Vector2(27,y+12),4,RUST)
		text_at(36,y+16,rules.species[pet.species].name,INK,11)
		text_at(81,y+15,"%d / %d" % [pet.hp,pet.max_hp],PINE if pet.hp else RUST,10)
		meter(Rect2(37,y+18,91,2),pet.hp,pet.max_hp,LEAF if pet.hp*3 > pet.max_hp else CORAL)
	var current: Dictionary = s.party[selected]
	var chain: Array = State.lineage(current.species)
	var stage: int = chain.find(current.species)
	var profile: Dictionary = rules.species[current.species]
	for j: int in chain.size():
		var form: Dictionary = rules.species[chain[j]]
		var x: int = 303 if chain.size() == 1 else 198+105*j
		var owned: bool = s.dex[chain[j]] == 2
		if j == stage:
			wood_slot(Rect2(x-45,51,90,101),true)
		if j > 0:
			centered(x-52,103,"→",RUST)
		draw_spirit(form.frame,Vector2(x,127),false,Color.WHITE if owned else Color(0.65,0.72,0.78))
		centered(x,145,form.name,PINE if j == stage else (INK if owned else UMBER))
	centered(303,171,profile.entry,INK,11)
	var moves: PackedStringArray = []
	for id: String in profile.moves:
		moves.append(rules.moves[id].name)
	centered(303,188,"%s系  ·  %s" % [Combat.TYPES[profile.type]," / ".join(moves)],PINE,11)
	var source: String = "Lv.%d   %s" % [current.level,Combat.STATUS[current.status]]
	var xp: String = "满级" if current.level == 50 else "经验 %d / %d" % [current.exp,(current.level+1)**3]
	centered(303,204,"%s    攻 %d   防 %d   速 %d" % [xp,State.stat(current.species,"atk",current.level),State.stat(current.species,"def",current.level),State.stat(current.species,"spd",current.level)],UMBER,10)
	centered(80,228,source,UMBER,10)
	var hint: String = "已至最终形态"
	if stage < chain.size()-1:
		hint = "进化为%s需结晶 ×%d" % [rules.species[chain[stage+1]].name,rules.crystal_costs[stage]]
	if host.swap_from >= 0:
		hint = "选择另一位伙伴，再按 R 与第 %d 位换位" % (host.swap_from+1)
	elif current.hp == 0:
		hint = "伙伴昏迷，回家睡觉后再进化。"
	centered(303,220,host.notice if host.timeout > 0 else hint,RUST,11)
	_cut_rect(Rect2(16,235,448,19),HONEY,2)
	centered(240,249,"↑ ↓ 选伙伴    R 换位    F 首发    E 进化    Tab 背包    B 收起",UMBER,11)

func _evolution(done: bool) -> void:
	var chain: Array = State.lineage(s.party[host.partner].species)
	var step: int = chain.find(s.party[host.partner].species)-int(done)
	var rules: Dictionary = sim.day.rules
	var old: Dictionary = rules.species[chain[step]]
	var target: Dictionary = rules.species[chain[step+1]]
	timber(Rect2(46,16,388,238))
	centered(240,44,"潮灵进化成功" if done else "要让%s进化吗？" % old.name,RUST,16)
	if done:
		for i: int in 12:
			var a: float = seconds*0.55+i*PI/6
			diamond((Vector2(240,96)+Vector2(62*cos(a),39*sin(a))).round(),2+i%2,AQUA if i%2 else GOLD)
		draw_spirit(target.frame,Vector2(240,133+roundi(2*sin(seconds*3))))
		centered(240,155,target.name,PINE,14)
	else:
		draw_spirit(old.frame,Vector2(162,133),true)
		draw_spirit(target.frame,Vector2(318,133))
		centered(240,105,"→",RUST,22)
		centered(162,155,old.name,INK)
		centered(318,155,target.name,PINE)
	var move: String = rules.moves[target.moves[1]].name
	centered(240,180,"生命上限  %d → %d       新招式  %s" % [State.stat(chain[step],"hp",s.party[host.partner].level),State.stat(chain[step+1],"hp",s.party[host.partner].level),move],INK)
	centered(240,202,target.entry if done else "消耗潮汐结晶 ×%d，进化后无法退回。" % rules.crystal_costs[step],UMBER,11)
	centered(240,236,"E  返回潮灵谱" if done else "E  确认进化         Esc  取消",RUST)

func _summary() -> void:
	var report: Dictionary = host.summary
	var day: Dictionary = report.today
	timber(Rect2(40,29,400,211))
	waves(60,51)
	waves(404,51)
	draw_rect(Rect2(58,68,364,1),RIM)
	centered(240,60,REASONS[s.reason],RUST,16)
	centered(240,88,"第 %d 天    拾贝 %d    采矿 %d    制贝 %d    收豆 %d" % [report.day,_bits(day.shells),_bits(day.mined),day.crafted,day.harvest],INK)
	var extra: String = "伙伴们都恢复了精神。" if s.reason == "sleep" else "体力 %d    金币 −%d" % [s.energy,report.cost]
	if day.caught or report.caught:
		extra += "   ·   捕获成功"
	centered(240,111,extra,PINE)
	centered(240,150,"卖豆 +%d   其他收入 +%d   支出 −%d   升级 %d 次    余额 %d" % [day.shipped*sim.day.rules.market.bean,day.income,day.spent,day.levels,s.money],RUST,11)
	if s.reason == "wiped":
		var loss: String = "损失  "+"、".join(report.lost) if not report.lost.is_empty() else "物品无损失"
		centered(240,133,loss+"    找芸姨急救",RUST,11)
	centered(240,172,sim.date_text(s.day)+"    06:00     低潮    "+_forecast(s.day),INK)
	centered(240,193,"进度已自动保存" if host.saved else "保存失败，请在安全位置按 F5 重试。",PINE if host.saved else RUST)
	keycap(188,216,"E",GOLD)
	centered(253,220,"开始新的一天",RUST)

func _bits(value: int) -> int:
	var total: int = 0
	while value:
		total += value & 1
		value >>= 1
	return total
