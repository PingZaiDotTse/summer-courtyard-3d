extends Node

signal state_changed
signal season_changed(season_idx: int)
signal toast_requested(message: String)
signal dialogue_requested(npc_name: String, npc_role: String, lines: Array, reward_coins: int, quest_id: String)
signal npc_dialogue_opened(npc_id: String, npc_tag: String, npc_role: String, lines: Array, reward_coins: int)
signal bottle_story_requested(title: String, body: String, reward_text: String)
signal day_summary_requested(summary: Dictionary)
signal minigame_requested(kind: String, context: Dictionary)
signal decor_changed(decor_id: String)
signal outfit_changed(outfit_id: String)
signal orders_changed
signal journal_updated
signal world_events_changed

enum ToolType {
	HAND,
	HOE,
	SEEDS,
	WATERING_CAN,
	FISHING_ROD
}

const SAVE_PATH := "user://courtyard_v7_save.json"

const SEASON_NAMES: Array[String] = ["春·青芽", "夏·蝉鸣", "秋·稻浪", "冬·暖灶"]
const SEASON_IDS: Array[String] = ["season_spring", "season_summer", "season_autumn", "season_winter"]
const SEASON_SHORT: Array[String] = ["春", "夏", "秋", "冬"]
const TOOL_NAMES: Dictionary = {
	ToolType.HAND: "徒手交互",
	ToolType.HOE: "农家锄头",
	ToolType.SEEDS: "时令菜种",
	ToolType.WATERING_CAN: "蓝色水壶",
	ToolType.FISHING_ROD: "竹制钓竿"
}

# Each crop has a seasonal bonus (best_season: 0=春 1=夏 2=秋; 冬=暖灶全作物稳产+挖宝/钓鱼稀有率翻倍)
const CROPS: Dictionary = {
	"bokchoy":    {"name": "嫩青菜",   "seed_cost": 8,  "grow_sec": 22.0, "sell": 26,  "best_season": 0, "gold_id": "gold_bokchoy",    "color": Color(0.24, 0.68, 0.28)},
	"scallion":   {"name": "香葱",     "seed_cost": 10, "grow_sec": 24.0, "sell": 30,  "best_season": 0, "gold_id": "gold_scallion",   "color": Color(0.32, 0.74, 0.34)},
	"eggplant":   {"name": "紫茄子",   "seed_cost": 16, "grow_sec": 32.0, "sell": 48,  "best_season": 2, "gold_id": "gold_eggplant",   "color": Color(0.45, 0.16, 0.58)},
	"cabbage":    {"name": "大白菜",   "seed_cost": 20, "grow_sec": 36.0, "sell": 58,  "best_season": 2, "gold_id": "gold_cabbage",    "color": Color(0.55, 0.78, 0.34)},
	"tomato":     {"name": "红番茄",   "seed_cost": 24, "grow_sec": 40.0, "sell": 70,  "best_season": 1, "gold_id": "gold_tomato",     "color": Color(0.86, 0.22, 0.20)},
	"watermelon": {"name": "冰糖西瓜", "seed_cost": 34, "grow_sec": 48.0, "sell": 108, "best_season": 1, "gold_id": "gold_watermelon", "color": Color(0.18, 0.52, 0.22)}
}

const ITEMS: Dictionary = {
	# Regular crops
	"bokchoy": {"name": "嫩青菜", "sell": 26, "cat": "crop"},
	"scallion": {"name": "香葱", "sell": 30, "cat": "crop"},
	"eggplant": {"name": "紫茄子", "sell": 48, "cat": "crop"},
	"cabbage": {"name": "大白菜", "sell": 58, "cat": "crop"},
	"tomato": {"name": "红番茄", "sell": 70, "cat": "crop"},
	"watermelon": {"name": "冰糖西瓜", "sell": 108, "cat": "crop"},
	# Golden Giant Crop Mutations!
	"gold_bokchoy": {"name": "★金芽玉心青菜", "sell": 95, "cat": "gold_crop"},
	"gold_scallion": {"name": "★翡翠巨香葱", "sell": 105, "cat": "gold_crop"},
	"gold_eggplant": {"name": "★紫玉龙纹长茄", "sell": 165, "cat": "gold_crop"},
	"gold_cabbage": {"name": "★琉璃玉心白菜", "sell": 195, "cat": "gold_crop"},
	"gold_tomato": {"name": "★金星沙瓤大番茄", "sell": 235, "cat": "gold_crop"},
	"gold_watermelon": {"name": "★黄金冰糖瓜王", "sell": 340, "cat": "gold_crop"},
	# Pond catches & Legendary Fish Kings!
	"carp": {"name": "活鲫鱼", "sell": 42, "cat": "fish"},
	"shrimp": {"name": "鲜河虾", "sell": 36, "cat": "fish"},
	"crayfish": {"name": "红壳小龙虾", "sell": 64, "cat": "fish"},
	"koi": {"name": "荷塘锦鲤", "sell": 125, "cat": "fish"},
	"lotus": {"name": "鲜莲蓬", "sell": 48, "cat": "fish"},
	"fish_gold_koi": {"name": "★鎏金御锦鲤（鱼王）", "sell": 280, "cat": "fish_king"},
	"fish_moon_crab": {"name": "★清秋大闸蟹王", "sell": 235, "cat": "fish_king"},
	"fish_jade_turtle": {"name": "★荷韵碧玉灵龟", "sell": 340, "cat": "fish_king"},
	# Farm eggs & sun-dried goods
	"egg": {"name": "土鸡蛋", "sell": 32, "cat": "farm"},
	"duck_egg": {"name": "青壳鸭蛋", "sell": 40, "cat": "farm"},
	"dried_fish": {"name": "咸香腊鱼干", "sell": 98, "cat": "farm"},
	"preserved_greens": {"name": "农家梅干菜", "sell": 120, "cat": "farm"},
	# Home-cooked dishes
	"chilled_watermelon": {"name": "冰镇西瓜凉茶", "sell": 172, "cat": "dish"},
	"scallion_pancake": {"name": "鲜葱土鸡蛋饼", "sell": 108, "cat": "dish"},
	"braised_eggplant": {"name": "油焖紫茄子", "sell": 122, "cat": "dish"},
	"carp_soup": {"name": "奶白鲫鱼汤", "sell": 148, "cat": "dish"},
	"garlic_crayfish": {"name": "蒜蓉小龙虾", "sell": 205, "cat": "dish"},
	# Jiangnan Dig-Spot Relics & Treasures!
	"relic_coin": {"name": "古董乾隆通宝", "sell": 115, "cat": "relic"},
	"relic_shard": {"name": "宋窑青瓷莲花片", "sell": 145, "cat": "relic"},
	"relic_fossil": {"name": "河滩螺贝古化石", "sell": 135, "cat": "relic"},
	"relic_bell": {"name": "古拱桥铜风铃", "sell": 170, "cat": "relic"},
	"relic_jade": {"name": "温润羊脂小玉佩", "sell": 245, "cat": "relic"},
	"relic_hairpin": {"name": "外婆的银杏银簪", "sell": 290, "cat": "relic"}
}

const DISH_RECIPES: Array[Dictionary] = [
	{"id": "chilled_watermelon", "name": "冰镇西瓜凉茶", "ing": {"watermelon": 1, "lotus": 1}, "energy": 35},
	{"id": "scallion_pancake", "name": "鲜葱土鸡蛋饼", "ing": {"scallion": 1, "egg": 1}, "energy": 30},
	{"id": "braised_eggplant", "name": "油焖紫茄子", "ing": {"eggplant": 1, "scallion": 1}, "energy": 32},
	{"id": "carp_soup", "name": "奶白鲫鱼汤", "ing": {"carp": 1, "bokchoy": 1}, "energy": 40},
	{"id": "garlic_crayfish", "name": "蒜蓉小龙虾", "ing": {"crayfish": 1, "scallion": 1}, "energy": 45}
]

# Courtyard 3D Decorations & Practical Upgrades
const DECOR_CATALOG: Array[Dictionary] = [
	{"id": "cat_bed", "name": "小白编织猫窝", "cost": 120, "desc": "石桌旁添置软垫竹编猫窝与鱼干碗，撸猫亲密度翻倍、巡村带回更稀罕的礼盒"},
	{"id": "wind_chime", "name": "青花竹亭风铃", "cost": 150, "desc": "荷塘岸边立起弯竹青花风铃架，夏风吹过红签轻摇、轻摇可回体力"},
	{"id": "lantern_arch", "name": "院门暖光灯笼架", "cost": 180, "desc": "竹扎院门垂挂三盏暖纸灯笼，傍晚与夏夜点亮整座青石小院"},
	{"id": "koi_school", "name": "五尾游动荷塘锦鲤", "cost": 220, "desc": "放养 5 尾三色 3D 锦鲤在荷塘游弋，钓起锦鲤与传说鱼王的概率大幅提升"},
	{"id": "bamboo_fountain", "name": "山泉竹筒自动引水", "cost": 240, "desc": "菜畦旁添置竹筒山泉添水器，自动保持已开垦菜畦湿润、双倍速成长"},
	{"id": "grape_trellis", "name": "盛夏青紫葡萄凉棚", "cost": 260, "desc": "石凳上方搭起结满青紫葡萄串的藤蔓凉棚，石桌/长凳休憩额外恢复 +15 体力"},
	{"id": "wooden_swing", "name": "老樟树下藤木秋千", "cost": 280, "desc": "古樟树荫下架起麻绳木秋千，轻点即可坐上荡秋千听蝉并恢复体力"},
	{"id": "golden_harvest", "name": "丰年农肥秘方", "cost": 300, "desc": "菜畦肥力升级，每次采摘固定收获 3 份蔬菜，且金色巨型作物变异率大增"}
]

