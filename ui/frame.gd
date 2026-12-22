extends Control

const ART = preload("res://ui/heroes.png")
const GOLD = Color("f5d393")
const IVORY = Color("fff0d4")
const SHORT = {"rules":"Level","race":"Race","appearance":"Looks","background":"Origin","class":"Class","scores":"Scores","skills":"Skills","features":"Traits","spells":"Spells","gear":"Gear","identity":"Story","sheet":"Review"}
const TITLES = {"rules":"Select Your Level","race":"Select Your Race","class":"Select Your Class","background":"Select Your Background","gear":"Select Equipment"}
var owner_ui
var rail := ScrollContainer.new()
var steps := VBoxContainer.new()
var portrait := TextureRect.new()
var stats := Button.new()
var title := Label.new()
var section := Label.new()
var back := Button.new()
var forward := Button.new()
var menu := Button.new()
var save := Button.new()
var selected: Button
var serif := SystemFont.new()

func style(active := false):
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("452709") if active else Color("0c0d13fa")
	panel.border_color = Color("ffca65") if active else Color("795735")
	panel.set_border_width_all(2 if active else 1)
	panel.set_corner_radius_all(6)
	if active:
		panel.shadow_color = Color("e59a353d")
		panel.shadow_size = 4
	return panel

func decorate(b: Button, active := false, font_size := 15):
	b.add_theme_stylebox_override("normal",style(active))
	b.add_theme_stylebox_override("hover",style(active))
	b.add_theme_stylebox_override("pressed",style(true))
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	b.add_theme_color_override("font_color",IVORY if active else GOLD)
	b.add_theme_font_size_override("font_size",font_size)
	if font_size >= 14:
		b.add_theme_font_override("font",serif)

func _init(controller):
	owner_ui = controller
	serif.font_names = ["Georgia","Noto Serif","Times New Roman","serif"]
	mouse_filter = MOUSE_FILTER_IGNORE
	for node in [portrait,rail,stats,title,section,menu,save,back,forward]:
		add_child(node)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rail.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rail.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	steps.size_flags_horizontal = SIZE_EXPAND_FILL
	rail.add_child(steps)
	for line in [title,section]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_theme_font_override("font",serif)
		line.add_theme_color_override("font_color",IVORY)
	title.text = "Character Creator"
	title.add_theme_font_size_override("font_size",23)
	section.add_theme_font_size_override("font_size",21)
	for b in [menu,save,back,stats]:
		decorate(b,false,16)
	decorate(forward,true,16)
	menu.text = "Menu"
	save.text = "Save"
	menu.pressed.connect(controller.host.show_page.bind("Home"))
	save.pressed.connect(controller.save)
	stats.pressed.connect(controller.toggle)
	back.pressed.connect(move.bind(-1))
	forward.pressed.connect(move.bind(1))

func move(direction):
	var ui = owner_ui
	if ui.expanded:
		ui.toggle()
		return
	var stages = ui.rules.stages()
	var index = stages.find_custom(func(s): return s.id == ui.stage) + direction
	if index < 0:
		ui.host.show_page("Home")
	elif index >= stages.size():
		ui.save()
	else:
		ui.go(stages[index].id)

func draw_number(b,number):
	var center = Vector2(16,24)
	b.draw_circle(center,11,Color("100e11"))
	b.draw_arc(center,11,0,TAU,32,GOLD if b == selected else Color("946f42"),1.3,true)
	b.draw_string(serif,Vector2(4,29),str(number),HORIZONTAL_ALIGNMENT_CENTER,24,14,GOLD)

func art(race,job,face := false):
	var texture := AtlasTexture.new()
	texture.atlas = ART
	var p := Vector2(512 if job == "wizard" else 0,768 if race == "hill" else 0)
	texture.region = Rect2(p + Vector2(136,72 if race == "hill" else 4),Vector2(240,240)) if face else Rect2(p,Vector2(512,768))
	texture.filter_clip = true
	return texture

