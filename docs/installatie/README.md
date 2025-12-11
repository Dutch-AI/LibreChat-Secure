# Installatie Gids - LibreChat Secure

Deze gids beschrijft stap-voor-stap hoe je LibreChat Secure installeert en implementeert op Microsoft Azure.

## 📋 Inhoudsopgave

1. [Vereisten](#vereisten)
2. [Voorbereiding](#voorbereiding)
3. [Azure AD App Registration](#azure-ad-app-registration)
4. [Deployment](#deployment)
5. [Verificatie](#verificatie)
6. [Probleemoplossing](#probleemoplossing)

## ✅ Vereisten

### Software Vereisten

- **Azure CLI** (versie 2.50.0 of hoger)
  ```bash
  # Installatie controleren
  az --version
  
  # Installeren via Homebrew (macOS)
  brew install azure-cli
  
  # Of download van: https://docs.microsoft.com/cli/azure/install-azure-cli
  ```

- **Bicep CLI** (geïntegreerd in Azure CLI)
  ```bash
  # Upgrade naar nieuwste versie
  az bicep upgrade
  ```

- **Git** (voor het clonen van de repository)

### Azure Vereisten

Je hebt een actief Azure abonnement nodig met de volgende rechten:

- **Eigenaar** of **Inzender** rol op het Azure abonnement
- Rechten om Azure Active Directory App Registrations aan te maken
- Toegang tot de volgende Azure services:
  - Azure Container Apps
  - Azure Storage
  - Azure Key Vault
  - Azure Log Analytics
  - Azure Resource Groups

### Kosten Schatting

De geschatte maandelijkse kosten voor een basis implementatie:

- Container Apps Environment: ~€25-50
- Container Apps (2 instances): ~€50-100
- Storage Account: ~€5-10
- Log Analytics: ~€10-20
- **Totaal: ~€90-180 per maand**

*Kosten kunnen variëren afhankelijk van gebruik en Azure regio*

## 🔧 Voorbereiding

### 1. Repository Clonen

```bash
git clone <repository-url>
cd LibreChat-Secure
```

### 2. Azure Login

```bash
# Login op Azure
az login

# Selecteer het juiste abonnement (als je meerdere hebt)
az account list --output table
az account set --subscription "YOUR_SUBSCRIPTION_ID"

# Verifieer huidig abonnement
az account show
```

### 3. Resource Group Aanmaken (optioneel)

Je kunt een Resource Group aanmaken of het deployment script doet dit automatisch:

```bash
az group create \
  --name librechat-secure-rg \
  --location westeurope
```

## 🔐 Azure AD App Registration

Voordat je de infrastructuur deployt, moet je eerst een Azure AD App Registration aanmaken voor authenticatie.

### Automatische Setup

Gebruik het meegeleverde script:

```bash
cd scripts/deploy
./setup-aad.sh
```

Het script doet het volgende:
- Maakt een nieuwe App Registration aan
- Configureert benodigde API permissions
- Genereert een Client Secret
- Toont alle benodigde waarden

**BELANGRIJK**: Sla de Client Secret veilig op! Deze wordt later nodig bij de deployment.

### Handmatige Setup

Als je de handmatige route prefereert:

1. **Ga naar Azure Portal** → Azure Active Directory → App registrations

2. **Klik op "New registration"**

3. **Vul in**:
   - Name: `LibreChat Secure`
   - Supported account types: `Accounts in this organizational directory only`
   - Redirect URI: Laat leeg voor nu (wordt later ingesteld)

4. **Klik op "Register"**

5. **Noteer de volgende waarden**:
   - Application (client) ID
   - Directory (tenant) ID

6. **Maak een Client Secret aan**:
   - Ga naar "Certificates & secrets"
   - Klik "New client secret"
   - Beschrijving: `LibreChat-Secret`
   - Expires: Kies een geschikte periode
   - **Kopieer direct de secret value** (wordt niet meer getoond!)

7. **Configureer API Permissions** (optioneel maar aanbevolen):
   - Ga naar "API permissions"
   - Klik "Add a permission" → Microsoft Graph → Delegated permissions
   - Selecteer:
     - `User.Read` (gebruikersprofiel lezen)
     - `email` (e-mailadres ophalen)
     - `profile` (profielinformatie)
   - Klik "Add permissions"
   - Geef admin consent (als je de rechten hebt)

## 🚀 Deployment

### Stap 1: Parameters Configureren

Open `bicep/main/parameters.json` en pas de volgende waarden aan:

```json
{
  "deploymentName": {
    "value": "librechat-secure"
  },
  "location": {
    "value": "westeurope"
  },
  "resourcePrefix": {
    "value": "lc"
  },
  "librechatImageTag": {
    "value": "latest"
  },
  "tenantId": {
    "value": "YOUR_TENANT_ID_HERE"
  },
  "clientId": {
    "value": "YOUR_CLIENT_ID_HERE"
  },
  "clientSecret": {
    "value": "YOUR_CLIENT_SECRET_HERE"
  },
  "allowedUsersAndGroups": {
    "value": []
  },
  "allowPublicAccess": {
    "value": false
  }
}
```

**Vervang**:
- `YOUR_TENANT_ID_HERE` met je Azure AD Tenant ID
- `YOUR_CLIENT_ID_HERE` met je App Registration Client ID
- `YOUR_CLIENT_SECRET_HERE` met je Client Secret
- `allowedUsersAndGroups`: Array met Azure AD Object IDs van gebruikers/groepen die toegang mogen hebben (leeg = alle gebruikers in tenant)

### Stap 2: Deployment Uitvoeren

#### Optie A: Automatisch Script

```bash
cd scripts/deploy
./deploy.sh
```

#### Optie B: Handmatig via Azure CLI

```bash
az deployment group create \
  --resource-group librechat-secure-rg \
  --template-file bicep/main/main.bicep \
  --parameters @bicep/main/parameters.json \
  --name librechat-deployment-$(date +%Y%m%d)
```

### Stap 3: Deployment Outputs

Na de deployment krijg je de volgende outputs:

- `containerAppUrl`: De URL van je LibreChat applicatie
- `keyVaultName`: Naam van de Key Vault
- `storageAccountName`: Naam van het Storage Account
- `mongodbFqdn`: MongoDB connection string

**Bewaar deze waarden**, je hebt ze nodig voor configuratie.

### Stap 4: Redirect URI Configureren

Nu je de deployment URL hebt, moet je de redirect URI in Azure AD instellen:

```bash
# Via Azure CLI
az ad app update \
  --id YOUR_CLIENT_ID \
  --web-redirect-uris "https://YOUR_APP_URL/api/auth/oauth/callback"
```

Of via Azure Portal:
1. Ga naar Azure AD → App registrations → Je app
2. Ga naar "Authentication"
3. Voeg toe onder "Redirect URIs":
   - Type: `Web`
   - URI: `https://YOUR_APP_URL/api/auth/oauth/callback`

## ✅ Verificatie

### 1. Applicatie Toegankelijkheid

Controleer of de applicatie bereikbaar is:

```bash
# Vervang met je eigen URL
curl -I https://lc-app.azurecontainerapps.io
```

Je zou een HTTP 200 of 302 (redirect) moeten krijgen.

### 2. Container Status

```bash
az containerapp show \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --query "{name:name,status:properties.runningStatus,replicas:properties.template.scale}"
```

### 3. Logs Controleren

```bash
az containerapp logs show \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --tail 50 \
  --follow
```

### 4. AAD Authenticatie Testen

1. Open je browser en ga naar de applicatie URL
2. Je zou moeten worden doorgestuurd naar Microsoft login
3. Log in met een Azure AD account
4. Na succesvolle login zou je in LibreChat moeten komen

## 🔍 Probleemoplossing

### Deployment Foutmeldingen

**Fout: "Resource already exists"**
- Oplossing: Verwijder de bestaande resource of gebruik een andere naam

**Fout: "Insufficient permissions"**
- Oplossing: Controleer je Azure rechten, je hebt minimaal "Contributor" rol nodig

**Fout: "Invalid parameters"**
- Oplossing: Controleer of alle placeholders in `parameters.json` zijn vervangen

### Applicatie Start Niet

**Container blijft restarting**
- Controleer logs: `az containerapp logs show --name lc-app --resource-group librechat-secure-rg`
- Verifieer MongoDB connectiviteit
- Controleer environment variables

**Kan niet verbinden met MongoDB**
- Verifieer dat de MongoDB container draait
- Controleer de MONGO_URI environment variable
- Controleer netwerkconnectiviteit binnen Container Apps Environment

### Authenticatie Problemen

**"Invalid redirect URI"**
- Controleer of de redirect URI exact overeenkomt in:
  - Azure AD App Registration
  - LibreChat OPENID_CONFIG
  - Moet zijn: `https://YOUR_URL/api/auth/oauth/callback`

**"AADSTS50011: Redirect URI mismatch"**
- Controleer de redirect URI in Azure AD
- Zorg dat deze exact overeenkomt met de callback URL

**Gebruikers kunnen niet inloggen**
- Controleer `allowedUsersAndGroups` in parameters.json
- Verifieer dat gebruikers in je Azure AD tenant zitten
- Controleer API permissions in Azure AD

### Handige Commando's

```bash
# Alle container apps in resource group
az containerapp list --resource-group librechat-secure-rg --output table

# Container app details
az containerapp show --name lc-app --resource-group librechat-secure-rg

# Logs bekijken
az containerapp logs show --name lc-app --resource-group librechat-secure-rg --tail 100

# Container app herstarten
az containerapp revision restart --name lc-app --resource-group librechat-secure-rg

# Environment variabelen bekijken
az containerapp show --name lc-app --resource-group librechat-secure-rg \
  --query "properties.template.containers[0].env" --output table
```

## 📚 Volgende Stappen

Na een succesvolle installatie:

1. Lees de [Configuratie Gids](../configuratie/README.md) voor geavanceerde instellingen
2. Bekijk de [Onderhoud & Upgrades](../onderhoud/README.md) documentatie
3. Configureer extra AI providers (OpenAI, Anthropic, etc.)
4. Stel monitoring en alerts in
5. Plan regelmatige backups

## 🆘 Ondersteuning

Voor problemen of vragen:
- Controleer de [LibreChat officiële documentatie](https://docs.librechat.ai)
- Bekijk Azure Container Apps [troubleshooting guide](https://docs.microsoft.com/azure/container-apps/troubleshooting)
- Controleer de logs voor specifieke foutmeldingen


