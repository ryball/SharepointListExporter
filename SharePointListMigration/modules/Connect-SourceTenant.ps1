<# 
.SYNOPSIS
    Connects to source SharePoint Online tenant using certificate-based authentication
.DESCRIPTION
    Authenticates to the source tenant using an app-only principal with a certificate
#>

function Connect-SourceTenant {
    <#
    .SYNOPSIS
        Establishes connection to source SharePoint tenant
    .PARAMETER TenantId
        Azure AD Tenant ID
    .PARAMETER ClientId
        Application (Client) ID
    .PARAMETER CertificatePath
        Path to the certificate file (.pfx)
    .PARAMETER CertificatePassword
        Certificate password as secure string
    .PARAMETER SiteUrl
        SharePoint site URL
    .PARAMETER DryRun
        If true, only validates parameters without connecting
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TenantId,
        
        [Parameter(Mandatory = $true)]
        [string]$ClientId,
        
        [Parameter(Mandatory = $true)]
        [string]$CertificatePath,
        
        [Parameter(Mandatory = $true)]
        [securestring]$CertificatePassword,
        
        [Parameter(Mandatory = $true)]
        [string]$SiteUrl,
        
        [Parameter(Mandatory = $false)]
        [switch]$DryRun
    )
    
    try {
        # Validate input parameters
        if ([string]::IsNullOrWhiteSpace($TenantId)) {
            throw "TenantId cannot be empty"
        }
        if ([string]::IsNullOrWhiteSpace($ClientId)) {
            throw "ClientId cannot be empty"
        }
        if ([string]::IsNullOrWhiteSpace($SiteUrl)) {
            throw "SiteUrl cannot be empty"
        }
        
        # Resolve certificate path
        $resolvedCertPath = Resolve-Path $CertificatePath -ErrorAction Stop
        if (-not (Test-Path $resolvedCertPath)) {
            throw "Certificate file not found at: $resolvedCertPath"
        }
        
        Log-Message "Connecting to Source Tenant: $TenantId | Site: $SiteUrl" "INFO"
        
        if ($DryRun) {
            Log-Message "[DRY RUN] Would connect to source with: TenantId=$TenantId, ClientId=$ClientId, SiteUrl=$SiteUrl" "INFO"
            return $true
        }
        
        # Connect to PnP Online with certificate
        Connect-PnPOnline -Url $SiteUrl `
            -ClientId $ClientId `
            -Tenant $TenantId `
            -CertificatePath $resolvedCertPath `
            -CertificatePassword $CertificatePassword `
            -ErrorAction Stop
        
        # Verify connection
        $site = Get-PnPWeb -ErrorAction Stop
        Log-Success "Connected to source tenant. Web Title: $($site.Title)"
        
        return $true
    }
    catch {
        Log-Error "Failed to connect to source tenant" $_
        throw $_
    }
}

function Disconnect-SourceTenant {
    <#
    .SYNOPSIS
        Disconnects from source SharePoint tenant
    #>
    try {
        Disconnect-PnPOnline -ErrorAction SilentlyContinue
        Log-Message "Disconnected from source tenant" "INFO"
    }
    catch {
        Log-Message "Error disconnecting from source tenant: $($_.Exception.Message)" "WARNING"
    }
}

Export-ModuleMember -Function Connect-SourceTenant, Disconnect-SourceTenant
