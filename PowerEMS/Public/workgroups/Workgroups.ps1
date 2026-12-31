#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#


function Get-EmsWorkgroup {

    <#
        .SYNOPSIS
        Get list of workgroups from FortiClient EMS

        .DESCRIPTION
        Get list of workgroups. Supports returning a tree structure,
        filtering to custom workgroups only, and text search.

        .EXAMPLE
        Get-EmsWorkgroup

        Get all workgroups (flat list)

        .EXAMPLE
        Get-EmsWorkgroup -Tree

        Get workgroups as a tree structure

        .EXAMPLE
        Get-EmsWorkgroup -Tree -Custom

        Get custom workgroups as a tree structure

        .EXAMPLE
        Get-EmsWorkgroup -Search 'mygroup'

        Search workgroups matching 'mygroup'

    #>

    Param(
        [Parameter(Mandatory = $false)]
        [switch]$Tree,
        [Parameter(Mandatory = $false)]
        [switch]$Custom,
        [Parameter(Mandatory = $false)]
        [string]$Search,
        [Parameter(Mandatory = $false)]
        [string[]]$Types,
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        $url = "/api/v1/workgroups/index"
        $query = @{}

        if ($Tree)   { $query['tree'] = 'true' }
        if ($Custom) { $query['custom'] = 'true' }
        if ($Search) { $query['search'] = $Search }
        if ($Types)  { $query['types'] = $Types -join ',' }

        if ($query.Count -gt 0) {
            $url += "?" + (($query.GetEnumerator() | ForEach-Object { "$($_.Key)=$([uri]::EscapeDataString($($_.Value)))" }) -join '&')
        }

        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}
