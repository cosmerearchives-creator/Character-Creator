extends VBoxContainer

const ART = preload("res://ui/choices.svg")
const ARRAY = [8,10,12,13,14,15]
const GREEN = Color("b5e580")
const RED = Color("ed9984")
const NAMES = ["Strength","Dexterity","Constitution","Intelligence","Wisdom","Charisma"]
var rules
var frame
var c: Dictionary
var stage: String
var score_index := 0
var tab := "cantrips"
var page := 0
var limit := 0
var tiles := []
var controls := []
var info := Label.new()
var grid := GridContainer.new()
var bar := HBoxContainer.new()
var entries := []
var granted := []
var invalid := []
var count := 0
var compact := false

func _init(controller):
	rules = controller.rules
	frame = controller.banner
	c = controller.c
	stage = controller.stage
	compact = controller.host.scroll.size.y < 292
	add_theme_constant_override("separation",3 if compact else 6)
	bar.add_theme_constant_override("separation",5)
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",3 if compact else 6)
	add_child(bar)
	add_child(grid)
	add_child(info)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.custom_minimum_size.y = 56 if compact else 80
	info.add_theme_font_size_override("font_size",13 if compact else 14)
	info.add_theme_constant_override("line_spacing",0)
	info.add_theme_color_override("font_color",frame.GOLD)
	match stage:
		"scores":
			control("−",step_score.bind(-1),48)
			control("+",step_score.bind(1),48)
			control("Randomize",reset_scores.bind(true))
			control("Reset",reset_scores.bind(false))
		"spells":
			control("‹",turn.bind(-1),48)
			control("Cantrips",set_tab.bind("cantrips"))
			if not rules.cantrip_count(c) and c.cantrips.is_empty():
				tab = "prepared"
				controls[1].hide()
			control("Prepared",set_tab.bind("prepared"))
			control("›",turn.bind(1),48)
		"skills":
			control("‹",turn.bind(-1),48)
			control("",turn.bind(1))
			control("›",turn.bind(1),48)
		"features":
			control("Class traits",set_tab.bind("traits"))
			tab = "traits"
			if rules.options("style",c).size():
				control("Fighting style",set_tab.bind("style"))
		"gear":
			bar.hide()
	for i in 6:
		var b := Button.new()
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = (98 if compact else 116) if stage == "gear" else (56 if compact else 72)
		b.pressed.connect(choose.bind(i))
		b.draw.connect(paint.bind(b,i))
		grid.add_child(b)
		tiles.append(b)
	rebuild()

func control(title,callback,width := 0):
	var b := Button.new()
	b.text = title
	frame.decorate(b,false,20 if width else 15)
	b.custom_minimum_size = Vector2(width,48)
	if not width:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.pressed.connect(callback)
	bar.add_child(b)
	controls.append(b)

func turn(direction):
	page = posmod(page+direction,maxi(1,ceili(entries.size()/6.0)))
	rebuild()

func set_tab(value):
	tab = value
	page = 0
	rebuild()

func rebuild():
	entries = []
	invalid = []
	var job = rules.items[c["class"]]
	match stage:
		"scores":
			entries = rules.pack.attributes
		"skills":
			limit = rules.skill_count(c)
			granted = rules.granted(c)
			var eligible = rules.skills_for(c)
			invalid = c.skills.filter(func(skill): return skill not in eligible)
			entries = invalid + granted.filter(func(skill): return skill not in invalid) + eligible
		"features":
			if tab == "traits":
				entries = job.traits.duplicate()
				for level in job.unlocks:
					if c.level >= int(level):
						var split = job.unlocks[level].split(" · ",true,1)
						entries.append({"name":split[0],"text":job.unlocks[level],"icon":6})
			else:
				entries = rules.options("style",c)
		"gear":
			entries = rules.options("gear",c)
		"spells":
			if tab == "cantrips":
				entries = rules.options("spell",c).filter(func(e): return e.tier == 0)
				limit = rules.cantrip_count(c)
				for id in c.cantrips:
					if rules.items[id] not in entries:
						invalid.append(id)
						entries.push_front(rules.items[id])
			else:
				entries = rules.book(c.level)
				limit = rules.calculate(c).stats.Prepared
				for id in c.prepared:
					if rules.items[id] not in entries:
						invalid.append(id)
						entries.push_front(rules.items[id])
	count = mini(6,entries.size()-page*6)
	grid.columns = 2 if count in [2,4] else 3
	refresh()

func step_score(direction):
	var current = c.scores[score_index]
	var next = ARRAY.find(current) + direction
	if next < 0 or next >= ARRAY.size():
		return
	var other = c.scores.find(ARRAY[next])
	c.scores[other] = current
	c.scores[score_index] = ARRAY[next]
	refresh("Swapped with " + entries[other] + ". ")

func reset_scores(randomize_scores):
	c.scores = ARRAY.duplicate()
	c.scores.reverse()
	if randomize_scores:
		c.scores.shuffle()
	refresh()

func choose(i):
	var item = entries[page*6+i]
	var message := ""
	match stage:
		"scores":
			score_index = i
		"skills":
			message = rules.pack.skills[item] + " · " + rules.pack.skill_descriptions[item]
			if item in invalid:
				c.skills.erase(item)
				page = 0
				rebuild()
				return
			if item in granted:
				message = rules.items[c.background if item in rules.items[c.background].skills else c.race].name + " · " + message
			else:
				message = toggle("skills",item,message)
		"features":
			if tab == "style":
				c.style = item.id
				message = item.detail
			else:
				message = item.text
		"spells":
			message = toggle(tab,item.id,item.detail + " · " + item.summary)
			if item.id in invalid:
				page = 0
				rebuild()
				return
		"gear":
			c.gear = item.id
	refresh(message)

