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
	check(catalog.packs.has("srd.2014") and catalog.packs["srd.2014"].stages.size() == 12, "Built-in manifest")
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
	check(rules.calculate(c).issues.is_empty() and rules.stages().size() == 11,"Complete fighter")
	c["class"] = "wizard"
	check(not rules.calculate(c).stats.has("Attack") and rules.stages().size() == 12,"Invalid gear")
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
				creator.pick("class","wizard")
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
						var old_region = frame.portrait.texture.region
						main.box.get_child(0).get_child(1).pressed.emit()
						check(creator.c.race == "hill" and frame.portrait.texture.region != old_region,"Portrait switches")
						var rows = frame.stats.get_child(0)
						check(rows.get_child(3).get_child(2).text == "(+2)" and rows.get_child(1).get_child(2).text == "", "Only dwarf bonuses shown")
						check(creator.stage == "race" and frame.steps.get_child(2).disabled,"Wait for Next")
						var traits = main.box.get_child(1)
						check(traits.get_child(0).text == "Darkvision","Named traits")
						traits.get_child(0).pressed.emit()
						check("60 feet" in main.box.get_child(2).text,"Trait explanation")
						main.box.get_child(0).get_child(0).pressed.emit()
						check(creator.stage == "race" and creator.c.race == "human","Switch back without advancing")
						frame.forward.pressed.emit()
						check(creator.stage == "appearance","Next advances")
						frame.back.pressed.emit()
						rows = frame.stats.get_child(0)
						for n in range(1,7):
							check(rows.get_child(n).get_child(2).text == "(+1)", "Human bonuses refresh")
				creator.toggle()
				creator.toggle()
				creator.go("rules")
			if index == 4:
				main.creator.banner.forward.pressed.emit()
				check(main.creator.stage == "race","Next stage")
				main.creator.banner.back.pressed.emit()
				check(main.creator.stage == "rules","Previous stage")
				main.creator.banner.menu.pressed.emit()
			else:
				main.box.get_child(-1).pressed.emit()
			check(main.page == "Home", "Return")
	main.storage = store
	store.prepare()
	main.creator.c.name = "Test hero"
	main.creator.save()
	main.show_page("Character Library")
	var open = main.box.get_children().filter(func(n): return n is Button and n.text == "Open draft")
	check(open.size() == 1, "Draft accepted")
	if open.size():
		open[0].pressed.emit()
		check(main.creator.stage == "sheet" and main.creator.c.name == "Test hero","Reopen saved choices")
	for filename in DirAccess.get_files_at(store.root + "/characters"):
		DirAccess.remove_absolute(store.root + "/characters/" + filename)
	for suffix in ["/characters","/packs",""]:
		DirAccess.remove_absolute(store.root + suffix)
	print("Creator checks completed. Failures = ", failures)
	quit(failures)
