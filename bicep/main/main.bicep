@description('De Azure regio waar resources worden geïmplementeerd')
param location string = resourceGroup().location

@description('Het prefix voor alle resource namen')
param resourcePrefix string = 'lc'

@description('Versie van LibreChat container image')
param librechatImageTag string = 'latest'

@description('Azure AD Tenant ID voor authenticatie')
param tenantId string

@description('Azure AD App Registration Client ID')
param clientId string

@description('Azure AD App Registration Client Secret (Key Vault reference)')
@secure()
param clientSecret string

@description('Gebruikers/groepen die toegang hebben (space-separated object IDs)')
param allowedUsersAndGroups array = []

@description('Of publieke toegang is toegestaan (false = alleen privé endpoints)')
param allowPublicAccess bool = false

@description('Of Azure OpenAI service moet worden gedeployed (true = deploy Azure OpenAI)')
param deployAzureOpenAI bool = false

@description('Azure OpenAI model naam (bijv. gpt-4, gpt-35-turbo)')
param openAIModelName string = 'gpt-4'

@description('Azure OpenAI deployment naam')
param openAIDeploymentName string = 'gpt-4'

@description('Azure OpenAI model versie (bijv. 0613, 1106)')
param openAIModelVersion string = '0613'

@description('Azure OpenAI Data zone (DataZoneStandard of GlobalStandard)')
param openAIModelZone string = 'DataZoneStandard'

@description('Azure OpenAI model capacity in tokens (min: 1, max: 1000000)')
param openAIModelCapacity int = 1000

@description('Domain Client URL (optioneel, wordt automatisch ingesteld bij updates)')
param domainClient string = ''

@description('Domain Server URL (optioneel, wordt automatisch ingesteld bij updates)')
param domainServer string = ''

@description('Naam van de applicatie')
param applicationName string

@description('Azure OpenAI API versie (bijv. 2024-12-01-preview)')
param openAIAPIVersion string = '2024-12-01-preview'

// Variabelen
var containerAppName = '${resourcePrefix}-app'
var containerAppEnvironmentName = '${resourcePrefix}-env'
var logAnalyticsWorkspaceName = '${resourcePrefix}-logs'
var storageAccountName = '${resourcePrefix}${uniqueString(resourceGroup().id)}'
var keyVaultName = '${resourcePrefix}-kvault-${uniqueString(resourceGroup().id)}'
var cosmosDbAccountName = '${resourcePrefix}-cosmos-${uniqueString(resourceGroup().id)}'
var vnetName = '${resourcePrefix}-vnet'

// Modules importeren
module virtualNetwork '../modules/virtual-network.bicep' = {
  name: 'virtualNetwork'
  params: {
    name: vnetName
    location: location
  }
}

module logAnalytics '../modules/log-analytics.bicep' = {
  name: 'logAnalytics'
  params: {
    name: logAnalyticsWorkspaceName
    location: location
  }
}

module keyVault '../modules/key-vault.bicep' = {
  name: 'keyVault'
  params: {
    name: keyVaultName
    location: location
    tenantId: tenantId
  }
}

module storageAccount '../modules/storage-account.bicep' = {
  name: 'storageAccount'
  params: {
    name: storageAccountName
    location: location
    allowPublicAccess: allowPublicAccess
  }
}

module containerAppEnvironment '../modules/container-app-env.bicep' = {
  name: 'containerAppEnvironment'
  params: {
    name: containerAppEnvironmentName
    location: location
    logAnalyticsCustomerId: logAnalytics.outputs.customerId
    logAnalyticsSharedKey: logAnalytics.outputs.primarySharedKey
    infrastructureSubnetId: virtualNetwork.outputs.containerAppsSubnetId
  }
}

module cosmosDb '../modules/cosmosdb-mongodb.bicep' = {
  name: 'cosmosDb'
  params: {
    accountName: cosmosDbAccountName
    location: location
    databaseName: 'librechat'
    maxThroughput: 1000 // Goedkope optie: minimaal autoscale throughput
  }
}

// LibreChat secrets in Key Vault
var mongoUri = cosmosDb.outputs.connectionString
var openIdConfig = '{"PROVIDER_NAME":"Azure AD","CLIENT_ID":"${clientId}","CLIENT_SECRET":"${clientSecret}","ISSUER":"https://login.microsoftonline.com/${tenantId}/v2.0","AUTHORIZATION_URL":"https://login.microsoftonline.com/${tenantId}/oauth2/v2.0/authorize","TOKEN_URL":"https://login.microsoftonline.com/${tenantId}/oauth2/v2.0/token","USERINFO_URL":"https://graph.microsoft.com/oidc/userinfo","SCOPES":"openid profile email","USERNAME_CLAIM":"preferred_username","EMAIL_CLAIM":"email"}'

