# MyLists 1.2.5 · Master Main – Stable

Kandydat do wydania `v1.2.5` jest przygotowany lokalnie na gałęzi `release/1.2.5` w katalogu `/workspace/MyLists-production`. Metadane i odsyłacze wskazują docelowe repozytorium `ykrisw/MyLists`.

## Aktualizacja z 1.2.4

Test przeprowadzono na osobnym kontenerze Home Assistant 2026.11.0 z Chromium i Playwright przez HTTP. Dane testowe powstały w działającej wersji 1.2.4. Utworzono dwie zakładki z niestandardowymi nazwami, produktami w obu sekcjach, zmienioną kolejnością i własnym tytułem panelu. W tym samym profilu przeglądarki zapisano język polski i średni rozmiar.

Instalator 1.2.5 wymienił pliki komponentu w `/config/custom_components/mylists`. Przed restartem plik danych i wpis konfiguracji HA były identyczne. Po restarcie porównano cały istniejący wpis konfiguracji, dane list i zapisane preferencje. Zachowano domenę `mylists`, adres `/mylists`, plik `/config/.storage/mylists.data`, rewizję, identyfikatory, nazwy oraz kolejność katalogu i kolejki. Migracja dopisała do tego samego pliku identyfikator danych potrzebny do synchronizacji oraz pusty rejestr potwierdzeń. Kolejny restart zachował identyfikator i potwierdzenia.

Manifest i tytuł nowych wpisów konfiguracji mają nazwę **MyLists**. Istniejące nazwy wpisów i zapisany tytuł panelu są zachowane podczas aktualizacji.

## Wyniki automatyczne

| Próba | Wynik |
| --- | --- |
| Frontend względem zatwierdzonego Preview 1 | Zaliczone. Porównanie obu plików JavaScript po podstawieniu nazwy, domeny i wersji wykazało identyczną treść. |
| Wygląd po aktualizacji | Zaliczone. Porównano trzy rozmiary wierszy 1.2.4 i 1.2.5 w mobilnym widoku. Wysokość, odstępy, rozmiary tekstu i checkboxów oraz kolor tekstu były zgodne. |
| Funkcje online | Zaliczone. Sprawdzono dodawanie, zmianę nazwy, przesuwanie, potwierdzenie usunięcia i języki PL/EN. |
| Brak odpowiedzi z HA | Zaliczone. Sprawdzono przełączanie dwóch zapisanych zakładek, zaznaczanie i odznaczanie, kolejność oraz blokadę dodawania i edycji. Ponowne zamontowanie komponentu przy braku odpowiedzi HA odtworzyło wszystkie pięć oczekujących zmian. |
| Automatyczna synchronizacja przy konflikcie | Zaliczone. Synchronizacja zachowała wpis dodany i nazwę zmienioną w drugiej sesji. Operację dla usuniętego produktu pominięto z komunikatem. |
| Utrata odpowiedzi i restart HA | Zaliczone. Powtórzenie już zapisanej operacji nie podniosło rewizji i zachowało nowszą zmianę z drugiej sesji. |
| Dwie karty i restart przeglądarki | Zaliczone. Obie karty użyły jednej kolejki. Po zamknięciu i ponownym uruchomieniu Chromium oba wpisy zostały wysłane w kolejności, a rewizja wzrosła dokładnie o dwa. |
| Błąd zapisu w przeglądarce i na serwerze | Zaliczone. Przy odmowie lokalnego zapisu panel wyświetlił komunikat i zachował stan produktu. Przy wymuszonym błędzie zapisu w HA operacja pozostała w kolejce. Po przywróceniu zapisu automatyczna próba zastosowała ją raz. |
| Instalator i metadane | Zaliczone. Sprawdzono rzeczywistą aktualizację kontenera, składnię skryptu i komponentu, odczyt metadanych JSON oraz ścieżkę rozpakowania archiwum `v1.2.5` na lokalnym pliku testowym. |

## Instalator z kopią i odzyskiwaniem

Instalator wybiera tryb według obecności katalogu integracji i pliku danych. Przed podmianą zapisuje istniejący kod i dane w prywatnym katalogu `/config/.mylists-backups/mylists.XXXXXX`. Testy instalatora wykonywano z zatrzymanym Core i na wydzielonych konfiguracjach.

| Próba | Wynik |
| --- | --- |
| Czysta instalacja i konfiguracja w HA | Zaliczone. Utworzono nowy wpis i panel **MyLists**, a dodana pozycja została zapisana. |
| Aktualizacja z 1.2.4 z kopią zapasową | Zaliczone. Instalator rozpoznał aktualizację, a kod 1.2.4 i dane w kopii odpowiadały plikom sprzed podmiany. |
| Reinstalacja 1.2.5 i reinstalacja po usunięciu plików programu | Zaliczone. W obu scenariuszach plik danych zachował zawartość, a ten sam wpis konfiguracji załadował dotychczasową listę. |
| Błąd tworzenia kopii | Zaliczone. Wymuszony błąd zapisu kopii danych pozostawił bieżący kod i dane bez zmian. Niepełna kopia została odrzucona przy próbie użycia. |
| Błąd podmiany komponentu | Zaliczone. Po wymuszonym błędzie przeniesienia nowych plików instalator automatycznie przywrócił poprzedni katalog. Dane oraz gotowa kopia zostały zachowane. |
| Powrót do 1.2.4 i przywracanie danych | Zaliczone. Po rollbacku 1.2.4 wystartował z bieżącymi listami i tym samym wpisem HA. Jawne przywrócenie danych odtworzyło stan sprzed aktualizacji, zapisując po drodze kopię nowszego stanu. |
| Walidacja źródła i ścieżek | Zaliczone. Sprawdzono blokadę drugiego uruchomienia, odmowę użycia dowiązania jako katalogu integracji, błędny identyfikator kopii oraz uprawnienia prywatnego katalogu kopii. |

`rollback` przywraca kod i zachowuje bieżące listy. `restore-data` służy do jawnego cofnięcia danych do starszej kopii. Przed cofnięciem zapisuje kopię aktualnego stanu. Po cofnięciu danych 1.2.5 do niższej rewizji przeglądarka z nowszą migawką tej samej instancji może wymagać wyczyszczenia wyłącznie bazy IndexedDB `mylists.offline`. Klucze preferencji w localStorage pozostają zachowane.

## Próba na iPhonie i stan publikacji

Użytkownik potwierdził działanie offline i synchronizacji po połączeniu na fizycznym iPhonie w Firefox dla **1.2.5 Preview 1**. Bieżące testy kodu produkcyjnego wykonano w Chromium. Weryfikacja produkcji na iPhonie pozostaje oddzielną próbą.

Zdalne `main` i `v1.2.4` wskazują `a4b3b2a75a7c4ea9b4cb983471d538fbe26445e3`. Zdalna gałąź Preview wskazuje `3a7659dda614bf62abd2cf1b89a3036567552f57`. Gałąź `release/1.2.5` służy do zweryfikowanej instalacji z kodu. Zmiana nazwy repozytorium, tag `v1.2.5` i publikacja pozostają kolejnym etapem.
