extends SceneTree

const Pilot := preload("res://data/pilot_progression.gd")
const Catalog := preload("res://data/store/commerce_catalog.gd")
const Operations := preload("res://data/store/operations.gd")
const Ads := preload("res://commerce/ad_service.gd")
const TestAds := preload("res://commerce/test_ad_adapter.gd")

var failures := 0
var _run_id := str(Time.get_ticks_usec())


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + message)
	failures += int(not condition)


func _profile(name: String) -> Pilot:
	var pilot := Pilot.new()
	pilot.legacy_path = ""
	pilot.save_path = "user://update-1.4-" + _run_id + "-" + name
	pilot.date_override = "2026-12-19"
	pilot.load_profile()
	return pilot


func _run() -> void:
	var pilot := _profile("products")
	var skus: Array[String] = []
	for id: String in Catalog.OFFERS:
		var offer: Dictionary = Catalog.OFFERS[id]
		if offer.kind != "play":
			continue
		var token := "gs-test-1-4-" + id
		_check(offer.sku not in skus and Catalog.from_sku(offer.sku) == id, "unique product " + offer.sku)
		skus.append(offer.sku)
		var first := pilot.redeem_test_order(id, token)
		var again := pilot.redeem_test_order(id, token)
		_check(first.ok and first.changed and again.ok and not again.changed, "idempotent delivery " + id)
	_check(skus.size() == 24, "24 paid products are registered")
	_check(pilot.vip_active() and pilot.suppress_automatic_ads(), "VIP suppresses automatic ads")
	var expiration := pilot.vip_expiry()
	pilot.redeem_test_order("galaxy_vip", "gs-test-1-4-renewal")
	_check(pilot.vip_expiry() == expiration + Catalog.VIP_SECONDS, "a repeat VIP order extends by 30 days")
	pilot.load_profile()
	_check(pilot.vip_expiry() == expiration + Catalog.VIP_SECONDS, "VIP expiration persists after reload")
	_check(pilot.claim_operation("vip_daily").ok and not pilot.claim_operation("vip_daily").ok, "one VIP daily reward")
	_check(pilot.ad_eligible("crystals", pilot.ad_day()), "VIP leaves optional ads available")
	for index in 30:
		pilot.credit_mission({"won": true, "seconds": 90}, "peryhelium", "track-%d" % index)
	_check(pilot.snapshot().profile.commerce.operations.xp == 3000, "30 qualifying victories fill the season")
	_check(not pilot.claim_operation_level("premium_2").ok, "season claims require preceding levels")
	for level in range(1, 31):
		_check(pilot.claim_operation_level("free_%d" % level).ok and pilot.claim_operation_level("premium_%d" % level).ok,
			"writable season rewards at level %d" % level)
	_check(not pilot.claim_operation_level("premium_30").ok, "premium reward replay gives nothing")

	var free := _profile("rewards")
	_check(not free.claim_operation_level("premium_1").ok, "premium cannot be claimed without entitlement")
	_check(free.claim_operation("daily_crate").ok and not free.claim_operation("daily_crate").ok, "daily crate is once per day")
	_check(free.claim_operation("daily_spin").ok and not free.claim_operation("daily_spin").ok, "one free wheel spin per day")
	var day := free.ad_day()
	for placement: String in Operations.DAILY_ADS:
		var result := free.claim_rewarded_ad(placement, day)
		_check(result.ok and not free.claim_rewarded_ad(placement, day).ok, "rewarded " + placement + " grants once per day")
	var totals := {}
	for roll in range(1, 101):
		var prize := Operations.describe(Operations.wheel_reward(roll))
		totals[prize] = int(totals.get(prize, 0)) + 1
	_check(totals.values() == [50, 30, 15, 5], "wheel mapping matches published probabilities")
	for index in 7:
		free.credit_mission({"won": false, "seconds": 45}, "peryhelium", "weekly-%d" % index)
	_check(free.claim_operation("weekly").ok and free.claim_rewarded_ad("weekly_bonus", day).ok,
		"defeats qualify for weekly flights and optional weekly bonus")
	_check(free.claim_operation("weekend").ok and not free.claim_operation("weekend").ok, "weekend bonus is once per week")
	free.load_profile()
	_check(not free.claim_operation("daily_spin").ok, "reward caps survive restart")
	free.date_override = "2026-12-20"
	_check(free.claim_operation("daily_spin").ok and not free.claim_operation("weekend").ok, "daily reset preserves weekly cooldown")
	var receipt := "c".repeat(64)
	var before := int(free.snapshot().profile.coins)
	_check(free.redeem_paid_supply("credits_small", receipt).ok, "local paid credits delivered")
	_check(free.reverse_paid_supply("credits_small", receipt).ok and int(free.snapshot().profile.coins) == before,
		"refunded credits reverse exactly once")
	_check(not free.reverse_paid_supply("credits_small", receipt).changed, "refund replay grants or charges nothing")
	free.sync_paid_perks(true, 100000, 100000)
	free.load_profile()
	_check(free.suppress_automatic_ads(), "verified remove-ads survives restart")
	free.sync_paid_perks(false, 100000, 100000)
	_check(not free.suppress_automatic_ads(), "revocation removes offline ad suppression")

	_simulate_economy()
	var ads := Ads.new()
	root.add_child(ads)
	var provider := TestAds.new()
	provider.interstitial_enabled = true
	ads.configure(provider)
	ads.request_interstitial(1)
	_check(provider.interstitial_requests == 0, "no interstitial after first flight")
	ads.request_interstitial(2)
	_check(provider.interstitial_requests == 1, "default second completed flight can show an ad")
	print("Galaxy Strike 1.4 checks: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)


func _simulate_economy() -> void:
	var figures := {}
	var products := {"starter": "starter", "vip": "galaxy_vip", "xxl": "galactic_xxl"}
	for scenario in ["bez_reklam", "reklamy", "starter", "vip", "xxl"]:
		var pilot := _profile("economy-" + scenario)
		pilot.date_override = "2026-12-14"
		if products.has(scenario):
			pilot.redeem_test_order(products[scenario], "gs-test-economy-" + scenario)
		for index in 7:
			pilot.date_override = "2026-12-%02d" % (14 + index)
			pilot.credit_mission({"won": true, "seconds": 115, "kills": 48, "reward": 20},
				"peryhelium", "win-%d" % index)
			if scenario == "reklamy":
				pilot.claim_rewarded_ad("double", "win-%d" % index)
			pilot.credit_mission({"won": false, "seconds": 70, "kills": 22, "reward": 7},
				"peryhelium", "loss-%d" % index)
			pilot.claim_operation("daily_crate")
			if scenario == "reklamy":
				for placement in ["bonus", "materials", "crystals", "crate", "daily_double"]:
					pilot.claim_rewarded_ad(placement, pilot.ad_day())
			elif scenario == "vip":
				pilot.claim_operation("vip_daily")
		pilot.claim_operation("weekly")
		pilot.claim_operation("weekend")
		var profile: Dictionary = pilot.snapshot().profile
		figures[scenario] = [profile.coins, profile.crystals, profile.materials, profile.crates]
		print("ECONOMY %s Credits=%d Crystals=%d Materials=%d Crates=%d" % (
			[scenario] + figures[scenario]))
	_check(figures.reklamy[1] < figures.starter[1] and figures.starter[1] < figures.xxl[1],
		"opt-in ads give fewer crystals than starter and XXL packages in the seven-day fixture")
	_check(figures.bez_reklam[0] > 2000 and figures.bez_reklam[2] > 200,
		"free play retains a viable starting upgrade budget")
