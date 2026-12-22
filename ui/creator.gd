extends RefCounted

const Rules = preload("res://core/five.gd")
var host
var rules
var c: Dictionary
var stage := "rules"
var banner
var draft_id := "hero_" + Crypto.new().generate_random_bytes(10).hex_encode()
var expanded := false
var notice := ""

func _init(view, pack):
	host = view
	rules = Rules.new(pack)
	c = rules.c
	banner = preload("res://ui/frame.gd").new(self)
	host.add_child(banner)

func toggle():
	expanded = not expanded
	refresh()

func refresh(keep := false):
	var y = host.scroll.scroll_vertical if keep else 0
	host.show_page("Create Character")
	host.scroll.set_deferred("scroll_vertical", y)

func go(id):
	stage = id
	expanded = false
	notice = ""
	refresh()

func button(title, callback, selected := false):
	var b = host.action(title,callback,selected)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b

func note(value):
	host.label(value,16)

func heading(value):
	host.label(value,20,host.GOLD)

func pick(key,value):
	c[key] = value
	refresh(true)

func multi(key,value,limit):
	var values = c[key].duplicate()
	if value in values:
		values.erase(value)
	elif values.size() < limit:
		values.append(value)
	else:
		notice = "Deselect an option first."
		refresh(true)
		return
	notice = ""
	pick(key,values)

func race_cards():
	var row := GridContainer.new()
	row.columns = 2
	row.add_theme_constant_override("h_separation",12)
	host.box.add_child(row)
	var card_height = clampf(host.scroll.size.y - 111,90,170)
	for race in rules.options("race",c):
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.y = card_height
		card.tooltip_text = race.name
		banner.decorate(card,race.id == c.race)
		card.draw.connect(banner.draw_card.bind(card,race))
		card.pressed.connect(select_race.bind(race.id))
		row.add_child(card)
	var selected = rules.items[c.race]
	var strip := HBoxContainer.new()
	host.box.add_child(strip)
	var languages = "Languages   ·   " + ", ".join(selected.languages)
	host.label(languages,14,host.GOLD)
	var description = host.box.get_child(-1)
	for trait_data in selected.get("traits",[]):
		var tile := Button.new()
		tile.flat = true
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size.y = 60
		tile.text = trait_data.name
		tile.add_theme_font_size_override("font_size",13)
		tile.add_theme_color_override("font_color",host.INK)
		tile.add_theme_constant_override("h_separation",0)
		var padding := StyleBoxEmpty.new()
		padding.content_margin_top = 39
		for state in ["normal","hover","pressed","focus"]:
			tile.add_theme_stylebox_override(state,padding)
		tile.draw.connect(banner.draw_trait.bind(tile,trait_data.icon))
		tile.pressed.connect(func(): description.text = languages if description.text == trait_data.text else trait_data.text)
		strip.add_child(tile)

func select_race(id):
	if c.race != id:
		notice = ""
		c.race = id
		refresh()

func choices(entries,job):
	var key = "level" if stage == "rules" else stage
	var grid := GridContainer.new()
	grid.columns = mini(3,entries.size())
	grid.add_theme_constant_override("h_separation",8)
	host.box.add_child(grid)
	for entry in entries:
		var level = stage == "rules"
		var id = entry if level else entry.id
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 54
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "Level %d" % id if level else entry.name
		if stage == "class":
			b.icon = banner.art(c.race,id,true)
			b.add_theme_constant_override("icon_max_width",56)
			b.custom_minimum_size.y = 68
		banner.decorate(b,c[key]==id,16)
		b.pressed.connect(pick.bind(key,id))
		grid.add_child(b)
	var current = rules.items.get(c[key],{})
	if stage == "rules":
		note(job.name + "  ·  " + job.unlocks.get(str(c.level),"Starting features"))
	elif current in entries:
		note(current.detail)
		if stage == "class":
			for threshold in job.unlocks:
				note("Level " + threshold + " · " + job.unlocks[threshold])
	for entry in entries:
		var id = entry if stage=="rules" else entry.id
		if id == c[key]:
			continue
		var proposal = c.duplicate(true)
		proposal[key] = id
		var change = rules.delta(proposal)
		var title = "Level %d" % id if stage=="rules" else entry.name
		if change:
			heading("Compare · " + title)
			host.label(change,15,host.GOLD)
		if stage != "rules":
			note(entry.detail)

func field(key,title):
	note(title)
	var edit = LineEdit.new()
	edit.placeholder_text = title
	edit.text = c.get(key,"")
	edit.custom_minimum_size.y = 52
	edit.add_theme_font_size_override("font_size",18)
	edit.text_changed.connect(func(value): c[key] = value)
	host.box.add_child(edit)

func swap(index,value):
	var scores = c.scores.duplicate()
	var other = scores.find(value)
	scores[other] = scores[index]
	scores[index] = value
	pick("scores",scores)

func save():
	var data = {"schema":1,"id":draft_id,"ruleset":rules.pack.id,"version":rules.pack.version,
		"name":c.name if c.name.strip_edges() else "Unnamed draft","choices":c,"status":"draft"}
	if host.storage.save_record(data) == OK:
		if stage != "race":
			go("sheet")
		notice = "Draft saved to this device."
	else:
		notice = "Save failed."
	refresh()

