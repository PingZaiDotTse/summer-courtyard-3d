extends Node

signal state_changed
signal season_changed(season_idx: int)
signal toast_requested(message: String)
signal dialogue_requested(npc_name: String, npc_role: String, lines: Array, reward_coins: int, quest_id: String)
signal minigame_requested(kind: String, context: Dictionary)
signal decor_changed(decor_id: String)
signal outfit_changed(outfit_id: String)
signal orders_changed
signal journal_updated

enum ToolType {
	HAND,
	HOE,
	SEEDS,
	WATERING_CAN,
	FISHING_ROD
}

const SAVE_PATH := "user://courtyard_hd2d_save.json"

const SEASON_NAMES: Array[String] = ["春·青芽", "夏·蝉鸣", "秋·稻浪", "冬·暖灶"]
const SEASON_IDS: Array[String] = ["season_spring", "season_summer", "season_autumn", "season_winter"]
const TOOL_NAMES: Dictionary = {
	ToolType.HAND: "徒手交互",
	ToolType.HOE: "农家锄头",
	ToolType.SEEDS: "时令菜种",
	ToolType.WATERING_CAN: "蓝色水壶",
	ToolType.FISHING_ROD: "竹制钓竿"
}

const CROPS: Dictionary = {
	"bokchoy": {"name": "嫩青菜", "seed_cost": 8, "grow_sec": 22.0, "sell": 24, "color": Color(0.24, 0.68, 0.28)},
	"scallion": {"name": "香葱", "seed_cost": 10, "grow_sec": 24.0, "sell": 28, "color": Color(0.32, 0.74, 0.34)},
	"eggplant": {"name": "紫茄子", "seed_cost": 16, "grow_sec": 32.0, "sell": 46, "color": Color(0.45, 0.16, 0.58)},
	"cabbage": {"name": "大白菜", "seed_cost": 20, "grow_sec": 36.0, "sell": 56, "color": Color(0.55, 0.78, 0.34)},
	"tomato": {"name": "红番茄", "seed_cost": 24, "grow_sec": 40.0, "sell": 68, "color": Color(0.86, 0.22, 0.20)},
	"watermelon": {"name": "冰糖西瓜", "seed_cost": 34, "grow_sec": 48.0, "sell": 105, "color": Color(0.18, 0.52, 0.22)}
}

const ITEMS: Dictionary = {
	"bokchoy": {"name": "嫩青菜", "sell": 24},
	"scallion": {"name": "香葱", "sell": 28},
	"eggplant": {"name": "紫茄子", "sell": 46},
	"cabbage": {"name": "大白菜", "sell": 56},
	"tomato": {"name": "红番茄", "sell": 68},
	"watermelon": {"name": "冰糖西瓜", "sell": 105},
	"carp": {"name": "活鲫鱼", "sell": 42},
	"shrimp": {"name": "鲜河虾", "sell": 36},
	"crayfish": {"name": "红壳小龙虾", "sell": 64},
	"koi": {"name": "荷塘锦鲤", "sell": 120},
	"lotus": {"name": "鲜莲蓬", "sell": 48},
	"egg": {"name": "土鸡蛋", "sell": 32},
	"duck_egg": {"name": "青壳鸭蛋", "sell": 40},
	"dried_fish": {"name": "咸香腊鱼干", "sell": 96},
	"preserved_greens": {"name": "农家梅干菜", "sell": 118},
	"chilled_watermelon": {"name": "冰镇西瓜凉茶", "sell": 168},
	"scallion_pancake": {"name": "鲜葱土鸡蛋饼", "sell": 104},
	"braised_eggplant": {"name": "油焖紫茄子", "sell": 116},
	"carp_soup": {"name": "奶白鲫鱼汤", "sell": 142},
	"garlic_crayfish": {"name": "蒜蓉小龙虾", "sell": 198}
}

const DISH_RECIPES: Array[Dictionary] = [
	{"id": "chilled_watermelon", "name": "冰镇西瓜凉茶", "ing": {"watermelon": 1, "lotus": 1}, "energy": 35},
	{"id": "scallion_pancake", "name": "鲜葱土鸡蛋饼", "ing": {"scallion": 1, "egg": 1}, "energy": 30},
	{"id": "braised_eggplant", "name": "油焖紫茄子", "ing": {"eggplant": 1, "scallion": 1}, "energy": 32},
	{"id": "carp_soup", "name": "奶白鲫鱼汤", "ing": {"carp": 1, "bokchoy": 1}, "energy": 40},
	{"id": "garlic_crayfish", "name": "蒜蓉小龙虾", "ing": {"crayfish": 1, "scallion": 1}, "energy": 45}
]

