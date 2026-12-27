# 盛夏小院 3D（Summer Courtyard 3D）

基于 **Godot 4.8** 打造的原生 3D 移动端单机田园游戏工程（面向 Android 与 iOS），绝非网页弹窗挂机“页游”。

## 核心玩法与特色

- **立体 3D 江南农家小院与吉卜力风格着色器**（`shaders/ghibli_toon.gdshader`、`shaders/pond_water.gdshader`、`shaders/foliage_wind.gdshader`）
  - 完整立体建模：二层白墙黛瓦农舍、屋顶太阳能热水器与空调外机、大榕树、风中飘动的晾衣绳、竹架晒网与蓝色水桶、圆石桌与四石凳、6 块立体木框菜畦、动态水波荷塘、木栈道、垂柳与四周连片梯田稻浪。
- **第三人称自由漫步 + 可驾驶载具**（`scripts/PlayerController.gd`、`scripts/Vehicles3D.gd`）
  - **骑小电驴**：走近门前黑色小电驴一键骑行，沿乡间小路在稻田间自由兜风，入夜自动亮起车灯，支持按喇叭。
  - **荷塘划小木船**：走上木栈道登船摇橹，在动态荷塘自由泛舟，还可直接在船上甩竿垂钓稀有荷塘锦鲤。
- **真实操作手感与动作小游戏**（`scripts/GardenPlot3D.gd`、`scripts/ActionMinigames.gd`）
  - **3D 农耕**：走近菜畦亲手挥锄翻土、撒种、提蓝色水壶浇水（土壤实时变湿润）与采摘立体生长的嫩青菜、香葱、紫茄子、大白菜、红番茄、冰糖西瓜。
  - **甩竿钓鱼小游戏**：木栈道或船上抛竿，等待咬钩后通过长按/松开控制绿色收线区间框住游动鱼标，真实拉扯手感。
  - **土灶控火颠勺小游戏**：农舍廊下生火炒菜，看准旺火区间节奏颠勺 3 次，出锅菜品会直接端上院中石桌。
- **活灵活现的 3D 萌宠禽畜与四季剧情 NPC**（`scripts/AnimalsAndNPCs.gd`、`scripts/GameState.gd`）
  - 院中可随时蹲下轻抚 **3D 小白猫**（喂腊鱼干获高额亲密与回礼）、收集自由走动鸡群的土鸡蛋与荷塘大白鹅/花鸭的青壳鸭蛋。
  - 24 小时真实太阳轨迹与昼夜灯光、夜幕萤火虫、**春夏秋冬四季地貌变色**、阵雨/冬雪天气。
  - **隔壁王奶奶、邮递员阿明、写生画家林川** 3D 乡邻 NPC 对话与委托剧情章节，全离线单机 JSON 存档（`user://courtyard_3d_save.json`）。

## 目录结构

- `project.godot` — Godot 4.8 移动渲染配置与中文字体配置
- `export_presets.cfg` — Android（APK）与 iOS（Xcode）导出预设
- `scenes/Main.tscn` — 3D 主场景
- `shaders/` — 吉卜力三渲二着色器、动态荷塘水波着色器、风吹树叶稻浪着色器
- `scripts/` — 核心单机状态、程序化音效合成、3D 场景构建、主角与载具、3D 菜畦、动物与 NPC、虚拟摇杆、钓鱼/炒菜小游戏与移动端 HUD
- `assets/fonts/chinese_ui.ttc` — 内置思源黑体 CJK 字体，确保 Android/iOS 中文显示清晰无乱码
- `build/SummerCourtyard3D.apk` — 已签名打包好的 Android 安装包

## 安装与开发运行

### 1. Android 真机安装
将 `build/SummerCourtyard3D.apk` 传输到 Android 手机（或通过 `adb install build/SummerCourtyard3D.apk`）即可直接安装游玩。

### 2. 在 Godot 4.8 中打开与二次开发 / 导出 iOS
1. 下载开源免费的 [Godot 4.8](https://godotengine.org/)。
2. 在 Godot 项目管理器中导入本目录下的 `project.godot`。
3. 电脑试玩支持 `WASD` 移动、`鼠标右键/左键拖拽` 旋转视角、`滚轮` 缩放、`E` 键互动、`空格` 跳跃/按喇叭。
4. 导出 iOS：在 macOS 上打开 `项目 -> 导出 -> iOS`，填入你的 Apple 开发者 Team ID 即可生成 Xcode 工程并真机运行。
