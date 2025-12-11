# Bijdragen aan LibreChat Secure

Bedankt voor je interesse in het bijdragen aan LibreChat Secure!

## 📋 Inhoudsopgave

1. [Code of Conduct](#code-of-conduct)
2. [Hoe Bijdragen](#hoe-bijdragen)
3. [Development Setup](#development-setup)
4. [Coding Standards](#coding-standards)
5. [Pull Request Proces](#pull-request-proces)

## 📜 Code of Conduct

We verwachten dat alle bijdragers respectvol en professioneel zijn. Houd rekening met:

- Constructieve feedback geven en ontvangen
- Verschillende standpunten en ervaringen respecteren
- Elegant fouten accepteren en helpen verbeteren
- Focus op wat het beste is voor de community

## 🤝 Hoe Bijdragen

### Bug Reports

1. Check of de bug al gerapporteerd is in de Issues
2. Maak een nieuwe issue aan met:
   - Duidelijke titel
   - Beschrijving van het probleem
   - Stappen om te reproduceren
   - Verwacht gedrag vs. actueel gedrag
   - Environment details (Azure regio, versies, etc.)

### Feature Requests

1. Check of het feature al is aangevraagd
2. Maak een issue aan met:
   - Use case beschrijving
   - Voorgestelde oplossing
   - Alternatieven overwogen
   - Impact op bestaande functionaliteit

### Code Contributions

1. Fork de repository
2. Maak een feature branch: `git checkout -b feature/amazing-feature`
3. Commit je wijzigingen: `git commit -m 'Add amazing feature'`
4. Push naar de branch: `git push origin feature/amazing-feature`
5. Open een Pull Request

## 💻 Development Setup

### Vereisten

- Azure CLI geïnstalleerd
- Git
- Een Azure subscription voor testing
- Bash shell (Linux, macOS, of WSL op Windows)

### Setup Stappen

```bash
# 1. Clone repository
git clone <repository-url>
cd LibreChat-Secure

# 2. Configureer Azure
az login
az account set --subscription "YOUR_SUBSCRIPTION"

# 3. Test Bicep syntax
az bicep build --file bicep/main/main.bicep

# 4. (Optioneel) Test in development omgeving
cd scripts/deploy
./deploy.sh
```

## 📐 Coding Standards

### Bicep Templates

- **Naming**: camelCase voor variabelen, kebab-case voor resource namen
- **Comments**: Beschrijvende comments in het Nederlands
- **Parameters**: Altijd `@description()` decorator gebruiken
- **Outputs**: Documenteer alle outputs
- **Formatting**: Consistent indentation (2 spaces)

**Voorbeeld:**
```bicep
@description('Beschrijving van de parameter')
param myParameter string

var myVariable = 'value'

resource myResource 'Microsoft.App/containerApps@2023-05-01' = {
  name: 'my-resource-name'
  // ...
}
```

### Shell Scripts

- **Shebang**: Altijd `#!/bin/bash`
- **Error Handling**: `set -e` aan het begin
- **Variables**: Gebruik quotes voor variables
- **Functions**: Gebruik functies voor herbruikbare code
- **Comments**: Leg complexe logica uit

**Voorbeeld:**
```bash
#!/bin/bash
set -e

# Functie beschrijving
my_function() {
  local variable="${1}"
  echo "Processing: ${variable}"
}
```

### Documentatie

- **Markdown**: Gebruik proper Markdown formatting
- **Nederlands**: Alle documentatie in het Nederlands
- **Structuur**: Gebruik duidelijke headers en inhoudsopgave
- **Voorbeelden**: Include praktische code voorbeelden
- **Screenshots**: Voeg screenshots toe waar nuttig

## 🔄 Pull Request Proces

### Voor het Indienen

1. **Sync met main**: `git pull origin main`
2. **Test je wijzigingen**: Voer relevante tests uit
3. **Update documentatie**: Update docs als nodig
4. **Check formatting**: Consistent met bestaande code

### Pull Request Template

Gebruik het volgende format:

```markdown
## Beschrijving
Korte beschrijving van de wijzigingen

## Type Wijziging
- [ ] Bug fix
- [ ] Nieuwe feature
- [ ] Documentatie update
- [ ] Security fix

## Testing
- [ ] Lokaal getest
- [ ] Azure deployment getest
- [ ] Documentatie gecontroleerd

## Checklist
- [ ] Code volgt coding standards
- [ ] Comments toegevoegd waar nodig
- [ ] Documentatie geüpdatet
- [ ] Geen hardcoded secrets
- [ ] Tests uitgevoerd
```

### Review Proces

1. **Automated Checks**: CI/CD checks moeten slagen
2. **Code Review**: Minimaal 1 approver nodig
3. **Testing**: Alle tests moeten slagen
4. **Documentation**: Documentatie moet up-to-date zijn
5. **Merge**: Na approval wordt de PR gemerged

## 🧪 Testing

### Bicep Validation

```bash
# Syntax check
az bicep build --file bicep/main/main.bicep

# Lint check (als geconfigureerd)
az bicep decompile --file bicep/main/main.bicep
```

### Deployment Testing

Test in een development omgeving voordat je een PR indient:

```bash
# Test deployment in dev resource group
RESOURCE_GROUP="librechat-dev-rg" ./scripts/deploy/deploy.sh
```

### Script Testing

```bash
# Test scripts lokaal (zonder echte deployment)
bash -n scripts/deploy/deploy.sh  # Syntax check
```

## 📝 Commit Messages

Gebruik duidelijke, beschrijvende commit messages:

**Goed:**
```
feat: Voeg support toe voor custom domains
fix: Herstel MongoDB connection string encoding
docs: Update installatie gids met nieuwe stappen
```

**Minder goed:**
```
fix stuff
update
changes
```

### Commit Types

- `feat`: Nieuwe feature
- `fix`: Bug fix
- `docs`: Documentatie wijzigingen
- `style`: Formatting, geen code change
- `refactor`: Code refactoring
- `test`: Test toevoegen of wijzigen
- `chore`: Maintenance tasks

## 🐛 Problemen Rapporteren

### Security Issues

**BELANGRIJK**: Rapporteer security vulnerabilities niet publiekelijk. Email direct naar maintainers.

### Bug Reports

Gebruik de GitHub Issues template en include:

1. **Environment Info**:
   - Azure CLI versie
   - Bicep versie
   - Azure regio
   - OS versie

2. **Stappen om te Reproduceren**
3. **Verwacht Gedrag**
4. **Actueel Gedrag**
5. **Logs/Error Messages**
6. **Screenshots** (indien relevant)

## 📚 Resources

- [Azure Bicep Documentation](https://docs.microsoft.com/azure/azure-resource-manager/bicep/)
- [Azure Container Apps Documentation](https://docs.microsoft.com/azure/container-apps)
- [LibreChat Documentation](https://docs.librechat.ai)

## ❓ Vragen?

Als je vragen hebt:
- Open een GitHub Discussion
- Check bestaande Issues
- Lees de documentatie in `docs/`

Bedankt voor je bijdrage! 🎉


