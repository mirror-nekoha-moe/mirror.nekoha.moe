#!/bin/bash
set -e

cd "$(dirname "$0")"
SETUP_DIR=setup

source "$SETUP_DIR/utils.sh"

if [ "$1" = "setup" ]; then
    source "$SETUP_DIR/install.sh"
elif [ "$1" = "check" ]; then
    source "$SETUP_DIR/check.sh"
else
    echo "usage: $0 <setup|check>"
    exit 1
fi