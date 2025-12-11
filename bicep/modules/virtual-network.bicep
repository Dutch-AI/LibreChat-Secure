@description('Naam van het Virtual Network')
param name string

@description('Azure regio')
param location string = resourceGroup().location

@description('Address space voor het VNet (CIDR notatie)')
param addressSpace string = '10.0.0.0/16'

@description('Subnet address prefix voor Container Apps Environment (minimaal /23 vereist)')
param containerAppsSubnetPrefix string = '10.0.0.0/23'

@description('Subnet address prefix voor Private Endpoints')
param privateEndpointsSubnetPrefix string = '10.0.2.0/24'

// Virtual Network
resource virtualNetwork 'Microsoft.Network/virtualNetworks@2023-05-01' = {
  name: name
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressSpace
      ]
    }
    subnets: [
      {
        name: 'containerapps-subnet'
        properties: {
          addressPrefix: containerAppsSubnetPrefix
          // Delegation wordt automatisch gedaan door Azure wanneer het subnet wordt gebruikt in Container App Environment
          privateEndpointNetworkPolicies: 'Disabled'
          privateLinkServiceNetworkPolicies: 'Disabled'
        }
      }
      {
        name: 'privateendpoints-subnet'
        properties: {
          addressPrefix: privateEndpointsSubnetPrefix
          privateEndpointNetworkPolicies: 'Enabled'
          privateLinkServiceNetworkPolicies: 'Enabled'
        }
      }
    ]
  }
}

// Subnet resources voor referenties
resource containerAppsSubnet 'Microsoft.Network/virtualNetworks/subnets@2023-05-01' existing = {
  parent: virtualNetwork
  name: 'containerapps-subnet'
}

resource privateEndpointsSubnet 'Microsoft.Network/virtualNetworks/subnets@2023-05-01' existing = {
  parent: virtualNetwork
  name: 'privateendpoints-subnet'
}

output vnetId string = virtualNetwork.id
output vnetName string = virtualNetwork.name
output containerAppsSubnetId string = containerAppsSubnet.id
output containerAppsSubnetName string = containerAppsSubnet.name
output privateEndpointsSubnetId string = privateEndpointsSubnet.id
output privateEndpointsSubnetName string = privateEndpointsSubnet.name

