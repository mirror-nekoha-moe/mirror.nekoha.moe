#!/bin/bash

cd "$(dirname "$0")" || exit 1

FILE="nginx-block-ai-bots.conf"

curl -sSf "https://raw.githubusercontent.com/ai-robots-txt/ai.robots.txt/main/$FILE" -o "$FILE" || exit 1
sudo cp "$FILE" /etc/nginx/snippets/
sudo nginx -t && sudo nginx -s reload