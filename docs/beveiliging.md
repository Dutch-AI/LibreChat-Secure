# Beveiligingsgids - LibreChat Secure

Deze gids beschrijft alle beveiligingsmaatregelen die zijn geïmplementeerd in LibreChat Secure.

## 🔒 Beveiligingslaag Overzicht

LibreChat Secure implementeert een gelaagde beveiligingsaanpak:

1. **Authenticatie & Autorisatie**
2. **Netwerkbeveiliging**
3. **Data encryptie**
4. **Secret management**
5. **Access control**
6. **Monitoring & Auditing**

## 🔐 Authenticatie & Autorisatie

### Azure Active Directory (AAD) Integratie

#### OpenID Connect Implementatie

- **Provider**: Microsoft Azure AD
- **Protocol**: OAuth 2.0 / OpenID Connect
- **Token Type**: JWT (JSON Web Tokens)
- **Scopes**: `openid profile email`

#### Beveiligingskenmerken

✅ **Single Sign-On (SSO)**: Gebruikers loggen in met hun Azure AD account
✅ **Multi-Factor Authentication (MFA)**: Ondersteunt Azure AD MFA policies
✅ **Conditional Access**: Werkt met Azure AD Conditional Access policies
✅ **Token Refresh**: Automatische token refresh voor sessiebeheer
✅ **Secure Token Storage**: Tokens worden veilig opgeslagen (niet in localStorage)

#### Toegangsbeperkingen

Configureer specifieke gebruikers/groepen in `parameters.json`:

```json
{
  "allowedUsersAndGroups": {
    "value": [
      "user-object-id-1",
      "group-object-id-1"
    ]
  }
}
```

**Best Practice**: Gebruik Azure AD groepen voor toegangsbeheer in plaats van individuele gebruikers.

#### API Permissions

De App Registration vereist minimaal:
- `User.Read` (delegated) - Voor gebruikersprofiel
- `email` (delegated) - Voor e-mailadres
- `profile` (delegated) - Voor profielinformatie

### Registratiebeperkingen

- **ALLOW_REGISTRATION**: Standaard `false`
  - Voorkomt dat gebruikers zichzelf kunnen registreren
  - Alleen Azure AD gebruikers met toegang kunnen inloggen

- **ALLOW_SOCIAL_LOGIN**: Standaard `false`
  - Alleen Azure AD authenticatie is toegestaan
  - Voorkomt onbevoegde toegang via externe providers

## 🌐 Netwerkbeveiliging

### Container Apps Environment

#### Ingress Beveiliging

- **HTTPS Only**: Alle externe toegang via HTTPS
- **TLS 1.2 Minimum**: Moderne TLS versies
- **Wildcard Certificate**: Automatisch beheerd door Azure
- **No Insecure Traffic**: `allowInsecure: false`

#### Internal Networking

- **MongoDB**: Alleen intern bereikbaar binnen Container Apps Environment
- **No Public Endpoints**: MongoDB heeft geen externe toegang
- **Network Isolation**: Containers geïsoleerd binnen environment

### Private Endpoints (Aanbevolen)

Voor productie-omgevingen, schakel private endpoints in:

```json
{
  "allowPublicAccess": {
    "value": false
  }
}
```

**Voordelen**:
- Geen publieke IP addresses
- Traffic blijft binnen Azure backbone
- Extra netwerk isolatie
- Compliance vereisten (GDPR, HIPAA, etc.)

### Network Security Groups (NSG)

Wanneer Virtual Network integratie wordt gebruikt:
- Configureer NSG rules voor specifieke netwerk segmenten
- Limiteer inbound/outbound traffic
- Implementeer firewall rules

### DDoS Protection

Azure Container Apps zijn automatisch beschermd door:
- Azure DDoS Protection Standard (optioneel upgraden)
- Rate limiting via Azure Front Door
- Automatic traffic filtering

## 🔐 Data Encryptie

### In Transit

✅ **TLS 1.2+**: Alle communicatie versleuteld
✅ **HTTPS Only**: Geen onversleutelde HTTP toegestaan
✅ **Database Connections**: MongoDB gebruikt TLS voor versleutelde verbindingen

### At Rest

✅ **Azure Storage**: Automatisch versleuteld met Azure Storage Service Encryption (SSE)
✅ **Key Vault**: Secrets versleuteld met Azure Key Vault encryption
✅ **MongoDB Data**: Container storage versleuteld door Azure

### Encryptie Keys

- **Azure Managed Keys**: Standaard voor alle Azure services
- **Customer Managed Keys (CMK)**: Optioneel voor extra controle
- **Key Rotation**: Automatisch beheerd door Azure

## 🔑 Secret Management

### Azure Key Vault

Alle gevoelige informatie wordt opgeslagen in Azure Key Vault:

#### Geïmplementeerde Secrets

1. **AAD Client Secret**: Azure AD App Registration secret
2. **MongoDB Password**: Automatisch gegenereerd secure password
3. **AI Provider Keys**: Optioneel voor OpenAI, Anthropic, etc.
4. **JWT Secrets**: Voor token signing (indien geconfigureerd)

#### Key Vault Beveiliging

✅ **RBAC Authorization**: Role-based access control
✅ **Network Restrictions**: Standaard deny, alleen Azure Services bypass
✅ **Soft Delete**: Verwijderde secrets kunnen worden hersteld
✅ **Purge Protection**: Voorkomt permanent verwijderen
✅ **Access Logging**: Alle access wordt gelogd voor auditing

#### Secret Referenties

Secrets worden veilig gerefereerd via environment variables:

