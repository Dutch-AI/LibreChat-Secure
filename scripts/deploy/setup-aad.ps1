# Azure AD App Registration Setup Script (PowerShell)
# Dit script helpt bij het aanmaken van een Azure AD App Registration voor LibreChat

$ErrorActionPreference = "Stop"

function Write-Info {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Green
}

function Write-Warn {
    param([string]$Message)
    Write-Host "[WARN] $Message" -ForegroundColor Yellow
}

function Write-Error {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

# Controleren of Azure CLI beschikbaar is
if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
    Write-Error "Azure CLI is niet geïnstalleerd"
    exit 1
}

# Controleren of ingelogd
$account = az account show 2>$null
if (-not $account) {
    Write-Warn "Log in op Azure..."
    az login
}

# Tenant ID ophalen
$TenantId = az account show --query tenantId -o tsv
Write-Info "Tenant ID: $TenantId"

# App naam
$AppName = if ($env:APP_NAME) { $env:APP_NAME } else { "LibreChat Secure" }

# App Registration aanmaken
Write-Info "Azure AD App Registration aanmaken: $AppName"
$AppId = az ad app create `
    --display-name $AppName `
    --sign-in-audience "AzureADMyOrg" `
    --query appId -o tsv

Write-Info "App ID: $AppId"

# Redirect URI (wordt later ingesteld na deployment)
Write-Warn "Vergeet niet om de redirect URI in te stellen na deployment:"
Write-Warn "  https://your-app.azurecontainerapps.io/api/auth/oauth/callback"

# Client Secret aanmaken
Write-Info "Client Secret aanmaken..."
$SecretName = "LibreChat-Secret"
$SecretValue = az ad app credential reset `
    --id $AppId `
    --append `
    --display-name $SecretName `
    --query password -o tsv

Write-Info "Client Secret aangemaakt: $SecretName"
Write-Warn "BELANGRIJK: Sla dit secret op in een veilige locatie!"
Write-Warn "Secret Value: $SecretValue"

# API Permissions instellen (optioneel)
Write-Info "API Permissions instellen..."
az ad app permission add `
    --id $AppId `
    --api 00000003-0000-0000-c000-000000000000 `
    --api-permissions 64a61d2a-e041-4ddc-8a98-4c9e8cc5b984=Scope `
    --api-permissions 14dad69e-099b-42c9-810b-d002981feec1=Scope | Out-Null

# Admin consent geven
$consent = Read-Host "Wil je admin consent geven voor de API permissions? (y/n)"
if ($consent -eq "y" -or $consent -eq "Y") {
    az ad app permission admin-consent --id $AppId | Out-Null
    Write-Info "Admin consent gegeven"
}

# Output
Write-Host ""
Write-Info "=== Azure AD App Registration Setup Voltooid ==="
Write-Host ""
Write-Info "Vul deze waarden in bij de deployment:"
Write-Host "  Tenant ID: $TenantId"
Write-Host "  Client ID: $AppId"
Write-Host "  Client Secret: $SecretValue"
Write-Host ""
Write-Warn "Na de deployment, voeg de redirect URI toe:"
Write-Host "  az ad app update --id $AppId --web-redirect-uris 'https://YOUR_APP_URL/api/auth/oauth/callback'"

