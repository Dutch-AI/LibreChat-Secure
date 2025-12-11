@description('Key Vault naam')
param keyVaultName string

@description('Key Vault URI')
param keyVaultUri string

@description('Of Azure OpenAI is gedeployed')
param deployAzureOpenAI bool = false

@description('Azure OpenAI Endpoint (optioneel)')
param azureOpenAIEndpoint string = ''

@description('Azure OpenAI Deployment Name (optioneel)')
param azureOpenAIDeploymentName string = ''

@description('Azure OpenAI Model Name (optioneel)')
param azureOpenAIModelName string = ''

@description('Azure OpenAI API versie (bijv. 2024-12-01-preview)')
param azureOpenAIAPIVersion string = ''

// LibreChat YAML configuratie - laad vanuit extern bestand
var librechatYamlBase = loadTextContent('../../config/librechat/librechat.yaml')

var azureOpenAiInstanceName = replace(replace(azureOpenAIEndpoint, 'https://', ''), '.openai.azure.com/', '')

// Azure OpenAI endpoints configuratie
var azureOpenAIYamlTemplate = deployAzureOpenAI ? loadTextContent('../../config/librechat/librechat_azure_openai.yaml') : ''
// Vervang placeholders in Azure OpenAI YAML (API key wordt later via sed vervangen in container)
var azureOpenAIYamlWithEndpoint = deployAzureOpenAI && azureOpenAIEndpoint != '' && azureOpenAIDeploymentName != '' ? replace(replace(azureOpenAIYamlTemplate, '__AZURE_OPENAI_INSTANCE_NAME__', azureOpenAiInstanceName), '__AZURE_OPENAI_DEPLOYMENT_NAME__', azureOpenAIDeploymentName) : ''
var azureOpenAIYamlWithDeploymentName = deployAzureOpenAI && azureOpenAIEndpoint != '' && azureOpenAIDeploymentName != '' ? replace(azureOpenAIYamlWithEndpoint, '__AZURE_OPENAI_API_KEY__', '__AZURE_OPENAI_API_KEY_PLACEHOLDER__') : ''
var azureOpenAIYamlWithVersion = azureOpenAIAPIVersion != '' ? replace(azureOpenAIYamlWithDeploymentName, '__AZURE_OPENAI_API_VERSION__', azureOpenAIAPIVersion) : azureOpenAIYamlWithDeploymentName
var azureOpenAIYamlWithModel = azureOpenAIModelName != '' ? replace(azureOpenAIYamlWithVersion, '__AZURE_OPENAI_MODEL__', azureOpenAIModelName) : azureOpenAIYamlWithVersion
var azureOpenAIYamlContent = azureOpenAIYamlWithModel != '' ? azureOpenAIYamlWithModel : ''

// Vervang __ENDPOINTS__ placeholder in librechat.yaml met Azure OpenAI configuratie
var librechatYamlContent = replace(librechatYamlBase, '__ENDPOINTS__', azureOpenAIYamlContent)

// YAML config secret in Key Vault
resource librechatYamlSecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: '${keyVaultName}/LibreChat-Config-YAML'
  properties: {
    value: librechatYamlContent
    attributes: {
      enabled: true
    }
  }
}

// Outputs
output yamlSecretUri string = '${keyVaultUri}secrets/LibreChat-Config-YAML'
output yamlSecretName string = 'LibreChat-Config-YAML'

