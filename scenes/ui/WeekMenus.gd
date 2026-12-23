extends "res://scenes/ui/SampleCanvas.gd"

const Town = preload("res://src/simulation/Town.gd")
const Combat = preload("res://src/simulation/Battle.gd")
const State = Combat.State
const P = State.Places
const SELECTED = Color("285264")
var host: Node
var s: Dictionary
var sim: RefCounted

func _page(title: String, info: String, keys: String) -> void:
	panel(Rect2(11,10,458,250))
	text_at(26,36,title,GOLD,16)
	centered(357,34,info,AQUA,11)
	for y: int in [45,230]:
		draw_line(Vector2(23,y),Vector2(457,y),Color("426077"))
	centered(240,250,keys,MUTED,11)

func _create() -> void:
	var rules: Dictionary = sim.day.rules
	_page("初到潮汐镇","春 01    ·    海风农场","N 改名    ↑ ↓ 外观    ← → 伙伴    Enter 出发    Esc 返回")
	text_at(32,70,"名字",AQUA)
	for i: int in 4:
		var x: int = 274+49*i
		if host.look == i:
			panel(Rect2(x-19,51,38,34),GOLD,SELECTED)
		draw_player(Vector2(x,81),i)
	centered(240,99,"选择旧潮灵贝中的伙伴",GOLD)
	for i: int in 3:
		var profile: Dictionary = rules.species[rules.starters[i]]
		var x: int = 100+i*140
		var chosen: bool = i == host.starter
		panel(Rect2(x-64,106,128,96),AQUA if chosen else Color("39576e"),SELECTED if chosen else DARK)
		draw_spirit(profile.frame,Vector2(x,178+(roundi(2*sin(3*seconds)) if chosen else 0)))
		centered(x,194,profile.name+"  ·  "+Combat.TYPES[profile.type]+"系",GOLD if chosen else CREAM)
	centered(240,221,host.notice if host.timeout > 0 else rules.species[rules.starters[host.starter]].entry,AQUA,11)

func _bag() -> void:
	var names: Array = ["物品","工具","潮灵贝","重要物品"]
	_page(s.player+"的背包","%d / %d 格     %d 金" % [State.slots(s.bag),24+s.pack*12,s.money],"← → 翻页      Tab 队伍      B 收起")
	for i: int in 4:
		var x: int = 80+i*107
		if i == host.page:
			panel(Rect2(x-47,55,94,24),AQUA,SELECTED)
		centered(x,72,names[i])
	match host.page:
		0:
			for i: int in 5:
				var id: String = ["bean","seed","copper","tide_crystal","shell"][i]
				var x: int = 53+205*(i%2)
				var y: int = 109+34*floori(i/2.0)
				diamond(Vector2(x,y-4),4,GOLD)
				text_at(x+14,y,sim.day.rules.items[id])
				text_at(x+124,y,"× %d" % s.bag[id],AQUA)
			centered(240,210,"每格可叠 99 件，灯塔街杂货店可扩容。",MUTED,11)
		1:
			centered(240,133,"锄头     ·     水壶     ·     铜镐",GOLD,15)
			centered(240,173,"走近豆田或矿石按 E，自动选用工具。")
		2:
			centered(240,131,"潮灵贝     %d / 99" % s.bag.shell_capsule,GOLD,16)
			centered(240,173,"海边制贝台    3 枚贝壳 + 1 枚结晶 → 2 枚潮灵贝")
		3:
			centered(240,130,"旧潮灵贝     ·     制贝配方" if s.recipe else "去家门口找芸姨。",GOLD)
			centered(240,170,"五层电梯已开通" if s.repair == 2 and s.deepest == 5 else "按 J 查看电梯维修进度。")

func _calendar() -> void:
	_page("潮汐日历",sim.date_text(s.day)+"    ·    未来七天","金色标记今天     ·     Esc 返回")
	for i: int in 7:
		var day: int = s.day+i
		var w: Array = sim.tides.schedule(s.seed,day)
		var y: int = 68+23*i
		if i == 0:
			panel(Rect2(31,y-16,418,22),GOLD,SELECTED)
		text_at(46,y,sim.date_text(day),GOLD if i == 0 else CREAM)
		for j: int in 2:
			text_at(141+162*j,y,"%s  –  %s" % [sim.clock_text(w[j].x),sim.clock_text(w[j].y)],AQUA)
	centered(240,223,"两次低潮均可拾贝    ·    研究站每日 06:00–20:00 免费治疗",MUTED,11)

func _log() -> void:
	var cost: int = int(sim.day.rules.market.repair)
	_page("镇民与委托","第 %d 天   ·   %d 金" % [s.day,s.money],"农场西侧前往灯塔街      G 送礼      Esc 返回")
	for i: int in 3:
		var id: String = Town.IDS[i]
		var y: int = 69+i*24
		text_at(32,y,Town.NAMES[id],GOLD)
		text_at(91,y,Town.bond(s,id),AQUA)
		text_at(160,y,"农场门口" if id == "yun" and P.yun_home(s) else "灯塔街")
		text_at(266,y,"喜爱  "+sim.day.rules.items[Town.GIFTS[id]],MUTED,11)
		text_at(384,y,"已送礼" if s.today.gifts & (1<<i) else "可送礼",AQUA,11)
	panel(Rect2(25,128,430,70),Color("406682"),Color("1e3d52"))
	text_at(36,148,"林叔的委托   ·   修好矿洞电梯",GOLD)
	var task: String = ["到灯塔街找林叔接下委托。","交给林叔 %d 块铜矿，背包现有 %d 块。" % [cost,s.bag.copper],"已维修，报酬已领取。"][s.repair]
	text_at(36,168,task)
	text_at(36,187,"最深 %d / 5 层   ·   " % s.deepest+("一层和五层已通车" if s.repair == 2 and s.deepest == 5 else "敲开铜矿找下层梯，抵达五层后可通车"),AQUA,11)
	centered(240,217,"制贝 %d 次    ·    已售潮汐豆 %d 颗    ·    待结算 %d 颗" % [s.crafts,s.sales,s.today.shipped],CREAM,11)

