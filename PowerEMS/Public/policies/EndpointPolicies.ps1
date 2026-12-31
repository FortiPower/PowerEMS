#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#


function Get-EmsEndpointPolicy {

    <#
        .SYNOPSIS
        Get list of endpoint policies from FortiClient EMS

        .DESCRIPTION
        Get list of endpoint policies including their profile components,
        assigned groups, users, and priority.

        .EXAMPLE
        Get-EmsEndpointPolicy

        Get all endpoint policies

    #>

    Param(
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        $url = "/api/v1/endpoint_policies/index"
        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}
