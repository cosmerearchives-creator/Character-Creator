extends Control

const Storage = preload("res://core/storage.gd")
const Catalog = preload("res://core/catalog.gd")
const GOLD := Color("e6c487")
const INK := Color("f4efe6")
const MUTED := Color("b1c1d5")
var storage = Storage.new()
var catalog = Catalog.new()
var creator
var unit_mode := false
var other_creator
var other_storage
var updater = preload("res://core/updater.gd").new()
var progress: ProgressBar

func builder():
	return "RTS Unit Builder" if unit_mode else "Create Character"

func library():
	return "Unit Library" if unit_mode else "Character Library"

func switch_mode(units):
	if units==unit_mode:
		return
	if creator:
		creator.banner.hide()
	var current = creator
	creator = other_creator
	other_creator = current
	var store = storage
	storage = other_storage if other_storage else Storage.new(store.root.path_join("units"))
	other_storage = store
	writable = storage.prepare()==OK
	unit_mode = units

var page := "Home"
var box := VBoxContainer.new()
var scroll := ScrollContainer.new()
var writable := false

func _ready():
	writable = storage.prepare() == OK
	catalog.reload(storage.root.path_join("packs"))
	add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center := CenterContainer.new()
	center.size_flags_horizontal = SIZE_EXPAND_FILL
	center.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.add_child(center)
	center.add_child(box)
	box.add_theme_constant_override("separation", 12)
	resized.connect(layout)
	layout()
	updater.changed.connect(updates_changed)
	updater.progressed.connect(func():
		if is_instance_valid(progress):
			progress.value = updater.percent)
	show_page("Home")
	add_child(updater)

func updates_changed():
	if page == "Check for Updates" or (page == "Home" and updater.state in ["found","ready"]):
		show_page(page)

func unsaved() -> bool:
	return [creator,other_creator].any(func(item):return item and item.c != item.last_saved)

func updates():
	label("Installed version " + updater.current)
	if updater.message:
		label(updater.message,19,GOLD)
	match updater.state:
		"found","failed","ready","downloading":
			if updater.release.size():
				label("%s   ·   %d MB" % [updater.release.name,ceili(updater.release.size/1048576.0)],16,INK)
	match updater.state:
		"idle","current":
			action("Check now",updater.check,true)
		"failed":
			if updater.release.size():
				action("Download again",updater.download,true)
			action("Check now",updater.check)
		"found":
			if updater.release.notes:
				label(updater.release.notes,14)
			action("Download update",updater.download,true)
		"downloading":
			progress = ProgressBar.new()
			progress.custom_minimum_size.y = 30
			progress.value = maxi(0,updater.percent)
			box.add_child(progress)
			action("Cancel",updater.cancel)
		"ready":
			if unsaved():
				label("You have unsaved edits. Save them before installing.",16,GOLD)
			label("Android will ask you to approve the install. The first time, it may also ask you to allow installs from this app. Saved characters stay on this device.",15)
			action("Install update",updater.install,true)
	var toggle := CheckButton.new()
	toggle.text = "Check when the app opens"
	toggle.custom_minimum_size.y = 52
	toggle.add_theme_font_size_override("font_size",16)
	toggle.button_pressed = updater.automatic()
	toggle.toggled.connect(updater.set_automatic)
	box.add_child(toggle)
	action("View releases on GitHub",OS.shell_open.bind(updater.PAGE))
	label("Checks contact GitHub only. No character data is sent.",13)

func layout():
	var inset := Vector2(22, 26)
	if OS.get_name() == "Android":
		var safe := DisplayServer.get_display_safe_area()
		var screen := DisplayServer.screen_get_size()
		if safe.has_area():
			inset += Vector2(safe.position.max(screen - safe.end)) * size / Vector2(screen)
	if creator and creator.banner.visible:
		inset -= Vector2(14,18)
		creator.banner.arrange(inset,size - inset*2,scroll)
	else:
		scroll.position = inset
		scroll.size = size - inset * 2
	box.custom_minimum_size.x = minf(430, scroll.size.x - 10)
	queue_redraw()

func _draw():
	if page in [builder(),library()]:
		draw_rect(Rect2(Vector2.ZERO,size),Color("090a10"))
		return
	var middle := size * 0.5
	for i in range(48, 0, -1):
		draw_circle(Vector2(middle.x, size.y * 0.22), size.y * i / 64.0, Color("467582", 0.009))
	for x in [10.0, size.x - 10]:
		draw_line(Vector2(x, 12), Vector2(x, size.y - 12), Color("756044"), 1)

func emblem(canvas: Control):
	var c := canvas.size / 2
	for radius in [27, 32]:
		draw_ring(canvas, c, radius)
	for i in 8:
		var direction := Vector2.UP.rotated(i * PI / 4)
		var side := direction.orthogonal() * 5
		var tip := direction * (39 if i % 2 == 0 else 21)
		canvas.draw_colored_polygon([c + side, c + tip, c], GOLD)
		canvas.draw_colored_polygon([c - side, c + tip, c], Color("97754e"))
	canvas.draw_circle(c, 5, Color("19283a"))

