// AZ-104 lab: NSG, VNet, storage account and a private Windows VM.
// Deploy at resource group scope:
//   az group create --name rg-az104-lab --location westeurope
//   az deployment group create --resource-group rg-az104-lab \
//     --template-file main.bicep --parameters adminPassword='<your-strong-password>'

@description('Azure region. Defaults to the resource group location.')
param location string = resourceGroup().location

@description('Prefix used in resource names.')
param prefix string = 'az104lab'

@description('VM local administrator name.')
param adminUsername string = 'azureadmin'

@description('VM local administrator password. Supplied at deploy time, never stored in the repo.')
@secure()
@minLength(12)
param adminPassword string

@description('VM size.')
param vmSize string = 'Standard_B2s'

var vnetName = '${prefix}-vnet'
var subnetName = 'snet-workload'
// Storage names: 3-24 chars, lowercase letters and digits, globally unique.
var storageName = toLower('${prefix}${uniqueString(resourceGroup().id)}')

// Allow RDP only from inside the VNet (for example from Azure Bastion).
resource nsg 'Microsoft.Network/networkSecurityGroups@2023-09-01' = {
  name: '${prefix}-nsg'
  location: location
  properties: {
    securityRules: [
      {
        name: 'Allow-RDP-From-VNet'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: '10.0.0.0/16'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389'
        }
      }
    ]
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2023-09-01' = {
  name: vnetName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        '10.0.0.0/16'
      ]
    }
    subnets: [
      {
        name: subnetName
        properties: {
          addressPrefix: '10.0.1.0/24'
          networkSecurityGroup: {
            id: nsg.id
          }
        }
      }
    ]
  }
}

resource storage 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: storageName
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    allowBlobPublicAccess: false
  }
}

resource nic 'Microsoft.Network/networkInterfaces@2023-09-01' = {
  name: '${prefix}-nic'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: '${vnet.id}/subnets/${subnetName}'
          }
        }
      }
    ]
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2023-09-01' = {
  name: '${prefix}-vm'
  location: location
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: 'az104vm01'
      adminUsername: adminUsername
      adminPassword: adminPassword
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: '2022-datacenter-azure-edition'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'StandardSSD_LRS'
        }
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
        }
      ]
    }
  }
}

output storageAccountName string = storage.name
output vmPrivateIp string = nic.properties.ipConfigurations[0].properties.privateIPAddress
