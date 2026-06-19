#!/usr/bin/env bash
set -euo pipefail

export HOME=/home/gnp
export USER=gnp

# ----------------------------
# Defaults
# ----------------------------
export GNP_TZ="${GNP_TZ:-Europe/Paris}"
export GNP_PUID="${GNP_PUID:-1000}"
export GNP_PGID="${GNP_PGID:-1000}"

export GNP_INSTALL_DIR="${GNP_INSTALL_DIR:-/opt/games/server}"
export GNP_CONFIG_DIR="${GNP_CONFIG_DIR:-/opt/games/config}"

export GNP_STEAM_APP_ID="${GNP_STEAM_APP_ID:-4129620}"
export GNP_STEAM_USER="${GNP_STEAM_USER:-anonymous}"
export GNP_STEAM_PASSWORD="${GNP_STEAM_PASSWORD:-}"
export GNP_GAME_UPDATE="${GNP_GAME_UPDATE:-true}"
export GNP_VALIDATE_FILES="${GNP_VALIDATE_FILES:-false}"

export GNP_SERVER_NAME="${GNP_SERVER_NAME:-GNP Windrose Server}"
export GNP_SERVER_PASSWORD="${GNP_SERVER_PASSWORD:-}"
export GNP_MAX_PLAYERS="${GNP_MAX_PLAYERS:-4}"
export GNP_WORLD_ID="${GNP_WORLD_ID:-}"

export GNP_GAME_PORT="${GNP_GAME_PORT:-7777}"
export GNP_PEER_PORT="${GNP_PEER_PORT:-7778}"

export GNP_USE_WINE="${GNP_USE_WINE:-true}"
export GNP_WINEPREFIX="${GNP_WINEPREFIX:-/opt/wine/windrose}"
export GNP_WINEARCH="${GNP_WINEARCH:-win64}"
export GNP_DISPLAY="${GNP_DISPLAY:-:99}"
export GNP_XVFB_RESOLUTION="${GNP_XVFB_RESOLUTION:-1024x768x16}"
export GNP_WINEDEBUG="${GNP_WINEDEBUG:--all}"

export GNP_SERVER_EXE="${GNP_SERVER_EXE:-WindroseServer.exe}"
export GNP_START_ARGS="${GNP_START_ARGS:-}"

INSTALL_DIR="${GNP_INSTALL_DIR}"
CONFIG_DIR="${GNP_CONFIG_DIR}"

# ----------------------------
# Timezone
# ----------------------------
ln -snf "/usr/share/zoneinfo/${GNP_TZ}" /etc/localtime || true
echo "${GNP_TZ}" > /etc/timezone || true

# ----------------------------
# PUID / PGID
# ----------------------------
if [ "$(id -u gnp)" != "${GNP_PUID}" ]; then
    usermod -u "${GNP_PUID}" gnp
fi
if [ "$(id -g gnp)" != "${GNP_PGID}" ]; then
    groupmod -g "${GNP_PGID}" gnp
fi

mkdir -p "${INSTALL_DIR}" "${CONFIG_DIR}" "${GNP_WINEPREFIX}" \
    /home/gnp/.steam /home/gnp/Steam /tmp/dumps /tmp/.X11-unix
chmod 1777 /tmp/.X11-unix || true
chown -R gnp:gnp /opt/steamcmd /opt/games /opt/wine /home/gnp /tmp/dumps

cat <<EOF_BANNER
============================================================
🚀 Démarrage image GNP - Windrose Dedicated Server
➡️ User         : gnp (${GNP_PUID}:${GNP_PGID})
➡️ HOME         : /home/gnp
➡️ Server dir   : ${INSTALL_DIR}
➡️ Config dir   : ${CONFIG_DIR}
➡️ Wine prefix  : ${GNP_WINEPREFIX}
➡️ Display      : ${GNP_DISPLAY}
➡️ App ID Steam : ${GNP_STEAM_APP_ID}
============================================================
EOF_BANNER

# ----------------------------
# SteamCMD update
# ----------------------------
if [ "${GNP_GAME_UPDATE}" = "true" ]; then
    gosu gnp /scripts/steam-update.sh
else
    echo "⏭️ Mise à jour SteamCMD ignorée (GNP_GAME_UPDATE=false)."
fi

exec gosu gnp /scripts/start-server.sh
