extends SceneTree

const Catalog = preload("res://core/catalog.gd")
const Storage = preload("res://core/storage.gd")
var failures := 0

func check(condition: bool, message: String):
	if not condition:
		push_error(message)
		failures += 1

func _initialize():
	run.call_deferred()

func tap_card(card):
	var point = card.get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
		await process_frame
	await process_frame

func check_trait_layout(main):
	var grid = main.box.get_child(0)
	var strip = main.box.get_child(1)
	var label = main.box.get_child(2)
	var initial = [grid.get_global_rect(),strip.get_global_rect(),label.get_global_rect()]
	for tile in strip.get_children():
		await tap_card(tile)
		await process_frame
		check(initial == [grid.get_global_rect(),strip.get_global_rect(),label.get_global_rect()], "Fixed frames for " + tile.text)
		check(not main.scroll.get_v_scroll_bar().visible,"No scroll for " + tile.text)
		check(label.get_visible_line_count() == label.get_line_count(),"All lines visible for " + tile.text)

func panel_for(main,stage):
	main.creator.go(stage)
	for i in 4:
		await process_frame
	return main.box.get_child(0)

func check_choices(main):
	root.size = Vector2i(400,800)
	main.size = Vector2(400,800)
	var ui = main.creator
	var c = ui.c
	var before = c.duplicate(true)
	c["class"] = "fighter"
	c.race = "human"
	c.background = "acolyte"
	c.skills = []
	c.gear = "blade"
	c.style = "defense"
	var p = await panel_for(main,"scores")
	await tap_card(p.tiles[2])
	await tap_card(p.controls[1])
	check(c.scores == [15,13,14,12,10,8],"Raise CON by swapping DEX")
	check(ui.banner.stats.get_child(0).get_child(3).get_child(1).text == "15","Bonus in sidebar")
	await tap_card(p.controls[0])
	check(c.scores == before.scores,"Reverse swap")
	await tap_card(p.controls[2])
	var sorted = c.scores.duplicate()
	sorted.sort()
	check(sorted == p.ARRAY,"Shuffle preserves standard array")
	await tap_card(p.controls[3])
	check(c.scores == before.scores,"Reset scores")
	p = await panel_for(main,"skills")
	await tap_card(p.tiles[0])
	check(c.skills.is_empty() and "Acolyte" in p.info.text,"Granted skills are read only")
	await tap_card(p.tiles[2])
	await tap_card(p.tiles[4])
	await tap_card(p.tiles[3])
	check(c.skills == ["Acrobatics","Athletics"] and "0 left" in p.controls[1].text,"Class skill cap")
	await tap_card(p.controls[2])
	check(p.page == 1,"Page skills")
	p = await panel_for(main,"features")
	await tap_card(p.controls[1])
	await tap_card(p.tiles[1])
	check(c.style == "dueling" and ui.rules.calculate(c).stats.Damage == 5,"Fighting style applies")
	p = await panel_for(main,"gear")
	var rect = p.grid.get_global_rect()
	await tap_card(p.tiles[2])
	check(c.gear == "bow" and ui.rules.calculate(c).stats.AC == 13,"Bow and leather armor")
	await tap_card(p.tiles[0])
	check(p.grid.get_global_rect() == rect,"Equipment frame stays fixed")
	c["class"] = "wizard"
	p = await panel_for(main,"skills")
	check(p.invalid.size() == 2,"Old fighter skills flagged")
	await tap_card(p.tiles[0])
	check(c.skills.size() == 1,"Remove incompatible skill")
	p = await panel_for(main,"spells")
	for i in 4:
		await tap_card(p.tiles[i])
	check(c.cantrips.size() == 3,"Cantrip cap")
	await tap_card(p.controls[2])
	for i in 3:
		await tap_card(p.tiles[i])
	check(c.prepared.size() == 2 and c.cantrips.size() == 3,"Separate preparation cap")
	c.level = 3
	p = await panel_for(main,"spells")
	await tap_card(p.controls[2])
	await tap_card(p.controls[3])
	await tap_card(p.tiles[2])
	check("spell_misty_step" in c.prepared,"Higher tier on second page")
	c.level = 1
	p = await panel_for(main,"spells")
	await tap_card(p.controls[2])
	check("spell_misty_step" in p.invalid,"Unavailable spells flagged")
	await tap_card(p.tiles[0])
	check("spell_misty_step" not in c.prepared,"Remove unavailable spell")
	c.clear()
	c.merge(before)

