# Azure OpenAI Setup - LibreChat Secure

Deze gids beschrijft hoe je Azure OpenAI optioneel implementeert met LibreChat Secure.

## 🎯 Overzicht

Met de optionele `deployAzureOpenAI` flag kun je Azure OpenAI automatisch laten deployen en configureren. De Bicep templates zorgen ervoor dat:

- ✅ Azure OpenAI Cognitive Services account wordt aangemaakt
- ✅ Het gekozen model wordt gedeployed (bijv. gpt-4)
- ✅ API key automatisch wordt opgeslagen in Key Vault
- ✅ Endpoint URL automatisch wordt opgeslagen in Key Vault
- ✅ Credentials automatisch worden geïnjecteerd in LibreChat container

## 📋 Vereisten

1. **Azure OpenAI toegang**: Je moet toegang hebben tot Azure OpenAI in je regio
   - Controleer beschikbaarheid: https://azure.microsoft.com/en-us/products/cognitive-services/openai-service/
   - Sommige regio's vereisen goedkeuring van Microsoft

2. **Quota**: Controleer of je quota hebt voor Azure OpenAI
   - Ga naar Azure Portal → Azure OpenAI → Quotas
   - Vraag quota aan indien nodig

## ⚙️ Configuratie

### Stap 1: Parameters Aanpassen

Open `bicep/main/parameters.json` en pas de volgende waarden aan:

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
  }
}
```

**Parameters:**
- `deployAzureOpenAI`: `true` om Azure OpenAI te deployen, `false` om over te slaan
- `openAIModelName`: Model naam (bijv. `gpt-4`, `gpt-35-turbo`, `text-embedding-ada-002`)
- `openAIDeploymentName`: Deployment naam (mag hetzelfde zijn als model naam)

### Stap 2: Deployment Uitvoeren

```bash
cd scripts/deploy
./deploy.sh
```

Het deployment proces doet automatisch:
1. Azure OpenAI account aanmaken
2. Model deployment configureren
3. API key ophalen en opslaan in Key Vault
4. Endpoint URL opslaan in Key Vault
5. Environment variables injecteren in LibreChat container

### Stap 3: Verificatie

Na deployment, controleer of alles werkt:

```bash
# Controleer OpenAI account
az cognitiveservices account show \
  --name lc-openai-xxx \
  --resource-group librechat-secure-rg

# Controleer Key Vault secrets
az keyvault secret list \
  --vault-name lc-kv-xxx \
  --query "[?contains(name, 'OpenAI')].name" \
  --output table

# Controleer container environment variables
az containerapp show \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --query "properties.template.containers[0].env" \
  --output table
```

Je zou `AZURE_OPENAI_API_KEY` en `AZURE_OPENAI_ENDPOINT` moeten zien.

## 🔍 Probleemoplossing

### "Azure OpenAI niet beschikbaar in deze regio"

**Oplossing:**
1. Controleer beschikbaarheid voor je regio
2. Gebruik een andere Azure regio waar OpenAI wel beschikbaar is
3. Wacht op goedkeuring als je toegang hebt aangevraagd

### "Quota exceeded"

**Oplossing:**
1. Ga naar Azure Portal → Azure OpenAI → Quotas
2. Vraag hogere quota aan
3. Controleer of je een actief quota hebt voor het model

### "Model deployment failed"

**Mogelijke oorzaken:**
- Model niet beschikbaar in je regio
- Onvoldoende quota
- Verkeerde model naam

**Oplossing:**
- Verifieer beschikbare modellen: `az cognitiveservices account list-models`
- Probeer een ander model (bijv. `gpt-35-turbo` in plaats van `gpt-4`)

### Credentials worden niet geïnjecteerd

**Oplossing:**
1. Controleer of `deployAzureOpenAI: true` is ingesteld
2. Verifieer Key Vault secrets bestaan
3. Check container logs voor foutmeldingen
4. Herstart de container app indien nodig

## 📚 Beschikbare Modellen

### GPT Modellen

- **gpt-4**: Nieuwste GPT-4 model (vereist quota)
- **gpt-35-turbo**: GPT-3.5 Turbo (meestal beschikbaar)

### Embedding Modellen

- **text-embedding-ada-002**: Voor embeddings (toekomstige features)

### Model Beschikbaarheid Controleren

```bash
az cognitiveservices account list-models \
  --name YOUR_OPENAI_ACCOUNT \
  --resource-group librechat-secure-rg
```

## 💰 Kosten

Azure OpenAI wordt gefactureerd per:
- **Tokens gebruikt** (input + output)
- **Model type** (GPT-4 is duurder dan GPT-3.5)
- **Request volume**

Geschatte kosten:
- GPT-3.5 Turbo: ~€0.002 per 1K tokens
- GPT-4: ~€0.03 per 1K tokens (input)

Zie [Azure OpenAI prijzen](https://azure.microsoft.com/pricing/details/cognitive-services/openai-service/) voor details.

## 🔄 Updates

Na een deployment kun je het model updaten:

1. **Pas deployment naam aan** in parameters.json
2. **Voer incremental deployment uit**:
```bash
az deployment group create \
  --resource-group librechat-secure-rg \
  --template-file bicep/main/main.bicep \
  --parameters @bicep/main/parameters.json \
  --mode Incremental
```

Of gebruik het upgrade script:
```bash
./scripts/upgrade/upgrade.sh
```

## 🆘 Ondersteuning

Voor problemen:
- Controleer [Azure OpenAI documentatie](https://learn.microsoft.com/azure/cognitive-services/openai/)
- Bekijk container logs voor specifieke foutmeldingen
- Raadpleeg [LibreChat Azure OpenAI setup](https://docs.librechat.ai/install/configuration/ai_providers/azure_openai)

---

**Belangrijk**: Azure OpenAI vereist toegang en quota. Zorg dat je beide hebt voordat je deployt!


