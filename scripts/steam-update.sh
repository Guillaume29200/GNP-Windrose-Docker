#!/usr/bin/env bash
set -euo pipefail

export HOME=/home/gnp
export USER=gnp

STEAMCMD="/opt/steamcmd/steamcmd.sh"
INSTALL_DIR="${GNP_INSTALL_DIR:-/opt/games/server}"
APP_ID="${GNP_STEAM_APP_ID:-4129620}"
STEAM_USER="${GNP_STEAM_USER:-anonymous}"
STEAM_PASSWORD="${GNP_STEAM_PASSWORD:-}"
VALIDATE_ARG=()

if [ "${GNP_VALIDATE_FILES:-false}" = "true" ]; then
    VALIDATE_ARG=(validate)
fi

if [ ! -x "${STEAMCMD}" ]; then
    echo "❌ SteamCMD introuvable : ${STEAMCMD}"
    exit 1
fi

mkdir -p "${INSTALL_DIR}" /home/gnp/.steam /home/gnp/Steam /tmp/dumps

if [ "${STEAM_USER}" = "anonymous" ]; then
    LOGIN_ARGS=(+login anonymous)
else
    LOGIN_ARGS=(+login "${STEAM_USER}" "${STEAM_PASSWORD}")
fi

echo "============================================================"
echo "📦 Mise à jour SteamCMD / Windrose"
echo "➡️ AppID       : ${APP_ID}"
echo "➡️ Install dir : ${INSTALL_DIR}"
echo "➡️ User Steam  : ${STEAM_USER}"
echo "➡️ Validate    : ${GNP_VALIDATE_FILES:-false}"
echo "➡️ Platform    : Linux natif SteamCMD (sans ForcePlatformType)"
echo "============================================================"

# Important Windrose : ne PAS forcer @sSteamCmdForcePlatformType windows.
# L'AppID 4129620 est une application SteamCMD dédiée gratuite ;
# forcer la plateforme peut provoquer : ERROR! Failed to install app (Missing configuration).
"${STEAMCMD}" \
    +force_install_dir "${INSTALL_DIR}" \
    "${LOGIN_ARGS[@]}" \
    +app_update "${APP_ID}" "${VALIDATE_ARG[@]}" \
    +quit

echo "✅ Mise à jour Windrose terminée."
