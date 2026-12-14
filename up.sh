#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WAZUH_DIR="$ROOT_DIR/wazuh-docker/single-node"
AGENT_DIR="$ROOT_DIR/wazuh-agent"
ATTACKER_DIR="$ROOT_DIR/attacker"
CERT_DIR="$WAZUH_DIR/config/wazuh_indexer_ssl_certs"

if ! command -v docker >/dev/null 2>&1; then
    echo "Error: Docker is required but was not found in PATH." >&2
    exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
    echo "Error: Docker Compose v2 is required (docker compose)." >&2
    exit 1
fi

if ! docker info >/dev/null 2>&1; then
    echo "Error: the Docker daemon is not running or is inaccessible." >&2
    exit 1
fi

if [[ -r /proc/sys/vm/max_map_count ]] &&
   (( $(< /proc/sys/vm/max_map_count) < 262144 )); then
    echo "Error: vm.max_map_count must be at least 262144 for Wazuh Indexer." >&2
    echo "Run: sudo sysctl -w vm.max_map_count=262144" >&2
    exit 1
fi

required_certs=(
    root-ca.pem
    root-ca-manager.pem
    wazuh.manager.pem
    wazuh.manager-key.pem
    wazuh.indexer.pem
    wazuh.indexer-key.pem
    wazuh.dashboard.pem
    wazuh.dashboard-key.pem
    admin.pem
    admin-key.pem
)
certs_missing=false
for cert in "${required_certs[@]}"; do
    if [[ ! -s "$CERT_DIR/$cert" ]]; then
        certs_missing=true
        break
    fi
done

if [[ "$certs_missing" == true ]]; then
    echo "Generating Wazuh certificates..."
    docker compose -f "$WAZUH_DIR/generate-indexer-certs.yml" run --rm generator
fi

echo "Starting Wazuh manager, indexer, and dashboard..."
docker compose -f "$WAZUH_DIR/docker-compose.yml" up -d --build

echo "Waiting for the Wazuh manager agent-auth port..."
manager_ready=false
for _ in {1..90}; do
    if docker compose -f "$WAZUH_DIR/docker-compose.yml" \
        exec -T wazuh.manager bash -c 'echo > /dev/tcp/127.0.0.1/1515' \
        >/dev/null 2>&1; then
        manager_ready=true
        break
    fi
    sleep 2
done

if [[ "$manager_ready" != true ]]; then
    echo "Error: Wazuh manager did not become ready within 3 minutes." >&2
    docker compose -f "$WAZUH_DIR/docker-compose.yml" logs --tail=80 wazuh.manager >&2 || true
    exit 1
fi

echo "Starting the Wazuh agent..."
docker compose -f "$AGENT_DIR/docker-compose.yml" up -d --build

echo "Waiting for the Wazuh agent container..."
agent_running=false
for _ in {1..30}; do
    if [[ -n "$(docker compose -f "$AGENT_DIR/docker-compose.yml" ps --status running -q server)" ]]; then
        agent_running=true
        break
    fi
    sleep 2
done

if [[ "$agent_running" != true ]]; then
    echo "Error: Wazuh agent container did not stay running." >&2
    docker compose -f "$AGENT_DIR/docker-compose.yml" logs --tail=80 server >&2 || true
    exit 1
fi

echo "Starting the attacker container..."
docker compose -f "$ATTACKER_DIR/docker-compose.yml" up -d --build

echo "SOC lab is up."