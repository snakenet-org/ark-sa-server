# ARK Survival Ascended Server - Docker Containers

[![GitHub (Pre-)Release Date](https://img.shields.io/github/release-date-pre/Johnny-Knighten/ark-sa-server?logo=github)](https://github.com/Johnny-Knighten/ark-sa-server/releases)
[![GitHub Workflow Status (with event)](https://img.shields.io/github/actions/workflow/status/Johnny-Knighten/ark-sa-server/build-and-test.yml?logo=github&label=build%20and%20test%20-%20status)
](https://github.com/Johnny-Knighten/ark-sa-server/actions/workflows/build-and-test.yml)
[![GitHub Workflow Status (with event)](https://img.shields.io/github/actions/workflow/status/Johnny-Knighten/ark-sa-server/release.yml?logo=github&label=release%20-%20status)
](https://github.com/Johnny-Knighten/ark-sa-server/actions/workflows/release.yml)
[![GitHub Repo stars](https://img.shields.io/github/stars/Johnny-Knighten/ark-sa-server?logo=github)
](https://github.com/Johnny-Knighten/ark-sa-server)
[![GitHub](https://img.shields.io/github/license/Johnny-Knighten/ark-sa-server?logo=github)](https://github.com/Johnny-Knighten/ark-sa-server/blob/main/LICENSE)

[![Docker Image Version (latest semver)](https://img.shields.io/docker/v/johnnyknighten/ark-sa-server?logo=docker)](https://hub.docker.com/r/johnnyknighten/ark-sa-server)
[![Docker Stars](https://img.shields.io/docker/stars/johnnyknighten/ark-sa-server?logo=docker)](https://hub.docker.com/r/johnnyknighten/ark-sa-server)
[![Docker Pulls](https://img.shields.io/docker/pulls/johnnyknighten/ark-sa-server?logo=docker)](https://hub.docker.com/r/johnnyknighten/ark-sa-server)

A Docker Linux container image for running an ARK Survival Ascended dedicated server. The game server itself only ships a Windows build, so this image runs it on Linux via `wine`/Proton (GloriousEggroll's fork).

**Note - This container has only been tested with the Steam version of the game, not the Epic Game Store version. If there are any problems please open an issue.**

**See the [wiki](https://github.com/Johnny-Knighten/ark-sa-server/wiki) for more detailed documentation.**

## Table of Contents

* [Running the Container](#running-the-container)
* [System Requirements](#system-requirements)
* [Configuration](#configuration)
  - [Environment Variables](#environment-variables)
  - [Exposed Ports](#exposed-ports)
  - [Volumes](#volumes)
  - [Config Files](#config-files)
  - [Mods](#mods)
* [Backups](#backups)
* [Server Clustering](#server-clustering)
* [Manual Server Management (arkmanager)](#manual-server-management-arkmanager)
* [Deployment Examples](#deployment-examples)
* [Tags](#tags)
* [Shout Outs](#shout-outs)
* [Contributing](#contributing)

## Running the Container

It is assumed you already have Docker installed on your host machine. See [here](https://docs.docker.com/engine/install/) for instructions on how to install Docker.

The command below runs the latest version of the ARK SA server in a Linux container, exposing the default game/RCON ports and setting a server name and admin password.

**Note - `docker run` isn't recommended for hosting a server long term. See [Deployment Examples](#deployment-examples) below for more durable options.**

```bash
# written for bash, but should work in other shells
# may require sudo depending on your docker setup
$ docker run -d \
  --name ark-sa-server \
  -p 7777:7777/udp \
  -p 7778:7778/udp \
  -p 27015:27015/udp \
  -p 27020:27020/tcp \
  -e SERVER_NAME="\"Simple ARK SA Server\"" \
  -e ADMIN_PASSWORD=secretpassword \
  -v $HOME/ark-data/server:/ark-server/server \
  -v $HOME/ark-data/logs:/ark-server/logs \
  -v $HOME/ark-data/backups:/ark-server/backups \
  johnnyknighten/ark-sa-server:latest
```

View the container logs (`CTRL+C` to exit):

```bash
$ docker logs ark-sa-server -f
```

Stop the container:

```bash
$ docker stop ark-sa-server
```

For running on a Windows host, see the [Windows Host](https://github.com/Johnny-Knighten/ark-sa-server/wiki/Quick-Start#windows-host) page in the wiki.

## System Requirements

You should consider running this on another device besides your gaming PC, unless you have RAM to spare.

Minimum spec recommendation (server only):
* 16GB of RAM
* 4 cores, modern CPU
* 20GB of storage (SSD recommended)

Treat these as suggestions rather than hard rules. See the [Performance Testing](https://github.com/Johnny-Knighten/ark-sa-server/wiki/Performance-Testing) page in the wiki for more details.

## Configuration

The server is configured primarily through environment variables. For game settings such as XP/gathering/taming rates and player stats, you'll need to use config files instead — see [Config Files](#config-files) below.

### Environment Variables

| Variable | Description | Default |
| --- | --- | :---: |
| `SKIP_FILE_VALIDATION` | Skips SteamCMD validation of the server files. Can speed up server start time, but could risk not detecting corrupted files. | `False` |
| `TZ` | Sets the timezone of the container. See the list [here](https://en.wikipedia.org/wiki/List_of_tz_database_time_zones) (TZ identifier column). Highly recommended if you use any of the CRON variables. | `America/New_York` |
| `MANUAL_CONFIG` | If `True`, the container will not generate any config files, letting you manage them yourself. | `False` |
| `SCHEDULED_RESTART` | Enable scheduled restarts of the server. | `False` |
| `BACKUP_ON_SCHEDULED_RESTART` | Backup the server before a scheduled restart. | `False` |
| `RESTART_CRON` | Cron expression for scheduled restarts. Default is everyday at 4am. | `0 4 * * *` |
| `SCHEDULED_UPDATE` | Enable scheduled updates of the server. | `False` |
| `UPDATE_CRON` | Cron expression for scheduled updates. Default is every Sunday at 5am. | `0 5 * * 0` |
| `BACKUP_BEFORE_UPDATE` | Backup the server before an update. | `False` |
| `UPDATE_ON_BOOT` | Update the server when the container starts. If `False`, the server will only update on the schedule set by `SCHEDULED_UPDATE`/`UPDATE_CRON`. | `True` |
| `SCHEDULED_BACKUP` | Enable scheduled backups of the server. | `False` |
| `BACKUP_CRON` | Cron expression for scheduled backups. Default is every day at 6am. | `0 6 * * *` |
| `BACKUP_ON_STOP` | Backup the server when the container stops. | `False` |
| `ZIP_BACKUPS` | Zip backups instead of the default tar and gzip. | `False` |
| `RETAIN_BACKUPS` | Number of backups to keep. If unset, an unlimited number of backups are kept. | EMPTY |
| `SERVER_NAME` | Name of the server that appears in the server list. Wrap in quotes if it contains a space; depending on your system you may need escaped quotes `\"`. | `"ARK SA Server"` |
| `SERVER_PASSWORD` | Password to join the server. Defaults to no password (a public server). **Do not put spaces in your password.** | EMPTY |
| `ADMIN_PASSWORD` | Password for the server admin. Also used for RCON access. **Do not put spaces in your password.** | `adminpassword` |
| `GAME_PORT` | Primary game port. This port +1 is also used. | `7777` |
| `QUERY_PORT` | Steam query port. | `27015` |
| `ENABLE_RCON` | Enable RCON on the server. | `True` |
| `RCON_PORT` | RCON port for the server. | `27020` |
| `MAP` | Map launched on the server. | `TheIsland_WP` |
| `MAX_PLAYERS` | Maximum number of players allowed on the server. | `70` |
| `ENABLE_PVE` | Enable PvE mode, otherwise it is PvPvE. | `False` |
| `NO_BATTLEYE` | Disables BattlEye on the server. | `True` |
| `EXTRA_LAUNCH_OPTIONS` | Extra launch options for the server, for flags with no dedicated environment variable yet. | EMPTY |
| `MOD_LIST` | Comma separated list of mod ids to install. Must be wrapped in quotes; whitespace around commas is stripped. | EMPTY |
| `EPIC_PUBLIC_IP` | Public IP address of the server, used by Epic game clients. | EMPTY |
| `MULTI_HOME` | Public IP address to use when hosting multiple servers on the same machine. | EMPTY |
| `CLUSTER_ID` | Unique identifier for the cluster. If set, the server joins a cluster with this ID; all containers in the cluster must use the same ID. | EMPTY |
| `CLUSTER_DIR` | Directory where cluster data is stored. Only used if `CLUSTER_ID` is set. | `/ark-server/cluster` |
| `NO_TRANSFER_FROM_FILTERING` | If `True`, disables filtering of transfers from other servers in the cluster, allowing unrestricted item/creature transfers. | `False` |

**Note - If you are new to CRON, see [crontab guru](https://crontab.guru/) for help with the syntax.**

### Exposed Ports

| Port | Protocol | Description |
| :---: | :---: | --- |
| 7777 | UDP | Main game port |
| 7778 | UDP | Additional game port, always one above the main game port |
| 27015 | UDP | Steam query port |
| 27020 | TCP | RCON port |

These can be changed via the `GAME_PORT`, `QUERY_PORT`, and `RCON_PORT` environment variables. Make sure your `-p`/`ports` mappings always match whatever these are set to, and that they're forwarded on your router if hosting over the internet.

### Volumes

| Volume | Description |
| --- | --- |
| `/ark-server/server` | Server and mod files |
| `/ark-server/logs` | All log files generated by the container |
| `/ark-server/backups` | Automated backups |
| `/ark-server/cluster` | Cluster data, only used if `CLUSTER_ID` is set. Path configurable via `CLUSTER_DIR`. |

### Config Files

Config files are used to adjust settings such as XP/gathering/taming rates and player stats. They live in `/ark-server/server/ShooterGame/Saved/Config/WindowsServer` inside the container, and the primary file you'll edit is `GameUserSettings.ini`.

There are two ways to manage them:
* Environment variables (recommended) — see the [Config Files](https://github.com/Johnny-Knighten/ark-sa-server/wiki/Config-Files#managing-config-files-via-environment-variables) wiki page.
* Manually — set `MANUAL_CONFIG=True` so the container never generates/overwrites your files. See the [Config Files](https://github.com/Johnny-Knighten/ark-sa-server/wiki/Config-Files#managing-the-config-files-manually) wiki page.

Don't mix both approaches unless you understand how each is handled internally.

Even with `MANUAL_CONFIG=True`, if `GameUserSettings.ini` is missing, a minimal one is generated from `SERVER_NAME`, `SERVER_PASSWORD`, `ADMIN_PASSWORD`, `MAX_PLAYERS`, `ENABLE_PVE`, `ENABLE_RCON`, and `RCON_PORT`.

The environment-variable path is handled by [`config_from_env_vars`](config_from_env_vars/README.md), which also documents the `CONFIG_*` variable format in detail.

### Mods

Set `MOD_LIST` to a comma separated list of mod ids, wrapped in quotes (whitespace around commas is fine). Mod authors sometimes list the id in their mod description; otherwise, install the mod locally and check the subdirectory names under `...\ARK Survival Ascended\ShooterGame\Binaries\Win64\ShooterGame\Mods\RANDOM#` — the number before the `_` is the mod id.

## Backups

Backups copy `/ark-server/server/ShooterGame/Saved` into the `/ark-server/backups` volume, named `ark-sa-server-{datetime}`. They're `tar.gz` by default (`ZIP_BACKUPS=True` for zip), and `RETAIN_BACKUPS` controls how many are kept before older ones are pruned.

All backup automation is opt-in and disabled by default:
* `BACKUP_ON_SCHEDULED_RESTART` - before a scheduled restart
* `BACKUP_BEFORE_UPDATE` - before an update
* `BACKUP_ON_STOP` - when the container stops
* `SCHEDULED_BACKUP` - on a schedule (`BACKUP_CRON`)

**If you enable `BACKUP_ON_STOP`, adjust the timeout of your `docker stop`/`docker compose down` command so the backup has enough time to finish — otherwise it can be left corrupt/incomplete. See [Backup On Container Stop - Docker Timeout Considerations](https://github.com/Johnny-Knighten/ark-sa-server/wiki/Backups#backup-on-container-stop---docker-timeout-considerations) for details.**

You can also trigger a backup manually — see [Manual Backup](https://github.com/Johnny-Knighten/ark-sa-server/wiki/Backups#manual-backup) in the wiki.

### Restoring Backups

Extract a backup archive directly into `Saved`:

```bash
sudo tar -xzf /path/to/ark-sa-server-YYYYMMDDHHMMSS.tar.gz -C /ark-server/server/ShooterGame/Saved
# or
unzip /path/to/ark-sa-server-YYYYMMDDHHMMSS.zip -d /ark-server/server/ShooterGame/Saved
```

See [Restoring Backups](https://github.com/Johnny-Knighten/ark-sa-server/wiki/Backups#restoring-backups) in the wiki for more, including how to handle older archives that include leading path components.

## Server Clustering

Set `CLUSTER_ID` to have the server join a cluster — all containers in the cluster must share the same ID. `CLUSTER_DIR` controls where cluster data is stored (default `/ark-server/cluster`).

If all servers run on the same host, point `CLUSTER_DIR` at a shared volume — see [deployment-examples/cluster-example/docker-compose.yaml](deployment-examples/cluster-example/docker-compose.yaml). Across different hosts, `CLUSTER_DIR` needs to be a network share (e.g. NFS/SMB); this hasn't been tested by this project.

Clustering is an advanced feature — take care that mods/configs stay consistent across servers in the cluster. See [Cross-ARK Data Transfer](https://ark.wiki.gg/wiki/Server_configuration#Cross-ARK_Data_Transfer) for more.

## Manual Server Management (arkmanager)

The image ships [`arkmanager`](https://github.com/arkmanager/ark-server-tools) (`ark-server-tools`) pre-installed and on `PATH`, for ad-hoc/manual server management from a shell inside the container:

```bash
$ docker exec -it ark-sa-server bash
$ arkmanager --version
```

It isn't used by any of this image's own scripts (server lifecycle is handled by `supervisord` + the `bin/` scripts) — it's provided purely as an extra tool for anyone who wants it.

## Deployment Examples

See [deployment-examples/](deployment-examples/README.md) in this repository for ready-to-use examples:
* [Docker Compose](deployment-examples/docker-compose/README.md)
* [Docker Run Inside A Systemd Service](deployment-examples/docker-run-with-systemd/README.md)
* [Cluster Example](deployment-examples/cluster-example/docker-compose.yaml)

More options are covered in the [Deployment Examples](https://github.com/Johnny-Knighten/ark-sa-server/wiki/Deployment-Examples) wiki page.

## Tags

Tags track the version of the GitHub release and the execution environment used — not the game/server version or mod versions.

Currently the only execution environment is `wine` (via [GloriousEggroll's wine-ge-custom](https://github.com/GloriousEggroll/wine-ge-custom), based on Valve's Proton experimental wine repo), used to run the Windows game server on Linux. A native Linux environment may be added if/when an official Linux dedicated server is released.

| Tag | Description | Example |
| --- | --- | :---: |
| `latest` | Latest build from `main`, defaults to the `wine` execution environment | `latest` |
| `latest-{execution environment}` | Latest build from `main` for a specific execution environment | `latest-wine` |
| `major.minor.fix` | Semantic versioned release, defaults to the `wine` execution environment | `1.0.0` |
| `major.minor.fix-{execution environment}` | Semantic versioned release for a specific execution environment | `1.0.0-wine` |

Pre-release tags are also built from the `next` branch, for testing only — not recommended for production use.

## Shout Outs

* GloriousEggroll - for [wine-ge-custom](https://github.com/GloriousEggroll/wine-ge-custom), used in this image
* chatdargent - for their [ASA_Linux_Server repo](https://github.com/chatdargent/ASA_Linux_Server), which introduced the wine-ge-custom repo
* lloesche - for [valheim-server-docker](https://github.com/lloesche/valheim-server-docker/tree/main), one of the best containerized game server projects and a model for this one

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for details on how to contribute to this project.
