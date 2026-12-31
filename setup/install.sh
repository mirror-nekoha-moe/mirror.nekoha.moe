ask() {
    local question=$1
    local default=$2
    local answer
    if [ -n "$default" ]; then
        read -p "$question [$default]: " answer
    else
        read -p "$question: " answer
    fi
    if [ -z "$answer" ]; then
        answer=$default
    fi
    echo "$answer"
}

ask_required() {
    local question=$1
    local default=$2
    local answer=""
    while [ -z "$answer" ]; do
        answer=$(ask "$question" "$default")
    done
    echo "$answer"
}

generate_password() {
    tr -dc 'A-Za-z0-9' < /dev/urandom | head -c 32
}

echo -e "${BLUE}Mirror Setup${NC}"
echo ""

source "$SETUP_DIR/requirements.sh"
if [ $FAILED -gt 0 ]; then
    exit 1
fi

EXISTING_ENVS=""
for file in "${ENV_FILES[@]}"; do
    if [ -f "$file" ]; then
        EXISTING_ENVS="$EXISTING_ENVS $file"
    fi
done

WRITE_ENVS=true
if [ -n "$EXISTING_ENVS" ]; then
    echo ""
    echo -e "${YELLOW}These env files already exist:${NC}"
    for file in $EXISTING_ENVS; do
        echo "$file"
    done
    OVERWRITE=$(ask "Overwrite all env files? (y/n)" "n")
    if [ "$OVERWRITE" != "y" ]; then
        WRITE_ENVS=false
    fi
fi

DATABASE_ENV=mirror-database/.env
CORE_ENV=mirror-core/src/.env.production
SERVER_ENV=mirror-server/src/.env
MONITORING_ENV=monitoring/.env
TORRENTS_ENV=torrents/.env
WEBSITE_ENV=mirror-website/.env

