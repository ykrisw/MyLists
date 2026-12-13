"""Administrative maintenance outside the shopping panel."""

import asyncio
from pathlib import Path
from shutil import rmtree

import voluptuous as vol
from homeassistant.core import HomeAssistant, ServiceCall, SupportsResponse, callback
from homeassistant.exceptions import HomeAssistantError
from homeassistant.helpers.service import (
    async_register_admin_service,
    async_set_service_schema,
)
from homeassistant.util.json import load_json

DOMAIN = "mylists"
SERVICE = "purge"
CONFIRMATION = "PURGE MYLISTS"
DOMAINS = (DOMAIN, "mylists_test")
REPOSITORY_ID = "1476017900"
REPOSITORY_NAMES = {"ykrisw/mylists", "ykrisw/mylists-for-ha"}


@callback
def async_register_maintenance(hass: HomeAssistant) -> None:
    """Register the administrator action and keep its form in memory."""

    async def purge(call: ServiceCall) -> dict[str, bool] | None:
        if call.context.user_id is None:
            raise HomeAssistantError("An authenticated administrator must confirm the purge.")
        result = await asyncio.shield(hass.async_create_task(_async_purge(hass)))
        return result if call.return_response else None

    async_register_admin_service(
        hass,
        DOMAIN,
        SERVICE,
        purge,
        vol.Schema({vol.Required("confirmation"): vol.In([CONFIRMATION])}),
        supports_response=SupportsResponse.OPTIONAL,
    )
    # Marketplace may remove our files before the administrator calls this
    # action. Keep the form available until Core restarts.
    async_set_service_schema(
        hass,
        DOMAIN,
        SERVICE,
        {
            "name": "Purge MyLists / Usuń całkowicie MyLists",
            "description": (
                "Permanently remove MyLists and MyLists TEST data and files. "
                "For Marketplace or HACS installs, remove the entries, package and custom "
                "repository there first, before restarting HA. "
                "Trwale usuwa dane i pliki MyLists oraz MyLists TEST."
            ),
            "fields": {
                "confirmation": {
                    "name": "Confirmation / Potwierdzenie",
                    "description": f"Type / Wpisz {CONFIRMATION}",
                    "required": True,
                    "selector": {"text": {}},
                },
            },
        },
    )


async def _async_purge(hass: HomeAssistant) -> dict[str, bool]:
    config = await hass.async_add_executor_job(Path(hass.config.config_dir).resolve)
    try:
        locks = await hass.async_add_executor_job(_take_locks, config)
        try:
            await hass.async_add_executor_job(_check_paths, config)
            await hass.async_add_executor_job(_require_package_manager_removal, config)
            needs_restart = False
            for domain in DOMAINS:
                for entry in hass.config_entries.async_entries(domain, include_ignore=True):
                    result = await hass.config_entries.async_remove(entry.entry_id)
                    needs_restart |= result["require_restart"]
            if needs_restart:
                raise HomeAssistantError(
                    "Home Assistant needs a restart to finish unloading MyLists. "
                    "After restarting, add MyLists again to retry the purge."
                )
            for _ in range(40):
                if not await hass.async_add_executor_job(_stored_entries_exist, config):
                    break
                await asyncio.sleep(0.25)
            else:
                raise HomeAssistantError(
                    "Home Assistant has not saved entry removal yet. Retry before restarting."
                )
            if any(hass.config_entries.async_entries(d, include_ignore=True) for d in DOMAINS):
                raise HomeAssistantError("A MyLists config entry is still present.")
            await hass.async_add_executor_job(_purge_files, config)
        finally:
            await hass.async_add_executor_job(_release_locks, locks)
    except OSError as err:
        raise HomeAssistantError(f"MyLists could not complete cleanup: {err}") from err
    return {"restart_required": True}


