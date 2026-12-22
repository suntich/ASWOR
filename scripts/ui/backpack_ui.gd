class_name BackpackUI
extends CanvasLayer
## 背包 / 装备 / 制作 / 图鉴 / 成就 面板（手机触控友好）
## 半透明玻璃质感，分类标签切换，点击物品使用/装备/制作。

var _root: Control
var _panel: PanelContainer
var _tab_bar: HBoxContainer
var _content: VBoxContainer
var _close_btn: Button
var _title: Label
var _current_tab: String = "items"
var _is_open: bool = false

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false
	EventBus.player_action_requested.connect(_on_action_requested)
	InventoryManager.inventory_changed.connect(func(): if _is_open: _refresh())
	InventoryManager.equipment_changed.connect(func(): if _is_open: _refresh())

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.06, 0.1, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 60)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	_root.add_child(margin)

	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.15, 0.2, 0.88)
	sb.border_color = Color(0.85, 0.78, 0.6, 0.5)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", sb)
	margin.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	_title = Label.new()
	_title.text = "背包"
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_close_btn = Button.new()
	_close_btn.text = "关闭"
	_close_btn.custom_minimum_size = Vector2(100, 44)
	_close_btn.pressed.connect(close)
	header.add_child(_close_btn)

	_tab_bar = HBoxContainer.new()
	_tab_bar.add_theme_constant_override("separation", 8)
	vbox.add_child(_tab_bar)
	var tabs := [["items", "物品"], ["equipment", "装备"], ["craft", "制作"], ["bestiary", "图鉴"], ["achievements", "成就"]]
	for t in tabs:
		var b := Button.new()
		b.text = t[1]
		b.custom_minimum_size = Vector2(110, 42)
		b.pressed.connect(_switch_tab.bind(t[0]))
		_tab_bar.add_child(b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_content)

func toggle() -> void:
	if _is_open:
		close()
	else:
		open()

func open(tab: String = "items") -> void:
	_is_open = true
	_current_tab = tab
	visible = true
	get_tree().paused = true
	_refresh()

func close() -> void:
	_is_open = false
	visible = false
	get_tree().paused = false

func _switch_tab(tab: String) -> void:
	_current_tab = tab
	_refresh()

func _clear_content() -> void:
	for c in _content.get_children():
		c.queue_free()

func _refresh() -> void:
	_clear_content()
	match _current_tab:
		"items":
			_refresh_items()
		"equipment":
			_refresh_equipment()
		"craft":
			_refresh_craft()
		"bestiary":
			_refresh_bestiary()
		"achievements":
			_refresh_achievements()

func _make_row(text: String, button_text: String = "", callback: Callable = Callable()) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 18)
	row.add_child(label)
	if button_text != "":
		var b := Button.new()
		b.text = button_text
		b.custom_minimum_size = Vector2(120, 40)
		if callback.is_valid():
			b.pressed.connect(callback)
		row.add_child(b)
	return row

func _refresh_items() -> void:
	var info := _make_row("金币：%d    等级：%d" % [InventoryManager.gold, _get_player_level()])
	_content.add_child(info)
	if InventoryManager.items.is_empty():
		_content.add_child(_make_row("背包空空如也，去野外采集或击败怪物吧。"))
		return
	var keys := InventoryManager.items.keys()
	keys.sort()
	for item_id in keys:
		var count := int(InventoryManager.items[item_id])
		var item: Dictionary = GameData.items.get(item_id, {})
		var name := str(item.get("name", item_id))
		var desc := str(item.get("description", ""))
		var itype := str(item.get("type", ""))
		var btn_text := ""
		var cb := Callable()
		if itype in ["herb", "fruit", "fish", "consumable"]:
			btn_text = "使用"
			cb = func(): InventoryManager.use_item(item_id); _refresh()
		elif itype in ["armor", "accessory"]:
			btn_text = "装备"
			cb = func(): InventoryManager.equip_item(item_id); _refresh()
		_content.add_child(_make_row("%s ×%d\n%s" % [name, count, desc], btn_text, cb))

func _get_player_level() -> int:
	var player := get_tree().get_first_node_in_group("player")
	if player and is_instance_valid(player) and player.get("level") != null:
		return int(player.level)
	return 1

