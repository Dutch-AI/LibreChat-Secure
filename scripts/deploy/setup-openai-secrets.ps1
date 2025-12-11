# Azure OpenAI Secrets Setup Script (PowerShell)
# Dit script haalt de API key op van Azure OpenAI en slaat deze op in Key Vault
# Wordt automatisch aangeroepen na deployment als deployAzureOpenAI = true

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

# Parameters
$ResourceGroup = if ($env:RESOURCE_GROUP) { $env:RESOURCE_GROUP } else { "librechat-secure-rg" }
$OpenAIAccountName = $args[0]
$KeyVaultName = $args[1]

if (-not $OpenAIAccountName -or -not $KeyVaultName) {
    Write-Error "Usage: .\setup-openai-secrets.ps1 <openai-account-name> <key-vault-name>"
    exit 1
}

Write-Info "=== Azure OpenAI Secrets Setup ==="
Write-Info "OpenAI Account: $OpenAIAccountName"
Write-Info "Key Vault: $KeyVaultName"

# Controleren of OpenAI account bestaat
$account = az cognitiveservices account show `
    --name $OpenAIAccountName `
    --resource-group $ResourceGroup 2>$null

if (-not $account) {
    Write-Error "OpenAI account niet gevonden: $OpenAIAccountName"
    exit 1
}

# API Key ophalen
Write-Info "API Key ophalen van OpenAI account..."
$ApiKey = az cognitiveservices account keys list `
    --name $OpenAIAccountName `
    --resource-group $ResourceGroup `
    --query key1 -o tsv

if (-not $ApiKey) {
    Write-Error "Kon API key niet ophalen"
    exit 1
}

# API Key opslaan in Key Vault
Write-Info "API Key opslaan in Key Vault..."
az keyvault secret set `
    --vault-name $KeyVaultName `
    --name "AzureOpenAI-API-Key" `
    --value $ApiKey `
    --output none | Out-Null

Write-Info "✅ API Key succesvol opgeslagen in Key Vault"

# Endpoint ophalen en opslaan
Write-Info "Endpoint ophalen..."
$accountInfo = az cognitiveservices account show `
    --name $OpenAIAccountName `
    --resource-group $ResourceGroup | ConvertFrom-Json

$Endpoint = $accountInfo.properties.endpoint

if ($Endpoint) {
    Write-Info "Endpoint opslaan in Key Vault..."
    az keyvault secret set `
        --vault-name $KeyVaultName `
        --name "AzureOpenAI-Endpoint" `
        --value $Endpoint `
        --output none | Out-Null
    
    Write-Info "✅ Endpoint succesvol opgeslagen in Key Vault"
}

Write-Info "=== Setup Voltooid ==="
Write-Info "De LibreChat container heeft nu toegang tot Azure OpenAI credentials via Key Vault"