def _take_locks(config: Path) -> list[Path]:
    """Share the terminal installer's locks and refuse stale ones."""
    _check_paths(config)
    components = config / "custom_components"
    components.mkdir(exist_ok=True)
    locks = []
    try:
        for domain in DOMAINS:
            lock = components / f".{domain}-install.lock"
            lock.mkdir(mode=0o700)
            locks.append(lock)
    except FileExistsError as err:
        _release_locks(locks)
        raise HomeAssistantError(f"An installer lock is present: {err.filename}") from err
    except OSError:
        _release_locks(locks)
        raise
    return locks


def _release_locks(locks: list[Path]) -> None:
    for lock in reversed(locks):
        lock.rmdir()


def _check_paths(config: Path) -> None:
    # Do not traverse symlinked parents when deleting scoped paths.
    for name in (
        "custom_components",
        ".storage",
        ".storage/hacs",
        ".cache",
        ".cache/brands",
        ".cache/brands/integrations",
        ".cache/brands/marketplace",
    ):
        if (config / name).is_symlink():
            raise HomeAssistantError(f"Refusing symbolic link: {config / name}")
    for domain in DOMAINS:
        component = config / "custom_components" / domain
        manifest = component / "manifest.json"
        if component.is_symlink() or manifest.is_symlink():
            raise HomeAssistantError(f"Refusing symbolic link in: {component}")
        if component.exists() and load_json(manifest).get("domain") != domain:
            raise HomeAssistantError(f"Unexpected component: {component}")


def _require_package_manager_removal(config: Path) -> None:
    """Inspect shared registries without writing them."""
    storage = config / ".storage"
    for filename in ("marketplace.repositories", "hacs.repositories", "hacs.data"):
        path = storage / filename
        if path.is_symlink():
            raise HomeAssistantError(f"Refusing symbolic link: {path}")
        data = load_json(path).get("data", {})
        for repository_id, value in data.get("repositories", data).items():
            records = value if isinstance(value, list) else [value]
            if repository_id == REPOSITORY_ID or any(
                str(record.get("id")) == REPOSITORY_ID
                or record.get("full_name", "").lower() in REPOSITORY_NAMES
                for record in records
            ):
                raise HomeAssistantError(
                    "Remove the MyLists entries in Home Assistant, then uninstall the package "
                    "and remove its custom repository in Marketplace or HACS. "
                    "Run this action before restarting."
                )
    common = storage / "marketplace.common"
    if common.is_symlink():
        raise HomeAssistantError(f"Refusing symbolic link: {common}")
    custom = load_json(common).get("data", {}).get("custom_repositories", [])
    if any(str(repository_id) == REPOSITORY_ID for repository_id in custom):
        raise HomeAssistantError("Remove the MyLists custom repository in Marketplace first.")


def _stored_entries_exist(config: Path) -> bool:
    path = config / ".storage/core.config_entries"
    if path.is_symlink():
        raise HomeAssistantError(f"Refusing symbolic link: {path}")
    return any(
        entry["domain"] in DOMAINS for entry in load_json(path).get("data", {}).get("entries", [])
    )


def _purge_files(config: Path) -> None:
    """Delete the same owned paths as the terminal purge."""
    _check_paths(config)
    paths = {
        config / ".storage/hacs/1476017900.hacs",
        config / ".cache/brands/marketplace/mylists",
    }
    for domain in DOMAINS:
        paths.update(
            {
                config / "custom_components" / domain,
                config / ".storage" / f"{domain}.data",
                config / f".{domain}-backups",
                config / ".cache/brands/integrations" / domain,
            }
        )
        paths.update((config / ".storage").glob(f"{domain}.data.corrupt.*"))
    paths.update((config / "custom_components").glob(".mylists-install.??????"))
    paths.update(config.glob(".mylists-source.??????"))
    paths.update((config / ".storage").glob(".mylists-restore.??????"))
    for path in sorted(paths):
        if path.is_symlink() or not path.is_dir():
            path.unlink(missing_ok=True)
        else:
            rmtree(path)
