extends Node

const Arena := preload("res://combat/arena.gd")
const Interface := preload("res://ui/interface.gd")
const FlightAudio := preload("res://audio/flight_audio.gd")
const PilotProgression := preload("res://data/pilot_progression.gd")
const AudioSettings := preload("res://ui/audio_settings.gd")
const MixPreferences := preload("res://audio/mix_preferences.gd")
const StoreCatalog := preload("res://data/store/commerce_catalog.gd")
const Operations := preload("res://data/store/operations.gd")
const BillingService := preload("res://commerce/billing_service.gd")
const TestBillingAdapter := preload("res://commerce/test_billing_adapter.gd")
const AdService := preload("res://commerce/ad_service.gd")
const TestAdAdapter := preload("res://commerce/test_ad_adapter.gd")
const AndroidBillingAdapter := preload("res://commerce/android_billing_adapter.gd")
const AndroidAdAdapter := preload("res://commerce/android_ad_adapter.gd")
const DebugFlightMetrics := preload("res://ui/debug_flight_metrics.gd")
const CommerceMetrics := preload("res://commerce/metrics.gd")
const Graphics := preload("res://data/graphics_preferences.gd")
const AndroidDiagnostics := preload("res://data/android_diagnostics.gd")

var arena: Arena
var ui: Interface
var phase := "menu"
var flight_audio: FlightAudio
var progression := PilotProgression.new()
var active_sortie: Dictionary
var mix_preferences := MixPreferences.new()
var _settings: AudioSettings
var _settings_origin := "menu"
var billing_ledger_path := "user://test_play_orders.cfg"
var billing: BillingService
var ads: AdService
var metrics := CommerceMetrics.new()
var diagnostics := AndroidDiagnostics.new()
var diagnostic_path := "user://galaxy-strike-diagnostics.json"
var test_billing: TestBillingAdapter
var test_ads: TestAdAdapter
var _store_origin := "menu"
var _store_return_tab := "overview"
var _store_state := ""
var _store_notice := ""
var _shop_reveal := ""
var _wheel_result := -1
var _flight_id := ""
var _result: Dictionary
var _ad_message := ""
var _play_test := false
var _privacy_policy_url := ""
var _debug_metrics: DebugFlightMetrics
var _ad_fullscreen := false
var _app_in_background := false
var _telemetry_bridge: Object


func _ready() -> void:
	var started := Time.get_ticks_usec()
	if OS.has_feature("android"):
		# Android builds before 0.6 carried simulated purchases. Keep those saves separate.
		var bridge := Engine.get_singleton("GalaxyCommerce") if Engine.has_singleton("GalaxyCommerce") else null
		var live: bool = bridge != null and bridge.playMode() == "live"
		if bridge != null:
			_privacy_policy_url = bridge.privacyPolicyUrl()
			if bridge.has_method("telemetryAvailable") and bridge.telemetryAvailable():
				_telemetry_bridge = bridge
				metrics.recorded.connect(_record_native_metric)
		_play_test = not live
		progression.save_path = "user://play_progress" if live else "user://play_debug_progress"
		progression.legacy_path = ""
	progression.load_profile()
	mix_preferences.load_settings()
	_apply_graphics()
	flight_audio = FlightAudio.new()
	add_child(flight_audio)
	_preview_audio(mix_preferences.levels)
	flight_audio.set_scene(phase)

	var layer := CanvasLayer.new()
	layer.name = "InterfaceLayer"
	layer.layer = 10
	add_child(layer)

	ui = _make_interface()
	ui.name = "Interface"
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ui)
	ui.launch_requested.connect(_start_mission)
	ui.restart_requested.connect(_start_mission)
	ui.menu_requested.connect(_return_to_menu)
	ui.pause_requested.connect(_pause_mission)
	ui.resume_requested.connect(_resume_mission)
	ui.upgrade_selected.connect(_select_upgrade)
	ui.hangar_requested.connect(_open_hangar)
	ui.hangar_action.connect(_hangar_action)
	ui.settings_requested.connect(_open_settings)
	ui.store_requested.connect(_open_store)
	ui.store_destination_requested.connect(_open_store)
	ui.store_action.connect(_store_action)
	ui.store_offer_viewed.connect(_offer_seen)
	ui.rewarded_ad_requested.connect(_request_ad)
	ui.revive_declined.connect(_decline_revive)
	_setup_commerce()
	ui.show_menu(_menu_data())
	diagnostics.note_setup("menu", Time.get_ticks_usec() - started)
	if OS.get_cmdline_user_args().has("--diagnostics"):
		_set_debug_metrics(true)


