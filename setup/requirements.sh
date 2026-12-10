echo -e "${BLUE}User${NC}"
if [ "$USER" == "root" ]; then
    fail "Don't run as root"
else
    pass "running as $USER"
fi

echo ""
echo -e "${BLUE}Dependencies${NC}"
DEPENDENCIES=(
    podman
    podman-compose
)
for dependency in "${DEPENDENCIES[@]}"; do
    if dependency_path=$(which "$dependency"); then
        version=$("$dependency" --version 2>&1 | tail -1)
        pass "$version ($dependency_path)"
    else
        fail "$dependency not installed"
    fi
done