# Courtyard 3D Decorations & Practical Upgrades (each spawns real 3D models/perks in the yard!)
const DECOR_CATALOG: Array[Dictionary] = [
	{
		"id": "cat_bed", "name": "小白编织猫窝", "cost": 120,
		"desc": "石桌旁添置软垫竹编猫窝与鱼干碗，撸猫亲密度翻倍、更容易叼来铜钱"
	},
	{
		"id": "wind_chime", "name": "青花竹亭风铃", "cost": 150,
		"desc": "荷塘岸边立起弯竹青花风铃架，夏风吹过红签轻摇、清脆悦耳"
	},
	{
		"id": "lantern_arch", "name": "院门暖光灯笼架", "cost": 180,
		"desc": "竹扎院门垂挂三盏暖纸灯笼，傍晚与夏夜点亮整座青石小院"
	},
	{
		"id": "koi_school", "name": "五尾游动荷塘锦鲤", "cost": 220,
		"desc": "放养 5 尾红白金三色 3D 锦鲤在荷塘自在游弋，垂钓锦鲤概率大幅提升"
	},
	{
		"id": "bamboo_fountain", "name": "山泉竹筒自动引水", "cost": 240,
		"desc": "菜畦旁添置竹筒山泉添水器，自动保持 8 块菜畦湿润、双倍速成长"
	},
	{
		"id": "grape_trellis", "name": "盛夏青紫葡萄凉棚", "cost": 260,
		"desc": "石凳上方搭起结满青紫葡萄串的藤蔓凉棚，石桌进食额外恢复 +15 体力"
	},
	{
		"id": "wooden_swing", "name": "老樟树下藤木秋千", "cost": 280,
		"desc": "古樟树荫下架起麻绳木秋千，轻点即可荡秋千听蝉并恢复 25 体力"
	},
	{
		"id": "golden_harvest", "name": "丰年农肥秘方", "cost": 300,
		"desc": "菜畦肥力升级，每次采摘固定收获 3 份新鲜蔬菜（原 2 份）"
	}
]

# Hero Live 3D Summer Outfits!
const OUTFIT_CATALOG: Array[Dictionary] = [
	{
		"id": "classic_denim", "name": "浅蓝背带裤", "cost": 0, "desc": "经典白衬衫配水洗牛仔背带裤与珊瑚红草帽带",
		"shirt": Color(0.94, 0.92, 0.86), "pants": Color(0.44, 0.62, 0.74),
		"ribbon": Color(0.84, 0.44, 0.38), "shoe": Color(0.58, 0.42, 0.28)
	},
	{
		"id": "mint_summer", "name": "青梅薄荷夏装", "cost": 90, "desc": "清爽薄荷绿背带装搭配柠檬黄帽带，盛夏最解暑",
		"shirt": Color(0.96, 0.95, 0.90), "pants": Color(0.42, 0.72, 0.58),
		"ribbon": Color(0.94, 0.78, 0.26), "shoe": Color(0.62, 0.48, 0.34)
	},
	{
		"id": "peach_blossom", "name": "水蜜桃甜夏装", "cost": 110, "desc": "暖桃珊瑚色背带配浅粉衬衫，元气满满的田园少女风",
		"shirt": Color(0.97, 0.91, 0.88), "pants": Color(0.86, 0.52, 0.48),
		"ribbon": Color(0.86, 0.28, 0.34), "shoe": Color(0.56, 0.38, 0.26)
	},
	{
		"id": "indigo_linen", "name": "江南蓝染布衣", "cost": 140, "desc": "水乡传统靛蓝扎染工装裤配暖杏色麻布帽带",
		"shirt": Color(0.90, 0.88, 0.80), "pants": Color(0.24, 0.36, 0.54),
		"ribbon": Color(0.84, 0.62, 0.24), "shoe": Color(0.38, 0.28, 0.20)
	},
	{
		"id": "sunflower_yellow", "name": "向日葵暖阳装", "cost": 160, "desc": "蜜糖向日葵黄背带配松针绿帽带，与午后阳光融为一体",
		"shirt": Color(0.97, 0.95, 0.86), "pants": Color(0.88, 0.68, 0.26),
		"ribbon": Color(0.24, 0.56, 0.32), "shoe": Color(0.52, 0.36, 0.22)
	}
]