const OUTFIT_CATALOG: Array[Dictionary] = [
	{"id": "classic_denim", "name": "浅蓝背带裤", "cost": 0, "desc": "经典白衬衫配水洗牛仔背带裤与珊瑚红草帽带", "shirt": Color(0.94, 0.92, 0.86), "pants": Color(0.44, 0.62, 0.74), "ribbon": Color(0.84, 0.44, 0.38), "shoe": Color(0.58, 0.42, 0.28)},
	{"id": "mint_summer", "name": "青梅薄荷夏装", "cost": 90, "desc": "清爽薄荷绿背带装搭配柠檬黄帽带，盛夏最解暑", "shirt": Color(0.96, 0.95, 0.90), "pants": Color(0.42, 0.72, 0.58), "ribbon": Color(0.94, 0.78, 0.26), "shoe": Color(0.62, 0.48, 0.34)},
	{"id": "peach_blossom", "name": "水蜜桃甜夏装", "cost": 110, "desc": "暖桃珊瑚色背带配浅粉衬衫，元气满满的田园风", "shirt": Color(0.97, 0.91, 0.88), "pants": Color(0.86, 0.52, 0.48), "ribbon": Color(0.86, 0.28, 0.34), "shoe": Color(0.56, 0.38, 0.26)},
	{"id": "indigo_linen", "name": "江南蓝染布衣", "cost": 140, "desc": "水乡传统靛蓝扎染工装裤配暖杏色麻布帽带", "shirt": Color(0.90, 0.88, 0.80), "pants": Color(0.24, 0.36, 0.54), "ribbon": Color(0.84, 0.62, 0.24), "shoe": Color(0.38, 0.28, 0.20)},
	{"id": "sunflower_yellow", "name": "向日葵暖阳装", "cost": 160, "desc": "蜜糖向日葵黄背带配松针绿帽带，与午后阳光融为一体", "shirt": Color(0.97, 0.95, 0.86), "pants": Color(0.88, 0.68, 0.26), "ribbon": Color(0.24, 0.56, 0.32), "shoe": Color(0.52, 0.36, 0.22)}
]

# ==========================================================
# v7.0 STARDEW-STYLE 5-HEART VILLAGER PROFILES & MULTI-STAGE STORIES!
# ==========================================================
const VILLAGER_PROFILES: Dictionary = {
	"grandma_wang": {
		"name": "隔壁王奶奶", "role": "外婆的半世闺蜜", "portrait": "npc_grandma.png",
		"loved": ["bokchoy", "carp_soup", "scallion_pancake", "preserved_greens", "gold_bokchoy", "gold_cabbage", "relic_hairpin"],
		"liked": ["cabbage", "egg", "duck_egg", "scallion", "carp"],
		"fav_hint": "嫩青菜、奶白鲫鱼汤、鸡蛋饼、梅干菜、外婆银簪",
		"perks": {
			2: "灶台秘方：所有私房热菜售卖价永久 +25%",
			3: "旧院记忆：每天村口多刷新 1 处发光挖宝土堆",
			5: "传家祝福：获赠外婆手记与 +260 铜钱嘉奖"
		},
		"daily_chats": [
			["囡囡呀，把院子里的荒草清一清，外婆当年种下的青石板露出来可好看了。", "菜畦里的嫩青菜春天才长得最快，夏天就该多栽点红番茄和冰糖西瓜！"],
			["今天风里都有灶台香味儿啦，你这孩子手脚比我年轻那会儿还利索。", "要是看到地上有金光闪闪的小土堆，快拿锄头刨开瞧瞧，准能挖到老物件！"],
			["听说你把荷塘边也收拾得干干净净，连白鹅都爱往你家木栈道游呢。", "累了就坐青石圆桌歇歇脚，千万别硬撑着干活呀。"]
		],
		"heart_events": {
			1: [
				"【1心故事 · 初归故里】王奶奶拉着你的手，指了指老屋屋檐下的燕子窝。",
				"“你外婆临去城里养老前，最放心不下的就是这半亩菜畦和小白猫。看你把荒草一点点除干净，老宅终于又有烟火气啦！”",
				"★ 关系升温！王奶奶塞给你 40 铜钱当作买种子的零花钱。"
			],
			2: [
				"【2心故事 · 灶台老汤秘方】王奶奶端着一小罐自酿米酒走过来，笑眯眯地看着你。",
				"“你外婆炖鲫鱼汤有个诀窍：先用猪油把鱼煎得两面金黄，再冲滚水，汤才奶白不腥！这个方子我传给你啦！”",
				"★ 永久解锁被动「灶台秘方」：你做的所有私房菜售卖价永久 +25%！"
			],
			3: [
				"【3心故事 · 老樟树下的旧事】王奶奶压低声音，眼里闪着温暖的回忆。",
				"“其实呀，当年我和你外婆总喜欢把舍不得花的老铜钱、青瓷片埋在乡道边和老树根下。你多留意地面冒金光的小土堆，兴许还能挖出她当年落下的银杏银簪呢！”",
				"★ 永久解锁被动「寻宝罗盘」：此后每天多刷 1 处发光挖宝土堆！"
			],
			5: [
				"【5心终章 · 盛夏团圆宴】晚风轻拂，王奶奶郑重地把一只包裹在蓝印花布里的红木小匣递给你。",
				"“这里面是外婆年轻时画的《小院四季图》和她攒下的私房钱。囡囡，这座院子现在比记忆里最热闹的夏天还要温暖。你真正把家守住了！”",
				"★ 达成王奶奶满心羁绊！获得 +260 铜钱并收录终章记忆！"
			]
		}
	},
	"postman_ming": {
		"name": "邮递员阿明", "role": "十里乡道信使", "portrait": "npc_postman.png",
		"loved": ["watermelon", "chilled_watermelon", "garlic_crayfish", "gold_watermelon", "fish_moon_crab", "relic_coin"],
		"liked": ["tomato", "crayfish", "shrimp", "dried_fish", "scallion_pancake"],
		"fav_hint": "冰糖西瓜、西瓜凉茶、蒜蓉小龙虾、大闸蟹王、老铜钱",
		"perks": {
			2: "加急乡邮：每日乡邻点单铜钱报酬永久 +20%",
			3: "上游潮信：每天荷塘岸边多漂来 1 只神秘漂流瓶",
			5: "风物特稿：获赠盛夏纪念邮册与 +260 铜钱嘉奖"
		},
		"daily_chats": [
			["早啊！今天跑完十里稻田乡道，一眼就瞧见你家院子越来越气派啦！", "别忘了常看看院里的告示栏，大家每天都有新点单，给的铜钱可大方呢。"],
			["夏天骑车最解暑的就是啃一口你种的冰糖西瓜！要是能种出传说中的黄金瓜王，整个镇子都要轰动！"],
			["荷塘上游那个老码头，常有游人顺水放玻璃漂流瓶，顺着水波经常卡在你家木栈道旁，记得去捡！"]
		],
		"heart_events": {
			1: [
				"【1心故事 · 辞职回乡的邮差】阿明停下绿色邮车，擦了擦额头的汗。",
				"“其实两年前我也在大城市格子间加班到半夜。后来辞职回镇上当邮递员，每天闻着稻花香送信，反而觉得每一天都是自己的！”",
				"★ 关系升温！阿明送你 40 铜钱，约定以后天天来串门。"
			],
			2: [
				"【2心故事 · 乡邻好口碑】阿明掏出一叠盖满邮戳的明信片，开心地挥了挥。",
				"“我跑遍附近七个村子，逢人就夸你小院种的菜甜、鱼肥！现在大伙儿都抢着在你告示栏下单，愿意出更高的价钱呢！”",
				"★ 永久解锁被动「加急乡邮」：此后每日乡邻点单报酬永久 +20%！"
			],
			3: [
				"【3心故事 · 漂流瓶的约定】阿明望向碧绿的荷塘，笑着指了指上游石桥。",
				"“我跟镇上的小朋友和过路旅人说好啦，以后他们写的愿望漂流瓶都顺着石桥溪流放下来，漂到你家荷塘岸边，你就能多拆几封远方来信啦！”",
				"★ 永久解锁被动「上游潮信」：此后每天荷塘多刷 1 只神秘漂流瓶！"
			],
			5: [
				"【5心终章 · 风过稻田的信】阿明递来一份印着你小院素描的县城风物特刊。",
				"“你看，头版写着《老樟树下的江南盛夏》！以前我觉得回乡是逃避，认识你之后才明白，亲手把日子过热乎，才是最了不起的本事！”",
				"★ 达成阿明满心羁绊！获得 +260 铜钱并收录终章记忆！"
			]
		}
	},
	"painter_lin": {
		"name": "写生画家林川", "role": "寻夏水粉旅人", "portrait": "npc_painter.png",
		"loved": ["tomato", "lotus", "carp", "braised_eggplant", "koi", "fish_gold_koi", "fish_jade_turtle", "relic_shard", "relic_jade"],
		"liked": ["eggplant", "shrimp", "duck_egg", "relic_bell", "relic_fossil"],
		"fav_hint": "红番茄、鲜莲蓬、油焖茄子、锦鲤/鱼王、宋瓷/玉佩",
		"perks": {
			2: "荷塘观鱼：垂钓绿条永久加宽，钓起鱼王更轻松",
			3: "古物鉴赏：所有挖宝古物与珍品售卖价永久 +35%",
			5: "盛夏画卷：获赠《盛夏小院图》手账珍藏与 +260 铜钱"
		},
		"daily_chats": [
			["光线穿过老樟树叶洒在青石圆桌上，每一帧都是绝佳的水粉色彩。你亲手翻土栽花的样子，我也偷偷画进速写本啦。"],
			["荷塘深水处藏着三种罕见的传说鱼王：晴天泛舟常见鎏金御锦鲤，傍晚和秋天出大闸蟹王，下雨天说不定还能遇见碧玉灵龟！"],
			["我在江南各处写生，也帮博物馆修过古陶瓷。你在土里挖到的老瓷片、铜铃和玉佩，在我眼里全是无价的江南旧梦。"]
		],
		"heart_events": {
			1: [
				"【1心故事 · 寻找心中的颜色】林川合上画夹，微微颔首。",
				"“在画室里画了十年商业插画，差点忘了真正的阳光是什么味道。直到误打误撞走进你这座荷塘老院，笔尖才重新有了温度。”",
				"★ 关系升温！林川赠你 40 铜钱作为写生借景谢礼。"
			],
			2: [
				"【2心故事 · 荷塘写生簿】林川翻开几页细致入微的水波鱼影速写递给你看。",
				"“我蹲在荷塘边画了整整一周，把鲫鱼、小龙虾和锦鲤换气摆尾的规律全记下来了！照着这个节奏拉竿，大鱼再也不容易脱钩啦！”",
				"★ 永久解锁被动「荷塘观鱼」：垂钓拉竿捕获绿条永久加宽！"
			],
			3: [
				"【3心故事 · 古物鉴赏家】林川拿放大镜细细端详着一块青瓷残片，眼里放光。",
				"“这片荷塘古村已有数百年历史，土里埋着不少宋明旧物。我帮你写鉴赏签条，镇上古玩铺子愿意多出三成半的高价收购！”",
				"★ 永久解锁被动「古物鉴赏」：所有挖宝古物售卖价永久 +35%！"
			],
			5: [
				"【5心终章 · 画入盛夏】林川将一幅刚刚装裱好的《江南盛夏小院图》郑重交到你手中。",
				"“画里有青石桌、老樟树、摇橹舟、打盹的小白，还有在菜畦间微笑的你。谢谢你给了我这辈子最治愈的一个夏天，我决定留在村里长住啦！”",
				"★ 达成林川满心羁绊！获得 +260 铜钱并收录终章记忆！"
			]
		}
	}
}

