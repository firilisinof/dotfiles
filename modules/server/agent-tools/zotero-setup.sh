#!/usr/bin/env bash
# run interactively over ssh, outside the logged agent shell
set -euo pipefail
umask 077

config="$HOME/.config/zotero-mcp/config.json"
if [[ ! -t 0 || ! -t 1 ]]; then
  echo "Run setup in an interactive terminal." >&2
  exit 1
fi
if ! command -v jq >/dev/null; then
  echo "Setup requires jq. Check the Pi user profile before continuing." >&2
  exit 1
fi
if [[ -e "$config" || -L "$config" ]]; then
  echo "Existing configuration at $config. Leaving it unchanged." >&2
  exit 1
fi

read -r -p "Zotero numeric user ID: " library
read -r -s -p "Zotero API key: " key
echo
read -r -p "WebDAV HTTPS folder URL ending in /zotero/: " url
read -r -p "WebDAV username: " username
read -r -s -p "WebDAV app password: " password
echo
if [[ ! "$library" =~ ^[1-9][0-9]*$ || "$url" != https://*/zotero/ || "$url" == *@* || -z "$key" || -z "$username" || -z "$password" ]]; then
  echo "Check the numeric ID, HTTPS folder and required credentials." >&2
  exit 1
fi

mkdir -p "$(dirname "$config")"
temp=$(mktemp "$config.XXXXXX")
trap 'rm -f "$temp"' EXIT
# pass secrets to jq over a pipe, never as process arguments
printf '%s\n' "$library" "$key" "$url" "$username" "$password" | jq -Rn '{
  client_env: {
    ZOTERO_LOCAL: "false",
    ZOTERO_LIBRARY_TYPE: "user",
    ZOTERO_LIBRARY_ID: input,
    ZOTERO_API_KEY: input,
    ZOTERO_WEBDAV_URL: input,
    ZOTERO_WEBDAV_USERNAME: input,
    ZOTERO_WEBDAV_PASSWORD: input
  }
}' > "$temp"
ln "$temp" "$config"
echo "Saved $config"