# Summer Illustrated Journal / Compendium (30 cozy entries!)
const JOURNAL_CATALOG: Array[Dictionary] = [
	# 时令蔬菜 (6)
	{"id": "bokchoy", "cat": "时令蔬菜", "name": "嫩青菜", "note": "白玉菜茎配翠绿勺叶，清炒或下鲫鱼汤皆是一绝。"},
	{"id": "scallion", "cat": "时令蔬菜", "name": "香葱", "note": "刚拔出还沾着泥土香，摊鸡蛋饼与油焖茄子的灵魂。"},
	{"id": "eggplant", "cat": "时令蔬菜", "name": "紫茄子", "note": "油亮深紫的江南长茄，配蒜蓉红椒砂锅油焖最下饭。"},
	{"id": "cabbage", "cat": "时令蔬菜", "name": "大白菜", "note": "层层包心脆甜多汁，晒上竹架还能制成喷香梅干菜。"},
	{"id": "tomato", "cat": "时令蔬菜", "name": "红番茄", "note": "爬满竹三脚架的沙瓤红番茄，午后现摘酸甜爆汁。"},
	{"id": "watermelon", "cat": "时令蔬菜", "name": "冰糖西瓜", "note": "翠绿花纹滚圆大瓜，切开沙瓤黑籽冰镇最解暑。"},
	# 荷塘鲜产 (5)
	{"id": "carp", "cat": "荷塘鲜产", "name": "活鲫鱼", "note": "荷塘水草间肥美的野生鲫鱼，炖出的鱼汤乳白鲜香。"},
	{"id": "shrimp", "cat": "荷塘鲜产", "name": "鲜河虾", "note": "晶莹剔透的活水青虾，竹栈道边常能一竿钓起。"},
	{"id": "crayfish", "cat": "荷塘鲜产", "name": "红壳小龙虾", "note": "盛夏夜宵顶流！配满满金黄蒜蓉与紫苏香菜绝配。"},
	{"id": "koi", "cat": "荷塘鲜产", "name": "荷塘锦鲤", "note": "划船到荷塘深处方能邂逅的稀有吉鱼，鳞光如霞。"},
	{"id": "lotus", "cat": "荷塘鲜产", "name": "鲜莲蓬", "note": "现剥嫩莲子清甜微苦，泡入冰镇凉茶清心降火。"},
	# 农家蛋干货 (4)
	{"id": "egg", "cat": "农家蛋干货", "name": "土鸡蛋", "note": "院里散养走地鸡在稻草窝里刚下的热乎乎土鸡蛋。"},
	{"id": "duck_egg", "cat": "农家蛋干货", "name": "青壳鸭蛋", "note": "柳岸芦苇窝里捡来的青壳鸭蛋，蛋黄沙润起油。"},
	{"id": "dried_fish", "cat": "农家蛋干货", "name": "咸香腊鱼干", "note": "对剖抹盐挂在竹架日晒透的咸鱼，小白猫闻着就跑来。"},
	{"id": "preserved_greens", "cat": "农家蛋干货", "name": "农家梅干菜", "note": "大白菜反复日晒发酵出的江南古早风味，越蒸越香。"},
	# 私房佳肴 (5)
	{"id": "chilled_watermelon", "cat": "私房佳肴", "name": "冰镇西瓜凉茶", "note": "青花瓷盘盛着冰爽西瓜瓣与莲心冰茶，一口入夏。"},
	{"id": "scallion_pancake", "cat": "私房佳肴", "name": "鲜葱土鸡蛋饼", "note": "竹匾荷叶托起金黄酥脆的葱花蛋饼，蘸酱醋香迷糊了。"},
	{"id": "braised_eggplant", "cat": "私房佳肴", "name": "油焖紫茄子", "note": "双耳粗陶砂锅热腾腾上桌，紫皮泛油光、蒜香四溢。"},
	{"id": "carp_soup", "cat": "私房佳肴", "name": "奶白鲫鱼汤", "note": "整条煎香鲫鱼慢炖出奶白浓汤，配嫩豆腐与红枸杞。"},
	{"id": "garlic_crayfish", "cat": "私房佳肴", "name": "蒜蓉小龙虾", "note": "六只红亮大虾围盘而列，蒜蓉黄油香气飘满小院。"},
	# 四季与小院风物 (10)
	{"id": "season_spring", "cat": "四季风物", "name": "春·青芽樱雨", "note": "暖风拂过青石院落，落樱如雪点缀新绿菜畦。"},
	{"id": "season_summer", "cat": "四季风物", "name": "夏·蝉鸣荷风", "note": "老樟树荫蝉声阵阵，荷塘碧水配一桌冰瓜与龙虾。"},
	{"id": "season_autumn", "cat": "四季风物", "name": "秋·稻浪枫红", "note": "乡道两旁稻穗金黄，红枫叶随风飘落老屋青瓦。"},
	{"id": "season_winter", "cat": "四季风物", "name": "冬·暖灶初雪", "note": "细雪轻覆黛瓦，土灶红炭与暖窗灯火最抚凡人心。"},
	{"id": "decor_cat_bed", "cat": "四季风物", "name": "小白编织猫窝", "note": "小白终于有了自己的暖软竹窝和专属鱼干青花碗。"},
	{"id": "decor_wind_chime", "cat": "四季风物", "name": "青花竹亭风铃", "note": "微风穿过柳荫，瓷铃轻碰发出夏日的清越音符。"},
	{"id": "decor_lantern_arch", "cat": "四季风物", "name": "院门暖光灯笼架", "note": "夜幕降临，三盏纸灯笼为晚归的人点亮温暖门廊。"},
	{"id": "decor_koi_school", "cat": "四季风物", "name": "荷塘锦鲤群", "note": "五尾三色锦鲤穿梭莲叶之间，水面泛起粼粼金波。"},
	{"id": "decor_grape_trellis", "cat": "四季风物", "name": "盛夏葡萄凉棚", "note": "青紫葡萄垂满竹架，坐在石凳下乘凉听风最惬意。"},
	{"id": "decor_wooden_swing", "cat": "四季风物", "name": "古樟藤木秋千", "note": "童年最爱的老树秋千，轻轻一荡便把烦恼甩在风里。"}
]

