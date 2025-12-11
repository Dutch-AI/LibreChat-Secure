# LibreChat Secure - Azure Container Solution

Een beveiligde, containerized LibreChat implementatie voor Microsoft Azure met Azure Active Directory authenticatie, geïmplementeerd via Bicep templates.

## 🎯 Overzicht

Deze oplossing biedt een volledig geautomatiseerde, beveiligde implementatie van LibreChat op Azure Container Apps met:

- ✅ Azure Active Directory (AAD) authenticatie via OpenID Connect
- ✅ **Optionele Azure OpenAI integratie** (automatisch gedeployed en geconfigureerd)
- ✅ Gecontainerized architectuur met Docker
- ✅ Infrastructuur als Code via Bicep
- ✅ Beveiligde configuraties met Managed Identities
- ✅ Eenvoudige upgrades en onderhoud
- ✅ Uitgebreide Nederlandse documentatie

## 📁 Project Structuur

```
.
├── bicep/                 # Bicep templates voor Azure infrastructuur
│   ├── main/             # Hoofd deployment templates
│   └── modules/          # Herbruikbare modules
├── config/               # Configuratie bestanden
│   ├── librechat/       # LibreChat configuratie
│   └── secrets/         # Secret templates (.gitignore)
├── docs/                 # Nederlandse documentatie
│   ├── installatie/     # Installatie instructies
│   ├── configuratie/    # Configuratie gids
│   └── onderhoud/       # Upgrade en onderhoud gids
└── scripts/              # Deployment en upgrade scripts
    ├── deploy/          # Deployment scripts
    └── upgrade/         # Upgrade scripts
```

## 🚀 Quick Start

### Vereisten

1. Azure CLI geïnstalleerd en geconfigureerd
2. Bicep CLI (geïntegreerd in Azure CLI)
3. Docker (voor lokale ontwikkeling)
4. Azure subscription met rechten voor:
   - Resource Groups
   - Container Apps
   - Azure Active Directory
   - Storage Accounts
   - Key Vault

### Snelle Installatie

```bash
# 1. Login op Azure
az login

# 2. Installeer/upgrade Bicep
az bicep upgrade

# 3. Voer deployment script uit
cd scripts/deploy
./deploy.sh
```

Voor gedetailleerde installatie-instructies, zie [docs/installatie/README.md](docs/installatie/README.md)

## 📚 Documentatie

- [Installatie Gids](docs/installatie/README.md) - Complete installatie instructies
- [Configuratie Gids](docs/configuratie/README.md) - Uitgebreide configuratie opties
- [Onderhoud & Upgrades](docs/onderhoud/README.md) - Upgrade procedures en onderhoud

## 🔒 Beveiliging

Deze oplossing implementeert meerdere beveiligingslagen:

- **Azure Active Directory** authenticatie
- **Managed Identities** voor veilige resource toegang
- **HTTPS/TLS** voor alle communicatie
- **Private endpoints** en netwerk isolatie
- **Key Vault** voor secret management
- **Network Security Groups** voor netwerkbeveiliging

## 🔄 Upgrades

Zie [docs/onderhoud/README.md](docs/onderhoud/README.md) voor upgrade instructies.

## 📝 Licentie

Deze implementatie gebruikt LibreChat (zie [LibreChat licentie](https://github.com/danny-avila/LibreChat)).

## 🤝 Ondersteuning

Voor vragen en problemen, raadpleeg de documentatie in de `docs/` directory.

