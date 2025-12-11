# LibreChat Secure - Upgrade Script (PowerShell)
# Dit script upgrade de LibreChat container naar een nieuwe versie

$ErrorActionPreference = "Stop"

# Script directory
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent (Split-Path -Parent $ScriptDir)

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

# Parameters
$ResourceGroup = if ($env:RESOURCE_GROUP) { $env:RESOURCE_GROUP } else { "librechat-secure-rg" }
$ContainerAppName = if ($env:CONTAINER_APP_NAME) { $env:CONTAINER_APP_NAME } else { "lc-app" }
$NewVersion = if ($args[0]) { $args[0] } else { "latest" }

if (-not $args[0]) {
    Write-Warn "Geen versie opgegeven, gebruik 'latest' als standaard"
    Write-Info "Gebruik: .\upgrade.ps1 <version> (bijv. .\upgrade.ps1 v0.6.0)"
}

Write-Info "=== LibreChat Upgrade ==="
Write-Info "Resource Group: $ResourceGroup"
Write-Info "Container App: $ContainerAppName"
Write-Info "Nieuwe versie: $NewVersion"

# Controleren of container app bestaat
$app = az containerapp show --name $ContainerAppName --resource-group $ResourceGroup 2>$null
if (-not $app) {
    Write-Error "Container App niet gevonden: $ContainerAppName"
    exit 1
}

# Huidige versie ophalen
$appInfo = az containerapp show `
    --name $ContainerAppName `
    --resource-group $ResourceGroup | ConvertFrom-Json

$currentImage = $appInfo.properties.template.containers[0].image
$CurrentVersion = $currentImage.Split(':')[1]

Write-Info "Huidige versie: $CurrentVersion"

# Bevestiging vragen
$confirm = Read-Host "Weet je zeker dat je wilt upgraden naar $NewVersion? (y/n)"
if ($confirm -ne "y" -and $confirm -ne "Y") {
    Write-Info "Upgrade geannuleerd"
    exit 0
}

# Upgrade uitvoeren
Write-Info "Container image updaten..."
az containerapp update `
    --name $ContainerAppName `
    --resource-group $ResourceGroup `
    --image "ghcr.io/danny-avila/librechat:$NewVersion" | Out-Null

Write-Info "=== Upgrade Voltooid ==="
Write-Info "Nieuwe versie: $NewVersion"
Write-Info "De container app wordt automatisch herstart met de nieuwe versie"

# Status controleren
Start-Sleep -Seconds 5
Write-Info "Container status:"
az containerapp show `
    --name $ContainerAppName `
    --resource-group $ResourceGroup `
    --query "{name:name,status:properties.runningStatus,replicas:properties.template.scale}" `
    --output table

