# Project Structuur - LibreChat Secure

Overzicht van de project structuur en bestandsorganisatie.

## 📁 Directory Structuur

```
LibreChat-Secure/
│
├── bicep/                          # Infrastructure as Code (Bicep)
│   ├── main/
│   │   ├── main.bicep             # Hoofd deployment template
│   │   └── parameters.json        # Deployment parameters
│   └── modules/                    # Herbruikbare Bicep modules
│       ├── container-app-env.bicep      # Container Apps Environment
│       ├── key-vault.bicep               # Azure Key Vault
│       ├── librechat-container.bicep    # LibreChat container app
│       ├── log-analytics.bicep          # Log Analytics Workspace
│       ├── mongodb-container.bicep      # MongoDB container
│       └── storage-account.bicep        # Azure Storage Account
│
├── config/                         # Configuratie bestanden
│   ├── librechat/
        └── librechat.yaml                # LibreChat configuration
        └── librechat_azure_openai.yaml   # LibreChat Azure OpenAI Specific configuration
│   │   └── openid-config.json.example  # OpenID Connect configuratie
│   └── secrets/                   # Secret templates (gitignored)
│
├── docs/                           # Nederlandse documentatie
│   ├── installatie/
│   │   └── README.md              # Installatie gids
│   ├── configuratie/
│   │   └── README.md              # Configuratie gids
│   ├── onderhoud/
│   │   └── README.md              # Onderhoud & upgrades
│   └── beveiliging.md             # Beveiligingsgids
│
├── scripts/                        # Deployment en onderhoud scripts
│   ├── deploy/
│   │   ├── deploy.sh              # Hoofd deployment script
│   │   └── setup-aad.sh           # Azure AD setup script
│   └── upgrade/
│       └── upgrade.sh             # Upgrade script
│
├── .gitignore                     # Git ignore regels
├── README.md                      # Hoofd README
├── QUICKSTART.md                  # Snelle start gids
├── CONTRIBUTING.md                # Bijdrage gids
├── CHANGELOG.md                   # Wijzigingslogboek
├── LICENSE                        # Licentie
└── PROJECT_STRUCTURE.md           # Dit bestand
```

## 📄 Belangrijkste Bestanden

### Bicep Templates

#### `bicep/main/main.bicep`
- Hoofd deployment template
- Orchestreert alle modules
- Definieert parameters en outputs

#### `bicep/modules/librechat-container.bicep`
- LibreChat container app configuratie
- Azure AD / OpenID Connect integratie
- Environment variables en scaling configuratie

#### `bicep/modules/mongodb-container.bicep`
- MongoDB container configuratie
- Database initialisatie
- Internal networking setup

#### `bicep/modules/key-vault.bicep`
- Azure Key Vault voor secret management
- RBAC configuratie
- Network access policies

#### `bicep/modules/storage-account.bicep`
- Azure Storage Account
- File shares voor persistente data
- TLS en network configuratie

#### `bicep/modules/container-app-env.bicep`
- Container Apps Environment
- Log Analytics integratie
- Network configuratie

#### `bicep/modules/log-analytics.bicep`
- Log Analytics Workspace
- Log retention configuratie
- Query en monitoring setup

### Scripts

#### `scripts/deploy/deploy.sh`
- Volledige Azure deployment
- Validatie en error handling
- Output management

#### `scripts/deploy/setup-aad.sh`
- Azure AD App Registration
- Client secret generatie
- API permissions configuratie

#### `scripts/upgrade/upgrade.sh`
- Container image upgrades
- Version management
- Rollback support

### Documentatie

#### `docs/installatie/README.md`
- Stap-voor-stap installatie
- Vereisten en voorbereiding
- Probleemoplossing

#### `docs/configuratie/README.md`
- Alle configuratie opties
- AI provider setup
- Beveiligingsinstellingen

#### `docs/onderhoud/README.md`
- Upgrade procedures
- Backup strategieën
- Monitoring setup

#### `docs/beveiliging.md`
- Security best practices
- Compliance informatie
- Incident response