const ORDER_POOL: Array[Dictionary] = [
	{"npc": "隔壁王奶奶", "quote": "中午煮面缺把刚摘的嫩青菜，能匀我 2 份吗？", "item": "bokchoy", "count": 2, "coins": 85, "aff": 2},
	{"npc": "隔壁王奶奶", "quote": "想蒸扣肉，帮奶奶带 1 份晒透的大白菜或梅干菜吧！", "item": "cabbage", "count": 1, "coins": 95, "aff": 2},
	{"npc": "隔壁王奶奶", "quote": "家里刚添了新米，想尝尝你土灶熬的【奶白鲫鱼汤】！", "item": "carp_soup", "count": 1, "coins": 240, "aff": 4},
	{"npc": "隔壁王奶奶", "quote": "小孙子放暑假回来，最馋你做的【鲜葱土鸡蛋饼】啦！", "item": "scallion_pancake", "count": 1, "coins": 185, "aff": 3},
	{"npc": "邮递员阿明", "quote": "跑了一上午乡道口干舌燥，来 1 个【冰糖西瓜】解解渴！", "item": "watermelon", "count": 1, "coins": 165, "aff": 2},
	{"npc": "邮递员阿明", "quote": "今天送信路过闻到你院里飘香，能订 1 份【冰镇西瓜凉茶】吗？", "item": "chilled_watermelon", "count": 1, "coins": 275, "aff": 4},
	{"npc": "邮递员阿明", "quote": "站里晚饭聚餐，听说你的【蒜蓉小龙虾】全村一绝！", "item": "garlic_crayfish", "count": 1, "coins": 320, "aff": 5},
	{"npc": "写生画家林川", "quote": "画静物需要鲜亮色泽，能卖我 2 枚刚捡的【土鸡蛋】吗？", "item": "egg", "count": 2, "coins": 105, "aff": 2},
	{"npc": "写生画家林川", "quote": "想照着红彤彤的【红番茄】调水粉颜料，匀我 2 个吧！", "item": "tomato", "count": 2, "coins": 195, "aff": 3},
	{"npc": "写生画家林川", "quote": "画完荷塘夕阳肚子饿啦，来份热乎的【油焖紫茄子】！", "item": "braised_eggplant", "count": 1, "coins": 210, "aff": 4},
	{"npc": "写生画家林川", "quote": "荷塘里的【鲜莲蓬】清香扑鼻，能带 1 份给我泡茶写生吗？", "item": "lotus", "count": 1, "coins": 95, "aff": 2},
	{"npc": "小白猫心愿", "quote": "喵呜~ 小白眼巴巴盯着你的竹架，想吃 1 条【咸香腊鱼干】！", "item": "dried_fish", "count": 1, "coins": 155, "aff": 10},
	{"npc": "小白猫心愿", "quote": "喵~ 小白踩着小碎步蹭你，想要 1 条刚钓起的【活鲫鱼】！", "item": "carp", "count": 1, "coins": 90, "aff": 8}
]

