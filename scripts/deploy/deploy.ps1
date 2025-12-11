# LibreChat Secure - Deployment Script (PowerShell)
# Dit script implementeert de volledige LibreChat infrastructuur op Azure

$ErrorActionPreference = "Stop"

# Script directory
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent (Split-Path -Parent $ScriptDir)

# Functies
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

# Controleren of Azure CLI geïnstalleerd is
function Test-AzureCLI {
    if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
        Write-Error "Azure CLI is niet geïnstalleerd. Installeer het eerst: https://docs.microsoft.com/cli/azure/install-azure-cli"
        exit 1
    }
    Write-Info "Azure CLI gevonden"
}

# Controleren of ingelogd op Azure
function Test-AzureLogin {
    $account = az account show 2>$null
    if (-not $account) {
        Write-Warn "Niet ingelogd op Azure. Probeer in te loggen..."
        az login
    }
    Write-Info "Azure login succesvol"
}

# Bicep upgraden
function Update-Bicep {
    Write-Info "Bicep CLI upgraden..."
    az bicep upgrade
}

# Parameters bestand controleren
function Test-Parameters {
    $ParamsFile = Join-Path $ProjectRoot "bicep\main\parameters.json"
    
    if (-not (Test-Path $ParamsFile)) {
        Write-Error "Parameters bestand niet gevonden: $ParamsFile"
        exit 1
    }
    
    # Controleren of placeholder waarden nog aanwezig zijn
    $content = Get-Content $ParamsFile -Raw
    if ($content -match "YOUR_TENANT_ID_HERE|YOUR_CLIENT_ID_HERE|YOUR_CLIENT_SECRET_HERE") {
        Write-Error "Parameters bestand bevat nog placeholder waarden. Pas parameters.json aan voordat je deployt."
        exit 1
    }
    
    Write-Info "Parameters bestand gecontroleerd"
}

# Container App URL ophalen als deze al bestaat
function Get-ExistingContainerAppUrl {
    $ResourceGroup = if ($env:RESOURCE_GROUP) { $env:RESOURCE_GROUP } else { "librechat-secure-rg" }
    $ContainerAppName = if ($env:CONTAINER_APP_NAME) { $env:CONTAINER_APP_NAME } else { "lc-app" }
    
    $app = az containerapp show --name $ContainerAppName --resource-group $ResourceGroup 2>$null | ConvertFrom-Json
    if ($app) {
        $fqdn = $app.properties.configuration.ingress.fqdn
        if ($fqdn) {
            Write-Info "Bestaande Container App gevonden met URL: $fqdn" | Out-Host
            return "https://$fqdn"
        }
    }
    
    return $null
}

# Deployment uitvoeren
function Start-Deployment {
    Write-Info "Starten van Azure deployment..."
    
    $ResourceGroup = if ($env:RESOURCE_GROUP) { $env:RESOURCE_GROUP } else { "librechat-secure-rg" }
    $Location = if ($env:LOCATION) { $env:LOCATION } else { "westeurope" }
    $DeploymentName = "librechat-secure-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    
    # Resource Group aanmaken als deze niet bestaat
    $rg = az group show --name $ResourceGroup 2>$null
    if (-not $rg) {
        Write-Info "Resource Group aanmaken: $ResourceGroup in $Location"
        az group create --name $ResourceGroup --location $Location | Out-Null
    } else {
        Write-Info "Resource Group bestaat al: $ResourceGroup"
    }
    
    # Check of Container App al bestaat en haal URL op
    $ExistingUrl = Get-ExistingContainerAppUrl
    
    # Bicep deployment uitvoeren
    Write-Info "Bicep template deployen..."
    $templateFile = Join-Path $ProjectRoot "bicep\main\main.bicep"
    $paramsFile = Join-Path $ProjectRoot "bicep\main\parameters.json"
    
    if ($ExistingUrl) {
        Write-Info "Gebruik bestaande Container App URL voor DOMAIN_CLIENT en DOMAIN_SERVER: $ExistingUrl"
        az deployment group create `
            --resource-group $ResourceGroup `
            --template-file $templateFile `
            --parameters "@$paramsFile" `
            --parameters "domainClient=$ExistingUrl" "domainServer=$ExistingUrl" `
            --name $DeploymentName | Out-Null
    } else {
        Write-Info "Nieuwe deployment - DOMAIN_CLIENT en DOMAIN_SERVER worden later ingesteld"
        az deployment group create `
            --resource-group $ResourceGroup `
            --template-file $templateFile `
            --parameters "@$paramsFile" `
            --name $DeploymentName | Out-Null
    }
    
    Write-Info "Deployment voltooid!"
    
    # Outputs ophalen
    Write-Info "Deployment outputs:"
    az deployment group show `
        --resource-group $ResourceGroup `
        --name $DeploymentName `
        --query properties.outputs `
        --output table
    
    # Als dit een nieuwe deployment was, stel DOMAIN_CLIENT en DOMAIN_SERVER in
    if (-not $ExistingUrl) {
        $outputs = az deployment group show `
            --resource-group $ResourceGroup `
            --name $DeploymentName `
            --query properties.outputs | ConvertFrom-Json
        
        $ContainerAppUrl = $outputs.containerAppUrl.value
        $ContainerAppName = $outputs.containerAppName.value
        
        if ($ContainerAppUrl -and $ContainerAppName) {
            Write-Info "Nieuwe Container App URL: $ContainerAppUrl"
            Write-Info "DOMAIN_CLIENT en DOMAIN_SERVER instellen..."
            
            # Wacht even tot de Container App volledig is gedeployed
            Start-Sleep -Seconds 10
            
            az containerapp update `
                --name $ContainerAppName `
                --resource-group $ResourceGroup `
                --set-env-vars "DOMAIN_CLIENT=https://$ContainerAppUrl" "DOMAIN_SERVER=https://$ContainerAppUrl" `
                --output none | Out-Null
            
            Write-Info "DOMAIN_CLIENT en DOMAIN_SERVER succesvol ingesteld op: https://$ContainerAppUrl"
        } else {
            Write-Warn "Kon Container App URL niet ophalen. Stel DOMAIN_CLIENT en DOMAIN_SERVER handmatig in."
        }
    }
}

# Hoofdscript
function Main {
    Write-Info "=== LibreChat Secure Deployment ==="
    
    Test-AzureCLI
    Test-AzureLogin
    Update-Bicep
    Test-Parameters
    Start-Deployment
    
    Write-Info "=== Deployment Succesvol Voltooid ==="
}

# Script uitvoeren
Main