func _make_interface() -> Interface:
	return Interface.new()


func _menu_data() -> Dictionary:
	return progression.sortie()


func _hangar_data() -> Dictionary:
	var data := progression.snapshot()
	data.ad_materials = progression.ad_eligible("materials", progression.ad_day())
	data.ad_busy = ads.busy()
	data.ad_label = ads.label()
	data.ad_message = _ad_message
	return data


func _combat_actor() -> Node:
	return arena


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		if phase in ["store", "revive"] and event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_toggle_pause()
			return
		if phase == "settings" and event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_cancel_settings()
			return
		if phase == "hangar" and event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_return_to_menu()
			return
		if phase == "combat" or phase == "pause":
			get_viewport().set_input_as_handled()
			_toggle_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_toggle_pause()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if what == NOTIFICATION_APPLICATION_PAUSED:
			_app_in_background = true
			_sync_audio_focus()
		_pause_mission()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if what == NOTIFICATION_APPLICATION_RESUMED:
			_app_in_background = false
			_sync_audio_focus()
		if phase == "hangar" and is_instance_valid(ui):
			ui.show_hangar(_hangar_data(), ui.hangar_tab())


func _start_mission() -> void:
	if ads.busy() or _wait_for_interstitial(_start_mission):
		return
	var previous_arena := arena
	_discard_arena()
	_flight_id = Crypto.new().generate_random_bytes(16).hex_encode()
	_result = {}
	_ad_message = ""
	phase = "combat"
	flight_audio.set_scene(phase)
	ui.show_hud()
	arena = Arena.new()
	arena.revive_offer_enabled = progression.save_block_reason().is_empty()
	active_sortie = progression.sortie()
	arena.configure(active_sortie, previous_arena)
	_track_launch(active_sortie.sector_id)
	arena.name = "Arena"
	arena.telemetry.connect(ui.update_hud)
	arena.upgrade_requested.connect(_show_upgrades)
	arena.mission_ended.connect(_finish_mission)
	arena.sound_requested.connect(flight_audio.play_event)
	arena.revive_offered.connect(_offer_revive)
	add_child(arena)


func _return_to_menu() -> void:
	if ads.busy() or _wait_for_interstitial(_return_to_menu):
		return
	phase = "menu"
	flight_audio.set_scene(phase)
	_discard_arena()
	ui.show_menu(_menu_data())


func _open_hangar() -> void:
	if (phase != "menu" and phase != "result") or ads.busy():
		return
	var completed := _take_interstitial_opportunity()
	phase = "hangar"
	_ad_message = ""
	flight_audio.set_scene(phase)
	flight_audio.play_event("navigation")
	_discard_arena()
	ui.show_hangar(_hangar_data())
	if completed > 0:
		ads.request_interstitial(completed)


func _take_interstitial_opportunity() -> int:
	if phase != "result":
		return 0
	var completed := int(_result.get("ad_missions", 0))
	_result.erase("ad_missions")
	if _app_in_background or billing.busy() or progression.suppress_automatic_ads():
		return 0
	return completed


func _wait_for_interstitial(resume: Callable) -> bool:
	var completed := _take_interstitial_opportunity()
	if completed <= 0:
		return false
	ads.request_interstitial(completed)
	if not ads.busy():
		return false
	ads.interstitial_finished.connect(func() -> void:
		if not _app_in_background:
			resume.call_deferred()
	, CONNECT_ONE_SHOT)
	return true


