#!/usr/bin/env bash
set -euo pipefail

export HOME=/home/gnp
export USER=gnp
export WINEPREFIX="${GNP_WINEPREFIX:-/opt/wine/windrose}"
export WINEARCH="${GNP_WINEARCH:-win64}"
export WINEDEBUG="${GNP_WINEDEBUG:--all}"
export DISPLAY="${GNP_DISPLAY:-:99}"

INSTALL_DIR="${GNP_INSTALL_DIR:-/opt/games/server}"
CONFIG_DIR="${GNP_CONFIG_DIR:-/opt/games/config}"
SERVER_EXE_NAME="${GNP_SERVER_EXE:-WindroseServer.exe}"
XVFB_RESOLUTION="${GNP_XVFB_RESOLUTION:-1024x768x16}"

# ----------------------------
# Recherche de l'exécutable
# ----------------------------
SERVER_EXE=""
if [ -f "${INSTALL_DIR}/${SERVER_EXE_NAME}" ]; then
    SERVER_EXE="${INSTALL_DIR}/${SERVER_EXE_NAME}"
elif [ -f "${INSTALL_DIR}/WindroseServer/${SERVER_EXE_NAME}" ]; then
    SERVER_EXE="${INSTALL_DIR}/WindroseServer/${SERVER_EXE_NAME}"
else
    SERVER_EXE="$(find "${INSTALL_DIR}" -maxdepth 5 -iname "${SERVER_EXE_NAME}" -type f | head -n 1 || true)"
fi

if [ -z "${SERVER_EXE}" ] || [ ! -f "${SERVER_EXE}" ]; then
    echo "❌ Exécutable Windrose introuvable : ${SERVER_EXE_NAME}"
    echo "📁 Contenu détecté :"
    find "${INSTALL_DIR}" -maxdepth 3 -type f | sed 's#^# - #' | head -40 || true
    exit 1
fi

SERVER_DIR="$(dirname "${SERVER_EXE}")"
echo "✅ Exécutable trouvé : ${SERVER_EXE}"

# ----------------------------
# Génération ServerDescription.json
# ----------------------------
SERVER_DESCRIPTION="${SERVER_DIR}/ServerDescription.json"

echo "============================================================"
echo "📝 Génération configuration Windrose"
echo "➡️ ServerDescription : ${SERVER_DESCRIPTION}"
echo "➡️ Config copy       : ${CONFIG_DIR}/ServerDescription.json"
echo "============================================================"

mkdir -p "${CONFIG_DIR}"

# Champs CONFORMES à la doc officielle Windrose (ServerName / MaxPlayerCount /
# IsPasswordProtected / DirectConnection*). Les anciens noms (Name/MaxPlayers/Port)
# étaient IGNORÉS par le serveur.
# ⚠️ Le serveur génère lui-même ce fichier au 1er lancement (PersistentServerId,
#    InviteCode…). On MERGE nos réglages pour préserver ces clés persistantes,
#    sinon l'identité du serveur changerait à chaque redémarrage.
# Connexion DIRECTE activée (hébergement VPS/Docker + port forward), plus fiable en
# conteneur que le P2P/NAT punch-through par défaut.
NEW_DESC="$(
    jq -n \
        --arg     name "${GNP_SERVER_NAME:-GNP Windrose Server}" \
        --arg     pw   "${GNP_SERVER_PASSWORD:-}" \
        --argjson max  "${GNP_MAX_PLAYERS:-4}" \
        --argjson port "${GNP_GAME_PORT:-7777}" \
        --arg     wid  "${GNP_WORLD_ID:-}" \
        '{
            ServerName: $name,
            Password: $pw,
            IsPasswordProtected: ($pw != ""),
            MaxPlayerCount: $max,
            UseDirectConnection: true,
            DirectConnectionServerPort: $port,
            DirectConnectionProxyAddress: "0.0.0.0"
        } + (if $wid != "" then { WorldIslandId: $wid } else {} end)'
)"

if [ -f "${SERVER_DESCRIPTION}" ]; then
    # Merge : nos clés écrasent, le reste (PersistentServerId, InviteCode…) est conservé
    jq --argjson new "${NEW_DESC}" '. * $new' "${SERVER_DESCRIPTION}" > "${SERVER_DESCRIPTION}.tmp" \
        && mv "${SERVER_DESCRIPTION}.tmp" "${SERVER_DESCRIPTION}"
else
    printf '%s\n' "${NEW_DESC}" > "${SERVER_DESCRIPTION}"
fi

cp -f "${SERVER_DESCRIPTION}" "${CONFIG_DIR}/ServerDescription.json" || true
echo "✅ Configuration prête."

# ----------------------------
# Xvfb avec boucle d'attente
# ----------------------------
if pgrep -f "Xvfb ${DISPLAY}" >/dev/null 2>&1; then
    echo "✅ Xvfb déjà actif sur ${DISPLAY}."
else
    Xvfb "${DISPLAY}" -screen 0 "${XVFB_RESOLUTION}" -nolisten tcp >/tmp/xvfb-windrose.log 2>&1 &
    echo "⏳ Attente Xvfb sur ${DISPLAY}..."
    for i in $(seq 1 30); do
        if xdpyinfo -display "${DISPLAY}" >/dev/null 2>&1; then
            echo "✅ Xvfb prêt (${i}s)."
            break
        fi
        sleep 1
    done
    if ! xdpyinfo -display "${DISPLAY}" >/dev/null 2>&1; then
        echo "❌ Xvfb non prêt après 30s."
        cat /tmp/xvfb-windrose.log 2>/dev/null || true
        exit 1
    fi
fi

# ----------------------------
# Wine prefix conditionnel
# ----------------------------
if [ ! -f "${WINEPREFIX}/system.reg" ]; then
    echo "⏳ Initialisation Wine prefix..."
    wineboot --init >/tmp/wineboot-windrose.log 2>&1 || true
    echo "✅ Wine prefix initialisé."
else
    echo "✅ Wine prefix déjà initialisé, wineboot ignoré."
fi

# ----------------------------
# Banner de lancement
# ----------------------------
echo "============================================================"
echo "🎮 Démarrage Windrose Dedicated Server"
echo "➡️ Exe       : ${SERVER_EXE}"
echo "➡️ Game port : ${GNP_GAME_PORT:-7777}/udp"
echo "➡️ Peer port : ${GNP_PEER_PORT:-7778}/udp"
echo "➡️ Hostname  : ${GNP_SERVER_NAME:-GNP Windrose Server}"
echo "➡️ Max joueurs: ${GNP_MAX_PLAYERS:-4}"
echo "➡️ World ID  : ${GNP_WORLD_ID:-(non défini)}"
echo "➡️ Mot passe : ${GNP_SERVER_PASSWORD:+(défini)}"
echo "➡️ Start args: ${GNP_START_ARGS:-(aucun)}"
echo "============================================================"

# ----------------------------
# Construction de la commande
# ----------------------------
cd "${SERVER_DIR}"

ARGS=()
if [ -n "${GNP_START_ARGS:-}" ]; then
    # shellcheck disable=SC2206
    EXTRA=( ${GNP_START_ARGS} )
    ARGS+=("${EXTRA[@]}")
fi

exec wine "${SERVER_EXE}" "${ARGS[@]}"