## 🔄 Workflow

### Nieuwe Deployment

1. **Voorbereiding**
   - Run `scripts/deploy/setup-aad.sh`
   - Configureer `bicep/main/parameters.json`

2. **Deployment**
   - Run `scripts/deploy/deploy.sh`
   - Wacht op completion

3. **Post-Deployment**
   - Configureer redirect URI
   - Test authenticatie
   - Configureer AI providers

### Upgrade

1. **Backup** (optioneel maar aanbevolen)
2. **Run** `scripts/upgrade/upgrade.sh <version>`
3. **Verifieer** applicatie status

### Configuratie Wijzigingen

1. **Pas Bicep templates aan**
2. **Update parameters.json**
3. **Run** `az deployment group create` met `--mode Incremental`
4. **Verifieer** wijzigingen

## 📦 Dependencies

### Azure Services

- Azure Container Apps
- Azure Container Apps Environment
- Azure Key Vault
- Azure Storage Account
- Azure Log Analytics
- Azure Active Directory

### External Dependencies

- LibreChat Docker Image: `ghcr.io/danny-avila/librechat`
- MongoDB Docker Image: `mongo:7.0`

## 🔐 Security Considerations

### Secrets Management

- **No Hardcoded Secrets**: Alle secrets via parameters of Key Vault
- **Key Vault Integration**: Voor productie secrets
- **Secure Parameters**: Bicep `@secure()` decorator

### Network Security

- **HTTPS Only**: Alle externe communicatie
- **Internal Networking**: MongoDB niet publiek bereikbaar
- **Private Endpoints**: Optioneel voor extra beveiliging

### Access Control

- **Azure AD**: Voor alle authenticatie
- **RBAC**: Voor resource toegang
- **Managed Identities**: Voor resource-to-resource auth

## 🧪 Testing

### Lokale Validatie

```bash
# Bicep syntax check
az bicep build --file bicep/main/main.bicep

# Parameter validation
az deployment group validate \
  --resource-group test-rg \
  --template-file bicep/main/main.bicep \
  --parameters @bicep/main/parameters.json
```

### Deployment Testing

Gebruik een test resource group voor validatie:

```bash
RESOURCE_GROUP="librechat-test-rg" ./scripts/deploy/deploy.sh
```

## 📝 Best Practices

1. **Version Control**: Alle Bicep templates in Git
2. **Parameters**: Gebruik parameters.json, geen hardcoded values
3. **Modules**: Herbruikbare modules voor consistentie
4. **Documentation**: Update docs bij wijzigingen
5. **Testing**: Test in dev/test omgeving eerst
6. **Secrets**: Nooit committen naar Git
7. **Backup**: Regelmatige backups van configuratie

## 🆘 Troubleshooting

### Common Issues

1. **Bicep Deployment Errors**
   - Check Azure CLI login: `az account show`
   - Verify parameters.json heeft geen placeholders
   - Check resource naming (moet uniek zijn)

2. **Container Start Issues**
   - Check logs: `az containerapp logs show`
   - Verify environment variables
   - Check MongoDB connectivity

3. **Authentication Errors**
   - Verify redirect URI in Azure AD
   - Check OPENID_CONFIG format
   - Verify API permissions en consent

### Debug Commands

```bash
# Deployment status
az deployment group show --resource-group librechat-secure-rg --name <deployment-name>

# Container status
az containerapp show --name lc-app --resource-group librechat-secure-rg

# Logs
az containerapp logs show --name lc-app --resource-group librechat-secure-rg --tail 100

# Key Vault secrets
az keyvault secret list --vault-name <vault-name>
```

## 📚 Resources

- [Azure Bicep Documentation](https://docs.microsoft.com/azure/azure-resource-manager/bicep/)
- [Azure Container Apps](https://docs.microsoft.com/azure/container-apps)
- [LibreChat Documentation](https://docs.librechat.ai)
- [Azure AD OAuth/OIDC](https://docs.microsoft.com/azure/active-directory/develop/)

---

**Laatste Update**: 2024-01-XX


