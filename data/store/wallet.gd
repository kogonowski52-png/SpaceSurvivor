extends RefCounted
## Profile mutations are applied to a draft. PilotProgression commits the receipt and the grant together.

const Offers := preload("res://data/store/commerce_catalog.gd")
const VALUES := ["coins", "crystals", "materials", "crates"]


static func empty_state() -> Dictionary:
	return {
		"receipts": {}, "entitlements": [], "skins": [], "equipped_skins": {}, "season": [],
		"vip_until": 0, "paid_ads_removed": false, "paid_vip_until": 0,
		"supply_debt": {"coins": 0, "materials": 0}, "operations": {}, "bonus_day": "", "materials_day": "", "flight": {}, "effect": "", "ad_missions": 0,
	}


static func buy(draft: Dictionary, id: String) -> Dictionary:
	var offer: Dictionary = Offers.OFFERS.get(id, {})
	if offer.get("kind") != "wallet":
		return failure("invalid", "Nie ma takiej oferty za walutę gry.")
	if Offers.owns_offer(draft, id):
		return failure("owned", "Zawartość tej oferty jest już w kolekcji.")
	var currency: String = offer.currency
	if int(draft[currency]) < int(offer.price):
		return failure("funds", "Brakuje %s." % ("Credits" if currency == "coins" else "Crystals"))
	draft[currency] -= int(offer.price)
	draft.commerce.entitlements.append(id)
	grant(draft, offer)
	return success("Zakupiono · %s" % offer.title)


static func redeem_play(draft: Dictionary, id: String, token: String) -> Dictionary:
	var offer: Dictionary = Offers.OFFERS.get(id, {})
	if offer.get("kind") != "play" or not token.begins_with("gs-test-") or token.length() > 128:
		return failure("invalid", "Potwierdzenie zakupu jest nieprawidłowe.")
	return _redeem_test(draft, id, offer, "test:" + token.sha256_text())


static func redeem_local_delivery(draft: Dictionary, id: String, delivery: String) -> Dictionary:
	var offer: Dictionary = Offers.OFFERS.get(id, {})
	if offer.get("kind") != "play" or not (offer.has("coins") or offer.has("materials")):
		return failure("invalid", "Nieznana dostawa materiałów lub Credits.")
	if delivery.length() != 64 or not delivery.is_valid_hex_number():
		return failure("invalid", "Identyfikator rozliczenia Google Play jest nieprawidłowy.")
	var key := "play:" + delivery
	if draft.commerce.receipts.has(key):
		if draft.commerce.receipts[key] != id:
			return failure("invalid", "Potwierdzenie należy do innego produktu.")
		return {"ok": true, "changed": false, "state": "duplicate", "message": "Dostawa została zapisana w profilu."}
	draft.commerce.receipts[key] = id
	draft.coins += int(offer.get("coins", 0))
	draft.materials += int(offer.get("materials", 0))
	return success("Odebrano dodatek · %s" % offer.title)


static func redeem_vip_delivery(draft: Dictionary, delivery: String, award: Dictionary) -> Dictionary:
	if delivery.length() != 64 or not delivery.is_valid_hex_number():
		return failure("invalid", "Nieprawidłowy identyfikator nagrody VIP.")
	var key := "vipday:" + delivery
	if draft.commerce.receipts.has(key):
		return {"ok": true, "changed": false, "state": "duplicate"}
	draft.commerce.receipts[key] = "vip_day"
	draft.coins += int(award.coins)
	draft.materials += int(award.materials)
	return success("Odebrano nagrodę VIP.")


static func reverse_local_supply(draft: Dictionary, id: String, delivery: String) -> Dictionary:
	if delivery.length() != 64 or not delivery.is_valid_hex_number():
		return failure("invalid", "Nieprawidłowy identyfikator zwrotu.")
	var key := "refund:" + delivery
	if draft.commerce.receipts.get("play:" + delivery) != id or draft.commerce.receipts.has(key):
		return {"ok": true, "changed": false, "state": "duplicate"}
	var offer: Dictionary = Offers.OFFERS.get(id, {})
	for currency in ["coins", "materials"]:
		draft.commerce.supply_debt[currency] += int(offer.get(currency, 0))
	draft.commerce.receipts[key] = id
	return success("Rozliczono zwrot pakietu.")


static func _redeem_test(draft: Dictionary, id: String, offer: Dictionary, key: String) -> Dictionary:
	if draft.commerce.receipts.has(key):
		if draft.commerce.receipts[key] != id:
			return failure("invalid", "Potwierdzenie należy do innego produktu.")
		return {"ok": true, "changed": false, "state": "duplicate", "message": "Ten zakup został już rozliczony."}
	draft.commerce.receipts[key] = id
	if offer.product_type == "non_consumable":
		if id in draft.commerce.entitlements:
			return {"ok": true, "changed": true, "state": "duplicate", "message": "Produkt jest już na koncie."}
		draft.commerce.entitlements.append(id)
	if id == "galaxy_vip":
		draft.commerce.vip_until = maxi(int(Time.get_unix_time_from_system()), int(draft.commerce.vip_until)) + Offers.VIP_SECONDS
	grant(draft, offer)
	return success("Zakup testowy rozliczony · %s" % offer.title)


