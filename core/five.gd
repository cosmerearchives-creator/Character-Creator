extends RefCounted

var pack: Dictionary
var items := {}
var c := {"level":1,"race":"human","class":"fighter","background":"acolyte","gear":"blade","style":"defense",
	"scores":[15,14,13,12,10,8],"skills":[],"cantrips":[],"prepared":[],"name":"","appearance":"","story":"","alignment":""}

func _init(data: Dictionary):
	pack = data
	for entry in pack.entries:
		items[entry.id] = entry

func casting(state):
	var job = items[state["class"]]
	return job.has("casting") and not job.slots[int(state.level)-1].is_empty()

func skill_count(state):
	return int(items[state["class"]].get("skill_count",2))

func cantrip_count(state):
	return int(items[state["class"]].get("cantrip_count",3))

func spell_label(state):
	return "Known" if items[state["class"]].has("known") else "Prepared"

func options(kind: String, state: Dictionary) -> Array:
	var job = state["class"]
	return pack.entries.filter(func(e): return e.kind == kind and e.get("owner",job) == job and job in e.get("classes",[job]))

func stages() -> Array:
	return pack.stages.filter(func(s): return s.id != "spells" or casting(c))

func languages(state):
	var result = items[state.race].languages.duplicate()
	for language in items[state.background].languages + items[state["class"]].get("languages",[]):
		if language not in result:
			result.append(language)
	return result

func granted(state):
	var result = items[state.background].skills.duplicate()
	for skill in items[state.race].get("skills",[]):
		if skill not in result:
			result.append(skill)
	return result

func skills_for(state: Dictionary) -> Array:
	var fixed = granted(state)
	return items[state["class"]].skills.filter(func(s): return s not in fixed)

func book(level: int, state = c) -> Array:
	var job = items[state["class"]]
	var spells := options("spell",state).filter(func(s): return s.tier > 0 and s.tier <= job.slots[level-1].size())
	return spells.slice(0,4+2*level) if job.id=="wizard" else spells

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
	var per_level = mods.CON + job.get("hp",0) + race.get("hp",0)
	var average := int(job.die / 2.0) + 1
	stats.HP = int(job.die + (level - 1) * average + level * per_level)
	sources.HP = "%d + %d × %d, CON %+d and traits %+d per level" % [job.die,level-1,average,mods.CON,job.get("hp",0)+race.get("hp",0)]
	stats.Speed = int(race.speed)
	stats.Initiative = mods.DEX
	stats.Capacity = stats.STR * 15
	var trained: Array = granted(state)
	if state.skills.size() != skill_count(state):
		issues.append("Choose %d class skills." % skill_count(state))
	for skill in state.skills:
		if skill in skills_for(state) and skill not in trained:
			trained.append(skill)
		else:
			issues.append("Replace %s in Skills." % skill)
	for skill in pack.skills:
		stats[skill] = mods[pack.skills[skill]] + (pb if skill in trained else 0)
		sources[skill] = pack.skills[skill] + (" + " + bg.name if skill in bg.skills else (" + " + race.name if skill in race.get("skills",[]) else (" + " + job.name if skill in trained else "")))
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
		if job.has("defense"):
			stats.AC += mods[job.defense]
			sources.AC += " + " + job.defense
		if job.has("base_ac"):
			stats.AC = int(job.base_ac) + mods.DEX
			sources.AC = "Draconic Resilience + DEX"
		if job.id == "monk" and level >= 2:
			stats.Speed += 10
		var attack_mod: int = maxi(mods.STR,mods.DEX) if gear.ability == "best" else mods[gear.ability]
		stats.Attack = attack_mod + pb + (2 if gear.id == "bow" and style == "archery" else 0)
		stats.Damage = attack_mod + (2 if gear.id == "blade" and style == "dueling" else 0)
		damage = "%s%+d %s" % [gear.dice,stats.Damage,gear.damage]
		sources.Attack = "%+d ability + %d proficiency" % [attack_mod,pb] + (" + 2 Archery" if stats.Attack != attack_mod + pb else "")
	var features := [job.detail]
	for threshold in job.unlocks:
		if level >= int(threshold):
			features.append(job.unlocks[threshold])
	if casting(state):
		stats["Spell attack"] = mods[job.casting] + pb
		stats["Save DC"] = 8 + stats["Spell attack"]
		var progress = floori(level/2.0) if job.id == "paladin" else level
		stats.Prepared = int(job.known[level-1]) if job.has("known") else maxi(1,progress + mods[job.casting])
		var valid = options("spell",state).filter(func(e):return e.tier == 0).map(func(e):return e.id)
		for id in state.cantrips:
			if id not in valid:
				issues.append("Replace " + items[id].name + ".")
		var available = book(level,state).map(func(s): return s.id)
		if state.cantrips.size() != cantrip_count(state):
			issues.append("Select %d cantrips." % cantrip_count(state))
		if state.prepared.size() != stats.Prepared:
			issues.append("Choose %d spells." % stats.Prepared)
		for spell in state.prepared:
			if spell not in available:
				issues.append("Replace " + items[spell].name + ".")
	elif job.id == "fighter":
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
	if not state.get("show_weapon",true) is bool:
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
