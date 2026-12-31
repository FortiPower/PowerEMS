#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#


function Get-EmsEndpoint {

    <#
        .SYNOPSIS
        Get list of endpoints from FortiClient EMS

        .DESCRIPTION
        Get list of endpoint data from the EMS API.
        Supports filtering by status, connection state, OS, client version,
        workgroup, user, search string, and pagination.

        .EXAMPLE
        Get-EmsEndpoint

        Get all endpoints

        .EXAMPLE
        Get-EmsEndpoint -ConnectionState online

        Get only online endpoints

        .EXAMPLE
        Get-EmsEndpoint -Status securityrisk

        Get endpoints with security risk status

        .EXAMPLE
        Get-EmsEndpoint -Query 'mydevice' -Limit 50

        Search for endpoints matching 'mydevice', limit to 50 results

        .EXAMPLE
        Get-EmsEndpoint -ClientOS Windows -Offset 0 -Limit 100

        Get first 100 Windows endpoints

        .EXAMPLE
        Get-EmsEndpoint -OrderBy device -OrderAsc

        Get endpoints sorted by device name ascending

    #>

    Param(
        [Parameter(Mandatory = $false)]
        [ValidateSet('emsOnnet', 'emsOffnet', 'emsNotApplicable', 'total', IgnoreCase = $false)]
        [string]$Activity,
        [Parameter(Mandatory = $false)]
        [int]$ClientId,
        [Parameter(Mandatory = $false)]
        [string[]]$ClientUids,
        [Parameter(Mandatory = $false)]
        [string]$ClientOS,
        [Parameter(Mandatory = $false)]
        [string[]]$ClientOSExact,
        [Parameter(Mandatory = $false)]
        [string]$ClientVersion,
        [Parameter(Mandatory = $false)]
        [ValidateSet('online', 'offlineLong', 'offlineNominal', 'offlineRecent', 'total', IgnoreCase = $false)]
        [string]$ConnectionState,
        [Parameter(Mandatory = $false)]
        [int]$DeviceId,
        [Parameter(Mandatory = $false)]
        [string]$EventType,
        [Parameter(Mandatory = $false)]
        [int]$GroupId,
        [Parameter(Mandatory = $false)]
        [int]$DomainId,
        [Parameter(Mandatory = $false)]
        [ValidateSet('managed', 'unmanaged', 'total', IgnoreCase = $false)]
        [string]$Management,
        [Parameter(Mandatory = $false)]
        [ValidateSet('notinstalled', 'unregistered', 'outofsync', 'securityrisk', 'quarantined', 'unverified', 'verification_unsupported', IgnoreCase = $false)]
        [string]$Status,
        [Parameter(Mandatory = $false)]
        [string]$Query,
        [Parameter(Mandatory = $false)]
        [ValidateSet('all', 'device', 'user', IgnoreCase = $false)]
        [string]$ViewType,
        [Parameter(Mandatory = $false)]
        [int]$UserId,
        [Parameter(Mandatory = $false)]
        [string]$OrderBy,
        [Parameter(Mandatory = $false)]
        [switch]$OrderAsc,
        [Parameter(Mandatory = $false)]
        [int]$Offset = 0,
        [Parameter(Mandatory = $false)]
        [Alias('Limit')]
        [int]$Count = 1000,
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        $url = "/api/v1/endpoints/index"
        $qparams = @{}

        if ($PsBoundParameters.ContainsKey('Activity'))       { $qparams['activity'] = $Activity }
        if ($PsBoundParameters.ContainsKey('ClientId'))       { $qparams['client_id'] = $ClientId }
        if ($PsBoundParameters.ContainsKey('ClientUids'))     { $qparams['client_uids'] = $ClientUids -join ',' }
        if ($PsBoundParameters.ContainsKey('ClientOS'))       { $qparams['client_os'] = $ClientOS }
        if ($PsBoundParameters.ContainsKey('ClientOSExact'))  { $qparams['client_os_exact'] = $ClientOSExact -join ',' }
        if ($PsBoundParameters.ContainsKey('ClientVersion'))  { $qparams['client_version'] = $ClientVersion }
        if ($PsBoundParameters.ContainsKey('ConnectionState')) { $qparams['connection'] = $ConnectionState }
        if ($PsBoundParameters.ContainsKey('DeviceId'))       { $qparams['device_id'] = $DeviceId }
        if ($PsBoundParameters.ContainsKey('EventType'))      { $qparams['event_type'] = $EventType }
        if ($PsBoundParameters.ContainsKey('GroupId'))        { $qparams['group_id'] = $GroupId }
        if ($PsBoundParameters.ContainsKey('DomainId'))       { $qparams['domain_id'] = $DomainId }
        if ($PsBoundParameters.ContainsKey('Management'))     { $qparams['management'] = $Management }
        if ($PsBoundParameters.ContainsKey('Status'))         { $qparams['status'] = $Status }
        if ($PsBoundParameters.ContainsKey('Query'))          { $qparams['query'] = $Query }
        if ($PsBoundParameters.ContainsKey('ViewType'))       { $qparams['view_type'] = $ViewType }
        if ($PsBoundParameters.ContainsKey('UserId'))         { $qparams['user_id'] = $UserId }
        if ($PsBoundParameters.ContainsKey('OrderBy'))        { $qparams['order_by'] = $OrderBy }
        if ($OrderAsc)                                        { $qparams['order_asc'] = 'true' }
        $qparams['offset'] = $Offset
        $qparams['count']  = $Count

        $url += "?" + (($qparams.GetEnumerator() | ForEach-Object { "$($_.Key)=$([uri]::EscapeDataString($($_.Value)))" }) -join '&')

        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}

function Get-EmsEndpointExport {

    <#
        .SYNOPSIS
        Get status of running endpoint data exports

        .DESCRIPTION
        Get the status of running endpoint data exports.

        .EXAMPLE
        Get-EmsEndpointExport

        Get the status of running endpoint exports

    #>

    Param(
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        $url = "/api/v1/endpoints/export/status"
        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}

function Start-EmsEndpointExport {

    <#
        .SYNOPSIS
        Export list of endpoint data to a CSV file

        .DESCRIPTION
        Trigger an export of endpoint data to a CSV file on the EMS server.
        Use Get-EmsEndpointExport to check the export status,
        then Get-EmsEndpointExportDownload to retrieve the file.

        .EXAMPLE
        Start-EmsEndpointExport

        Export all endpoint data (default sort by name ascending)

        .EXAMPLE
        Start-EmsEndpointExport -ConnectionState online -ClientOS Windows

        Export online Windows endpoints

        .EXAMPLE
        Start-EmsEndpointExport -Status securityrisk -OrderBy device -OrderAsc

        Export security risk endpoints sorted by device

    #>

    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessforStateChangingFunctions", "")]
    Param(
        [Parameter(Mandatory = $false)]
        [ValidateSet('emsOnnet', 'emsOffnet', 'total', IgnoreCase = $false)]
        [string]$Activity,
        [Parameter(Mandatory = $false)]
        [int]$ClientId,
        [Parameter(Mandatory = $false)]
        [string]$ClientOS,
        [Parameter(Mandatory = $false)]
        [string[]]$ClientOSExact,
        [Parameter(Mandatory = $false)]
        [string]$ClientVersion,
        [Parameter(Mandatory = $false)]
        [ValidateSet('online', 'offlineLong', 'offlineNominal', 'offlineRecent', 'total', IgnoreCase = $false)]
        [string]$ConnectionState,
        [Parameter(Mandatory = $false)]
        [int]$DeviceId,
        [Parameter(Mandatory = $false)]
        [string]$EventType,
        [Parameter(Mandatory = $false)]
        [int]$GroupId,
        [Parameter(Mandatory = $false)]
        [int]$DomainId,
        [Parameter(Mandatory = $false)]
        [ValidateSet('managed', 'unmanaged', 'total', IgnoreCase = $false)]
        [string]$Management,
        [Parameter(Mandatory = $false)]
        [ValidateSet('notinstalled', 'unregistered', 'outofsync', 'securityrisk', 'quarantined', 'unverified', 'verification_unsupported', IgnoreCase = $false)]
        [string]$Status,
        [Parameter(Mandatory = $false)]
        [string]$Query,
        [Parameter(Mandatory = $false)]
        [ValidateSet('all', 'device', 'user', IgnoreCase = $false)]
        [string]$ViewType,
        [Parameter(Mandatory = $false)]
        [int]$UserId,
        [Parameter(Mandatory = $false)]
        [ValidateSet('device', 'name', 'deviceGroup', 'deviceOS', 'fctVersion', 'fctUid', 'fctSn', 'vendor', 'sn', 'deploymentName', 'eventAv', 'eventRs', 'eventAe', 'eventCs', 'eventRm', 'eventSb', 'eventFd', 'eventFw', 'eventVf', 'eventVuln', 'eventPua', 'eventWeb', 'eventFdc', 'eventSys', 'ipListName', 'policyName', 'profileName', 'user', 'address', 'tag', 'avVersion', 'edrVersion', 'fwVersion', 'vulnVersion', IgnoreCase = $false)]
        [string]$OrderBy = 'name',
        [Parameter(Mandatory = $false)]
        [bool]$OrderAsc = $true,
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        if ($PSCmdlet.ShouldProcess($connection.server, 'Create endpoint export')) {

            $url = "/api/v1/endpoints/export/create"
            $qparams = @{}

            if ($PsBoundParameters.ContainsKey('Activity'))        { $qparams['activity'] = $Activity }
            if ($PsBoundParameters.ContainsKey('ClientId'))        { $qparams['client_id'] = $ClientId }
            if ($PsBoundParameters.ContainsKey('ClientOS'))        { $qparams['client_os'] = $ClientOS }
            if ($PsBoundParameters.ContainsKey('ClientOSExact'))   { $qparams['client_os_exact'] = $ClientOSExact -join ',' }
            if ($PsBoundParameters.ContainsKey('ClientVersion'))   { $qparams['client_version'] = $ClientVersion }
            if ($PsBoundParameters.ContainsKey('ConnectionState')) { $qparams['connection'] = $ConnectionState }
            if ($PsBoundParameters.ContainsKey('DeviceId'))        { $qparams['device_id'] = $DeviceId }
            if ($PsBoundParameters.ContainsKey('EventType'))       { $qparams['event_type'] = $EventType }
            if ($PsBoundParameters.ContainsKey('GroupId'))         { $qparams['group_id'] = $GroupId }
            if ($PsBoundParameters.ContainsKey('DomainId'))        { $qparams['domain_id'] = $DomainId }
            if ($PsBoundParameters.ContainsKey('Management'))      { $qparams['management'] = $Management }
            if ($PsBoundParameters.ContainsKey('Status'))          { $qparams['status'] = $Status }
            if ($PsBoundParameters.ContainsKey('Query'))           { $qparams['query'] = $Query }
            if ($PsBoundParameters.ContainsKey('ViewType'))        { $qparams['view_type'] = $ViewType }
            if ($PsBoundParameters.ContainsKey('UserId'))          { $qparams['user_id'] = $UserId }
            $qparams['order_by'] = $OrderBy
            $qparams['order_asc'] = "$OrderAsc".ToLower()

            $url += "?" + (($qparams.GetEnumerator() | ForEach-Object { "$($_.Key)=$([uri]::EscapeDataString($($_.Value)))" }) -join '&')

            Invoke-EMSRestMethod -method "post" -uri $url -connection $connection
        }
    }

    End {
    }
}

function Get-EmsEndpointExportDownload {

    <#
        .SYNOPSIS
        Download exported endpoint data

        .DESCRIPTION
        Download the endpoint data export file.
        Use -OutFile to save to a specific path; by default writes to the current directory.

        .EXAMPLE
        Get-EmsEndpointExportDownload

        Download the latest export to the current directory

        .EXAMPLE
        Get-EmsEndpointExportDownload -OutFile C:\Temp\endpoints.csv

        Download the export to a specific file

    #>

    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessforStateChangingFunctions", "")]
    Param(
        [Parameter(Mandatory = $false)]
        [string]$OutFile,
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        if ($null -eq $connection) {
            if ($null -eq $DefaultEMSConnection) {
                Throw "Not Connected. Connect to FortiClient EMS with Connect-Ems"
            }
            $connection = $DefaultEMSConnection
        }

        $Server = $connection.Server
        $port = $connection.port
        $headers = @{ "Ems-Call-Type" = "2" }
        if ($connection.headers) {
            foreach ($key in $connection.headers.Keys) {
                $headers[$key] = $connection.headers[$key]
            }
        }
        if ($connection.csrf) {
            $headers["X-CSRFToken"] = $connection.csrf
        }

        $url = "https://${Server}:${port}/api/v1/endpoints/export/download"

        if (-not $OutFile) {
            $OutFile = Join-Path (Get-Location) "ems_endpoints_export.csv"
        }

        try {
            Invoke-WebRequest -Uri $url -Method GET -Headers $headers -OutFile $OutFile -WebSession $connection.websession @($connection.invokeParams)
            Write-Verbose "Export saved to: $OutFile"
            $OutFile
        }
        catch {
            Show-EMSException $_
            throw "Unable to download endpoint export"
        }
    }

    End {
    }
}
