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
			main.box.get_child(-1).pressed.emit()
			check(main.page == "Home", "Return")
	print("Foundation checks completed. Failures = ", failures)
	quit(failures)
