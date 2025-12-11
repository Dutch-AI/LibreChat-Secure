@description('Naam van de LibreChat container app')
param name string

@description('Container App Environment ID')
param environmentId string

@description('Azure regio')
param location string = resourceGroup().location

@description('LibreChat container image tag')
param imageTag string = 'latest'

@description('Toegestane gebruikers en groepen (Object IDs)')
param allowedUsersAndGroups array = []

@description('Of Azure OpenAI is gedeployed')
param deployAzureOpenAI bool = false

@description('Key Vault naam')
param keyVaultName string

@description('MongoDB URI Key Vault Secret Name')
param mongoUriSecretName string

@description('OpenID Config Key Vault Secret Name')
param openIdConfigSecretName string

@description('Azure AD Client Secret Key Vault Secret Name')
param clientSecretSecretName string

@description('Azure OpenAI API Key Key Vault Secret Name')
param openAIApiKeySecretName string = ''

@description('Azure OpenAI Endpoint Key Vault Secret Name')
param openAIEndpointSecretName string = ''

@description('LibreChat YAML Config Key Vault Secret Name')
param librechatYamlSecretName string = ''

@description('Azure OpenAI Deployment Name')
param openAIDeploymentName string = ''

@description('Azure AD Tenant ID')
param tenantId string

@description('Azure AD Client ID')
param clientId string

@description('CREDS_KEY Key Vault Secret Name')
param credsKeySecretName string = ''

@description('CREDS_IV Key Vault Secret Name')
param credsIvSecretName string = ''

@description('Domain Client URL (optioneel, wordt automatisch ingesteld na deployment)')
param domainClient string = ''

@description('Domain Server URL (optioneel, wordt automatisch ingesteld na deployment)')
param domainServer string = ''

@description('Naam van de applicatie')
param applicationName string

var containerImage = 'ghcr.io/danny-avila/librechat:${imageTag}'
var appUrl = 'https://${name}.azurecontainerapps.io'
var userAssignedIdentityName = '${name}-uai'

// User-Assigned Managed Identity voor Key Vault toegang
resource userAssignedIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: userAssignedIdentityName
  location: location
}

// Referentie naar Key Vault
resource keyVault 'Microsoft.KeyVault/vaults@2024-12-01-preview' existing = {
  name: keyVaultName
}

// Referentie naar Key Vault secrets als existing resources
resource mongoUriSecret 'Microsoft.KeyVault/vaults/secrets@2024-12-01-preview' existing = {
  parent: keyVault
  name: mongoUriSecretName
}

resource openIdConfigSecret 'Microsoft.KeyVault/vaults/secrets@2024-12-01-preview' existing = {
  parent: keyVault
  name: openIdConfigSecretName
}

resource clientSecretSecret 'Microsoft.KeyVault/vaults/secrets@2024-12-01-preview' existing = {
  parent: keyVault
  name: clientSecretSecretName
}

// Conditionele OpenAI secret referenties
resource openAIApiKeySecret 'Microsoft.KeyVault/vaults/secrets@2024-12-01-preview' existing = if (deployAzureOpenAI && openAIApiKeySecretName != '') {
  parent: keyVault
  name: openAIApiKeySecretName
}

resource openAIEndpointSecret 'Microsoft.KeyVault/vaults/secrets@2024-12-01-preview' existing = if (deployAzureOpenAI && openAIEndpointSecretName != '') {
  parent: keyVault
  name: openAIEndpointSecretName
}

resource librechatYamlSecret 'Microsoft.KeyVault/vaults/secrets@2024-12-01-preview' existing = if (librechatYamlSecretName != '') {
  parent: keyVault
  name: librechatYamlSecretName
}

resource credsKeySecret 'Microsoft.KeyVault/vaults/secrets@2024-12-01-preview' existing = if (credsKeySecretName != '') {
  parent: keyVault
  name: credsKeySecretName
}

resource credsIvSecret 'Microsoft.KeyVault/vaults/secrets@2024-12-01-preview' existing = if (credsIvSecretName != '') {
  parent: keyVault
  name: credsIvSecretName
}

