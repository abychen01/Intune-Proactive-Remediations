# Intune .NET Runtime Cleanup

Automated **Microsoft Intune Proactive Remediation** scripts to detect and remove outdated/End-of-Life (EOL) **.NET Windows Desktop Runtimes** and **.NET Runtimes** across Windows endpoints.

## Overview

Third-party application installers and Patch My PC deployments often leave behind older side-by-side versions of .NET runtimes, which frequently trigger vulnerability alerts.

This solution uses a lightweight registry detection script paired with Microsoft's official `.NET Uninstall Tool` (`dotnet-core-uninstall`) to safely remove unsupported runtimes on a recurring schedule.

## Repository Structure

* `Detect-OutdatedDotNet.ps1` — Scans 64-bit and 32-bit uninstall registry keys for `.NET Windows Desktop Runtime` and `.NET Runtime` versions older than the target baseline.
* `Remediate-OutdatedDotNet.ps1` — Ensures Microsoft's `dotnet-core-uninstall` CLI is present and silently removes outdated `--windows-desktop-runtime` and `--runtime` installations.

## Prerequisites

* **Microsoft Intune** (Proactive Remediations license: Intune Plan 1 / Microsoft 365 E3 or E5)
* **Windows 10 / Windows 11** endpoints
* Internet access to `://github.com` / `github.com` (if auto-downloading the `.NET Uninstall Tool`), or pre-deploy `Microsoft.DotNet.UninstallTool` via Win32 app / WinGet.

## Configuration

Before uploading to Intune, set your minimum supported version baseline in both scripts:

* **In `Detect-OutdatedDotNet.ps1`:**
  ```powershell
  \$TargetMajorVersion = [version]"8.0.0.0"
  ```
* **In `Remediate-OutdatedDotNet.ps1`:**
  Update the `--all-below` parameter to match your baseline (e.g., `8.0` or `10.0`):
  ```powershell
  & \$ToolPath remove --windows-desktop-runtime --all-below 8.0 --yes --force
  & \$ToolPath remove --runtime --all-below 8.0 --yes --force
  ```

> **Note for Developer Workstations:** Omit the `--force` flag if deploying to machines running Visual Studio to prevent removing runtimes required by installed IDE workloads.

## Intune Deployment Settings

1. Go to **Microsoft Intune admin center** > **Devices** > **Scripts and remediations** > **Create**.
2. Upload `Detect-OutdatedDotNet.ps1` as the **Detection script** and `Remediate-OutdatedDotNet.ps1` as the **Remediation script**.
3. Configure the script settings as follows:
   * **Run this script using the logged-on credentials:** `No` *(Must run as SYSTEM)*
   * **Enforce script signature check:** `No` *(Set to `Yes` if internally code-signed)*
   * **Run script in 64-bit PowerShell:** `Yes` *(Required to read 64-bit registry hives)*
4. Assign to a **Pilot / IT device group** first before expanding to broader workstation rings on a **Daily** or **Weekly** schedule.

## Disclaimer

Test thoroughly in a non-production or pilot ring before broad deployment to ensure no legacy internal line-of-business (LOB) applications depend on an older major .NET runtime.