static func set_skin(draft: Dictionary, id: String, unlocked: Array, account_skins: Array) -> Dictionary:
	var spec: Dictionary = Offers.SKINS.get(id, {})
	if spec.is_empty() or (id not in draft.commerce.skins and id not in account_skins):
		return failure("invalid", "Ta skórka nie jest jeszcze dostępna.")
	if spec.ship not in unlocked:
		return failure("locked", "Najpierw odblokuj ten statek w hangarze.")
	if draft.commerce.equipped_skins.get(spec.ship, "") == id:
		draft.commerce.equipped_skins.erase(spec.ship)
		return success("Przywrócono standardowe poszycie.")
	draft.commerce.equipped_skins[spec.ship] = id
	return success("Założono · %s" % spec.title)


static func claim_season(draft: Dictionary, id: String, account_pass: bool = false) -> Dictionary:
	var reward: Dictionary = Offers.SEASON.get(id, {})
	if reward.is_empty() or id in draft.commerce.season:
		return failure("claimed", "Ta nagroda została już odebrana lub jest niedostępna.")
	if draft.totals.flights < reward.goal:
		return failure("locked", "Ukończ więcej lotów, aby odebrać nagrodę.")
	if reward.get("pass", false) and not account_pass and "season_helion" not in draft.commerce.entitlements:
		return failure("locked", "Ten tor wymaga przepustki Helion.")
	draft.commerce.season.append(id)
	grant(draft, reward)
	return success("Odebrano nagrodę Helionu.")


static func set_effect(draft: Dictionary, id: String, account_offers: Array) -> Dictionary:
	if not Offers.EFFECTS.has(id) or (id not in draft.commerce.entitlements and id not in account_offers):
		return failure("locked", "Ten efekt lotu nie jest jeszcze dostępny.")
	var equipped: bool = draft.commerce.effect != id
	draft.commerce.effect = id if equipped else ""
	return success("Włączono efekty · %s" % Offers.EFFECTS[id].title if equipped else "Przywrócono standardowe efekty.")


static func ad_eligible(profile: Dictionary, placement: String, scope: String, today: String) -> bool:
	var flight: Dictionary = profile.commerce.flight
	var settled_win: bool = not scope.is_empty() and flight.get("id", "") == scope and flight.get("won", false)
	match placement:
		"bonus":
			return scope == today and profile.commerce.bonus_day < today
		"materials":
			return scope == today and profile.commerce.materials_day < today
		"double":
			return settled_win and not flight.get("doubled", false)
		"boss":
			return settled_win and flight.get("boss", false) and not flight.get("boss_bonus", false)
		"revive":
			return not scope.is_empty() and not profile.commerce.receipts.has("revive:" + scope)
	return false


static func claim_ad(draft: Dictionary, placement: String, scope: String, today: String) -> Dictionary:
	if not ad_eligible(draft, placement, scope, today):
		return failure("claimed", "Nagroda jest już odebrana lub wygasła.")
	var award: Dictionary = Offers.ADS[placement]
	var message: String
	match placement:
		"bonus":
			draft.commerce.bonus_day = today
			message = "Odebrano +%d Credits." % award.coins
		"materials":
			draft.commerce.materials_day = today
			message = "Hangar · +%d materiałów." % award.materials
		"boss":
			draft.commerce.flight.boss_bonus = true
			message = "Nagroda za bossa · +%d materiałów." % award.materials
		"double":
			var flight: Dictionary = draft.commerce.flight
			award = {}
			for currency in VALUES:
				award[currency] = int(flight[currency])
			flight.doubled = true
			message = "Podwojono nagrodę podstawową za lot."
		"revive":
			draft.commerce.receipts["revive:" + scope] = "revive"
			message = "Statek gotowy do powrotu."
	grant(draft, award)
	var outcome := success(message)
	outcome.reward = award
	return outcome


static func grant(draft: Dictionary, award: Dictionary) -> void:
	for currency in VALUES:
		draft[currency] += int(award.get(currency, 0))
	for item: String in award.get("items", []):
		if item not in draft.inventory:
			draft.inventory.append(item)
	var skin: String = award.get("skin", "")
	if not skin.is_empty() and skin not in draft.commerce.skins:
		draft.commerce.skins.append(skin)


static func success(message: String) -> Dictionary:
	return {"ok": true, "changed": true, "state": "success", "message": message}


static func failure(state: String, message: String) -> Dictionary:
	return {"ok": false, "changed": false, "state": state, "message": message}
