extends Node

signal state_changed
signal season_changed(season_idx: int)
signal toast_requested(message: String)
signal dialogue_requested(npc_name: String, npc_role: String, lines: Array, reward_coins: int, quest_id: String)
signal minigame_requested(kind: String, context: Dictionary)

enum ToolType {
	HAND,
	HOE,
	SEEDS,
	WATERING_CAN,
	FISHING_ROD
}

const SAVE_PATH := "user://courtyard_hd2d_save.json"

const SEASON_NAMES: Array[String] = ["春·青芽", "夏·蝉鸣", "秋·稻浪", "冬·暖灶"]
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

var coins: int = 220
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
	var ph := OS.get_environment("PREVIEW_HOUR")
	if ph != "":
		time_hours = float(ph)
	var ps := OS.get_environment("PREVIEW_SEASON")
	if ps != "":
		season_idx = int(ps) % 4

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
	toast_requested.emit("清晨鸡鸣，迎来了小院第 %d 天（%s）" % [day_count, get_season_name()])
	save_game()
	state_changed.emit()

func set_season(idx: int) -> void:
	season_idx = idx % 4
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
		toast_requested.emit("晨雾初散 · 第 %d 天清晨" % day_count)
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

func add_item(item_id: String, count: int = 1) -> void:
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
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
		toast_requested.emit("铜钱不够啦，多去种菜钓鱼或找乡邻卖些特产吧！")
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
		"plot_states": plot_states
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
