# MyLists 1.2.6 Preview 1

Gałąź lokalna `develop/1.2.6-preview.1`, baza `d6655ecd5813cbe298dcb80c362a3b65a6d05571`. Wersja manifestu to `1.2.6-preview.1`. Pliki panelu, mechanizmu offline i tłumaczeń są bajtowo zgodne z 1.2.5. Do pakietu doszła osobna strona czyszczenia pamięci przeglądarki.

## Testy

Testy HA przeprowadzono w odizolowanym Home Assistant 2026.11.0 w Dockerze z rzeczywistym interfejsem w Chromium i z aktywnym API HA. Skrypt sprawdzono też na tymczasowych katalogach konfiguracyjnych.

| Próba | Wynik |
| --- | --- |
| Aktualizacja 1.2.5 → 1.2.6 Preview 1 | Zaliczone. Zachowano zapisany stan, nazwy, kolejność, adres panelu i wpis konfiguracji. API HA było dostępne po wymianie kodu i przed restartem. |
| Dowiązanie katalogu konfiguracji | Zaliczone. Sprawdzono wariant z katalogiem o nazwie `config` wskazującym na `homeassistant` oraz aktualizację rzeczywistego HA przez alias katalogu konfiguracji. |
| Online i offline | Zaliczone. Dodawanie online, dwie zakładki offline, zaznaczenie produktu i automatyczne opróżnienie kolejki po odzyskaniu połączenia. Edycja była zablokowana offline. |
| Graficzne usunięcie wpisu i `uninstall` | Zaliczone. Wpis usunięto w interfejsie HA. Instalator usunął kod, zachował plik list i pozostawił Core dostępny. |
| Reinstalacja | Zaliczone. Po ponownym utworzeniu wpisu HA zwrócił ten sam zapisany stan. |
| `rollback` i `restore-data` | Zaliczone. W testach instalatora rollback zachował nowszą zawartość pliku danych. W działającym HA restore-data odmówił przy aktywnym wpisie, po czym odtworzył kopię przy wyłączonym wpisie bez zatrzymania Core. Ponowne włączenie zachowało identyfikator wpisu i przywrócony stan. |
| Potwierdzenie i zakres purge | Zaliczone. Błędne potwierdzenie anulowało operację. Sprawdzono blokadę instalatora, jawne usunięcie osieroconej blokady, ochronę rejestrów Marketplace/HACS i pozostawienie plików oraz wpisów innych integracji. |
| Purge w działającym HA | Zaliczone. Wpisy MyLists i MyLists TEST usunięto przez prawdziwe API Home Assistant. Usunięto oba katalogi komponentów, dane, kopie i zasymulowane pozostałości starych instalatorów. Po restarcie nie było paneli obu wersji, a adresy ich skryptów zwracały 404. |
| Czysta instalacja po purge i graficzne dodanie MyLists | Zaliczone. Po restarcie ponownie zainstalowano pliki i utworzono wpis z graficznego kreatora HA. Panel zawierał jedną pustą zakładkę domyślną, bez starych list i produktów. |
| Czyszczenie przeglądarki | Zaliczone w Chromium. Po potwierdzeniu zniknęły obie bazy IndexedDB i oba zestawy kluczy preferencji. Oddzielna baza, inny klucz localStorage i aktywna sesja HA pozostały dostępne. |

## HACS i Marketplace

Home Assistant 2026.11.0 blokuje osobną integrację HACS i zastępuje ją wbudowanym Marketplace. W laboratorium zainstalowano oficjalny pakiet HACS 2.0.5. HACS nie pojawił się w kreatorze, a próba uruchomienia jego konfiguracji przez API zakończyła się 404. Marketplace otworzył się graficznie, ale katalog był niedostępny i dodanie `ykrisw/MyLists` zwróciło `github_not_connected`. Pełny cykl pobrania, aktualizacji i usunięcia pakietu przez Marketplace/HACS nie został zaliczony. W trakcie tych testów gałąź Preview była dostępna wyłącznie lokalnie. Graficzne dodanie i usunięcie wpisu HA przetestowano oddzielnie. Próba nie zmieniała mechanizmu synchronizacji ani wyglądu panelu.

Dane przeglądarek są ograniczone do bieżącej przeglądarki, profilu i adresu HA. Po zamknięciu otwartych paneli czyszczenie trzeba powtórzyć na innych urządzeniach. Kopie całej instancji HA i ręczne kopie poza znanymi ścieżkami instalatora wymagają decyzji właściciela.

## Warunki późniejszej publikacji

Stabilne 1.2.5 pozostaje dostępne do zatwierdzenia, publikacji i weryfikacji stabilnego 1.2.6. Wtedy należy sprawdzić Latest, flagę Immutable, publiczny instalator, archiwum oraz aktualność odsyłaczy. Historia zatwierdzonego kodu i gałęzi Preview powinna pozostać osiągalna z `main` po usunięciu gałęzi roboczych.

GitHub przewiduje kolejność usunięcia blokowanego tagu: najpierw usunięcie immutable release, potem tagu. Usunięta nazwa tagu jest nieużywalna ponownie. Po sprzątaniu trzeba sprawdzić przez API listę wydań i tagów oraz sprawdzić publiczne odsyłacze do archiwów 1.2.5. Nie obejmuje to plików, które użytkownicy wcześniej pobrali. [Dokumentacja GitHub](https://docs.github.com/en/code-security/concepts/supply-chain-security/immutable-releases)
