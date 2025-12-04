<#
.SYNOPSIS
    Test certificate configuration and authentication
.DESCRIPTION
    Validates certificate files, passwords, and ability to connect to SharePoint
.PARAMETER ConfigPath
    Path to configuration file (default: ./config.json)
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$ConfigPath = "./config.json"
)

function Test-CertificateSetup {
    Write-Host "========== SharePoint List Migration - Certificate Test ==========" -ForegroundColor Cyan
    Write-Host ""
    
    # Load configuration
    Write-Host "1. Loading configuration..." -ForegroundColor Yellow
    if (-not (Test-Path $ConfigPath)) {
        Write-Host "   ❌ Configuration file not found: $ConfigPath" -ForegroundColor Red
        return $false
    }
    
    try {
        $config = Get-Content -Path $ConfigPath -Raw | ConvertFrom-Json -ErrorAction Stop
        Write-Host "   ✓ Configuration loaded successfully" -ForegroundColor Green
    }
    catch {
        Write-Host "   ❌ Failed to parse configuration: $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
    
    Write-Host ""
    
    # Check source certificate
    Write-Host "2. Checking source certificate..." -ForegroundColor Yellow
    $sourceCertPath = $config.SourceCertPath
    
    if (-not (Test-Path $sourceCertPath)) {
        Write-Host "   ❌ Source certificate not found: $sourceCertPath" -ForegroundColor Red
        return $false
    }
    
    Write-Host "   ✓ Source certificate file exists" -ForegroundColor Green
    
    try {
        $sourceCertPassword = ConvertTo-SecureString $config.SourceCertPassword -AsPlainText -Force
        $sourceCert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($sourceCertPath, $sourceCertPassword)
        Write-Host "   ✓ Source certificate loaded successfully" -ForegroundColor Green
        Write-Host "   ℹ Subject: $($sourceCert.Subject)" -ForegroundColor Gray
        Write-Host "   ℹ Expires: $($sourceCert.NotAfter)" -ForegroundColor Gray
        
        if ($sourceCert.NotAfter -lt (Get-Date)) {
            Write-Host "   ⚠ Certificate has expired!" -ForegroundColor Red
            return $false
        }
    }
    catch {
        Write-Host "   ❌ Failed to load source certificate: $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
    
    Write-Host ""
    
    # Check destination certificate
    Write-Host "3. Checking destination certificate..." -ForegroundColor Yellow
    $destCertPath = $config.DestinationCertPath
    
    if (-not (Test-Path $destCertPath)) {
        Write-Host "   ❌ Destination certificate not found: $destCertPath" -ForegroundColor Red
        return $false
    }
    
    Write-Host "   ✓ Destination certificate file exists" -ForegroundColor Green
    
    try {
        $destCertPassword = ConvertTo-SecureString $config.DestinationCertPassword -AsPlainText -Force
        $destCert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($destCertPath, $destCertPassword)
        Write-Host "   ✓ Destination certificate loaded successfully" -ForegroundColor Green
        Write-Host "   ℹ Subject: $($destCert.Subject)" -ForegroundColor Gray
        Write-Host "   ℹ Expires: $($destCert.NotAfter)" -ForegroundColor Gray
        
        if ($destCert.NotAfter -lt (Get-Date)) {
            Write-Host "   ⚠ Certificate has expired!" -ForegroundColor Red
            return $false
        }
    }
    catch {
        Write-Host "   ❌ Failed to load destination certificate: $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
    
    Write-Host ""
    
    # Check required configuration values
    Write-Host "4. Validating configuration values..." -ForegroundColor Yellow
    
    $configChecks = @(
        @{ Name = "SourceTenantId"; Value = $config.SourceTenantId }
        @{ Name = "SourceClientId"; Value = $config.SourceClientId }
        @{ Name = "SourceSiteUrl"; Value = $config.SourceSiteUrl }
        @{ Name = "SourceListName"; Value = $config.SourceListName }
        @{ Name = "DestinationTenantId"; Value = $config.DestinationTenantId }
        @{ Name = "DestinationClientId"; Value = $config.DestinationClientId }
        @{ Name = "DestinationSiteUrl"; Value = $config.DestinationSiteUrl }
        @{ Name = "DestinationListName"; Value = $config.DestinationListName }
    )
    
    $allValid = $true
    foreach ($check in $configChecks) {
        if ([string]::IsNullOrWhiteSpace($check.Value)) {
            Write-Host "   ❌ $($check.Name) is empty" -ForegroundColor Red
            $allValid = $false
        }
        else {
            Write-Host "   ✓ $($check.Name) configured" -ForegroundColor Green
        }
    }
    
    if (-not $allValid) {
        return $false
    }
    
    Write-Host ""
    
    # Test source connection
    Write-Host "5. Testing source tenant connection..." -ForegroundColor Yellow
    
    try {
        Connect-PnPOnline -Url $config.SourceSiteUrl `
            -ClientId $config.SourceClientId `
            -Tenant $config.SourceTenantId `
            -CertificatePath $sourceCertPath `
            -CertificatePassword $sourceCertPassword `
            -ErrorAction Stop
        
        $web = Get-PnPWeb -ErrorAction Stop
        Write-Host "   ✓ Source connection successful" -ForegroundColor Green
        Write-Host "   ℹ Site Title: $($web.Title)" -ForegroundColor Gray
        Write-Host "   ℹ Site URL: $($web.Url)" -ForegroundColor Gray
        
        # Test list access
        $list = Get-PnPList -Identity $config.SourceListName -ErrorAction SilentlyContinue
        if ($list) {
            Write-Host "   ✓ Source list found" -ForegroundColor Green
            Write-Host "   ℹ List Title: $($list.Title)" -ForegroundColor Gray
            Write-Host "   ℹ Item Count: $($list.ItemCount)" -ForegroundColor Gray
        }
        else {
            Write-Host "   ⚠ Source list not found - verify list name" -ForegroundColor Yellow
        }
        
        Disconnect-PnPOnline -ErrorAction SilentlyContinue
    }
    catch {
        Write-Host "   ❌ Source connection failed: $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
    
    Write-Host ""
    
    # Test destination connection
    Write-Host "6. Testing destination tenant connection..." -ForegroundColor Yellow
    
    try {
        Connect-PnPOnline -Url $config.DestinationSiteUrl `
            -ClientId $config.DestinationClientId `
            -Tenant $config.DestinationTenantId `
            -CertificatePath $destCertPath `
            -CertificatePassword $destCertPassword `
            -ErrorAction Stop
        
        $web = Get-PnPWeb -ErrorAction Stop
        Write-Host "   ✓ Destination connection successful" -ForegroundColor Green
        Write-Host "   ℹ Site Title: $($web.Title)" -ForegroundColor Gray
        Write-Host "   ℹ Site URL: $($web.Url)" -ForegroundColor Gray
        
        Disconnect-PnPOnline -ErrorAction SilentlyContinue
    }
    catch {
        Write-Host "   ❌ Destination connection failed: $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
    
    Write-Host ""
    Write-Host "=========== ✓ All Certificate Tests Passed! =============" -ForegroundColor Green
    Write-Host ""
    Write-Host "You can now run the migration:" -ForegroundColor Cyan
    Write-Host "  .\Migrate-List.ps1 -ConfigPath ./config.json -DryRun" -ForegroundColor White
    Write-Host ""
    
    return $true
}

# Run test
try {
    $result = Test-CertificateSetup
    exit ($result -eq $false ? 1 : 0)
}
catch {
    Write-Host "❌ Test failed with error: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
