# PowerEMS

PowerShell module to manage **FortiClient EMS** (on-premises & cloud) via its REST API.

## Supported EMS versions

- FortiClient EMS 7.x
- FortiClient EMS 8.0.x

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

### Data cmdlets

| Command | Description |
|---|---|
| `Get-EmsAdmin` | List current EMS administrators |
| `Get-EmsEndpoint` | Get list of endpoints (filter, search, paginate, sort) |
| `Start-EmsEndpointExport` | Trigger an endpoint data export to CSV |
| `Get-EmsEndpointExport` | Get status of running endpoint exports |
| `Get-EmsEndpointExportDownload` | Download the exported endpoint data file |
| `Get-EmsEndpointPolicy` | Get list of endpoint policies |
| `Get-EmsProfileComponent` | Get profile components (malware, sandbox, firewall, etc.) |
| `Get-EmsWorkgroup` | Get list of workgroups (tree, custom, search) |
| `Get-EmsSoftwareInventory` | Get software inventory of clients |
| `Get-EmsSystemCapability` | Get system capabilities (feature flags) |
| `Get-EmsSerialNumber` | Get system serial number |
| `Get-EmsPublicAddress` | Get EMS public address and port |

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
Get-EmsSoftwareInventory -UidList 'fctuid1','fctuid2'

# Or from endpoints
$uids = (Get-EmsEndpoint -Count 10).data | ForEach-Object { $_.uid }
Get-EmsSoftwareInventory -UidList $uids
```

### Endpoint policies

```powershell
# List all policies
(Get-EmsEndpointPolicy).data

# Get details of a specific policy
Get-EmsEndpointPolicy -Id 458
```

### Profile components

```powershell
# List all malware profiles (returns local/chrome/imported arrays)
(Get-EmsProfileComponent -ComponentType malware).data

# Get details of a specific profile component (includes full config in .data.json)
(Get-EmsProfileComponent -ComponentType firewall -Id 196).data

# View the firewall configuration
(Get-EmsProfileComponent -ComponentType firewall -Id 196).data.json.firewall

# Find a profile by name, then get its config
$fw = (Get-EmsProfileComponent -ComponentType firewall).data.local
$target = $fw | Where-Object { $_.name -eq 'Default' }
(Get-EmsProfileComponent -ComponentType firewall -Id $target.id).data.json
```

### Endpoint export

```powershell
# 1. Start the export
Start-EmsEndpointExport -ConnectionState online -ClientOS Windows

# 2. Check export status
Get-EmsEndpointExport

# 3. Download the result (ZIP)
Get-EmsEndpointExportDownload -OutFile C:\Temp\endpoints.zip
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

### API response format

All EMS API responses follow the same structure:

```
result : @{retval=1; message='...'}
data   : <actual data>
```

- `result.retval` — `1` = success, negative = error
- `result.message` — status or error message
- `data` — the actual payload (array of objects, single object, or string)

The cmdlets return the full response object. Use `.data` to get the payload:

```powershell
(Get-EmsEndpoint -Count 10).data
(Get-EmsEndpointPolicy).data | Where-Object { $_.name -eq 'ALG' }
(Get-EmsProfileComponent -ComponentType malware).data
```

## License

Apache 2.0 — see [LICENSE](LICENSE).
