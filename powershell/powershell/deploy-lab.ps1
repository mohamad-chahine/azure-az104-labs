<#
AZ-104 lab: resource group, NSG, VNet, storage account and a private Windows VM
using the Az PowerShell module. Run Connect-AzAccount first.
#>
param(
    [string]$ResourceGroupName = 'rg-az104-lab',
    [string]$Location = 'westeurope',
    [string]$Prefix = 'az104lab',
    [string]$VmSize = 'Standard_B2s'
)

$ErrorActionPreference = 'Stop'

# Ask for VM credentials at run time. Nothing is stored in this script.
$cred = Get-Credential -UserName 'azureadmin' -Message 'VM admin password (12+ chars)'

# Storage account names: 3-24 chars, lowercase letters and digits, globally unique.
$storageName = ($Prefix + (Get-Random -Minimum 100000 -Maximum 999999)).ToLower()

Write-Host "Creating resource group $ResourceGroupName"
New-AzResourceGroup -Name $ResourceGroupName -Location $Location | Out-Null

Write-Host 'Creating network security group'
# Allow RDP only from inside the VNet (for example from Azure Bastion).
$rdpRule = New-AzNetworkSecurityRuleConfig -Name 'Allow-RDP-From-VNet' `
    -Description 'RDP from inside the VNet only' -Access Allow -Protocol Tcp `
    -Direction Inbound -Priority 100 `
    -SourceAddressPrefix '10.0.0.0/16' -SourcePortRange '*' `
    -DestinationAddressPrefix '*' -DestinationPortRange 3389
$nsg = New-AzNetworkSecurityGroup -Name "$Prefix-nsg" -ResourceGroupName $ResourceGroupName `
    -Location $Location -SecurityRules $rdpRule

Write-Host 'Creating virtual network and subnet'
$subnet = New-AzVirtualNetworkSubnetConfig -Name 'snet-workload' `
    -AddressPrefix '10.0.1.0/24' -NetworkSecurityGroup $nsg
$vnet = New-AzVirtualNetwork -Name "$Prefix-vnet" -ResourceGroupName $ResourceGroupName `
    -Location $Location -AddressPrefix '10.0.0.0/16' -Subnet $subnet

Write-Host "Creating storage account $storageName"
New-AzStorageAccount -ResourceGroupName $ResourceGroupName -Name $storageName `
    -Location $Location -SkuName Standard_LRS -Kind StorageV2 `
    -MinimumTlsVersion TLS1_2 -AllowBlobPublicAccess $false | Out-Null

Write-Host 'Creating VM (no public IP)'
$nic = New-AzNetworkInterface -Name "$Prefix-nic" -ResourceGroupName $ResourceGroupName `
    -Location $Location -SubnetId $vnet.Subnets[0].Id

$vmConfig = New-AzVMConfig -VMName "$Prefix-vm" -VMSize $VmSize |
    Set-AzVMOperatingSystem -Windows -ComputerName 'az104vm01' -Credential $cred |
    Set-AzVMSourceImage -PublisherName 'MicrosoftWindowsServer' -Offer 'WindowsServer' `
        -Skus '2022-datacenter-azure-edition' -Version 'latest' |
    Add-AzVMNetworkInterface -Id $nic.Id

New-AzVM -ResourceGroupName $ResourceGroupName -Location $Location -VM $vmConfig | Out-Null

Write-Host "Done. Clean up with: Remove-AzResourceGroup -Name $ResourceGroupName -Force"