module librechatSecrets '../modules/librechat-secrets.bicep' = {
  name: 'librechatSecrets'
  params: {
    keyVaultName: keyVault.outputs.vaultName
    keyVaultUri: keyVault.outputs.vaultUri
    mongoUri: mongoUri
    openIdConfig: openIdConfig
    clientSecret: clientSecret
  }
}

// LibreChat configuratie bestanden (YAML)
module librechatConfig '../modules/librechat-config.bicep' = {
  name: 'librechatConfig'
  params: {
    keyVaultName: keyVault.outputs.vaultName
    keyVaultUri: keyVault.outputs.vaultUri
    deployAzureOpenAI: deployAzureOpenAI
    azureOpenAIEndpoint: deployAzureOpenAI ? openAI.outputs.endpoint : ''
    azureOpenAIDeploymentName: deployAzureOpenAI ? openAI.outputs.deploymentName : ''
    azureOpenAIModelName: openAIModelName
    azureOpenAIAPIVersion: openAIAPIVersion
  }
  dependsOn: deployAzureOpenAI ? [
    keyVault
    openAI
  ] : [
    keyVault
  ]
}

// Private Endpoint voor Key Vault (gebruikt apart subnet voor Private Endpoints)
module keyVaultPrivateEndpoint '../modules/key-vault-private-endpoint.bicep' = {
  name: 'keyVaultPrivateEndpoint'
  params: {
    keyVaultId: keyVault.outputs.vaultId
    keyVaultName: keyVault.outputs.vaultName
    subnetId: virtualNetwork.outputs.privateEndpointsSubnetId
    vnetId: virtualNetwork.outputs.vnetId
    location: location
  }
}

// Optionele Azure OpenAI deployment
var openAIServiceName = '${resourcePrefix}-oai-${uniqueString(resourceGroup().id)}'
module openAI '../modules/openai-service.bicep' = if (deployAzureOpenAI) {
  name: 'openAI'
  params: {
    name: openAIServiceName
    location: location
    keyVaultName: keyVault.outputs.vaultName
    keyVaultUri: keyVault.outputs.vaultUri
    modelName: openAIModelName
    deploymentName: openAIDeploymentName
    modelVersion: openAIModelVersion
    modelZone: openAIModelZone
    modelCapacity: openAIModelCapacity
  }
}

module librechat '../modules/librechat-container.bicep' = {
  name: 'librechat'
  params: {
    name: containerAppName
    environmentId: containerAppEnvironment.outputs.environmentId
    location: location
    imageTag: librechatImageTag
    allowedUsersAndGroups: allowedUsersAndGroups
    deployAzureOpenAI: deployAzureOpenAI
    keyVaultName: keyVault.outputs.vaultName
    mongoUriSecretName: 'LibreChat-MongoDB-URI'
    openIdConfigSecretName: 'LibreChat-OpenID-Config'
    clientSecretSecretName: 'LibreChat-AAD-Client-Secret'
    librechatYamlSecretName: librechatConfig.outputs.yamlSecretName
    tenantId: tenantId
    clientId: clientId
    domainClient: domainClient
    domainServer: domainServer
    credsKeySecretName: librechatSecrets.outputs.credsKeySecretName
    credsIvSecretName: librechatSecrets.outputs.credsIvSecretName
    // Note: BCP318 warnings are expected here - openAI module is guaranteed to exist when deployAzureOpenAI is true
    openAIApiKeySecretName: deployAzureOpenAI ? openAI.outputs.apiKeySecretName : ''
    openAIEndpointSecretName: deployAzureOpenAI ? openAI.outputs.endpointSecretName : ''
    openAIDeploymentName: deployAzureOpenAI ? openAI.outputs.deploymentName : ''
    applicationName: applicationName
  }
}

// Outputs
output containerAppUrl string = librechat.outputs.fqdn
output containerAppName string = containerAppName
output keyVaultName string = keyVault.outputs.vaultName
output storageAccountName string = storageAccount.outputs.name
output cosmosDbAccountName string = cosmosDb.outputs.accountName
output cosmosDbEndpoint string = cosmosDb.outputs.endpoint
output logAnalyticsWorkspaceId string = logAnalytics.outputs.workspaceId
// Note: BCP318 warnings are expected here - openAI module is guaranteed to exist when deployAzureOpenAI is true
output azureOpenAIEndpoint string = deployAzureOpenAI ? openAI.outputs.endpoint : ''
output azureOpenAIDeploymentName string = deployAzureOpenAI ? openAI.outputs.deploymentName : ''

