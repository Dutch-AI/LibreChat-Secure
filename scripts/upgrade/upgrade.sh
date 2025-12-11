#!/bin/bash

# LibreChat Secure - Upgrade Script
# Dit script upgrade de LibreChat container naar een nieuwe versie

set -e

# Kleuren voor output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Controleren of Azure CLI beschikbaar is
if ! command -v az &> /dev/null; then
    log_error "Azure CLI is niet geïnstalleerd"
    exit 1
fi

# Parameters
RESOURCE_GROUP="${RESOURCE_GROUP:-librechat-secure-rg}"
CONTAINER_APP_NAME="${CONTAINER_APP_NAME:-lc-app}"
NEW_VERSION="${1:-latest}"

if [ -z "$1" ]; then
    log_warn "Geen versie opgegeven, gebruik 'latest' als standaard"
    log_info "Gebruik: ./upgrade.sh <version> (bijv. ./upgrade.sh v0.6.0)"
fi

log_info "=== LibreChat Upgrade ==="
log_info "Resource Group: $RESOURCE_GROUP"
log_info "Container App: $CONTAINER_APP_NAME"
log_info "Nieuwe versie: $NEW_VERSION"

# Controleren of container app bestaat
if ! az containerapp show --name "$CONTAINER_APP_NAME" --resource-group "$RESOURCE_GROUP" &> /dev/null; then
    log_error "Container App niet gevonden: $CONTAINER_APP_NAME"
    exit 1
fi

# Huidige versie ophalen
CURRENT_VERSION=$(az containerapp show \
    --name "$CONTAINER_APP_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --query "properties.template.containers[0].image" -o tsv | cut -d: -f2)

log_info "Huidige versie: $CURRENT_VERSION"

# Bevestiging vragen
read -p "Weet je zeker dat je wilt upgraden naar $NEW_VERSION? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    log_info "Upgrade geannuleerd"
    exit 0
fi

# Upgrade uitvoeren
log_info "Container image updaten..."
az containerapp update \
    --name "$CONTAINER_APP_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --image "ghcr.io/danny-avila/librechat:$NEW_VERSION"

log_info "=== Upgrade Voltooid ==="
log_info "Nieuwe versie: $NEW_VERSION"
log_info "De container app wordt automatisch herstart met de nieuwe versie"

# Status controleren
sleep 5
log_info "Container status:"
az containerapp show \
    --name "$CONTAINER_APP_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --query "{name:name,status:properties.runningStatus,replicas:properties.template.scale}" \
    --output table