# ==========================================================
# v7.0 DRIFTING LOTUS POND BOTTLE MINI-STORIES!
# ==========================================================
const BOTTLE_STORIES: Array[Dictionary] = [
	{
		"id": "bottle_youth", "title": "泛黄的旧信纸 · 1986年夏",
		"body": "「致未来的住客：那年我十六岁，和邻家阿妹在石桥边啃完半个冰糖西瓜，把愿望塞进玻璃瓶顺水漂去。如果你捡到了它，愿你的小院永远风轻日暖，所种皆有所获。」",
		"coins": 65, "item": ""
	},
	{
		"id": "bottle_lantern", "title": "上游孩童的夏夜纸船信",
		"body": "「大哥哥/大姐姐你好！奶奶说把亮晶晶的弹珠和愿望封进瓶子，就能漂到长满荷花的仙境院子。希望今天晚上你那里的萤火虫也像星星一样多！」",
		"coins": 55, "item": "relic_bell"
	},
	{
		"id": "bottle_recipe", "title": "老渔翁的秘传钓谱残页",
		"body": "「荷塘东岸深水芦苇旁，晴日午后常现鎏金御锦鲤，暮色与深秋多出大闸蟹王，唯逢细雨蒙蒙时，方有碧玉灵龟浮水听雨。记之，赠有缘人。」",
		"coins": 85, "item": "lotus"
	},
	{
		"id": "bottle_youth", "title": "城里旅人的明信片漂流瓶",
		"body": "「上周末骑单车路过石桥，闻到一座白墙黛瓦的小院飘来阵阵蒜蓉小龙虾香气，馋得走不动道！留点小小茶资在瓶里，下次一定要来讨一杯冰西瓜凉茶！」",
		"coins": 95, "item": ""
	},
	{
		"id": "bottle_lantern", "title": "水乡绣娘的青丝小札",
		"body": "「梅雨停歇，莲蓬初结。顺水放下一只玻璃瓶与一枚旧铜钱，愿拾瓶之人四时平安、菜畦丰登、猫肥家润。」",
		"coins": 50, "item": "relic_coin"
	},
	{
		"id": "bottle_recipe", "title": "外婆年轻时的字条",
		"body": "「今日和小王在樟树下埋了两枚青瓷片与一支银簪，约好老了再一起挖出来笑。院子虽旧，但只要肯花心思除草浇水，泥土从来不会辜负人。」",
		"coins": 110, "item": "relic_shard"
	}
]

