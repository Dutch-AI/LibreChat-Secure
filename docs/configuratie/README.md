# Configuratie Gids - LibreChat Secure

Deze gids beschrijft alle configuratie-opties voor LibreChat Secure op Azure.

## 📋 Inhoudsopgave

1. [Basisconfiguratie](#basisconfiguratie)
2. [Azure AD Authenticatie](#azure-ad-authenticatie)
3. [AI Provider Configuratie](#ai-provider-configuratie)
4. [Beveiligingsinstellingen](#beveiligingsinstellingen)
5. [Netwerkconfiguratie](#netwerkconfiguratie)
6. [Monitoring & Logging](#monitoring--logging)
7. [Geavanceerde Configuratie](#geavanceerde-configuratie)

## ⚙️ Basisconfiguratie

### Environment Variables

LibreChat gebruikt environment variables voor configuratie. Deze worden ingesteld via de Bicep templates of kunnen handmatig worden aangepast.

#### Belangrijkste Variabelen

| Variabele | Beschrijving | Standaard |
|-----------|--------------|-----------|
| `DOMAIN_CLIENT` | Frontend URL | `https://YOUR_APP.azurecontainerapps.io` |
| `DOMAIN_SERVER` | Backend URL | `https://YOUR_APP.azurecontainerapps.io` |
| `APP_TITLE` | Applicatie titel | `LibreChat Secure` |
| `ALLOW_REGISTRATION` | Nieuwe gebruikersregistratie | `false` |
| `ALLOW_SOCIAL_LOGIN` | Sociale media login | `false` |
| `NODE_ENV` | Node omgeving | `production` |

### Configuratie Aanpassen

#### Via Azure Portal

1. Ga naar Azure Portal → Container Apps → Je app
2. Klik op "Environment variables"
3. Pas waarden aan en klik "Save"
4. Container app herstart automatisch

#### Via Azure CLI

```bash
az containerapp update \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --set-env-vars \
    APP_TITLE="Mijn LibreChat" \
    ALLOW_REGISTRATION=false
```

#### Via Bicep (aanbevolen voor permanente wijzigingen)

Pas de environment variables aan in `bicep/modules/librechat-container.bicep` en voer een nieuwe deployment uit.

## 🔐 Azure AD Authenticatie

### OpenID Connect Configuratie

LibreChat gebruikt OpenID Connect voor Azure AD authenticatie. De configuratie wordt automatisch ingesteld via Bicep.

#### Handmatige Configuratie

Als je de configuratie handmatig wilt aanpassen, gebruik dan het `OPENID_CONFIG` environment variable:

```json
{
  "PROVIDER_NAME": "Azure AD",
  "CLIENT_ID": "your-client-id",
  "CLIENT_SECRET": "your-client-secret",
  "ISSUER": "https://login.microsoftonline.com/your-tenant-id/v2.0",
  "AUTHORIZATION_URL": "https://login.microsoftonline.com/your-tenant-id/oauth2/v2.0/authorize",
  "TOKEN_URL": "https://login.microsoftonline.com/your-tenant-id/oauth2/v2.0/token",
  "USERINFO_URL": "https://graph.microsoft.com/oidc/userinfo",
  "SCOPES": "openid profile email",
  "USERNAME_CLAIM": "preferred_username",
  "EMAIL_CLAIM": "email"
}
```

**Let op**: Deze JSON moet als een string worden opgegeven in het environment variable.

### Toegangsbeperkingen

#### Gebruikers/Groepen Beperken

In `parameters.json` kun je specifieke gebruikers of groepen opgeven die toegang hebben:

```json
{
  "allowedUsersAndGroups": {
    "value": [
      "user-object-id-1",
      "user-object-id-2",
      "group-object-id-1"
    ]
  }
}
```

**Hoe Object IDs vinden:**

```bash
# Gebruiker Object ID
az ad user show --id user@domain.com --query id -o tsv

# Groep Object ID
az ad group list --filter "displayName eq 'Group Name'" --query "[].id" -o tsv
```

#### Alle Tenant Gebruikers Toestaan

Laat `allowedUsersAndGroups` leeg in `parameters.json`:

```json
{
  "allowedUsersAndGroups": {
    "value": []
  }
}
```

### Redirect URI Configuratie

De redirect URI moet exact zijn:
```
https://YOUR_APP_URL/api/auth/oauth/callback
```

Controleer of deze is ingesteld in Azure AD:

```bash
az ad app show --id YOUR_CLIENT_ID --query web.redirectUris
```

## 🤖 AI Provider Configuratie

### Azure OpenAI (Optioneel via Bicep)

Als je `deployAzureOpenAI: true` instelt in `parameters.json`, wordt Azure OpenAI automatisch gedeployed en geconfigureerd:

```json
{
  "deployAzureOpenAI": {
    "value": true
  },
  "openAIModelName": {
    "value": "gpt-4"
  },
  "openAIDeploymentName": {
    "value": "gpt-4"
  },
  "openAIModelVersion": {
    "value": "2025-04-14"
  },
  "openAIModelZone": { 
    "value": "DataZoneStandard"
  },
  "openAIModelCapacity": {
    "value": 1000
  }
}
```

De Bicep template doet automatisch:
- ✅ Maakt Azure OpenAI Cognitive Services account aan
- ✅ Deployt het gekozen model (bijv. gpt-4, gpt-35-turbo)
- ✅ Slaat API key op in Key Vault
- ✅ Slaat endpoint URL op in Key Vault
- ✅ Injecteert credentials in LibreChat container via environment variables

**Beschikbare modellen:**
- `gpt-4` - GPT-4 model
- `gpt-35-turbo` - GPT-3.5 Turbo model
- `text-embedding-ada-002` - Embedding model (voor toekomstige features)

**Let op:** Azure OpenAI is niet in alle regio's beschikbaar. Controleer beschikbaarheid voor je regio.

De ondersteunde versies en versienummering staan [hier](https://learn.microsoft.com/nl-nl/azure/ai-foundry/foundry-models/concepts/models-sold-directly-by-azure?view=foundry-classic&tabs=datazone-standard%2Cstandard-chat-completions%2Cglobal-standard&pivots=azure-openai#model-summary-table-and-region-availability) beschreven.

**Let op:** `openAIModelZone` moet minimaal op DataZoneStandard staan anders kan data buiten de EU vloeien!

**Capaciteit instellen:**
- `openAIModelCapacity` bepaald hoeveel tokens per minuut een deployment mag gebruiken. Maximum tokens gaan * 1000 (voorbeeld: capaciteit van 1 is 1000 tokens per minuut. Capacitieit van 15 is 15000 tokens per minuut)
- Richtlijnen voor capacity:
  - 1-10: Kleine workloads, test omgevingen
  - 100-200: Middelgrote workloads, productie voor kleine teams
  - 200-500: Grote workloads, hoge traffic
  - 500+: Enterprise workloads, zeer hoge traffic

### OpenAI (Handmatig - Externe API)

Als je externe OpenAI API keys wilt gebruiken, voeg deze toe via Key Vault:

```bash
# Secret toevoegen aan Key Vault
az keyvault secret set \
  --vault-name YOUR_KEY_VAULT_NAME \
  --name "OpenAI-API-Key" \
  --value "sk-..."

# Environment variable toevoegen aan container (via update)
az containerapp update \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --set-env-vars \
    OPENAI_API_KEY="@Microsoft.KeyVault(SecretUri=https://YOUR_KEY_VAULT_NAME.vault.azure.net/secrets/OpenAI-API-Key/)"
```

**Via Azure Portal:**
1. Container App → Environment variables
2. Voeg toe: `OPENAI_API_KEY` = `@Microsoft.KeyVault(SecretUri=...)`

### Anthropic Claude

```bash
az containerapp update \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --set-env-vars \
    ANTHROPIC_API_KEY="@Microsoft.KeyVault(SecretUri=https://YOUR_KEY_VAULT_NAME.vault.azure.net/secrets/Anthropic-API-Key/)"
```

### Meerdere Providers

LibreChat ondersteunt meerdere AI providers simultaan. Configureer ze allemaal en gebruikers kunnen kiezen welke provider ze willen gebruiken.

Zie [LibreChat documentatie](https://docs.librechat.ai/install/configuration/ai_providers) voor alle beschikbare providers.

## 🔒 Beveiligingsinstellingen

### SSL/TLS

Azure Container Apps gebruikt automatisch HTTPS met een wildcard certificaat voor `*.azurecontainerapps.io` domeinen.

#### Custom Domain met SSL

1. **Voeg custom domain toe aan Container App:**

```bash
az containerapp hostname add \
  --hostname yourdomain.com \
  --name lc-app \
  --resource-group librechat-secure-rg
```

2. **Verifieer het domein** (DNS TXT record toevoegen)

3. **SSL certificaat toevoegen** (Azure beheert dit automatisch)

### JWT Secrets

Voor extra beveiliging, genereer sterke JWT secrets:

```bash
# Genereer random secrets
JWT_SECRET=$(openssl rand -hex 32)
JWT_REFRESH_SECRET=$(openssl rand -hex 32)

# Voeg toe aan container
az containerapp update \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --set-env-vars \
    JWT_SECRET="$JWT_SECRET" \
    JWT_REFRESH_SECRET="$JWT_REFRESH_SECRET" \
    JWT_REFRESH_EXPIRATION=2592000000
```

### Key Vault Integratie

Gebruik Azure Key Vault voor alle gevoelige waarden:

1. **Voeg secrets toe aan Key Vault:**
```bash
az keyvault secret set \
  --vault-name lc-kv-xxx \
  --name "Secret-Name" \
  --value "Secret-Value"
```

2. **Referenceer in Container App:**
```bash
az containerapp update \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --set-env-vars \
    SECRET_VAR="@Microsoft.KeyVault(SecretUri=https://lc-kv-xxx.vault.azure.net/secrets/Secret-Name/)"
```

### Netwerk Beveiliging

#### Private Endpoints (aanbevolen voor productie)

Configureer private endpoints om publieke toegang te blokkeren:

1. Pas `allowPublicAccess` aan in `parameters.json`:
```json
{
  "allowPublicAccess": {
    "value": false
  }
}
```

2. Configureer Virtual Network integratie voor Container Apps Environment

3. Maak private endpoints voor alle Azure resources

#### IP Restrictions

Je kunt IP restrictions toevoegen via Azure Application Gateway of Front Door (niet direct in Container Apps).

## 🌐 Netwerkconfiguratie

### Container Apps Environment

De Container Apps Environment is geconfigureerd met:
- **Ingress**: Extern bereikbaar via HTTPS
- **Internal ingress**: Alleen binnen het environment
- **Log Analytics**: Voor monitoring

### MongoDB Connectiviteit

MongoDB is geconfigureerd met:
- **Internal ingress**: Alleen bereikbaar binnen Container Apps Environment
- **Geen externe toegang**: Beveiliging door netwerk isolatie

### Storage Account

- **TLS 1.2 minimum**: Beveiligde verbindingen
- **Private endpoints**: Optioneel (configureerbaar via parameters)

## 📊 Monitoring & Logging

### Log Analytics

Alle logs worden automatisch verzonden naar Azure Log Analytics.

#### Logs Bekijken via Azure Portal

1. Ga naar Log Analytics Workspace
2. Klik op "Logs"
3. Query voorbeeld:

```kusto
ContainerAppConsoleLogs_CL
| where ContainerAppName_s == "lc-app"
| order by TimeGenerated desc
| take 100
```

#### Logs via Azure CLI

```bash
az monitor log-analytics query \
  --workspace YOUR_LOG_ANALYTICS_WORKSPACE_ID \
  --analytics-query "ContainerAppConsoleLogs_CL | where ContainerAppName_s == 'lc-app' | order by TimeGenerated desc | take 50" \
  --output table
```

### Application Insights (optioneel)

Voor geavanceerde monitoring, voeg Application Insights toe:

```bash
# Application Insights component maken
az monitor app-insights component create \
  --app librechat-insights \
  --location westeurope \
  --resource-group librechat-secure-rg

# Instrumentation key toevoegen aan container
INSTRUMENTATION_KEY=$(az monitor app-insights component show \
  --app librechat-insights \
  --resource-group librechat-secure-rg \
  --query instrumentationKey -o tsv)

az containerapp update \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --set-env-vars \
    APPLICATIONINSIGHTS_CONNECTION_STRING="InstrumentationKey=$INSTRUMENTATION_KEY"
```

### Alerts Instellen

1. **Ga naar Azure Portal** → Monitor → Alerts
2. **Klik "New alert rule"**
3. **Selecteer je Container App als resource**
4. **Configureer voorwaarden** (bijv. HTTP 5xx errors, hoge CPU)
5. **Stel actie in** (email, webhook, etc.)

## 🎯 Geavanceerde Configuratie

### Scaling Configuratie

Pas scaling aan in `bicep/modules/librechat-container.bicep`:

```bicep
scale: {
  minReplicas: 2      // Minimum aantal instances
  maxReplicas: 10     // Maximum aantal instances
  rules: [
    {
      name: 'http-rule'
      http: {
        metadata: {
          concurrentRequests: '100'  // Requests per instance
        }
      }
    }
  ]
}
```

### Resource Limits

Pas CPU en memory aan:

```bicep
resources: {
  cpu: json('2.0')      // 2 vCPU
  memory: '4Gi'         // 4 GB RAM
}
```

### Health Probes

Voeg health checks toe:

```bicep
probes: [
  {
    type: 'Liveness'
    httpGet: {
      path: '/api/health'
      port: 3080
    }
    initialDelaySeconds: 30
    periodSeconds: 10
  }
]
```

### Environment Variabelen per Replica

Voor replica-specifieke configuratie, gebruik secrets met unieke waarden.

### Custom Domain & DNS

Zie sectie [SSL/TLS](#ssltls) voor custom domain configuratie.

## 📝 Best Practices

1. **Gebruik Key Vault** voor alle secrets
2. **Schakel public access uit** voor productie
3. **Configureer monitoring en alerts** voor kritieke metrics
4. **Houd container images up-to-date** (zie [Onderhoud Gids](../onderhoud/README.md))
5. **Backup MongoDB regelmatig** (implementeer backup strategie)
6. **Gebruik tags** voor resource organisatie
7. **Implementeer CI/CD** voor geautomatiseerde deployments

## 🔄 Configuratie Bijwerken

Na wijzigingen in Bicep templates:

```bash
az deployment group create \
  --resource-group librechat-secure-rg \
  --template-file bicep/main/main.bicep \
  --parameters @bicep/main/parameters.json \
  --mode Incremental
```

Dit update alleen de gewijzigde resources zonder alles opnieuw te maken.

## 🆘 Probleemoplossing Configuratie

### Environment Variables Werken Niet

- Controleer of de variabele naam exact klopt (case-sensitive)
- Verifieer dat de container app is herstart na wijziging
- Bekijk logs voor foutmeldingen

### Authenticatie Fouten

- Verifieer OPENID_CONFIG JSON syntax
- Controleer redirect URI in Azure AD
- Controleer API permissions en admin consent

### AI Provider Fouten

- Verifieer API keys in Key Vault
- Controleer Key Vault access policies
- Bekijk LibreChat logs voor specifieke foutmeldingen

