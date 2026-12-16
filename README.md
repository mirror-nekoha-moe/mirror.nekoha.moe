# mirror.nekoha.moe

Beatmap mirror for osu!, running at https://mirror.nekoha.moe

This repo has everything you need to host it yourself. Each service has its own repo, added here as a submodule.

The API docs are in the [mirror-server](https://github.com/mirror-nekoha-moe/mirror-server) repo. For questions, join the [Discord](https://discord.gg/QNCmZBqwBQ).

## What you need

- Linux server with systemd, nginx and an SSL certificate
- podman and podman-compose (don't run it as root)
- Node.js for building the website
- osu! API v2 client, you can create one in your [account settings](https://osu.ppy.sh/home/account/edit#oauth)
- osu! account for downloading maps, osu!supporter is recommended for higher rate limits
- Lots of storage. Ranked, approved and loved maps are about 600 GB, with graveyard maps we are at over 2 TB. A network drive works too, see [mirror-storage](https://github.com/mirror-nekoha-moe/mirror-storage)

## Setup

```bash
git clone --recurse-submodules https://github.com/mirror-nekoha-moe/mirror.nekoha.moe.git
cd mirror.nekoha.moe
sudo mkdir -p /var/log/nginx-metrics
```

Now you need a browser profile that is logged in to osu!. Put it in `cookie-fetcher/puppeteer_profile`, the [cookie-fetcher](https://github.com/mirror-nekoha-moe/cookie-fetcher) readme shows how it should look.

Then run the setup and answer the questions:

```bash
./setup.sh setup
```

When it's done, check if everything works:

```bash
./setup.sh check
```

### nginx

Change the domain and certificate paths in the configs before you copy them.

```bash
sudo cp nginx/common.conf nginx/blocklist.conf /etc/nginx/conf.d/
sudo cp nginx/proxy.conf nginx/nginx-block-ai-bots.conf /etc/nginx/snippets/
sudo cp nginx/*.nekoha.moe.conf nginx/server-status.conf /etc/nginx/sites-available/
sudo ln -s /etc/nginx/sites-available/{mirror.nekoha.moe,grafana.mirror.nekoha.moe,server-status}.conf /etc/nginx/sites-enabled/
sudo cp nginx/nginx-metrics.logrotate /etc/logrotate.d/nginx-metrics
sudo nginx -t && sudo nginx -s reload
```

Also block port 32020 in your firewall, that's the qBittorrent web UI.

### Website

```bash
cd mirror-website
npm ci
sudo ./deploy.sh prod
```

## First start

The first crawl takes a few weeks, and the downloads even longer. Set `TRACK_ALL_MAPS=false` in `beatmap-fetcher/src/.env.production` if you only want ranked, approved and loved maps.

## Backups

The database is backed up daily to `mirror-storage/backup`, restore it with `mirror-database/import-backup.sh`.