func _hangar_action(action: String, value: String) -> void:
	if phase != "hangar" or ads.busy():
		return
	match action:
		"back":
			_return_to_menu()
		"launch":
			_start_mission()
		"store":
			_open_store()
		"materials":
			_request_ad("materials")
		_:
			var tab := ui.hangar_tab()
			var outcome := progression.apply(action, value)
			if outcome.ok:
				match action:
					"upgrade":
						flight_audio.play_event("upgrade")
						var profile: Dictionary = progression.snapshot().profile
						metrics.record("ship_upgrade", {"ship": profile.ship_id, "track": value,
							"rank": int(profile.levels[profile.ship_id][value])})
					"open_crate":
						flight_audio.play_event("crate")
					"equip", "unequip":
						flight_audio.play_event("equip")
					"claim_calendar", "claim_daily", "claim_achievement":
						flight_audio.play_event("reward")
					_:
						flight_audio.play_event("navigation")
			ui.show_hangar(_hangar_data(), tab)


func _pause_mission() -> void:
	var flight := _combat_actor()
	if phase != "combat" or not is_instance_valid(flight):
		return
	phase = "pause"
	flight_audio.set_scene(phase)
	flight.set_suspended(true)
	ui.show_pause()


func _resume_mission() -> void:
	if phase != "pause":
		return
	phase = "combat"
	flight_audio.set_scene(phase)
	ui.show_hud()
	_combat_actor().set_suspended(false)


func _toggle_pause() -> void:
	match phase:
		"combat":
			_pause_mission()
		"pause":
			_resume_mission()
		"result", "hangar":
			_return_to_menu()
		"settings":
			_cancel_settings()
		"store":
			_leave_store()
		"revive":
			_decline_revive()


func _show_upgrades(cards: Array[Dictionary]) -> void:
	if phase != "combat":
		return
	phase = "upgrade"
	flight_audio.set_scene(phase)
	_combat_actor().set_suspended(true)
	ui.show_upgrades(cards)


func _select_upgrade(id: String) -> void:
	if phase != "upgrade" or not arena.apply_upgrade(id):
		return
	phase = "combat"
	flight_audio.set_scene(phase)
	ui.show_hud()
	arena.set_suspended(false)


func _finish_mission(result: Dictionary) -> void:
	if phase != "combat":
		return
	phase = "result"
	flight_audio.set_scene(phase)
	_combat_actor().set_suspended(true)
	flight_audio.play_event("victory" if result.get("won", false) else "defeat")
	_result = result.duplicate()
	_result.merge(progression.credit_mission(result, active_sortie.sector_id, _flight_id,
		active_sortie.get("tutorial", false)), true)
	_result.sector_title = active_sortie.sector_title
	_result.duration = active_sortie.duration
	var fields := {"level": result.get("stage", active_sortie.sector_id), "seconds": int(result.get("seconds", 0)),
		"stars": int(_result.get("stars", 0)), "saved": bool(_result.get("ok", false))}
	metrics.record("level_complete" if result.get("won", false) else "level_fail", fields)
	_ad_message = ""
	if result.get("won", false):
		ads.adapter.preload_rewarded("double")
	_refresh_result()


func _record_native_metric(event: Dictionary) -> void:
	var payload := event.duplicate()
	payload.erase("event")
	payload.erase("ms")
	_telemetry_bridge.telemetryEvent("gs_" + str(event.event), JSON.stringify(payload))


func _track_launch(level: String) -> void:
	metrics.record("level_start", {"level": level, "ship": active_sortie.ship_id,
		"mode": "campaign" if ui.has_method("show_campaign") else "survivor"})
	if not active_sortie.get("tutorial", false):
		ads.adapter.preload_rewarded("revive")


