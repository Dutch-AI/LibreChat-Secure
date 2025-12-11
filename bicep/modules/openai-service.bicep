@description('Naam van de Azure OpenAI service')
param name string

@description('Azure regio')
param location string = resourceGroup().location

@description('Key Vault naam voor secret opslag')
param keyVaultName string

@description('Key Vault URI voor secret references')
param keyVaultUri string

@description('Model naam voor deployment')
param modelName string

@description('Model deployment naam')
param deploymentName string

@description('Model versie (bijv. 0613, 1106, etc.)')
param modelVersion string

@description('Data zone voor de model deployment (bijv. DataZoneStandard)')
param modelZone string = 'DataZoneStandard'

@description('Model deployment capacity in tokens (min: 1, max: 1000000)')
param modelCapacity int = 1000

@description('Sku voor de Cognitive Services account')
param skuName string = 'S0'

// Azure OpenAI Cognitive Services Account
resource openAiAccount 'Microsoft.CognitiveServices/accounts@2023-05-01' = {
  name: name
  location: location
  kind: 'OpenAI'
  sku: {
    name: skuName
  }
  properties: {
    apiProperties: {
      statisticsEnabled: false
    }
    customSubDomainName: name
    publicNetworkAccess: 'Enabled'
    networkAcls: {
      defaultAction: 'Allow'
    }
  }
}

// Model Deployment
resource modelDeployment 'Microsoft.CognitiveServices/accounts/deployments@2023-05-01' = {
  name: deploymentName
  parent: openAiAccount
  properties: {
    model: {
      format: 'OpenAI'
      name: modelName
      version: modelVersion
    }
    raiPolicyName: 'Microsoft.Default'
    versionUpgradeOption: 'OnceNewDefaultVersionAvailable'
  }
  sku: {
    name: modelZone
    capacity: modelCapacity
  }
}

// API Key opslaan in Key Vault
// Note: De API key wordt opgehaald via listKeys() en opgeslagen
// We gebruiken de volledige resource path omdat parent alleen directe references ondersteunt
resource apiKeySecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: '${keyVaultName}/AzureOpenAI-API-Key'
  properties: {
    value: openAiAccount.listKeys().key1
    attributes: {
      enabled: true
    }
  }
}

// Endpoint URL opslaan in Key Vault
resource endpointSecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: '${keyVaultName}/AzureOpenAI-Endpoint'
  properties: {
    value: openAiAccount.properties.endpoint
    attributes: {
      enabled: true
    }
  }
}

// Key Vault vaultUri eindigt altijd met een trailing slash
// Formaat: https://vault.vault.azure.net/secrets/secret-name (zonder trailing slash aan het einde)
output accountName string = openAiAccount.name
output endpoint string = openAiAccount.properties.endpoint
output deploymentName string = deploymentName
output apiKeySecretName string = 'AzureOpenAI-API-Key'
output endpointSecretName string = 'AzureOpenAI-Endpoint'
output apiKeySecretUri string = '${keyVaultUri}secrets/AzureOpenAI-API-Key'
output endpointSecretUri string = '${keyVaultUri}secrets/AzureOpenAI-Endpoint'