func _refresh_equipment() -> void:
	var player := get_tree().get_first_node_in_group("player")
	_content.add_child(_make_row("当前装备"))
	var w_name := str(GameData.weapons.get(InventoryManager.equipped_weapon, {}).get("name", InventoryManager.equipped_weapon))
	_content.add_child(_make_row("武器：" + w_name + "  " + str(GameData.weapons.get(InventoryManager.equipped_weapon, {}).get("description", ""))))
	var armor_name := GameData.get_item_name(InventoryManager.equipped_armor) if InventoryManager.equipped_armor != "" else "无"
	var acc_name := GameData.get_item_name(InventoryManager.equipped_accessory) if InventoryManager.equipped_accessory != "" else "无"
	_content.add_child(_make_row("护甲：" + armor_name + "    饰品：" + acc_name))
	if player != null and is_instance_valid(player):
		_content.add_child(_make_row("生命：%d/%d   攻击：%.0f   防御：%.0f   暴击：%d%%" % [int(player.hp), int(player.get_max_hp()), player.get_attack() + float(GameData.weapons.get(InventoryManager.equipped_weapon, {}).get("damage", 0.0)), player.get_defense(), int(player.get_crit_chance() * 100.0)]))
	_content.add_child(_make_row("—— 可用武器 ——"))
	for wid in InventoryManager.unlocked_weapons:
		if not GameData.weapons.has(wid):
			continue
		var wd: Dictionary = GameData.weapons[wid]
		var is_cur := wid == InventoryManager.equipped_weapon
		var cb := func(): InventoryManager.equip_weapon(wid); _refresh()
		_content.add_child(_make_row("%s%s\n%s" % [str(wd.get("name", wid)), "（已装备）" if is_cur else "", str(wd.get("description", ""))], "装备" if not is_cur else "", cb))

func _refresh_craft() -> void:
	_content.add_child(_make_row("在营火处制作与强化（材料充足即可制作）"))
	for recipe in GameData.recipes:
		var result := str(recipe.get("result", ""))
		var result_name := str(GameData.weapons.get(result, {}).get("name", GameData.get_item_name(result)))
		var ingredients: Dictionary = recipe.get("ingredients", {})
		var parts: Array[String] = []
		var can_craft := true
		for ing in ingredients.keys():
			var need := int(ingredients[ing])
			var have := InventoryManager.get_count(str(ing))
			parts.append("%s %d/%d" % [GameData.get_item_name(str(ing)), have, need])
			if have < need:
				can_craft = false
		var gold_cost := int(recipe.get("gold", 0))
		if gold_cost > 0:
			parts.append("金币 %d/%d" % [InventoryManager.gold, gold_cost])
			if InventoryManager.gold < gold_cost:
				can_craft = false
		var text := "%s：%s" % [result_name, "，".join(parts)]
		var cb := func(): if InventoryManager.craft(recipe): _refresh()
		_content.add_child(_make_row(text, "制作" if can_craft else "材料不足", cb if can_craft else Callable()))

func _refresh_bestiary() -> void:
	var bestiary: Dictionary = SaveManager.current_data.get("bestiary", {})
	_content.add_child(_make_row("怪物图鉴（击败后解锁详细信息）"))
	for mid in GameData.monsters.keys():
		var m: Dictionary = GameData.monsters[mid]
		var seen := bool(bestiary.get(mid, false))
		if seen:
			_content.add_child(_make_row("%s  生命 %.0f  攻击 %.0f  经验 %d\n%s" % [str(m.get("name", mid)), float(m.get("hp", 0)), float(m.get("damage", 0)), int(m.get("exp", 0)), str(m.get("description", _monster_desc(mid)))]))
		else:
			_content.add_child(_make_row("？？？  （尚未发现）"))

func _monster_desc(mid: String) -> String:
	match mid:
		"slime": return "青绿色半透明果冻，受击后会分裂成小史莱姆。"
		"fire_slime": return "会在地面留下灼热火焰的史莱姆。"
		"ice_slime": return "攻击会减速的寒冰史莱姆。"
		"poison_slime": return "毒素会造成持续伤害。"
		"giant_slime": return "会吞并小史莱姆变大，砸地造成范围伤害。"
		"wolf": return "成群结队、擅长绕后的草原野狼。"
		"stone_golem": return "背部发光核心是弱点的遗迹魔像。"
		"vine_flower": return "喷射孢子，怕火，被点燃后迅速枯萎。"
		"wind_sprite": return "空中盘旋俯冲的精灵，弓箭伤害更高。"
		"skeleton_knight": return "正面格挡，需要弹反使其失衡破防。"
		"giant_turtle": return "温和的巨型岩龟，背上藏着宝箱。"
		"colossus_guardian": return "三阶段的巨石遗迹守卫。"
	return ""

func _refresh_achievements() -> void:
	var ach_root := get_node_or_null("/root/AchievementManager")
	if ach_root == null:
		_content.add_child(_make_row("成就系统将在 M7 开放。"))
		return
	_content.add_child(_make_row("成就列表"))
	for a in ach_root.get_all():
		var status := "已达成" if a.get("unlocked", false) else "未达成"
		_content.add_child(_make_row("%s（%s）\n%s" % [str(a.get("name", "")), status, str(a.get("desc", ""))]))

func _on_action_requested(action_name: String) -> void:
	if action_name == "backpack":
		toggle()