const Heroes = preload("res://core/heroes.gd")

func check_looks(main):
	var ui = main.creator
	var previous = ui.c.duplicate(true)
	ui.c["class"]="paladin"
	ui.c.race="human"
	var stats = ui.rules.calculate(ui.c).stats
	ui.go("appearance")
	for i in 4:
		await process_frame
	var wardrobe = main.box.get_child(0)
	await tap_card(wardrobe.choices[0][0])
	check(ui.banner.avatar.look.head == "crop","Head switch")
	wardrobe.show_tab(1)
	wardrobe.select("suit","mystic")
	wardrobe.show_tab(2)
	wardrobe.select("hair","frost")
	wardrobe.select("cloth","pine")
	wardrobe.select("skin","bronze")
	wardrobe.show_tab(3)
	var avatar = ui.banner.avatar
	var race_before = ui.c.race
	ui.c.race = "human"
	wardrobe.show_tab(3)
	wardrobe.choices[0][0].pressed.emit()
	check(not avatar.tunic.visible and avatar.body.texture==avatar.BODIES,"Base only")
	wardrobe.choices[1][0].pressed.emit()
	var placement = avatar.tunic.transform
	for id in ["human","high","half_elf","tiefling"]:
		ui.c.race = id
		avatar.apply(ui.c)
		check(avatar.tunic.visible and avatar.tunic.transform==placement and avatar.body.texture==avatar.BODIES,"Shared garment "+id)
		check(avatar.features[0].visible==(id!="human"),"Race features "+id)
		check(avatar.look.skin=="bronze" and avatar.look.cloth=="pine","Independent colors")
	ui.c.race = "hill"
	avatar.apply(ui.c)
	check(avatar.tunic.visible and avatar.tunic.scale.y<0.81,"Stocky fit")
	ui.c.race = race_before
	avatar.apply(ui.c)
	var expected = ui.c.look.duplicate(true)
	check(ui.rules.calculate(ui.c).stats == stats,"Looks are cosmetic")
	var record = Heroes.make(ui.rules,ui.draft_id,"draft")
	var imported = Heroes.decode(JSON.stringify(record),ui.rules.pack)
	check(imported.choices.look == expected and expected.suit=="ranger","Preserve look through JSON")
	imported.choices.race = "high"
	avatar.apply(imported.choices)
	check(avatar.tunic.visible and avatar.look==expected,"Restore armor after fallback")
	ui.c.race = "human"
	var regions = []
	for id in avatar.FITS:
		wardrobe.change_fit(id)
		check(avatar.look.fit==id and avatar.look.suit=="base","Select "+id)
		check(avatar.body.region_rect not in regions,"Distinct body "+id)
		regions.append(avatar.body.region_rect)
		check(wardrobe.choices.any(func(entry):return entry[2]=="phoenix") == (id=="fantasy_f"),"Plate fit "+id)
	wardrobe.select("suit","phoenix")
	var saved_plate = Heroes.make(ui.rules,ui.draft_id,"draft")
	var restored = Heroes.decode(JSON.stringify(saved_plate),ui.rules.pack)
	check(restored.choices.look.fit=="fantasy_f" and restored.choices.look.suit=="phoenix","Plate fit saved")
	ui.c.race = "high"
	for job in ui.rules.options("class",ui.c):
		ui.c["class"] = job.id
		avatar.apply(ui.c)
		check(avatar.phoenix.visible == (job.id=="paladin"),"Phoenix restriction "+job.id)
	ui.c["class"] = "paladin"
	avatar.apply(ui.c)
	check(avatar.phoenix.visible and not avatar.tunic.visible,"Plate restored after class change")
	for id in avatar.STANDARD_FEATURES:
		ui.c.race = id
		for fit in avatar.FITS:
			ui.c.look.fit = fit
			for tier in avatar.Sets.ART:
				ui.c.look.suit = tier
				avatar.apply(ui.c)
				check(avatar.body.texture==avatar.Sets.ART[tier][0] and avatar.look.fit==fit,"Outfit "+id+fit+tier)
	for job in ui.rules.options("class",ui.c):
		ui.c["class"]=job.id
		avatar.apply(ui.c)
		check(avatar.weapon.visible and avatar.allowed(avatar.look.suit,job.id),"Class fit and weapon "+job.name)
	wardrobe.toggle_weapon()
	check(not avatar.weapon.visible,"Hide class weapon")
	imported.choices.look.head = "unknown"
	check(ui.banner.avatar.resolve(imported.choices).head != "unknown","Unknown art fallback")
	ui.c.clear()
	ui.c.merge(previous)
	ui.look_tab = 0
	ui.go("race")