# ==========================================================
# v7.0 EXPANDED 48-ENTRY ILLUSTRATED JOURNAL / COMPENDIUM!
# ==========================================================
const JOURNAL_CATALOG: Array[Dictionary] = [
	# 时令蔬菜 (6)
	{"id": "bokchoy", "cat": "时令蔬菜", "name": "嫩青菜", "note": "春季最旺！白玉菜茎配翠绿勺叶，清炒或炖鲫鱼汤皆是一绝。"},
	{"id": "scallion", "cat": "时令蔬菜", "name": "香葱", "note": "春季应季！刚拔出还沾着泥土香，摊鸡蛋饼与油焖茄子的灵魂。"},
	{"id": "eggplant", "cat": "时令蔬菜", "name": "紫茄子", "note": "秋季丰产！油亮深紫的江南长茄，配蒜蓉砂锅油焖最下饭。"},
	{"id": "cabbage", "cat": "时令蔬菜", "name": "大白菜", "note": "秋季应季！层层包心脆甜多汁，晒上竹架还能制成喷香梅干菜。"},
	{"id": "tomato", "cat": "时令蔬菜", "name": "红番茄", "note": "盛夏应季！爬满竹三脚架的沙瓤红番茄，午后现摘酸甜爆汁。"},
	{"id": "watermelon", "cat": "时令蔬菜", "name": "冰糖西瓜", "note": "盛夏王牌！翠绿花纹滚圆大瓜，切开沙瓤黑籽冰镇最解暑。"},
	# 金星巨型作物 (6)
	{"id": "gold_bokchoy", "cat": "金星巨型奇珍", "name": "★金芽玉心青菜", "note": "菜畦金光变异结出的巨型玉心青菜，清甜如蜜，王奶奶最爱！"},
	{"id": "gold_scallion", "cat": "金星巨型奇珍", "name": "★翡翠巨香葱", "note": "亭亭玉立的变异金星香葱，一株便能飘香整座小院。"},
	{"id": "gold_eggplant", "cat": "金星巨型奇珍", "name": "★紫玉龙纹长茄", "note": "秋日沃土孕育出的紫玉茄王，光泽如釉，乡市高价抢购。"},
	{"id": "gold_cabbage", "cat": "金星巨型奇珍", "name": "★琉璃玉心白菜", "note": "重达十斤的巨型金星白菜，菜心如玉雕般剔透脆甜。"},
	{"id": "gold_tomato", "cat": "金星巨型奇珍", "name": "★金星沙瓤大番茄", "note": "盛夏阳光催熟的巨无霸红番茄，汁水丰盈、甜度爆表。"},
	{"id": "gold_watermelon", "cat": "金星巨型奇珍", "name": "★黄金冰糖瓜王", "note": "盛夏小院至宝！巨型金纹瓜王，卖价极高也是阿明最梦寐以求的礼。"},
	# 荷塘鲜产与鱼王 (8)
	{"id": "carp", "cat": "荷塘鲜产与鱼王", "name": "活鲫鱼", "note": "荷塘水草间肥美的野生鲫鱼，炖出的鱼汤乳白鲜香。"},
	{"id": "shrimp", "cat": "荷塘鲜产与鱼王", "name": "鲜河虾", "note": "晶莹剔透的活水青虾，木栈道边常能一竿钓起。"},
	{"id": "crayfish", "cat": "荷塘鲜产与鱼王", "name": "红壳小龙虾", "note": "盛夏夜宵顶流！配满满金黄蒜蓉与紫苏香菜绝配。"},
	{"id": "koi", "cat": "荷塘鲜产与鱼王", "name": "荷塘锦鲤", "note": "划船到荷塘深处方能邂逅的吉鱼，鳞光如霞。"},
	{"id": "lotus", "cat": "荷塘鲜产与鱼王", "name": "鲜莲蓬", "note": "现剥嫩莲子清甜微苦，泡入冰镇凉茶清心降火。"},
	{"id": "fish_gold_koi", "cat": "荷塘鲜产与鱼王", "name": "★鎏金御锦鲤（鱼王）", "note": "传说级荷塘鱼王！晴日划船深水区偶现，通体鎏金流光溢彩。"},
	{"id": "fish_moon_crab", "cat": "荷塘鲜产与鱼王", "name": "★清秋大闸蟹王", "note": "黄昏、夏夜或秋日荷塘出没的膏满黄肥蟹王，乡市重金难求。"},
	{"id": "fish_jade_turtle", "cat": "荷塘鲜产与鱼王", "name": "★荷韵碧玉灵龟", "note": "雨天或深水荷影中极罕见的祥瑞碧玉灵龟，令画家林川惊叹不已。"},
	# 江南古物挖宝 (6)
	{"id": "relic_coin", "cat": "江南古物挖宝", "name": "古董乾隆通宝", "note": "从发光小土堆刨出的黄铜方孔古钱，铜绿温润，叮当作响。"},
	{"id": "relic_shard", "cat": "江南古物挖宝", "name": "宋窑青瓷莲花片", "note": "影青釉色温润如玉的残瓷片，隐约可见刻花莲瓣纹饰。"},
	{"id": "relic_fossil", "cat": "江南古物挖宝", "name": "河滩螺贝古化石", "note": "荷塘岸边老泥层中藏着的精美螺贝印痕，见证水乡沧桑。"},
	{"id": "relic_bell", "cat": "江南古物挖宝", "name": "古拱桥铜风铃", "note": "不知何年落入泥中的小铜铃，拭去泥土仍能摇出清越古音。"},
	{"id": "relic_jade", "cat": "江南古物挖宝", "name": "温润羊脂小玉佩", "note": "罕见珍宝！雕着祥云纹的暖白玉佩，林川鉴赏后身价倍增。"},
	{"id": "relic_hairpin", "cat": "江南古物挖宝", "name": "外婆的银杏银簪", "note": "埋在老院深处的传家旧物，带着外婆年轻时的盛夏记忆。"},
	# 荷塘漂流瓶奇遇 (3)
	{"id": "bottle_youth", "cat": "漂流瓶奇遇", "name": "旧时光漂流信", "note": "从荷塘水波间捞起的泛黄玻璃瓶，封存着江南旧夏的温柔寄语。"},
	{"id": "bottle_lantern", "cat": "漂流瓶奇遇", "name": "水乡许愿漂流瓶", "note": "顺着上游石桥漂来的祝愿瓶，装着远方孩童与旅人的祝福。"},
	{"id": "bottle_recipe", "cat": "漂流瓶奇遇", "name": "荷塘秘闻残页瓶", "note": "记录着传说鱼王出没规律与老宅往事的珍贵漂流信札。"},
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
	{"id": "season_spring", "cat": "四季与庭院风物", "name": "春·青芽樱雨", "note": "暖风拂过青石院落，落樱如雪，青菜与香葱长势最旺。"},
	{"id": "season_summer", "cat": "四季与庭院风物", "name": "夏·蝉鸣荷风", "note": "老樟树荫蝉声阵阵，红番茄与冰糖西瓜最易结出金星瓜王。"},
	{"id": "season_autumn", "cat": "四季与庭院风物", "name": "秋·稻浪枫红", "note": "乡道稻穗金黄，红枫飘落，大白菜与紫茄子迎来丰收季。"},
	{"id": "season_winter", "cat": "四季与庭院风物", "name": "冬·暖灶初雪", "note": "细雪覆黛瓦，土灶红炭暖人心，冬日挖宝与钓稀鱼更有惊喜。"},
	{"id": "decor_cat_bed", "cat": "四季与庭院风物", "name": "小白编织猫窝", "note": "小白终于有了自己的暖软竹窝和专属鱼干青花碗。"},
	{"id": "decor_wind_chime", "cat": "四季与庭院风物", "name": "青花竹亭风铃", "note": "微风穿过柳荫，瓷铃轻碰发出夏日的清越音符。"},
	{"id": "decor_lantern_arch", "cat": "四季与庭院风物", "name": "院门暖光灯笼架", "note": "夜幕降临，三盏纸灯笼为晚归的人点亮温暖门廊。"},
	{"id": "decor_koi_school", "cat": "四季与庭院风物", "name": "荷塘锦鲤群", "note": "五尾三色锦鲤穿梭莲叶之间，水面泛起粼粼金波。"},
	{"id": "decor_grape_trellis", "cat": "四季与庭院风物", "name": "盛夏葡萄凉棚", "note": "青紫葡萄垂满竹架，坐在石凳下乘凉听风最惬意。"},
	{"id": "decor_wooden_swing", "cat": "四季与庭院风物", "name": "古樟藤木秋千", "note": "童年最爱的老树秋千，轻轻一荡便把烦恼甩在风里。"}
]

const ORDER_POOL: Array[Dictionary] = [
	{"npc": "隔壁王奶奶", "npc_id": "grandma_wang", "quote": "中午煮面缺把刚摘的嫩青菜，能匀我 2 份吗？", "item": "bokchoy", "count": 2, "coins": 85, "aff": 6},
	{"npc": "隔壁王奶奶", "npc_id": "grandma_wang", "quote": "想蒸扣肉，帮奶奶带 1 份新鲜大白菜吧！", "item": "cabbage", "count": 1, "coins": 98, "aff": 6},
	{"npc": "隔壁王奶奶", "npc_id": "grandma_wang", "quote": "家里刚添了新米，想尝尝你土灶熬的【奶白鲫鱼汤】！", "item": "carp_soup", "count": 1, "coins": 245, "aff": 10},
	{"npc": "隔壁王奶奶", "npc_id": "grandma_wang", "quote": "小孙子放暑假回来，最馋你做的【鲜葱土鸡蛋饼】啦！", "item": "scallion_pancake", "count": 1, "coins": 190, "aff": 8},
	{"npc": "邮递员阿明", "npc_id": "postman_ming", "quote": "跑了一上午乡道口干舌燥，来 1 个【冰糖西瓜】解解渴！", "item": "watermelon", "count": 1, "coins": 170, "aff": 6},
	{"npc": "邮递员阿明", "npc_id": "postman_ming", "quote": "今天送信路过闻到你院里飘香，能订 1 份【冰镇西瓜凉茶】吗？", "item": "chilled_watermelon", "count": 1, "coins": 280, "aff": 10},
	{"npc": "邮递员阿明", "npc_id": "postman_ming", "quote": "站里晚饭聚餐，听说你的【蒜蓉小龙虾】全村一绝！", "item": "garlic_crayfish", "count": 1, "coins": 325, "aff": 12},
	{"npc": "写生画家林川", "npc_id": "painter_lin", "quote": "画静物需要鲜亮色泽，能卖我 2 枚刚捡的【土鸡蛋】吗？", "item": "egg", "count": 2, "coins": 105, "aff": 6},
	{"npc": "写生画家林川", "npc_id": "painter_lin", "quote": "想照着红彤彤的【红番茄】调水粉颜料，匀我 2 个吧！", "item": "tomato", "count": 2, "coins": 200, "aff": 8},
	{"npc": "写生画家林川", "npc_id": "painter_lin", "quote": "画完荷塘夕阳肚子饿啦，来份热乎的【油焖紫茄子】！", "item": "braised_eggplant", "count": 1, "coins": 215, "aff": 10},
	{"npc": "写生画家林川", "npc_id": "painter_lin", "quote": "荷塘里的【鲜莲蓬】清香扑鼻，能带 1 份给我泡茶写生吗？", "item": "lotus", "count": 1, "coins": 98, "aff": 6},
	{"npc": "小白猫心愿", "npc_id": "cat_white", "quote": "喵呜~ 小白眼巴巴盯着你的竹架，想吃 1 条【咸香腊鱼干】！", "item": "dried_fish", "count": 1, "coins": 160, "aff": 14},
	{"npc": "小白猫心愿", "npc_id": "cat_white", "quote": "喵~ 小白踩着小碎步蹭你，想要 1 条刚钓起的【活鲫鱼】！", "item": "carp", "count": 1, "coins": 95, "aff": 10}
]

# Fixed scenic coordinates for 10 initial overgrown courtyard debris spots (weeds, mossy pebbles, fallen twigs)
const DEBRIS_SPOTS: Array[Dictionary] = [
	{"pos": Vector3(-2.6, 0.0, 2.2),  "kind": "weed",  "label": "院角野草丛"},
	{"pos": Vector3( 1.9, 0.0, 2.8),  "kind": "twig",  "label": "散落干枯樟枝"},
	{"pos": Vector3(-1.4, 0.0, 6.9),  "kind": "weed",  "label": "石缝青苔杂草"},
	{"pos": Vector3( 2.8, 0.0, 6.2),  "kind": "stone", "label": "滚落青苔乱石"},
	{"pos": Vector3( 5.2, 0.0, 0.2),  "kind": "weed",  "label": "栈道口荒草"},
	{"pos": Vector3(-4.2, 0.0, -1.8), "kind": "twig",  "label": "老树下落叶枯枝"},
	{"pos": Vector3(-3.3, 0.0, 8.6),  "kind": "weed",  "label": "菜园边狗尾草"},
	{"pos": Vector3( 0.4, 0.0, -2.1), "kind": "stone", "label": "廊前风化碎石"},
	{"pos": Vector3(-6.8, 0.0, -0.5), "kind": "weed",  "label": "晒架旁高蓬草"},
	{"pos": Vector3( 3.6, 0.0, 4.9),  "kind": "twig",  "label": "石凳边枯藤落叶"}
]

