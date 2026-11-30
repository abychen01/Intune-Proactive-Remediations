$TargetMajorVersion = [version]"8.0.0.0"
$RegistryPaths = @(
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
    "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
)

$OutdatedRuntimes = Get-ItemProperty $RegistryPaths -ErrorAction SilentlyContinue | Where-Object {
    $_.DisplayName -match "Microsoft Windows Desktop Runtime - (\d+\.\d+\.\d+)" -and
    ([version]$Matches[1] -lt $TargetMajorVersion)
}

if ($OutdatedRuntimes) {
    Write-Output "Found outdated .NET Desktop Runtimes: $($OutdatedRuntimes.DisplayName -join ', ')"
    exit 1
} else {
    Write-Output "No .NET Desktop Runtimes below $TargetMajorVersion found."
    exit 0
}