#!/usr/bin/env bash
# AZ-104 lab: resource group, NSG, VNet, storage account and a private Windows VM
# using Azure CLI. Run `az login` first.
set -euo pipefail

RG="${RG:-rg-az104-lab}"
LOCATION="${LOCATION:-westeurope}"
PREFIX="az104lab"
ADMIN_USER="azureadmin"
VM_SIZE="Standard_B2s"
# Storage account names must be 3-24 chars, lowercase letters and digits, globally unique.
STORAGE_NAME="${PREFIX}$(date +%s | tail -c 9)"

# Ask for the VM password instead of storing it in the script.
read -r -s -p "VM admin password (12+ chars, upper, lower, digit, symbol): " ADMIN_PASSWORD
echo

echo "Creating resource group $RG in $LOCATION"
az group create --name "$RG" --location "$LOCATION"

echo "Creating network security group"
az network nsg create --resource-group "$RG" --name "${PREFIX}-nsg"
# Allow RDP only from inside the VNet (for example from Azure Bastion).
az network nsg rule create \
  --resource-group "$RG" --nsg-name "${PREFIX}-nsg" \
  --name Allow-RDP-From-VNet --priority 100 \
  --direction Inbound --access Allow --protocol Tcp \
  --source-address-prefixes 10.0.0.0/16 --source-port-ranges '*' \
  --destination-address-prefixes '*' --destination-port-ranges 3389

echo "Creating virtual network and subnet"
az network vnet create \
  --resource-group "$RG" --name "${PREFIX}-vnet" \
  --address-prefixes 10.0.0.0/16 \
  --subnet-name snet-workload --subnet-prefixes 10.0.1.0/24
az network vnet subnet update \
  --resource-group "$RG" --vnet-name "${PREFIX}-vnet" \
  --name snet-workload --network-security-group "${PREFIX}-nsg"

echo "Creating storage account $STORAGE_NAME"
az storage account create \
  --resource-group "$RG" --name "$STORAGE_NAME" --location "$LOCATION" \
  --sku Standard_LRS --kind StorageV2 \
  --min-tls-version TLS1_2 --allow-blob-public-access false

echo "Creating VM (no public IP)"
az vm create \
  --resource-group "$RG" --name "${PREFIX}-vm" \
  --image MicrosoftWindowsServer:WindowsServer:2022-datacenter-azure-edition:latest \
  --size "$VM_SIZE" \
  --admin-username "$ADMIN_USER" --admin-password "$ADMIN_PASSWORD" \
  --vnet-name "${PREFIX}-vnet" --subnet snet-workload \
  --public-ip-address "" --nsg ""

echo "Done. Clean up with: az group delete --name $RG --yes --no-wait"