var coins: int = 240
var stamina: float = 100.0
var max_stamina: float = 100.0
var day_count: int = 1
var season_idx: int = 1 # Start in lush Summer (夏·蝉鸣)
var time_hours: float = 14.2 # Sunlit summer afternoon
var time_paused: bool = false
var weather: String = "sunny" # sunny / rain
var active_tool: int = ToolType.HAND
var selected_seed: String = "bokchoy"
var cat_affection: int = 12
var story_chapter: int = 1
var completed_quests: Array = []

# v6.2 Gameplay Loop State: Owned 3D Decor/Upgrades, Summer Outfits, Daily Orders & Illustrated Journal!
var owned_decor: Array = []
var owned_outfits: Array = ["classic_denim"]
var active_outfit: String = "classic_denim"
var daily_orders: Array = []
var daily_bonus_claimed: bool = false
var orders_completed_total: int = 0
var discovered: Dictionary = {}
var claimed_milestones: Array = []

var inventory: Dictionary = {
	"bokchoy": 2,
	"scallion": 2,
	"watermelon": 1,
	"egg": 2,
	"carp": 1,
	"lotus": 1,
	"dried_fish": 1
}

var table_dishes: Array = ["chilled_watermelon", "carp_soup", "garlic_crayfish"]
var drying_slots: Array = [
	{"item": "carp", "output": "dried_fish", "progress": 0.78},
	{"item": "", "output": "", "progress": 0.0},
	{"item": "", "output": "", "progress": 0.0}
]

var plot_states: Array = [
	{"tilled": true, "crop": "bokchoy", "progress": 1.0, "watered": true},
	{"tilled": true, "crop": "cabbage", "progress": 1.0, "watered": true},
	{"tilled": true, "crop": "tomato", "progress": 1.0, "watered": true},
	{"tilled": true, "crop": "eggplant", "progress": 0.92, "watered": true},
	{"tilled": true, "crop": "watermelon", "progress": 0.88, "watered": true},
	{"tilled": true, "crop": "scallion", "progress": 0.86, "watered": false},
	{"tilled": true, "crop": "", "progress": 0.0, "watered": false},
	{"tilled": false, "crop": "", "progress": 0.0, "watered": false}
]

func _ready() -> void:
	load_game()
	# Seed initial discovered entries silently from starting items & current season
	_seed_initial_discoveries()
	if daily_orders.is_empty():
		refresh_daily_orders(false)

	var ph := OS.get_environment("PREVIEW_HOUR")
	if ph != "":
		time_hours = float(ph)
	var ps := OS.get_environment("PREVIEW_SEASON")
	if ps != "":
		season_idx = int(ps) % 4
	var pdec := OS.get_environment("PREVIEW_DECOR")
	if pdec == "all":
		for d in DECOR_CATALOG:
			var did := String(d["id"])
			if not owned_decor.has(did):
				owned_decor.append(did)
	var pout := OS.get_environment("PREVIEW_OUTFIT")
	if pout != "":
		if not owned_outfits.has(pout):
			owned_outfits.append(pout)
		active_outfit = pout

func _seed_initial_discoveries() -> void:
	for k in inventory.keys():
		if int(inventory[k]) > 0:
			discovered[String(k)] = true
	for td in table_dishes:
		discovered[String(td)] = true
	discovered[SEASON_IDS[season_idx]] = true
	for d in owned_decor:
		var jk := "decor_" + String(d)
		for je in JOURNAL_CATALOG:
			if String(je["id"]) == jk:
				discovered[jk] = true
				break

func _process(delta: float) -> void:
	if not time_paused:
		# 1 in-game hour = ~28 real seconds (cozy pace, full day ~11 minutes)
		time_hours += delta / 28.0
		if time_hours >= 24.0:
			time_hours -= 24.0
			advance_day()

	# Advance bamboo drying trays under non-rainy sky
	if weather != "rain":
		var sun_mult := 1.25 if (time_hours >= 10.0 and time_hours <= 16.5) else 0.7
		var changed := false
		for slot in drying_slots:
			if slot["item"] != "" and slot["progress"] < 1.0:
				slot["progress"] = min(1.0, slot["progress"] + (delta / 26.0) * sun_mult)
				if slot["progress"] >= 1.0:
					changed = true
		if changed:
			toast_requested.emit("竹架上的农家干货晒好了，走过去收一下吧！")
			state_changed.emit()

