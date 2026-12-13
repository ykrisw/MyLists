#!/bin/sh
# Install, update or remove the isolated MyLists TEST integration.
set -eu

action="${1:-install}"
case "$action" in
  install|update|uninstall) ;;
  *) echo "Usage: $0 [install|update|uninstall]" >&2; exit 2 ;;
esac

config="${HA_CONFIG_DIR:-/config}"
[ -f "$config/configuration.yaml" ] || {
  echo "Home Assistant configuration not found: $config" >&2
  exit 1
}
parent="$config/custom_components"
target="$parent/mylists_test"
mkdir -p "$parent"
lock="$parent/.mylists_test-install.lock"
mkdir "$lock" || { echo "MyLists TEST installer lock exists: $lock" >&2; exit 1; }

cleanup() {
  if [ -d "$lock/previous" ] && [ ! -e "$target" ] && [ "$action" != uninstall ]; then
    mv "$lock/previous" "$target" || {
      echo "Restore the previous installation from $lock/previous" >&2
      return 1
    }
  fi
  rm -rf "$lock"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

check_package() {
  [ -d "$1" ] && [ ! -L "$1" ] && [ -f "$1/manifest.json" ] &&
    grep -Eq '"domain"[[:space:]]*:[[:space:]]*"mylists_test"' "$1/manifest.json"
}

if [ -e "$target" ] || [ -L "$target" ]; then
  check_package "$target" || {
    echo "Unexpected existing target: $target" >&2
    exit 1
  }
fi

if [ "$action" = uninstall ]; then
  if [ -d "$target" ]; then mv "$target" "$lock/previous"; fi
  echo "MyLists TEST files removed. Restart Home Assistant."
  echo "List data was retained. Remove the TEST config entry in HA before uninstalling."
  exit 0
fi

base="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
source="$base/custom_components/mylists_test"
check_package "$source" || { echo "Invalid MyLists TEST source: $source" >&2; exit 1; }
for file in __init__.py config_flow.py strings.json translations/en.json translations/pl.json frontend/panel.js frontend/offline.js; do
  [ -s "$source/$file" ] || { echo "Missing test package file: $file" >&2; exit 1; }
done
cp -R "$source" "$lock/new"
if [ -d "$target" ]; then mv "$target" "$lock/previous"; fi
mv "$lock/new" "$target"
echo "MyLists TEST files installed. Restart Home Assistant."