func toggle(key,id,message):
	if id in c[key]:
		c[key].erase(id)
	elif c[key].size() < limit:
		c[key].append(id)
	else:
		return "Deselect one first. " + message
	return message

func refresh(message := ""):
	var result = rules.calculate(c)
	frame.populate_stats(result)
	var s = result.stats
	var pages = ceili(entries.size()/6.0)
	match stage:
		"scores":
			var key = entries[score_index]
			controls[0].disabled = c.scores[score_index] == ARRAY.front()
			controls[1].disabled = c.scores[score_index] == ARRAY.back()
			message += "%s · %s = %d\n− / + swaps adjacent standard scores." % [NAMES[score_index],result.sources[key],s[key]]
		"skills":
			controls[1].text = "%d left   ·   Page %d/%d" % [limit-c.skills.size(),page+1,pages]
			if not message:
				message = "Choose %d class skills. Green skills come from race or origin." % limit
		"features":
			for n in controls.size():
				frame.decorate(controls[n],(tab == "traits") == (n == 0),15)
			if not message:
				message = rules.items[c.style].detail if tab=="style" else "Tap a trait to read its description."
		"spells":
			controls[1].text = "Cantrips %d/%d" % [c.cantrips.size(),rules.cantrip_count(c)]
			controls[2].text = "%s %d/%d" % [rules.spell_label(c),c.prepared.size(),s.Prepared]
			frame.decorate(controls[1],tab=="cantrips",14)
			frame.decorate(controls[2],tab=="prepared",14)
			controls[0].visible = pages > 1
			controls[3].visible = pages > 1
			if not message:
				message = "Choose %d %s." % [limit,"cantrips" if tab == "cantrips" else "spells"]
			if pages > 1:
				message = "Page %d/%d · " % [page+1,pages] + message
		"gear":
			if s.has("Attack"):
				message = "Attack %+d   ·   %s   ·   AC %d\n%s" % [s.Attack,result.damage,s.AC,rules.items[c.gear].detail]
			else:
				message = "Select equipment for your " + rules.items[c["class"]].name + "."
	if invalid.size():
		message = "Tap red choices to remove them. Check the other page if needed."
	info.text = message
	var font = info.get_theme_font("font")
	var width = maxf(300,frame.size.x - 18)
	for fs in ([13,12] if compact else [14,13,12]):
		info.add_theme_font_size_override("font_size",fs)
		if font.get_multiline_string_size(message,HORIZONTAL_ALIGNMENT_CENTER,width,fs).y <= info.custom_minimum_size.y:
			break
	for i in tiles.size():
		var b = tiles[i]
		b.visible = i < count
		if b.visible:
			var item = entries[page*6+i]
			var selected := false
			match stage:
				"scores": selected = i == score_index
				"skills": selected = item in c.skills
				"gear": selected = c.gear == item.id
				"features": selected = tab == "style" and c.style == item.id
				"spells": selected = item.id in c[tab]
			frame.decorate(b,selected)
			b.set_meta("selected",selected)
			b.queue_redraw()

func paint(b,i):
	if i >= count:
		return
	var item = entries[page*6+i]
	var w = b.size.x
	var mid = round(w/2)
	var title := ""
	var subtitle := ""
	var color = frame.IVORY
	var texture = ART
	var icon := 0
	match stage:
		"scores":
			texture = frame.ICONS
			icon = i
			title = "%s   %d" % [item,c.scores[i]]
			subtitle = "Base score"
		"skills":
			texture = frame.ICONS
			icon = rules.pack.attributes.find(rules.pack.skills[item])
			var glyphs = {"Athletics":0,"Acrobatics":12,"Arcana":3,"History":14,"Insight":17,"Religion":10,"Perception":17,"Stealth":11,"Survival":1,"Investigation":17,"Animal Handling":19,"Medicine":15,"Intimidation":16}
			if item in glyphs:
				texture = ART
				icon = glyphs[item]
			title = item
			subtitle = rules.pack.skills[item]
			if item in granted:
				subtitle = "Granted"
				color = GREEN
			if item in invalid:
				color = RED
				subtitle = "Remove"
		"spells","gear":
			icon = int(item.icon)
			title = item.name.replace("Longsword & shield","Sword & shield")
			if stage == "spells":
				subtitle = item.detail
				if item.id in invalid:
					color = RED
					subtitle = "Remove"
		"features":
			title = item.name
			if item.icon is String:
				texture = frame.TRAITS
				icon = maxi(0,frame.TRAIT_ICONS.find(item.icon))
			else:
				icon = int(item.icon)
	var unit = texture.get_height()
	var radius = 26 if stage == "gear" else (12 if subtitle else 16)
	if compact:
		radius -= 3
	b.draw_texture_rect_region(texture,Rect2(mid-radius,(12 if compact else 17) if stage == "gear" else (3 if compact else 7),radius*2,radius*2),Rect2(icon*unit,0,unit,unit))
	var font = b.get_theme_default_font()
	var fs := 15
	while fs > 11 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > w-6:
		fs -= 1
	b.draw_string(font,Vector2(2,b.size.y-21 if stage == "gear" else (b.size.y-23 if subtitle else b.size.y-10)),title,HORIZONTAL_ALIGNMENT_CENTER,w-4,fs,color)
	if subtitle:
		b.draw_string(font,Vector2(2,b.size.y-6),subtitle,HORIZONTAL_ALIGNMENT_CENTER,w-4,12,frame.GOLD if color==frame.IVORY else color)
	if b.get_meta("selected",false):
		var p = Vector2(w-14,14)
		b.draw_polyline([p+Vector2(-5,0),p+Vector2(-2,3),p+Vector2(5,-4)],frame.GOLD,2,true)
