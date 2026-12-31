#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#


function Get-EmsSamlMetadata {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSScriptAnalyzer", "PSUseSingularNouns")]

    <#
        .SYNOPSIS
        Get SAML Service Provider metadata from FortiClient EMS

        .DESCRIPTION
        Get the SAML Service Provider (EMS) metadata XML.
        Requires SAML configuration on the EMS server.

        .EXAMPLE
        Get-EmsSamlMetadata

        Get SAML metadata (default /metadata endpoint)

        .EXAMPLE
        Get-EmsSamlMetadata -Site MySite -Prefix myprefix

        Get SAML metadata for a specific site and prefix

    #>

    Param(
        [Parameter(Mandatory = $false)]
        [string]$Site,
        [Parameter(Mandatory = $false)]
        [string]$Prefix,
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        if ($Site -and $Prefix) {
            $url = "/saml/${Site}/${Prefix}/metadata"
        }
        else {
            $url = "/metadata"
        }

        Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
    }

    End {
    }
}

function Get-EmsSamlSpDownload {

    <#
        .SYNOPSIS
        Export SAML Service Provider info from FortiClient EMS

        .DESCRIPTION
        Export the SAML Service Provider (EMS) info file.
        Requires SAML configuration on the EMS server.

        .EXAMPLE
        Get-EmsSamlSpDownload -Site MySite -Prefix myprefix

        Export SP info for site MySite with prefix myprefix

        .EXAMPLE
        Get-EmsSamlSpDownload -Site MySite -Prefix myprefix -OutFile C:\Temp\sp.xml

        Export SP info to a specific file

    #>

    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessforStateChangingFunctions", "")]
    Param(
        [Parameter(Mandatory = $true)]
        [string]$Site,
        [Parameter(Mandatory = $true)]
        [string]$Prefix,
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

        $url = "https://${Server}:${port}/saml/${Site}/${Prefix}/sp/download"

        if (-not $OutFile) {
            $OutFile = Join-Path (Get-Location) "ems_saml_sp.xml"
        }

        try {
            Invoke-WebRequest -Uri $url -Method GET -Headers $headers -OutFile $OutFile -WebSession $connection.websession @($connection.invokeParams)
            Write-Verbose "SP info saved to: $OutFile"
            $OutFile
        }
        catch {
            Show-EMSException $_
            throw "Unable to download SAML SP info"
        }
    }

    End {
    }
}
