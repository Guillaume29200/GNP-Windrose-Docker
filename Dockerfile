FROM debian:12

ENV DEBIAN_FRONTEND=noninteractive

RUN dpkg --add-architecture i386 && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        wget \
        tar \
        unzip \
        jq \
        xvfb \
        xauth \
        x11-utils \
        procps \
        gosu \
        wine \
        wine32 \
        wine64 \
        winbind \
        cabextract \
        lib32gcc-s1 \
        lib32stdc++6 \
        zlib1g:i386 \
        locales && \
    sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen && locale-gen && \
    rm -rf /var/lib/apt/lists/*

RUN mkdir -p /opt/steamcmd /opt/games/server /opt/games/config /opt/wine/windrose /tmp/.X11-unix && \
    useradd -m -u 1000 -s /bin/bash gnp && \
    chown -R gnp:gnp /opt/steamcmd /opt/games /opt/wine /home/gnp && \
    chmod 1777 /tmp/.X11-unix

USER gnp
WORKDIR /opt/steamcmd

RUN wget -q https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz && \
    tar -xzf steamcmd_linux.tar.gz && \
    rm steamcmd_linux.tar.gz && \
    HOME=/home/gnp /opt/steamcmd/steamcmd.sh +quit || true

USER root

COPY scripts/ /scripts/
RUN chmod +x /scripts/*.sh

ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

# ----------------------------
# GNP Standard Variables
# ----------------------------
ENV GNP_TZ="Europe/Paris"
ENV GNP_PUID="1000"
ENV GNP_PGID="1000"

# Paths
ENV GNP_INSTALL_DIR="/opt/games/server"
ENV GNP_CONFIG_DIR="/opt/games/config"

# Steam
ENV GNP_STEAM_APP_ID="4129620"
ENV GNP_STEAM_USER="anonymous"
ENV GNP_STEAM_PASSWORD=""
ENV GNP_GAME_UPDATE="true"
ENV GNP_VALIDATE_FILES="false"

# Server identity
ENV GNP_SERVER_NAME="GNP Windrose Server"
ENV GNP_SERVER_PASSWORD=""
ENV GNP_MAX_PLAYERS="4"
ENV GNP_WORLD_ID=""

# Network
ENV GNP_GAME_PORT="7777"
ENV GNP_PEER_PORT="7778"

# Wine / Xvfb
ENV GNP_USE_WINE="true"
ENV GNP_WINEPREFIX="/opt/wine/windrose"
ENV GNP_WINEARCH="win64"
ENV GNP_DISPLAY=":99"
ENV GNP_XVFB_RESOLUTION="1024x768x16"
ENV GNP_WINEDEBUG="-all"

# Runtime
ENV GNP_SERVER_EXE="WindroseServer.exe"
ENV GNP_START_ARGS=""

WORKDIR /opt/games/server

EXPOSE 7777/udp
EXPOSE 7778/udp
EXPOSE 7777/tcp

HEALTHCHECK --interval=30s --timeout=10s --start-period=180s --retries=3 CMD /scripts/healthcheck.sh

ENTRYPOINT ["/scripts/entrypoint.sh"]
