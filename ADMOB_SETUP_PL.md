# AdMob i UMP · Galaxy Strike 1.3.1

Wersja 1.3.1 (kod 16) aktualizuje istniejącą aplikację `com.galaxystrike.spacesurvivor`. APK debug, niesygnowany AAB do QA i podpisany wariant licencyjny używają oficjalnego przykładowego App ID Google oraz testowych jednostek Rewarded i Interstitial. Produkcyjny wariant `play` używa poniższych jednostek. Automatyczne testy korzystają z lokalnego symulatora. [Reklamy testowe Google](https://developers.google.com/admob/android/test-ads)

| Zmienna | Ustawienie produkcyjne | Miejsce lub nagroda |
| --- | --- | --- |
| `GALAXY_ADMOB_APP_ID` | `ca-app-pub-5988667220268461~9453276503` | Istniejąca aplikacja Android |
| `GALAXY_ADMOB_REWARDED_BONUS` | `ca-app-pub-5988667220268461/9888390772` | 150 Credits raz dziennie |
| `GALAXY_ADMOB_REWARDED_DOUBLE` | `ca-app-pub-5988667220268461/2584615828` | Jedno podwojenie wypłaty zapisanego zwycięstwa, z pominięciem osobno odebranej premii bossa |
| `GALAXY_ADMOB_REWARDED_REVIVE` | `ca-app-pub-5988667220268461/9131656964` | Jedno ożywienie na lot, 50% HP i dotychczasowa krótka osłona |
| `GALAXY_ADMOB_INTERSTITIAL` | `ca-app-pub-5988667220268461/9804951096` | Powrót z wyniku do hangaru |
| `GALAXY_ADMOB_REWARDED_MATERIALS` | Domyślnie jednostka bonusu dziennego, można podać odrębną jednostkę | 45 materiałów dziennie, wspólny limit sklepu i hangaru |
| `GALAXY_ADMOB_REWARDED_BOSS` | Domyślnie jednostka podwojenia, można podać odrębną jednostkę | 35 materiałów raz po wygranej z bossem |

Kod gry ustala nagrodę dla każdego miejsca. Potwierdzeniem jest wyłącznie powiązany z danym żądaniem callback `onUserEarnedReward`. Rozliczenie następuje po zamknięciu reklamy i jest zapisywane z pokwitowaniem. Podczas ożywienia lot pozostaje wstrzymany. Anulowanie przed ukończeniem, brak reklamy i błąd nie zmieniają salda ani stanu lotu. [Rewarded dla Androida](https://developers.google.com/admob/android/rewarded)

Interstitial jest rozważany przy powrocie do hangaru po co trzecim zapisanym wyniku misji. Zwycięstwa i porażki są liczone raz, z pominięciem porzuconych lotów oraz misji oznaczonych jako samouczek. Licznik startuje od zera po przejściu z wcześniejszej wersji. Obowiązuje 180 sekund od ostatniego wyświetlenia Interstitial lub Rewarded, także po restarcie gry. Jeżeli reklama jest niedostępna, trwa zakup albo gracz wybrał inne przejście, okazja przepada. Kod rozgrywki i UI korzystają z jednego mostu oraz jednej blokady reklam pełnoekranowych. Częstotliwość i odstęp są w `commerce/ad_service.gd`. [Interstitial dla Androida](https://developers.google.com/admob/android/interstitial)

## Konfiguracja właściciela

1. W istniejącej aplikacji w AdMob sprawdź pakiet i powiązanie z kartą Google Play. Zweryfikuj typ każdej jednostki. Przy własnych jednostkach opcjonalnych ustaw odpowiednie zmienne w CI.
2. W **Privacy & messaging** opublikuj komunikaty właściwe dla odbiorców, w tym europejski komunikat dotyczący EOG, Wielkiej Brytanii i Szwajcarii. Ustaw języki, faktyczną politykę prywatności oraz wybór i możliwość zmiany zgody. Gra odświeża status przez UMP po starcie, otwiera wymagany formularz i wysyła żądania reklamowe wyłącznie przy `canRequestAds()`. UMP może dopuścić emisję na podstawie poprzedniej decyzji po błędzie odczytu. Przy statusie `REQUIRED` gracz ma **Ustawienia → Dźwięk → Opcje prywatności reklam**. [Konfiguracja UMP](https://developers.google.com/admob/android/privacy)
3. Ustaw `GALAXY_PRIVACY_POLICY_URL` na publiczny HTTPS polityki podanej w Play Console. Sprawdź dostęp bez logowania, dane operatora oraz kontakt. Gra używa tego adresu w ustawieniach, a produkcyjny eksport wymaga URL. Materiały PL i EN w repozytorium trzeba powiązać z faktycznym adresem właściciela. [Materiały prywatności](release/google-play/privacy)
4. W informacjach kontaktowych istniejącej karty Play ustaw prawdziwą witrynę dewelopera. Skopiuj z AdMob dokładny rekord sprzedawcy, udostępnij go jako publiczny `/app-ads.txt` na tej domenie i uruchom w AdMob ponowne sprawdzenie. Potwierdź stan w panelu. [Szablon rekordu](release/google-play/app-ads.txt.template) · [Instrukcja Google](https://support.google.com/admob/answer/9363762)
5. Przetestuj aplikację na urządzeniu z reklamami testowymi. W debug użyj `GALAXY_UMP_DEBUG_DEVICE` i `GALAXY_UMP_DEBUG_GEOGRAPHY` (`eea`, `us` lub `other`) do testów formularzy. Przed sprawdzeniem produkcyjnego App ID na urządzeniu dodaj je jako urządzenie testowe w AdMob i potwierdź tryb testowy. Panel diagnostyki gry jest dostępny w debug. [Scenariusze Androida](release/google-play/PLAY_TESTING.md)
