# Galaxy Strike · Android 1.3.1

Pakiet to **`com.galaxystrike.spacesurvivor`**, zgodny z dotychczasowym APK. Aktualizacja ma wersję **1.3.1** i kod **16**. Wszystkie trzy presety Androida ustawiają **target SDK 36** i **min SDK 24**. ABI obejmują arm64-v8a oraz x86_64. Zachowaj ten identyfikator w Google Play Console i AdMob. Publiczne płatności pozostają wyłączone.

## Zweryfikowane wersje

| Komponent | Wersja |
| --- | --- |
| Godot i szablon Android | 4.7.2.stable |
| Gradle / Android Gradle Plugin | 8.11.1 / 8.6.1 |
| Java / Android SDK / Build Tools | JDK 17 / Android 36 / 36.1.0 |
| Google Mobile Ads | 25.5.0 |
| User Messaging Platform | 4.0.0 |
| Google Play Billing | 9.1.0 |

Konfiguracja i wrapper pochodzą z taga Godot 4.7.2. Natywny most korzysta z pluginu v2 i adnotacji `@UsedByGodot`. Wersja 1.3.1 zachowuje zależności bazy 1.3.0-rc1. Oficjalne metadane Maven wskazują Mobile Ads 25.5.0 i UMP 4.0.0 jako aktualne. Billing 9.1.0 zachowano dla tej integracji. Przykład Rewarded od Google opisuje użycie SDK, UMP i identyfikatory reklam testowych. [Godot 4.7.2 Android](https://github.com/godotengine/godot/tree/4.7.2-stable/platform/android/java) · [Godot v2](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/platform/android/android_plugin.rst) · [Mobile Ads](https://dl.google.com/dl/android/maven2/com/google/android/gms/play-services-ads/maven-metadata.xml) · [UMP](https://dl.google.com/dl/android/maven2/com/google/android/ump/user-messaging-platform/maven-metadata.xml) · [Billing](https://dl.google.com/dl/android/maven2/com/android/billingclient/billing/maven-metadata.xml) · [Przykład Google Rewarded](https://github.com/googleads/googleads-mobile-android-examples/tree/eac5db1a64ff2858676c98889c275cef926e3ab6/java/admob/RewardedVideoExample)

Wartość 36 jest jawna we wszystkich presetach Androida. Bezpośredni odczyt stron pomocy Google Play w tej chmurze zwracał HTTP 403. Przed zgłoszeniem aktualizacji sprawdź wymagania obowiązujące w Play Console. [Wymagania poziomu docelowego Google Play](https://support.google.com/googleplay/android-developer/answer/11926878)

## Budowa i instalacja APK

1. Zainstaluj JDK 17, oficjalne szablony eksportowe Godot 4.7.2 stable oraz pakiety Android SDK `platforms;android-36`, `build-tools;36.1.0` i `platform-tools`. Zaakceptuj licencje SDK. W Godot ustaw ścieżki **Editor Settings → Export → Android** do JDK i SDK.
2. W katalogu repozytorium uruchom poniższe polecenia. Skrypt przygotowania korzysta z `android_source.zip` i przypina sumę kontrolną wrappera Gradle. Przy niestandardowej lokalizacji przekaż ścieżkę do archiwum jako argument. Wygenerowany katalog `android/build` pozostaje lokalny.

```sh
bash tools/prepare_android.sh
mkdir -p build/android
godot --headless --editor --import
godot --headless --export-debug Android build/android/GalaxyStrike-Android-debug.apk
adb install -r build/android/GalaxyStrike-Android-debug.apk
```

APK debug i podpis aplikacji z Google Play wykorzystują zwykle inne klucze. Jeśli telefon ma zainstalowaną inną wersję o tym samym pakiecie, Android może odrzucić aktualizację. Do zachowania danych używaj aktualizacji podpisanych tym samym kluczem lub wybierz osobne urządzenie do testów. [Godot i eksport na Androida](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/export/exporting_for_android.rst)

## AdMob i formularze prywatności

APK debug, strukturalny AAB QA i podpisany AAB do testów licencyjnych korzystają z oficjalnych przykładów Google. Wariant `play` przekazuje produkcyjne identyfikatory przez Gradle do manifestu i wymaga `GALAXY_PRIVACY_POLICY_URL`. Billing pozostaje zablokowany w wariancie produkcyjnym. Manifest zachowuje dotychczasowe usuwanie opcjonalnych uprawnień AD_ID oraz AdServices. [Identyfikatory, UMP i app-ads.txt](ADMOB_SETUP_PL.md)

Natywny most obsługuje pięć miejsc Rewarded i jeden Interstitial. Wersja desktopowa utrzymuje jawnie oznaczony symulator. Kroki weryfikacji zgód, wygasania i niedostępnej reklamy opisuje plan prób. [Scenariusze Androida](release/google-play/PLAY_TESTING.md)

## Produkty i testy Google Play

Utwórz aktywne **produkty jednorazowe** z pojedynczą zwykłą opcją zakupu. Wyłącz zakup wielu sztuk jednocześnie. Ustal ceny w Google Play Console. Gra pobiera z `ProductDetails` nazwę, token opcji i cenę sformatowaną w walucie sklepu gracza. Niedostępna oferta nie otrzymuje ceny zastępczej.

| Identyfikator | Rozliczenie po stronie serwera |
| --- | --- |
| `gs_starter_v1` | `acknowledge` |
| `gs_crystals_100` | `consume` |
| `gs_crystals_350` | `consume` |
| `gs_crystals_900` | `consume` |
| `gs_helion_pass_v1` | `acknowledge` |

Powyższe produkty są jedynymi obsługiwanymi przez natywny katalog i jego backend. Helion pozostaje bezterminowym produktem jednorazowym. Pięć proponowanych SKU jest dostępnych w symulatorze. Publikację tych SKU poprzedza zatwierdzenie zawartości i cen, utworzenie produktów i przygotowanie zaufanego rozliczania po stronie serwera. [Katalog propozycji](ECONOMY_1_1.md#propozycje-cen-do-zatwierdzenia)

Dodaj konta w **License testing** i udostępnij podpisaną kompilację w kanale wewnętrznym. Ustaw `GALAXY_PLAY_MODE=test`, `GALAXY_PURCHASE_SERVER` na HTTPS wdrożonego portfela testowego i `GALAXY_ENABLE_LICENSE_CHECKOUT=1`. Oddzielny serwer musi zezwolić na test licencyjny. Na urządzeniu użyj konta testera i sprawdź, czy ekran Google Play pokazuje metodę testową. Użyj wyłącznie karty testowej przy weryfikacji. Sklep pyta o aktualne zakupy przy uruchomieniu i wznowieniu oraz po wybraniu **Przywróć zakupy Google Play**. Płatność oczekująca pozostaje bez wypłaty do potwierdzenia. Przetestuj powodzenie, anulowanie, kartę odrzuconą, kartę testową z opóźnioną płatnością oraz przywrócenie na tym samym koncie po restarcie. [Integracja Billing](https://developer.android.com/google/play/billing/integrate) · [Testowanie Google Play Billing](https://developer.android.com/google/play/billing/test)

## Weryfikator i portfel zakupów

Portfel zatwierdza płatne Crystals, wydatki i zwroty na serwerze. Gdy Publisher API potwierdzi anulowanie zamówienia podczas weryfikacji, serwer księguje zwrot od razu. Worker okresowych zwrotów może bezpiecznie ponowić tę operację. Saldo i przypisane do niego przedmioty odtwarza tożsamość pilota po ponownym połączeniu konta. Waluta zdobyta w grze nadal korzysta z profilu lokalnego. Backend, wydawanie kodów testowych, utrzymanie bazy i odzyskiwanie salda opisuje przewodnik serwera. [Portfel i wdrożenie testowe](server/WALLET_0_7_PL.md)

## Podpisany AAB do dystrybucji

Użyj istniejącego klucza przesyłania powiązanego z pakietem w Play Console. Podaj poza repozytorium `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`, publiczny `GALAXY_PRIVACY_POLICY_URL` (`https://warszawa-uslugi.pl/privacy.html`) i odcisk `GALAXY_PLAY_UPLOAD_CERT_SHA256` z **App integrity**. Jeżeli klucz ma odrębne hasło wpisu, podaj je w `ANDROID_KEY_PASSWORD`. Skrypt podpisuje gotowy AAB przez `jarsigner` z użyciem istniejącego klucza PKCS#12.

```sh
bash tools/build_android_rc.sh play build/android/GalaxyStrike-1.3.1-Play.aab
```

Skrypt porównuje podpis AAB z kluczem przesyłania. Gdy ustawiono `BUNDLETOOL_JAR`, waliduje też strukturę. Jeżeli kod 16 wystąpił w którymkolwiek kanale Play, ustaw wartość większą od najwyższej użytej we wszystkich presetach Androida. Ręczny workflow **Android Play update** przygotowuje APK i podpisany AAB jako artefakty GitHub Actions. [Aktualizacja i podpisywanie](JAK_OPUBLIKOWAC_GALAXY_STRIKE_GOOGLE_PLAY.md)

## Testy projektu

```sh
python3 -m unittest discover -s server -v
bash tests/run.sh --full-mission
```

Test serwera korzysta z kontrolowanych odpowiedzi Publisher API. Test Godot obejmuje przywracanie salda, błędy zapisu i niedostępność sieci. Wersja stacjonarna korzysta z oznaczonego symulatora. Stan prób na telefonie i wyniki eksportu znajdują się w raporcie. [Scenariusze Androida](release/google-play/PLAY_TESTING.md)
