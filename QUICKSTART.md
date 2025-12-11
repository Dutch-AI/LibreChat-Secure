# Quick Start - LibreChat Secure

Snelle start gids om LibreChat Secure binnen 30 minuten te deployen.

## ⚡ Snelle Start (30 minuten)

### Stap 1: Vereisten Installeren (5 min)

```bash
# Azure CLI installeren
brew install azure-cli  # macOS
# Of: https://docs.microsoft.com/cli/azure/install-azure-cli

# Login op Azure
az login

# Bicep upgraden
az bicep upgrade
```

### Stap 2: Azure AD App Aanmaken (10 min)

```bash
cd scripts/deploy
./setup-aad.sh
```

**Belangrijk**: Noteer de output:
- Tenant ID
- Client ID  
- Client Secret (wordt maar 1x getoond!)

### Stap 3: Parameters Configureren (5 min)

Open `bicep/main/parameters.json` en vul in:

```json
{
  "tenantId": {
    "value": "YOUR_TENANT_ID_FROM_STEP_2"
  },
  "clientId": {
    "value": "YOUR_CLIENT_ID_FROM_STEP_2"
  },
  "clientSecret": {
    "value": "YOUR_CLIENT_SECRET_FROM_STEP_2"
  }
}
```

### Stap 4: Deployen (10 min)

```bash
./deploy.sh
```

Wacht tot deployment compleet is (~10 minuten).

**Let op**: Het deploy script stelt automatisch DOMAIN_CLIENT en DOMAIN_SERVER in na de deployment. Noteer de `containerAppUrl` uit de deployment output voor de volgende stap.

### Stap 5: Redirect URI Instellen (2 min)

Stel de redirect URI in Azure AD in:

```bash
# Vervang YOUR_CLIENT_ID en YOUR_CONTAINER_APP_URL
az ad app update \
  --id YOUR_CLIENT_ID \
  --web-redirect-uris "https://YOUR_CONTAINER_APP_URL/api/auth/oauth/callback"
```

### Stap 7: Testen (2 min)

1. Open je browser
2. Ga naar de applicatie URL
3. Log in met je Azure AD account
4. Geniet van LibreChat! 🎉

## 🎯 Wat is er geïnstalleerd?

- ✅ LibreChat container applicatie
- ✅ MongoDB database container
- ✅ Azure Container Apps Environment
- ✅ Key Vault voor secrets
- ✅ Storage Account voor data
- ✅ Log Analytics voor monitoring
- ✅ **Azure OpenAI** (optioneel - zet `deployAzureOpenAI: true` in parameters.json)

## 📝 Volgende Stappen

1. **Configureer AI Providers**: Voeg OpenAI, Anthropic, etc. toe
   - Zie [Configuratie Gids](docs/configuratie/README.md)

2. **Pas Beveiliging Aan**: Configureer toegangsbeperkingen
   - Zie [Beveiligingsgids](docs/beveiliging.md)

3. **Stel Monitoring In**: Configureer alerts
   - Zie [Onderhoud Gids](docs/onderhoud/README.md)

## 🆘 Problemen?

- **Deployment faalt**: Controleer Azure CLI login en permissions
- **Authenticatie werkt niet**: Controleer redirect URI
- **Container start niet**: Bekijk logs: `az containerapp logs show --name lc-app --resource-group librechat-secure-rg`

Voor meer hulp, zie [Installatie Gids](docs/installatie/README.md).

## 💰 Kosten

Geschatte maandelijkse kosten: **€90-180**

Zie [Installatie Gids](docs/installatie/README.md#kosten-schatting) voor details.

---

**Klaar!** Je hebt nu een volledig werkende LibreChat instantie met Azure AD authenticatie. 🚀

