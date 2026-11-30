$ErrorActionPreference = "Stop"
$ToolPath = "${env:ProgramFiles(x86)}\dotnet-core-uninstall\dotnet-core-uninstall.exe"
$MsiUrl = "https://github.com/dotnet/cli-lab/releases/download/1.7.756201/dotnet-core-uninstall.msi"
$TempMsi = "$env:TEMP\dotnet-core-uninstall.msi"

try {
    if (-not (Test-Path $ToolPath)) {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $MsiUrl -OutFile $TempMsi -UseBasicParsing
        Start-Process msiexec.exe -ArgumentList "/i `"$TempMsi`" /qn /norestart" -Wait -NoNewWindow
        Remove-Item $TempMsi -Force -ErrorAction SilentlyContinue
    }

    & $ToolPath remove --windows-desktop-runtime --all-below 8.0 --yes --force
    & $ToolPath remove --runtime --all-below 8.0 --yes --force


    Write-Output "Cleanup completed successfully."
    exit 0
}
catch {
    Write-Error "Failed to remediate old .NET runtimes: $_"
    exit 1
}