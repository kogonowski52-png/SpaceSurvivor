# Raport QA · Galaxy Strike 1.4.0

| Obszar | Wynik lokalny |
| --- | --- |
| Kampania | Wszystkie 10 lotów przeszło w normalnej scenie pionowej. Test sprawdził również zapis, migrację i nawigację. |
| Balans kampanii | Dziewięć symulacji walk z bossami z trzema poziomami wyposażenia. Wszystkie zakończyły się zwycięstwem bez kontynuacji. |
| Survivor | Pełna misja 600 s oraz regresje ekwipunku, ustawień, zakupów, nagród i zapisu przeszły. |
| Zakupy i zwroty | 15 testów portfela. Wszystkie 24 SKU objęto testem stanu oczekującego, weryfikacji, ponowienia, rozliczenia i zwrotu na kontrolowanych odpowiedziach Play. |
| VIP i brak reklam | Testy przedłużenia o 30 dni, ponownego wczytania, równoległego odbioru dziennego, cofnięcia uprawnień, działania bramki reklam i zachowania nagradzanych reklam. |
| Karnet, koło, darmowe nagrody | Przeszły testy 30 poziomów obu torów, blokady Premium, ponowienia wypłaty, przypisania wszystkich 100 losów do opublikowanych szans i limitów po restarcie i zmianie dnia. |
| Natywny wygląd | Siedem zrzutów z uruchomionej gry w 540 × 960. Zakupy i reklamy używają oznaczonego symulatora. |
| Załadunek i wydajność | Pomiar headless na instancji Cloud. Mediana 9000 zapytań kolizji z 62 przeciwnikami wyniosła ok. 116 ms. Wynik nie mierzy płynności telefonu. |
| Firebase i Crashlytics | APK debug z dostarczonym plikiem przeszedł kontrolę podpisu, dopasowania klienta Androida, zasobów projektu Firebase, rejestracji Analytics i Crashlytics oraz domyślnych ustawień zgody. Rzeczywisty odbiór zdarzeń i raportów wymaga testu z urządzenia. |

## Symulacja ekonomii

Każdy profil rozgrywa przez siedem dni po jednym zwycięstwie i jednej porażce, odbiera dzienną skrzynię oraz nagrody tygodnia i weekendu. Profil reklamowy dodatkowo odbiera nagrody reklamowe i podwaja wypłatę za zwycięstwo. Profil VIP odbiera nagrodę VIP codziennie. Porównanie pomija losowy obrót i wydatki. Wartości obejmują saldo startowe.

| Profil | Końcowe Credits | Crystals | Materiały | Skrzynie |
| --- | ---: | ---: | ---: | ---: |
| Bez reklam i zakupów | 3 142 | 40 | 369 | 15 |
| Z dobrowolnymi reklamami | 6 138 | 89 | 824 | 36 |
| Pakiet startowy | 3 742 | 160 | 369 | 15 |
| Galaxy VIP | 4 402 | 75 | 579 | 15 |
| Pakiet galaktyczny XXL | 20 142 | 3 540 | 2 669 | 15 |

W tym scenariuszu darmowy profil zachowuje budżet na ulepszenia. Regularne reklamy niemal podwajają Credits i zwiększają materiały ponad dwukrotnie. Pakiet startowy daje więcej Crystals niż pełna ścieżka reklamowa w tym tygodniu. Wpływ na tempo rzeczywistych graczy trzeba zweryfikować podczas testów licencyjnych, szczególnie przed skróceniem odstępu reklam do 120 sekund.

## Weryfikacja na kontach dystrybucyjnych

Do wykonania pozostaje instalacja na telefonie przez Google Play, test licencyjny z rzeczywistym SDK, sprawdzenie nowych jednostek AdMob i UMP, odbioru zdarzeń GA4, raportu Crashlytics i wydajności na aparacie. Kandydat 17 wymaga potwierdzenia wolnego kodu w Play Console. Wersja QA AAB jest niepodpisana. Wydanie podpisane wymaga dotychczasowego klucza przesyłania. Produkcyjne rozliczenia pozostają wyłączone.
