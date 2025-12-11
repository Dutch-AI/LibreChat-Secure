@description('Naam van het Storage Account (moet uniek zijn)')
param name string

@description('Azure regio')
param location string = resourceGroup().location

@description('Of publieke toegang is toegestaan')
param allowPublicAccess bool = false

resource storageAccount 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: name
  location: location
  kind: 'StorageV2'
  sku: {
    name: 'Standard_LRS'
  }
  properties: {
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    allowBlobPublicAccess: allowPublicAccess
    allowSharedKeyAccess: true
    defaultToOAuthAuthentication: false
    publicNetworkAccess: allowPublicAccess ? 'Enabled' : 'Disabled'
    accessTier: 'Hot'
  }
}

// File Services
resource fileService 'Microsoft.Storage/storageAccounts/fileServices@2023-01-01' = {
  name: 'default'
  parent: storageAccount
  properties: {}
}

// File Share voor LibreChat data
resource fileShare 'Microsoft.Storage/storageAccounts/fileServices/shares@2023-01-01' = {
  parent: fileService
  name: 'librechat-data'
  properties: {
    accessTier: 'TransactionOptimized'
    shareQuota: 100
  }
}

output name string = storageAccount.name
output id string = storageAccount.id
output primaryEndpoints object = storageAccount.properties.primaryEndpoints


