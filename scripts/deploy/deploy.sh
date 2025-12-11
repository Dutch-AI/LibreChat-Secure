#!/bin/bash

# LibreChat Secure - Deployment Script
# Dit script implementeert de volledige LibreChat infrastructuur op Azure

set -e

# Kleuren voor output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Functies
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Controleren of Azure CLI geïnstalleerd is
check_azure_cli() {
    if ! command -v az &> /dev/null; then
        log_error "Azure CLI is niet geïnstalleerd. Installeer het eerst: https://docs.microsoft.com/cli/azure/install-azure-cli"
        exit 1
    fi
    log_info "Azure CLI gevonden"
}

# Controleren of ingelogd op Azure
check_azure_login() {
    if ! az account show &> /dev/null; then
        log_warn "Niet ingelogd op Azure. Probeer in te loggen..."
        az login
    fi
    log_info "Azure login succesvol"
}

# Bicep upgraden
upgrade_bicep() {
    log_info "Bicep CLI upgraden..."
    az bicep upgrade
}

# Parameters bestand controleren
check_parameters() {
    PARAMS_FILE="$PROJECT_ROOT/bicep/main/parameters.json"
    
    if [ ! -f "$PARAMS_FILE" ]; then
        log_error "Parameters bestand niet gevonden: $PARAMS_FILE"
        exit 1
    fi
    
    # Controleren of placeholder waarden nog aanwezig zijn
    if grep -q "YOUR_TENANT_ID_HERE\|YOUR_CLIENT_ID_HERE\|YOUR_CLIENT_SECRET_HERE" "$PARAMS_FILE"; then
        log_error "Parameters bestand bevat nog placeholder waarden. Pas parameters.json aan voordat je deployt."
        exit 1
    fi
    
    log_info "Parameters bestand gecontroleerd"
}

# Container App URL ophalen als deze al bestaat
get_existing_container_app_url() {
    RESOURCE_GROUP="${RESOURCE_GROUP:-librechat-secure-rg}"
    CONTAINER_APP_NAME="${CONTAINER_APP_NAME:-lc-app}"
    
    if az containerapp show --name "$CONTAINER_APP_NAME" --resource-group "$RESOURCE_GROUP" &> /dev/null; then
        EXISTING_URL=$(az containerapp show \
            --name "$CONTAINER_APP_NAME" \
            --resource-group "$RESOURCE_GROUP" \
            --query properties.configuration.ingress.fqdn -o tsv 2>/dev/null)
        
        if [ -n "$EXISTING_URL" ]; then
            log_info "Bestaande Container App gevonden met URL: $EXISTING_URL" >&2
            echo "https://${EXISTING_URL}"
            return 0
        fi
    fi
    
    return 1
}

# Deployment uitvoeren
deploy() {
    log_info "Starten van Azure deployment..."
    
    RESOURCE_GROUP="${RESOURCE_GROUP:-librechat-secure-rg}"
    LOCATION="${LOCATION:-westeurope}"
    DEPLOYMENT_NAME="librechat-secure-$(date +%Y%m%d-%H%M%S)"
    
    # Resource Group aanmaken als deze niet bestaat
    if ! az group show --name "$RESOURCE_GROUP" &> /dev/null; then
        log_info "Resource Group aanmaken: $RESOURCE_GROUP in $LOCATION"
        az group create --name "$RESOURCE_GROUP" --location "$LOCATION"
    else
        log_info "Resource Group bestaat al: $RESOURCE_GROUP"
    fi
    
    # Check of Container App al bestaat en haal URL op
    EXISTING_URL=$(get_existing_container_app_url)
    
    # Bicep deployment uitvoeren
    log_info "Bicep template deployen..."
    if [ -n "$EXISTING_URL" ]; then
        log_info "Gebruik bestaande Container App URL voor DOMAIN_CLIENT en DOMAIN_SERVER: $EXISTING_URL"
        az deployment group create \
            --resource-group "$RESOURCE_GROUP" \
            --template-file "$PROJECT_ROOT/bicep/main/main.bicep" \
            --parameters "@$PROJECT_ROOT/bicep/main/parameters.json" \
            --parameters "domainClient=$EXISTING_URL" "domainServer=$EXISTING_URL" \
            --name "$DEPLOYMENT_NAME"
    else
        log_info "Nieuwe deployment - DOMAIN_CLIENT en DOMAIN_SERVER worden later ingesteld"
        az deployment group create \
            --resource-group "$RESOURCE_GROUP" \
            --template-file "$PROJECT_ROOT/bicep/main/main.bicep" \
            --parameters "@$PROJECT_ROOT/bicep/main/parameters.json" \
            --name "$DEPLOYMENT_NAME"
    fi
    
    log_info "Deployment voltooid!"
    
    # Outputs ophalen
    log_info "Deployment outputs:"
    az deployment group show \
        --resource-group "$RESOURCE_GROUP" \
        --name "$DEPLOYMENT_NAME" \
        --query properties.outputs \
        --output table
    
    # Als dit een nieuwe deployment was, stel DOMAIN_CLIENT en DOMAIN_SERVER in
    if [ -z "$EXISTING_URL" ]; then
        CONTAINER_APP_URL=$(az deployment group show \
            --resource-group "$RESOURCE_GROUP" \
            --name "$DEPLOYMENT_NAME" \
            --query properties.outputs.containerAppUrl.value -o tsv)
        
        CONTAINER_APP_NAME=$(az deployment group show \
            --resource-group "$RESOURCE_GROUP" \
            --name "$DEPLOYMENT_NAME" \
            --query properties.outputs.containerAppName.value -o tsv)
        
        if [ -n "$CONTAINER_APP_URL" ] && [ -n "$CONTAINER_APP_NAME" ]; then
            log_info "Nieuwe Container App URL: $CONTAINER_APP_URL"
            log_info "DOMAIN_CLIENT en DOMAIN_SERVER instellen..."
            
            # Wacht even tot de Container App volledig is gedeployed
            sleep 10
            
            az containerapp update \
                --name "$CONTAINER_APP_NAME" \
                --resource-group "$RESOURCE_GROUP" \
                --set-env-vars "DOMAIN_CLIENT=https://${CONTAINER_APP_URL}" "DOMAIN_SERVER=https://${CONTAINER_APP_URL}" \
                --output none
            
            log_info "DOMAIN_CLIENT en DOMAIN_SERVER succesvol ingesteld op: https://${CONTAINER_APP_URL}"
        else
            log_warn "Kon Container App URL niet ophalen. Stel DOMAIN_CLIENT en DOMAIN_SERVER handmatig in."
        fi
    fi
}

# Hoofdscript
main() {
    log_info "=== LibreChat Secure Deployment ==="
    
    check_azure_cli
    check_azure_login
    upgrade_bicep
    check_parameters
    deploy
    
    log_info "=== Deployment Succesvol Voltooid ==="
}

# Script uitvoeren
main "$@"