func update_view(result, stages, index):
	var ui = owner_ui
	var c = ui.c
	portrait.texture = art(c.race,c["class"])
	for child in steps.get_children():
		steps.remove_child(child)
		child.queue_free()
	for i in stages.size():
		var id = stages[i].id
		var b := Button.new()
		b.custom_minimum_size.y = 48
		b.text = SHORT[id]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.draw.connect(draw_number.bind(b,i+1))
		decorate(b,index == i,13)
		for state in ["normal","pressed","hover"]:
			b.get_theme_stylebox(state).content_margin_left = 32
		b.pressed.connect(ui.go.bind(id))
		steps.add_child(b)
		if index == i:
			selected = b
	section.text = "Character Stats" if ui.expanded else TITLES.get(ui.stage,stages[index].name)
	back.text = "‹  Back" if index or ui.expanded else "‹  Menu"
	forward.text = "Close stats" if ui.expanded else ("Next   ·   " + SHORT[stages[index+1].id] + "   ›" if index+1 < stages.size() else "Save draft")
	for child in stats.get_children():
		stats.remove_child(child)
		child.queue_free()
	var values := VBoxContainer.new()
	stats.add_child(values)
	values.set_anchors_and_offsets_preset(PRESET_FULL_RECT,PRESET_MODE_MINSIZE,5)
	values.mouse_filter = MOUSE_FILTER_IGNORE
	values.add_theme_constant_override("separation",0)
	var s = result.stats
	for key in ["Stats","STR","DEX","CON","INT","WIS","CHA","Defense","HP","AC","Speed","More ›"]:
		var row := HBoxContainer.new()
		row.mouse_filter = MOUSE_FILTER_IGNORE
		row.size_flags_vertical = SIZE_EXPAND_FILL
		values.add_child(row)
		var parts = [key]
		if s.has(key):
			parts.append(str(s[key]))
			if result.mods.has(key):
				parts.append("%+d" % result.mods[key])
		for part in parts:
			var line := Label.new()
			line.text = part
			line.add_theme_font_size_override("font_size",13 if parts.size() > 1 else 16)
			if parts.size()==1:
				line.add_theme_font_override("font",serif)
			line.add_theme_color_override("font_color",Color("aede91") if part.begins_with("+") else (GOLD if parts.size()==1 else IVORY))
			line.size_flags_horizontal = SIZE_EXPAND_FILL
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			row.add_child(line)
	visible = true

func arrange(inset: Vector2, area: Vector2, scroll: ScrollContainer):
	position = inset
	size = area
	var w := area.x
	var h := area.y
	var top := 56.0
	var compact: bool = owner_ui.expanded or owner_ui.stage == "sheet"
	var height := 0.0 if compact else clampf(h * 0.45,242,minf(408,w*0.81))
	var side := clampf(w * 0.225,82,118)
	var y := top + height
	for node in [rail,stats,portrait]:
		node.visible = not compact
	menu.position = Vector2.ZERO
	save.position = Vector2(w-54,0)
	menu.size = Vector2(54,48)
	save.size = menu.size
	title.position = Vector2(54,0)
	title.size = Vector2(w-108,48)
	rail.position = Vector2(0,top)
	rail.size = Vector2(side,height)
	stats.position = Vector2(w-side-6,top)
	stats.size = Vector2(side+6,height)
	portrait.position = Vector2(side+2,top)
	portrait.size = Vector2(w-2*side-10,height)
	section.position = Vector2(0,y)
	section.size = Vector2(w,46)
	scroll.position = inset + Vector2(0,y+46)
	scroll.size = Vector2(w,h-y-110)
	back.position = Vector2(0,h-54)
	back.size = Vector2(w*0.37,52)
	forward.position = Vector2(w*0.37+12,h-54)
	forward.size = Vector2(w*0.63-12,52)
	if is_instance_valid(selected):
		rail.set_deferred("scroll_vertical",maxi(0,(selected.get_index()-floori(height/104))*52))
	queue_redraw()

func _draw():
	for y in [52.0,section.position.y+3,section.position.y+43,size.y-60]:
		var x = size.x/2
		draw_line(Vector2(0,y),Vector2(size.x,y),Color("9d7748"))
		for sign_dir in [-1,1]:
			draw_line(Vector2(x+sign_dir*10,y-2),Vector2(x+sign_dir*55,y-2),Color("966537"),1)
			draw_line(Vector2(x+sign_dir*55,y-2),Vector2(x+sign_dir*62,y),GOLD,1)
		draw_colored_polygon([Vector2(x-6,y),Vector2(x,y-3),Vector2(x+6,y),Vector2(x,y+3)],GOLD)
