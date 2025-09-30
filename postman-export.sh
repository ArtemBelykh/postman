#!/usr/bin/env bash
set -euo pipefail

# читаем ключ из окружения, если передан: API_KEY=... ./postman-export.sh
API_KEY="${API_KEY:-}"
WORKSPACE_ID=""
OUT_DIR="postman_export"

usage() {
  echo "Usage: API_KEY=... $0 [-w WORKSPACE_ID] [-o OUT_DIR]  or  $0 -k <API_KEY> ..."
  echo "  -k   Postman API key (или через переменную окружения API_KEY)"
  echo "  -w   Workspace ID (если не задан, экспорт из всех воркспейсов)"
  echo "  -o   Папка для результатов (по умолчанию: postman_export)"
  exit 1
}

while getopts "k:w:o:h" opt; do
  case "$opt" in
    k) API_KEY="$OPTARG" ;;
    w) WORKSPACE_ID="$OPTARG" ;;
    o) OUT_DIR="$OPTARG" ;;
    h) usage ;;
  esac
done

[[ -z "${API_KEY}" ]] && usage

command -v curl >/dev/null || { echo "curl not found"; exit 1; }
command -v jq   >/dev/null || { echo "jq not found. Install: sudo dnf install -y jq"; exit 1; }

mkdir -p "$OUT_DIR"

slug() {
  local s="${1:-unnamed}"
  s="${s// /_}"; s="$(printf '%s' "$s" | tr -cd '[:alnum:]_.-')"
  [[ -z "$s" ]] && s="unnamed"; printf '%s' "$s"
}

export_workspace() {
  local WSID="$1"
  local WS_NAME
  WS_NAME="$(curl -s -H "X-Api-Key: $API_KEY" "https://api.getpostman.com/workspaces/$WSID" \
            | jq -r '.workspace.name // "workspace"')"

  local WS_DIR="$OUT_DIR/$(slug "$WS_NAME")_${WSID}"
  mkdir -p "$WS_DIR/collections" "$WS_DIR/environments"

  echo "== Workspace: $WS_NAME ($WSID) =="

  echo "-- Collections:"
  curl -s -H "X-Api-Key: $API_KEY" \
    "https://api.getpostman.com/collections?workspace=$WSID" \
  | jq -r '.collections[]? | @base64' | while read -r row; do
      _jq(){ printf '%s' "$row" | base64 -d | jq -r "$1"; }
      uid=$(_jq '.uid'); name=$(_jq '.name'); safe="$(slug "$name")"
      echo "   * $name"
      curl -s -H "X-Api-Key: $API_KEY" \
        "https://api.getpostman.com/collections/$uid" \
        -o "$WS_DIR/collections/${safe}_${uid}.json"
    done

  echo "-- Environments:"
  curl -s -H "X-Api-Key: $API_KEY" \
    "https://api.getpostman.com/environments?workspace=$WSID" \
  | jq -r '.environments[]? | @base64' | while read -r row; do
      _jq(){ printf '%s' "$row" | base64 -d | jq -r "$1"; }
      uid=$(_jq '.uid'); name=$(_jq '.name'); safe="$(slug "$name")"
      echo "   * $name"
      curl -s -H "X-Api-Key: $API_KEY" \
        "https://api.getpostman.com/environments/$uid" \
        -o "$WS_DIR/environments/${safe}_${uid}.json"
    done
}

echo "-- Globals:"
curl -s -H "X-Api-Key: $API_KEY" "https://api.getpostman.com/globals" \
  -o "$OUT_DIR/globals.json" || true

if [[ -n "${WORKSPACE_ID}" ]]; then
  export_workspace "$WORKSPACE_ID"
else
  echo "Workspace not provided: exporting ALL workspaces…"
  curl -s -H "X-Api-Key: $API_KEY" "https://api.getpostman.com/workspaces" \
  | jq -r '.workspaces[]?.id' | while read -r ws; do
      export_workspace "$ws"
    done
fi

echo "Done. Files saved under: $OUT_DIR"
