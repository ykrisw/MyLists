# MyLists

MyLists is a local, shared shopping-list integration for Home Assistant. This branch is **1.2.6 Preview 2**.

## Instalacja i aktualizacja z interfejsu

Od Home Assistant 2026.11.0 HACS zastąpił wbudowany **Marketplace**. Użyj Marketplace w wersjach od 2026.11.0. Kroki HACS opisują odpowiedni sposób zarządzania pakietem w starszym interfejsie. Manifest MyLists deklaruje w metadanych dystrybucji minimum 2026.11.0.

1. W Marketplace lub HACS otwórz **Custom repositories** i dodaj `https://github.com/ykrisw/MyLists` jako **Integration**.
2. Na karcie MyLists wybierz **Download** albo **Redownload** i wybierz wersję. Preview można wybrać po udostępnieniu jego gałęzi lub tagu na GitHubie.
3. Z menu **Ustawienia → System** uruchom ponownie Home Assistant. Przy pierwszej instalacji dodaj **MyLists** w **Ustawienia → Urządzenia oraz usługi**. Przy aktualizacji pozostaw istniejący wpis i odśwież panel.

Home Assistant zarządza wpisem konfiguracji. Marketplace pobiera i usuwa pliki pakietu. Aktualizacja z pozostawieniem wpisu zachowuje listy.

## Instalator ręczny

Z rozpakowanego pakietu albo lokalnej kopii repozytorium uruchom wybrany tryb.

| Polecenie | Działanie |
| --- | --- |
| `sh ./install.sh install` | Czysta instalacja, aktualizacja lub reinstalacja. Przed podmianą instalator tworzy kopię istniejącego kodu i danych. |
| `sh ./install.sh uninstall` | Usuwa MyLists i jego wpis konfiguracji, zachowując dane, kopie i ustawienia przeglądarki do reinstalacji. |
| `sh ./install.sh purge` | Po wpisaniu `PURGE MYLISTS` usuwa pliki, wpisy konfiguracji, dane, kopie i rozpoznane pozostałości MyLists oraz MyLists TEST. |
| `sh ./install.sh rollback mylists.XXXXXX` | Przywraca poprzedni kod z kopii. Zachowuje aktualne listy. |
| `sh ./install.sh restore-data mylists.XXXXXX` | Zapisuje kopię bieżącego stanu i przywraca plik list. Najpierw wyłącz wpis MyLists w interfejsie HA, a po przywróceniu włącz go ponownie. |

Po przywróceniu starszej rewizji danych przeglądarka może nadal pokazywać nowszą migawkę. W takim przypadku wyczyść w narzędziach przeglądarki tylko bazę IndexedDB `mylists.offline`, zachowując klucze preferencji.

Domyślny katalog konfiguracji to `/config`, także gdy wskazuje przez dowiązanie na `/homeassistant`. Inny katalog można podać w `HA_CONFIG_DIR`. Identyfikatory kopii są wypisywane w terminalu. Kopie są w `.mylists-backups` wewnątrz katalogu konfiguracji.

Instalator nie zatrzymuje Core. Po zmianie plików uruchom ponownie HA z **Ustawienia → System**, kiedy polecenie zakończy pracę. Restart usuwa trasy zasobów i moduły pozostałe w pamięci Core. Jeżeli wcześniej zakończono instalator awaryjnie, opcja `purge --stale-locks` pozwala usunąć jego blokady dopiero po sprawdzeniu, że żaden instalator nie pracuje.

## Odinstalowanie i czyszczenie

1. Otwórz **Ustawienia → Urządzenia oraz usługi → MyLists → Usuń** i potwierdź. Usunięcie ostatniego wpisu MyLists trwale usuwa listy, własne kopie zapasowe, pozostałości tymczasowe i pamięć podręczną ikon MyLists.
2. Przy instalacji z Marketplace Home Assistant może wyświetlić kolejne natywne potwierdzenie usunięcia pakietu. Potwierdź, aby usunąć pliki integracji. Następny restart Core zwalnia pozostałe w pamięci moduły i trasy. Pakiet zainstalowany ręcznie pozostaje na dysku do usunięcia instalatorem.

