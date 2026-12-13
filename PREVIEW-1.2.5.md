# MyLists TEST 1.2.5 Preview 1

Wariant testowy Offline Shopping Mode znajduje się na gałęzi `develop/offline-shopping`. Home Assistant odczytuje wersję `1.2.5-preview.1` z manifestu. Instalacja obejmuje katalog `custom_components/mylists_test` i może działać równolegle z MyLists For HA 1.2.4.

| Element | MyLists TEST |
| --- | --- |
| Domena i katalog integracji | `mylists_test` i `/config/custom_components/mylists_test` |
| Panel | `/mylists_test`, domyślnie „MyLists TEST” w menu |
| Zasoby i Web Component | `/mylists_test_assets/` i `mylists-test-panel` |
| WebSocket | `mylists_test/get`, `mylists_test/mutate`, `mylists_test/set_selected` |
| Dane serwera | `/config/.storage/mylists_test.data` |
| Dane przeglądarki | IndexedDB `mylists_test.offline`, osobno dla każdego adresu HA i użytkownika; ustawienia pod prefiksem `mylists_test.preferences.` |

## Instalacja i aktualizacja

Uruchom skrypt z plików tej gałęzi na maszynie, która ma dostęp do katalogu konfiguracji HA.

```sh
sh ./install-test.sh install
sh ./install-test.sh update
```

Dla innego położenia konfiguracji użyj np. `HA_CONFIG_DIR=/ścieżka/do/config sh ./install-test.sh install`. Można też skopiować wyłącznie katalog `custom_components/mylists_test` do `/config/custom_components/mylists_test`. Przy ręcznej aktualizacji wymień cały katalog integracji testowej.

Po skopiowaniu plików zrestartuj HA. Przy pierwszej instalacji wybierz **Ustawienia → Urządzenia oraz usługi → Dodaj integrację → MyLists TEST**. Po aktualizacji odśwież stronę w przeglądarce. Listy testowe zaczynają się od osobnej pustej zakładki. Jeśli panel TEST ma być bezpośrednio pod stabilnym, użyj edycji kolejności menu bocznego w swoim profilu HA.

## Korzystanie przez HTTP w Firefox na iPhonie

1. Otwórz **MyLists TEST**, gdy masz połączenie z HA. Wybierz w przeglądarce ten sam adres (protokół, host i port), którego używasz przy kolejnych wizytach. Adres WireGuard inny niż adres lokalny ma osobny bufor.
2. Przed wejściem do sklepu poczekaj, aż panel pokaże listy i status **Połączono**. Po utracie zasięgu pozostaw stronę otwartą. Możesz przełączać zakładki i zaznaczać lub odznaczać istniejące produkty. Tworzenie i edycja są dostępne po połączeniu i opróżnieniu kolejki.
3. Po powrocie zasięgu pozostaw panel otwarty, aż licznik oczekujących zmian zniknie. Jeśli iOS uśpi kartę, wróć do niej, żeby wznowić sprawdzanie połączenia.

Panel działa bez HTTPS, PWA i dodatkowych usług. IndexedDB przechowuje listy i oczekujące zmiany po zamknięciu panelu tak długo, jak przeglądarka zachowuje dane witryny. Pełne uruchomienie frontendu HA po odświeżeniu strony lub po usunięciu karty z pamięci przez iOS wymaga dostępu do HA. Czyszczenie danych witryny usuwa lokalny bufor i niesynchronizowane zmiany.

### Kolejność i konflikty

Zaznaczenie przenosi produkt na koniec kolejki zakupów. Odznaczenie przywraca jego pozycję na liście ogólnej. Kolejne zmiany stanu są odtwarzane w kolejności zapisu w przeglądarce.

Każda operacja synchronizacji dotyczy jednego produktu. Dla tego samego istniejącego produktu obowiązuje ostatnia operacja przyjęta przez HA. Zmiany nazw, kolejności katalogu oraz niezależne dodatki z innych urządzeń pozostają zachowane. Jeżeli HA usunął produkt lub zakładkę, panel pomija tę operację i wyświetla liczbę pominiętych zmian. Potwierdzenia przetworzonych operacji pozostają w pliku danych testowych, dzięki czemu ponowienie po utracie odpowiedzi lub restarcie HA nie wykonuje zmiany drugi raz.

## Odinstalowanie

1. W **Ustawienia → Urządzenia oraz usługi** usuń wyłącznie wpis **MyLists TEST**.
2. Uruchom `sh ./install-test.sh uninstall` albo usuń katalog `/config/custom_components/mylists_test`.
3. Zrestartuj HA. Plik `/config/.storage/mylists_test.data` pozostaje do ponownej instalacji. Aby usunąć listy testowe, zrób jego kopię i usuń ten plik przy zatrzymanym HA.
