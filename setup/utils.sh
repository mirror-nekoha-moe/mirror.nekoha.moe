GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

ENV_FILES=(
    .env
    mirror-database/.env
    beatmap-fetcher/src/.env.production
    mirror-server/src/.env
    monitoring/.env
    torrents/.env
    mirror-website/.env
)

FOLDERS=(
    logs
    mirror-database/postgres_data
    mirror-storage/storage
    mirror-storage/archive
    mirror-storage/media-cache
    mirror-storage/backup
    cookie-fetcher/puppeteer_profile
    torrents/config
)

NETWORK=mirror-network

VOLUMES=(
    osu-cookies
    portainer_data
)

env_value() {
    local file=$1
    local key=$2
    local fallback=$3
    local value=""
    if [ -f "$file" ]; then
        value=$(grep "^$key=" "$file" | cut -d= -f2- | tr -d '"')
    fi
    if [ -z "$value" ]; then
        value=$fallback
    fi
    echo "$value"
}

FAILED=0
WARNINGS=0

pass() {
    echo -e "${GREEN}ok${NC} $1"
}

warn() {
    echo -e "${YELLOW}warn${NC} $1"
    WARNINGS=$((WARNINGS + 1))
}

fail() {
    echo -e "${RED}fail${NC} $1"
    FAILED=$((FAILED + 1))
}