func _setup_commerce() -> void:
	billing = BillingService.new()
	add_child(billing)
	billing.status_changed.connect(_shop_status)
	billing.catalog_changed.connect(_refresh_store)
	billing.account_changed.connect(_refresh_hangar_account)
	billing.activity.connect(_track_billing)
	ads = AdService.new()
	add_child(ads)
	ads.status_changed.connect(_ad_status)
	ads.reward_ready.connect(_credit_ad)
	ads.privacy_changed.connect(_ad_privacy_changed)
	ads.activity.connect(metrics.record)
	ads.diagnostic_changed.connect(_ad_diagnostic)
	ads.fullscreen_changed.connect(_ad_presentation)
	if OS.has_feature("android"):
		billing.configure(progression, AndroidBillingAdapter.new())
		var android_ads := AndroidAdAdapter.new()
		ads.cooldown_path = "user://ad_fullscreen.cfg"
		ads.configure(android_ads)
		var policy := android_ads.policy()
		ads.interstitial_every = policy.x
		ads.cooldown_seconds = policy.y
		ads.rewarded_gap_seconds = 8
		billing.refresh_balance.call_deferred()
	else:
		test_billing = TestBillingAdapter.new()
		test_billing.ledger_path = billing_ledger_path
		billing.configure(progression, test_billing)
		test_ads = TestAdAdapter.new()
		ads.configure(test_ads)
		_ad_diagnostic("sdk_simulator", "")
	ui.ad_label = ads.label()
	ui.ads_simulated = ads.adapter.is_test()


func _open_store(tab: String = "featured") -> void:
	if phase not in ["menu", "hangar"] or ads.busy():
		return
	_store_origin = phase
	_store_return_tab = ui.hangar_tab()
	_ad_message = ""
	_store_state = ""
	_store_notice = ""
	metrics.record("store_open", {"source": phase})
	phase = "store"
	ui.initial_store_tab = tab
	ads.adapter.preload_rewarded("bonus")
	flight_audio.set_scene(phase)
	flight_audio.play_event("navigation")
	billing.adapter.refresh_catalog()
	_refresh_store()
	billing.refresh_balance()


func _refresh_hangar_account() -> void:
	if phase == "hangar":
		ui.show_hangar(_hangar_data(), ui.hangar_tab())


func _leave_store() -> void:
	if ads.busy():
		return
	if _store_origin == "hangar":
		phase = "hangar"
		flight_audio.set_scene(phase)
		ui.show_hangar(_hangar_data(), _store_return_tab)
	else:
		_return_to_menu()


func _refresh_store() -> void:
	if phase != "store":
		return
	var pending: Array[String] = []
	for id: String in StoreCatalog.OFFERS:
		if billing.pending(id):
			pending.append(id)
	var rewards := {}
	for id: String in Operations.DAILY_ADS + ["daily_crate", "daily_spin", "weekly", "weekend", "vip_daily", "weekly_bonus"]:
		rewards[id] = progression.supports_reward(id)
	if not billing.adapter.is_test():
		var wallet := billing.account()
		rewards.vip_daily = wallet.online and wallet.get("vip_daily_available", false) and progression.vip_active()
	ui.show_store({
		"rewards": rewards, "reward_day": Operations.day_number(progression.ad_day()),
		"wheel_result": _wheel_result, "browse_catalog": OS.has_feature("android") and OS.is_debug_build(),
		"profile": progression.snapshot().profile,
		"bonus": progression.ad_eligible("bonus", progression.ad_day()),
		"materials": progression.ad_eligible("materials", progression.ad_day()),
		"pending": pending, "ad_busy": ads.busy(), "billing_busy": billing.busy(),
		"simulation": billing.adapter.is_test(), "ad_label": ads.label(),
		"preview_catalog": billing.adapter.preview_available(),
		"show_paid_catalog": billing.adapter.show_paid_catalog(),
		"catalog": billing.adapter.catalog(), "checkout_ready": billing.adapter.online_ready(),
		"purchase_allowed": billing.adapter.checkout_available(), "paid_wallet": billing.account(),
		"can_connect_account": billing.adapter.can_connect_account(),
		"play_test": _play_test,
		"billing_case": test_billing.scenario if test_billing != null else "",
		"ad_case": test_ads.scenario if test_ads != null else "",
		"state": _store_state, "message": _store_notice, "reveal": _shop_reveal,
	})
	_shop_reveal = ""
	_wheel_result = -1


