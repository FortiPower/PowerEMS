#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#


function Get-EmsProfileComponent {

    <#
        .SYNOPSIS
        Get profile components from FortiClient EMS

        .DESCRIPTION
        Get list of profile components by type, or details of a specific
        profile component by type and ID.

        Component types: malware, sandbox, webfilter, firewall, vpn,
        vulnerability_scan, system, ztna, videofilter, fdc_campaign, ftdata_scan

        .EXAMPLE
        Get-EmsProfileComponent -ComponentType malware

        Get all malware profile components

        .EXAMPLE
        Get-EmsProfileComponent -ComponentType firewall -Id 123

        Get details of firewall profile component 123

        .EXAMPLE
        (Get-EmsProfileComponent -ComponentType malware).data | ForEach-Object {
            Get-EmsProfileComponent -ComponentType malware -Id $_.Id
        }

        Get details of all malware profile components

    #>

    Param(
        [Parameter(Mandatory = $true, Position = 1)]
        [ValidateSet('malware', 'sandbox', 'webfilter', 'firewall', 'vpn',
                     'vulnerability_scan', 'system', 'ztna', 'videofilter',
                     'fdc_campaign', 'ftdata_scan', IgnoreCase = $false)]
        [string]$ComponentType,
        [Parameter(Mandatory = $false, Position = 2)]
        [int]$Id,
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        if ($Id) {
            $url = "/api/v1/profiles/$ComponentType/$Id/get"
        }
        else {
            $url = "/api/v1/profiles/$ComponentType/index"
        }

        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}