func advance_day() -> void:
	day_count += 1
	stamina = max_stamina
	# Every 5 days gently transitions to next season (or player can switch anytime)
	if day_count % 5 == 1:
		set_season((season_idx + 1) % 4)
	refresh_daily_orders(false)
	toast_requested.emit("清晨鸡鸣，迎来小院第 %d 天（%s），3 份今日乡邻点单已刷新！" % [day_count, get_season_name()])
	save_game()
	state_changed.emit()

func set_season(idx: int) -> void:
	season_idx = idx % 4
	discover_entry(SEASON_IDS[season_idx], true)
	season_changed.emit(season_idx)
	state_changed.emit()

func cycle_season() -> void:
	set_season((season_idx + 1) % 4)
	toast_requested.emit("时节流转至「%s」" % get_season_name())

func cycle_time_period() -> void:
	if time_hours < 9.5:
		time_hours = 14.0
		toast_requested.emit("日光渐暖 · 午后时光")
	elif time_hours < 16.5:
		time_hours = 17.8
		toast_requested.emit("晚霞满天 · 黄昏归巢")
	elif time_hours < 20.0:
		time_hours = 21.8
		toast_requested.emit("夏夜星河 · 萤火点点")
	else:
		time_hours = 6.8
		day_count += 1
		stamina = max_stamina
		refresh_daily_orders(false)
		toast_requested.emit("晨雾初散 · 第 %d 天清晨，今日乡邻点单已更新！" % day_count)
	state_changed.emit()

func toggle_weather() -> void:
	weather = "rain" if weather == "sunny" else "sunny"
	if weather == "rain":
		if season_idx == 3:
			toast_requested.emit("院子里飘起了细碎冬雪，农舍暖炉最惬意")
		else:
			toast_requested.emit("飘起清爽阵雨，8 块菜畦自动浇湿了！")
	else:
		toast_requested.emit("云开雾散，温暖阳光洒满小院")
	state_changed.emit()

func get_season_name() -> String:
	return SEASON_NAMES[season_idx]

func get_time_string() -> String:
	var h := int(floor(time_hours)) % 24
	var m := int(floor((time_hours - floor(time_hours)) * 60.0))
	return "%02d:%02d" % [h, m]

func is_night() -> bool:
	return time_hours >= 18.6 or time_hours < 5.8

func is_sunset() -> bool:
	return time_hours >= 16.8 and time_hours < 19.2

func has_decor(decor_id: String) -> bool:
	return owned_decor.has(decor_id)

func get_harvest_yield() -> int:
	return 3 if has_decor("golden_harvest") else 2

func get_rest_stamina_bonus() -> float:
	return 15.0 if has_decor("grape_trellis") else 0.0

func buy_decor(decor_id: String) -> bool:
	if has_decor(decor_id):
		return false
	for d in DECOR_CATALOG:
		if String(d["id"]) == decor_id:
			var cost := int(d["cost"])
			if not spend_coins(cost):
				return false
			owned_decor.append(decor_id)
			discover_entry("decor_" + decor_id, false)
			decor_changed.emit(decor_id)
			save_game()
			toast_requested.emit("✨ 已添置「%s」，快回小院看看新变化吧！" % String(d["name"]))
			state_changed.emit()
			return true
	return false

func get_outfit_spec(outfit_id: String) -> Dictionary:
	for o in OUTFIT_CATALOG:
		if String(o["id"]) == outfit_id:
			return o
	return OUTFIT_CATALOG[0]

func buy_or_equip_outfit(outfit_id: String) -> bool:
	var spec := get_outfit_spec(outfit_id)
	if not owned_outfits.has(outfit_id):
		var cost := int(spec["cost"])
		if not spend_coins(cost):
			return false
		owned_outfits.append(outfit_id)
	active_outfit = outfit_id
	outfit_changed.emit(outfit_id)
	save_game()
	toast_requested.emit("✿ 已换上「%s」，清爽又好看！" % String(spec["name"]))
	state_changed.emit()
	return true

