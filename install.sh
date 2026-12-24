#!/bin/sh
# MyLists 1.2.8 Preview 2 manual installer.
set -eu
umask 077

usage() {
  echo "Usage: $0 [install | uninstall | purge [--stale-locks] | rollback BACKUP_ID | restore-data BACKUP_ID]" >&2
  exit 2
}

fail() {
  echo "$*" >&2
  exit 1
}

action="${1:-install}"
case "$action" in
  install|uninstall) [ "$#" -le 1 ] || usage ;;
  purge) [ "$#" -eq 1 ] || { [ "$#" -eq 2 ] && [ "$2" = --stale-locks ]; } || usage ;;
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
brands="$config/.cache/brands"
test_target="$parent/mylists_test"
test_data="$storage/mylists_test.data"
entries_file="$storage/core.config_entries"
for path in "$parent" "$target" "$storage" "$data" "$backups"; do
  [ ! -L "$path" ] || fail "Refusing symbolic link: $path"
done
for path in "$parent" "$storage" "$backups"; do
  [ ! -e "$path" ] || [ -d "$path" ] || fail "Expected a directory: $path"
done
[ ! -e "$data" ] || [ -f "$data" ] || fail "Expected a data file: $data"

has_domain() {
  [ -d "$1" ] && [ ! -L "$1" ] && [ -f "$1/manifest.json" ] &&
    [ ! -L "$1/manifest.json" ] &&
    grep -Eq '"domain"[[:space:]]*:[[:space:]]*"'"$2"'"' "$1/manifest.json"
}

[ ! -e "$target" ] || has_domain "$target" mylists || fail "Unexpected existing component: $target"
if [ "$action" = purge ]; then
  for path in "$test_target" "$test_data" "$storage/hacs" "$config/.mylists_test-backups" \
    "$config/.cache" "$brands" "$brands/marketplace" "$brands/integrations"; do
    [ ! -L "$path" ] || fail "Refusing symbolic link: $path"
  done
  [ ! -e "$test_target" ] || has_domain "$test_target" mylists_test ||
    fail "Unexpected existing TEST component: $test_target"
  [ ! -e "$test_data" ] || [ -f "$test_data" ] || fail "Expected a data file: $test_data"
  printf 'Type PURGE MYLISTS to permanently remove MyLists and MyLists TEST from %s: ' "$config" >&2
  IFS= read -r confirmation || fail "Purge cancelled."
  [ "$confirmation" = "PURGE MYLISTS" ] || fail "Purge cancelled."
fi

mkdir -p "$parent"
work="$parent/.mylists-install.lock"
test_lock="$parent/.mylists_test-install.lock"
if [ "$action" = purge ] && [ "${2:-}" = --stale-locks ]; then
  # The operator has verified that no installer is running.
  for lock in "$work" "$test_lock"; do
    [ ! -L "$lock" ] || fail "Refusing symbolic link: $lock"
    [ ! -e "$lock" ] || [ -d "$lock" ] || fail "Unexpected lock: $lock"
    rm -rf -- "$lock"
  done
fi
mkdir "$work" || fail "MyLists installer lock exists: $work"
data_stage=
test_locked=0
terminal_state=
cleanup() {
  if [ -n "$terminal_state" ]; then stty "$terminal_state"; fi
  if [ -d "$work/old" ] && [ ! -e "$target" ]; then
    mv "$work/old" "$target" || {
      echo "Recovery required: previous component is at $work/old" >&2
      return 1
    }
  fi
  if [ -n "$data_stage" ]; then rm -f -- "$data_stage"; fi
  if [ "$test_locked" = 1 ]; then rmdir "$test_lock"; fi
  rm -rf -- "$work"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

# Read Home Assistant's entry index. Only the supported REST API mutates entries.
require_jq() {
  command -v jq >/dev/null || fail "jq is required to verify Home Assistant configuration entries."
}

entry_ids() {
  if [ ! -e "$entries_file" ]; then return; fi
  jq -r --arg mode "$action" '
    .data.entries | if type != "array" then error("Invalid entry index") else . end
    | map(select(.domain == "mylists" or ($mode == "purge" and .domain == "mylists_test")))
    | sort_by(.entry_id)[].entry_id
  ' "$entries_file"
}

prepare_api() {
  command -v curl >/dev/null || fail "curl is required to use the Home Assistant API."
  ha_url="${HA_URL:-http://homeassistant:8123}"
  ha_url="${ha_url%/}"
  authority="${ha_url#*://}"
  case "$authority" in ''|*[!A-Za-z0-9.:\[\]-]*) fail "HA_URL must be a Home Assistant base URL without credentials or a path." ;; esac
  case "$ha_url" in
    https://*|http://homeassistant|http://homeassistant:[0-9]*|http://localhost|http://localhost:[0-9]*|http://127.0.0.1|http://127.0.0.1:[0-9]*) ;;
    *) fail "Use HTTPS for remote Home Assistant addresses." ;;
  esac
  ha_token="${HA_TOKEN:-}"
  if [ -z "$ha_token" ]; then
    [ -t 0 ] || fail "Set HA_TOKEN or first remove the MyLists entries in the Home Assistant UI."
    printf 'Home Assistant administrator access token: ' >&2
    terminal_state="$(stty -g)"
    stty -echo
    IFS= read -r ha_token || fail "No access token received."
    stty "$terminal_state"
    terminal_state=
    printf '\n' >&2
  fi
  case "$ha_token" in ''|*[!A-Za-z0-9._-]*) fail "Invalid access token." ;; esac
}

