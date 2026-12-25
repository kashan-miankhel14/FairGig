targetScope = 'resourceGroup'

@description('Globally unique Azure Container Registry name.')
@minLength(5)
param acrName string

param imageTag string = 'latest'
param location string = resourceGroup().location

@secure()
param postgresUrl string = ''
param supabaseUrl string = ''
@secure()
param supabaseAnonKey string = ''
@secure()
param supabaseServiceKey string = ''
@secure()
param jwtSecret string = ''

var logAnalyticsName = '${uniqueString(resourceGroup().id)}-logs'
var registryServer = acr.properties.loginServer
var registryCredentials = acr.listCredentials()

resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2022-10-01' = {
  name: logAnalyticsName
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
  }
}

resource acr 'Microsoft.ContainerRegistry/registries@2023-07-01' = {
  name: acrName
  location: location
  sku: {
    name: 'Basic'
  }
  properties: {
    adminUserEnabled: true
  }
}

resource containerEnvironment 'Microsoft.App/managedEnvironments@2023-05-01' = {
  name: 'fairgig-environment'
  location: location
  properties: {
    appLogsConfiguration: {
      destination: 'log-analytics'
      logAnalyticsConfiguration: {
        customerId: logAnalytics.properties.customerId
        sharedKey: logAnalytics.listKeys().primarySharedKey
      }
    }
  }
}

module auth './modules/container-app.bicep' = {
  name: 'auth-service'
  params: {
    name: 'fairgig-auth'
    image: '${registryServer}/fairgig-auth:${imageTag}'
    port: 8001
    environmentId: containerEnvironment.id
    registryServer: registryServer
    registryUsername: registryCredentials.username
    registryPassword: registryCredentials.passwords[0].value
    secretValues: {
      POSTGRES_URL: postgresUrl
      SUPABASE_JWT_SECRET: jwtSecret
      SUPABASE_URL: supabaseUrl
      SUPABASE_SERVICE_KEY: supabaseServiceKey
    }
  }
}

module earnings './modules/container-app.bicep' = {
  name: 'earnings-service'
  params: {
    name: 'fairgig-earnings'
    image: '${registryServer}/fairgig-earnings:${imageTag}'
    port: 8002
    environmentId: containerEnvironment.id
    registryServer: registryServer
    registryUsername: registryCredentials.username
    registryPassword: registryCredentials.passwords[0].value
    secretValues: {
      POSTGRES_URL: postgresUrl
      SUPABASE_URL: supabaseUrl
      SUPABASE_SERVICE_KEY: supabaseServiceKey
    }
  }
}

module anomaly './modules/container-app.bicep' = {
  name: 'anomaly-service'
  params: {
    name: 'fairgig-anomaly'
    image: '${registryServer}/fairgig-anomaly:${imageTag}'
    port: 8003
    environmentId: containerEnvironment.id
    registryServer: registryServer
    registryUsername: registryCredentials.username
    registryPassword: registryCredentials.passwords[0].value
    secretValues: {
      POSTGRES_URL: postgresUrl
      SUPABASE_URL: supabaseUrl
      SUPABASE_SERVICE_KEY: supabaseServiceKey
    }
  }
}

module grievance './modules/container-app.bicep' = {
  name: 'grievance-service'
  params: {
    name: 'fairgig-grievance'
    image: '${registryServer}/fairgig-grievance:${imageTag}'
    port: 8004
    environmentId: containerEnvironment.id
    registryServer: registryServer
    registryUsername: registryCredentials.username
    registryPassword: registryCredentials.passwords[0].value
    secretValues: {
      POSTGRES_URL: postgresUrl
      SUPABASE_URL: supabaseUrl
      SUPABASE_SERVICE_KEY: supabaseServiceKey
    }
  }
}

module analytics './modules/container-app.bicep' = {
  name: 'analytics-service'
  params: {
    name: 'fairgig-analytics'
    image: '${registryServer}/fairgig-analytics:${imageTag}'
    port: 8005
    environmentId: containerEnvironment.id
    registryServer: registryServer
    registryUsername: registryCredentials.username
    registryPassword: registryCredentials.passwords[0].value
    secretValues: {
      POSTGRES_URL: postgresUrl
      SUPABASE_URL: supabaseUrl
      SUPABASE_SERVICE_KEY: supabaseServiceKey
    }
  }
}

module certificate './modules/container-app.bicep' = {
  name: 'certificate-service'
  params: {
    name: 'fairgig-certificate'
    image: '${registryServer}/fairgig-certificate:${imageTag}'
    port: 8006
    environmentId: containerEnvironment.id
    registryServer: registryServer
    registryUsername: registryCredentials.username
    registryPassword: registryCredentials.passwords[0].value
    secretValues: {
      POSTGRES_URL: postgresUrl
      SUPABASE_URL: supabaseUrl
      SUPABASE_SERVICE_KEY: supabaseServiceKey
    }
  }
}

module frontend './modules/container-app.bicep' = {
  name: 'frontend'
  params: {
    name: 'fairgig-frontend'
    image: '${registryServer}/fairgig-frontend:${imageTag}'
    port: 3000
    environmentId: containerEnvironment.id
    registryServer: registryServer
    registryUsername: registryCredentials.username
    registryPassword: registryCredentials.passwords[0].value
    plainEnvironmentValues: {
      AUTH_API_URL: 'https://${auth.outputs.fqdn}'
      EARNINGS_API_URL: 'https://${earnings.outputs.fqdn}'
      ANOMALY_API_URL: 'https://${anomaly.outputs.fqdn}'
      GRIEVANCE_API_URL: 'https://${grievance.outputs.fqdn}'
      ANALYTICS_API_URL: 'https://${analytics.outputs.fqdn}'
      CERTIFICATE_API_URL: 'https://${certificate.outputs.fqdn}'
    }
    secretValues: {
      NEXT_PUBLIC_SUPABASE_URL: supabaseUrl
      NEXT_PUBLIC_SUPABASE_ANON_KEY: supabaseAnonKey
    }
  }
}

output registryLoginServer string = registryServer
output frontendUrl string = 'https://${frontend.outputs.fqdn}'
