# MyLists

MyLists is a local, shared shopping-list integration for Home Assistant. The production version is **1.2.5 · Master Main – Stable**.

## Install or update / Instalacja lub aktualizacja

For a manual installation, use the Home Assistant Terminal. Extract the [v1.2.5 source archive](https://github.com/ykrisw/MyLists/archive/refs/tags/v1.2.5.zip), then run these commands from the extracted directory. The archive will be available when the release is published.

```sh
ha core stop && HA_CONFIG_DIR=/config sh ./install.sh && ha core start
```

The installer detects a fresh installation, an update, or a reinstall. Wait for pending offline changes to synchronize before stopping Core. On a first installation, open **Settings → Devices & services → Add integration → MyLists** after starting Core. For an update or a reinstall, keep the existing integration entry and refresh the browser. Use the same browser address and HA user to retain your preferences. For an installation managed by HACS, use its update flow.

### Backup and rollback / Kopia i przywracanie

Before replacing files, the installer backs up the existing MyLists code and list data, when present, to `/config/.mylists-backups/<backup-id>`. Keep the backup ID printed in Terminal. Code and data use the same paths as in 1.2.4, and the installer leaves HA configuration entries and browser preferences in place.

The commands below use the installer from the **1.2.5 checkout or archive**. Stop Core first and replace `mylists.XXXXXX` with the ID printed before the update.

```sh
ha core stop && HA_CONFIG_DIR=/config sh ./install.sh rollback mylists.XXXXXX && ha core start
```

Code rollback preserves the current lists. If the data itself needs recovery, run `HA_CONFIG_DIR=/config sh ./install.sh restore-data mylists.XXXXXX` with Core stopped before starting it again. This explicitly restores the older snapshot and backs up the current lists first. When restoring a 1.2.5 snapshot with an older revision, close MyLists on all devices. A browser that already cached a newer revision may need its `mylists.offline` IndexedDB database cleared before opening the panel again. Keep the preferences in local storage.

## Shopping offline / Zakupy offline

Open the MyLists panel while connected to HA and wait for the lists to load. Leave the page open when you lose coverage. You can switch tabs and check or uncheck existing items. Checked items join the end of the shopping queue. Unchecking returns an item to its original catalog position.

The browser keeps a local copy of the lists and a queue of changes. Use the same protocol, host and port to reuse that copy. When HA is reachable again, keep the panel open until the pending counter clears. Add and edit controls are available after the connection returns and the queue clears. If an item or tab was deleted elsewhere, MyLists skips the pending change and shows a notice.

Offline shopping works over HTTP without a PWA or an additional service. Starting the Home Assistant frontend after a reload requires a connection. Unsynced changes remain in the browser's site data until it is cleared.

## Usage / Obsługa

All authenticated HA users share the lists. Edit mode supports renaming, deleting with confirmation, reordering, and managing up to ten tabs. Each tab has its own section headings. The interface offers English and Polish and three list sizes. Only HA administrators can rename the sidebar panel.

The panel stores its server data in `/config/.storage/mylists.data`. Leave that file in place when updating. The built-in Home Assistant shopping list uses its own data.

## Removal / Odinstalowanie

Remove MyLists from **Settings → Devices & services**, remove `/config/custom_components/mylists`, and restart HA. The data file is retained for reuse. If you want to erase the lists, back up the data file and remove it while HA is stopped.