// Basis secrets array
var baseSecrets = [
  {
    name: 'aad-client-secret'
    keyVaultUrl: clientSecretSecret.properties.secretUriWithVersion
    identity: userAssignedIdentity.id
  }
  {
    name: 'mongo-uri-secret'
    keyVaultUrl: mongoUriSecret.properties.secretUriWithVersion
    identity: userAssignedIdentity.id
  }
  {
    name: 'openid-config-secret'
    keyVaultUrl: openIdConfigSecret.properties.secretUriWithVersion
    identity: userAssignedIdentity.id
  }
]

// Azure OpenAI secrets (conditioneel)
var openAISecrets = deployAzureOpenAI && openAIApiKeySecretName != '' ? [
  {
    name: 'openai-api-key-secret'
    keyVaultUrl: openAIApiKeySecret.properties.secretUriWithVersion
    identity: userAssignedIdentity.id
  }
  {
    name: 'openai-endpoint-secret'
    keyVaultUrl: openAIEndpointSecret.properties.secretUriWithVersion
    identity: userAssignedIdentity.id
  }
] : []

// Config file secrets - alleen YAML
var configSecrets = librechatYamlSecretName != '' ? [
  {
    name: 'librechat-yaml-secret'
    keyVaultUrl: librechatYamlSecret.properties.secretUriWithVersion
    identity: userAssignedIdentity.id
  }
] : []

// CREDS secrets
var credsSecrets = credsKeySecretName != '' && credsIvSecretName != '' ? [
  {
    name: 'creds-key-secret'
    keyVaultUrl: credsKeySecret.properties.secretUriWithVersion
    identity: userAssignedIdentity.id
  }
  {
    name: 'creds-iv-secret'
    keyVaultUrl: credsIvSecret.properties.secretUriWithVersion
    identity: userAssignedIdentity.id
  }
] : []

// Combineer secrets
var allSecrets = concat(baseSecrets, openAISecrets, configSecrets, credsSecrets)

// Basis environment variables
var baseEnvVars = [
  {
    name: 'MONGO_URI'
    secretRef: 'mongo-uri-secret'
  }
  {
    name: 'DOMAIN_CLIENT'
    value: domainClient != '' ? domainClient : appUrl
  }
  {
    name: 'ALLOW_REGISTRATION'
    value: 'false'
  }
  {
    name: 'ALLOW_SOCIAL_LOGIN'
    value: 'true'
  }
  {
    name: 'DOMAIN_SERVER'
    value: domainServer != '' ? domainServer : appUrl
  }
  {
    name: 'OPENID_CLIENT_ID'
    value: clientId
  }
  {
    name: 'OPENID_CLIENT_SECRET'
    secretRef: 'aad-client-secret'
  }
  {
    name: 'OPENID_ISSUER'
    value: 'https://login.microsoftonline.com/${tenantId}/v2.0/'
  }
  {
    name: 'OPENID_SCOPE'
    value: 'openid profile email'
  }
  {
    name: 'OPENID_CALLBACK_URL'
    value: '/oauth/openid/callback'
  }
  {
    name: 'OPENID_REQUIRED_ROLE_TOKEN_KIND'
    value: 'id'
  }
  {
    name: 'OPENID_USE_END_SESSION_ENDPOINT'
    value: 'true'
  }
  {
    name: 'OPENID_CONFIG'
    secretRef: 'openid-config-secret'
  }
  {
    name: 'ALLOWED_OAUTH_USERS'
    value: join(allowedUsersAndGroups, ',')
  }
  {
    name: 'OAUTH_ENABLED'
    value: 'true'
  }
  {
    name: 'OAUTH_PROVIDER'
    value: 'OPENID'
  }
  {
    name: 'NODE_ENV'
    value: 'production'
  }
  {
    name: 'APP_TITLE'
    value: applicationName
  }
  {
    name: 'OPENID_SESSION_SECRET'
    value: '${uniqueString(resourceGroup().id)}${uniqueString(subscription().id)}'
  }
  {
    name: 'NODE_OPTIONS'
    value: '--max-old-space-size=4096'
  }
  { 
    name: 'JWT_SECRET'
    value: '${uniqueString(resourceGroup().id)}${uniqueString(subscription().id)}'
  }
  {
    name: 'JWT_REFRESH_SECRET'
    value: '${uniqueString(resourceGroup().id)}${uniqueString(subscription().id)}'
  }
  {
    name: 'ALLOW_EMAIL_LOGIN'
    value: 'false'
  }
  {
    name: 'ALLOW_EMAIL_REGISTRATION'
    value: 'false'
  }
]

