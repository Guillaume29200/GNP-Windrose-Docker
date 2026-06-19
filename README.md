# 🐳 Windrose Dedicated Server - GNP Standard

## 📌 Description

Image Docker dédiée au serveur **Windrose**, entièrement standardisée pour l'écosystème **GameNodePanel (GNP)**.

Cette image permet de déployer facilement un serveur Windrose sous Linux via **Wine + SteamCMD**, avec installation automatique, mises à jour, génération de configuration et lancement propre.

⚠️ Windrose ne possède pas de serveur Linux natif. Le serveur dédié est une application Windows exécutée sous Linux via Wine.

---

## 📌 Informations

| Élément | Valeur |
|---|---|
| Jeu | Windrose |
| Linux natif | ❌ Non |
| Runtime Docker | Wine + Xvfb |
| Téléchargement SteamCMD | ✅ Oui |
| Steam AppID | `4129620` |
| Port par défaut | `7777/udp` |
| Config générée | `ServerDescription.json` |

---

## 🚀 Fonctionnalités GNP

- Installation et mise à jour automatique via SteamCMD
- Support Wine + Xvfb avec boucle d'attente 30s
- `wineboot --init` ignoré si le prefix Wine existe déjà (redémarrage plus rapide)
- Génération automatique de `ServerDescription.json` depuis les variables d'env
- Copie de la config dans `/opt/games/config` (lisible par GNP)
- Recherche automatique de l'exécutable dans les sous-dossiers
- Variables GNP standardisées
- Healthcheck Docker intégré
- Compatible panel Docker GNP

---

## 📁 Structure GNP

```txt
/opt/steamcmd           -> SteamCMD (persistant, volume recommandé)
/opt/games/server       -> Fichiers du serveur Windrose
/opt/games/config       -> Copie externe de ServerDescription.json
/opt/wine/windrose      -> Préfixe Wine
/home/gnp               -> HOME utilisateur Docker
```

---

## ⚙️ Variables complètes GNP

```env
GNP_TZ=Europe/Paris
GNP_PUID=1000
GNP_PGID=1000

# Steam
GNP_STEAM_APP_ID=4129620
GNP_STEAM_USER=anonymous
GNP_STEAM_PASSWORD=
GNP_GAME_UPDATE=true
GNP_VALIDATE_FILES=false

# Server identity
GNP_SERVER_NAME=GNP Windrose Server
GNP_SERVER_PASSWORD=
GNP_MAX_PLAYERS=4
GNP_WORLD_ID=

# Network
GNP_GAME_PORT=7777
GNP_PEER_PORT=7778

# Wine / Xvfb
GNP_USE_WINE=true
GNP_WINEPREFIX=/opt/wine/windrose
GNP_WINEARCH=win64
GNP_DISPLAY=:99
GNP_XVFB_RESOLUTION=1024x768x16
GNP_WINEDEBUG=-all

# Runtime
GNP_SERVER_EXE=WindroseServer.exe
GNP_START_ARGS=
```

---

## 🌐 Ports

```txt
7777/udp -> Game Port (connexion client)
7778/udp -> Peer Port / NAT / connexion secondaire
7777/tcp -> Direct Connection (optionnel)
```

---

## 📦 SteamCMD

⚠️ Important Windrose : cette image **ne force pas** `+@sSteamCmdForcePlatformType windows`.

L'AppID `4129620` est une application SteamCMD dédiée gratuite. Forcer la plateforme Windows peut provoquer :
```
ERROR! Failed to install app '4129620' (Missing configuration).
```

La commande SteamCMD utilisée est :

```bash
/opt/steamcmd/steamcmd.sh \
  +force_install_dir /opt/games/server \
  +login anonymous \
  +app_update 4129620 \
  +quit
```

---

## 📝 Configuration générée

Le fichier `ServerDescription.json` est **mergé** à chaque démarrage dans le même dossier que `WindroseServer.exe` (les clés générées par le serveur — `PersistentServerId`, `InviteCode`… — sont préservées).

⚠️ Les noms de champs suivent la doc officielle Windrose (qui évolue souvent). Exemple de contenu généré :

```json
{
  "ServerName": "Mon serveur Windrose",
  "Password": "",
  "IsPasswordProtected": false,
  "MaxPlayerCount": 4,
  "UseDirectConnection": true,
  "DirectConnectionServerPort": 7777,
  "DirectConnectionProxyAddress": "0.0.0.0",
  "WorldIslandId": ""
}
```

- `ServerName` (pas `Name`), `MaxPlayerCount` (pas `MaxPlayers`), `DirectConnectionServerPort` (pas `Port`) — les anciens noms étaient **ignorés** par le serveur.
- `UseDirectConnection: true` force la connexion directe (port forward), plus fiable en hébergement VPS/Docker que le P2P/NAT punch-through par défaut.
- `IsPasswordProtected` est mis à `true` automatiquement si `GNP_SERVER_PASSWORD` est défini.
- `GNP_WORLD_ID` définit `WorldIslandId` (doit matcher l'`IslandId` du `WorldDescription.json`). Laisser vide pour le comportement par défaut du serveur.

> Le serveur gère aussi un second fichier `WorldDescription.json` (créé automatiquement à la génération d'un monde) — non écrit par l'image.

---

## ▶️ Exemple docker-compose

```yaml
services:
  windrose:
    image: slymer29/gnp-windrose:latest
    container_name: gnp-windrose
    restart: unless-stopped
    stop_grace_period: 30s

    ports:
      - "7777:7777/udp"
      - "7778:7778/udp"
      - "7777:7777/tcp"

    environment:
      GNP_SERVER_NAME: "Mon serveur Windrose"
      GNP_MAX_PLAYERS: "4"
      GNP_GAME_PORT: "7777"
      GNP_PEER_PORT: "7778"
      GNP_SERVER_PASSWORD: ""
      GNP_WORLD_ID: ""
      GNP_GAME_UPDATE: "true"
      GNP_VALIDATE_FILES: "false"

    volumes:
      - ./data/server:/opt/games/server
      - ./data/config:/opt/games/config
      - ./data/wine:/opt/wine
      - ./data/steamcmd:/opt/steamcmd
```

---

## 🔎 Logs utiles

```bash
docker logs -f gnp-windrose
```

Le conteneur affiche clairement :

- la mise à jour SteamCMD
- l'exécutable trouvé
- la configuration générée
- le démarrage Xvfb et Wine
- la commande finale

---

## 🛑 Limites importantes

- Le serveur Windrose est une application Windows — Wine est obligatoire.
- Le premier démarrage peut être long (SteamCMD télécharge ~500 Mo).
- Mettre `GNP_VALIDATE_FILES=false` pour des redémarrages rapides (validation uniquement si nécessaire).
- `GNP_GAME_UPDATE=false` désactive complètement SteamCMD au démarrage.

---

## 🔥 Auteur

Image maintenue par **slymer29** pour l'écosystème **GameNodePanel (GNP)**.