func check_library(main,store):
	var ui = main.creator
	var pack = ui.rules.pack
	for i in 40:
		var roll = Heroes.Rules.new(pack)
		roll.c.level = 1 + i%3
		Heroes.roll(roll,"all")
		check(roll.calculate(roll.c).issues.is_empty(),"Random build is legal")
		var sample = Heroes.make(roll,Heroes.new_id(),"complete")
		var imported = Heroes.decode(JSON.stringify(sample),pack)
		check(imported.id != sample.id and imported.status == "complete","Import fresh id")
		check(Heroes.restore(imported,pack).calculate(imported.choices).issues.is_empty(),"Restore generated build")
	var study = preload("res://core/five.gd").new(pack)
	check(study.options("race",study.c).size()==9 and study.options("class",study.c).size()==12,"Roster")
	for job in study.options("class",study.c):
		for race in study.options("race",study.c):
			for level in [1,2,3]:
				study.c["class"] = job.id
				study.c.race = race.id
				study.c.level = level
				for key in ["background","gear","skills","spells","identity"]:
					Heroes.roll(study,key)
				var result = study.calculate(study.c)
				check(result.issues.is_empty(),job.name+" "+race.name+" "+str(result.issues))
				var record = Heroes.make(study,"hero_test","complete")
				check(Heroes.restore(record,pack)!=null,"Restore "+job.name)
				check(Heroes.sections(study).has("Spells")==study.casting(study.c),"Spell tab")
	study.c.level = 1
	study.c.race = "high"
	study.c.background = "acolyte"
	study.c["class"] = "rogue"
	check(study.skill_count(study.c)==4 and "Perception" not in study.skills_for(study.c),"Rogue and elf skills")
	study.c["class"] = "paladin"
	check(not study.casting(study.c),"No first level paladin spells")
	study.c.level = 2
	check(study.casting(study.c) and study.cantrip_count(study.c)==0,"Paladin spell unlock")
	study.c["class"] = "sorcerer"
	study.c.cantrips = ["spell_eldritch_blast","spell_mage_hand","spell_light","spell_fire_bolt"]
	check("Replace Eldritch Blast." in study.calculate(study.c).issues,"Class spell restrictions")
	var old = Heroes.make(ui.rules,ui.draft_id,"draft")
	old.erase("modified")
	check(Heroes.restore(old,pack) != null,"Alpha 6 save")
	old.version = 999
	check(Heroes.decode(JSON.stringify(old),pack).is_empty(),"Reject unknown content revision")
	check(Heroes.decode("{",pack).is_empty(),"Reject broken JSON")
	check(store.remove_record("../unsafe") == ERR_INVALID_PARAMETER,"No path escapes")
	ui.go("identity")
	var profile = main.box.get_child(0)
	profile.choose(1)
	profile.body.get_child(2).pressed.emit()
	check(not ui.c.personality.is_empty(),"Add motive")
	profile.choose(2)
	profile.body.get_child(1).pressed.emit()
	check(not ui.c.story.is_empty(),"Add story")
	ui.c.name = "Alara"
	ui.c.story = "<script>alert(1)</script>\nOne & two"
	ui.c["class"] = "fighter"
	ui.c.background = "acolyte"
	ui.c.gear = "blade"
	ui.c.skills = ["Perception","Athletics"]
	ui.go("sheet")
	profile = main.box.get_child(0)
	for i in 4:
		profile.choose(i)
		check(profile.body.get_child_count() > 3,"Review tab " + str(i))
	var html = Heroes.printable(ui.rules,true)
	check("&lt;script&gt;" in html and "One &amp; two" in html and "<script>alert" not in html,"Escape print data")
	ui.banner.forward.pressed.emit()
	check(store.records().size() == 1 and store.records()[0].status == "complete","Finish replaces draft")
	main.show_page("Character Library")
	var library = main.box.get_child(2)
	await process_frame
	await process_frame
	check(library.cards[0].panel.visible,"First record visible")
	var finished = store.records()[0]
	main.open_draft(finished)
	check(main.creator.c.story == ui.c.story and main.creator.saved_status == "complete","Reopen completed story")
	main.creator.c.name = "Alara Vale"
	main.creator.save()
	check(store.records().size() == 1 and store.records()[0].name == "Alara Vale" and store.records()[0].status == "complete","Edit completed record in place")
	main.show_page("Character Library")
	library = main.box.get_child(2)
	await process_frame
	await process_frame
	check(main.box.size.x <= main.scroll.size.x,"Library fits")
	library.duplicate_record(store.records()[0])
	check(store.records().size() == 2,"Duplicate")
	library.search.text = "copy"
	library.apply_filter()
	check(library.cards.filter(func(row):return row.panel.visible).size() == 1,"Search by name")
	library.filter.select(1)
	library.apply_filter()
	check(library.cards.all(func(row):return not row.panel.visible),"Draft filter")
	var record = store.records()[0]
	library.export(record,true)
	library.export(record,false)
	library.paste()
	library.import_text(JSON.stringify(record))
	check(store.records().size() == 3,"Import without overwrite")
	library.remove_record(record)
	check(store.records().size() == 2,"Delete only selected record")
	library.generate()
	check(main.creator.rules.calculate(main.creator.c).issues.is_empty(),"Library generator")

