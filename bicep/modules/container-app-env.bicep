@description('Naam van de Container App Environment')
param name string

@description('Azure regio')
param location string = resourceGroup().location

@description('Log Analytics Workspace Customer ID')
param logAnalyticsCustomerId string

@description('Log Analytics Workspace Shared Key')
@secure()
param logAnalyticsSharedKey string

@description('Subnet ID voor Container Apps Environment (optioneel, voor VNet injection)')
param infrastructureSubnetId string = ''

resource containerAppEnvironment 'Microsoft.App/managedEnvironments@2023-05-01' = {
  name: name
  location: location
  properties: {
    appLogsConfiguration: {
      destination: 'log-analytics'
      logAnalyticsConfiguration: {
        customerId: logAnalyticsCustomerId
        sharedKey: logAnalyticsSharedKey
      }
    }
    zoneRedundant: false
    vnetConfiguration: infrastructureSubnetId != '' ? {
      infrastructureSubnetId: infrastructureSubnetId
      internal: false
      platformReservedCidr: null
      platformReservedDnsIP: null
    } : null
  }
}

output environmentId string = containerAppEnvironment.id
output environmentName string = containerAppEnvironment.name