# Pool of scenic locations for daily glowing Dig Spots (Stardew-style artifact spots!)
const DIG_SPOT_POOL: Array[Vector3] = [
	Vector3(-4.8, 0.0, -4.1),
	Vector3(-9.8, 0.0, 2.4),
	Vector3(-12.4, 0.0, -1.2),
	Vector3(-10.5, 0.0, 9.8),
	Vector3( 3.4, 0.0, 8.6),
	Vector3( 5.8, 0.0, 4.6),
	Vector3(-2.1, 0.0, 14.2),
	Vector3(-7.4, 0.0, -11.5),
	Vector3( 6.4, 0.0, -5.8),
	Vector3(-13.8, 0.0, -8.4)
]

# Pool of reachable waterside locations for drifting glass Message Bottles!
const BOTTLE_SPOT_POOL: Array[Vector3] = [
	Vector3(8.5, -0.22, -1.5),
	Vector3(8.8, -0.22, 2.4),
	Vector3(7.9, -0.22, 5.4),
	Vector3(9.4, -0.22, -4.8),
	Vector3(8.2, -0.22, 8.2)
]

# ==========================================================
# LIVE GAME STATE (Fresh Day-1 Overgrown Courtyard Progression!)
# ==========================================================
var coins: int = 65
var stamina: float = 100.0
var max_stamina: float = 100.0
var day_count: int = 1
var season_idx: int = 1 # Start in Summer (夏·蝉鸣)
var time_hours: float = 8.6 # Fresh sunlit morning on Day 1!
var time_paused: bool = false
var weather: String = "sunny"
var active_tool: int = ToolType.HAND
var selected_seed: String = "bokchoy"
var cat_affection: int = 8
var story_chapter: int = 1
var completed_quests: Array = []

var seen_intro_letter: bool = false
var chapter_idx: int = 0 # 0..5 main chapters, 6=free-play master!
var chapter_claimed: Array = []

# Lifetime Stardew stats (for chapter goals & progression!)
var total_debris_cleared: int = 0
var total_plots_cleared: int = 0
var total_crops_harvested: int = 0
var total_golden_harvested: int = 0
var total_fish_caught: int = 0
var total_treasures_dug: int = 0
var total_bottles_found: int = 0
var total_dishes_cooked: int = 0
var total_gifts_given: int = 0
var total_cat_gifts: int = 0

# Today's counters (shown on the Nightly Summary Card!)
var today_stats: Dictionary = {
	"coins_earned": 0, "debris": 0, "harvested": 0,
	"fish": 0, "dug": 0, "bottles": 0, "gifts": 0
}

# Villager 5-heart friendship (0..100 points, 20 pts = 1 heart)
var npc_points: Dictionary = {"grandma_wang": 0, "postman_ming": 0, "painter_lin": 0}
var npc_talked_today: Dictionary = {}
var npc_gifted_today: Dictionary = {}
var npc_seen_events: Dictionary = {"grandma_wang": [], "postman_ming": [], "painter_lin": []}

# Overgrown courtyard debris (10 spots), daily dig spots, daily drift bottles, cat expedition gift!
var yard_debris_cleared: Array = [] # Array of cleared indices
var dig_spots: Array = [] # [{id, pos_x, pos_z, dug}]
var drift_bottles: Array = [] # [{id, pos_x, pos_z, story_idx, picked}]
var cat_gift_ready: bool = false
var cat_pet_count_today: int = 0

var owned_decor: Array = []
var owned_outfits: Array = ["classic_denim"]
var active_outfit: String = "classic_denim"
var daily_orders: Array = []
var daily_bonus_claimed: bool = false
var orders_completed_total: int = 0
var discovered: Dictionary = {}
var claimed_milestones: Array = []

var inventory: Dictionary = {
	"bokchoy": 1
}

var table_dishes: Array = []
var drying_slots: Array = [
	{"item": "", "output": "", "progress": 0.0},
	{"item": "", "output": "", "progress": 0.0},
	{"item": "", "output": "", "progress": 0.0}
]

# Day-1 starts with 1 sprouting plot, 1 tilled plot, and 6 weed-covered plots to reclaim!
var plot_states: Array = [
	{"tilled": true,  "crop": "bokchoy", "progress": 0.72, "watered": false, "weedy": false, "golden": false},
	{"tilled": true,  "crop": "",        "progress": 0.0,  "watered": false, "weedy": false, "golden": false},
	{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false},
	{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false},
	{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false},
	{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false},
	{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false},
	{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false}
]

func _ready() -> void:
	load_game()
	_ensure_plot_fields()
	_seed_initial_discoveries()
	if daily_orders.is_empty():
		refresh_daily_orders(false)
	if dig_spots.is_empty():
		spawn_daily_world_events(false)

	var ph := OS.get_environment("PREVIEW_HOUR")
	if ph != "":
		time_hours = float(ph)
	var ps := OS.get_environment("PREVIEW_SEASON")
	if ps != "":
		season_idx = int(ps) % 4

	var pfresh := OS.get_environment("PREVIEW_FRESH")
	var pdec := OS.get_environment("PREVIEW_DECOR")
	if pfresh == "1":
		# Showcase authentic Day-1 overgrown courtyard with weeds, dig spots & drifting bottles!
		reset_fresh_state_in_memory()
		time_hours = 14.2 if ph == "" else float(ph)
		seen_intro_letter = (OS.get_environment("PREVIEW_LETTER") != "1")
	elif pdec == "all":
		seen_intro_letter = true
		for d in DECOR_CATALOG:
			var did := String(d["id"])
			if not owned_decor.has(did):
				owned_decor.append(did)
		for i in range(DEBRIS_SPOTS.size()):
			if not yard_debris_cleared.has(i):
				yard_debris_cleared.append(i)
		table_dishes = ["chilled_watermelon", "carp_soup", "garlic_crayfish"]
		plot_states = [
			{"tilled": true, "crop": "bokchoy",    "progress": 1.0,  "watered": true, "weedy": false, "golden": false},
			{"tilled": true, "crop": "cabbage",    "progress": 1.0,  "watered": true, "weedy": false, "golden": false},
			{"tilled": true, "crop": "tomato",     "progress": 1.0,  "watered": true, "weedy": false, "golden": true},
			{"tilled": true, "crop": "eggplant",   "progress": 0.94, "watered": true, "weedy": false, "golden": false},
			{"tilled": true, "crop": "watermelon", "progress": 1.0,  "watered": true, "weedy": false, "golden": true},
			{"tilled": true, "crop": "scallion",   "progress": 0.88, "watered": true, "weedy": false, "golden": false},
			{"tilled": true, "crop": "bokchoy",    "progress": 0.92, "watered": true, "weedy": false, "golden": false},
			{"tilled": true, "crop": "tomato",     "progress": 0.84, "watered": true, "weedy": false, "golden": false}
		]
		cat_gift_ready = true
		npc_points = {"grandma_wang": 62, "postman_ming": 45, "painter_lin": 28}
		total_debris_cleared = 10
		total_plots_cleared = 6
		total_crops_harvested = 9
		total_treasures_dug = 3
		total_bottles_found = 2
		chapter_idx = 3

	var pout := OS.get_environment("PREVIEW_OUTFIT")
	if pout != "":
		if not owned_outfits.has(pout):
			owned_outfits.append(pout)
		active_outfit = pout

func reset_fresh_state_in_memory() -> void:
	coins = 65
	stamina = 100.0
	day_count = 1
	season_idx = 1
	time_hours = 8.6
	weather = "sunny"
	selected_seed = "bokchoy"
	cat_affection = 8
	story_chapter = 1
	completed_quests = []
	seen_intro_letter = false
	chapter_idx = 0
	chapter_claimed = []
	total_debris_cleared = 0
	total_plots_cleared = 0
	total_crops_harvested = 0
	total_golden_harvested = 0
	total_fish_caught = 0
	total_treasures_dug = 0
	total_bottles_found = 0
	total_dishes_cooked = 0
	total_gifts_given = 0
	total_cat_gifts = 0
	today_stats = {"coins_earned": 0, "debris": 0, "harvested": 0, "fish": 0, "dug": 0, "bottles": 0, "gifts": 0}
	npc_points = {"grandma_wang": 0, "postman_ming": 0, "painter_lin": 0}
	npc_talked_today = {}
	npc_gifted_today = {}
	npc_seen_events = {"grandma_wang": [], "postman_ming": [], "painter_lin": []}
	yard_debris_cleared = []
	cat_gift_ready = false
	cat_pet_count_today = 0
	owned_decor = []
	owned_outfits = ["classic_denim"]
	active_outfit = "classic_denim"
	inventory = {"bokchoy": 1}
	table_dishes = []
	drying_slots = [
		{"item": "", "output": "", "progress": 0.0},
		{"item": "", "output": "", "progress": 0.0},
		{"item": "", "output": "", "progress": 0.0}
	]
	plot_states = [
		{"tilled": true,  "crop": "bokchoy", "progress": 0.72, "watered": false, "weedy": false, "golden": false},
		{"tilled": true,  "crop": "",        "progress": 0.0,  "watered": false, "weedy": false, "golden": false},
		{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false},
		{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false},
		{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false},
		{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false},
		{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false},
		{"tilled": false, "crop": "",        "progress": 0.0,  "watered": false, "weedy": true,  "golden": false}
	]
	discovered = {}
	claimed_milestones = []
	_seed_initial_discoveries()
	refresh_daily_orders(false)
	spawn_daily_world_events(false)

func start_brand_new_game() -> void:
	reset_fresh_state_in_memory()
	save_game()
	season_changed.emit(season_idx)
	world_events_changed.emit()
	orders_changed.emit()
	journal_updated.emit()
	state_changed.emit()

