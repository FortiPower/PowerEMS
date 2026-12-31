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

        .EXAMPLE
        Get-EmsSoftwareInventory

        Get software inventory of all clients

    #>

    Param(
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        $url = "/api/v1/clients/endpoints_software"
        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}
