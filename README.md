# MyLists

MyLists is a local, shared shopping-list integration for Home Assistant. This branch is **1.2.6 Preview 1**.

## Instalacja i aktualizacja z interfejsu

Od Home Assistant 2026.11.0 HACS zastąpił wbudowany **Marketplace**. Użyj Marketplace w wersjach od 2026.11.0. Kroki HACS opisują odpowiedni sposób zarządzania pakietem w starszym interfejsie. Manifest MyLists deklaruje w metadanych dystrybucji minimum 2026.11.0.

1. W Marketplace lub HACS otwórz **Custom repositories** i dodaj `https://github.com/ykrisw/MyLists` jako **Integration**.
2. Na karcie MyLists wybierz **Download** albo **Redownload** i wybierz wersję. Preview można wybrać po udostępnieniu jego gałęzi lub tagu na GitHubie.
3. Z menu **Ustawienia → System** uruchom ponownie Home Assistant. Przy pierwszej instalacji dodaj **MyLists** w **Ustawienia → Urządzenia oraz usługi**. Przy aktualizacji pozostaw istniejący wpis i odśwież panel.

Home Assistant zarządza wpisem konfiguracji. HACS pobiera i usuwa pliki integracji. Te operacje zachowują plik list.

## Instalator ręczny

Z rozpakowanego pakietu albo lokalnej kopii repozytorium uruchom wybrany tryb.

| Polecenie | Działanie |
| --- | --- |
| `sh ./install.sh install` | Czysta instalacja, aktualizacja lub reinstalacja. Przed podmianą instalator tworzy kopię istniejącego kodu i danych. |
| `sh ./install.sh uninstall` | Usuwa MyLists i jego wpis konfiguracji. Dane, kopie i ustawienia przeglądarki pozostają. |
| `sh ./install.sh purge` | Po wpisaniu `PURGE MYLISTS` usuwa pliki, wpisy konfiguracji, dane, kopie i rozpoznane pozostałości MyLists oraz MyLists TEST. |
| `sh ./install.sh rollback mylists.XXXXXX` | Przywraca poprzedni kod z kopii. Zachowuje aktualne listy. |
| `sh ./install.sh restore-data mylists.XXXXXX` | Zapisuje kopię bieżącego stanu i przywraca plik list. Najpierw wyłącz wpis MyLists w interfejsie HA, a po przywróceniu włącz go ponownie. |

Po przywróceniu starszej rewizji danych przeglądarka może nadal pokazywać nowszą migawkę. W takim przypadku wyczyść w narzędziach przeglądarki tylko bazę IndexedDB `mylists.offline`, zachowując klucze preferencji.

Domyślny katalog konfiguracji to `/config`, także gdy wskazuje przez dowiązanie na `/homeassistant`. Inny katalog można podać w `HA_CONFIG_DIR`. Identyfikatory kopii są wypisywane w terminalu. Kopie są w `.mylists-backups` wewnątrz katalogu konfiguracji.

Instalator nie zatrzymuje Core. Po zmianie plików uruchom ponownie HA z **Ustawienia → System**, kiedy polecenie zakończy pracę. Restart usuwa trasy zasobów i moduły pozostałe w pamięci Core. Jeżeli wcześniej zakończono instalator awaryjnie, opcja `purge --stale-locks` pozwala usunąć jego blokady dopiero po sprawdzeniu, że żaden instalator nie pracuje.

## Odinstalowanie i czyszczenie

**Z zachowaniem danych.** Usuń wpis MyLists z **Ustawienia → Urządzenia oraz usługi**. Jeśli pakiet jest zarządzany przez Marketplace, usuń go z karty MyLists w Marketplace. Restart HA kończy usuwanie kodu z pamięci. Samo usunięcie wpisu zachowuje listy.

**Pełne czyszczenie bez Terminala.**

1. Zsynchronizuj kolejki. W każdym używanym profilu otwórz stronę czyszczenia przeglądarki opisaną niżej, zanim usuniesz pakiet.
2. W instalacji ręcznej przejdź od razu do kroku 3. Jeśli pakietem zarządza Marketplace lub HACS, najpierw usuń wpis MyLists w **Urządzenia oraz usługi**. Następnie odinstaluj pakiet w Marketplace lub HACS i usuń niestandardowe repozytorium MyLists. Wykonaj kolejny krok przed restartem HA, gdy akcja MyLists jest jeszcze dostępna.
3. Jako administrator otwórz **Narzędzia deweloperskie → Akcje** i wybierz **Purge MyLists / Usuń całkowicie MyLists** (`mylists.purge`). Wpisz `PURGE MYLISTS` i wykonaj akcję. Usuwa ona dane, kopie, wpisy i pliki MyLists oraz MyLists TEST. Jeśli Marketplace lub HACS nadal zarządza repozytorium, akcja przerwie się przed czyszczeniem.
4. Po pomyślnym wykonaniu akcji zrestartuj HA z **Ustawienia → System**. Restart czyści moduły i trasy zasobów, które Core trzyma w pamięci.

