
$PackagePath = "$env:LOCALAPPDATA\Packages\Microsoft.AzureVpn_8wekyb3d8bbwe"
$ConfigFilePath = "$PackagePath\LocalState\azurevpnconfig.xml"

# Replace this with a unique string from your azurevpnconfig.xml (e.g., your gateway FQDN or <name> tag)
$ExpectedGatewayIdentifier = "azuregateway-1a040063-3ee1-4dbe-b6bf-56a809772e66-67089e86cd12.vpn.azure.com"

# 1. Check if the Azure VPN Client app folder exists for this user
if (-not (Test-Path -Path $PackagePath)) {
    Write-Output "Azure VPN Client app is not initialized for this user yet."
    # Exit 0 so Intune waits for the System Store app installation to register for the user
    exit 0
}

# 2. Check if the configuration XML file exists
if (-not (Test-Path -Path $ConfigFilePath)) {
    Write-Output "Non-compliant: azurevpnconfig.xml is missing."
    exit 1
}

# 3. Verify the XML contains the expected gateway details
$CurrentContent = Get-Content -Path $ConfigFilePath -Raw
if ($CurrentContent -notmatch [regex]::Escape($ExpectedGatewayIdentifier)) {
    Write-Output "Non-compliant: azurevpnconfig.xml does not match expected gateway configuration."
    exit 1
}

Write-Output "Compliant: Azure VPN Client profile is properly configured."
exit 0
