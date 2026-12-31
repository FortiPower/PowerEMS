#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#


function Get-EmsSystemCapability {

    <#
        .SYNOPSIS
        Get system capabilities from FortiClient EMS

        .DESCRIPTION
        Get system capabilities.

        .EXAMPLE
        Get-EmsSystemCapability

        Get system capabilities

    #>

    Param(
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        $url = "/api/v1/system/capabilities"
        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}

function Get-EmsSerialNumber {

    <#
        .SYNOPSIS
        Get system serial information from FortiClient EMS

        .DESCRIPTION
        Get system serial number information.

        .EXAMPLE
        Get-EmsSerialNumber

        Get system serial information

    #>

    Param(
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        $url = "/api/v1/system/serial_number"
        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}