func _store_action(action: String, value: String) -> void:
	if phase != "store" or ads.busy():
		return
	match action:
		"back":
			_leave_store()
		"hangar_rewards", "hangar_ships":
			if not ads.busy():
				phase = "hangar"
				_ad_message = ""
				flight_audio.set_scene(phase)
				flight_audio.play_event("navigation")
				ui.show_hangar(_hangar_data(), "rewards" if action == "hangar_rewards" else "overview")
		"billing":
			billing.buy(value)
		"restore", "pending":
			billing.restore(action == "pending")
		"account":
			billing.connect_account(value)
		"wallet":
			metrics.record("purchase_start", {"offer": value, "source": "local"})
			var outcome := progression.shop_buy(value)
			metrics.record("purchase_result", {"offer": value, "source": "local", "state": outcome.state})
			_show_shop_outcome(outcome, value)
		"wallet_account":
			billing.spend_paid(value)
		"skin":
			_show_shop_outcome(progression.shop_skin(value))
		"effect":
			_show_shop_outcome(progression.shop_effect(value))
		"season":
			_show_shop_outcome(progression.claim_season(value), value)
		"bonus", "materials":
			_request_ad(action)
		"reward_ad":
			_request_ad(value)
		"reward":
			if value == "vip_daily" and not billing.adapter.is_test():
				billing.claim_vip_daily()
			else:
				var outcome := progression.claim_operation(value)
				_wheel_result = int(outcome.get("wheel_index", -1))
				_show_shop_outcome(outcome)
		"operation_level":
			_show_shop_outcome(progression.claim_operation_level(value))
		"billing_case":
			if test_billing != null and value in ["success", "cancelled", "error", "pending", "network_error", "unavailable", "repeat"]:
				test_billing.scenario = value
				_refresh_store()
		"ad_case":
			if test_ads != null and value in ["rewarded", "cancelled", "network_error", "unavailable", "repeat"]:
				test_ads.scenario = value
				_refresh_store()


func _offer_seen(id: String) -> void:
	if phase == "store":
		metrics.record("offer_view", {"offer": id})


func _track_billing(event: String, fields: Dictionary) -> void:
	metrics.record(event, fields)
	var offer := str(fields.get("offer", ""))
	if phase == "store" and event == "purchase_result" and fields.get("state") == "success" and StoreCatalog.OFFERS.has(offer):
		_shop_reveal = offer


func _show_shop_outcome(outcome: Dictionary, reveal := "") -> void:
	if outcome.ok:
		_shop_reveal = reveal
	_shop_status(outcome.state, outcome.message)


func _shop_status(state: String, message: String) -> void:
	_store_state = state
	_store_notice = message
	if state == "success":
		flight_audio.play_event("reward")
	_refresh_store()


func _offer_revive() -> void:
	if phase != "combat":
		return
	phase = "revive"
	_ad_message = ""
	flight_audio.set_scene("pause")
	ui.show_revive(false, "")


func _decline_revive() -> void:
	var flight := _combat_actor()
	if phase != "revive" or ads.busy() or not is_instance_valid(flight) or not flight.can_revive():
		return
	phase = "combat"
	flight.decline_revive()


func _refresh_result() -> void:
	_result.double_available = bool(_result.get("ok", false)) and progression.ad_eligible("double", _flight_id)
	_result.boss_bonus_available = bool(_result.get("ok", false)) and progression.ad_eligible("boss", _flight_id)
	_result.boss_bonus_materials = StoreCatalog.ADS.boss.materials
	_result.ad_busy = ads.busy()
	_result.ad_message = _ad_message
	ui.show_result(_result)


