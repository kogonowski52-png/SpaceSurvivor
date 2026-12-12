# Aktualizacja Galaxy Strike w Google Play

Przygotowywane wydanie **1.3.1** ma kod **16** i aktualizuje istniejącą aplikację `com.galaxystrike.spacesurvivor` z wersji **1.3.0-rc1** (kod **15**). Bazą źródłową jest gałąź `apk-v1.3.0-rc1` i commit `5281263fcfea3a08415ee894b6b8c6d7b6f8260f`. W Play Console wybierz istniejącą aplikację. W **App Bundle Explorer** sprawdź najwyższy kod użyty we wszystkich kanałach. Jeśli wynosi 16 lub więcej, ustaw wartość większą o co najmniej 1 we wszystkich trzech pozycjach `version/code` w `export_presets.cfg`. Nazwa wersji pochodzi z `application/config/version` w `project.godot`. [Poprzednie wydanie](VERSION_VERTICAL_1_3_0_RC1.md) · [Przygotowanie wydania](https://support.google.com/googleplay/android-developer/answer/9859348)

## Przygotowanie podpisanego AAB

1. W **App integrity → App signing** odczytaj SHA-256 **certyfikatu klucza przesyłania**. Użyj tego samego magazynu i aliasu, które odpowiadają certyfikatowi istniejącej aplikacji. Google Play użyje obecnego klucza podpisywania aplikacji do aktualizacji na telefonie. [Podpisywanie Androida](https://developer.android.com/studio/publish/app-signing)
2. Wprowadź istniejący publiczny HTTPS polityki prywatności w `GALAXY_PRIVACY_POLICY_URL`. Sprawdź link na telefonie bez logowania. W AdMob potwierdź jednostki, opublikuj komunikaty prywatności, ustaw urządzenia testowe i sprawdź `app-ads.txt`. [Instrukcja AdMob](ADMOB_SETUP_PL.md)
3. Zbuduj wariant `play` z istniejącym kluczem przesyłania. Lokalnie ustaw prywatne zmienne opisane w instrukcji Androida i uruchom poniższe polecenie. Wariant produkcyjny zachowuje blokadę publicznych zakupów. [Konfiguracja Androida](ANDROID_INTEGRATION.md)

```sh
bash tools/build_android_rc.sh play build/android/GalaxyStrike-1.3.1-Play.aab
```

Workflow **Android Play update** uruchamia się po aktualizacji gałęzi `admob-1.3.1`. Przy uruchomieniu ręcznym workflow musi też być dostępny w domyślnej gałęzi GitHub. Podaj wtedy zweryfikowany najwyższy kod Play jako wejście lub ustaw zmienną `GALAXY_PLAY_HIGHEST_VERSION_CODE` przed wysłaniem gałęzi. Workflow przyjmuje 15 jako wartość domyślną na podstawie zgłoszonej wersji produkcyjnej. Do wgrania kandydata z kodem 16 potrzebne jest potwierdzenie dostępności tego kodu we wszystkich kanałach.

| Zakres w chronionym środowisku `google-play` | Nazwy |
| --- | --- |
| Sekrety istniejącego magazynu PKCS#12 | `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` |
| Opcjonalne nadpisania konfiguracji Play | `GALAXY_PLAY_HIGHEST_VERSION_CODE`, `GALAXY_PRIVACY_POLICY_URL`, `GALAXY_PLAY_UPLOAD_CERT_SHA256` |
| Opcjonalne zmienne | Identyfikatory AdMob z pliku [admob-production.env.example](release/google-play/admob-production.env.example) |

Wartość domyślna polityki w workflow to `https://warszawa-uslugi.pl/privacy.html`. GitHub Actions weryfikuje link HTTPS, podpis, certyfikat przesyłania, strukturę oraz manifest AAB, a następnie udostępnia artefakty w biegu Actions przez trzy dni. Po lokalnym eksporcie użyj `jarsigner -verify` i `bundletool validate`. Odczytaj też manifest i sprawdź pakiet, versionName, versionCode oraz target API. W `bundletool dump config` sprawdź `PAGE_ALIGNMENT_16K`. [Bundletool](https://developer.android.com/tools/bundletool) · [Obsługa stron 16 KB](https://developer.android.com/guide/practices/page-sizes)

## Weryfikacja aktualizacji przed wdrożeniem

1. W istniejącej aplikacji Play utwórz wydanie w kanale wewnętrznym. Zainstaluj aktualizację przez Play na urządzeniu, na którym jest wersja 1.3.0-rc1 i profil z postępem. Porównaj misje, gwiazdy, poziomy, wyposażenie, portfel i prawa Helionu. Testy reklam przeprowadź na zarejestrowanych urządzeniach testowych. [Plan prób](release/google-play/PLAY_TESTING.md)
2. W **App content** potwierdź deklarację reklam, zasady wieku, politykę prywatności i Kartę bezpieczeństwa danych dla rzeczywistej konfiguracji SDK. Sprawdź wymagany target API i wyniki **Pre-launch report** oraz **Android vitals**. [Deklaracje aplikacji](release/google-play/APP_CONTENT.md) · [Data Safety](release/google-play/DATA_SAFETY.md)
3. Dla tej aplikacji sprawdź obecną dystrybucję w 178 krajach/regionach. Uzupełnij informacje o wydaniu i przejrzyj raporty z testu aktualizacji. Decyzję o wysłaniu do przeglądu i zakresie wdrożenia podejmuje właściciel w Play Console. [Informacje PL](release/google-play/listing-pl.md) · [Informacje EN](release/google-play/listing-en.md) · [Wdrażanie etapowe](https://support.google.com/googleplay/android-developer/answer/6346149)