// Azure OpenAI environment variables (conditioneel)
// LibreChat gebruikt AZURE_OPENAI_API_KEY, AZURE_OPENAI_ENDPOINT en AZURE_OPENAI_DEPLOYMENT_NAME voor Azure OpenAI integratie
var openAIEnvVars = deployAzureOpenAI && openAIApiKeySecretName != '' ? [
  {
    name: 'AZURE_OPENAI_API_KEY'
    secretRef: 'openai-api-key-secret'
  }
  {
    name: 'AZURE_OPENAI_ENDPOINT'
    secretRef: 'openai-endpoint-secret'
  }
  {
    name: 'AZURE_OPENAI_DEPLOYMENT_NAME'
    value: openAIDeploymentName
  }
] : []

// Config file environment variables (van Key Vault secrets) - alleen YAML
var configEnvVars = librechatYamlSecretName != '' ? [
  {
    name: 'LIBRECHAT_YAML_CONFIG'
    secretRef: 'librechat-yaml-secret'
  }
] : []

// CREDS_KEY en CREDS_IV environment variables
var credsEnvVars = credsKeySecretName != '' && credsIvSecretName != '' ? [
  {
    name: 'CREDS_KEY'
    secretRef: 'creds-key-secret'
  }
  {
    name: 'CREDS_IV'
    secretRef: 'creds-iv-secret'
  }
] : []

// Combineer alle environment variables
var allEnvVarsWithConfig = concat(baseEnvVars, openAIEnvVars, configEnvVars, credsEnvVars)

// Role assignment: Geef de User-Assigned Managed Identity toegang tot Key Vault secrets
// De role assignment moet worden uitgevoerd op de Key Vault scope
resource keyVaultSecretsUserRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(keyVault.id, userAssignedIdentity.id, 'KeyVaultSecretsUser')
  scope: keyVault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '4633458b-17de-408a-b874-0445c86b69e6') // Key Vault Secrets User
    principalId: userAssignedIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
  dependsOn: [
    userAssignedIdentity
  ]
}

// RBAC: Assign Key Vault Reader Role to the User-Assigned Managed Identity
resource keyVaultReaderRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(keyVault.id, userAssignedIdentity.id, 'KeyVaultReader')
  scope: keyVault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '21090545-7ca7-4776-b22c-e363652d74d2') // Key Vault Reader
    principalId: userAssignedIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
  dependsOn: [
    userAssignedIdentity
  ]
}

resource librechatContainer 'Microsoft.App/containerApps@2023-05-01' = {
  name: name
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${userAssignedIdentity.id}': {}
    }
  }
  properties: {
    managedEnvironmentId: environmentId
    configuration: {
      ingress: {
        external: true
        targetPort: 3080
        allowInsecure: false
        transport: 'http'
      }
      secrets: allSecrets
      registries: []
    }
    template: {
      containers: [
        {
          name: 'librechat'
          image: containerImage
          env: allEnvVarsWithConfig
          command: librechatYamlSecretName != '' ? [
            '/bin/sh'
            '-c'
            'echo "$LIBRECHAT_YAML_CONFIG" | sed "s|__AZURE_OPENAI_API_KEY_PLACEHOLDER__|$AZURE_OPENAI_API_KEY|g" > /app/librechat.yaml && ls && cd /app  && npm run backend'
          ] : [
            '/bin/sh'
            '-c'
            'cd /app && npm run backend'
          ]
          resources: {
            cpu: json('1.0')
            memory: '2Gi'
          }
        }
      ]
      scale: {
        minReplicas: 1
        maxReplicas: 5
        rules: [
          {
            name: 'http-rule'
            http: {
              metadata: {
                concurrentRequests: '10'
              }
            }
          }
        ]
      }
    }
  }
  dependsOn: [
    userAssignedIdentity
    keyVaultSecretsUserRole
    keyVaultReaderRole
  ]
}


output fqdn string = librechatContainer.properties.configuration.ingress.fqdn
output appUrl string = appUrl
output name string = librechatContainer.name

