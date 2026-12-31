#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#

function Connect-Ems {

    <#
      .SYNOPSIS
      Connect to a FortiClient EMS server (on-prem or FortiCloud)

      .DESCRIPTION
      Connect to a FortiClient EMS server.

      On-prem: uses username/password via POST /api/v1/auth/signin.
      FortiCloud: uses access key + account email via the FortiCloud login API.

      .EXAMPLE
      Connect-Ems -Server 192.0.2.1

      Connect to FortiClient EMS on-prem at 192.0.2.1 using (Get-)Credential prompt

      .EXAMPLE
      Connect-Ems -Server 192.0.2.1 -SkipCertificateCheck

      Connect to FortiClient EMS on-prem at 192.0.2.1 and disable certificate (chain) check

      .EXAMPLE
      Connect-Ems -Server 192.0.2.1 -Port 8443

      Connect to FortiClient EMS on-prem at 192.0.2.1 using port 8443

      .EXAMPLE
      $cred = Get-Credential
      Connect-Ems -Server 192.0.2.1 -Credential $cred

      Connect to FortiClient EMS on-prem at 192.0.2.1 with an explicit credential object

      .EXAMPLE
      $mySecPassword = ConvertTo-SecureString 'MyPassword' -AsPlainText -Force
      Connect-Ems -Server 192.0.2.1 -Username admin -Password $mySecPassword

      Connect to FortiClient EMS on-prem at 192.0.2.1 with username and password

      .EXAMPLE
      Connect-Ems -FortiCloud -AccessKey 'your-access-key' -AccountEmail 'you@example.com'

      Connect to EMS via FortiCloud using access key and account email

      .EXAMPLE
      $conn = Connect-Ems -Server 192.0.2.1

      Connect to FortiClient EMS on-prem and store connection info in $conn

      .EXAMPLE
      Connect-Ems -Server 192.0.2.1 -DefaultConnection:$false

      Connect to FortiClient EMS on-prem and store connection info but do not
      set the global ($DefaultEMSConnection) variable

      .EXAMPLE
      Connect-Ems -Server 192.0.2.1 -Site MySite

      Connect to FortiClient EMS on-prem targeting a specific SAML site

    #>
    [CmdletBinding(DefaultParameterSetName = 'onprem-login')]
    [OutputType([System.Collections.Hashtable])]
    Param(
        # ── On-prem parameters ────────────────────────────────────────────
        [Parameter(ParameterSetName = 'onprem-login', Position = 1)]
        [Parameter(ParameterSetName = 'onprem-credential')]
        [String]$Server,
        [Parameter(ParameterSetName = 'onprem-login', Mandatory = $false)]
        [String]$Username,
        [Parameter(ParameterSetName = 'onprem-login', Mandatory = $false)]
        [SecureString]$Password,
        [Parameter(ParameterSetName = 'onprem-credential', Mandatory = $true)]
        [PSCredential]$Credential,
        [Parameter(Mandatory = $false)]
        [switch]$SkipCertificateCheck = $false,
        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 65535)]
        [int]$Port,
        [Parameter(Mandatory = $false)]
        [int]$Timeout = 0,
        [Parameter(Mandatory = $false)]
        [string]$Site,
        [Parameter(Mandatory = $false)]
        [boolean]$DefaultConnection = $true,

        # ── FortiCloud parameters ─────────────────────────────────────────
        [Parameter(ParameterSetName = 'forticloud', Mandatory = $true)]
        [switch]$FortiCloud,
        [Parameter(ParameterSetName = 'forticloud', Mandatory = $true, Position = 1)]
        [String]$AccessKey,
        [Parameter(ParameterSetName = 'forticloud', Mandatory = $true, Position = 2)]
        [String]$AccountEmail
    )

    Begin {
    }

    Process {

        $connection = @{server = ""; port = ""; websession = ""; headers = @{}; invokeParams = ""; site = ""; version = ""; csrf = ""; isCloud = $false; sessionId = ""; authHeader = ""}

        $invokeParams = @{DisableKeepAlive = $false; UseBasicParsing = $true; SkipCertificateCheck = $SkipCertificateCheck; TimeoutSec = $Timeout}

        if ("Desktop" -eq $PSVersionTable.PsEdition) {
            $invokeParams.Remove("SkipCertificateCheck")
        }
        else {
            $invokeParams.Remove("UseBasicParsing")
        }

        # ── FortiCloud path ──────────────────────────────────────────────────
        if ($PsBoundParameters.ContainsKey('FortiCloud')) {
            $CloudBase = "https://forticlient.forticloud.com"
            $CloudLoginUrl = "$CloudBase/fct/api/public/v1/ems_api_cloud/login/"
            $connection.server = "forticlient.forticloud.com"
            $connection.port = 443
            $connection.isCloud = $true

            $loginBody = @{
                access_key    = $AccessKey
                account_email = $AccountEmail
            }

            try {
                $loginResponse = Invoke-RestMethod $CloudLoginUrl -Method POST -Body ($loginBody | ConvertTo-Json -Depth 5 -Compress) -ContentType "application/json" @invokeParams
            }
            catch {
                Show-EMSException $_
                throw "Unable to connect to FortiCloud EMS (login failed)"
            }

            if (-not $loginResponse.session_id) {
                throw "FortiCloud login did not return a session_id. Response: $($loginResponse | ConvertTo-Json -Depth 5)"
            }

            $connection.sessionId = $loginResponse.session_id
            $connection.authHeader = $loginResponse.session_id
            $connection.version = ""

            Write-Verbose "FortiCloud login OK, session_id: $($loginResponse.session_id)"

        }
        # ── On-prem path ─────────────────────────────────────────────────────
        else {
            if (-not $Server) {
                throw "Please specify -Server for on-prem connection, or use -FortiCloud for EMS Cloud."
            }

            if (!$Port) {
                $Port = 443
            }

            if ("Desktop" -eq $PSVersionTable.PsEdition) {
                Set-EMSCipherSSL
                if ($SkipCertificateCheck) {
                    Set-EMSUntrustedSSL
                }
            }

            if ($Password) {
                $Credential = New-Object System.Management.Automation.PSCredential($Username, $Password)
            }
            if ($null -eq $Credential) {
                $Credential = Get-Credential -Message 'Please enter administrative credential for your FortiClient EMS'
            }

            $uri = "https://${Server}:${Port}/api/v1/auth/signin"

            $loginBody = @{
                name     = $Credential.UserName
                password = $Credential.GetNetworkCredential().Password
            }
            if ($Site) {
                $loginBody.site = $Site
            }

            try {
                $irmResponse = Invoke-RestMethod $uri -Method POST -Body ($loginBody | ConvertTo-Json -Depth 10 -Compress) -ContentType "application/json" -Headers @{ "Ems-Call-Type" = "2" } -SessionVariable EMS @invokeParams
            }
            catch {
                Show-EMSException $_
                throw "Unable to connect to FortiClient EMS"
            }

            $connection.server = $Server
            $connection.websession = $EMS
            $connection.port = $Port
            $connection.site = $Site
            $connection.version = ""

            # Extract CSRF token from session cookies if present
            if ($EMS.Cookies) {
                $cookies = $EMS.Cookies.GetCookies((New-Object System.Uri("https://${Server}:${Port}")))
                foreach ($cookie in $cookies) {
                    if ($cookie.Name -eq "csrftoken" -or $cookie.Name -eq "XSRF-TOKEN") {
                        $connection.csrf = $cookie.Value
                    }
                }
            }

            # Fetch system version (best effort)
            try {
                $systemInfo = Invoke-EMSRestMethod -method "get" -uri "/api/v1/system/capabilities" -connection $connection
                if ($systemInfo) {
                    $connection.version = "$($systemInfo.vers)"
                }
            }
            catch {
                Write-Verbose "Could not retrieve EMS version: $_"
            }
        }

        $connection.invokeParams = $invokeParams

        if ($DefaultConnection) {
            Set-Variable -name DefaultEMSConnection -value $connection -scope Global
        }

        $connection
    }

    End {
    }
}

