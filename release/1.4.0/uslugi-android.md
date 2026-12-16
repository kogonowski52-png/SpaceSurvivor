# Usługi Android · Galaxy Strike 1.4.0

## AdMob i UMP

W AdMob otwórz aplikację Android powiązaną z `com.galaxystrike.spacesurvivor` i wybierz **Jednostki reklamowe → Dodaj jednostkę reklamową**. Wybierz typ **Z nagrodą** dla sześciu nowych pozycji i zapisz format `ca-app-pub-…/…` każdej jednostki. Dodaj je jako zmienne środowiska `google-play` w GitHub Actions lub eksportu lokalnego. Przed zbudowaniem wydania wymagane jest podanie wszystkich sześciu identyfikatorów. Preflight sprawdza ich format, zgodność z wydawcą i unikalność oraz porównuje zmienne z sześcioma polami manifestu. Na Androidzie QA wszystkie umiejscowienia używają oficjalnych jednostek testowych Google. UMP nadal obsługuje zgodę i jej zmianę w aplikacji.

| Jednostka | Typ | Umiejscowienie i limit | Zmienna |
| --- | --- | --- | --- |
| Galaxy Strike · Między lotami | Pełnoekranowa | Wynik → hangar, atlas, menu lub kolejny lot. Zwycięstwo i porażka używają tego samego licznika. Domyślnie co 2. zapisany lot poza samouczkiem, co najmniej 180 s od ostatniej reklamy pełnoekranowej. | Istniejąca `GALAXY_ADMOB_INTERSTITIAL` |
| Galaxy Strike · Credits | Z nagrodą | Nagrody lub Polecane, raz dziennie | Istniejąca `GALAXY_ADMOB_REWARDED_BONUS` |
| Galaxy Strike · Podwojenie wyniku | Z nagrodą | Raz za wygrany lot | Istniejąca `GALAXY_ADMOB_REWARDED_DOUBLE` |
| Galaxy Strike · Ożywienie | Z nagrodą | Raz w locie z dostępną kontynuacją | Istniejąca `GALAXY_ADMOB_REWARDED_REVIVE` |
| Galaxy Strike · Materiały | Z nagrodą | Sklep lub hangar, raz dziennie | Istniejąca `GALAXY_ADMOB_REWARDED_MATERIALS` |
| Galaxy Strike · Bonus bossa | Z nagrodą | Raz za kwalifikujące się zwycięstwo z bossem | Istniejąca `GALAXY_ADMOB_REWARDED_BOSS` |
| Galaxy Strike · Crystals dzienne | Z nagrodą | Nagrody, 3 Crystals raz dziennie | `GALAXY_ADMOB_REWARDED_CRYSTALS` |
| Galaxy Strike · Skrzynia dzienna | Z nagrodą | Nagrody, dodatkowa skrzynia raz dziennie | `GALAXY_ADMOB_REWARDED_CRATE` |
| Galaxy Strike · Obrót koła | Z nagrodą | Nagrody, dodatkowy obrót raz dziennie | `GALAXY_ADMOB_REWARDED_WHEEL` |
| Galaxy Strike · Próba wyzwania | Z nagrodą | Nagrody, raz dziennie. Próba daje 25 XP za następny kwalifikujący się lot. Maksymalnie 2 niewykorzystane próby. | `GALAXY_ADMOB_REWARDED_CHALLENGE` |
| Galaxy Strike · Podwojenie dzienne | Z nagrodą | Nagrody, raz po odebraniu dziennej skrzyni | `GALAXY_ADMOB_REWARDED_DAILY_DOUBLE` |
| Galaxy Strike · Bonus tygodniowy | Z nagrodą | Nagrody, raz tygodniowo po siedmiu kwalifikujących się lotach | `GALAXY_ADMOB_REWARDED_WEEKLY_BONUS` |

