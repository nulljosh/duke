#!/bin/bash
# The factory on Factorio's own Mac binary, no Docker and no FLE, so saving works and the real client can join and watch.
#   scripts/native.sh server [save.zip]   serve a copy of the save (default: a.zip) on 127.0.0.1:34198, RCON on 27000
#   scripts/native.sh watch               open the real game and join it
# FLE's Lua state is what made joining and autosaving crash the old world; nothing here loads FLE. The original save is only ever copied.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$HOME/Library/Application Support/Steam/steamapps/common/Factorio/factorio.app/Contents"
BIN="$APP/MacOS/factorio"
D="$ROOT/.world/native"
export SteamAppId=427520
[ -x "$BIN" ] || { echo "Factorio isn't installed in Steam"; exit 1; }
case "${1:-}" in
server)
  SAVE="${2:-$HOME/Library/Application Support/factorio/saves/a.zip}"
  mkdir -p "$D/data/saves" "$D/mods"   # /server-save quits the server if saves/ is missing
  # a second write folder, or the server and the client fight over one lock file
  printf '[path]\nread-data=%s\nwrite-data=%s\n' "$APP/data" "$D/data" > "$D/config.ini"
  cp "$SAVE" "$D/world.zip"
  # base game only, the same set the save was made with
  printf '{"mods":[{"name":"base","enabled":true},{"name":"elevated-rails","enabled":false},{"name":"quality","enabled":false},{"name":"space-age","enabled":false}]}' > "$D/mods/mod-list.json"
  printf '{"name":"duke","description":"","max_players":4,"visibility":{"public":false,"lan":false},"require_user_verification":false,"allow_commands":"admins-only","autosave_interval":10,"autosave_slots":3,"auto_pause":false,"only_admins_can_pause_the_game":true}' > "$D/settings.json"
  exec "$BIN" --config "$D/config.ini" --mod-directory "$D/mods" --start-server "$D/world.zip" --server-settings "$D/settings.json" \
    --bind 127.0.0.1 --port 34198 --rcon-bind 127.0.0.1:27000 --rcon-password factorio ;;
watch) exec open -n --env SteamAppId=427520 "${APP%/Contents}" --args --mp-connect 127.0.0.1:34198 ;;
*) sed -n 2,5p "$0"; exit 1 ;;
esac