# ==========================================================
# DAILY VILLAGER ORDERS (3 Fresh Cozy Orders Every Day!)
# ==========================================================
func refresh_daily_orders(emit_toast: bool = false) -> void:
	daily_orders.clear()
	daily_bonus_claimed = false
	# Pick 3 distinct orders using day_count as rotating offset (always includes 1 easy Day-1 deliverable!)
	var total := ORDER_POOL.size()
	var picks: Array[int] = []
	if day_count == 1:
		picks = [0, 7, 11] # 嫩青菜×2 (ready!), 土鸡蛋×2 (ready!), 咸香腊鱼干×1 (ready!)
	else:
		var base := (day_count * 3) % total
		for k in range(3):
			picks.append((base + k * 4) % total)
	for i in range(picks.size()):
		var src: Dictionary = ORDER_POOL[picks[i]]
		daily_orders.append({
			"uid": "d%d_%d" % [day_count, i],
			"npc": String(src["npc"]),
			"quote": String(src["quote"]),
			"item": String(src["item"]),
			"count": int(src["count"]),
			"coins": int(src["coins"]),
			"aff": int(src["aff"]),
			"done": false
		})
	orders_changed.emit()
	if emit_toast:
		toast_requested.emit("今日 3 份乡邻新点单已张贴在告示栏！")

func has_ready_order() -> bool:
	for ord in daily_orders:
		if not bool(ord.get("done", false)):
			if get_item_count(String(ord["item"])) >= int(ord["count"]):
				return true
	return false

func get_completed_daily_orders_count() -> int:
	var c := 0
	for ord in daily_orders:
		if bool(ord.get("done", false)):
			c += 1
	return c

func fulfill_order(idx: int) -> bool:
	if idx < 0 or idx >= daily_orders.size():
		return false
	var ord: Dictionary = daily_orders[idx]
	if bool(ord.get("done", false)):
		return false
	var iid := String(ord["item"])
	var cnt := int(ord["count"])
	if not consume_item(iid, cnt):
		toast_requested.emit("竹篮里「%s」还差 %d 份，去菜畦、荷塘或土灶备齐再来吧！" % [get_item_name(iid), cnt - get_item_count(iid)])
		return false
	ord["done"] = true
	orders_completed_total += 1
	var reward := int(ord["coins"])
	var aff := int(ord["aff"])
	coins += reward
	cat_affection += aff
	var msg := "★ 交付「%s」点单成功！获得 +%d 铜钱、亲密度 +%d" % [String(ord["npc"]), reward, aff]
	if not daily_bonus_claimed and get_completed_daily_orders_count() >= daily_orders.size():
		daily_bonus_claimed = true
		coins += 100
		msg += "｜今日满单额外奖 +100 铜钱！"
	toast_requested.emit(msg)
	save_game()
	orders_changed.emit()
	state_changed.emit()
	return true

# ==========================================================
# SUMMER ILLUSTRATED JOURNAL / COMPENDIUM (30 Entries + Milestones!)
# ==========================================================
func discover_entry(entry_id: String, show_toast: bool = true) -> void:
	if discovered.has(entry_id):
		return
	var matched_name := ""
	for je in JOURNAL_CATALOG:
		if String(je["id"]) == entry_id:
			matched_name = String(je["name"])
			break
	if matched_name == "":
		return
	discovered[entry_id] = true
	journal_updated.emit()
	if show_toast:
		toast_requested.emit("★ 盛夏手账新收录：「%s」（%d/%d）" % [matched_name, get_discovered_count(), JOURNAL_CATALOG.size()])

func get_discovered_count() -> int:
	var c := 0
	for je in JOURNAL_CATALOG:
		if discovered.has(String(je["id"])):
			c += 1
	return c

func get_claimable_milestone() -> int:
	var cnt := get_discovered_count()
	for m in [5, 10, 15, 20, 25, 30]:
		if cnt >= m and not claimed_milestones.has(m):
			return m
	return 0

func claim_journal_milestone(milestone: int) -> bool:
	if get_discovered_count() < milestone or claimed_milestones.has(milestone):
		return false
	claimed_milestones.append(milestone)
	coins += 100
	save_game()
	journal_updated.emit()
	state_changed.emit()
	toast_requested.emit("★ 手账收集满 %d 条！领取风物嘉奖 +100 铜钱！" % milestone)
	return true

func add_item(item_id: String, count: int = 1) -> void:
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
	discover_entry(item_id, true)
	state_changed.emit()

func consume_item(item_id: String, count: int = 1) -> bool:
	var have := int(inventory.get(item_id, 0))
	if have < count:
		return false
	inventory[item_id] = have - count
	if inventory[item_id] <= 0:
		inventory.erase(item_id)
	state_changed.emit()
	return true

