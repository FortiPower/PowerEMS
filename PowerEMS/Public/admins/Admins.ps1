#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#


function Get-EmsAdmin {

    <#
        .SYNOPSIS
        Get list of EMS administrators

        .DESCRIPTION
        List current EMS administrators.

        .EXAMPLE
        Get-EmsAdmin

        List current EMS administrators

    #>

    Param(
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        $url = "/api/v1/admins/index"
        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}
