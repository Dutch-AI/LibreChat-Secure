# Onderhoud & Upgrades - LibreChat Secure

Deze gids beschrijft hoe je LibreChat Secure onderhoudt en upgrades uitvoert.

## 📋 Inhoudsopgave

1. [Upgrades](#upgrades)
2. [Backups](#backups)
3. [Monitoring](#monitoring)
4. [Onderhoudstaken](#onderhoudstaken)
5. [Probleemoplossing](#probleemoplossing)
6. [Rollback Procedures](#rollback-procedures)

## 🔄 Upgrades

### LibreChat Container Upgrade

#### Automatische Upgrade

Gebruik het upgrade script:

```bash
cd scripts/upgrade
./upgrade.sh <version>
```

Bijvoorbeeld:
```bash
./upgrade.sh v0.6.0
./upgrade.sh latest
```

#### Handmatige Upgrade

```bash
# 1. Check huidige versie
az containerapp show \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --query "properties.template.containers[0].image" -o tsv

# 2. Upgrade naar nieuwe versie
az containerapp update \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --image ghcr.io/danny-avila/librechat:v0.6.0

# 3. Monitor status
az containerapp show \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --query "{name:name,status:properties.runningStatus,replicas:properties.template.scale}"
```

#### Upgrade via Bicep

Voor permanente upgrades via Infrastructure as Code:

1. **Pas `librechatImageTag` aan in `parameters.json`:**
```json
{
  "librechatImageTag": {
    "value": "v0.6.0"
  }
}
```

2. **Voer deployment uit:**
```bash
az deployment group create \
  --resource-group librechat-secure-rg \
  --template-file bicep/main/main.bicep \
  --parameters @bicep/main/parameters.json \
  --mode Incremental
```

### MongoDB Upgrade

MongoDB upgrades vereisen meer zorg:

```bash
# 1. Backup maken (zie Backups sectie)

# 2. Update MongoDB container
az containerapp update \
  --name lc-mongodb \
  --resource-group librechat-secure-rg \
  --image mongo:7.0

# 3. Monitor logs
az containerapp logs show \
  --name lc-mongodb \
  --resource-group librechat-secure-rg \
  --tail 50 \
  --follow
```

**Let op**: MongoDB upgrades kunnen breaking changes bevatten. Test eerst in een staging omgeving.

### Azure Services Upgrade

Azure Container Apps en andere Azure services worden automatisch geüpgraded door Microsoft. Je hoeft hier niets voor te doen.

## 💾 Backups

### MongoDB Backup Strategie

#### Handmatige Backup

```bash
# 1. Opslag voor backup aanmaken (als nog niet bestaat)
az storage container create \
  --name mongodb-backups \
  --account-name YOUR_STORAGE_ACCOUNT \
  --auth-mode login

# 2. Backup script (maak eerst een script container)
# Zie hieronder voor backup script setup
```

#### Geautomatiseerde Backups

**Optie 1: Azure Container Instance met Cron Job**

Maak een backup container die regelmatig draait:

```bash
# Backup container aanmaken
az container create \
  --resource-group librechat-secure-rg \
  --name mongodb-backup-job \
  --image mongo:7.0 \
  --restart-policy Never \
  --command-line "mongodump --uri='mongodb://admin:PASSWORD@MONGODB_FQDN:27017/librechat?authSource=admin' --archive=/backup/backup-$(date +%Y%m%d).archive"
```

**Optie 2: Azure Functions met Timer Trigger**

Maak een Azure Function die dagelijks een backup maakt.

**Optie 3: External Backup Service**

Gebruik een externe backup service zoals MongoDB Atlas backup.

#### Backup Restore

```bash
# 1. Stop LibreChat (optioneel, voor consistentie)
az containerapp scale \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --min-replicas 0

# 2. Restore backup
az container exec \
  --name mongodb-backup-job \
  --resource-group librechat-secure-rg \
  --command "mongorestore --uri='mongodb://admin:PASSWORD@MONGODB_FQDN:27017/librechat?authSource=admin' --archive=/backup/backup-YYYYMMDD.archive"

# 3. Start LibreChat
az containerapp scale \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --min-replicas 1
```

### Configuratie Backup

Backup alle configuratiebestanden:

```bash
# Clone repository (als je git gebruikt)
git clone <repository-url>

# Of backup lokaal
tar -czf librechat-config-backup-$(date +%Y%m%d).tar.gz \
  bicep/ \
  config/ \
  scripts/
```

**Bewaar backups op een veilige locatie buiten Azure** (of in een ander Azure abonnement/regio).

## 📊 Monitoring

### Health Checks

#### Container Status

```bash
# Wekelijkse health check script
az containerapp show \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --query "{name:name,status:properties.runningStatus,health:properties.healthState,replicas:properties.template.scale}"
```

#### Application Health

```bash
# HTTP health check
curl -I https://lc-app.azurecontainerapps.io/api/health
```

#### Database Health

```bash
# MongoDB connectivity test
az containerapp logs show \
  --name lc-mongodb \
  --resource-group librechat-secure-rg \
  --tail 20
```

### Log Monitoring

#### Log Queries voor Veelvoorkomende Issues

**Foutmeldingen:**
```kusto
ContainerAppConsoleLogs_CL
| where ContainerAppName_s == "lc-app"
| where Log_s contains "error" or Log_s contains "Error" or Log_s contains "ERROR"
| order by TimeGenerated desc
```

**Authenticatie Problemen:**
```kusto
ContainerAppConsoleLogs_CL
| where ContainerAppName_s == "lc-app"
| where Log_s contains "auth" or Log_s contains "login"
| order by TimeGenerated desc
```

**Hoge Response Times:**
```kusto
ContainerAppConsoleLogs_CL
| where ContainerAppName_s == "lc-app"
| where Log_s contains "slow"
| order by TimeGenerated desc
```

### Alerts Configureren

#### Azure Monitor Alerts

1. **Ga naar Azure Portal** → Monitor → Alerts
2. **New alert rule**
3. **Selecteer signalen:**
   - HTTP 5xx errors
   - Container restart events
   - Hoge CPU/Memory gebruik
   - Database connectivity issues

4. **Configureer acties:**
   - Email notificaties
   - Webhooks (bijv. Slack, Teams)
   - Azure Functions

## 🛠️ Onderhoudstaken

### Dagelijks

- [ ] Controleer applicatie beschikbaarheid
- [ ] Bekijk error logs
- [ ] Verifieer authenticatie werkt

### Wekelijks

- [ ] Review resource usage (CPU, memory, storage)
- [ ] Controleer backup status
- [ ] Review security alerts (als geconfigureerd)
- [ ] Check voor LibreChat updates

### Maandelijks

- [ ] Voer LibreChat upgrade uit (indien nieuwe versie)
- [ ] Review en optimaliseer kosten
- [ ] Update documentatie indien nodig
- [ ] Security audit (check voor exposed secrets, permissions)
- [ ] Test backup restore procedure

### Kwartaals

- [ ] Volledige security review
- [ ] Performance optimalisatie
- [ ] Update Azure services (indien nodig)
- [ ] Disaster recovery test

### Automatische Onderhoudstaken Script

Maak een script voor regelmatige checks:

```bash
#!/bin/bash
# scripts/maintenance/health-check.sh

RESOURCE_GROUP="librechat-secure-rg"
APP_NAME="lc-app"

# Check container status
STATUS=$(az containerapp show \
  --name $APP_NAME \
  --resource-group $RESOURCE_GROUP \
  --query "properties.runningStatus" -o tsv)

if [ "$STATUS" != "Running" ]; then
  echo "WARNING: Container app is not running!"
  # Send alert
fi

# Check HTTP response
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" https://$APP_NAME.azurecontainerapps.io)

if [ "$HTTP_CODE" != "200" ] && [ "$HTTP_CODE" != "302" ]; then
  echo "WARNING: HTTP response code is $HTTP_CODE"
  # Send alert
fi

echo "Health check completed successfully"
```

## 🔧 Probleemoplossing

### Container Start Niet

**Symptomen:** Container blijft restarting, geen logs beschikbaar

**Oplossingen:**
1. Check logs: `az containerapp logs show --name lc-app --resource-group librechat-secure-rg`
2. Verifieer environment variables
3. Controleer resource limits (CPU/memory)
4. Check MongoDB connectivity

### Authenticatie Werkt Niet

**Symptomen:** Gebruikers kunnen niet inloggen, redirect fouten

**Oplossingen:**
1. Verifieer redirect URI in Azure AD
2. Check OPENID_CONFIG environment variable
3. Controleer API permissions en admin consent
4. Bekijk LibreChat logs voor specifieke errors

### Performance Problemen

**Symptomen:** Langzame response times, timeouts

**Oplossingen:**
1. Check resource usage: `az containerapp show --name lc-app --query "properties.template.containers[0].resources"`
2. Schaal op: verhoog replicas of resource limits
3. Controleer MongoDB performance
4. Review database queries (mogelijk indexering nodig)

### Database Problemen

**Symptomen:** Database connection errors, data corruptie

**Oplossingen:**
1. Verifieer MongoDB container status
2. Check MONGO_URI connection string
3. Test database connectivity
4. Overweeg restore vanuit backup

## ↩️ Rollback Procedures

### Container Image Rollback

```bash
# 1. Vind vorige versie
PREVIOUS_VERSION="v0.5.9"  # Vervang met vorige werkende versie

# 2. Rollback naar vorige versie
az containerapp update \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --image ghcr.io/danny-avila/librechat:$PREVIOUS_VERSION

# 3. Verifieer
az containerapp show \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --query "{status:properties.runningStatus,image:properties.template.containers[0].image}"
```

### Configuratie Rollback

```bash
# 1. Backup huidige configuratie (zie Backup sectie)

# 2. Rollback naar vorige Bicep deployment
az deployment group create \
  --resource-group librechat-secure-rg \
  --template-file bicep/main/main.bicep \
  --parameters @bicep/main/parameters-backup.json \
  --mode Incremental
```

### Database Rollback

Zie [Backup Restore](#backup-restore) sectie.

## 📈 Performance Optimalisatie

### Resource Sizing

Pas resources aan op basis van gebruik:

```bash
# Verhoog resources als nodig
az containerapp update \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --cpu 2.0 \
  --memory 4Gi
```

### Scaling Optimalisatie

```bash
# Pas scaling rules aan
az containerapp update \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --min-replicas 2 \
  --max-replicas 10
```

### Database Optimalisatie

- Monitor MongoDB queries
- Voeg indexes toe waar nodig
- Overweeg MongoDB Atlas voor betere performance (voor grotere deployments)

## 🆘 Ondersteuning & Resources

- **LibreChat Documentatie:** https://docs.librechat.ai
- **Azure Container Apps Docs:** https://docs.microsoft.com/azure/container-apps
- **MongoDB Documentatie:** https://docs.mongodb.com
- **Azure Support:** Via Azure Portal of support plan

## 📝 Onderhoud Logboek

Houd een logboek bij van alle wijzigingen:

| Datum | Type | Beschrijving | Uitgevoerd door |
|-------|------|--------------|-----------------|
| 2024-01-15 | Upgrade | LibreChat v0.6.0 | Admin |
| 2024-01-10 | Backup | Weekelijkse backup | Script |
| 2024-01-05 | Config | API key toegevoegd | Admin |

---

**Belangrijk:** Test alle wijzigingen eerst in een staging omgeving voordat je ze in productie implementeert!


