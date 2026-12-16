extends RefCounted

const Wallet := preload("res://data/store/wallet.gd")
const LEVELS := 30
const XP_PER_LEVEL := 100
const WEEK_SECONDS := 7 * 86400
const DAILY_VIP := {"coins": 180, "crystals": 5, "materials": 30}
const WHEEL := [
	{"chance": 50, "coins": 100}, {"chance": 30, "materials": 25},
	{"chance": 15, "crystals": 5}, {"chance": 5, "crates": 1},
]
const DAILY_ADS := ["crystals", "crate", "wheel", "daily_double", "challenge"]
const CLAIM_KEYS := ["daily_crate", "daily_spin", "vip_daily", "weekly", "weekly_bonus", "weekend", "free", "premium"]


static func normalize(source: Dictionary) -> Dictionary:
	var state := {}
	state.xp = _count(source.get("xp"), LEVELS * XP_PER_LEVEL)
	state.week = _count(source.get("week"), 50000)
	state.flights = _count(source.get("flights"), 100000)
	state.challenge = _count(source.get("challenge"), 2)
	state.claims = {}
	var claims: Variant = source.get("claims")
	if claims is Dictionary:
		for key: String in CLAIM_KEYS + DAILY_ADS:
			state.claims[key] = _count(claims.get(key), 100000)
	return state


static func _count(value: Variant, maximum: int) -> int:
	if (value is int or value is float) and is_finite(float(value)):
		return int(clampf(float(value), 0.0, float(maximum)))
	return 0


static func day_number(today: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(today + "T00:00:00") / 86400.0)


static func week_number(day: int) -> int:
	# UNIX day zero was Thursday. Weeks start on Monday in UTC.
	return floori((day + 3) / 7.0)


static func record_flight(profile: Dictionary, won: bool, day: int) -> void:
	var state: Dictionary = profile.commerce.operations
	var week := week_number(day)
	if state.week != week:
		state.week = week
		state.flights = 0
	state.flights += 1
	state.xp = mini(LEVELS * XP_PER_LEVEL, int(state.xp) + (100 if won else 50))
	if state.challenge > 0:
		state.challenge -= 1
		state.xp = mini(LEVELS * XP_PER_LEVEL, int(state.xp) + 25)


static func available(state: Dictionary, id: String, day: int, vip: bool) -> bool:
	var week := week_number(day)
	match id:
		"vip_daily":
			return vip and int(state.claims.get(id, 0)) < day
		"weekly", "weekly_bonus":
			return state.week == week and state.flights >= 7 and int(state.claims.get(id, 0)) < week
		"weekend":
			return (day + 3) % 7 >= 5 and int(state.claims.get(id, 0)) < week
		"daily_double":
			return int(state.claims.get("daily_crate", 0)) == day and int(state.claims.get(id, 0)) < day
		"challenge":
			return state.challenge < 2 and int(state.claims.get(id, 0)) < day
	return id in DAILY_ADS + ["daily_spin", "daily_crate"] and int(state.claims.get(id, 0)) < day


static func claim(profile: Dictionary, id: String, day: int, vip: bool, award: Dictionary = {}) -> Dictionary:
	var state: Dictionary = profile.commerce.operations
	if not available(state, id, day, vip):
		return Wallet.failure("claimed", "Ta nagroda jest już odebrana lub niedostępna.")
	var period := day
	match id:
		"daily_crate", "daily_double":
			award = {"crates": 1}
		"daily_spin", "wheel":
			award = wheel_reward(randi_range(1, 100))
		"vip_daily":
			award = DAILY_VIP
		"weekly", "weekly_bonus", "weekend":
			period = week_number(day)
			if id == "weekly":
				award = {"coins": 350, "crystals": 12, "materials": 60}
			elif id == "weekend":
				award = {"coins": 160, "materials": 30}
		"challenge":
			state.challenge += 1
	state.claims[id] = period
	Wallet.grant(profile, award)
	var outcome := Wallet.success("Próba aktywna · następny ukończony lot daje +25 XP." if id == "challenge"
		else "Odebrano · " + describe(award))
	outcome.reward = award
	if id in ["daily_spin", "wheel"]:
		for index in WHEEL.size():
			var entry: Dictionary = WHEEL[index].duplicate()
			entry.erase("chance")
			if entry == award:
				outcome.wheel_index = index
				break
	return outcome


static func wheel_reward(roll: int) -> Dictionary:
	for entry: Dictionary in WHEEL:
		roll -= int(entry.chance)
		if roll <= 0:
			var award := entry.duplicate()
			award.erase("chance")
			return award
	return {}


static func season_reward(level: int, premium: bool) -> Dictionary:
	if level % 5 == 0:
		return {"crystals": 12 if premium else 4}
	if level % 3 == 0:
		return {"materials": 45 if premium else 15}
	return {"coins": 125 if premium else 45}


static func claim_level(profile: Dictionary, id: String, premium_unlocked: bool) -> Dictionary:
	var parts := id.split("_")
	if parts.size() != 2 or parts[0] not in ["free", "premium"] or not parts[1].is_valid_int():
		return Wallet.failure("invalid", "Nieprawidłowa nagroda karnetu.")
	var level := int(parts[1])
	var premium := parts[0] == "premium"
	var state: Dictionary = profile.commerce.operations
	if level < 1 or level > LEVELS or level * XP_PER_LEVEL > state.xp or (premium and not premium_unlocked):
		return Wallet.failure("locked", "Ta nagroda jest jeszcze zablokowana.")
	# Each track is claimed in order. A scalar cursor keeps claim state bounded.
	if level != int(state.claims.get(parts[0], 0)) + 1:
		return Wallet.failure("claimed", "Odbieraj nagrody w kolejności poziomów.")
	var award := season_reward(level, premium)
	state.claims[parts[0]] = level
	Wallet.grant(profile, award)
	return Wallet.success("Odebrano nagrodę poziomu %d · %s" % [level, describe(award)])


static func describe(award: Dictionary) -> String:
	var names := {"coins": "Credits", "crystals": "Crystals", "materials": "materiałów", "crates": "× skrzynia"}
	var parts := PackedStringArray()
	for key: String in names:
		if int(award.get(key, 0)) > 0:
			parts.append("%d %s" % [award[key], names[key]])
	return "  +  ".join(parts)
