"""Remove files owned by the native MyLists configuration entry."""

from pathlib import Path
from shutil import rmtree

from homeassistant.core import HomeAssistant


async def async_remove_data(hass: HomeAssistant) -> None:
    """Remove local data after HA unloads the last MyLists entry."""
    await hass.async_add_executor_job(_remove_data, Path(hass.config.config_dir))


def _remove_data(config_dir: Path) -> None:
    config = config_dir.resolve()
    components = config / "custom_components"
    storage = config / ".storage"
    brands = config / ".cache/brands"
    for parent in (
        components, storage, storage / "hacs", brands.parent, brands,
        brands / "integrations", brands / "marketplace",
    ):
        if parent.is_symlink():
            raise OSError(f"Refusing symbolic link: {parent}")

    lock = components / ".mylists-install.lock"
    if lock.exists() and not lock.is_symlink() and (lock / "removing-entry").is_file():
        # The terminal installer owns the cleanup or data preservation.
        return
    lock.mkdir(mode=0o700)
    try:
        paths = [
            storage / "mylists.data",
            storage / "hacs/1476017900.hacs",
            config / ".mylists-backups",
            brands / "integrations/mylists",
            brands / "marketplace/mylists",
            *storage.glob("mylists.data.corrupt.*"),
            *storage.glob(".mylists-restore.??????"),
            *components.glob(".mylists-install.??????"),
            *config.glob(".mylists-source.??????"),
        ]
        for path in paths:
            if path.is_symlink() or not path.is_dir():
                path.unlink(missing_ok=True)
            else:
                rmtree(path)
    finally:
        lock.rmdir()
