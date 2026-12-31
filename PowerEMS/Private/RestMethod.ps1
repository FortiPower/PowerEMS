#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#

function Invoke-EMSRestMethod {

    <#
      .SYNOPSIS
      Invoke RestMethod with EMS connection (internal) variable

      .DESCRIPTION
      Invoke RestMethod with EMS connection variable (session)

      .EXAMPLE
      Invoke-EMSRestMethod -method "get" -uri "/api/v1/endpoints/index"

      Invoke-RestMethod with EMS connection for get /api/v1/endpoints/index uri

    #>

    [CmdletBinding(DefaultParameterSetName = "default")]
    Param(
        [Parameter(Mandatory = $true, position = 1)]
        [String]$uri,
        [Parameter(Mandatory = $false)]
        [ValidateSet("get", "post", "put", "delete", IgnoreCase = $false)]
        [String]$method = "get",
        [Parameter(Mandatory = $false)]
        [psobject]$body,
        [Parameter(Mandatory = $false)]
        [psobject]$connection
    )

    Begin {
    }

    Process {

        if ($null -eq $connection ) {
            if ($null -eq $DefaultEMSConnection) {
                Throw "Not Connected. Connect to FortiClient EMS with Connect-Ems"
            }
            $connection = $DefaultEMSConnection
        }

        $Server = $connection.Server
        $port = $connection.port
        $invokeParams = $connection.invokeParams

        # ── Build URL and headers based on cloud vs on-prem ──────────────
        if ($connection.isCloud) {
            # FortiCloud: API path is prefixed with /fct/api/public/v1/ems_api
            if ($uri -notlike "http*") {
                $uri = "https://${Server}/fct/api/public/v1/ems_api${uri}"
            }
            $headers = @{
                "Authorization"                 = $connection.authHeader
                "Ems-Api-Header-Content-Type"   = "application/json"
                "Ems-Call-Type"                 = "2"
            }
            $sessionvariable = $null
        }
        else {
            # On-prem: standard EMS API URL
            if ($uri -notlike "http*") {
                $uri = "https://${Server}:${port}${uri}"
            }
            $headers = @{ "Ems-Call-Type" = "2" }
            if ($connection.headers) {
                foreach ($key in $connection.headers.Keys) {
                    $headers[$key] = $connection.headers[$key]
                }
            }
            if ($connection.csrf) {
                $headers["X-CSRFToken"] = $connection.csrf
            }
            $sessionvariable = $connection.websession
        }

        # ── Invoke ────────────────────────────────────────────────────────
        try {
            if ($connection.isCloud) {
                if ($body) {
                    $response = Invoke-RestMethod $uri -Method $method -Body ($body | ConvertTo-Json -Depth 10 -Compress) -ContentType "application/json" -Headers $headers @invokeParams
                }
                else {
                    $response = Invoke-RestMethod $uri -Method $method -Headers $headers @invokeParams
                }
            }
            else {
                if ($body) {
                    $response = Invoke-RestMethod $uri -Method $method -Body ($body | ConvertTo-Json -Depth 10 -Compress) -ContentType "application/json" -Headers $headers -WebSession $sessionvariable @invokeParams
                }
                else {
                    $response = Invoke-RestMethod $uri -Method $method -Headers $headers -WebSession $sessionvariable @invokeParams
                }
            }
        }

        catch {
            Show-EMSException $_
            throw "Unable to use FortiClient EMS API"
        }

        # ── Update CSRF token (on-prem only) ──────────────────────────────
        if (-not $connection.isCloud -and $sessionvariable.Cookies) {
            $cookies = $sessionvariable.Cookies.GetCookies((New-Object System.Uri("https://${Server}:${port}")))
            foreach ($cookie in $cookies) {
                if ($cookie.Name -eq "csrftoken" -or $cookie.Name -eq "XSRF-TOKEN") {
                    $connection.csrf = $cookie.Value
                }
            }
        }

        $response
    }

}
