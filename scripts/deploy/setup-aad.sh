#!/bin/bash

# Azure AD App Registration Setup Script
# Dit script helpt bij het aanmaken van een Azure AD App Registration voor LibreChat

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

# Controleren of Azure CLI beschikbaar is
if ! command -v az &> /dev/null; then
    log_error "Azure CLI is niet geïnstalleerd"
    exit 1
fi

# Controleren of ingelogd
if ! az account show &> /dev/null; then
    log_warn "Log in op Azure..."
    az login
fi

# Tenant ID ophalen
TENANT_ID=$(az account show --query tenantId -o tsv)
log_info "Tenant ID: $TENANT_ID"

# App naam
APP_NAME="${APP_NAME:-LibreChat Secure}"

# App Registration aanmaken
log_info "Azure AD App Registration aanmaken: $APP_NAME"
APP_ID=$(az ad app create \
    --display-name "$APP_NAME" \
    --sign-in-audience "AzureADMyOrg" \
    --query appId -o tsv)

log_info "App ID: $APP_ID"

# Redirect URI (wordt later ingesteld na deployment)
log_warn "Vergeet niet om de redirect URI in te stellen na deployment:"
log_warn "  https://your-app.azurecontainerapps.io/api/auth/oauth/callback"

# Client Secret aanmaken
log_info "Client Secret aanmaken..."
SECRET_NAME="LibreChat-Secret"
SECRET_VALUE=$(az ad app credential reset \
    --id "$APP_ID" \
    --append \
    --display-name "$SECRET_NAME" \
    --query password -o tsv)

log_info "Client Secret aangemaakt: $SECRET_NAME"
log_warn "BELANGRIJK: Sla dit secret op in een veilige locatie!"
log_warn "Secret Value: $SECRET_VALUE"

# API Permissions instellen (optioneel)
log_info "API Permissions instellen..."
az ad app permission add \
    --id "$APP_ID" \
    --api 00000003-0000-0000-c000-000000000000 \
    --api-permissions 64a61d2a-e041-4ddc-8a98-4c9e8cc5b984=Scope \
    --api-permissions 14dad69e-099b-42c9-810b-d002981feec1=Scope

# Admin consent geven
read -p "Wil je admin consent geven voor de API permissions? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    az ad app permission admin-consent --id "$APP_ID"
    log_info "Admin consent gegeven"
fi

# Output
echo ""
log_info "=== Azure AD App Registration Setup Voltooid ==="
echo ""
log_info "Vul deze waarden in bij de deployment:"
echo "  Tenant ID: $TENANT_ID"
echo "  Client ID: $APP_ID"
echo "  Client Secret: $SECRET_VALUE"
echo ""
log_warn "Na de deployment, voeg de redirect URI toe:"
echo "  az ad app update --id $APP_ID --web-redirect-uris 'https://YOUR_APP_URL/api/auth/oauth/callback'"


