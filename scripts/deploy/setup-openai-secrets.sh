#!/bin/bash

# Azure OpenAI Secrets Setup Script
# Dit script haalt de API key op van Azure OpenAI en slaat deze op in Key Vault
# Wordt automatisch aangeroepen na deployment als deployAzureOpenAI = true

set -e

# Kleuren voor output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Parameters
RESOURCE_GROUP="${RESOURCE_GROUP:-librechat-secure-rg}"
OPENAI_ACCOUNT_NAME="${1}"
KEY_VAULT_NAME="${2}"

if [ -z "$OPENAI_ACCOUNT_NAME" ] || [ -z "$KEY_VAULT_NAME" ]; then
    log_error "Usage: $0 <openai-account-name> <key-vault-name>"
    exit 1
fi

log_info "=== Azure OpenAI Secrets Setup ==="
log_info "OpenAI Account: $OPENAI_ACCOUNT_NAME"
log_info "Key Vault: $KEY_VAULT_NAME"

# Controleren of OpenAI account bestaat
if ! az cognitiveservices account show \
    --name "$OPENAI_ACCOUNT_NAME" \
    --resource-group "$RESOURCE_GROUP" &> /dev/null; then
    log_error "OpenAI account niet gevonden: $OPENAI_ACCOUNT_NAME"
    exit 1
fi

# API Key ophalen
log_info "API Key ophalen van OpenAI account..."
API_KEY=$(az cognitiveservices account keys list \
    --name "$OPENAI_ACCOUNT_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --query key1 -o tsv)

if [ -z "$API_KEY" ]; then
    log_error "Kon API key niet ophalen"
    exit 1
fi

# API Key opslaan in Key Vault
log_info "API Key opslaan in Key Vault..."
az keyvault secret set \
    --vault-name "$KEY_VAULT_NAME" \
    --name "AzureOpenAI-API-Key" \
    --value "$API_KEY" \
    --output none

log_info "✅ API Key succesvol opgeslagen in Key Vault"

# Endpoint ophalen en opslaan
log_info "Endpoint ophalen..."
ENDPOINT=$(az cognitiveservices account show \
    --name "$OPENAI_ACCOUNT_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --query properties.endpoint -o tsv)

if [ -n "$ENDPOINT" ]; then
    log_info "Endpoint opslaan in Key Vault..."
    az keyvault secret set \
        --vault-name "$KEY_VAULT_NAME" \
        --name "AzureOpenAI-Endpoint" \
        --value "$ENDPOINT" \
        --output none
    
    log_info "✅ Endpoint succesvol opgeslagen in Key Vault"
fi

log_info "=== Setup Voltooid ==="
log_info "De LibreChat container heeft nu toegang tot Azure OpenAI credentials via Key Vault"


