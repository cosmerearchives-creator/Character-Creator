extends RefCounted

var pack: Dictionary
var items := {}
var c := {"level":1,"race":"human","class":"fighter","background":"acolyte","gear":"blade","style":"defense",
	"scores":[15,14,13,12,10,8],"skills":[],"cantrips":[],"prepared":[],"name":"","appearance":"","story":"","alignment":""}

func _init(data: Dictionary):
	pack = data
	for entry in pack.entries:
		items[entry.id] = entry

func options(kind: String, state: Dictionary) -> Array:
	return pack.entries.filter(func(e): return e.kind == kind and e.get("owner",state["class"]) == state["class"])

func stages() -> Array:
	return pack.stages.filter(func(s): return s.id != "spells" or items[c["class"]].has("casting"))

func skills_for(state: Dictionary) -> Array:
	var background = items[state.background]
	return items[state["class"]].skills.filter(func(s): return s not in background.skills)

func book(level: int) -> Array:
	var spells := options("spell", c).filter(func(s): return s.tier > 0)
	return spells.slice(0, 4 + 2 * level)

func calculate(state: Dictionary) -> Dictionary:
	var race = items[state.race]
	var job = items[state["class"]]
	var bg = items[state.background]
	var level := int(state.level)
	var pb := 2 + floori((level - 1) / 4.0)
	var stats := {"Proficiency":pb}
	var mods := {}
	var issues := []
	var sources := {}
	for i in range(6):
		var key = pack.attributes[i]
		stats[key] = int(state.scores[i] + race.bonus[i])
		mods[key] = floori((stats[key] - 10) / 2.0)
		sources[key] = "%d base %+d %s" % [state.scores[i],race.bonus[i],race.name]
		stats[key + " save"] = mods[key] + (pb if key in job.saves else 0)
	var per_level = mods.CON + race.get("hp",0)
	var average := int(job.die / 2.0) + 1
	stats.HP = int(job.die + (level - 1) * average + level * per_level)
	sources.HP = "%d + %d × %d, CON %+d and ancestry %+d per level" % [job.die,level-1,average,mods.CON,race.get("hp",0)]
	stats.Speed = int(race.speed)
	stats.Initiative = mods.DEX
	stats.Capacity = stats.STR * 15
	var trained: Array = bg.skills.duplicate()
	if state.skills.size() != 2:
		issues.append("Choose two class skills.")
	for skill in state.skills:
		if skill in skills_for(state) and skill not in trained:
			trained.append(skill)
		else:
			issues.append("Replace %s in Skills." % skill)
	for skill in pack.skills:
		stats[skill] = mods[pack.skills[skill]] + (pb if skill in trained else 0)
		sources[skill] = pack.skills[skill] + (" + " + bg.name if skill in bg.skills else (" + " + job.name if skill in trained else ""))
	stats.Passive = 10 + stats.Perception
	var gear = items.get(state.gear)
	var damage := ""
	stats.AC = 10 + mods.DEX
	sources.AC = "Unarmored + DEX"
	if gear == null or gear.owner != job.id:
		issues.append("Choose compatible equipment for " + job.name + ".")
	else:
		var style = state.style if job.id == "fighter" else ""
		var heavy: bool = gear.armor >= 16
		stats.AC = int(gear.armor) + (0 if heavy else mods.DEX) + (1 if style == "defense" else 0)
		sources.AC = gear.name + ("" if heavy else " + DEX") + (" + Defense" if style == "defense" else "")
		if heavy and stats.STR < 13 and race.id != "hill":
			stats.Speed -= 10
		var attack_mod: int = maxi(mods.STR,mods.DEX) if gear.ability == "best" else mods[gear.ability]
		stats.Attack = attack_mod + pb + (2 if gear.id == "bow" and style == "archery" else 0)
		stats.Damage = attack_mod + (2 if gear.id == "blade" and style == "dueling" else 0)
		damage = "%s%+d %s" % [gear.dice,stats.Damage,gear.damage]
		sources.Attack = "%+d ability + %d proficiency" % [attack_mod,pb] + (" + 2 Archery" if stats.Attack != attack_mod + pb else "")
	var features := [job.detail]
	for threshold in job.unlocks:
		if level >= int(threshold):
			features.append(job.unlocks[threshold])
	if job.has("casting"):
		stats["Spell attack"] = mods[job.casting] + pb
		stats["Save DC"] = 8 + stats["Spell attack"]
		stats.Prepared = maxi(1,level + mods[job.casting])
		var available = book(level).map(func(s): return s.id)
		if state.cantrips.size() != 3:
			issues.append("Select three cantrips.")
		if state.prepared.size() != stats.Prepared:
			issues.append("Prepare %d spells." % stats.Prepared)
		for spell in state.prepared:
			if spell not in available:
				issues.append("Unprepare " + items[spell].name + " after changing level.")
	else:
		features.append(items[state.style].name + " · " + items[state.style].detail)
	if state.name.strip_edges().is_empty():
		issues.append("Enter a name under Identity.")
	return {"stats":stats,"mods":mods,"issues":issues,"sources":sources,"features":features,"damage":damage}

func delta(proposal: Dictionary) -> String:
	var before = calculate(c)
	var after = calculate(proposal)
	var changes := []
	for key in after.stats:
		var diff = after.stats[key] - before.stats.get(key,after.stats[key])
		if diff != 0:
			changes.append("%s %+d" % [key,diff])
	if before.damage != after.damage:
		changes.append(after.damage if after.damage else "Replace gear")
	for issue in after.issues:
		if issue not in before.issues:
			changes.append(issue)
	return "  ·  ".join(changes)

func compatible(record: Dictionary) -> bool:
	if record.get("version") != pack.version or not record.get("id") is String or not record.id.is_valid_identifier():
		return false
	var state = record.get("choices")
	if not state is Dictionary or typeof(state.get("level")) not in [TYPE_FLOAT, TYPE_INT] or state.level != int(state.level) or int(state.level) not in [1,2,3]:
		return false
	for key in ["name","appearance","alignment","personality","ideals","bonds","flaws","story"]:
		if not state.get(key,"") is String or (c.has(key) and not state.has(key)):
			return false
	for key in ["class","race","background","gear","style"]:
		if not items.has(state.get(key)) or items[state[key]].kind != key:
			return false
	for key in ["scores","skills","prepared","cantrips"]:
		if not state.get(key) is Array:
			return false
		for value in state[key]:
			if state[key].count(value) != 1:
				return false
			if key == "skills" and not pack.skills.has(value):
				return false
			if key in ["prepared","cantrips"] and (not items.has(value) or items[value].kind != "spell" or (items[value].tier == 0) != (key == "cantrips")):
				return false
	var scores = state.scores.duplicate()
	for score in scores:
		if typeof(score) not in [TYPE_FLOAT, TYPE_INT] or score != int(score) or int(score) not in [8,10,12,13,14,15]:
			return false
	return scores.size() == 6