func draw_page():
	var result = rules.calculate(c)
	var s = result.stats
	var stages = rules.stages()
	var index = stages.find_custom(func(entry): return entry.id == stage)
	if index < 0:
		go("features")
		return
	var job = rules.items[c["class"]]
	banner.update_view(result,stages,index)
	host.layout()
	if expanded:
		details(result)
		button("Close stats",toggle)
		return
	if notice:
		heading(notice)
	match stage:
		"rules":
			heading(rules.pack.name)
			choices([1,2,3],job)
		"race":
			race_cards()
			return
		"background","class","gear":
			choices(rules.options(stage,c),job)
		"appearance":
			note("Cosmetic notes have no effect on your statistics.")
			field("appearance","Build, hair and distinguishing marks")
		"scores":
			note("Assign the standard array. Choosing a number swaps it with its current owner.")
			for i in 6:
				var key = rules.pack.attributes[i]
				heading("%s  %d (%+d)" % [key,s[key],result.mods[key]])
				var row = HBoxContainer.new()
				host.box.add_child(row)
				for value in [15,14,13,12,10,8]:
					var b = Button.new()
					b.text = str(value)
					b.toggle_mode = true
					b.button_pressed = value == c.scores[i]
					b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					b.custom_minimum_size = Vector2(48,50)
					b.pressed.connect(swap.bind(i,value))
					row.add_child(b)
		"skills":
			heading("Class skills · %d / 2" % c.skills.size())
			note("Background · " + ", ".join(rules.items[c.background].skills))
			var eligible = rules.skills_for(c)
			for skill in c.skills:
				if skill not in eligible:
					button("Remove invalid · " + skill,multi.bind("skills",skill,2))
			for skill in eligible:
				button("%s  %+d" % [skill,s[skill] + (0 if skill in c.skills else s.Proficiency)],multi.bind("skills",skill,2),skill in c.skills)
		"features":
			for feature in result.features:
				note(feature)
			for style in rules.options("style",c):
				card("style",style.id,style.name,style.detail)
			note("No feat selection at these levels in this starter set.")
		"spells":
			heading("Cantrips · %d / 3" % c.cantrips.size())
			for spell in rules.options("spell",c):
				if spell.tier == 0:
					button(spell.name,multi.bind("cantrips",spell.id,3),spell.id in c.cantrips)
			heading("Prepared · %d / %d" % [c.prepared.size(),s.Prepared])
			note("Starter spellbook · choose which spells to prepare.")
			var book = rules.book(c.level)
			for id in c.prepared:
				if rules.items[id] not in book:
					button("Remove · " + rules.items[id].name,multi.bind("prepared",id,s.Prepared))
			for spell in book:
				button(spell.name + " · " + spell.detail,multi.bind("prepared",spell.id,s.Prepared),spell.id in c.prepared)
		"identity":
			for key in ["name","alignment","personality","ideals","bonds","flaws","story"]:
				field(key,key.capitalize())
		"sheet":
			heading(c.name if c.name else "Unnamed hero")
			note("Level %d · %s · %s" % [c.level,rules.items[c.race].name,job.name])
			if not result.issues:
				heading("Starter selections complete")
			details(result)
			for key in ["appearance","alignment","personality","ideals","bonds","flaws","story"]:
				if c.get(key,""):
					note(key.capitalize() + " · " + c[key])
	for issue in result.issues:
		host.label(issue,16,host.GOLD)

func details(result):
	var s = result.stats
	var job = rules.items[c["class"]]
	var race = rules.items[c.race]
	var bg = rules.items[c.background]
	heading("Defense & attacks")
	note("HP %d · %s\nAC %d · %s" % [s.HP,result.sources.HP,s.AC,result.sources.AC])
	note("Proficiency +%d · Passive perception %d · Carry %d lb" % [s.Proficiency,s.Passive,s.Capacity])
	if s.has("Attack"):
		note("%s · %+d attack\n%s\n%s" % [rules.items[c.gear].name,s.Attack,result.sources.Attack,result.damage])
		note(rules.items[c.gear].detail)
	else:
		note("Select compatible equipment.")
	if job.has("casting"):
		heading("Spellcasting")
		note("INT + proficiency · Attack %+d · DC %d\nSlots by tier · %s" % [s["Spell attack"],s["Save DC"],str(job.slots[c.level-1])])
		for key in ["cantrips","prepared"]:
			note(key.capitalize() + " · " + ", ".join(c[key].map(func(id): return rules.items[id].name)))
	heading("Attributes & saves")
	for key in rules.pack.attributes:
		note("%s %d (%+d)  ·  save %+d%s\n%s" % [key,s[key],result.mods[key],s[key+" save"]," trained" if key in job.saves else "",result.sources[key]])
	heading("Training & traits")
	note(race.name + " · " + race.detail)
	note(bg.name + " · " + bg.detail)
	note(", ".join(race.languages + bg.languages))
	note(job.training + " " + race.get("training",""))
	for feature in result.features:
		note(feature)
	heading("Skills")
	for key in rules.pack.skills:
		note("%s %+d  ·  %s" % [key,s[key],result.sources[key]])

func card(key,id,title,description):
	var proposal = c.duplicate(true)
	proposal[key] = id
	var change = rules.delta(proposal)
	button(("✓  " if c[key] == id else "") + title, pick.bind(key,id), c[key] == id)
	note(description)
	if change:
		host.label(change,15,host.GOLD)
