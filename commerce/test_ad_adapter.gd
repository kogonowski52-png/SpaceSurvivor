extends "res://commerce/ad_adapter.gd"
## Time and outcomes are simulated locally. There is no ad SDK or ad impression.

var scenario := "rewarded"
var response_delay := 0.55
var interstitial_enabled := false
var interstitial_scenario := "unavailable"
var interstitial_requests := 0


func is_test() -> bool:
	return true


func show_rewarded(request_id: String, _placement: String) -> void:
	_deliver.call_deferred(request_id, scenario)


func supports_interstitial() -> bool:
	return interstitial_enabled


func show_interstitial(request_id: String) -> void:
	interstitial_requests += 1
	_deliver.call_deferred(request_id, interstitial_scenario)


func _deliver(id: String, outcome: String) -> void:
	diagnostic.emit(id, "loading")
	if response_delay > 0:
		await get_tree().create_timer(response_delay).timeout
	if outcome == "dismissed":
		diagnostic.emit(id, "showing")
	answered.emit(id, "rewarded" if outcome == "repeat" else outcome)
	if outcome == "repeat":
		answered.emit(id, "rewarded")
