cat > .env << EOF
# Use .pgpass
DB_HOST=localhost
DB_NAME=$PG_DATABASE
DB_USER=$PG_USERNAME
TABLE_BEATMAPSET=beatmapset_metadata
TABLE_BEATMAP=beatmap_metadata
TABLE_STATS=global_stats
EOF