Jeżeli Core został zrestartowany po wcześniejszym usunięciu pakietu, akcja może zniknąć. Można wtedy ponownie dodać MyLists i powtórzyć kroki albo użyć instalatora terminalowego. Akcja graficzna odmawia działania przy pozostawionej blokadzie instalatora. Po sprawdzeniu, że żaden instalator nie działa, można użyć terminalowego `purge --stale-locks`.

**Pełne czyszczenie z Terminala.** Najpierw zsynchronizuj kolejki i wyczyść dane przeglądarek zgodnie z następną sekcją. Usuń niestandardowe repozytorium MyLists z Marketplace lub HACS, jeśli go używasz. Następnie uruchom `sh ./install.sh purge`, wpisz wymagane potwierdzenie i po zakończeniu zrestartuj HA. Kolejna instalacja po purge tworzy pustą zakładkę **Zakupy** lub **Shopping**.

Jeśli wpisy nadal istnieją, instalator usuwa je przez API HA. Potrzebuje `jq`, `curl` oraz tokenu administratora Home Assistant. Token można podać w ukrytym monicie lub przekazać w `HA_TOKEN`. Adres API ustawia `HA_URL` (domyślnie `http://homeassistant:8123`). Dla zdalnych hostów użyj HTTPS. Alternatywnie usuń w UI wpisy **MyLists** i **MyLists TEST** przed purge. Po zatwierdzeniu usunięcia przez HA i zapisaniu zmiany instalator może dokończyć czyszczenie plików bez tokenu. Jeśli HA zażąda restartu przy usuwaniu wpisu, zrestartuj go w UI, a następnie ponów polecenie.

Purge obejmuje wyłącznie katalogi MyLists, ich pliki danych, własne kopie, znane pliki tymczasowe oraz cache kodu w katalogach integracji. Kopie całego Home Assistant, ręcznie skopiowane katalogi poza tymi ścieżkami i wspólne rejestry innych integracji pozostają pod zarządem HA lub administratora.

### Dane przeglądarek

Na każdym urządzeniu, w każdym profilu i pod każdym adresem HA, na którym używano panelu:

1. Zsynchronizuj oczekujące operacje i zamknij pozostałe karty MyLists i MyLists TEST.
2. Przed odinstalowaniem otwórz `/mylists_assets/clear-browser.html` pod tym samym adresem Home Assistant. Pozostaw tę kartę otwartą, jeżeli zamierzasz dokończyć czyszczenie po usunięciu panelu.
3. Zaznacz potwierdzenie i wybierz **Usuń dane MyLists**. Zamknij kartę po komunikacie o zakończeniu.

Strona usuwa tylko bazy IndexedDB `mylists.offline`, `mylists_test.offline` i klucze preferencji zaczynające się od `mylists.preferences.` lub `mylists_test.preferences.`. Sesja HA i dane innych integracji są zachowane. Przeglądarka izoluje dane według profilu i adresu, więc serwer nie może wyczyścić pamięci innych urządzeń. Po purge otwieraj panel dopiero po zakończeniu czyszczenia, żeby wcześniej otwarta karta nie odtworzyła bufora.

## Shopping offline / Zakupy offline

Open the MyLists panel while connected to HA and wait for the lists to load. Leave the page open when you lose coverage. You can switch tabs and check or uncheck existing items. Checked items join the end of the shopping queue. Unchecking returns an item to its original catalog position.

The browser keeps a local copy of the lists and a queue of changes. Use the same protocol, host and port to reuse that copy. When HA is reachable again, keep the panel open until the pending counter clears. Add and edit controls are available after the connection returns and the queue clears. If an item or tab was deleted elsewhere, MyLists skips the pending change and shows a notice.

Offline shopping works over HTTP without a PWA or an additional service. Starting the Home Assistant frontend after a reload requires a connection. Unsynced changes remain in the browser's site data until it is cleared.

## Usage / Obsługa

All authenticated HA users share the lists. Edit mode supports renaming, deleting with confirmation, reordering, and managing up to ten tabs. Each tab has its own section headings. The interface offers English and Polish and three list sizes. Only HA administrators can rename the sidebar panel.

The panel stores its server data in `/config/.storage/mylists.data`. Leave that file in place when updating. The built-in Home Assistant shopping list uses its own data.
