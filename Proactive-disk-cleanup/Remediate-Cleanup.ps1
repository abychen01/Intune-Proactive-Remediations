try {
    # Capture initial free space for Intune reporting
    $InitialDrive = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'"
    $InitialFreeGB = [math]::Round($InitialDrive.FreeSpace / 1GB, 2)
    Write-Output "Initiating deep storage recovery (Initial Free Space: $InitialFreeGB GB)..."

    # 1. Clean up the Windows Component Store (WinSxS) - Purges superseded updates
    Write-Output "Compressing and purging superseded Windows Update components via DISM..."
    $DismArgs = "/Online /Cleanup-Image /StartComponentCleanup /ResetBase"
    Start-Process -FilePath "dism.exe" -ArgumentList $DismArgs -NoNewWindow -Wait -ErrorAction SilentlyContinue

    # 2. Quietly run the built-in Windows Disk Cleanup tool state manager
    # Pre-sets standard temp/log clean targets in the registry so cleanmgr can run headless
    $Path = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches"
    Get-ChildItem -Path $Path -ErrorAction SilentlyContinue | ForEach-Object {
        Set-ItemProperty -Path $_.PsPath -Name "StateFlags0001" -Value 2 -Type DWord -Force -ErrorAction SilentlyContinue
    }
    Write-Output "Executing cleanmgr engine..."
    Start-Process -FilePath "cleanmgr.exe" -ArgumentList "/sagerun:1" -NoNewWindow -Wait -ErrorAction SilentlyContinue

    # 3. Empty global System Temp AND all User Profile Temp directories
    Write-Output "Clearing system and user temporary files..."
    $TempTargets = [System.Collections.Generic.List[string]]::new()
    $TempTargets.Add("$env:SystemRoot\Temp")

    # Also add the current process's %TEMP% directly (useful if run in user context)
    if ($env:TEMP -and (Test-Path -LiteralPath $env:TEMP)) {
        $TempTargets.Add($env:TEMP)
    }

    # Force 64-bit Registry view so 32-bit Intune/RMM hosts don't miss ProfileList
    $BaseKey = [Microsoft.Win32.RegistryKey]::OpenBaseKey(
        [Microsoft.Win32.RegistryHive]::LocalMachine,
        [Microsoft.Win32.RegistryView]::Registry64
    )
    $ProfileListKey = $BaseKey.OpenSubKey("SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList")

    if ($ProfileListKey) {
        foreach ($Sid in $ProfileListKey.GetSubKeyNames()) {
            # Match Local/AD SIDs (S-1-5-21-*) AND Entra ID/Azure AD SIDs (S-1-12-1-*)
            if ($Sid -match '^(S-1-5-21-|S-1-12-1-)') {
                $SubKey = $ProfileListKey.OpenSubKey($Sid)
                $RawPath = $SubKey.GetValue("ProfileImagePath")
                if ($RawPath) {
                    $ExpandedPath = [System.Environment]::ExpandEnvironmentVariables($RawPath)
                    $UserTemp = Join-Path -Path $ExpandedPath -ChildPath "AppData\Local\Temp"
                    if (Test-Path -LiteralPath $UserTemp) {
                        $TempTargets.Add($UserTemp)
                    }
                }
            }
        }
    }

    # Deduplicate target paths (case-insensitive)
    $UniqueTargets = $TempTargets | Select-Object -Unique

    $CutoffTime = (Get-Date).AddMinutes(-45)

    foreach ($Target in $UniqueTargets) {
        Write-Output "Processing: $Target"
        if (Test-Path -LiteralPath $Target) {
            Get-ChildItem -LiteralPath $Target -Recurse -File -Force -ErrorAction SilentlyContinue |
                Where-Object { $_.LastWriteTime -lt $CutoffTime -and $_.CreationTime -lt $CutoffTime } |
                ForEach-Object {
                    Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
                }

            Get-ChildItem -LiteralPath $Target -Recurse -Directory -Force -Attributes !ReparsePoint -ErrorAction SilentlyContinue |
                Sort-Object { $_.FullName.Length } -Descending |
                ForEach-Object {
                    try {
                        if ($null -eq ([System.IO.Directory]::EnumerateFileSystemEntries($_.FullName) | Select-Object -First 1)) {
                            Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
                        }
                    }
                    catch {}
                }
        }
    }

    # Re-evaluate space recovered
    $Drive = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'"
    $FinalFreeGB = [math]::Round($Drive.FreeSpace / 1GB, 2)
    $RecoveredGB = [math]::Round($FinalFreeGB - $InitialFreeGB, 2)
    
    Write-Output "Remediation Completed. Recovered: $RecoveredGB GB | Available storage: $FinalFreeGB GB."
    exit 0
}
catch {
    Write-Error "Storage recovery process encountered a termination error: $_"
    exit 1
}
