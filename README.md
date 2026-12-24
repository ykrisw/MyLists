# MyLists 1.2.8 Preview 1

MyLists is a local, shared shopping-list integration for Home Assistant.

[Preview release](https://github.com/ykrisw/MyLists/releases/tag/v1.2.8-preview.1) · [MIT License](LICENSE) · [Support](https://github.com/ykrisw/MyLists/issues)

## Marketplace installation and updates

Requires Home Assistant 2026.11.0 or newer.

1. In **Marketplace → Custom repositories**, add `https://github.com/ykrisw/MyLists` as an **Integration**.
2. On the **MyLists** card, enable beta versions and select **v1.2.8-preview.1**. Use **Redownload** to change the installed package version.
3. Restart Home Assistant from **Settings → System**. For a first installation, add **MyLists** under **Settings → Devices & services**. For updates, keep the existing configuration entry and reload the panel.

Home Assistant manages the configuration entry. Marketplace downloads and removes package files. Updating without removing the configuration entry preserves lists.

## Terminal installer

Download [install.sh from Preview 1](https://raw.githubusercontent.com/ykrisw/MyLists/v1.2.8-preview.1/install.sh). If the integration source is not next to the script, it downloads the archive of the same version.

```sh
curl -fL https://raw.githubusercontent.com/ykrisw/MyLists/v1.2.8-preview.1/install.sh -o install.sh
sh ./install.sh install
```

| Command | Action |
| --- | --- |
| `sh ./install.sh install` | Install, update or reinstall; backs up existing code and data before replacement. |
| `sh ./install.sh uninstall` | Removes MyLists and its config entry, retaining data, backups and browser settings for reinstall. |
| `sh ./install.sh purge` | After entering `PURGE MYLISTS`, deletes files, config entries, data, backups and recognized remnants of MyLists and MyLists TEST. |
| `sh ./install.sh rollback mylists.XXXXXX` | Restores previous code from backup while retaining current lists. |
| `sh ./install.sh restore-data mylists.XXXXXX` | Backs up current state and restores the list file. Disable the MyLists entry in HA first, then re-enable it after restoration. |

After restoring an older data revision, the browser may still show a newer snapshot. Clear only the `mylists.offline` IndexedDB database in browser developer tools, preserving preference keys.

The default configuration directory is `/config`, including when symlinked to `/homeassistant`. Set `HA_CONFIG_DIR` for a different directory. Backup IDs are printed in the terminal; backups are under `.mylists-backups` in the configuration directory.

The installer does not stop Core. Restart HA from **Settings → System** after the command finishes to unload old resource routes and modules. If the installer was interrupted, use `purge --stale-locks` only after verifying no installer is running.

## Uninstallation in Home Assistant

1. Open **Settings → Devices & services → MyLists → Delete** and confirm. Removing the last MyLists entry permanently deletes lists, internal backups, temporary remnants and the MyLists icon cache.
2. Marketplace installations may show another native confirmation to remove the package. Confirm removal. Restart Core to unload remaining modules and routes. Manually installed package files remain until removed using the installer.

A clean reinstall opens an empty **Shopping** tab with **To buy** and **General list** sections, in English by default. Updates preserve names and language choice. New installations use a different identifier so the panel ignores old installation lists and queues. A disconnected browser tab may keep showing its local copy until reconnection.

HA may recreate its icon cache and Marketplace may retain repository metadata, such as a rename alias. These do not restore lists. Full HA backups, manual backups outside MyLists folders, and the separate MyLists TEST integration have their own cleanup mechanisms. If HA reports a cleanup failure, resolve the underlying issue (such as write permissions) and retry after adding MyLists again.

**Terminal alternative:** `sh ./install.sh uninstall` removes manually installed code and the configuration entry while retaining data for reinstall. `sh ./install.sh purge` also handles MyLists TEST remnants. If entries still exist, the terminal installer removes them via the HA API using `jq`, `curl` and an administrator token. Set `HA_URL` (default `http://homeassistant:8123`) for the API endpoint. Terminal operations require their own confirmation.

### Optional browser data removal

To physically remove local copies, perform these steps on each device, browser profile and HA address:

1. Sync pending changes and close other MyLists and MyLists TEST tabs.
2. Before uninstalling, open `/mylists_assets/clear-browser.html` at the same HA address. Leave the tab open if you plan to complete cleanup after removing the panel.
3. Confirm and select **Delete MyLists data**. Close the tab after the completion message.

This page removes only IndexedDB databases `mylists.offline`, `mylists_test.offline` and preference keys beginning with `mylists.preferences.` or `mylists_test.preferences.`. HA sessions and unrelated integration data are preserved. Browsers isolate data by profile and origin, so servers cannot clear other devices' storage.

## Reordering in edit mode

Hold an item or tab for 650 ms on a touchscreen, or hold the right mouse button on desktop, then drag and release to save its position. Items stay in their current section. On long lists the panel scrolls near the visible edges. Escape cancels an active drag. While offline you can reorder cached lists in edit mode. Changes synchronize after reconnection.

## Shopping offline

Open the MyLists panel while connected to HA and wait for the lists to load. Leave the page open when you lose coverage. You can switch tabs and check or uncheck existing items. Checked items join the end of the shopping queue. Unchecking returns an item to its original catalog position.

The browser keeps a local copy of the lists and a queue of changes. Use the same protocol, host and port to reuse that copy. When HA is reachable again, keep the panel open until the pending counter clears. Add and edit controls are available after the connection returns and the queue clears. If an item or tab was deleted elsewhere, MyLists skips the pending change and shows a notice.

Offline shopping works over HTTP without a PWA or an additional service. Starting the Home Assistant frontend after a reload requires a connection. Unsynced changes remain in the browser's site data until it is cleared.

## Usage

All authenticated HA users share the lists. Edit mode supports renaming, deleting with confirmation, reordering, and managing up to ten tabs. Each tab has its own section headings. The interface offers English and Polish and three list sizes. Only HA administrators can rename the sidebar panel.

The panel stores its server data in `/config/.storage/mylists.data`. Leave that file in place when updating. The built-in Home Assistant shopping list uses its own data.
