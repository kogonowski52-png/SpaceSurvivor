# Katalog Google Play · Galaxy Strike 1.4.0

W Play Console otwórz **Monetyzacja w Google Play → Produkty → Produkty jednorazowe** dla `com.galaxystrike.spacesurvivor`. Tabela zawiera wszystkie 24 produkty. Ceny PLN są propozycją dla Polski. [Arkusz CSV do pracy ręcznej](produkty-play.csv). W grze cena i waluta pochodzą z aktywnej opcji zakupu `ProductDetails` dla konta kupującego. Dla każdej pozycji utwórz standardową opcję zakupu bez wynajmu, zamówienia przedpremierowego i wielokrotnej ilości. Jeżeli SKU już istnieje, użyj istniejącego produktu oraz zachowaj historię uprawnień. Produkty `Consume` są ponownie kupowalne po rozliczeniu na serwerze. VIP korzysta z zakupu jednorazowego i 30-dniowego uprawnienia serwerowego.

| SKU | Nazwa | Proponowana cena | Rozliczenie | Zawartość i opis |
| --- | --- | ---: | --- | --- |
| `gs_starter_v1` | Pakiet startowy | 6,99 zł | Acknowledge | 600 Credits, 120 Crystals i skórka Peregrine · Ion. |
| `gs_rookie_v1` | Pakiet początkującego pilota | 9,99 zł | Acknowledge | 1000 Credits, 190 Crystals i 150 materiałów. |
| `gs_remove_ads_v1` | Bez reklam automatycznych | 9,99 zł | Acknowledge | Wyłącza reklamy pełnoekranowe między lotami. Nagrody za dobrowolne reklamy pozostają dostępne. |
| `gs_galaxy_vip_30d_v1` | Galaxy VIP | 14,99 zł | Consume | Dostęp na 30 dni. Bez reklam automatycznych. Złote poszycie i smuga VIP oraz codziennie 180 Credits, 5 Crystals i 30 materiałów. |
| `gs_helion_pass_v1` | Przepustka Helion | 19,99 zł | Acknowledge | Bezterminowy dostęp do dodatkowych nagród za 1, 3 i 6 rozegranych lotów. |
| `gs_season_premium_s1` | Karnet sezonowy Premium | 19,99 zł | Acknowledge | Odblokowuje tor Premium Operacji Helion z 30 poziomami nagród. |
| `gs_crystals_100` | 100 Crystals | 4,99 zł | Consume | Dodaje 100 Crystals do portfela. |
| `gs_crystals_350` | 350 Crystals | 14,99 zł | Consume | Dodaje 350 Crystals do portfela. |
| `gs_crystals_900` | 900 Crystals | 29,99 zł | Consume | Dodaje 900 Crystals do portfela. |
| `gs_crystals_2000` | 2000 Crystals | 59,99 zł | Consume | Dodaje 2000 Crystals do portfela. |
| `gs_crystals_5000` | 5000 Crystals | 119,99 zł | Consume | Dodaje 5000 Crystals do portfela. |
| `gs_materials_small_v1` | Mały pakiet materiałów | 4,99 zł | Consume | Dodaje 230 materiałów. |
| `gs_materials_large_v1` | Duży pakiet materiałów | 14,99 zł | Consume | Dodaje 850 materiałów. |
| `gs_credits_small_v1` | Mały pakiet Credits | 4,99 zł | Consume | Dodaje 1550 Credits. |
| `gs_credits_large_v1` | Duży pakiet Credits | 14,99 zł | Consume | Dodaje 5700 Credits. |
| `gs_arsenal_v1` | Pakiet uzbrojenia | 14,99 zł | Acknowledge | Podajnik impulsowy i rdzeń kolektora. Zawartość jest stała. |
| `gs_hangar_supply_v1` | Zaopatrzenie hangaru | 11,99 zł | Acknowledge | 480 Credits i 140 materiałów do ulepszeń statku. |
| `gs_elite_pilot_v1` | Pakiet elitarnego pilota | 24,99 zł | Acknowledge | 3350 Credits, 610 Crystals i 370 materiałów. |
| `gs_legendary_ship_v1` | Pakiet legendarnego statku | 39,99 zł | Acknowledge | Poszycie Aurora · Celestial, 5300 Credits, 1110 Crystals i 660 materiałów. Statek odblokujesz w grze. |
| `gs_fleet_commander_v1` | Pakiet dowódcy floty | 49,99 zł | Acknowledge | 7400 Credits, 1470 Crystals i 1020 materiałów. |
| `gs_galactic_xxl_v1` | Pakiet galaktyczny XXL | 99,99 zł | Acknowledge | 17000 Credits, 3500 Crystals i 2300 materiałów. |
| `gs_skin_specter_noctis_v1` | Specter · Noctis | 11,99 zł | Acknowledge | Fioletowe poszycie i światła silników Spectera. Parametry lotu pozostają takie same. |
| `gs_skin_aurora_vesper_v1` | Aurora · Vesper | 11,99 zł | Acknowledge | Miętowe poszycie i światła silników Aurory. Parametry lotu pozostają takie same. |
| `gs_pilot_fx_prism_v1` | Prism | 9,99 zł | Acknowledge | Fioletowe smugi silników i opalizujące pociski dla wszystkich statków. |

Crystals z zakupów i skumulowany okres VIP są przechowywane na koncie. Credits i materiały z pakietów trafiają raz do profilu instalacji, która dokonała zakupu. Po zwrocie nowej transakcji serwer cofa przyznane Crystals i uprawnienia, a oryginalna instalacja rozlicza dostarczone Credits i materiały przy synchronizacji. Nagrody odebrane wcześniej z karnetu lub VIP pozostają w profilu. Odtworzenie zakupów po reinstalacji wymaga ponownego połączenia tego samego konta zakupowego. Przepustka Helion pozostaje oddzielnym, bezterminowym uprawnieniem.
