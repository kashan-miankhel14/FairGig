param name string
param image string
param port int
param environmentId string
param registryServer string
param registryUsername string
@secure()
param registryPassword string
@secure()
param secretValues object = {}
param plainEnvironmentValues object = {}
param externalIngress bool = true

var secretArray = [for item in items(secretValues): {
  name: item.key
  value: item.value
}]
var plainEnvironmentArray = [for item in items(plainEnvironmentValues): {
  name: item.key
  value: item.value
}]
var secretEnvironmentArray = [for item in items(secretValues): {
  name: item.key
  secretRef: item.key
}]

resource app 'Microsoft.App/containerApps@2023-05-01' = {
  name: name
  location: resourceGroup().location
  properties: {
    managedEnvironmentId: environmentId
    configuration: {
      ingress: {
        external: externalIngress
        targetPort: port
        transport: 'http'
        allowInsecure: false
      }
      registries: [
        {
          server: registryServer
          username: registryUsername
          passwordSecretRef: 'acr-password'
        }
      ]
      secrets: concat(
        [
          {
            name: 'acr-password'
            value: registryPassword
          }
        ],
        secretArray
      )
    }
    template: {
      containers: [
        {
          name: name
          image: image
          env: concat(
            plainEnvironmentArray,
            secretEnvironmentArray
          )
          resources: {
            cpu: json('0.5')
            memory: '1Gi'
          }
        }
      ]
      scale: {
        minReplicas: 1
        maxReplicas: 3
        rules: []
      }
    }
  }
}

output fqdn string = app.properties.configuration.ingress.fqdn