func get_item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))

func get_item_name(item_id: String) -> String:
	if ITEMS.has(item_id):
		return String(ITEMS[item_id]["name"])
	return item_id

func spend_stamina(cost: float) -> bool:
	if stamina < cost:
		toast_requested.emit("有点累啦，去石桌吃点西瓜茶点或回屋歇息恢复体力吧！")
		return false
	stamina = max(0.0, stamina - cost)
	state_changed.emit()
	return true

func restore_stamina(amount: float) -> void:
	stamina = min(max_stamina, stamina + amount)
	state_changed.emit()

func add_coins(amount: int) -> void:
	coins += amount
	state_changed.emit()

func spend_coins(amount: int) -> bool:
	if coins < amount:
		toast_requested.emit("铜钱不够啦，多去完成「今日点单」或卖些农家鲜货吧！")
		return false
	coins -= amount
	state_changed.emit()
	return true

func complete_quest(quest_id: String, reward: int) -> void:
	if quest_id != "" and not completed_quests.has(quest_id):
		completed_quests.append(quest_id)
		story_chapter = min(5, completed_quests.size() + 1)
	if reward > 0:
		coins += reward
	save_game()
	state_changed.emit()

func save_game() -> void:
	var data := {
		"coins": coins,
		"stamina": stamina,
		"day_count": day_count,
		"season_idx": season_idx,
		"time_hours": time_hours,
		"weather": weather,
		"selected_seed": selected_seed,
		"cat_affection": cat_affection,
		"story_chapter": story_chapter,
		"completed_quests": completed_quests,
		"inventory": inventory,
		"table_dishes": table_dishes,
		"drying_slots": drying_slots,
		"plot_states": plot_states,
		"owned_decor": owned_decor,
		"owned_outfits": owned_outfits,
		"active_outfit": active_outfit,
		"daily_orders": daily_orders,
		"daily_bonus_claimed": daily_bonus_claimed,
		"orders_completed_total": orders_completed_total,
		"discovered": discovered,
		"claimed_milestones": claimed_milestones
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	coins = int(parsed.get("coins", coins))
	stamina = float(parsed.get("stamina", stamina))
	day_count = int(parsed.get("day_count", day_count))
	season_idx = int(parsed.get("season_idx", season_idx)) % 4
	time_hours = float(parsed.get("time_hours", time_hours))
	weather = String(parsed.get("weather", weather))
	selected_seed = String(parsed.get("selected_seed", selected_seed))
	cat_affection = int(parsed.get("cat_affection", cat_affection))
	story_chapter = int(parsed.get("story_chapter", story_chapter))
	if parsed.has("completed_quests") and typeof(parsed["completed_quests"]) == TYPE_ARRAY:
		completed_quests = parsed["completed_quests"]
	if parsed.has("inventory") and typeof(parsed["inventory"]) == TYPE_DICTIONARY:
		inventory = parsed["inventory"]
	if parsed.has("table_dishes") and typeof(parsed["table_dishes"]) == TYPE_ARRAY:
		table_dishes = parsed["table_dishes"]
	if parsed.has("drying_slots") and typeof(parsed["drying_slots"]) == TYPE_ARRAY and parsed["drying_slots"].size() == 3:
		drying_slots = parsed["drying_slots"]
	if parsed.has("plot_states") and typeof(parsed["plot_states"]) == TYPE_ARRAY and parsed["plot_states"].size() == 8:
		plot_states = parsed["plot_states"]
	if parsed.has("owned_decor") and typeof(parsed["owned_decor"]) == TYPE_ARRAY:
		owned_decor = parsed["owned_decor"]
	if parsed.has("owned_outfits") and typeof(parsed["owned_outfits"]) == TYPE_ARRAY:
		owned_outfits = parsed["owned_outfits"]
	active_outfit = String(parsed.get("active_outfit", active_outfit))
	if parsed.has("daily_orders") and typeof(parsed["daily_orders"]) == TYPE_ARRAY:
		daily_orders = parsed["daily_orders"]
	daily_bonus_claimed = bool(parsed.get("daily_bonus_claimed", false))
	orders_completed_total = int(parsed.get("orders_completed_total", 0))
	if parsed.has("discovered") and typeof(parsed["discovered"]) == TYPE_DICTIONARY:
		discovered = parsed["discovered"]
	if parsed.has("claimed_milestones") and typeof(parsed["claimed_milestones"]) == TYPE_ARRAY:
		claimed_milestones = parsed["claimed_milestones"]
