@description('Key Vault naam')
param keyVaultName string

@description('Key Vault URI')
param keyVaultUri string

@description('MongoDB connection string')
@secure()
param mongoUri string

@description('OpenID Connect configuratie JSON')
@secure()
param openIdConfig string

@description('Azure AD Client Secret')
@secure()
param clientSecret string

// MongoDB URI secret in Key Vault
resource mongoUriSecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: '${keyVaultName}/LibreChat-MongoDB-URI'
  properties: {
    value: mongoUri
    attributes: {
      enabled: true
    }
  }
}

// OpenID Config secret in Key Vault
resource openIdConfigSecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: '${keyVaultName}/LibreChat-OpenID-Config'
  properties: {
    value: openIdConfig
    attributes: {
      enabled: true
    }
  }
}

// Azure AD Client Secret in Key Vault
resource clientSecretSecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: '${keyVaultName}/LibreChat-AAD-Client-Secret'
  properties: {
    value: clientSecret
    attributes: {
      enabled: true
    }
  }
}

// CREDS_KEY: 32 bytes = 64 hex characters voor encryptie
// Genereer door meerdere uniqueString() calls te combineren
var credsKey = '${uniqueString(resourceGroup().id, 'creds-key-1')}${uniqueString(resourceGroup().id, 'creds-key-2')}${uniqueString(subscription().id, 'creds-key-3')}${uniqueString(resourceGroup().id, subscription().id, 'creds-key-4')}'
// Zorg dat het precies 64 karakters is (trim indien nodig)
var credsKeyHex = substring('${credsKey}0000000000000000000000000000000000000000000000000000000000000000', 0, 64)

// CREDS_IV: 16 bytes = 32 hex characters voor encryptie IV
var credsIv = '${uniqueString(resourceGroup().id, 'creds-iv-1')}${uniqueString(subscription().id, 'creds-iv-2')}'
// Zorg dat het precies 32 karakters is
var credsIvHex = substring('${credsIv}00000000000000000000000000000000', 0, 32)

// CREDS_KEY secret in Key Vault
resource credsKeySecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: '${keyVaultName}/LibreChat-CREDS-KEY'
  properties: {
    value: credsKeyHex
    attributes: {
      enabled: true
    }
  }
}

// CREDS_IV secret in Key Vault
resource credsIvSecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: '${keyVaultName}/LibreChat-CREDS-IV'
  properties: {
    value: credsIvHex
    attributes: {
      enabled: true
    }
  }
}

// Key Vault vaultUri eindigt altijd met een trailing slash
// Formaat: https://vault.vault.azure.net/secrets/secret-name (zonder trailing slash aan het einde)
output mongoUriSecretUri string = '${keyVaultUri}secrets/LibreChat-MongoDB-URI'
output openIdConfigSecretUri string = '${keyVaultUri}secrets/LibreChat-OpenID-Config'
output clientSecretSecretUri string = '${keyVaultUri}secrets/LibreChat-AAD-Client-Secret'
output credsKeySecretUri string = '${keyVaultUri}secrets/LibreChat-CREDS-KEY'
output credsIvSecretUri string = '${keyVaultUri}secrets/LibreChat-CREDS-IV'
output credsKeySecretName string = 'LibreChat-CREDS-KEY'
output credsIvSecretName string = 'LibreChat-CREDS-IV'

