

$PackageFamilyName = "Microsoft.AzureVpn_8wekyb3d8bbwe"
$LocalStatePath = "$env:LOCALAPPDATA\Packages\$PackageFamilyName\LocalState"
$ConfigFilePath = "$LocalStatePath\azurevpnconfig.xml"


$VpnProfileXml = @'

'@

try {
    # Ensure LocalState folder exists (works even if the user hasn't opened the app yet)
    if (-not (Test-Path -Path $LocalStatePath)) {
        New-Item -ItemType Directory -Path $LocalStatePath -Force | Out-Null
    }

    # Write the XML file using UTF-8 without BOM so the UWP app parses it cleanly
    $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($ConfigFilePath, $VpnProfileXml, $Utf8NoBom)

    Write-Output "Remediation successful: Azure VPN profile written to $ConfigFilePath"
    exit 0
}
catch {
    Write-Error "Remediation failed: $_"
    exit 1
}
