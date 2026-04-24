#!/usr/bin/env bash

set -euo pipefail

BASE_URL="https://hostname/api"
API_KEY="key"
FEED_DIR="$(dirname "$(realpath "$0")")/feed"
IP_FILE="$FEED_DIR/fireguard-ips.txt"
DOMAIN_FILE="$FEED_DIR/fireguard-domains.txt"
BATCH=500

mkdir -p "$FEED_DIR"

fetch_all() {
    local endpoint="$1"
    local field="$2"
    local offset=0
    local total=1

    while [ "$offset" -lt "$total" ]; do
        local response
        response=$(curl -sf \
            -H "X-API-Key: $API_KEY" \
            "$BASE_URL/$endpoint?limit=$BATCH&offset=$offset")

        total=$(printf '%s' "$response" | jq -r '.total // (.data | length)')
        printf '%s' "$response" | jq -r ".data[].${field}"

        offset=$(( offset + BATCH ))
    done
}

TMP_IP=$(mktemp "$FEED_DIR/.fireguard-ips.XXXXXX")
TMP_DOMAIN=$(mktemp "$FEED_DIR/.fireguard-domains.XXXXXX")
trap 'rm -f "$TMP_IP" "$TMP_DOMAIN"' EXIT

echo "Fetching IPs..."
fetch_all "ips" "ip" > "$TMP_IP"
mv "$TMP_IP" "$IP_FILE"
echo "  Saved $(wc -l < "$IP_FILE") IPs to $IP_FILE"

echo "Fetching domains..."
fetch_all "domains" "domain" > "$TMP_DOMAIN"
mv "$TMP_DOMAIN" "$DOMAIN_FILE"
echo "  Saved $(wc -l < "$DOMAIN_FILE") domains to $DOMAIN_FILE"
