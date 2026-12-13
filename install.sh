#!/bin/sh
# MyLists 1.2.5 manual installer. Stop Home Assistant Core before use.
set -eu
umask 077

usage() {
  echo "Usage: $0 [install | rollback BACKUP_ID | restore-data BACKUP_ID]" >&2
  exit 2
}

fail() {
  echo "$*" >&2
  exit 1
}

action="${1:-install}"
case "$action" in
  install) [ "$#" -le 1 ] || usage ;;
  rollback|restore-data)
    [ "$#" -eq 2 ] || usage
    case "$2" in *[!A-Za-z0-9.]*|.*) usage ;; esac
    case "$2" in mylists.??????) ;; *) usage ;; esac
    ;;
  *) usage ;;
esac

config="${HA_CONFIG_DIR:-/config}"
[ -f "$config/configuration.yaml" ] || fail "Home Assistant configuration not found: $config"
config="$(CDPATH= cd -- "$config" && pwd -P)"
parent="$config/custom_components"
target="$parent/mylists"
storage="$config/.storage"
data="$storage/mylists.data"
backups="$config/.mylists-backups"
for path in "$parent" "$target" "$storage" "$data" "$backups"; do
  [ ! -L "$path" ] || fail "Refusing symbolic link: $path"
done
for path in "$parent" "$storage" "$backups"; do
  [ ! -e "$path" ] || [ -d "$path" ] || fail "Expected a directory: $path"
done
[ ! -e "$data" ] || [ -f "$data" ] || fail "Expected a data file: $data"

is_component() {
  [ -d "$1" ] && [ ! -L "$1" ] && [ -f "$1/manifest.json" ] &&
    [ ! -L "$1/manifest.json" ] &&
    grep -Eq '"domain"[[:space:]]*:[[:space:]]*"mylists"' "$1/manifest.json"
}

[ ! -e "$target" ] || is_component "$target" || fail "Unexpected existing component: $target"
mkdir -p "$parent" "$backups"
work="$parent/.mylists-install.lock"
mkdir "$work" || fail "MyLists installer lock exists: $work"
data_stage=
cleanup() {
  if [ -d "$work/old" ] && [ ! -e "$target" ]; then
    mv "$work/old" "$target" || {
      echo "Recovery required: previous component is at $work/old" >&2
      return 1
    }
  fi
  if [ -n "$data_stage" ]; then rm -f "$data_stage"; fi
  rm -rf "$work"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

save_backup() {
  backup="$(mktemp -d "$backups/mylists.XXXXXX")"
  if [ -d "$target" ]; then cp -pR "$target" "$backup/component"; fi
  if [ -f "$data" ]; then cp -p "$data" "$backup/mylists.data"; fi
  touch "$backup/complete"
  echo "Backup ID: ${backup##*/}"
}

if [ "$action" != install ]; then
  previous="$backups/$2"
  [ -d "$previous" ] && [ ! -L "$previous" ] && [ -f "$previous/complete" ] ||
    fail "Backup not found or incomplete: $2"
fi

if [ "$action" = restore-data ]; then
  [ -f "$previous/mylists.data" ] && [ ! -L "$previous/mylists.data" ] ||
    fail "Backup does not contain MyLists data: $2"
  mkdir -p "$storage"
  data_stage="$(mktemp "$storage/.mylists-restore.XXXXXX")"
  cp -p "$previous/mylists.data" "$data_stage"
  save_backup
  mv -f "$data_stage" "$data"
  echo "MyLists data restored from $2. Start Home Assistant Core when ready."
  exit 0
fi

if [ "$action" = rollback ]; then
  src="$previous/component"
  is_component "$src" || fail "Backup does not contain a previous MyLists component: $2"
  operation="Rollback from $2"
else
  base="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
  src="$base/custom_components/mylists"
  if [ ! -d "$src" ]; then
    for cmd in curl unzip; do command -v "$cmd" >/dev/null || fail "Missing command: $cmd"; done
    curl --fail --location --silent --show-error --output "$work/source.zip" \
      https://github.com/ykrisw/MyLists/archive/refs/tags/v1.2.5.zip
    unzip -q "$work/source.zip" -d "$work"
    src="$work/MyLists-1.2.5/custom_components/mylists"
  fi
  is_component "$src" || fail "Unexpected source component: $src"
  grep -Eq '"version"[[:space:]]*:[[:space:]]*"1\.2\.5"' "$src/manifest.json" ||
    fail "Unexpected source version"
  for file in __init__.py config_flow.py strings.json translations/en.json translations/pl.json frontend/panel.js frontend/offline.js; do
    [ -s "$src/$file" ] && [ ! -L "$src/$file" ] || fail "Invalid package file: $file"
  done
  if [ -d "$target" ] && ! grep -Eq '"version"[[:space:]]*:[[:space:]]*"1\.2\.5"' "$target/manifest.json"; then
    operation="Update to MyLists 1.2.5"
  elif [ -d "$target" ] || [ -f "$data" ]; then
    operation="Reinstall MyLists 1.2.5"
  else
    operation="Fresh installation of MyLists 1.2.5"
  fi
fi

cp -pR "$src" "$work/new"
if [ -d "$target" ] || [ -f "$data" ]; then save_backup; fi
if [ -d "$target" ]; then mv "$target" "$work/old"; fi
mv "$work/new" "$target"
echo "$operation completed. List data and the HA config entry were preserved."
echo "Start Home Assistant Core when ready."
