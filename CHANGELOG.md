# Changelog

Alle belangrijke wijzigingen in dit project worden gedocumenteerd in dit bestand.

Het format is gebaseerd op [Keep a Changelog](https://keepachangelog.com/nl/1.0.0/),
en dit project volgt [Semantic Versioning](https://semver.org/lang/nl/).

## [Unreleased]

### Toegevoegd
- Initiële implementatie van LibreChat Secure
- Bicep templates voor Azure Container Apps infrastructure
- Azure AD / OpenID Connect authenticatie integratie
- MongoDB container configuratie
- Deployment scripts (deploy.sh, setup-aad.sh)
- Upgrade scripts (upgrade.sh)
- Uitgebreide Nederlandse documentatie
- Security best practices implementatie
- Key Vault integratie voor secret management
- Log Analytics integratie voor monitoring

### Beveiliging
- Azure AD authenticatie via OpenID Connect
- Key Vault voor alle secrets
- HTTPS-only configuratie
- Network isolation voor MongoDB
- Private endpoints support (configureerbaar)
- TLS 1.2+ enforcement

### Documentatie
- Installatie gids (docs/installatie/README.md)
- Configuratie gids (docs/configuratie/README.md)
- Onderhoud & upgrades gids (docs/onderhoud/README.md)
- Beveiligingsgids (docs/beveiliging.md)
- Contributing guide (CONTRIBUTING.md)

## [1.0.0] - 2024-01-XX

### Toegevoegd
- Eerste release van LibreChat Secure
- Complete Infrastructure as Code implementatie
- Production-ready configuratie
- Nederlandse documentatie

---

## Types van Wijzigingen

- **Toegevoegd** voor nieuwe features
- **Gewijzigd** voor wijzigingen in bestaande functionaliteit
- **Vervangen** voor verwijderde functionaliteit
- **Beveiliging** voor security gerelateerde fixes
- **Documentatie** voor documentatie updates