Po ponownej instalacji panel pokazuje jedną pustą zakładkę **Zakupy** lub **Shopping**. Nowa instalacja ma inny identyfikator, dlatego panel pomija zapisane listy i kolejki poprzedniej instalacji. Stara karta całkowicie odłączona od HA może nadal wyświetlać swoją lokalną kopię do odzyskania połączenia.

Marketplace może przechowywać wpis katalogowy repozytorium i ponownie pobrać publiczną ikonę. Kopie całego Home Assistant, ręczne kopie poza katalogami MyLists oraz odrębna integracja MyLists TEST podlegają własnym mechanizmom usuwania. Jeśli HA zgłosi w dzienniku błąd czyszczenia, na przykład przez brak uprawnień do zapisu, usuń przyczynę i ponów operację po ponownym dodaniu MyLists.

**Alternatywa terminalowa.** `sh ./install.sh uninstall` usuwa ręcznie zainstalowany kod i wpis, zachowując dane do reinstalacji. `sh ./install.sh purge` obsługuje także pozostałości MyLists TEST. Jeśli wpisy nadal istnieją, instalator terminalowy usuwa je przez API HA przy użyciu `jq`, `curl` i tokenu administratora. Adres API ustawia `HA_URL` (domyślnie `http://homeassistant:8123`). Wersja terminalowa wymaga własnego potwierdzenia.

### Dane przeglądarek

Na każdym urządzeniu, w każdym profilu i pod każdym adresem HA, na którym używano panelu:

1. Zsynchronizuj oczekujące operacje i zamknij pozostałe karty MyLists i MyLists TEST.
2. Przed odinstalowaniem otwórz `/mylists_assets/clear-browser.html` pod tym samym adresem Home Assistant. Pozostaw tę kartę otwartą, jeżeli zamierzasz dokończyć czyszczenie po usunięciu panelu.
3. Zaznacz potwierdzenie i wybierz **Usuń dane MyLists**. Zamknij kartę po komunikacie o zakończeniu.

Strona usuwa tylko bazy IndexedDB `mylists.offline`, `mylists_test.offline` i klucze preferencji zaczynające się od `mylists.preferences.` lub `mylists_test.preferences.`. Sesja HA i dane innych integracji są zachowane. Przeglądarka izoluje dane według profilu i adresu, więc serwer nie może wyczyścić pamięci innych urządzeń. Ręczne czyszczenie jest opcjonalne i można go użyć do fizycznego skasowania starych kopii z przeglądarki.

## Shopping offline / Zakupy offline

Open the MyLists panel while connected to HA and wait for the lists to load. Leave the page open when you lose coverage. You can switch tabs and check or uncheck existing items. Checked items join the end of the shopping queue. Unchecking returns an item to its original catalog position.

The browser keeps a local copy of the lists and a queue of changes. Use the same protocol, host and port to reuse that copy. When HA is reachable again, keep the panel open until the pending counter clears. Add and edit controls are available after the connection returns and the queue clears. If an item or tab was deleted elsewhere, MyLists skips the pending change and shows a notice.

Offline shopping works over HTTP without a PWA or an additional service. Starting the Home Assistant frontend after a reload requires a connection. Unsynced changes remain in the browser's site data until it is cleared.

## Usage / Obsługa

All authenticated HA users share the lists. Edit mode supports renaming, deleting with confirmation, reordering, and managing up to ten tabs. Each tab has its own section headings. The interface offers English and Polish and three list sizes. Only HA administrators can rename the sidebar panel.

The panel stores its server data in `/config/.storage/mylists.data`. Leave that file in place when updating. The built-in Home Assistant shopping list uses its own data.
