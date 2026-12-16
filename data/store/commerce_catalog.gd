extends RefCounted
## Stable offer IDs and SKUs. Play prices must come from ProductDetails in a live adapter.

const TABS := {
	"featured": "POLECANE", "packs": "PAKIETY", "crystals": "CRYSTALS", "credits": "CREDITS",
	"materials": "MATERIAŁY", "ships": "STATKI", "skins": "SKÓRKI", "vip": "VIP",
	"season": "KARNET", "free": "NAGRODY",
}
const FEATURED := ["starter", "rookie", "galaxy_vip", "season_premium", "remove_ads", "arsenal_pilot", "hangar_supply"]
const VIP_SECONDS := 30 * 86400
const SKINS := {
	"peregrine_vip": {"title": "Peregrine · VIP", "ship": "peregrine", "tint": Color("#ffc276"), "accent": Color("#ffda95")},
	"aurora_celestial": {"title": "Aurora · Celestial", "ship": "aurora", "tint": Color("#8beeff"), "accent": Color("#b2f3ff")},
	"peregrine_ion": {"title": "Peregrine · Ion", "ship": "peregrine", "tint": Color("#adbfff"), "accent": Color("#aaa1ff")},
	"peregrine_sol": {"title": "Peregrine · Sol", "ship": "peregrine", "tint": Color("#ffcc89"), "accent": Color("#ffbb68")},
	"aegis_frost": {"title": "Aegis · Frost", "ship": "aegis", "tint": Color("#a7dcff"), "accent": Color("#83e4ff")},
	"peregrine_helion": {"title": "Peregrine · Helion", "ship": "peregrine", "tint": Color("#ffc1cf"), "accent": Color("#ff88a9")},
	"specter_noctis": {"title": "Specter · Noctis", "ship": "specter", "tint": Color("#a5a2ff"), "accent": Color("#bca2ff")},
	"aurora_vesper": {"title": "Aurora · Vesper", "ship": "aurora", "tint": Color("#caffca"), "accent": Color("#a2ffc7")},
}
const EFFECTS := {
	"vip_trail": {"title": "VIP · Złoty ślad", "plume": Color("#ffc276"), "shot": Color("#fff1b1")},
	"pilot_fx_prism": {"title": "Prism", "plume": Color("#d59aff"), "shot": Color("#98b5ff")},
}
const ADS := {
	"bonus": {"coins": 150}, "materials": {"materials": 45}, "boss": {"materials": 35},
	"double": {}, "revive": {}, "crystals": {"crystals": 3}, "crate": {"crates": 1},
	"wheel": {}, "challenge": {}, "daily_double": {}, "weekly_bonus": {"coins": 200, "materials": 35},
}
const OFFERS := {
	"rookie": {
		"tab": "packs", "title": "Pakiet początkującego pilota", "subtitle": "Pierwszy przydział",
		"description": "1000 Credits, 190 Crystals i 150 materiałów.",
		"sku": "gs_rookie_v1", "art": "rookie", "kind": "play", "preview": true, "test_price": "9,99 zł", "product_type": "non_consumable",
		"coins": 1000, "crystals": 190, "materials": 150,
	},
	"remove_ads": {
		"tab": "vip", "title": "Bez reklam automatycznych", "subtitle": "Na zawsze",
		"description": "Wyłącza reklamy pełnoekranowe między lotami. Nagrody za dobrowolne reklamy pozostają dostępne.",
		"sku": "gs_remove_ads_v1", "art": "prism", "kind": "play", "preview": true, "test_price": "9,99 zł", "product_type": "non_consumable",
	},
	"galaxy_vip": {
		"tab": "vip", "title": "Galaxy VIP", "subtitle": "30 dni",
		"description": "Bez reklam automatycznych. Złote poszycie i smuga VIP oraz codziennie 180 Credits, 5 Crystals i 30 materiałów.",
		"sku": "gs_galaxy_vip_30d_v1", "art": "peregrine", "kind": "play", "preview": true, "test_price": "14,99 zł", "product_type": "consumable",
	},
	"season_premium": {
		"tab": "season", "title": "Karnet sezonowy Premium", "subtitle": "Operacja Helion",
		"description": "Odblokowuje tor Premium Operacji Helion z 30 poziomami nagród.",
		"sku": "gs_season_premium_s1", "art": "season", "kind": "play", "preview": true, "test_price": "19,99 zł", "product_type": "non_consumable",
	},
	"crystals_2000": {
		"tab": "crystals", "title": "2000 Crystals", "subtitle": "Skład sektorowy",
		"description": "Dodaje 2000 Crystals do portfela.",
		"sku": "gs_crystals_2000", "art": "crystals", "kind": "play", "preview": true, "test_price": "59,99 zł", "product_type": "consumable",
		"crystals": 2000, "art_rank": 3,
	},
	"crystals_5000": {
		"tab": "crystals", "title": "5000 Crystals", "subtitle": "Rezerwa floty",
		"description": "Dodaje 5000 Crystals do portfela.",
		"sku": "gs_crystals_5000", "art": "crystals", "kind": "play", "preview": true, "test_price": "119,99 zł", "product_type": "consumable",
		"crystals": 5000, "art_rank": 3,
	},
	"materials_small": {
		"tab": "materials", "title": "Mały pakiet materiałów", "subtitle": "Skrzynia warsztatu",
		"description": "Dodaje 230 materiałów.",
		"sku": "gs_materials_small_v1", "art": "materials", "kind": "play", "preview": true, "test_price": "4,99 zł", "product_type": "consumable",
		"materials": 230,
	},
	"materials_large": {
		"tab": "materials", "title": "Duży pakiet materiałów", "subtitle": "Kontener warsztatu",
		"description": "Dodaje 850 materiałów.",
		"sku": "gs_materials_large_v1", "art": "materials", "kind": "play", "preview": true, "test_price": "14,99 zł", "product_type": "consumable",
		"materials": 850,
	},
	"credits_small": {
		"tab": "credits", "title": "Mały pakiet Credits", "subtitle": "Kaseta transportowa",
		"description": "Dodaje 1550 Credits.",
		"sku": "gs_credits_small_v1", "art": "credits", "kind": "play", "preview": true, "test_price": "4,99 zł", "product_type": "consumable",
		"coins": 1550,
	},
	"credits_large": {
		"tab": "credits", "title": "Duży pakiet Credits", "subtitle": "Rezerwa hangaru",
		"description": "Dodaje 5700 Credits.",
		"sku": "gs_credits_large_v1", "art": "credits", "kind": "play", "preview": true, "test_price": "14,99 zł", "product_type": "consumable",
		"coins": 5700,
	},
	"elite": {
		"tab": "packs", "title": "Pakiet elitarnego pilota", "subtitle": "Zapas eskadry",
		"description": "3350 Credits, 610 Crystals i 370 materiałów.",
		"sku": "gs_elite_pilot_v1", "art": "fleet", "kind": "play", "preview": true, "test_price": "24,99 zł", "product_type": "non_consumable",
		"coins": 3350, "crystals": 610, "materials": 370,
	},
	"legendary": {
		"tab": "ships", "title": "Pakiet legendarnego statku", "subtitle": "Aurora · Celestial",
		"description": "Poszycie Aurora · Celestial, 5300 Credits, 1110 Crystals i 660 materiałów. Statek odblokujesz w grze.",
		"sku": "gs_legendary_ship_v1", "art": "aurora", "kind": "play", "preview": true, "test_price": "39,99 zł", "product_type": "non_consumable",
		"coins": 5300, "crystals": 1110, "materials": 660, "skin": "aurora_celestial",
	},
	"fleet_commander": {
		"tab": "packs", "title": "Pakiet dowódcy floty", "subtitle": "Zaopatrzenie dowództwa",
		"description": "7400 Credits, 1470 Crystals i 1020 materiałów.",
		"sku": "gs_fleet_commander_v1", "art": "fleet", "kind": "play", "preview": true, "test_price": "49,99 zł", "product_type": "non_consumable",
		"coins": 7400, "crystals": 1470, "materials": 1020,
	},
	"galactic_xxl": {
		"tab": "packs", "title": "Pakiet galaktyczny XXL", "subtitle": "Magazyn sektora",
		"description": "17000 Credits, 3500 Crystals i 2300 materiałów.",
		"sku": "gs_galactic_xxl_v1", "art": "fleet", "kind": "play", "preview": true, "test_price": "99,99 zł", "product_type": "non_consumable",
		"coins": 17000, "crystals": 3500, "materials": 2300, "art_rank": 3,
	},
	"starter": {
		"tab": "packs", "title": "Pakiet startowy", "subtitle": "Wyposażenie pilota",
		"description": "600 Credits, 120 Crystals i skórka Peregrine · Ion.",
		"sku": "gs_starter_v1", "art": "peregrine", "kind": "play", "test_price": "6,99 zł",
		"product_type": "non_consumable", "coins": 600, "crystals": 120, "skin": "peregrine_ion",
	},
	"arsenal_pilot": {
		"tab": "packs", "title": "Pakiet uzbrojenia", "subtitle": "Dwa moduły Rare",
		"description": "Podajnik impulsowy i rdzeń kolektora. Zawartość jest stała.",
		"sku": "gs_arsenal_v1", "product_type": "non_consumable", "kind": "play", "preview": true,
		"art": "arsenal", "items": ["rapid_feed", "collector_core"], "test_price": "14,99 zł",
	},
	"hangar_supply": {
		"tab": "packs", "title": "Zaopatrzenie hangaru", "subtitle": "Pakiet materiałów",
		"description": "480 Credits i 140 materiałów do ulepszeń statku.",
		"sku": "gs_hangar_supply_v1", "product_type": "non_consumable", "kind": "play", "preview": true,
		"art": "supply", "coins": 480, "materials": 140, "test_price": "11,99 zł",
	},
	"crystals_100": {
		"tab": "crystals", "title": "100 Crystals", "subtitle": "Zasobnik", "description": "Dodaje 100 Crystals do portfela.",
		"sku": "gs_crystals_100", "art": "crystals", "art_rank": 1, "kind": "play", "product_type": "consumable", "crystals": 100, "test_price": "4,99 zł",
	},
	"crystals_350": {
		"tab": "crystals", "title": "350 Crystals", "subtitle": "Kontener", "description": "Dodaje 350 Crystals do portfela.",
		"sku": "gs_crystals_350", "art": "crystals", "art_rank": 2, "kind": "play", "product_type": "consumable", "crystals": 350, "test_price": "14,99 zł",
	},
	"crystals_900": {
		"tab": "crystals", "title": "900 Crystals", "subtitle": "Magazyn", "description": "Dodaje 900 Crystals do portfela.",
		"sku": "gs_crystals_900", "art": "crystals", "art_rank": 3, "kind": "play", "product_type": "consumable", "crystals": 900, "test_price": "29,99 zł",
	},
	"skin_ion": {
		"tab": "skins", "title": "Peregrine · Ion", "subtitle": "Fioletowe poszycie", "description": "Skórka dla Peregrine. Bez zmian parametrów lotu.",
		"kind": "wallet", "currency": "crystals", "price": 45, "skin": "peregrine_ion", "art": "peregrine",
	},
	"skin_sol": {
		"tab": "skins", "title": "Peregrine · Sol", "subtitle": "Złote poszycie", "description": "Skórka dla Peregrine. Bez zmian parametrów lotu.",
		"kind": "wallet", "currency": "coins", "price": 950, "skin": "peregrine_sol", "art": "peregrine",
	},
	"skin_frost": {
		"tab": "skins", "title": "Aegis · Frost", "subtitle": "Lodowe poszycie", "description": "Skórka dla Aegis. Bez zmian parametrów lotu.",
		"kind": "wallet", "currency": "crystals", "price": 55, "skin": "aegis_frost", "art": "aegis",
	},
	"skin_specter_noctis": {
		"tab": "skins", "title": "Specter · Noctis", "subtitle": "Skórka Spectera",
		"description": "Fioletowe poszycie i światła silników Spectera. Parametry lotu pozostają takie same.",
		"sku": "gs_skin_specter_noctis_v1", "product_type": "non_consumable", "kind": "play", "preview": true,
		"art": "specter", "skin": "specter_noctis", "test_price": "11,99 zł",
	},
	"skin_aurora_vesper": {
		"tab": "skins", "title": "Aurora · Vesper", "subtitle": "Skórka Aurory",
		"description": "Miętowe poszycie i światła silników Aurory. Parametry lotu pozostają takie same.",
		"sku": "gs_skin_aurora_vesper_v1", "product_type": "non_consumable", "kind": "play", "preview": true,
		"art": "aurora", "skin": "aurora_vesper", "test_price": "11,99 zł",
	},
	"pilot_fx_prism": {
		"tab": "skins", "title": "Prism", "subtitle": "Efekty lotu",
		"description": "Fioletowe smugi silników i opalizujące pociski dla wszystkich statków.",
		"sku": "gs_pilot_fx_prism_v1", "product_type": "non_consumable", "kind": "play", "preview": true,
		"art": "prism", "effect": "pilot_fx_prism", "test_price": "9,99 zł",
	},
	"equipment_patrol": {
		"tab": "ships", "title": "Zestaw patrolowy", "subtitle": "Dwa moduły Rare",
		"description": "Pancerz ceramiczny i napęd plazmowy. Zawartość jest stała.",
		"kind": "wallet", "currency": "coins", "price": 720, "art": "gear",
		"items": ["ceramic_shell", "plasma_sprint"],
	},
	"equipment_signal": {
		"tab": "ships", "title": "Zestaw orbitalny", "subtitle": "Dwa moduły Epic",
		"description": "Reaktor ciemnej materii i kontroler skrzydła. Zawartość jest stała.",
		"kind": "wallet", "currency": "crystals", "price": 80, "art": "gear",
		"items": ["dark_reactor", "wing_controller"],
	},
	"season_helion": {
		"tab": "season", "title": "Przepustka Helion", "subtitle": "Archiwum sezonu",
		"description": "Bezterminowy dostęp do dodatkowych nagród za 1, 3 i 6 rozegranych lotów.",
		"sku": "gs_helion_pass_v1", "product_type": "non_consumable", "kind": "play", "art": "season", "test_price": "19,99 zł",
	},
}
const SEASON := {
	"free_1": {"goal": 1, "crystals": 8}, "free_3": {"goal": 3, "crystals": 12},
	"free_6": {"goal": 6, "crystals": 20},
	"pass_1": {"goal": 1, "coins": 400, "pass": true}, "pass_3": {"goal": 3, "crystals": 30, "pass": true},
	"pass_6": {"goal": 6, "skin": "peregrine_helion", "pass": true},
}


static func from_sku(sku: String) -> String:
	for id: String in OFFERS:
		if OFFERS[id].get("sku", "") == sku and not sku.is_empty():
			return id
	return ""


static func owns_offer(profile: Dictionary, id: String) -> bool:
	var offer: Dictionary = OFFERS.get(id, {})
	if id in profile.commerce.entitlements:
		return true
	if offer.get("kind") != "wallet":
		return false
	if offer.has("skin"):
		return offer.skin in profile.commerce.skins
	if offer.has("items"):
		return offer.items.all(func(item: String) -> bool: return item in profile.inventory)
	return false


static func format_cost(offer: Dictionary) -> String:
	return "%d %s" % [offer.price, "Credits" if offer.currency == "coins" else "Crystals"]
