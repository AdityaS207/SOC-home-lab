#!/usr/bin/env bash
set -uo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WAZUH_DIR="$ROOT_DIR/wazuh-docker/single-node"
AGENT_DIR="$ROOT_DIR/wazuh-agent"
ATTACKER_DIR="$ROOT_DIR/attacker"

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

failed=false

echo "Stopping the attacker container..."
if ! docker compose -f "$ATTACKER_DIR/docker-compose.yml" down; then
    echo "Error: failed to stop the attacker stack." >&2
    failed=true
fi

echo "Stopping the Wazuh agent..."
if ! docker compose -f "$AGENT_DIR/docker-compose.yml" down; then
    echo "Error: failed to stop the Wazuh agent stack." >&2
    failed=true
fi

echo "Stopping Wazuh manager, indexer, and dashboard..."
if ! docker compose -f "$WAZUH_DIR/docker-compose.yml" down; then
    echo "Error: failed to stop the Wazuh stack." >&2
    failed=true
fi

if [[ "$failed" == true ]]; then
    echo "One or more stacks could not be stopped; check the errors above." >&2
    exit 1
fi

echo "SOC lab is down. Persistent Docker volumes were kept."