func _ensure_plot_fields() -> void:
	for st in plot_states:
		if not st.has("weedy"):
			st["weedy"] = false
		if not st.has("golden"):
			st["golden"] = false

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
			advance_day(false)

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

func advance_day(emit_summary: bool = true) -> void:
	var summary := {
		"finished_day": day_count,
		"next_day": day_count + 1,
		"season_name": get_season_name(),
		"coins_earned": int(today_stats.get("coins_earned", 0)),
		"debris": int(today_stats.get("debris", 0)),
		"harvested": int(today_stats.get("harvested", 0)),
		"fish": int(today_stats.get("fish", 0)),
		"dug": int(today_stats.get("dug", 0)),
		"bottles": int(today_stats.get("bottles", 0)),
		"gifts": int(today_stats.get("gifts", 0)),
		"total_coins": coins
	}

	day_count += 1
	stamina = max_stamina
	npc_talked_today.clear()
	npc_gifted_today.clear()
	cat_pet_count_today = 0
	today_stats = {"coins_earned": 0, "debris": 0, "harvested": 0, "fish": 0, "dug": 0, "bottles": 0, "gifts": 0}

	# Little White goes on a morning village adventure and brings back a gift box every morning!
	cat_gift_ready = true

	# Natural gentle weather roll (24% refreshing rain / winter snow!)
	weather = "rain" if randf() < 0.24 else "sunny"
	summary["next_weather"] = ("飘雪" if season_idx == 3 else "细雨") if weather == "rain" else "晴朗"

	# Every 5 days gently transitions to next season
	if day_count % 5 == 1:
		set_season((season_idx + 1) % 4)
		summary["season_changed"] = get_season_name()

	# Overnight watered crops get a cozy dawn boost!
	for st in plot_states:
		if String(st["crop"]) != "" and float(st["progress"]) < 1.0:
			if bool(st["watered"]) or weather == "rain" or has_decor("bamboo_fountain"):
				st["progress"] = minf(1.0, float(st["progress"]) + 0.35)
				if float(st["progress"]) >= 1.0:
					try_roll_golden_mutation(st)
		st["watered"] = (weather == "rain" and season_idx != 3) or has_decor("bamboo_fountain")

	refresh_daily_orders(false)
	spawn_daily_world_events(false)
	save_game()
	state_changed.emit()

	if emit_summary:
		day_summary_requested.emit(summary)
	else:
		toast_requested.emit("清晨鸡鸣！第 %d 天（%s），发光土堆、荷塘漂流瓶与小白礼盒已刷新！" % [day_count, get_season_name()])

func set_season(idx: int) -> void:
	season_idx = idx % 4
	discover_entry(SEASON_IDS[season_idx], true)
	season_changed.emit(season_idx)
	state_changed.emit()

func cycle_season() -> void:
	set_season((season_idx + 1) % 4)
	toast_requested.emit("时节流转至「%s」（应季作物成长加速 + 金星变异率翻倍！）" % get_season_name())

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
		advance_day(false)
		return
	state_changed.emit()

func toggle_weather() -> void:
	weather = "rain" if weather == "sunny" else "sunny"
	if weather == "rain":
		if season_idx == 3:
			toast_requested.emit("院子里飘起了细碎冬雪，农舍暖炉最惬意")
		else:
			toast_requested.emit("飘起清爽阵雨，所有已开垦菜畦自动浇湿，雨天更易钓到碧玉灵龟！")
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

# ==========================================================
# SEASONAL FARMING & GOLDEN GIANT CROP MUTATIONS
# ==========================================================
func is_crop_in_season(crop_id: String) -> bool:
	if not CROPS.has(crop_id):
		return false
	return int(CROPS[crop_id]["best_season"]) == season_idx

func get_crop_season_label(crop_id: String) -> String:
	if not CROPS.has(crop_id):
		return ""
	var bs := int(CROPS[crop_id]["best_season"])
	return SEASON_SHORT[bs] + "季旺"

func get_crop_grow_multiplier(crop_id: String, is_wet: bool) -> float:
	var mult := 2.0 if is_wet else 1.0
	if is_crop_in_season(crop_id):
		mult *= 1.55
	elif season_idx == 3:
		mult *= 1.15 # Winter hearth protection steady growth!
	return mult

func try_roll_golden_mutation(st: Dictionary) -> bool:
	if bool(st.get("golden", false)):
		return true
	var cid := String(st.get("crop", ""))
	if cid == "":
		return false
	var chance := 0.16
	if is_crop_in_season(cid):
		chance += 0.12
	if has_decor("golden_harvest"):
		chance += 0.12
	if randf() < chance:
		st["golden"] = true
		return true
	return false

# ==========================================================
# PASSIVE PERKS FROM VILLAGER HEARTS & DECORATIONS
# ==========================================================
func get_npc_hearts(npc_id: String) -> int:
	if npc_id == "cat_white":
		return mini(5, int(cat_affection / 25))
	return mini(5, int(int(npc_points.get(npc_id, 0)) / 20))

func get_dish_price_mult() -> float:
	return 1.25 if get_npc_hearts("grandma_wang") >= 2 else 1.0

func has_treasure_compass() -> bool:
	return get_npc_hearts("grandma_wang") >= 3

func get_order_reward_mult() -> float:
	return 1.20 if get_npc_hearts("postman_ming") >= 2 else 1.0

func has_bottle_tide() -> bool:
	return get_npc_hearts("postman_ming") >= 3

func get_fishing_bar_bonus() -> float:
	return 0.08 if get_npc_hearts("painter_lin") >= 2 else 0.0

func get_relic_price_mult() -> float:
	return 1.35 if get_npc_hearts("painter_lin") >= 3 else 1.0

func get_item_sell_price(item_id: String) -> int:
	var info: Dictionary = ITEMS.get(item_id, {"sell": 20, "cat": ""})
	var base := int(info.get("sell", 20))
	var cat := String(info.get("cat", ""))
	if cat == "dish":
		base = int(round(float(base) * get_dish_price_mult()))
	elif cat == "relic":
		base = int(round(float(base) * get_relic_price_mult()))
	return base

func has_decor(decor_id: String) -> bool:
	return owned_decor.has(decor_id)

func get_harvest_yield() -> int:
	return 3 if has_decor("golden_harvest") else 2

func get_rest_stamina_bonus() -> float:
	return 15.0 if has_decor("grape_trellis") else 0.0

# ==========================================================
# COURTYARD CLEARING, GLOWING DIG SPOTS, DRIFT BOTTLES & CAT GIFTS!
# ==========================================================
func is_debris_cleared(idx: int) -> bool:
	return yard_debris_cleared.has(idx)

func get_remaining_debris_count() -> int:
	return maxi(0, DEBRIS_SPOTS.size() - yard_debris_cleared.size())

func clear_yard_debris(idx: int) -> Dictionary:
	if idx < 0 or idx >= DEBRIS_SPOTS.size() or is_debris_cleared(idx):
		return {}
	yard_debris_cleared.append(idx)
	total_debris_cleared += 1
	today_stats["debris"] = int(today_stats.get("debris", 0)) + 1

	var bonus_coins := randi_range(9, 16)
	var bonus_item := ""
	var roll := randf()
	if roll < 0.22:
		bonus_item = "relic_coin" if randf() < 0.6 else "relic_shard"
		add_item(bonus_item, 1)
	elif roll < 0.42:
		bonus_item = "bokchoy" if randf() < 0.5 else "scallion"
		add_item(bonus_item, 1)
	add_coins(bonus_coins)

	var milestone_hit := false
	if yard_debris_cleared.size() >= DEBRIS_SPOTS.size():
		milestone_hit = true
		add_coins(120)

	save_game()
	world_events_changed.emit()
	state_changed.emit()
	return {"coins": bonus_coins, "item": bonus_item, "all_cleared": milestone_hit}

func spawn_daily_world_events(emit_sig: bool = true) -> void:
	dig_spots.clear()
	var want_digs := 4 if has_treasure_compass() else 3
	var idxs: Array[int] = []
	for i in range(DIG_SPOT_POOL.size()):
		idxs.append(i)
	idxs.shuffle()
	for k in range(mini(want_digs, idxs.size())):
		var p: Vector3 = DIG_SPOT_POOL[idxs[k]]
		dig_spots.append({
			"id": "dig_%d_%d" % [day_count, k],
			"pos_x": p.x, "pos_z": p.z, "dug": false
		})

	drift_bottles.clear()
	var want_bottles := 2 if has_bottle_tide() else 1
	var bidxs: Array[int] = []
	for i in range(BOTTLE_SPOT_POOL.size()):
		bidxs.append(i)
	bidxs.shuffle()
	for k in range(mini(want_bottles, bidxs.size())):
		var bp: Vector3 = BOTTLE_SPOT_POOL[bidxs[k]]
		drift_bottles.append({
			"id": "bot_%d_%d" % [day_count, k],
			"pos_x": bp.x, "pos_z": bp.z,
			"story_idx": (day_count * 2 + k + randi() % 3) % BOTTLE_STORIES.size(),
			"picked": false
		})

	if emit_sig:
		world_events_changed.emit()

