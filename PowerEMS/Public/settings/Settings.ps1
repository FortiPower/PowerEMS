#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#


function Get-EmsPublicAddress {

    <#
        .SYNOPSIS
        Get EMS public address and port

        .DESCRIPTION
        Get the EMS public address and port.

        .EXAMPLE
        Get-EmsPublicAddress

        Get EMS public address and port

    #>

    Param(
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        $url = "/api/v1/settings/server/public_address"
        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}
