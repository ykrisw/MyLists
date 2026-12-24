# Changelog

## 1.2.8 Preview 2

- Reorder items and tabs with the left mouse button in edit mode. Right-click opens the browser context menu.

## 1.2.8 Preview 1

- Reorder items and tabs in edit mode by touching and holding for 650 ms or dragging with the right mouse button. Reordering works offline and synchronizes on reconnection.

## 1.2.7 · Master Main – Stable

- Czysta instalacja domyślnie używa języka angielskiego, z zakładką **Shopping** oraz sekcjami **To buy** i **General list**. Aktualizacja zachowuje istniejące listy, nazwy i preferencje.

## 1.2.6 · Master Main – Stable

- Standardowe usunięcie integracji w Home Assistant usuwa listy, kopie i pozostałości serwerowe MyLists. Natywne potwierdzenie Marketplace usuwa pakiet.
- Czysta reinstalacja pomija migawkę i kolejkę offline poprzedniej instalacji.

- Instalator rozróżnia instalację, aktualizację i reinstalację oraz obsługuje uninstall, purge, rollback i restore-data.
- Purge obejmuje MyLists TEST, usuwa wpisy przez API HA i nie zatrzymuje Core.
- Osobna strona pomaga wyczyścić wyłącznie dane MyLists i MyLists TEST w bieżącej przeglądarce.

## 1.2.5 · Master Main – Stable

- Adopt the project and integration name **MyLists**. The repository target is `ykrisw/MyLists` and the version tag is `v1.2.5`.
- Browse cached lists and check or uncheck items offline in the open Home Assistant panel. Pending changes are kept in the browser and synchronized in order when HA is reachable.
- Store each synchronization receipt alongside the list data to make retries safe. Changes for deleted items or tabs are reported and skipped.
- Upgrade 1.2.4 in place using the same configuration entry, data file, panel URL and preference keys.

## 1.2.4
Scale entire Small and Medium list rows (text, checkboxes, height and spacing). Small follows HA sidebar typography and row height; Medium is slightly smaller than 1.2.3. Large, tabs, input fields, edit controls and all other functionality unchanged.

## 1.2.3
Match Small item text to the Home Assistant sidebar typography (--ha-font-size-m, 14px fallback). Reduce Medium item text to 21px desktop / 22px mobile. Large, checkbox sizes, row heights and all other UI/functionality unchanged.

## 1.2.2
Replace native browser prompts with an in-panel name dialog for panel, tabs, section headings and items, and new tab creation. Supports keyboard, touch, Polish and English; polling does not interrupt the dialog.

## 1.2.1
Replace native browser confirmation with an in-panel confirmation dialog for deleting items and tabs, including in embedded HA clients. Prevent polling from interrupting confirmation. No storage or list layout changes.

## 1.2.0
Edit-only right-aligned header controls: language dropdown, three size buttons, and edit actions, separated by 20px. Small, medium, large (unchanged from 1.1.0); English/Polish interface. Preferences are stored per browser and HA user. Custom list names are preserved.

## 1.1.0
Increase list item text, checkbox and minimum row height by 60% on all screens. Keep tabs and add fields unchanged. Polish add placeholder: Dodaj pozycję.

## 1.0.0
Initial test build: local storage, shared lists, up to ten tabs, ordered purchase queue, edit mode, responsive single-column interface.
