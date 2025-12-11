@description('Cosmos DB account naam')
param accountName string

@description('Azure regio')
param location string = resourceGroup().location

@description('MongoDB server versie')
@allowed([
  '3.2'
  '3.6'
  '4.0'
  '4.2'
])
param serverVersion string = '4.2'

@description('Database naam voor LibreChat')
param databaseName string = 'librechat'

@description('Max throughput voor de database (autoscale, minimaal 1000)')
@minValue(1000)
@maxValue(1000000)
param maxThroughput int = 1000

// Cosmos DB Account voor MongoDB (goedkope configuratie: single region, Eventual consistency)
resource cosmosAccount 'Microsoft.DocumentDB/databaseAccounts@2022-05-15' = {
  name: toLower(accountName)
  location: location
  kind: 'MongoDB'
  properties: {
    consistencyPolicy: {
      defaultConsistencyLevel: 'Eventual' // Goedkoopste optie
    }
    locations: [
      {
        locationName: location
        failoverPriority: 0
        isZoneRedundant: false
      }
    ]
    databaseAccountOfferType: 'Standard'
    enableAutomaticFailover: false // Uitgeschakeld voor single region (goedkoper)
    apiProperties: {
      serverVersion: serverVersion
    }
    capabilities: [
      {
        name: 'DisableRateLimitingResponses'
      }
    ]
  }
}

// MongoDB Database
resource database 'Microsoft.DocumentDB/databaseAccounts/mongodbDatabases@2022-05-15' = {
  parent: cosmosAccount
  name: databaseName
  properties: {
    resource: {
      id: databaseName
    }
    options: {
      autoscaleSettings: {
        maxThroughput: maxThroughput
      }
    }
  }
}

// Outputs
output accountName string = cosmosAccount.name

var accountNameLower = toLower(cosmosAccount.name)
var primaryKey = cosmosAccount.listKeys().primaryMasterKey

// Encode the primary key for the connection string
var encodedKey = uriComponent(primaryKey)

// Construeer de connection string: mongodb://account:encoded-key@account.mongo.cosmos.azure.com:10255/database?ssl=true&replicaSet=globaldb&retrywrites=false&maxIdleTimeMS=120000&appName=@account@
output connectionString string = 'mongodb://${accountNameLower}:${encodedKey}@${accountNameLower}.mongo.cosmos.azure.com:10255/${databaseName}?ssl=true&replicaSet=globaldb&retrywrites=false&maxIdleTimeMS=120000&appName=@${accountNameLower}@'
output primaryKey string = primaryKey
output endpoint string = '${accountNameLower}.mongo.cosmos.azure.com:10255'

