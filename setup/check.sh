echo -e "${BLUE}Mirror Check${NC}"
echo ""

source "$SETUP_DIR/requirements.sh"

echo ""
echo -e "${BLUE}Env files${NC}"
for file in "${ENV_FILES[@]}"; do
    if [ ! -f "$file" ]; then
        fail "$file missing"
        continue
    fi
    key_count=$(grep -c '^[A-Z_0-9]*=' "$file" || true)
    empty_keys=$(grep -E '^[A-Z_0-9]+=("")?$' "$file" | cut -d= -f1 | paste -sd ' ')
    if [ -n "$empty_keys" ]; then
        warn "$file has $key_count keys, empty: $empty_keys"
    else
        pass "$file has $key_count keys"
    fi
done

echo ""
echo -e "${BLUE}Folders${NC}"
for folder in "${FOLDERS[@]}"; do
    if [ -d "$folder" ]; then
        pass "$folder"
    else
        fail "$folder missing"
    fi
done

echo ""
echo -e "${BLUE}Systemd${NC}"
linger=$(loginctl show-user "$USER" -p Linger --value 2>&1 || true)
if [ "$linger" = "yes" ]; then
    pass "lingering enabled for $USER"
else
    fail "lingering not enabled for $USER, containers stop on logout"
fi

socket_enabled=$(systemctl --user is-enabled podman.socket 2>&1 || true)
socket_active=$(systemctl --user is-active podman.socket 2>&1 || true)
if [ "$socket_enabled" = "enabled" ] && [ "$socket_active" = "active" ]; then
    pass "podman.socket enabled and active"
else
    fail "podman.socket is $socket_enabled and $socket_active"
fi

restart_enabled=$(systemctl --user is-enabled podman-restart.service 2>&1 || true)
if [ "$restart_enabled" = "enabled" ]; then
    pass "podman-restart.service enabled"
else
    fail "podman-restart.service is $restart_enabled, containers wont start on boot"
fi

echo ""
echo -e "${BLUE}Network and volumes${NC}"
if podman network exists $NETWORK; then
    pass "network $NETWORK"
else
    fail "network $NETWORK missing"
fi
for volume in "${VOLUMES[@]}"; do
    if podman volume exists $volume; then
        pass "volume $volume"
    else
        fail "volume $volume missing"
    fi
done

echo ""
echo -e "${BLUE}Containers${NC}"
CONTAINERS=$(grep 'container_name:' podman-compose.yml | awk '{print $2}')
for container in $CONTAINERS; do
    if ! state=$(podman inspect "$container" --format '{{.State.Status}}'); then
        fail "$container not created"
        continue
    fi
    health=$(podman inspect "$container" --format '{{if .State.Health}}{{.State.Health.Status}}{{end}}')
    started=$(podman inspect "$container" --format '{{.State.StartedAt}}' | cut -d. -f1)
    if [ "$state" != "running" ]; then
        fail "$container is $state"
    elif [ -n "$health" ] && [ "$health" != "healthy" ]; then
        warn "$container running but $health"
    else
        detail="running since $started"
        if [ -n "$health" ]; then
            detail="$detail, $health"
        fi
        pass "$container $detail"
    fi
done

echo ""
echo -e "${BLUE}Database${NC}"
PG_USERNAME=$(env_value mirror-database/.env PG_USERNAME root)
PG_DATABASE=$(env_value mirror-database/.env PG_DATABASE mirror)
GRAFANA_PG_USER=$(env_value monitoring/.env GRAFANA_PG_USER grafana_reader)
if podman exec mirror-postgres pg_isready -U "$PG_USERNAME"; then
    pass "postgres accepting connections"
    ROLE_QUERY="SELECT 1 FROM pg_roles WHERE rolname = '$GRAFANA_PG_USER'"
    ROLE_EXISTS=$(podman exec mirror-postgres psql -U "$PG_USERNAME" -d "$PG_DATABASE" -Atc "$ROLE_QUERY" || true)
    if [ "$ROLE_EXISTS" = "1" ]; then
        pass "grafana user $GRAFANA_PG_USER exists"
    else
        fail "grafana user $GRAFANA_PG_USER missing, run monitoring/grafana-reader.sh"
    fi
else
    fail "postgres not reachable"
fi

echo ""
if [ $FAILED -gt 0 ]; then
    echo -e "${RED}$FAILED failed, $WARNINGS warnings${NC}"
    exit 1
fi
if [ $WARNINGS -gt 0 ]; then
    echo -e "${YELLOW}All checks passed, $WARNINGS warnings${NC}"
else
    echo -e "${GREEN}All checks passed${NC}"
fi