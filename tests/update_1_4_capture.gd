extends "res://tests/monetization_1_1.gd"


func _run() -> void:
	if capture_dir.is_empty() or expected_size == Vector2i.ZERO:
		printerr("Pass --capture-dir and --expect-size to capture native Godot frames.")
		quit(1)
		return
	_open_game()
	await _frames(18)
	await _screen("menu")
	await _click("StoreButton")
	await _screen("sklep")
	await _click("StoreTab_packs")
	await _screen("pakiety")
	await _reveal_button("BuyOffer_fleet_commander", "StoreScroll")
	await _screen("pakiet-dowodcy")
	await _click("StoreTab_vip")
	await _press_scrolled("BuyOffer_galaxy_vip", "StoreScroll")
	await create_timer(3.0).timeout
	await _screen("vip")
	await _click("StoreTab_season")
	game.progression.credit_mission({"won": true, "seconds": 90}, "peryhelium", "capture-season")
	await _press_scrolled("BuyOffer_season_premium", "StoreScroll")
	await create_timer(3.0).timeout
	await _reveal_button("ClaimOperation_premium_1", "StoreScroll")
	await _screen("karnet")
	await _click("StoreTab_free")
	await _press_scrolled("Operation_daily_spin", "StoreScroll")
	await create_timer(1.3).timeout
	await _screen("kolo-fortuny")
	print("QA capture 1.4: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)