func _request_ad(placement: String) -> void:
	if billing.busy() or _app_in_background:
		return
	var scope := _flight_id
	match placement:
		"bonus":
			if phase != "store":
				return
			scope = progression.ad_day()
		"materials":
			if phase not in ["hangar", "store"]:
				return
			scope = progression.ad_day()
		"double", "boss":
			if phase != "result" or not bool(_result.get("ok", false)):
				return
		"revive":
			var flight := _combat_actor()
			if phase != "revive" or not is_instance_valid(flight) or not flight.can_revive():
				return
		_:
			if phase != "store" or (placement not in Operations.DAILY_ADS and placement != "weekly_bonus"):
				return
			scope = progression.ad_day()
	if progression.ad_eligible(placement, scope):
		ads.request(placement, scope)
	else:
		_ad_status("claimed", "Ta nagroda nie jest już dostępna.")


func _ad_status(state: String, message: String) -> void:
	_ad_message = message
	match phase:
		"store":
			_shop_status(state, message)
		"result":
			_refresh_result()
		"revive":
			ui.show_revive(ads.busy(), message)
		"hangar":
			ui.show_hangar(_hangar_data(), ui.hangar_tab())


func _credit_ad(placement: String, scope: String) -> void:
	var flight := _combat_actor()
	if placement == "revive" and (phase != "revive" or scope != _flight_id or not is_instance_valid(flight) or not flight.can_revive()):
		return
	var outcome := progression.claim_rewarded_ad(placement, scope)
	if outcome.ok:
		_wheel_result = int(outcome.get("wheel_index", -1))
		_ad_diagnostic("granted", placement)
		var fields := {"placement": placement, "source": ads.source()}
		metrics.record("reward_granted", fields.merged(outcome.reward))
	elif outcome.state == "save":
		_ad_diagnostic("save_error", placement)
	if outcome.ok and scope == _flight_id:
		match placement:
			"revive":
				phase = "combat"
				flight_audio.set_scene(phase)
				flight.revive()
				ui.show_hud()
				return
			"double", "boss":
				for key: String in outcome.reward:
					_result[key] += outcome.reward[key]
				flight_audio.play_event("reward")
	elif outcome.ok and phase == "store" and placement in ["bonus", "materials"]:
		_shop_reveal = placement
	_ad_status(outcome.state, outcome.message)


func _open_settings() -> void:
	if phase != "menu" and phase != "pause":
		return
	_settings_origin = phase
	phase = "settings"
	flight_audio.play_event("navigation")
	flight_audio.set_scene(phase)
	get_viewport().gui_release_focus()
	ui.process_mode = Node.PROCESS_MODE_DISABLED
	_settings = AudioSettings.new()
	_settings.name = "AudioSettings"
	_settings.initial_mix = mix_preferences.levels
	_settings.initial_graphics = mix_preferences.graphics
	_settings.privacy_required = ads.privacy_required
	_settings.privacy_policy_url = _privacy_policy_url
	_settings.telemetry_available = _telemetry_bridge != null
	if _settings.telemetry_available:
		_settings.analytics_allowed = _telemetry_bridge.analyticsConsent()
		_settings.crashes_allowed = _telemetry_bridge.crashReportsConsent()
		_settings.test_crash_report_available = OS.is_debug_build() and _telemetry_bridge.has_method("recordTestCrashReport")
		_settings.test_crash_report_requested.connect(_record_test_crash_report)
	_settings.diagnostics_available = _diagnostics_available()
	_settings.diagnostics_enabled = is_instance_valid(_debug_metrics)
	_settings.diagnostic_summary = diagnostics.status()
	_settings.mix_previewed.connect(_preview_audio)
	_settings.privacy_requested.connect(ads.show_privacy)
	_settings.diagnostics_changed.connect(_set_debug_metrics)
	_settings.diagnostics_export_requested.connect(_export_diagnostics)
	_settings.effects_sample_requested.connect(flight_audio.play_event.bind("equip"))
	_settings.confirmed.connect(_confirm_settings)
	_settings.cancelled.connect(_cancel_settings)
	ui.get_parent().add_child(_settings)