func draw_ring(canvas: Control, c: Vector2, radius: int):
	canvas.draw_arc(c, radius, 0, TAU, 96, Color("ae9060"), 1.2, true)

func label(value: String, font_size := 17, color := MUTED):
	var line := Label.new()
	line.text = value
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", color)
	box.add_child(line)

func action(title: String, destination, primary := false):
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 58
	button.add_theme_font_size_override("font_size", 19)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(9)
		style.set_border_width_all(1)
		style.border_color = GOLD if primary or state != "normal" else Color("47596d")
		style.bg_color = GOLD if primary else Color("192639")
		if state == "pressed":
			style.bg_color = style.bg_color.darkened(0.18)
		button.add_theme_stylebox_override(state, style)
		button.add_theme_color_override("font_" + ("color" if state == "normal" else state + "_color"), Color("101929") if primary else INK)
	button.pressed.connect(destination if destination is Callable else show_page.bind(destination))
	box.add_child(button)
	return button

func show_page(destination: String):
	box.add_theme_constant_override("separation",12)
	if destination in ["RTS Unit Builder","Unit Library","Character Library","Create Character"]:
		switch_mode(destination in ["RTS Unit Builder","Unit Library"])
	page = destination
	queue_redraw()
	for node in box.get_children():
		box.remove_child(node)
		node.queue_free()
	scroll.scroll_vertical = 0
	if page == builder() and catalog.packs.has("srd.2014"):
		if not creator:
			creator = preload("res://ui/creator.gd").new(self,catalog.packs["srd.2014"])
		creator.draw_page()
		return
	if creator:
		creator.banner.hide()
	layout()
	var mark := Control.new()
	mark.custom_minimum_size.y = 84
	mark.draw.connect(emblem.bind(mark))
	box.add_child(mark)
	label("Character Creator" if page == "Home" else page, 31, INK)
	if page == library():
		mark.custom_minimum_size.y = 0
		mark.hide()
		box.get_child(-1).add_theme_color_override("font_color",GOLD)
	if not writable:
		label("Local storage is unavailable.", 16, GOLD)
	match page:
		"Home":
			label("F A N T A S Y    •    R P G", 14, GOLD)
			box.add_child(HSeparator.new())
			if updater.state in ["found","ready"]:
				action("Update to " + updater.release.version,"Check for Updates",true)
			for title in ["Create Character", "Character Library", "RTS Unit Builder", "Unit Library", "Content Editor", "Settings", "Check for Updates"]:
				action(title, title, title == "Create Character")
		"Create Character","RTS Unit Builder":
			label("RULESETS", 15, GOLD)
			for pack in catalog.packs.values():
				if pack.stages.size():
					label(pack.name, 23, INK)
					label("%d stages planned · Creation coming in Phase 2" % pack.stages.size())
			if catalog.packs.is_empty():
				label("No rulesets available. Check the Content Editor.")
		"Character Library","Unit Library":
			if writable:
				box.add_child(preload("res://ui/library.gd").new(self))
		"Content Editor":
			label("LOADED PACKS", 15, GOLD)
			for pack in catalog.packs.values():
				label("%s · v%d" % [pack.name, pack.version])
			for issue in catalog.issues:
				label(issue, 16, GOLD)
			label("Pack editing will be available in Phase 4.")
		"Settings":
			label("Storage · Local to this device")
			label("Display · Portrait")
			label("Level and spell data adapted from 5e-bits/5e-database (2014)\n"+catalog.packs.get("srd.2014",{}).get("credits",""),13)
			label("Includes material adapted from the System Reference Document 5.1 by Wizards of the Coast LLC, https://media.wizards.com/2023/downloads/dnd/SRD_CC_v5.1.pdf under CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ . Descriptions condensed and starter choices curated.",14)
		"Check for Updates":
			updates()
	if page != "Home":
		action("Back to Menu", "Home")

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if page == builder() and creator and creator.expanded:
			creator.toggle()
		elif page == "Home":
			get_tree().quit()
		else:
			show_page("Home")


func open_draft(record):
	if creator:
		creator.banner.queue_free()
		creator = null
	show_page(builder())
	if record and creator:
		creator.draft_id = record.id
		creator.c = record.choices.duplicate(true)
		creator.c.level = int(creator.c.level)
		creator.c.scores = creator.c.scores.map(func(n): return int(n))
		creator.rules.c = creator.c
		creator.saved_status = record.get("status","draft")
		creator.last_saved = creator.c.duplicate(true) if FileAccess.file_exists(storage.root.path_join("characters").path_join(record.id+".json")) else {}
		creator.go("sheet")