function Disconnect-Ems {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSScriptAnalyzer", "PSUseSingularNouns")]

    <#
        .SYNOPSIS
        Disconnect from FortiClient EMS

        .DESCRIPTION
        Disconnect the connection to FortiClient EMS

        .EXAMPLE
        Disconnect-Ems

        Disconnect the connection

        .EXAMPLE
        Disconnect-Ems -confirm:$false

        Disconnect the connection with no confirmation

    #>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    Param(
        [Parameter(Mandatory = $false)]
        [psobject]$connection = $DefaultEMSConnection
    )

    Begin {
    }

    Process {

        if ($null -eq $connection) {
            throw "Not connected to FortiClient EMS. Use Connect-Ems first."
        }

        if ($PSCmdlet.ShouldProcess($connection.server, 'Proceed with removal of FortiClient EMS connection?')) {
            try {
                if ($connection.isCloud) {
                    # FortiCloud: POST logout with Authorization header
                    $CloudBase = "https://${connection.server}"
                    $logoutUrl = "$CloudBase/fct/api/public/v1/ems_api_cloud/logout/"
                    $headers = @{ "Authorization" = $connection.authHeader }
                    $null = Invoke-RestMethod $logoutUrl -Method POST -Headers $headers @($connection.invokeParams)
                }
                else {
                    # On-prem: GET signout
                    $null = Invoke-EMSRestMethod -method "get" -uri "/api/v1/auth/signout" -connection $connection
                }
            }
            catch {
                Write-Verbose "Signout request failed (session may have already expired): $_"
            }
            if (Test-Path variable:global:DefaultEMSConnection) {
                Remove-Variable -name DefaultEMSConnection -scope global
            }
        }
    }

    End {
    }
}
