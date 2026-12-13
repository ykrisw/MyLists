# Raport testów MyLists TEST 1.2.5 Preview 1

Testy automatyczne wykonano 13 grudnia 2026 r. w lokalnym kontenerze `mylists-ha-dev` z Home Assistant 2026.11.0. Playwright 1.62.0 sterował Chromium 156.0.8078.79. Scenariusz mobilny używał obszaru 390 × 844 px i wejścia dotykowego. Panel był otwierany po HTTP pod nazwą testową spoza bezpiecznego kontekstu przeglądarki (`isSecureContext === false`).

Gałąź robocza to `develop/offline-shopping`. Porównanie plików stabilnego komponentu, instalatora, manifestu HACS i dokumentacji z commitem bazowym `a4b3b2a` nie wykazało różnic.

## Wyniki automatyczne

| Scenariusz | Wynik |
| --- | --- |
| Obie integracje w jednym HA | Zaliczone. Oba panele działały jednocześnie. Produkt dodany w stabilnym panelu lokalnego środowiska był widoczny tylko w tym panelu. |
| Regresje online i wygląd | Zaliczone. Sprawdzono dodawanie w obu sekcjach, tworzenie zakładek, zmianę nazw produktu, sekcji i panelu, przesuwanie i usuwanie produktu, przełączanie PL/EN oraz trzy rozmiary. Zmierzona minimalna wysokość wiersza, rozmiar tekstu, szerokość checkboxa i kolory domyślnego motywu były zgodne ze stabilnym panelem. |
| Brak odpowiedzi HA przy działającej sieci przeglądarki | Zaliczone. Panel zaznaczał i odznaczał produkty, wyświetlał kolejkę w prawidłowej kolejności i przełączał zapisane listy. Edycja i tworzenie były zablokowane. |
| Trwałość po ponownym zamontowaniu panelu | Zaliczone. Po usunięciu instancji komponentu i utworzeniu nowej podczas awarii przywrócono wszystkie zakładki oraz osiem oczekujących operacji. |
| Synchronizacja i konflikty | Zaliczone. Automatyczna synchronizacja zachowała równoległą zmianę nazwy oraz produkt dodany z drugiej sesji. Operacje dotyczące usuniętego produktu i usuniętej zakładki zostały pominięte z widocznym licznikiem. Porównanie zawartości stabilnych list przed synchronizacją i po niej nie wykazało różnic. |
| Utrata potwierdzenia i rzeczywisty restart kontenera | Zaliczone. Po przywróceniu połączenia powtórzenie operacji miało ten sam identyfikator. Potwierdzenie zapisane przez HA zapobiegło ponownej zmianie produktu i pozostawiło nowszą wartość z drugiej sesji. Numer rewizji nie wzrósł. |
| Tryb offline/online przeglądarki | Zaliczone. Panel zareagował na oba zdarzenia, zachował kolejkę i sam ją zsynchronizował. Nie pojawił się alert z błędem połączenia ani komunikat `[object Object]`. Playwright nie zarejestrował błędów JavaScript strony w tej serii. |
| Dwie karty przeglądarki i restart procesu | Zaliczone. Obie karty zapisały zmiany do jednej kolejki i widziały dwa wpisy. Po zamknięciu procesu i ponownym uruchomieniu Chromium z tym samym profilem HA otrzymał obie operacje w kolejności. Rewizja wzrosła dokładnie o dwa. |
| Symulowana odmowa zapisu lokalnego | Zaliczone. Odrzucono zapis w przeglądarce, aby wywołać ścieżkę błędu. Produkt pozostał w poprzednim miejscu, panel pokazał komunikat o nieudanym zapisie, a rewizja HA się nie zmieniła. |
| Wymuszony błąd zapisu na serwerze HA | Zaliczone. Na czas próby zablokowano lokalnie podmianę testowego pliku danych. Panel zachował operację i zgłosił wstrzymanie synchronizacji. Po przywróceniu pliku automatyczna próba wykonała zmianę raz. |
| Kontrola statyczna pakietu | Zaliczone. Sprawdzono składnię Python, JavaScript i skryptu sh oraz odczyt manifestu i tłumaczeń JSON. |
| Instalator w katalogu tymczasowym | Zaliczone. Instalacja, podmiana katalogu przy aktualizacji i odinstalowanie zachowały oba pliki danych. Instalator odrzucił próbę podmiany dowiązania do katalogu stabilnego. |
| Aktualizacja, odinstalowanie i ponowna instalacja w Dockerze | Zaliczone. Po aktualizacji oba pliki danych zachowały identyczne sumy SHA-256. Po usunięciu wpisu i plików TEST oraz restarcie panel stabilny pozostał dostępny. Ponowna instalacja utworzyła nowy wpis TEST i otworzyła dotychczasowe listy testowe z zachowanego pliku. |

## Próba na fizycznym iPhonie

Wyniki powyżej dotyczą Chromium w środowisku testowym. Nie wykonano próby w Firefox na fizycznym iPhonie ani połączenia przez WireGuard. Próba pobrania silnika Firefox dla Playwright zakończyła się odpowiedzią HTTP 403 z serwera pobierania. Emulacja dotyku i rozmiaru ekranu nie odtwarza zarządzania pamięcią ani wygaszania ekranu przez iOS.

1. Otwórz panel TEST w Firefox na iPhonie po HTTP przez WireGuard. Przygotuj dwie zakładki i poczekaj na status **Połączono**.
2. Rozłącz WireGuard lub włącz tryb samolotowy. Potwierdź, że obie zakładki są dostępne, a wielokrotna zmiana zaznaczenia przenosi produkty w prawidłowej kolejności. Sprawdź blokadę dodawania oraz edycji.
3. Zablokuj ekran i odblokuj po kilku minutach, wciąż bez sieci. Jeśli karta pozostała w pamięci, sprawdź działanie przełączania i kolejną zmianę stanu. Zanotuj, jeśli iOS załaduje stronę od nowa.
4. Przywróć WireGuard lub zasięg przy otwartym panelu. Potwierdź zniknięcie licznika kolejki oraz taką samą zawartość i kolejność w drugiej sesji online.

Oczekiwany zakres Preview 1 obejmuje wcześniej otwarty panel. Ponowne uruchomienie całej strony Home Assistant przez przeglądarkę wymaga połączenia z HA. Zmiany w kolejce zachowują się w danych przeglądarki, dopóki przeglądarka ich nie usunie.
