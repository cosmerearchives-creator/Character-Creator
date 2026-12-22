extends VBoxContainer

const Heroes = preload("res://core/heroes.gd")
var ui
var c: Dictionary
var body := VBoxContainer.new()
var tabs := HBoxContainer.new()
var groups := {}
var story_key := "personality"

func _init(controller):
	ui = controller
	c = ui.c
	add_theme_constant_override("separation",9)
	body.add_theme_constant_override("separation",9)
	if ui.stage == "identity":
		configure(["Identity","Motives","Backstory"])
	else:
		groups = Heroes.sections(ui.rules)
		header()
		configure(["Hero","Skills","Details","Story"])
	choose(0)

func text_line(parent,value,size := 16,gold := false):
	var line := Label.new()
	line.text = value
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size",size)
	line.add_theme_color_override("font_color",ui.host.GOLD if gold else ui.host.INK)
	if size >= 20:
		line.add_theme_font_override("font",ui.banner.serif)
	parent.add_child(line)
	return line

func action(parent,title,fn):
	var b = Button.new()
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 48
	b.text = title
	ui.banner.decorate(b,false,16)
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func configure(titles):
	add_child(tabs)
	for i in titles.size():
		action(tabs,titles[i],choose.bind(i))
	add_child(body)

func choose(index):
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	for i in tabs.get_child_count():
		ui.banner.decorate(tabs.get_child(i),i == index,16)
	ui.host.scroll.scroll_vertical = 0
	if ui.stage == "identity":
		identity(index)
	else:
		review(index)

func header():
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",ui.banner.style(false))
	add_child(panel)
	var row = HBoxContainer.new()
	panel.add_child(row)
	var art = TextureRect.new()
	art.texture = ui.banner.art(c.race,c["class"],true)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.custom_minimum_size = Vector2(104,116)
	row.add_child(art)
	var lines = VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(lines)
	text_line(lines,c.name if c.name else "Unnamed hero",23,true)
	text_line(lines,groups.Profile[0],15)
	text_line(lines,c.alignment if c.alignment else "Alignment unspecified",14,true)

func identity(index):
	match index:
		0:
			var row = HBoxContainer.new()
			body.add_child(row)
			var name_field = LineEdit.new()
			name_field.max_length = 120
			name_field.placeholder_text = "Character name"
			name_field.size_flags_horizontal = SIZE_EXPAND_FILL
			name_field.text = c.name
			name_field.text_changed.connect(func(value): c.name = value)
			row.add_child(name_field)
			var roll = action(row,"Roll name",func():
				c.name = Heroes.roll_text("name")
				name_field.text = c.name)
			roll.size_flags_horizontal = SIZE_SHRINK_END
			roll.custom_minimum_size.x = 100
			var choices = ["","Unaligned"] + Heroes.ALIGNMENTS
			if c.alignment not in choices:
				choices.append(c.alignment)
			var selector = OptionButton.new()
			selector.custom_minimum_size.y = 48
			selector.fit_to_longest_item = false
			for value in choices:
				selector.add_item(value if value else "Choose alignment")
			selector.select(choices.find(c.alignment))
			selector.item_selected.connect(func(i): c.alignment = choices[i])
			body.add_child(selector)
			text_line(body,"Motives and backstory are optional.",14,true)
		1:
			var pick = OptionButton.new()
			var keys = ["personality","ideals","bonds","flaws"]
			for key in keys:
				pick.add_item(key.capitalize())
			pick.custom_minimum_size.y = 48
			pick.select(keys.find(story_key))
			pick.item_selected.connect(func(i):
				story_key = keys[i]
				choose(1))
			body.add_child(pick)
			editor(story_key)
		2:
			editor("story")

func editor(key):
	var edit = TextEdit.new()
	edit.custom_minimum_size.y = 112 if key != "story" else 162
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.placeholder_text = "What brought you here?" if key == "story" else "Write about your " + key + "…"
	edit.text = c.get(key,"")
	edit.text_changed.connect(func():
		if edit.text.length() > 12000:
			edit.text = edit.text.left(12000)
		c[key] = edit.text)
	body.add_child(edit)
	action(body,"Add a prompt",func():
		var prefix = "" if edit.text.is_empty() else "\n"
		edit.text = (edit.text + prefix + Heroes.roll_text(key)).left(12000)
		c[key] = edit.text)

func review(index):
	var items = [["Profile"],["Skills"],["Traits","Training","Equipment","Spells"],["Story"]][index]
	var r = ui.rules.calculate(c)
	if index == 0:
		if r.issues.size():
			text_line(body,"Before finishing",18,true)
			for issue in r.issues:
				text_line(body,issue,15)
		var row = GridContainer.new()
		row.columns = 3
		row.add_theme_constant_override("h_separation",6)
		row.add_theme_constant_override("v_separation",6)
		body.add_child(row)
		for key in ui.rules.pack.attributes:
			var plate = PanelContainer.new()
			plate.add_theme_stylebox_override("panel",ui.banner.style(false))
			plate.size_flags_horizontal = SIZE_EXPAND_FILL
			plate.custom_minimum_size.y = 61
			row.add_child(plate)
			var lines = VBoxContainer.new()
			lines.alignment = BoxContainer.ALIGNMENT_CENTER
			plate.add_child(lines)
			var stat = text_line(lines,"%s  %d  (%+d)" % [key,r.stats[key],r.mods[key]],15,true)
			stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var save_line = text_line(lines,"Save %+d" % r.stats[key+" save"],13)
			save_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if key in ui.rules.items[c["class"]].saves:
				save_line.add_theme_color_override("font_color",Color("b5e580"))
		text_line(body,"Green saves include proficiency.",13)
	for key in items:
		if not groups.has(key):
			continue
		if key != "Profile":
			text_line(body,key,20,true)
		if groups[key].is_empty():
			text_line(body,"No story notes yet.")
		for line in groups[key].slice(1 if key=="Profile" else 0):
			text_line(body,line,15)
	var selector = OptionButton.new()
	selector.custom_minimum_size.y = 48
	selector.add_item("Edit a section…")
	selector.fit_to_longest_item = false
	var stages = ui.rules.stages().slice(0,-1)
	for item in stages:
		selector.add_item(item.name)
	selector.item_selected.connect(func(i):
		if i > 0:
			ui.go(stages[i-1].id))
	body.add_child(selector)
	var actions = HBoxContainer.new()
	body.add_child(actions)
	action(actions,"Randomize…",roll_menu)
	action(actions,"Library",ui.host.show_page.bind("Character Library"))

func roll_menu():
	var keys = ["race","background","class","scores","skills","gear","identity"]
	keys.append("spells" if c["class"]=="wizard" else "style")
	choose(0)
	text_line(body,"Replace one category. Review other choices after rolling.",15,true)
	var row = HBoxContainer.new()
	body.add_child(row)
	var picker = OptionButton.new()
	for key in keys:
		picker.add_item(key.capitalize())
	picker.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(picker)
	action(row,"Roll",func():
		Heroes.roll(ui.rules,keys[picker.selected])
		ui.go("sheet"))
	ui.host.scroll.set_deferred("scroll_vertical",99999)