func _record_test_crash_report() -> void:
	if _telemetry_bridge != null and is_instance_valid(_settings):
		_settings.show_test_crash_report(_telemetry_bridge.recordTestCrashReport())


func _set_debug_metrics(enabled: bool) -> void:
	if not _diagnostics_available() or enabled == is_instance_valid(_debug_metrics):
		return
	if not enabled:
		_debug_metrics.queue_free()
		_debug_metrics = null
		return
	_debug_metrics = DebugFlightMetrics.new()
	_debug_metrics.name = "DebugFlightMetrics"
	_debug_metrics.arena_provider = func() -> Node: return _combat_actor() if phase in ["combat", "pause"] else null
	_debug_metrics.live_frame = func() -> bool: return phase == "combat" and not _app_in_background
	_debug_metrics.diagnostics = diagnostics
	ui.get_parent().add_child(_debug_metrics)


func _diagnostics_available() -> bool:
	return OS.is_debug_build()


func _ad_diagnostic(state: String, placement: String) -> void:
	if not _diagnostics_available() or not diagnostics.record_ad(state, placement):
		return
	print("GalaxyStrikeQA ad=%s placement=%s" % [state, placement if not placement.is_empty() else "none"])
	if is_instance_valid(_settings):
		_settings.update_diagnostics(diagnostics.status())


func _ad_presentation(showing: bool) -> void:
	_ad_fullscreen = showing
	_sync_audio_focus()


func _sync_audio_focus() -> void:
	if is_instance_valid(flight_audio):
		flight_audio.set_external_silence(_ad_fullscreen or _app_in_background)


func _export_diagnostics() -> void:
	if not _diagnostics_available() or not is_instance_valid(_settings):
		return
	var bridge := Engine.get_singleton("GalaxyCommerce") if Engine.has_singleton("GalaxyCommerce") else null
	var payload := JSON.stringify(diagnostics.report(mix_preferences.graphics, DisplayServer.window_get_size(), bridge), "  ")
	var file := FileAccess.open(diagnostic_path, FileAccess.WRITE)
	if file == null:
		_settings.show_export_status("Nie udało się utworzyć raportu diagnostycznego.")
		return
	file.store_string(payload)
	file.close()
	_settings.show_export_status("Zapisano galaxy-strike-diagnostics.json.")
	if bridge != null:
		bridge.shareDiagnostics(payload)
	elif DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(payload)


func _ad_privacy_changed(required: bool, message: String) -> void:
	if is_instance_valid(_settings):
		_settings.update_privacy(required, message)


func _preview_audio(values: Vector3) -> void:
	flight_audio.set_mix(values.x, values.y, values.z)


func _confirm_settings(values: Vector3, visual: Dictionary) -> void:
	if not mix_preferences.save_settings(values, visual):
		_settings.show_save_error()
		return
	if _telemetry_bridge != null:
		_telemetry_bridge.setTelemetryConsent(_settings.analytics_allowed, _settings.crashes_allowed)
	_apply_graphics()
	_close_settings()


func _apply_graphics() -> void:
	var tuning := Graphics.tuning(mix_preferences.graphics)
	if DisplayServer.get_name() != "headless":
		Engine.max_fps = tuning.fps_cap
	var actor := _combat_actor()
	if is_instance_valid(actor) and actor.has_method("set_visual_settings"):
		actor.set_visual_settings(tuning)


func _cancel_settings() -> void:
	_preview_audio(mix_preferences.levels)
	_close_settings()


func _close_settings() -> void:
	_settings.get_parent().remove_child(_settings)
	_settings.queue_free()
	_settings = null
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	phase = _settings_origin
	flight_audio.set_scene(phase)
	flight_audio.play_event("navigation")


func _discard_arena() -> void:
	if not is_instance_valid(arena):
		return
	remove_child(arena)
	arena.queue_free()
	arena = null