```bash
@Microsoft.KeyVault(SecretUri=https://vault-name.vault.azure.net/secrets/secret-name/)
```

**Voordelen**:
- Secrets nooit in plain text in containers
- Automatische rotation support
- Centralized secret management
- Access auditing

### Environment Variables Beveiliging

- **Sensitive Data**: Altijd via Key Vault secrets
- **No Hardcoded Secrets**: Alle secrets via parameters of Key Vault
- **Secure Parameters**: Bicep `@secure()` decorator voor parameters

## 👥 Access Control

### Azure RBAC

#### Resource Level Permissions

Minst benodigde rechten principe:
- **Contributor**: Voor deployments
- **Key Vault Secrets User**: Voor secret access
- **Container Apps Contributor**: Voor container beheer

#### Managed Identities (Aanbevolen)

Voor automatische resource-to-resource authenticatie:

```bicep
identity: {
  type: 'SystemAssigned'
}
```

**Voordelen**:
- Geen credentials nodig
- Automatische rotation
- Minder secret management overhead

### Container App Permissions

- **Managed Identity**: Voor toegang tot Azure resources
- **No Service Principal Secrets**: Voorkomt credential sprawl

## 📊 Monitoring & Auditing

### Log Analytics

Alle activiteiten worden gelogd:

✅ **Application Logs**: LibreChat applicatie logs
✅ **Container Logs**: Container runtime logs
✅ **Access Logs**: HTTP request/response logs
✅ **Error Logs**: Exception en error tracking

### Azure Monitor

- **Metrics**: Performance en health metrics
- **Alerts**: Proactieve security alerts
- **Dashboards**: Centralized monitoring

### Security Logging

#### Key Vault Audit Logs

```bash
# Key Vault access logs bekijken
az monitor activity-log list \
  --resource-group librechat-secure-rg \
  --resource-type Microsoft.KeyVault/vaults
```

#### Container App Logs

```bash
# Authenticatie gerelateerde logs
az containerapp logs show \
  --name lc-app \
  --resource-group librechat-secure-rg \
  --filter "auth"
```

### Incident Response

1. **Detectie**: Via Azure Monitor alerts
2. **Investigatie**: Log Analytics queries
3. **Mitigatie**: Automatische scaling, container restart
4. **Reporting**: Security incident logs

## 🛡️ Security Best Practices

### Deployment Security

1. ✅ **No Secrets in Code**: Alle secrets via Key Vault of parameters
2. ✅ **Least Privilege**: Minimale benodigde permissions
3. ✅ **Infrastructure as Code**: Bicep templates voor consistentie
4. ✅ **Version Control**: Git met secrets in .gitignore
5. ✅ **Code Reviews**: Review alle Bicep wijzigingen

### Runtime Security

1. ✅ **Regular Updates**: Houd container images up-to-date
2. ✅ **Vulnerability Scanning**: Scan container images regelmatig
3. ✅ **Network Segmentation**: Isolate services waar mogelijk
4. ✅ **Rate Limiting**: Configureer rate limits voor API endpoints
5. ✅ **Input Validation**: LibreChat valideert alle user input

### Compliance

#### GDPR

✅ **Data Residency**: Kies Azure regio binnen EU
✅ **Data Encryption**: At rest en in transit
✅ **Access Logs**: Audit trail voor data access
✅ **Data Deletion**: Procedures voor data verwijdering

#### ISO 27001

✅ **Access Controls**: RBAC en MFA
✅ **Encryption**: TLS en at-rest encryption
✅ **Monitoring**: Comprehensive logging
✅ **Incident Response**: Defined procedures

## 🔍 Security Checklist

### Pre-Deployment

- [ ] Alle secrets in Key Vault (geen hardcoded secrets)
- [ ] Azure AD App Registration correct geconfigureerd
- [ ] Redirect URI ingesteld in Azure AD
- [ ] API permissions geconfigureerd en admin consent gegeven
- [ ] Network security rules geconfigureerd
- [ ] Access controls (users/groups) ingesteld

### Post-Deployment

- [ ] HTTPS werkt correct
- [ ] Azure AD authenticatie getest
- [ ] Key Vault access policies gecontroleerd
- [ ] Log Analytics logging werkt
- [ ] Alerts geconfigureerd
- [ ] Backup procedures getest

### Regelmatig Onderhoud

- [ ] Container images up-to-date (security patches)
- [ ] Key Vault secrets rotation check
- [ ] Access reviews (verwijder oude toegang)
- [ ] Security logs review
- [ ] Vulnerability scanning
- [ ] Penetration testing (optioneel)

## 🚨 Security Incident Response

### Stappen Plan

1. **Isolate**: Schaal container naar 0 replicas indien nodig
2. **Investigate**: Analyseer logs in Log Analytics
3. **Remediate**: Pas security configuratie aan
4. **Verify**: Test dat beveiliging werkt
5. **Document**: Log incident en oplossing
6. **Notify**: Informeer stakeholders indien nodig

### Noodcontacten

- **Azure Support**: Via Azure Portal
- **Security Team**: [Internal contact]
- **Compliance Officer**: [Internal contact]

## 📚 Aanvullende Resources

- [Azure Container Apps Security](https://docs.microsoft.com/azure/container-apps/security)
- [Azure Key Vault Best Practices](https://docs.microsoft.com/azure/key-vault/general/best-practices)
- [Azure AD Security](https://docs.microsoft.com/azure/active-directory/fundamentals/security-best-practices)
- [LibreChat Security](https://docs.librechat.ai/install/configuration/security)

---

**Belangrijk**: Security is een continu proces. Review en update deze maatregelen regelmatig!