func _shop() -> void:
	var p: Dictionary = sim.day.rules.market
	_page("阿满杂货店","持有  %d 金" % s.money,"↑ ↓ 选择     E 交易一件     Esc 离开")
	var goods: Array = ["豆种","潮灵贝","扩容背包","出售铜矿"]
	var costs: Array = [p.seed,p.shell_capsule,p.pack[s.pack] if s.pack < 2 else 0,-p.copper]
	var counts: Array = [s.bag.seed,s.bag.shell_capsule,24+s.pack*12,s.bag.copper]
	for i: int in 4:
		var y: int = 79+35*i
		if host.cursor == i:
			panel(Rect2(32,y-20,416,29),GOLD,SELECTED)
		text_at(50,y,goods[i])
		text_at(191,y,("当前 %d 格" if i == 2 else "持有 %d") % counts[i],MUTED)
		text_at(346,y,"已满级" if costs[i] == 0 else "%+d 金" % -costs[i],AQUA if i == 3 else GOLD)
	centered(240,217,host.notice if host.timeout > 0 else "潮汐豆放进农场收购箱，睡醒就能收到货款。",AQUA,11)

func _storage() -> void:
	var r: Dictionary = sim.day.rules
	var page: int = floori(host.storage/30.0)
	_page("潮灵箱  %d / 120" % s.box.size(),"第 %d / 4 页     PgUp / PgDn" % (page+1),"Tab 切换    方向键选择    E 存取    R 交换    Esc 离开")
	if s.party.is_empty():
		centered(240,130,"找芸姨领回伙伴后即可使用潮灵箱。")
		return
	for i: int in s.party.size():
		var y: int = 69+i*25
		if host.partner == i:
			panel(Rect2(20,y-16,115,23),MUTED if host.in_box else GOLD,SELECTED)
		text_at(29,y,r.species[s.party[i].species].name,CREAM,11)
		text_at(92,y,"Lv.%d" % s.party[i].level,AQUA,10)
	for i: int in 30:
		var x: int = 168+(i%6)*51
		var y: int = 51+30*floori(i/6.0)
		var k: int = i+30*page
		var selected: bool = k == host.storage and k < s.box.size()
		panel(Rect2(x-23,y,46,29),(GOLD if host.in_box else MUTED) if selected else Color("355369"),SELECTED if selected else DARK)
		if k < s.box.size():
			draw_spirit(r.species[s.box[k].species].frame,Vector2(x,y+26),false,Color.WHITE,28)
	var info: String = "选择左侧伙伴按 E 寄存，队伍至少留一只。"
	if not s.box.is_empty():
		var pet: Dictionary = s.box[host.storage]
		info = "箱中  %s   Lv.%d    HP %d/%d   ·   %s" % [r.species[pet.species].name,pet.level,pet.hp,pet.max_hp,pet.uid]
	centered(240,220,host.notice if host.timeout > 0 else info,AQUA,11)

func _dex() -> void:
	var r: Dictionary = sim.day.rules
	var kind: String = r.species.keys()[host.cursor]
	var form: Dictionary = r.species[kind]
	var chain: Array = State.lineage(kind)
	_page("潮灵图鉴  %02d / %02d" % [host.cursor+1,s.dex.size()],"收录  %d / %d" % [s.dex.values().count(2),s.dex.size()],"← → 翻页     X 返回")
	draw_spirit(form.frame,Vector2(103,157),false,Color.WHITE if s.dex[kind] else Color(0.26,0.35,0.43))
	centered(103,183,["未发现","见过","已收录"][s.dex[kind]],AQUA)
	text_at(176,80,form.name+"  ·  "+Combat.TYPES[form.type]+"系",GOLD,16)
	var floors: PackedStringArray = []
	for i: int in r.wild.size():
		if chain[0] in r.wild[i]:
			floors.append(str(i+1))
	var origin: String = "矿洞第 "+"、".join(floors)+" 层" if kind == chain[0] else "由"+r.species[chain[chain.find(kind)-1]].name+"进化"
	text_at(176,109,origin)
	var moves: PackedStringArray = []
	for id: String in form.moves:
		moves.append(r.moves[id].name)
	text_at(176,136,"  /  ".join(moves),AQUA,11)
	var day: int = 0
	for pet: Dictionary in s.party+s.box:
		if pet.species in chain and (day == 0 or pet.caught_day < day):
			day = pet.caught_day
	if day:
		text_at(176,164,"本系初遇伙伴    第 %d 天" % day,MUTED,11)
	centered(240,213,form.entry if s.dex[kind] else "遇见它后，就能读到它的故事。")
