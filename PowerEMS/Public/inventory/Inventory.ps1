#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#


function Get-EmsSoftwareInventory {

    <#
        .SYNOPSIS
        Get software inventory of clients from FortiClient EMS

        .DESCRIPTION
        Get software inventory of clients, returning data in chunks.
        Requires a list of FortiClient UIDs to query.

        .EXAMPLE
        Get-EmsSoftwareInventory -UidList 'fctuid1','fctuid2'

        Get software inventory for specific clients

        .EXAMPLE
        $endpoints = Get-EmsEndpoint -Count 10
        $uids = $endpoints | ForEach-Object { $_.uid }
        Get-EmsSoftwareInventory -UidList $uids

        Get software inventory for the first 10 endpoints

        .EXAMPLE
        Get-EmsSoftwareInventory -UidList 'fctuid1' -UpdatedAfter '2024-01-01T00:00:00Z'

        Get software inventory updated after a specific date

    #>

    Param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, Position = 1)]
        [string[]]$UidList,
        [Parameter(Mandatory = $false)]
        [string]$UpdatedAfter,
        [Parameter(Mandatory = $false)]
        [string]$UidOffset,
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
        $collectedUids = @()
    }

    Process {
        $collectedUids += $UidList
    }

    End {

        $body = @{
            uid_list = $collectedUids
        }
        if ($UpdatedAfter) {
            $body.updated_after = $UpdatedAfter
        }
        if ($UidOffset) {
            $body.uid_offset = $UidOffset
        }

        Invoke-EMSRestMethod -method "post" -uri "/api/v1/clients/endpoints_software" -body $body -connection $connection
    }
}