api_request() {
  printf 'Authorization: Bearer %s\n' "$ha_token" |
    curl --fail --silent --show-error --max-time 30 --header @- --request "$1" \
      "$ha_url/api/config/config_entries/entry$2"
}

api_entry_ids() {
  jq -r --arg mode "$action" '
    if type != "array" then error("Invalid Home Assistant API response") else . end
    | map(select(.domain == "mylists" or ($mode == "purge" and .domain == "mylists_test")))
    | sort_by(.entry_id)[].entry_id
  ' "$work/api-entries"
}

remove_entries() {
  local_ids="$(entry_ids)"
  [ -n "$local_ids" ] || return 0
  prepare_api
  api_request GET "" > "$work/api-entries"
  [ "$(api_entry_ids)" = "$local_ids" ] ||
    fail "MyLists entries in the API do not match this configuration directory."
  for id in $local_ids; do
    case "$id" in ''|*[!A-Za-z0-9_-]*) fail "Invalid config entry ID." ;; esac
  done
  for id in $local_ids; do
    reply="$(api_request DELETE "/$id")"
    printf '%s' "$reply" | jq -e '.require_restart == false' >/dev/null ||
      fail "Home Assistant requires a restart to finish removal. Restart it in Settings and retry."
  done
  tries=0
  while [ "$tries" -lt 15 ]; do
    # HA schedules the write of core.config_entries after removing the entry.
    saved_ids="$(entry_ids)"
    if [ -z "$saved_ids" ]; then
      api_request GET "" > "$work/api-entries"
      [ -z "$(api_entry_ids)" ] || fail "A MyLists entry is still present in Home Assistant."
      return 0
    fi
    tries=$((tries + 1))
    sleep 1
  done
  fail "Home Assistant has not saved entry removal yet. Retry before removing files."
}

verify_data_is_inactive() {
  local_ids="$(entry_ids)"
  [ -n "$local_ids" ] || return 0
  prepare_api
  api_request GET "" > "$work/api-entries"
  [ "$(api_entry_ids)" = "$local_ids" ] ||
    fail "MyLists entries in the API do not match this configuration directory."
  jq -e 'all(.[] | select(.domain == "mylists"); .state == "not_loaded" and .disabled_by != null)' \
    "$work/api-entries" >/dev/null ||
    fail "Disable MyLists in the Home Assistant UI before restoring data, then enable it again."
}

