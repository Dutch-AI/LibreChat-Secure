@description('Naam van de Key Vault')
param name string

@description('Azure regio')
param location string = resourceGroup().location

@description('Azure AD Tenant ID')
param tenantId string

// Key Vault met beveiligingsinstellingen
resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: name
  location: location
  properties: {
    tenantId: tenantId
    sku: {
      name: 'standard'
      family: 'A'
    }
    enabledForDeployment: false
    enabledForTemplateDeployment: true
    enabledForDiskEncryption: false
    enableRbacAuthorization: true
    publicNetworkAccess: 'Disabled' // Disabled voor Private Endpoint gebruik
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
    }
    accessPolicies: []
  }
}

// Note: Role assignments moeten handmatig worden ingesteld na deployment
// Gebruik: az role assignment create --scope <vault-id> --role "Key Vault Secrets Officer" --assignee <user-principal-id>

output vaultId string = keyVault.id
output vaultName string = keyVault.name
output vaultUri string = keyVault.properties.vaultUri