func run():
	var store = Storage.new("user://test_" + str(Time.get_ticks_usec()))
	check(store.prepare() == OK, "Create folders")
	var record := {"schema":1,"id":"hero","name":"Éowyn","ruleset":"srd.2014","choices":{"level":2}}
	check(store.save_record(record) == OK, "Write draft")
	record.name = "Aster"
	check(store.save_record(record) == OK, "Replace draft")
	var loaded = Storage.new(store.root).records()
	check(loaded.size() == 1 and loaded[0].name == "Aster" and loaded[0].choices.level == 2, "Reopen draft")
	record.id = "../escape"
	check(store.save_record(record) == ERR_INVALID_DATA, "Reject unsafe paths")
	var catalog = Catalog.new()
	var folder = store.root + "/packs"
	catalog.reload(folder)
	check(catalog.packs.has("srd.2014") and catalog.packs["srd.2014"].stages[0].id == "race", "Built-in manifest")
	var pack = catalog.packs["srd.2014"].duplicate(true)
	pack.stages.append(pack.stages[0])
	check(Catalog.validate(pack) != "", "Duplicate stage")
	pack.stages.clear()
	for key in ["srd.2014","missing","addon","cycle"]:
		pack.id = key
		pack.requires = [{"missing":"unknown","cycle":"cycle"}.get(key,"srd.2014")]
		var file := FileAccess.open(folder + "/" + key + ".json", FileAccess.WRITE)
		file.store_string(JSON.stringify(pack))
		file.close()
	catalog.reload(folder)
	check(catalog.packs.size() == 2 and catalog.packs.has("addon") and catalog.issues.size() == 3, "Dependencies and built-in priority")
	for dir in [folder, store.root + "/characters"]:
		for filename in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + filename)
		DirAccess.remove_absolute(dir)
	DirAccess.remove_absolute(store.root)
	var rules = preload("res://core/five.gd").new(catalog.packs["srd.2014"])
	var c = rules.c
	var stats = rules.calculate(c).stats
	check(stats.HP == 12 and stats.AC == 19 and stats.Attack == 5 and stats.Damage == 3,"Fighter defaults")
	c.race = "hill"
	c.level = 3
	c.skills = ["Athletics","Perception"]
	c.name = "Tara"
	stats = rules.calculate(c).stats
	check(stats.HP == 31 and stats.Passive == 12 and stats["CHA save"] == -1,"Dwarf progression")
	check(rules.calculate(c).issues.is_empty() and rules.stages().size() == 10,"Complete fighter")
	c["class"] = "wizard"
	check(not rules.calculate(c).stats.has("Attack") and rules.stages().size() == 11,"Invalid gear")
	c.gear = "knife"
	c.skills = ["Arcana","History"]
	c.cantrips = ["spell_light","spell_fire_bolt","spell_mage_hand"]
	c.prepared = ["spell_misty_step","spell_sleep","spell_shield","spell_identify"]
	stats = rules.calculate(c).stats
	check(stats["Save DC"] == 11 and stats.Prepared == 4 and rules.calculate(c).issues.is_empty(),"Wizard")
	c.level = 1
	check(rules.calculate(c).issues.size() == 3,"Lost spell access")
	var main = load("res://ui/main.tscn").instantiate()
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root.add_child(main)
	for viewport in [Vector2(360,800),Vector2(412,915),Vector2(400,640)]:
		root.content_scale_size = Vector2i.ZERO
		root.size = Vector2i(viewport)
		main.size = viewport
		await process_frame
		await process_frame
		check(main.size == viewport and main.box.size.x <= main.scroll.size.x, "Fit " + str(viewport))
		for index in range(4,9):
			var button = main.box.get_child(index)
			check(button.size.y >= 48, "Tap target")
			var title = button.text
			button.pressed.emit()
			check(main.page == title, "Navigate " + title)
			if index == 4:
				var creator = main.creator
				check(creator.stage == "race" and creator.c.level == 1, "Race first")
				for job in ["fighter","wizard"]:
					creator.pick("class",job)
					creator.go("identity")
					for expected in ["appearance","sheet"]:
						creator.banner.forward.pressed.emit()
						check(creator.stage == expected,job + " next " + expected)
					for expected in ["appearance","identity"]:
						creator.banner.back.pressed.emit()
						check(creator.stage == expected,job + " back " + expected)
				for step in creator.rules.stages():
					creator.go(step.id)
					await process_frame
					await process_frame
					check(main.box.size.x <= main.scroll.size.x, "Fit " + step.id)
					var frame = creator.banner
					check(frame.forward.global_position.y >= main.scroll.global_position.y + main.scroll.size.y, "Fixed footer")
					check(frame.forward.global_position.y + frame.forward.size.y <= viewport.y, "Footer on screen")
					if step.id != "sheet":
						var list = frame.stats.get_child(0)
						check(list.get_child_count() == 14, "Six abilities and five derived stats")
						for stat_row in list.get_children():
							check(frame.stats.get_global_rect().encloses(stat_row.get_global_rect()), "No overflow in " + stat_row.get_child(0).text)
						check(frame.stats.global_position.y + frame.stats.size.y <= main.scroll.global_position.y,"Stats clear of choices")
					if step.id == "race":
						var original_cards = main.box.get_child(0)
						for target in [1,0,1,1,0]:
							var cards = main.box.get_child(0)
							await tap_card(cards.get_child(target))
							check(creator.stage == "race" and creator.c.race == ["human","hill"][target],"Hit test race card " + str(target))
							check(is_instance_valid(original_cards) and original_cards == main.box.get_child(0),"Keep the race picker mounted")
							for card in main.box.get_child(0).get_children().slice(0,2):
								check(card.is_visible_in_tree() and not card.disabled and main.scroll.get_global_rect().encloses(card.get_global_rect()),"Both cards remain available")
						await tap_card(frame.arrows[1])
						await tap_card(original_cards.get_child(2))
						check(creator.c.race == "high" and creator.stage=="race","Browse next pair")
						await tap_card(frame.arrows[0])
						var old_region = frame.avatar.head.region_rect
						main.box.get_child(0).get_child(1).pressed.emit()
						check(creator.c.race == "hill" and frame.avatar.head.region_rect != old_region,"Portrait switches")
						var rows = frame.stats.get_child(0)
						check(rows.get_child(3).get_child(2).text == "(+2)" and rows.get_child(1).get_child(2).text == "", "Only dwarf bonuses shown")
						check(creator.stage == "race" and frame.steps.get_child(1).disabled,"Wait for Next")
						var traits = main.box.get_child(1)
						check(traits.get_child(0).text == "Darkvision","Named traits")
						traits.get_child(0).pressed.emit()
						check("60 feet" in main.box.get_child(2).text,"Trait explanation")
						frame.forward.pressed.emit()
						var totals = frame.stats.get_child(0)
						for n in range(1,7):
							check(totals.get_child(n).get_child_count() == 2,"Only totals after Race")
							var tint = totals.get_child(n).get_child(1).get_theme_color("font_color")
							check(tint == (Color("b5e580") if n in [3,5] else frame.IVORY),"Dwarf boosts only")
						var lowered = creator.rules.calculate(creator.c)
						lowered.stats.STR -= 1
						frame.populate_stats(lowered)
						check(frame.stats.get_child(0).get_child(1).get_child(1).get_theme_color("font_color") == Color("ed9984"),"Reduced score")
						frame.back.pressed.emit()
						main.box.get_child(0).get_child(0).pressed.emit()
						check(creator.stage == "race" and creator.c.race == "human","Switch back without advancing")
						frame.forward.pressed.emit()
						check(creator.stage == "background","Next advances")
						frame.back.pressed.emit()
						rows = frame.stats.get_child(0)
						for n in range(1,7):
							check(rows.get_child(n).get_child(2).text == "(+1)", "Human bonuses refresh")
				creator.go("race")
				await process_frame
				await process_frame
				for kind in ["race","background","class"]:
					if kind != "race":
						await tap_card(creator.banner.forward)
					await process_frame
					check(creator.stage == kind,"Navigate into " + kind)
					var cards = main.box.get_child(0)
					for target in [1,0,1]:
						var card = cards.get_child(target)
						check(main.scroll.get_global_rect().encloses(card.get_global_rect()),"Visible " + kind)
						await tap_card(card)
						check(creator.stage == kind and creator.c[kind] == creator.rules.options(kind,creator.c)[target].id,"Select " + kind)
						check(cards == main.box.get_child(0),"Stable card grid")
						await check_trait_layout(main)
					var before = main.box.get_child(2).text
					await tap_card(main.box.get_child(1).get_child(0))
					check(main.box.get_child(2).text != before,"Show trait explanation")
				creator.toggle()
				creator.toggle()
				creator.go("race")
			if index == 4:
				main.creator.banner.forward.pressed.emit()
				check(main.creator.stage == "background","Next stage")
				main.creator.banner.back.pressed.emit()
				check(main.creator.stage == "race","Previous stage")
				main.creator.banner.menu.pressed.emit()
			else:
				main.box.get_child(-1).pressed.emit()
			check(main.page == "Home", "Return")
	await check_choices(main)
	await check_looks(main)
	var editor = main.creator
	var pack_data = editor.rules.pack
	for i in 3:
		var extra = editor.rules.items.acolyte.duplicate(true)
		extra.id = "test_" + str(i)
		extra.name = "Test " + str(i)
		editor.rules.items[extra.id] = extra
		pack_data.entries.append(extra)
	editor.go("background")
	await process_frame
	await process_frame
	var pager = editor.banner.arrows
	var last = editor.option_buttons.size()-1
	await tap_card(pager[0])
	check(editor.page_index == floori(last/2.0) and editor.c.background == "seeker","Browse without selecting")
	await tap_card(main.box.get_child(0).get_child(last))
	check(editor.c.background == "test_2","Choose from partial last page")
	await tap_card(pager[1])
	check(editor.page_index == 0,"Wrap to first page")
	await tap_card(main.box.get_child(0).get_child(0))
	check(editor.c.background == "acolyte","Return to original catalog")
	for i in 3:
		pack_data.entries.pop_back()
		editor.rules.items.erase("test_" + str(i))
	main.show_page("Home")
	main.storage = store
	store.prepare()
	main.creator.c.name = "Test hero"
	main.creator.save()
	main.show_page("Character Library")
	var open = main.box.find_children("*","Button",true,false).filter(func(n):return n.text=="Open draft")
	check(open.size() == 1, "Draft accepted")
	if open.size():
		open[0].pressed.emit()
		check(main.creator.stage == "sheet" and main.creator.c.name == "Test hero","Reopen saved choices")
	await check_library(main,store)
	for filename in DirAccess.get_files_at(store.root + "/characters"):
		DirAccess.remove_absolute(store.root + "/characters/" + filename)
	for suffix in ["/characters","/packs",""]:
		DirAccess.remove_absolute(store.root + suffix)
	print("Creator checks completed. Failures = ", failures)
	quit(failures)