if [ "$WRITE_ENVS" = true ]; then
    echo ""
    echo -e "${BLUE}General${NC}"
    DOMAIN=$(ask "Domain" "$(env_value $SERVER_ENV DOMAIN mirror.nekoha.moe)")
    ADMIN_OSU_UID=$(ask "Your osu! user id, gets admin" "$(env_value $SERVER_ENV ADMIN_OSU_UID)")

    echo ""
    echo -e "${BLUE}osu! API${NC}"
    OSU_API_CLIENT_ID=$(ask_required "API v2 client id" "$(env_value $SERVER_ENV OSU_API_CLIENT_ID)")
    OSU_API_CLIENT_SECRET=$(ask_required "API v2 client secret" "$(env_value $SERVER_ENV OSU_API_CLIENT_SECRET)")
    OSU_USERNAME=$(ask_required "osu! username for downloads" "$(env_value $CORE_ENV OSU_USERNAME)")
    OSU_PASSWORD_MD5=$(ask_required "md5 of the osu! password" "$(env_value $CORE_ENV OSU_PASSWORD_MD5)")

    echo ""
    echo -e "${BLUE}Database${NC}"
    PG_USERNAME=$(ask "Postgres user" "$(env_value $DATABASE_ENV PG_USERNAME root)")
    PG_DATABASE=$(ask "Postgres database" "$(env_value $DATABASE_ENV PG_DATABASE mirror)")
    PG_PASSWORD=$(ask "Postgres password, empty to generate" "$(env_value $DATABASE_ENV PG_PASSWORD)")
    if [ -z "$PG_PASSWORD" ]; then
        PG_PASSWORD=$(generate_password)
    fi

    echo ""
    echo -e "${BLUE}Mirror core${NC}"
    TRACK_ALL_MAPS=$(ask "Track graveyard and pending maps (true/false)" "$(env_value $CORE_ENV TRACK_ALL_MAPS true)")
    GRAVEYARD_DAILY_LIMIT=$(ask "Graveyard daily limit" "$(env_value $CORE_ENV GRAVEYARD_DAILY_LIMIT 400)")
    DEBUG_LOGGING=$(ask "Debug logging (true/false)" "$(env_value $CORE_ENV DEBUG_LOGGING false)")

    echo ""
    echo -e "${BLUE}Discord webhooks (empty to skip)${NC}"
    MIRROR_LOG_WEBHOOK=$(ask "Log webhook" "$(env_value $CORE_ENV MIRROR_LOG_WEBHOOK)")
    MIRROR_LOG_MAPSET=$(ask "Mapset webhook" "$(env_value $CORE_ENV MIRROR_LOG_MAPSET)")
    MIRROR_LOG_STATUS=$(ask "Status webhook" "$(env_value $CORE_ENV MIRROR_LOG_STATUS)")
    MIRROR_LOG_DOWNLOAD=$(ask "Download webhook" "$(env_value $CORE_ENV MIRROR_LOG_DOWNLOAD)")
    MIRROR_LOG_UPLOAD=$(ask "Upload webhook" "$(env_value $CORE_ENV MIRROR_LOG_UPLOAD)")
    MIRROR_LOG_ALERT=$(ask "Alert webhook" "$(env_value $CORE_ENV MIRROR_LOG_ALERT)")

    echo ""
    echo -e "${BLUE}Grafana${NC}"
    GF_ADMIN_USER=$(ask "Grafana admin user" "$(env_value $MONITORING_ENV GF_SECURITY_ADMIN_USER admin)")
    GF_ADMIN_PASSWORD=$(ask "Grafana admin password, empty to generate" "$(env_value $MONITORING_ENV GF_SECURITY_ADMIN_PASSWORD)")
    if [ -z "$GF_ADMIN_PASSWORD" ]; then
        GF_ADMIN_PASSWORD=$(generate_password)
    fi
    GRAFANA_PG_USER=$(ask "Grafana read only Postgres user" "$(env_value $MONITORING_ENV GRAFANA_PG_USER grafana_reader)")
    GRAFANA_PG_PASSWORD=$(env_value $MONITORING_ENV GRAFANA_PG_PASSWORD)
    if [ -z "$GRAFANA_PG_PASSWORD" ]; then
        GRAFANA_PG_PASSWORD=$(generate_password)
    fi

    echo ""
    echo -e "${BLUE}qBittorrent${NC}"
    QBIT_PORT=$(ask "Web UI port" "$(env_value $TORRENTS_ENV QBIT_PORT 32020)")
    QBIT_USERNAME=$(ask "Web UI user" "$(env_value $TORRENTS_ENV QBIT_USERNAME admin)")
    QBIT_PASSWORD=$(ask "Web UI password, empty to generate" "$(env_value $TORRENTS_ENV QBIT_PASSWORD)")
    if [ -z "$QBIT_PASSWORD" ]; then
        QBIT_PASSWORD=$(generate_password)
    fi

    echo ""
    echo -e "${BLUE}Website deploy (empty to skip)${NC}"
    CF_ZONE_ID=$(ask "Cloudflare zone id" "$(env_value $WEBSITE_ENV CF_ZONE_ID)")
    CF_API_TOKEN=$(ask "Cloudflare API token" "$(env_value $WEBSITE_ENV CF_API_TOKEN)")
fi

echo ""
echo -e "${BLUE}Overview${NC}"
echo ""

if [ "$WRITE_ENVS" = true ]; then
    echo "Domain: $DOMAIN"
    echo "Admin osu! user id: $ADMIN_OSU_UID"
    echo "osu! API v2 client: $OSU_API_CLIENT_ID"
    echo "osu! API v2 secret: $OSU_API_CLIENT_SECRET"
    echo "Postgres: $PG_USERNAME / $PG_PASSWORD @ $PG_DATABASE"
    echo "Track all maps: $TRACK_ALL_MAPS (limit $GRAVEYARD_DAILY_LIMIT/day)"
    echo "Debug logging: $DEBUG_LOGGING"
    echo "Log webhook: $MIRROR_LOG_WEBHOOK"
    echo "Mapset webhook: $MIRROR_LOG_MAPSET"
    echo "Status webhook: $MIRROR_LOG_STATUS"
    echo "Download webhook: $MIRROR_LOG_DOWNLOAD"
    echo "Upload webhook: $MIRROR_LOG_UPLOAD"
    echo "Alert webhook: $MIRROR_LOG_ALERT"
    echo "Grafana admin: $GF_ADMIN_USER / $GF_ADMIN_PASSWORD"
    echo "Grafana Postgres user: $GRAFANA_PG_USER / $GRAFANA_PG_PASSWORD"
    echo "qBittorrent: $QBIT_USERNAME / $QBIT_PASSWORD on port $QBIT_PORT"
    echo "Cloudflare zone: $CF_ZONE_ID"
    echo "Cloudflare token: $CF_API_TOKEN"
    echo ""
    if [ -d mirror-database/postgres_data ]; then
        echo -e "${YELLOW}mirror-database/postgres_data already exists${NC}"
        echo -e "${YELLOW}Postgres keeps its old password, the new one only works on a fresh database${NC}"
        echo ""
    fi