require_package_manager_removal() {
  for registry in "$storage/marketplace.repositories" "$storage/hacs.repositories" "$storage/hacs.data"; do
    [ -f "$registry" ] || continue
    [ ! -L "$registry" ] || fail "Refusing symbolic link: $registry"
    has_mylists="$(jq -r --arg mode "$action" '
      (.data.repositories // .data)
      | if type != "object" then error("Invalid repository index") else . end
      | [to_entries[] | if (.value | type) == "array" then
           .value[] | {id: (.id | tostring), record: .}
         else {id: .key, record: .value} end]
      | any(.[];
          ((.id == "1476017900") or
           ((.record.full_name // "" | ascii_downcase) as $name |
            $name == "ykrisw/mylists" or $name == "ykrisw/mylists-for-ha"))
          and ($mode == "purge" or .record.installed == true or (.record.version_installed // "") != "")
        )
    ' "$registry")"
    [ "$has_mylists" = false ] ||
      fail "Uninstall MyLists in Marketplace or HACS first. For purge, also remove its custom repository."
  done
  if [ "$action" = purge ] && [ -f "$storage/marketplace.common" ]; then
    [ ! -L "$storage/marketplace.common" ] || fail "Refusing symbolic link: $storage/marketplace.common"
    has_custom_repo="$(jq -r 'any((.data.custom_repositories // [])[]; tostring == "1476017900")' \
      "$storage/marketplace.common")"
    [ "$has_custom_repo" = false ] || fail "Remove the MyLists custom repository in Marketplace first."
  fi
}

purge_files() {
  rm -rf -- "$target" "$test_target" "$backups" "$config/.mylists_test-backups"
  rm -f -- "$data" "$test_data" "$storage/hacs/1476017900.hacs"
  rm -rf -- "$brands/marketplace/mylists" "$brands/integrations/mylists" \
    "$brands/integrations/mylists_test"
  for residue in "$parent"/.mylists-install.?????? "$config"/.mylists-source.?????? \
    "$storage"/.mylists-restore.?????? "$storage"/mylists.data.corrupt.* \
    "$storage"/mylists_test.data.corrupt.*; do
    if [ -e "$residue" ] || [ -L "$residue" ]; then rm -rf -- "$residue"; fi
  done
}

case "$action" in
  uninstall|purge)
    require_jq
    [ ! -L "$entries_file" ] || fail "Refusing symbolic link: $entries_file"
    if [ "$action" = purge ]; then
      mkdir "$test_lock" || fail "MyLists TEST installer lock exists: $test_lock"
      test_locked=1
    fi
    require_package_manager_removal
    touch "$work/removing-entry"
    remove_entries
    if [ "$action" = purge ]; then
      purge_files
      echo "MyLists and MyLists TEST server files removed."
    else
      rm -rf -- "$target"
      echo "MyLists removed. List data and backups were kept."
    fi
    echo "Restart Home Assistant from Settings to clear its in-memory integration cache."
    exit 0
    ;;
esac

mkdir -p "$backups"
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
  require_jq
  [ ! -L "$entries_file" ] || fail "Refusing symbolic link: $entries_file"
  verify_data_is_inactive
  [ -f "$previous/mylists.data" ] && [ ! -L "$previous/mylists.data" ] ||
    fail "Backup does not contain MyLists data: $2"
  mkdir -p "$storage"
  data_stage="$(mktemp "$storage/.mylists-restore.XXXXXX")"
  cp -p "$previous/mylists.data" "$data_stage"
  save_backup
  mv -f "$data_stage" "$data"
  echo "MyLists data restored from $2. Restart Home Assistant from Settings when ready."
  exit 0
fi

if [ "$action" = rollback ]; then
  src="$previous/component"
  has_domain "$src" mylists || fail "Backup does not contain a previous MyLists component: $2"
  operation="Rollback from $2"
else
  base="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
  src="$base/custom_components/mylists"
  if [ ! -d "$src" ]; then
    for cmd in curl unzip; do command -v "$cmd" >/dev/null || fail "Missing command: $cmd"; done
    curl --fail --location --silent --show-error --output "$work/source.zip" \
      https://github.com/ykrisw/MyLists/archive/refs/tags/v1.2.8-preview.2.zip
    unzip -q "$work/source.zip" -d "$work"
    src="$work/MyLists-1.2.8-preview.2/custom_components/mylists"
  fi
  has_domain "$src" mylists || fail "Unexpected source component: $src"
  grep -Eq '"version"[[:space:]]*:[[:space:]]*"1\.2\.8-preview\.2"' "$src/manifest.json" ||
    fail "Unexpected source version"
  for file in __init__.py config_flow.py maintenance.py strings.json translations/en.json translations/pl.json frontend/panel.js frontend/drag.js frontend/offline.js frontend/clear-browser.html frontend/clear-browser.js; do
    [ -s "$src/$file" ] && [ ! -L "$src/$file" ] || fail "Invalid package file: $file"
  done
  if [ -d "$target" ] && ! grep -Eq '"version"[[:space:]]*:[[:space:]]*"1\.2\.8-preview\.2"' "$target/manifest.json"; then
    operation="Update to MyLists 1.2.8 Preview 2"
  elif [ -d "$target" ] || [ -f "$data" ]; then
    operation="Reinstall MyLists 1.2.8 Preview 2"
  else
    operation="Fresh installation of MyLists 1.2.8 Preview 2"
  fi
fi

cp -pR "$src" "$work/new"
if [ -d "$target" ] || [ -f "$data" ]; then save_backup; fi
if [ -d "$target" ]; then mv "$target" "$work/old"; fi
mv "$work/new" "$target"
echo "$operation completed. List data and the HA config entry were preserved."
echo "Restart Home Assistant from Settings when ready."