func dig_treasure_spot(spot_idx: int) -> Dictionary:
	if spot_idx < 0 or spot_idx >= dig_spots.size():
		return {}
	var sp: Dictionary = dig_spots[spot_idx]
	if bool(sp.get("dug", false)):
		return {}
	sp["dug"] = true
	total_treasures_dug += 1
	today_stats["dug"] = int(today_stats.get("dug", 0)) + 1

	var r := randf()
	if season_idx == 3:
		r = minf(0.99, r + 0.14) # Winter bonus relic rarity!
	var found_item := ""
	var found_coins := 0
	if r > 0.90:
		found_item = "relic_hairpin"
	elif r > 0.76:
		found_item = "relic_jade"
	elif r > 0.60:
		found_item = "relic_bell"
	elif r > 0.44:
		found_item = "relic_shard"
	elif r > 0.28:
		found_item = "relic_fossil"
	elif r > 0.14:
		found_item = "relic_coin"
	else:
		found_coins = randi_range(42, 78)

	if found_item != "":
		add_item(found_item, 1)
		found_coins = randi_range(12, 24)
	add_coins(found_coins)
	save_game()
	world_events_changed.emit()
	state_changed.emit()
	return {"item": found_item, "coins": found_coins}

func pickup_drift_bottle(bot_idx: int) -> Dictionary:
	if bot_idx < 0 or bot_idx >= drift_bottles.size():
		return {}
	var bt: Dictionary = drift_bottles[bot_idx]
	if bool(bt.get("picked", false)):
		return {}
	bt["picked"] = true
	total_bottles_found += 1
	today_stats["bottles"] = int(today_stats.get("bottles", 0)) + 1

	var sidx := int(bt.get("story_idx", 0)) % BOTTLE_STORIES.size()
	var st: Dictionary = BOTTLE_STORIES[sidx]
	var jid := String(st["id"])
	discover_entry(jid, false)
	var rc := int(st["coins"])
	var ri := String(st["item"])
	add_coins(rc)
	var rew_txt := "+%d 铜钱" % rc
	if ri != "":
		add_item(ri, 1)
		rew_txt += " · 获得「%s」" % get_item_name(ri)
	save_game()
	world_events_changed.emit()
	state_changed.emit()
	bottle_story_requested.emit(String(st["title"]), String(st["body"]), rew_txt)
	return {"title": String(st["title"]), "coins": rc, "item": ri}

func claim_cat_expedition_gift() -> Dictionary:
	if not cat_gift_ready:
		return {}
	cat_gift_ready = false
	total_cat_gifts += 1
	var lvl := get_npc_hearts("cat_white")
	var bed_bonus := 1 if has_decor("cat_bed") else 0
	var roll := randf() + float(lvl + bed_bonus) * 0.08
	var item_id := ""
	var c_gain := randi_range(28, 48) + lvl * 12
	if roll > 1.05:
		item_id = "relic_jade"
	elif roll > 0.85:
		item_id = "relic_bell" if randf() < 0.5 else "koi"
	elif roll > 0.62:
		item_id = "relic_coin" if randf() < 0.5 else "relic_shard"
	elif roll > 0.38:
		item_id = "watermelon" if randf() < 0.5 else "crayfish"
	else:
		item_id = "egg"
	add_item(item_id, 1)
	add_coins(c_gain)
	cat_affection += 6
	save_game()
	world_events_changed.emit()
	state_changed.emit()
	return {"item": item_id, "coins": c_gain}

# ==========================================================
# VILLAGER TALK, GIFTING & MULTI-STAGE HEART EVENTS
# ==========================================================
func talk_to_villager(npc_id: String) -> Dictionary:
	var prof: Dictionary = VILLAGER_PROFILES.get(npc_id, {})
	if prof.is_empty():
		return {}
	var first_today := not bool(npc_talked_today.get(npc_id, false))
	if first_today:
		npc_talked_today[npc_id] = true
		npc_points[npc_id] = mini(100, int(npc_points.get(npc_id, 0)) + 7)
	var ev := _pop_pending_heart_event(npc_id)
	var lines: Array = []
	var reward := 0
	if not ev.is_empty():
		lines = ev["lines"]
		reward = int(ev["reward"])
	else:
		var chats: Array = prof["daily_chats"]
		lines = chats[(day_count + int(npc_points.get(npc_id, 0))) % chats.size()]
	save_game()
	state_changed.emit()
	return {"lines": lines, "reward": reward, "is_event": not ev.is_empty(), "first_today": first_today}

func get_gift_tier(npc_id: String, item_id: String) -> String:
	var prof: Dictionary = VILLAGER_PROFILES.get(npc_id, {})
	if prof.is_empty():
		return "normal"
	if (prof["loved"] as Array).has(item_id):
		return "loved"
	if (prof["liked"] as Array).has(item_id):
		return "liked"
	return "normal"

func give_gift_to_villager(npc_id: String, item_id: String) -> Dictionary:
	var prof: Dictionary = VILLAGER_PROFILES.get(npc_id, {})
	if prof.is_empty():
		return {"ok": false, "reason": "找不到乡邻"}
	if bool(npc_gifted_today.get(npc_id, false)):
		return {"ok": false, "reason": "今天已经送过礼物啦，明天再来串门吧！"}
	if not consume_item(item_id, 1):
		return {"ok": false, "reason": "竹篮里没有这份物品"}

	npc_gifted_today[npc_id] = true
	total_gifts_given += 1
	today_stats["gifts"] = int(today_stats.get("gifts", 0)) + 1

	var tier := get_gift_tier(npc_id, item_id)
	var pts := 22 if tier == "loved" else (14 if tier == "liked" else 8)
	var old_h := get_npc_hearts(npc_id)
	npc_points[npc_id] = mini(100, int(npc_points.get(npc_id, 0)) + pts)
	var new_h := get_npc_hearts(npc_id)

	var ev := _pop_pending_heart_event(npc_id)
	var lines: Array = []
	var reward := 0
	if not ev.is_empty():
		lines = ev["lines"]
		reward = int(ev["reward"])
	elif tier == "loved":
		lines = ["哇——这正是我最喜欢的「%s」！！谢谢你记在心上！（好感 +%d，当前 %d♥）" % [get_item_name(item_id), pts, new_h]]
	elif tier == "liked":
		lines = ["真有心呀！这份「%s」看着就新鲜，我很喜欢！（好感 +%d，当前 %d♥）" % [get_item_name(item_id), pts, new_h]]
	else:
		lines = ["谢谢你送来的「%s」，欢迎常来聊天呀！（好感 +%d，当前 %d♥）" % [get_item_name(item_id), pts, new_h]]

	save_game()
	state_changed.emit()
	return {"ok": true, "tier": tier, "pts": pts, "leveled": new_h > old_h, "lines": lines, "reward": reward}

func _pop_pending_heart_event(npc_id: String) -> Dictionary:
	var prof: Dictionary = VILLAGER_PROFILES.get(npc_id, {})
	if prof.is_empty():
		return {}
	var h := get_npc_hearts(npc_id)
	var seen: Array = npc_seen_events.get(npc_id, [])
	var events: Dictionary = prof["heart_events"]
	for req_h in [1, 2, 3, 5]:
		if h >= req_h and not seen.has(req_h) and events.has(req_h):
			seen.append(req_h)
			npc_seen_events[npc_id] = seen
			var rew := 40 if req_h == 1 else (260 if req_h == 5 else 60)
			add_coins(rew)
			if req_h == 3 and (npc_id == "grandma_wang" or npc_id == "postman_ming"):
				spawn_daily_world_events(true)
			return {"heart": req_h, "lines": events[req_h], "reward": rew}
	return {}

func get_total_hearts() -> int:
	return get_npc_hearts("grandma_wang") + get_npc_hearts("postman_ming") + get_npc_hearts("painter_lin") + get_npc_hearts("cat_white")

# ==========================================================
# v7.0 MAIN STORY CHAPTER STICKY NOTE GOALS (0..5 + Master!)
# ==========================================================
func get_active_goal() -> Dictionary:
	if chapter_idx == 0:
		var cur := mini(5, total_debris_cleared)
		return {
			"chapter": "第一章 · 初归旧院",
			"desc": "轻点院里荒草/乱石清理庭院",
			"cur": cur, "target": 5, "done": cur >= 5, "reward": 80
		}
	elif chapter_idx == 1:
		var cur := mini(2, total_plots_cleared) + mini(1, total_crops_harvested)
		return {
			"chapter": "第二章 · 开荒耕作",
			"desc": "开垦 2 块荒芜菜畦并采摘 1 次菜",
			"cur": cur, "target": 3, "done": cur >= 3, "reward": 110
		}
	elif chapter_idx == 2:
		var cur := mini(1, total_gifts_given) + mini(1, orders_completed_total)
		return {
			"chapter": "第三章 · 乡邻情谊",
			"desc": "送村民 1 份礼物并交付 1 份点单",
			"cur": cur, "target": 2, "done": cur >= 2, "reward": 140
		}
	elif chapter_idx == 3:
		var cur := mini(1, total_treasures_dug) + mini(1, total_bottles_found)
		return {
			"chapter": "第四章 · 寻宝奇遇",
			"desc": "刨开 1 处发光土堆 + 捡 1 只漂流瓶",
			"cur": cur, "target": 2, "done": cur >= 2, "reward": 170
		}
	elif chapter_idx == 4:
		var cur := mini(1, total_dishes_cooked) + mini(1, total_fish_caught)
		return {
			"chapter": "第五章 · 灶火荷风",
			"desc": "荷塘钓起 1 条鱼 + 土灶炒 1 道热菜",
			"cur": cur, "target": 2, "done": cur >= 2, "reward": 200
		}
	elif chapter_idx == 5:
		var max_h := maxi(get_npc_hearts("grandma_wang"), maxi(get_npc_hearts("postman_ming"), get_npc_hearts("painter_lin")))
		var cur := mini(2, owned_decor.size()) + (1 if max_h >= 2 else 0)
		return {
			"chapter": "第六章 · 满院烟火",
			"desc": "添置 2 件小院风物 + 任一乡邻达 2♥",
			"cur": cur, "target": 3, "done": cur >= 3, "reward": 300
		}
	return {
		"chapter": "终章 · 江南桃源志",
		"desc": "全图鉴 %d/%d · 全村羁绊 %d/20♥" % [get_discovered_count(), JOURNAL_CATALOG.size(), get_total_hearts()],
		"cur": get_discovered_count(), "target": JOURNAL_CATALOG.size(), "done": false, "reward": 0
	}

