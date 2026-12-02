# Azure AZ-104 Labs

Small, hands-on labs for the Microsoft Azure Administrator (AZ-104) skills. Each lab builds the same environment three ways, so you can compare the tools:

- Azure CLI (`az-cli/deploy-lab.sh`)
- PowerShell with the Az module (`powershell/deploy-lab.ps1`)
- Bicep (`bicep/main.bicep`)

## What gets deployed

| Resource | Name | Notes |
| --- | --- | --- |
| Resource group | `rg-az104-lab` | Holds everything, so cleanup is one command |
| Network security group | `az104lab-nsg` | Allows RDP only from inside the VNet |
| Virtual network | `az104lab-vnet` (10.0.0.0/16) | One subnet `snet-workload` (10.0.1.0/24), NSG attached |
| Storage account | `az104lab` + unique suffix | StorageV2, Standard_LRS, TLS 1.2, no public blob access |
| Virtual machine | `az104lab-vm` | Windows Server 2022, Standard_B2s, **no public IP** |

The VM has no public IP on purpose. Reach it through Azure Bastion or a VPN instead of opening RDP to the internet.

## Before you start

- An Azure subscription (a free account works).
- Azure CLI 2.50 or later, or the Az PowerShell module, or both. Bicep is built into Azure CLI (`az bicep install`).
- Sign in first: `az login` or `Connect-AzAccount`.
- The scripts ask for the VM admin password when they run. No passwords or subscription IDs are stored in this repo.

## Run a lab

Azure CLI (bash):

```bash
bash az-cli/deploy-lab.sh
```

PowerShell:

```powershell
./powershell/deploy-lab.ps1
```

Bicep:

```bash
az group create --name rg-az104-lab --location westeurope
az deployment group create \
  --resource-group rg-az104-lab \
  --template-file bicep/main.bicep \
  --parameters adminPassword='<your-strong-password>'
```

Use only one method per resource group, since all three create the same names.

## Clean up

VMs cost money while running. Delete everything when you finish:

```bash
az group delete --name rg-az104-lab --yes --no-wait
```

## AZ-104 skills practiced

- Manage Azure resource groups and use consistent naming
- Configure virtual networks, subnets and network security groups
- Deploy and manage Azure virtual machines
- Create and secure storage accounts
- Deploy resources with ARM/Bicep templates

## Notes

These labs are for learning. Default region is `westeurope`; change it in the script variables or the `location` parameter. Check current VM size availability in your region before deploying.