`GALAXY_INTERSTITIAL_MISSIONS` przyjmuje 2 lub 3. `GALAXY_INTERSTITIAL_COOLDOWN` przyjmuje 180 lub 120 sekund. Ustaw krótszy odstęp w osobnej kompilacji do testów. Reklamy nagradzane mają na Androidzie ośmiosekundową przerwę po zamknięciu poprzedniej reklamy. VIP i bezterminowy produkt bez reklam wyłączają automatyczne pełnoekranowe reklamy. Sklep nie oferuje przyspieszania ulepszeń, ponieważ warsztat instaluje je natychmiast. [Konfiguracja UMP](https://developers.google.com/admob/android/privacy)

## Firebase, GA4 i Crashlytics

1. W Firebase Console otwórz dotychczasowy projekt aplikacji. Jeśli aplikacja nie ma projektu, wybierz **Utwórz projekt**, włącz Google Analytics i podłącz właściwą usługę GA4. W istniejącym projekcie powiązanie sprawdzisz przez **Ustawienia projektu → Integracje → Google Analytics**. Dla kompilacji testowych warto użyć osobnego projektu Firebase.
2. W **Ustawienia projektu → Ogólne → Twoje aplikacje** wybierz Android i zarejestruj dokładnie `com.galaxystrike.spacesurvivor`. Jeżeli aplikacja o tym pakiecie już istnieje, wybierz ją. Pobierz jej plik `google-services.json`.
3. Przechowuj plik poza repozytorium. Do prywatnego eksportu debug użyj `GALAXY_FIREBASE_CONFIG=/pełna/ścieżka/google-services.json bash tools/build_android_rc.sh debug build/android/GalaxyStrike-1.4.0-Firebase-QA.apk`. Gradle kompiluje zasoby klienta Firebase i dodaje identyfikator Crashlytics. Surowy JSON pozostaje poza paczką.
4. W AdMob otwórz **Aplikacje → Galaxy Strike → Ustawienia aplikacji → Połącz z Firebase**. W GA4 sprawdź właściwy strumień aplikacji w **Administracja → Zbieranie i modyfikowanie danych → Strumienie danych**. Połącz także Google Play z usługą GA4 w integracjach produktowych, o ile konto ma do tego uprawnienia. Identyfikator `G-…` nie jest wymagany w kodzie Androida.
5. W zarejestrowanym projekcie otwórz **Ustawienia projektu → Integracje → Google Analytics** i sprawdź nazwę połączonej usługi GA4. W tej usłudze otwórz **Administracja → Zbieranie i modyfikowanie danych → Strumienie danych** i sprawdź, czy jest strumień Androida dla `com.galaxystrike.spacesurvivor`. Jeśli projekt nie ma powiązania, połącz go z wybraną usługą GA4 w integracji Firebase.
6. Zainstaluj APK z Firebase na telefonie lub emulatorze z ADB. Użyj urządzenia testowego lub instalacji o zgodnym podpisie debug. Włącz DebugView przed uruchomieniem gry.

   ```sh
   adb devices
   adb install -r GalaxyStrike-1.4.0-Firebase-QA.apk
   adb shell setprop debug.firebase.analytics.app com.galaxystrike.spacesurvivor
   adb shell am force-stop com.galaxystrike.spacesurvivor
   ```

   Uruchom grę i wybierz **Ustawienia → Prywatność → Statystyki gry i zakupów → Zapisz**. Otwórz sklep, przewiń ofertę, a potem rozpocznij i zakończ lot. W **GA4 → Administracja → Wyświetlanie danych → DebugView** wybierz urządzenie. Oczekuj `gs_store_open`, `gs_offer_view`, `gs_level_start` oraz `gs_level_complete` albo `gs_level_fail`. Otwórz zdarzenie, by sprawdzić jego parametry, np. `mode`, `ship`, `level` lub `offer`. Dodatkowe zdarzenia reklamowe i zakupowe pojawią się po wykonaniu odpowiadających im akcji w odpowiedniej kompilacji.

   Po teście wyłącz tryb poleceniem `adb shell setprop debug.firebase.analytics.app .none.`. Zdarzenia z DebugView służą do kontroli odbioru i są wykluczane z raportów zbiorczych Analytics.
7. Aktywnych graczy sprawdzaj w **GA4 → Raporty → Czas rzeczywisty**. Instalacje w raportach pozyskania korzystają z automatycznego `first_open`, a raporty zaangażowania i eksploracje pokazują sesje, DAU, WAU, MAU i kohorty retencji D1/D7/D30. Wersja aplikacji trafia do raportów z automatycznych wymiarów Firebase. Dane dotyczą graczy, którzy włączyli statystyki. DebugView pokazuje zdarzenia testowe, a raporty zbiorcze mogą pojawić się z opóźnieniem.
8. W **GA4 → Raporty → Zarabianie** sprawdzaj przychód z reklam i zakupów po powiązaniu kont. `gs_ad_shown` mierzy umiejscowienie, a `gs_purchase_result` wynik weryfikacji. Integracja AdMob zbiera przychód z automatycznego `ad_impression`, dlatego kod nie wysyła drugiego zdarzenia przychodu z `onPaidEvent`. Przychód z zakupów korzysta z automatycznego `in_app_purchase` z integracji Google Play. Sprawdź oba źródła na koncie właściciela przed użyciem raportów do rozliczeń.
9. W APK debug włącz i zapisz **Raporty awarii**, ponownie otwórz **Ustawienia → Prywatność** i wybierz **Wyślij testowy raport**. To kolejkuje raport niefatalny bez zamykania gry. Uruchom grę ponownie i w **Firebase → Crashlytics** sprawdź raport `Galaxy Strike QA: Crashlytics test report` oraz wersję aplikacji 1.4.0. SDK obsługuje także awarie natywne. Do symbolikacji Godota użyj zgodnych symboli debug dla dokładnie użytej wersji silnika i ABI, jeżeli są dostępne, oraz opublikuj je do właściwego projektu Crashlytics.

Statystyki i raporty awarii mają osobne zgody i są domyślnie wyłączone. Zgoda na Analytics nie włącza personalizacji reklam. UMP obsługuje własną zgodę reklamową. Przed produkcją zaktualizuj publiczną politykę prywatności i formularz Google Play Data Safety zgodnie z rzeczywistym użyciem SDK, odbiorcami danych i konfigurowaną retencją. [DebugView](https://firebase.google.com/docs/analytics/debugview) · [Crashlytics NDK](https://firebase.google.com/docs/crashlytics/ndk-reports) · [Data Safety](https://support.google.com/googleplay/android-developer/answer/10787469)

## Plik Firebase w GitHub Actions

W repozytorium otwórz **Settings → Environments → google-play → Environment secrets**. Zapisz jednowierszową zawartość pliku w Base64 pod nazwą `FIREBASE_ANDROID_CONFIG_B64`. Zalogowane konto z uprawnieniami może zapisać ten sekret przez GitHub CLI bez wypisywania wartości do terminala.

```sh
base64 < "/pełna/ścieżka/google-services.json" | tr -d '\r\n' |
  gh secret set FIREBASE_ANDROID_CONFIG_B64 --env google-play --repo kogonowski52-png/SpaceSurvivor
```

Gdy aktualizacja workflow znajdzie się w `main`, uruchom **Actions → Android Play update → Run workflow** z domyślną opcją `firebase_qa_only`. Zadanie odczyta sześć zmiennych AdMob i porówna je z manifestem wydania. Następnie zbuduje APK z konfiguracją Firebase i testowymi jednostkami reklamowymi Google, sprawdzi podpis, zasoby, rejestrację Crashlytics i domyślne ustawienia zgód oraz usunie pliki tymczasowe. Ten tryb działa bez klucza przesyłania, bez podawania kodu Play i bez udostępniania skonfigurowanego APK jako publicznego artefaktu. Tryb podpisywania Play wymaga tego samego sekretu Firebase oraz potwierdzenia kodu i klucza przesyłania.

## Zakupy licencyjne i wydanie

1. W Play Console sprawdź **Eksplorator pakietów aplikacji** i wszystkie ścieżki dystrybucji. Przekaż najwyższy użyty `versionCode` jako `highest_play_version_code` przy ręcznym uruchomieniu workflow. Lokalne podpisywanie wymaga `GALAXY_PLAY_HIGHEST_VERSION_CODE`. Kandydat 17 jest dopuszczalny tylko wtedy, gdy jest wolny i wyższy od wszystkich użytych kodów.
2. Wybierz istniejący klucz przesyłania Google Play. Skonfiguruj sekrety repozytorium `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` i zgodny odcisk `GALAXY_PLAY_UPLOAD_CERT_SHA256`. Właściciel wprowadza wartości bezpiecznie w ustawieniach GitHub. Nie umieszczaj klucza ani jego haseł w plikach repozytorium.
3. Dodaj pozycje z tabeli produktów i skonfiguruj **Testowanie licencji** oraz wewnętrzną ścieżkę dla uprawnionych testerów. Ustaw Android Publisher API i poświadczenia serwera opisane w [instrukcji portfela](../../server/WALLET_0_7_PL.md). Przekaż adres HTTPS portfela testowego jako `GALAXY_PURCHASE_SERVER`, włącz `GALAXY_ENABLE_LICENSE_CHECKOUT=1` oraz `GALAXY_ENABLE_DRAFT_CATALOG=1` i zbuduj wariant `play-license`. Na serwerze ustaw tryb `test`, `STRIKE_ENABLE_LICENSE_CHECKOUT=1` i `STRIKE_ENABLE_DRAFT_CATALOG=1`. Zainstaluj AAB przez wewnętrzną ścieżkę Google Play i połącz testowe konto zakupów w aplikacji.
4. Sprawdź wycenę dla regionu, oczekujący zakup, anulowanie, każdą dostawę, rozliczenie consume/acknowledge, przywracanie po reinstalacji, ponowny zakup VIP, zwrot oraz odtworzenie podczas awarii połączenia. Na osobnym koncie sprawdź cofnięcie uprawnień i rozliczenie ujemnego salda. Potwierdź zachowanie niezależnie od Firebase.
5. Produkcyjne rozliczenia nadal mają blokady w aplikacji i serwerze. Przed decyzją o ich zdjęciu zweryfikuj powyższe scenariusze i wdroż produkcyjne logowanie, odzyskiwanie konta oraz bezpieczną obsługę krótkotrwałych sesji zamiast testowych kodów. Uruchomienie workflow podpisuje i udostępnia artefakty w GitHub Actions. Publikacja w Google Play wymaga działania właściciela.
