

$PackageFamilyName = "Microsoft.AzureVpn_8wekyb3d8bbwe"
$LocalStatePath = "$env:LOCALAPPDATA\Packages\$PackageFamilyName\LocalState"
$ConfigFileName = "azurevpnconfig.xml"
$ConfigFilePath = Join-Path -Path $LocalStatePath -ChildPath $ConfigFileName

# Must match the <name> tag inside your XML
$ProfileName = "VNET-HUB-AUSEAST-PROD-01"

$VpnProfileXml = @'
<AzVpnProfile xmlns:i="http://www.w3.org/2001/XMLSchema-instance" xmlns="http://schemas.datacontract.org/2004/07/">
  <any xmlns:d2p1="http://schemas.datacontract.org/2004/07/System.Xml" i:nil="true" />
  <clientauth>
    <aad>
      <audience>c632b3df-fb67-4d84-bdcf-b95ad541b5c8</audience>
      <cachesigninuser>true</cachesigninuser>
      <enablegrouptoken>false</enablegrouptoken>
      <issuer>https://sts.windows.net/bade022f-7064-4eae-aa39-0350e186fa83/</issuer>
      <tenant>https://login.microsoftonline.com/bade022f-7064-4eae-aa39-0350e186fa83</tenant>
    </aad>
    <cert i:nil="true" />
    <type>aad</type>
    <usernamepass i:nil="true" />
  </clientauth>
  <clientconfig i:nil="true" />
  <name>VNET-HUB-AUSEAST-PROD-01</name>
  <protocolconfig>
    <sslprotocolConfig>
      <transportprotocol>tcp</transportprotocol>
    </sslprotocolConfig>
  </protocolconfig>
  <serverlist>
    <ServerEntry>
      <displayname i:nil="true" />
      <fqdn>azuregateway-1a040063-3ee1-4dbe-b6bf-56a809772e66-67089e86cd12.vpn.azure.com</fqdn>
    </ServerEntry>
  </serverlist>
  <servervalidation>
    <Cert>
      <hash>DF3C24F9BFD666761B268073FE06D1CC8D4F82A4</hash>
      <issuer i:nil="true" />
    </Cert>
    <serversecret>3d17dcd01ddadd04208e71291f19834ef077e65ec7c45cf21c008f748501fca66b1a93cfb39b26057fbfbcfb14e56f465892f8f8029d067f387a75d46f0d360dac5e1084d0213bbda23ea72024f6715b05be7f60b79fb94fbd00e912829c5ea5e05b1b06b4dde808d079beeec41bc8003833ab4aed035caa46309d2e0e3eff1f44e07a6855876caf5debd19b83063a65dffc14c8056503d5eebe8656c611f58c9a7f508c0087dddc81fe3f36516b836ced2c2a4a7c629d065628674d67b3c2345e4c68d32009daa6fe07f30899cf6eb000f8c50f03893eac63195bc3bb40ff81c6859afbabfc46f42541c0708f18085addc23f5871b467d443214801756d12c3</serversecret>
    <type>cert</type>
    <usepinnedroot>false</usepinnedroot>
  </servervalidation>
  <version>1</version>
</AzVpnProfile>
'@

try {
    # 1. Ensure LocalState folder exists
    if (-not (Test-Path -Path $LocalStatePath)) {
        New-Item -ItemType Directory -Path $LocalStatePath -Force | Out-Null
    }

    # 2. Write the XML file using UTF-8 without BOM
    $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($ConfigFilePath, $VpnProfileXml, $Utf8NoBom)

    # 3. Trigger Azure VPN Client CLI import (-f forces overwrite if profile already exists)
    $AzureVpnExe = "$env:LOCALAPPDATA\Microsoft\WindowsApps\azurevpn.exe"
    if (Test-Path -Path $AzureVpnExe) {
        Start-Process -FilePath $AzureVpnExe -ArgumentList "-i $ConfigFileName -f" -Wait -NoNewWindow
    }
    else {
        # Fallback if App Execution Alias is disabled
        Start-Process -FilePath "azurevpn.exe" -ArgumentList "-i $ConfigFileName -f" -Wait -NoNewWindow
    }

    Write-Output "Remediation successful: VPN profile '$ProfileName' imported into Azure VPN Client."
    exit 0
}
catch {
    Write-Error "Remediation failed: $_"
    exit 1
}