fi

echo "This will:"
if [ "$WRITE_ENVS" = true ]; then
    for file in "${ENV_FILES[@]}"; do
        echo "- write $file"
    done
else
    echo "- keep the existing env files"
fi
echo "- create the storage, log and data folders"
echo "- enable user lingering for $USER"
echo "- enable the podman socket and podman-restart service"
echo "- create the mirror-network network and osu-cookies volume"
echo "- build and start all services with podman-compose"
if [ "$WRITE_ENVS" = true ]; then
    echo "- create the read only Grafana user in Postgres"
fi
echo ""

CONFIRM=$(ask "Continue? (y/n)" "n")
if [ "$CONFIRM" != "y" ]; then
    echo "Aborted"
    exit 1
fi

if [ "$WRITE_ENVS" = true ]; then
    echo ""
    echo -e "${BLUE}Writing env files${NC}"
    for script in "$SETUP_DIR"/env-*.sh; do
        source "$script"
    done
    echo "Env files written"
fi

echo ""
echo -e "${BLUE}Creating folders${NC}"
for folder in "${FOLDERS[@]}"; do
    mkdir -p "$folder"
done
echo "Folders created"

echo ""
echo -e "${BLUE}Enabling user lingering${NC}"
loginctl enable-linger $USER
echo "User lingering enabled"

echo ""
echo -e "${BLUE}Enabling podman socket and auto-start service${NC}"
systemctl --user enable --now podman.socket
systemctl --user enable --now podman-restart.service
echo "Services enabled"

echo ""
echo -e "${BLUE}Creating network${NC}"
if podman network exists $NETWORK; then
    echo "Network '$NETWORK' exists"
else
    podman network create $NETWORK
    echo "Network created"
fi

echo ""
echo -e "${BLUE}Creating volumes${NC}"
for volume in "${VOLUMES[@]}"; do
    if podman volume exists $volume; then
        echo "Volume '$volume' exists"
    else
        podman volume create $volume
        echo "Volume '$volume' created"
    fi
done

echo ""
echo -e "${BLUE}Building and starting services${NC}"
podman-compose up -d --build

if [ "$WRITE_ENVS" = true ]; then
    echo ""
    echo -e "${BLUE}Creating Grafana read only user${NC}"
    until podman exec mirror-postgres pg_isready -U "$PG_USERNAME"; do
        sleep 2
    done
    ROLE_QUERY="SELECT 1 FROM pg_roles WHERE rolname = '$GRAFANA_PG_USER'"
    ROLE_EXISTS=$(podman exec mirror-postgres psql -U "$PG_USERNAME" -d "$PG_DATABASE" -Atc "$ROLE_QUERY")
    if [ "$ROLE_EXISTS" = "1" ]; then
        echo "Grafana user exists"
    elif (cd monitoring && ./grafana-reader.sh); then
        echo "Grafana user created"
    else
        echo -e "${YELLOW}Could not create the Grafana user, run monitoring/grafana-reader.sh later${NC}"
    fi
fi

echo ""
echo -e "${GREEN}Setup Complete${NC}"
echo ""
echo "Services will auto-start on boot and auto-restart on failure."
if [ "$WRITE_ENVS" = true ]; then
    echo ""
    echo "Set the qBittorrent Web UI login to $QBIT_USERNAME / $QBIT_PASSWORD"
    echo "The first temporary password is in: podman logs qbittorrent"
fi
echo ""