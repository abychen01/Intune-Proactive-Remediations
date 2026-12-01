# Intune Proactive Remediations

A collection of Microsoft Intune Proactive Remediation (Scripts and remediations) PowerShell packages designed to automate endpoint configuration, enforce desired state, and resolve common Windows 10/11 client issues without end-user intervention.

---

## Repository Structure

```text
intune-proactive-remediations/
├── README.md
└── Azure-VPN-Profile/
    ├── Detect-AzureVpnProfile.ps1
    └── Remediate-AzureVpnProfile.ps1
```

---

## Available Remediations

### 1. Azure VPN Client Profile Deployment (`Azure-VPN-Profile/`)

Automatically deploys and maintains a Point-to-Site (P2S) **Microsoft Entra ID** VPN configuration (`azurevpnconfig.xml`) for the Windows Azure VPN Client (`Microsoft.AzureVpn_8wekyb3d8bbwe`).

#### How It Works
1. **Detection (`Detect-AzureVpnProfile.ps1`):**
   * Checks if the Azure VPN Client UWP/MSIX package (`Microsoft.AzureVpn`) is installed on the device. If not yet installed, exits with `0` so Intune waits for the app deployment to finish.
   * Checks if `azurevpnconfig.xml` exists inside `%LOCALAPPDATA%\Packages\Microsoft.AzureVpn_8wekyb3d8bbwe\LocalState\`.
   * Validates that the XML contains the expected Azure VPN Gateway identifier. If missing or outdated, exits with `1` to trigger remediation.
2. **Remediation (`Remediate-AzureVpnProfile.ps1`):**
   * Creates the `LocalState` directory if the user has not opened the app yet.
   * Writes the `azurevpnconfig.xml` file using **UTF-8 without BOM** so the UWP client parses the profile cleanly.

#### Prerequisites
1. **Deploy the Azure VPN Client App via Intune:**
   * In the **Intune admin center**, go to **Apps** > **All apps** > **Add** > **Microsoft Store app (new)**.
   * Search for **Azure VPN Client** (Store ID: `9NP355QT2SQB`).
   * Set **Install behavior** to **System** and assign it as **Required** to your target device group.
2. **Download your P2S VPN Profile from Azure:**
   * In the Azure Portal, navigate to your **Virtual network gateway** > **Point-to-site configuration** > **Download VPN client**.
   * Extract the `.zip` archive and open `AzureVPN\azurevpnconfig.xml`.

#### Configuration Before Uploading to Intune
1. Open `Remediate-AzureVpnProfile.ps1` and replace the placeholder XML inside the `$VpnProfileXml = @' ... '@` block with the exact contents of your downloaded `azurevpnconfig.xml`.
2. *(Optional)* Open `Detect-AzureVpnProfile.ps1` and update `$ExpectedGatewayIdentifier` with your specific gateway FQDN (e.g., `://azure.com`) so Intune detects and overwrites outdated profiles.

> **Security Note:** Never commit your real Tenant ID or production gateway XML to a public GitHub repository. Keep placeholder values in source control and inject your real XML before uploading to Intune.

#### Intune Deployment Settings
1. Navigate to **Devices** > **Scripts and remediations** > **Create**.
2. Upload `Detect-AzureVpnProfile.ps1` as the **Detection script** and `Remediate-AzureVpnProfile.ps1` as the **Remediation script**.
3. Configure the script settings strictly as follows:
   * **Run this script using the logged-on credentials:** `Yes` *(Required so `$env:LOCALAPPDATA` resolves to the signed-in user's profile)*
   * **Enforce script signature check:** `No` *(Unless signed with an internal code-signing certificate)*
   * **Run script in 64-bit PowerShell:** `Yes`
4. Assign to your target user or device group and set a schedule (e.g., **Hourly** or **Daily**).

---

## Contributing & Adding New Remediations
When adding new remediation packages to this repository, create a dedicated folder containing:
* `Detect-<FeatureName>.ps1` (Exits `0` for healthy/compliant, `1` for non-compliant)
* `Remediate-<FeatureName>.ps1` (Applies the fix and exits `0` on success, `1` on failure)
