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

    # Discover all user profiles from Registry (targets human user SIDs S-1-5-21-*)
    $UserProfiles = Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\*" -ErrorAction SilentlyContinue |
        Where-Object { $_.PSChildName -match '^S-1-5-21-' -and $_.ProfileImagePath }

    foreach ($Profile in $UserProfiles) {
        $UserTemp = Join-Path -Path $Profile.ProfileImagePath -ChildPath "AppData\Local\Temp"
        if (Test-Path $UserTemp) {
            $TempTargets.Add($UserTemp)
        }
    }

    # Skip files modified in the last 15 minutes so active Intune/Windows installers aren't disrupted
    $CutoffTime = (Get-Date).AddMinutes(-15)

    foreach ($Target in $TempTargets) {
        if (Test-Path $Target) {
            # Remove files (including hidden/system files) individually so locked files don't halt the loop
            Get-ChildItem -Path $Target -Recurse -File -Force -ErrorAction SilentlyContinue |
                Where-Object { $_.LastWriteTime -lt $CutoffTime } |
                ForEach-Object {
                    Remove-Item -Path $_.FullName -Force -ErrorAction SilentlyContinue
                }

            # Remove empty subdirectories from deepest to shallowest
            Get-ChildItem -Path $Target -Recurse -Directory -Force -ErrorAction SilentlyContinue |
                Sort-Object { $_.FullName.Length } -Descending |
                ForEach-Object {
                    if (-not (Get-ChildItem -Path $_.FullName -Force -ErrorAction SilentlyContinue)) {
                        Remove-Item -Path $_.FullName -Force -ErrorAction SilentlyContinue
                    }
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
