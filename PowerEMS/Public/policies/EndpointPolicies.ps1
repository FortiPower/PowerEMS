#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#


function Get-EmsEndpointPolicy {

    <#
        .SYNOPSIS
        Get endpoint policies from FortiClient EMS

        .DESCRIPTION
        Get list of all endpoint policies, or details of a specific policy by ID.

        .EXAMPLE
        Get-EmsEndpointPolicy

        Get all endpoint policies

        .EXAMPLE
        Get-EmsEndpointPolicy -Id 458

        Get details of endpoint policy 458

        .EXAMPLE
        $policies = (Get-EmsEndpointPolicy).data
        Get-EmsEndpointPolicy -Id $policies[0].Id

        Get details of the first policy

    #>

    Param(
        [Parameter(Mandatory = $false, Position = 1)]
        [int]$Id,
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        if ($Id) {
            $url = "/api/v1/endpoint_policies/$Id/get"
        }
        else {
            $url = "/api/v1/endpoint_policies/index"
        }

        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}
