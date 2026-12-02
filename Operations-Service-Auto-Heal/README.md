# Windows Update Service (`wuauserv`) – Intune Proactive Remediation

A Microsoft Intune Proactive Remediation package that automatically monitors the **Windows Update (`wuauserv`)** service on Windows endpoints, detects if it has stopped or been disabled, and restores it to a running state with an `Automatic` startup type.

---

## 📋 Overview

When the Windows Update service stops or gets set to `Disabled`/`Manual`, endpoints stop receiving critical security patches and feature updates. This remediation package runs on a recurring schedule to ensure `wuauserv` remains healthy without manual IT intervention.

---

## ⚙️ How It Works

### 1. Detection Script (`Detect-WindowsUpdateService.ps1`)
Checks the current status of the `wuauserv` service:
* **Compliant (`Exit 0`):** The service exists and its status is `Running`.
* **Non-Compliant (`Exit 1`):** The service is stopped, paused, or missing, triggering the remediation script.

```powershell
\$ServiceName = "wuauserv"
Service = Get-Service -Name ServiceName -ErrorAction SilentlyContinue

if (Service -and Service.Status -eq "Running") {
    Write-Output "COMPLIANT: \$ServiceName is running."
    exit 0
}

Write-Output "NON-COMPLIANT: \$ServiceName is (Service.Status)."
exit 1
```

### 2. Remediation Script (`Remediate-WindowsUpdateService.ps1`)
Runs only when the detection script exits with code `1`:
* Changes the `wuauserv` startup type to `Automatic`.
* Starts the service immediately.
* Returns `Exit 0` upon success or `Exit 1` with an error message if it fails.

```powershell
\$ServiceName = "wuauserv"

try {
    Set-Service -Name \$ServiceName -StartupType Automatic -ErrorAction Stop
    Start-Service -Name \$ServiceName -ErrorAction Stop
    Write-Output "REMEDIATED: Set \$ServiceName to Automatic and started the service."
    exit 0
}
catch {
    Write-Error "Failed to start ServiceName: _"
    exit 1
}
```

---

## 🚀 Deployment Configuration (Microsoft Intune)

1. Navigate to **Microsoft Intune admin center** > **Devices** > **Scripts and remediations** > **Create**.
2. Name the package **Windows Update Service - Auto heal**.
3. Upload the **Detection** and **Remediation** scripts.
4. Configure the script settings:
   * **Run this script using the logged-on credentials:** `No` *(Must run as SYSTEM to modify services)*
   * **Enforce script signature check:** `No` *(Unless signed with an internal certificate)*
   * **Run script in 64-bit PowerShell:** `Yes`
5. Assign to your target device group(s) and set your preferred schedule (e.g., **Daily**).

---

## 📊 Monitoring & Results

### Overview Dashboard
Tracks overall compliance, remediation counts, and daily issue remediation trends across targeted devices.

![Windows Update Service Auto Heal Overview](images/intune-overview.png.png)

### Device Status & Output Logs
Displays per-device execution timestamps alongside pre-remediation and post-remediation output logs confirming that non-compliant endpoints were successfully healed.

![Windows Update Service Device Status](images/intune-device-status.png.png)
