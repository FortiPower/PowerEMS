#
# Copyright 2026, Alexis La Goutte <alexis dot lagoutte at gmail dot com>
#
# SPDX-License-Identifier: Apache-2.0
#

function Connect-Ems {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSScriptAnalyzer", "PSUseSingularNouns")]

    <#
      .SYNOPSIS
      Connect to a FortiClient EMS server (on-prem or cloud)

      .DESCRIPTION
      Connect to a FortiClient EMS server using username/password authentication.
      Supports both on-premises EMS and EMS Cloud instances.

      .EXAMPLE
      Connect-Ems -Server 192.0.2.1

      Connect to FortiClient EMS on 192.0.2.1 using (Get-)Credential prompt

      .EXAMPLE
      Connect-Ems -Server 192.0.2.1 -SkipCertificateCheck

      Connect to FortiClient EMS on 192.0.2.1 and disable certificate (chain) check

      .EXAMPLE
      Connect-Ems -Server 192.0.2.1 -Port 8443

      Connect to FortiClient EMS on 192.0.2.1 using port 8443

      .EXAMPLE
      $cred = Get-Credential
      Connect-Ems -Server 192.0.2.1 -Credential $cred

      Connect to FortiClient EMS on 192.0.2.1 with an explicit credential object

      .EXAMPLE
      $mySecPassword = ConvertTo-SecureString 'MyPassword' -AsPlainText -Force
      Connect-Ems -Server 192.0.2.1 -Username admin -Password $mySecPassword

      Connect to FortiClient EMS on 192.0.2.1 with username and password

      .EXAMPLE
      Connect-Ems -Server 192.0.2.1 -IsCloud

      Connect to EMS Cloud (uses the cloud endpoint, credential prompt)

      .EXAMPLE
      $conn = Connect-Ems -Server 192.0.2.1
      Connect to FortiClient EMS on 192.0.2.1 and store connection info in $conn

      .EXAMPLE
      Connect-Ems -Server 192.0.2.1 -DefaultConnection:$false

      Connect to FortiClient EMS on 192.0.2.1 and store connection info but do not
      set the global ($DefaultEMSConnection) variable

      .EXAMPLE
      Connect-Ems -Server 192.0.2.1 -Site MySite

      Connect to FortiClient EMS on 192.0.2.1 targeting a specific SAML site

    #>
    [CmdletBinding(DefaultParameterSetName = 'login')]
    [OutputType([System.Collections.Hashtable])]
    Param(
        [Parameter(Mandatory = $false, position = 1)]
        [String]$Server,
        [Parameter(Mandatory = $false, ParameterSetName = "login")]
        [String]$Username,
        [Parameter(Mandatory = $false, ParameterSetName = "login")]
        [SecureString]$Password,
        [Parameter(Mandatory = $false, ParameterSetName = "login")]
        [PSCredential]$Credential,
        [Parameter(Mandatory = $false)]
        [switch]$IsCloud = $false,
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
        [boolean]$DefaultConnection = $true
    )

    Begin {
    }

    Process {

        $connection = @{server = ""; session = ""; websession = ""; port = ""; headers = ""; invokeParams = ""; site = ""; version = ""; csrf = ""}

        #Resolve server for cloud
        if ($IsCloud) {
            if ($Server) {
                Write-Warning "-IsCloud is specified and -Server is also set; using -Server value."
            }
            $Server = "ems.fortinet.com"
        }

        if (-not $Server) {
            throw "Please specify -Server (or use -IsCloud for EMS Cloud)."
        }

        $invokeParams = @{DisableKeepAlive = $false; UseBasicParsing = $true; SkipCertificateCheck = $SkipCertificateCheck; TimeoutSec = $Timeout}

        if ("Desktop" -eq $PSVersionTable.PsEdition) {
            #Remove -SkipCertificateCheck from Invoke Parameter (not supported <= PS 5)
            $invokeParams.Remove("SkipCertificateCheck")
        }
        else {
            #Core Edition
            #Remove -UseBasicParsing (Enabled by default with PowerShell 6/Core)
            $invokeParams.Remove("UseBasicParsing")
        }

        if (!$Port) {
            $Port = 443
        }

        #For PowerShell (<=) 5 (Desktop), enable TLS 1.1, 1.2 and disable SSL chain trust if requested
        if ("Desktop" -eq $PSVersionTable.PsEdition) {
            #Enable TLS 1.1 and 1.2
            Set-EMSCipherSSL
            if ($SkipCertificateCheck) {
                #Disable SSL chain trust...
                Set-EMSUntrustedSSL
            }
        }

        #Resolve credential
        if ($Password) {
            $Credential = New-Object System.Management.Automation.PSCredential($Username, $Password)
        }
        if ($null -eq $Credential) {
            $Credential = Get-Credential -Message 'Please enter administrative credential for your FortiClient EMS'
        }

        $uri = "https://${Server}:${Port}/api/v1/auth/signin"

        #Build login body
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
        $connection.headers = @{}
        $connection.invokeParams = $invokeParams
        $connection.site = $Site
        $connection.version = $irmResponse.version

        #Extract CSRF token from session cookies if present
        if ($EMS.Cookies) {
            $cookies = $EMS.Cookies.GetCookies((New-Object System.Uri("https://${Server}:${Port}")))
            foreach ($cookie in $cookies) {
                if ($cookie.Name -eq "csrftoken" -or $cookie.Name -eq "XSRF-TOKEN") {
                    $connection.csrf = $cookie.Value
                }
            }
        }

        #Fetch system version (best effort)
        try {
            $systemInfo = Invoke-EMSRestMethod -method "get" -uri "/api/v1/system/capabilities" -connection $connection
            if ($systemInfo) {
                $connection.version = "$($systemInfo.vers)"
            }
        }
        catch {
            #Non-fatal: continue without version info
            Write-Verbose "Could not retrieve EMS version: $_"
        }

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

        $url = "/api/v1/auth/signout"

        if ($PSCmdlet.ShouldProcess($connection.server, 'Proceed with removal of FortiClient EMS connection?')) {
            try {
                $null = Invoke-EMSRestMethod -method "get" -uri $url -connection $connection
            }
            catch {
                #Signout may fail if session already expired; still remove local state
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
