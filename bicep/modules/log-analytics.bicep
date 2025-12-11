@description('Naam van de Log Analytics Workspace')
param name string

@description('Azure regio')
param location string = resourceGroup().location

resource logAnalyticsWorkspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: name
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
    features: {
      enableLogAccessUsingOnlyResourcePermissions: true
    }
  }
}

output workspaceId string = logAnalyticsWorkspace.id
output workspaceName string = logAnalyticsWorkspace.name
output customerId string = logAnalyticsWorkspace.properties.customerId
// Note: Shared key is needed for Container Apps Environment configuration
@secure()
output primarySharedKey string = logAnalyticsWorkspace.listKeys().primarySharedKey