func claim_active_goal() -> bool:
	var g := get_active_goal()
	if not bool(g.get("done", false)) or chapter_idx >= 6:
		return false
	var rew := int(g["reward"])
	var ch_name := String(g["chapter"])
	chapter_claimed.append(chapter_idx)
	chapter_idx += 1
	add_coins(rew)
	save_game()
	toast_requested.emit("★ 完成「%s」！获得归田嘉奖 +%d 铜钱，新章节已开启！" % [ch_name, rew])
	state_changed.emit()
	return true

# ==========================================================
# DECORATIONS, OUTFITS & DAILY ORDERS
# ==========================================================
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

func refresh_daily_orders(emit_toast: bool = false) -> void:
	daily_orders.clear()
	daily_bonus_claimed = false
	var total := ORDER_POOL.size()
	var picks: Array[int] = []
	if day_count == 1:
		picks = [0, 7, 12] # 嫩青菜×2 (种/收即得), 土鸡蛋×2 (捡蛋即得), 活鲫鱼×1 (钓鱼即得)
	else:
		var base := (day_count * 3) % total
		for k in range(3):
			picks.append((base + k * 4) % total)
	for i in range(picks.size()):
		var src: Dictionary = ORDER_POOL[picks[i]]
		daily_orders.append({
			"uid": "d%d_%d" % [day_count, i],
			"npc": String(src["npc"]),
			"npc_id": String(src.get("npc_id", "grandma_wang")),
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
	var reward := int(round(float(int(ord["coins"])) * get_order_reward_mult()))
	var aff := int(ord["aff"])
	add_coins(reward)
	var nid := String(ord.get("npc_id", ""))
	if nid == "cat_white":
		cat_affection += aff
	elif npc_points.has(nid):
		npc_points[nid] = mini(100, int(npc_points[nid]) + aff)
	else:
		cat_affection += aff
	var msg := "★ 交付「%s」点单成功！+%d 铜钱、好感 +%d" % [String(ord["npc"]), reward, aff]
	if not daily_bonus_claimed and get_completed_daily_orders_count() >= daily_orders.size():
		daily_bonus_claimed = true
		add_coins(100)
		msg += "｜今日满单额外奖 +100 铜钱！"
	toast_requested.emit(msg)
	save_game()
	orders_changed.emit()
	state_changed.emit()
	return true

# ==========================================================
# ILLUSTRATED JOURNAL (48 Entries + 120-Coin Milestones!)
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
		toast_requested.emit("★ 盛夏图鉴新收录：「%s」（%d/%d）" % [matched_name, get_discovered_count(), JOURNAL_CATALOG.size()])

func get_discovered_count() -> int:
	var c := 0
	for je in JOURNAL_CATALOG:
		if discovered.has(String(je["id"])):
			c += 1
	return c

func get_claimable_milestone() -> int:
	var cnt := get_discovered_count()
	for m in [5, 10, 15, 20, 25, 30, 35, 40, 45, 48]:
		if cnt >= m and not claimed_milestones.has(m):
			return m
	return 0

func claim_journal_milestone(milestone: int) -> bool:
	if get_discovered_count() < milestone or claimed_milestones.has(milestone):
		return false
	claimed_milestones.append(milestone)
	add_coins(120)
	save_game()
	journal_updated.emit()
	state_changed.emit()
	toast_requested.emit("★ 图鉴收集满 %d 条！领取风物嘉奖 +120 铜钱！" % milestone)
	return true

# ==========================================================
# INVENTORY, STAMINA, COINS & SAVE/LOAD
# ==========================================================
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
		toast_requested.emit("有点累啦，去石桌吃瓜、摇风铃、山泉洗脸或回屋安眠恢复体力吧！")
		return false
	stamina = max(0.0, stamina - cost)
	state_changed.emit()
	return true

func restore_stamina(amount: float) -> void:
	stamina = min(max_stamina, stamina + amount)
	state_changed.emit()

func add_coins(amount: int) -> void:
	coins += amount
	if amount > 0:
		today_stats["coins_earned"] = int(today_stats.get("coins_earned", 0)) + amount
	state_changed.emit()

func spend_coins(amount: int) -> bool:
	if coins < amount:
		toast_requested.emit("铜钱不够啦，清理荒草、挖发光土堆、卖鲜货或交点单都能赚铜钱！")
		return false
	coins -= amount
	state_changed.emit()
	return true

func complete_quest(quest_id: String, reward: int) -> void:
	if quest_id != "" and not completed_quests.has(quest_id):
		completed_quests.append(quest_id)
		story_chapter = min(6, completed_quests.size() + 1)
	if reward > 0:
		add_coins(reward)
	save_game()
	state_changed.emit()

func save_game() -> void:
	var data := {
		"save_ver": 7,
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
		"seen_intro_letter": seen_intro_letter,
		"chapter_idx": chapter_idx,
		"chapter_claimed": chapter_claimed,
		"total_debris_cleared": total_debris_cleared,
		"total_plots_cleared": total_plots_cleared,
		"total_crops_harvested": total_crops_harvested,
		"total_golden_harvested": total_golden_harvested,
		"total_fish_caught": total_fish_caught,
		"total_treasures_dug": total_treasures_dug,
		"total_bottles_found": total_bottles_found,
		"total_dishes_cooked": total_dishes_cooked,
		"total_gifts_given": total_gifts_given,
		"total_cat_gifts": total_cat_gifts,
		"today_stats": today_stats,
		"npc_points": npc_points,
		"npc_talked_today": npc_talked_today,
		"npc_gifted_today": npc_gifted_today,
		"npc_seen_events": npc_seen_events,
		"yard_debris_cleared": yard_debris_cleared,
		"dig_spots": dig_spots,
		"drift_bottles": drift_bottles,
		"cat_gift_ready": cat_gift_ready,
		"cat_pet_count_today": cat_pet_count_today,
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
	seen_intro_letter = bool(parsed.get("seen_intro_letter", false))
	chapter_idx = int(parsed.get("chapter_idx", 0))
	total_debris_cleared = int(parsed.get("total_debris_cleared", 0))
	total_plots_cleared = int(parsed.get("total_plots_cleared", 0))
	total_crops_harvested = int(parsed.get("total_crops_harvested", 0))
	total_golden_harvested = int(parsed.get("total_golden_harvested", 0))
	total_fish_caught = int(parsed.get("total_fish_caught", 0))
	total_treasures_dug = int(parsed.get("total_treasures_dug", 0))
	total_bottles_found = int(parsed.get("total_bottles_found", 0))
	total_dishes_cooked = int(parsed.get("total_dishes_cooked", 0))
	total_gifts_given = int(parsed.get("total_gifts_given", 0))
	total_cat_gifts = int(parsed.get("total_cat_gifts", 0))
	cat_gift_ready = bool(parsed.get("cat_gift_ready", false))
	cat_pet_count_today = int(parsed.get("cat_pet_count_today", 0))
	if parsed.has("completed_quests") and typeof(parsed["completed_quests"]) == TYPE_ARRAY:
		completed_quests = parsed["completed_quests"]
	if parsed.has("chapter_claimed") and typeof(parsed["chapter_claimed"]) == TYPE_ARRAY:
		chapter_claimed = parsed["chapter_claimed"]
	if parsed.has("today_stats") and typeof(parsed["today_stats"]) == TYPE_DICTIONARY:
		today_stats = parsed["today_stats"]
	if parsed.has("npc_points") and typeof(parsed["npc_points"]) == TYPE_DICTIONARY:
		npc_points = parsed["npc_points"]
	if parsed.has("npc_talked_today") and typeof(parsed["npc_talked_today"]) == TYPE_DICTIONARY:
		npc_talked_today = parsed["npc_talked_today"]
	if parsed.has("npc_gifted_today") and typeof(parsed["npc_gifted_today"]) == TYPE_DICTIONARY:
		npc_gifted_today = parsed["npc_gifted_today"]
	if parsed.has("npc_seen_events") and typeof(parsed["npc_seen_events"]) == TYPE_DICTIONARY:
		npc_seen_events = parsed["npc_seen_events"]
	if parsed.has("yard_debris_cleared") and typeof(parsed["yard_debris_cleared"]) == TYPE_ARRAY:
		yard_debris_cleared = []
		for x in parsed["yard_debris_cleared"]:
			yard_debris_cleared.append(int(x))
	if parsed.has("dig_spots") and typeof(parsed["dig_spots"]) == TYPE_ARRAY:
		dig_spots = parsed["dig_spots"]
	if parsed.has("drift_bottles") and typeof(parsed["drift_bottles"]) == TYPE_ARRAY:
		drift_bottles = parsed["drift_bottles"]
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
