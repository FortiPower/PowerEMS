# PowerEMS

PowerShell module to manage **FortiClient EMS** (on-premises & cloud) via its REST API.

## Supported EMS versions

- FortiClient EMS 7.4 (tested against 7.4.9 OpenAPI spec)

## Supported PowerShell versions

- Windows PowerShell 5.1 (Desktop)
- PowerShell 7.x (Core)

## Installation

### From this repository

```powershell
# Clone
git clone https://github.com/FortiPower/PowerEMS.git

# Import
Import-Module .\PowerEMS\PowerEMS.psd1
```

### From PowerShell Gallery (when published)

```powershell
Install-Module PowerEMS
Import-Module PowerEMS
```

## Commands

### Connection

| Command | Description |
|---|---|
| `Connect-Ems` | Connect to FortiClient EMS (on-prem or cloud) |
| `Disconnect-Ems` | Disconnect from FortiClient EMS |

### Read-only cmdlets (v1)

| Command | Description |
|---|---|
| `Get-EmsAdmin` | List current EMS administrators |
| `Get-EmsEndpoint` | Get list of endpoints (filter, search, paginate, sort) |
| `Export-EmsEndpoint` | Export endpoint data (deprecated endpoint) |
| `Get-EmsEndpointExport` | Get status of running endpoint exports |
| `Get-EmsEndpointExportDownload` | Download the exported endpoint data file |
| `Get-EmsWorkgroup` | Get list of workgroups (tree, custom, search) |
| `Get-EmsSoftwareInventory` | Get software inventory of clients |
| `Get-EmsSystemCapability` | Get system capabilities (feature flags) |
| `Get-EmsSerialNumber` | Get system serial number |
| `Get-EmsPublicAddress` | Get EMS public address and port |
| `Get-EmsSamlMetadata` | Get SAML Service Provider metadata |
| `Get-EmsSamlSpDownload` | Export SAML Service Provider info file |

## Examples

### Connect on-prem

```powershell
# Prompt for credentials
Connect-Ems -Server 192.0.2.1

# With explicit credentials
$cred = Get-Credential
Connect-Ems -Server 192.0.2.1 -Credential $cred

# With username/password
$sec = ConvertTo-SecureString 'MyPassword' -AsPlainText -Force
Connect-Ems -Server 192.0.2.1 -Username admin -Password $sec

# With self-signed certificate
Connect-Ems -Server 192.0.2.1 -SkipCertificateCheck

# Custom port
Connect-Ems -Server 192.0.2.1 -Port 8443
```

### Connect EMS Cloud

```powershell
Connect-Ems -IsCloud
# Will prompt for cloud credentials (email / app password)
```

### Query endpoints

```powershell
# All endpoints
Get-EmsEndpoint

# Online endpoints only
Get-EmsEndpoint -ConnectionState online

# Security risk endpoints
Get-EmsEndpoint -Status securityrisk

# Search + limit
Get-EmsEndpoint -Query 'mydevice' -Count 50

# Windows endpoints, sorted by device name
Get-EmsEndpoint -ClientOS Windows -OrderBy device -OrderAsc
```

### Workgroups

```powershell
# Flat list
Get-EmsWorkgroup

# Tree view
Get-EmsWorkgroup -Tree

# Search
Get-EmsWorkgroup -Search 'engineering'
```

### System info

```powershell
Get-EmsSerialNumber
Get-EmsSystemCapability
Get-EmsPublicAddress
```

### Administrators

```powershell
Get-EmsAdmin
```

### Software inventory

```powershell
Get-EmsSoftwareInventory
```

### SAML metadata

```powershell
Get-EmsSamlMetadata
Get-EmsSamlMetadata -Site MySite -Prefix myprefix
```

### Disconnect

```powershell
Disconnect-Ems
```

## Architecture

The module follows the same pattern as [PowerFAZ](https://github.com/FortiPower/PowerFAZ):

- **`Private/`** — internal helper functions (`Invoke-EMSRestMethod`, SSL helpers, exception display)
- **`Public/`** — exported cmdlets, organized by resource area
- Connection state is stored in a `$DefaultEMSConnection` global variable (like `$DefaultFAZConnection`)
- Each cmdlet also accepts a `-connection` parameter to work with non-default sessions

### v1 scope

v1 is **read-only** (GET) plus the POST login and GET/POST logout for authentication.
POST/PUT/PATCH/DELETE for resource management will be added in future versions.

## License

Apache 2.0 — see [LICENSE](LICENSE).
