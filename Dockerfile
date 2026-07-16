FROM steamcmd/steamcmd:ubuntu-22

LABEL maintainer="https://github.com/Johnny-Knighten"

ARG PGID=0 \
    PUID=0 \
    PROTON_GE_VAR=wine-lutris \
    PROTON_GE_VER=GE-Proton8-21 \
    PROTON_GE_ARCH=x86_64

ENV DEBUG=False \
    DRY_RUN=False \
    TZ=America/New_York \
    SKIP_FILE_VALIDATION=False \
    SERVER_DIR="/ark-server/server" \
    BACKUPS_DIR="/ark-server/backups" \
    LOGS_DIR="/ark-server/logs" \
    MAP="TheIsland_WP" \
    GAME_PORT=7777 \
    QUERY_PORT=27015 \
    EXTRA_LAUNCH_OPTIONS= \
    SERVER_PASSWORD= \
    ADMIN_PASSWORD=adminpassword \
    ENABLE_RCON=True \
    RCON_PORT=27020 \
    MAX_PLAYERS=70  \
    SERVER_NAME="Ark Server" \
    UPDATE_ON_BOOT=True \
    MOD_LIST= \
    NO_BATTLEYE=True \
    EPIC_PUBLIC_IP= \
    MULTI_HOME= \
    ENABLE_PVE=False \
    SCHEDULED_RESTART=False \
    BACKUP_ON_SCHEDULED_RESTART=False \
    RESTART_CRON="0 4 * * *" \
    SCHEDULED_UPDATE=False \
    BACKUP_BEFORE_UPDATE=False \
    UPDATE_CRON="0 5 * * 0" \
    BACKUP_ON_STOP=False \
    SCHEDULED_BACKUP=False \
    BACKUP_CRON="0 6 * * *" \
    ZIP_BACKUPS=False \
    RETAIN_BACKUPS= \
    MANUAL_CONFIG=False \
    CLUSTER_ID= \
    CLUSTER_DIR="/ark-server/cluster" \
    NO_TRANSFER_FROM_FILTERING=False

RUN set -x && \
    apt-get update && \
    apt-get install --no-install-recommends -y  \
                        wget \
                        curl \
                        xz-utils \
                        xvfb \
                        supervisor \
                        cron \
                        tzdata \
                        zip \
                        unzip \
                        python3 && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /opt/glorious_eggroll
RUN PROTON_GE_FILE="$PROTON_GE_VAR-$PROTON_GE_VER-$PROTON_GE_ARCH" && \
    wget -q "https://github.com/GloriousEggroll/wine-ge-custom/releases/download/$PROTON_GE_VER/$PROTON_GE_FILE.tar.xz" && \
    tar -xvf "$PROTON_GE_FILE.tar.xz" && \
    mkdir -p ~/.proton && \
    mv "lutris-$PROTON_GE_VER-$PROTON_GE_ARCH" ./proton && \
    rm -r "$PROTON_GE_FILE.tar.xz"

# Download and install XAudio2 DLL - Dependency Added in version 77.46
RUN wget "https://www.nuget.org/api/v2/package/Microsoft.XAudio2.Redist/1.2.11" -O xaudio2.nupkg && \
    unzip xaudio2.nupkg -d xaudio2_extract && \
    mkdir -p $SERVER_DIR/ShooterGame/Binaries/Win64/ && \
    cp xaudio2_extract/build/native/release/bin/x64/xaudio2_9redist.dll $SERVER_DIR/ShooterGame/Binaries/Win64/xaudio2_9.dll && \
    chmod 775 $SERVER_DIR/ShooterGame/Binaries/Win64/xaudio2_9.dll && \
    chown 7777:7777 $SERVER_DIR/ShooterGame/Binaries/Win64/xaudio2_9.dll

# Install arkmanager (https://github.com/arkmanager/ark-server-tools) so it's available
# from an interactive shell inside the container. It is not used by any of this image's
# own scripts, just made available for manual/ad-hoc server management.
#
# arkmanager refuses to run as root by default - it expects a dedicated unprivileged
# "steam" system user to drop privileges into (via sudo/runuser), and aborts instead of
# guessing when that user doesn't exist. This image has no such user and always runs as
# root regardless of PUID/PGID (those only chown specific files, e.g. xaudio2_9.dll
# above; nothing here ever switches the running user), and has no sudo binary installed
# either. So: /usr/local/bin/arkmanager is a thin wrapper around the real script
# (installed as arkmanager-bin) that passes arkmanager's own documented
# "--run-as-root-i-know-what-im-doing" escape hatch when invoked as root, and the shipped
# /etc/arkmanager/arkmanager.cfg sets steamcmd_user="--me" so arkmanager operates as
# whichever user invoked it instead of trying to sudo/runuser into "steam". Without both
# of these, even a bare `arkmanager` call fails immediately with
# "Invalid steamcmd_user in config file".
RUN wget -q "https://raw.githubusercontent.com/arkmanager/ark-server-tools/master/tools/arkmanager" -O /usr/local/bin/arkmanager-bin && \
    chmod +x /usr/local/bin/arkmanager-bin && \
    printf '%s\n' \
        '#!/usr/bin/env bash' \
        'if [ "$(id -u)" = "0" ]; then' \
        '  exec /usr/local/bin/arkmanager-bin --run-as-root-i-know-what-im-doing "$@"' \
        'else' \
        '  exec /usr/local/bin/arkmanager-bin "$@"' \
        'fi' \
        > /usr/local/bin/arkmanager && \
    chmod +x /usr/local/bin/arkmanager && \
    mkdir -p /etc/arkmanager/instances && \
    printf '%s\n' \
        'steamcmd_user="--me"' \
        'steamcmdroot="/usr/games"' \
        'steamcmdexec="steamcmd"' \
        'steamcmd_appinfocache="/root/Steam/appcache/appinfo.vdf"' \
        'steamcmd_workshoplog="/root/Steam/logs/workshop_log.txt"' \
        "arkbackupdir=\"${BACKUPS_DIR}\"" \
        "logdir=\"${LOGS_DIR}\"" \
        'defaultinstance="main"' \
        > /etc/arkmanager/arkmanager.cfg && \
    printf '%s\n' \
        "arkserverroot=\"${SERVER_DIR}\"" \
        > /etc/arkmanager/instances/main.cfg

RUN groupadd -g "$PGID" -o ark-sa && \
    useradd -l -g "$PGID" -u "$PUID" -o --create-home ark-sa && \
    usermod -a -G crontab ark-sa

COPY bin/ /usr/local/bin
COPY config_from_env_vars/ /usr/local/bin/config_from_env_vars
COPY supervisord.conf /usr/local/etc/supervisord.conf
RUN ["chmod", "-R", "+x", "/usr/local/bin"]


VOLUME [ "${SERVER_DIR}" ]
VOLUME [ "${BACKUPS_DIR}" ]
VOLUME [ "${LOGS_DIR}" ]

WORKDIR ${SERVER_DIR}

EXPOSE 7777/udp
EXPOSE 7778/udp
EXPOSE 27015/udp
EXPOSE 27020/tcp

ENTRYPOINT ["/usr/local/bin/system-bootstrap.sh"]
CMD []
