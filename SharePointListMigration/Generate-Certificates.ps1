<#
.SYNOPSIS
    Generate self-signed certificates for SharePoint migration
.DESCRIPTION
    Creates certificate files for source and destination authentication
.PARAMETER CertFolder
    Path to store certificates (default: ./certs)
.PARAMETER Password
    Certificate password (will be prompted if not provided)
.PARAMETER Force
    Overwrite existing certificates
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$CertFolder = "./certs",
    
    [Parameter(Mandatory = $false)]
    [securestring]$Password,
    
    [Parameter(Mandatory = $false)]
    [switch]$Force
)

Write-Host "========== Certificate Generation Tool ==========" -ForegroundColor Cyan
Write-Host ""

# Create cert folder if it doesn't exist
if (-not (Test-Path $CertFolder)) {
    New-Item -ItemType Directory -Path $CertFolder -Force | Out-Null
    Write-Host "✓ Created certificate folder: $CertFolder" -ForegroundColor Green
}

# Get password if not provided
if (-not $Password) {
    Write-Host "Enter certificate password (for BOTH certificates):" -ForegroundColor Yellow
    Write-Host "⚠️ Use a strong password! Examples:" -ForegroundColor Gray
    Write-Host "   - P@ssw0rd!2024" -ForegroundColor Gray
    Write-Host "   - SharePoint#Migration#2024" -ForegroundColor Gray
    Write-Host "" -ForegroundColor Gray
    
    $Password = Read-Host "Password" -AsSecureString
    
    # Verify password
    $PasswordConfirm = Read-Host "Confirm password" -AsSecureString
    
    $bstr1 = [System.Runtime.InteropServices.Marshal]::SecureStringToGlobalAllocUnicode($Password)
    $bstr2 = [System.Runtime.InteropServices.Marshal]::SecureStringToGlobalAllocUnicode($PasswordConfirm)
    $len1 = [System.Runtime.InteropServices.Marshal]::ReadInt32($bstr1, -4)
    $len2 = [System.Runtime.InteropServices.Marshal]::ReadInt32($bstr2, -4)
    
    if ($len1 -ne $len2) {
        Write-Host "❌ Passwords do not match!" -ForegroundColor Red
        exit 1
    }
    
    for ($i = 0; $i -lt $len1; $i += 2) {
        $c1 = [System.Runtime.InteropServices.Marshal]::ReadByte($bstr1, $i)
        $c2 = [System.Runtime.InteropServices.Marshal]::ReadByte($bstr2, $i)
        if ($c1 -ne $c2) {
            Write-Host "❌ Passwords do not match!" -ForegroundColor Red
            exit 1
        }
    }
    
    [System.Runtime.InteropServices.Marshal]::ZeroFreeGlobalAllocUnicode($bstr1)
    [System.Runtime.InteropServices.Marshal]::ZeroFreeGlobalAllocUnicode($bstr2)
    
    Write-Host "✓ Passwords match" -ForegroundColor Green
}

Write-Host ""
Write-Host "Generating certificates..." -ForegroundColor Yellow
Write-Host ""

# Generate Source Certificate
$sourceCertPath = Join-Path $CertFolder "sourceCert.pfx"
$sourceCertCerPath = Join-Path $CertFolder "sourceCert.cer"

if ((Test-Path $sourceCertPath) -and -not $Force) {
    Write-Host "⚠️ Source certificate already exists: $sourceCertPath" -ForegroundColor Yellow
    Write-Host "   Use -Force to overwrite" -ForegroundColor Yellow
}
else {
    Write-Host "1. Creating source certificate..." -ForegroundColor Cyan
    
    try {
        $sourceCert = New-SelfSignedCertificate `
            -CertStoreLocation "cert:\CurrentUser\My" `
            -Subject "CN=SharePoint-Migration-Source" `
            -KeySpec KeyExchange `
            -FriendlyName "SharePoint List Migration Source" `
            -KeyLength 2048 `
            -NotAfter (Get-Date).AddYears(2) `
            -ErrorAction Stop
        
        Write-Host "   ✓ Certificate created: $($sourceCert.Thumbprint)" -ForegroundColor Green
        
        # Export to PFX
        Export-PfxCertificate -Cert $sourceCert `
            -FilePath $sourceCertPath `
            -Password $Password `
            -Force `
            -ErrorAction Stop | Out-Null
        
        Write-Host "   ✓ Exported to: $sourceCertPath" -ForegroundColor Green
        
        # Export public certificate
        Export-Certificate -Cert $sourceCert `
            -FilePath $sourceCertCerPath `
            -Type CERT `
            -Force `
            -ErrorAction Stop | Out-Null
        
        Write-Host "   ✓ Public certificate saved to: $sourceCertCerPath" -ForegroundColor Green
    }
    catch {
        Write-Host "   ❌ Failed to create source certificate: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}

Write-Host ""

# Generate Destination Certificate
$destCertPath = Join-Path $CertFolder "destCert.pfx"
$destCertCerPath = Join-Path $CertFolder "destCert.cer"

if ((Test-Path $destCertPath) -and -not $Force) {
    Write-Host "⚠️ Destination certificate already exists: $destCertPath" -ForegroundColor Yellow
    Write-Host "   Use -Force to overwrite" -ForegroundColor Yellow
}
else {
    Write-Host "2. Creating destination certificate..." -ForegroundColor Cyan
    
    try {
        $destCert = New-SelfSignedCertificate `
            -CertStoreLocation "cert:\CurrentUser\My" `
            -Subject "CN=SharePoint-Migration-Destination" `
            -KeySpec KeyExchange `
            -FriendlyName "SharePoint List Migration Destination" `
            -KeyLength 2048 `
            -NotAfter (Get-Date).AddYears(2) `
            -ErrorAction Stop
        
        Write-Host "   ✓ Certificate created: $($destCert.Thumbprint)" -ForegroundColor Green
        
        # Export to PFX
        Export-PfxCertificate -Cert $destCert `
            -FilePath $destCertPath `
            -Password $Password `
            -Force `
            -ErrorAction Stop | Out-Null
        
        Write-Host "   ✓ Exported to: $destCertPath" -ForegroundColor Green
        
        # Export public certificate
        Export-Certificate -Cert $destCert `
            -FilePath $destCertCerPath `
            -Type CERT `
            -Force `
            -ErrorAction Stop | Out-Null
        
        Write-Host "   ✓ Public certificate saved to: $destCertCerPath" -ForegroundColor Green
    }
    catch {
        Write-Host "   ❌ Failed to create destination certificate: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}

Write-Host ""
Write-Host "========== ✓ Certificate Generation Complete ==========" -ForegroundColor Green
Write-Host ""
Write-Host "📋 Next Steps:" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. Upload public certificates to Azure AD apps:" -ForegroundColor White
Write-Host "   - Source: Upload $sourceCertCerPath to source app registration" -ForegroundColor Gray
Write-Host "   - Destination: Upload $destCertCerPath to destination app registration" -ForegroundColor Gray
Write-Host ""
Write-Host "2. Update config.json with certificate password:" -ForegroundColor White
Write-Host "   - SourceCertPassword: [Enter your password]" -ForegroundColor Gray
Write-Host "   - DestinationCertPassword: [Enter your password]" -ForegroundColor Gray
Write-Host ""
Write-Host "3. Run certificate validation:" -ForegroundColor White
Write-Host "   .\Test-Certificate.ps1" -ForegroundColor Gray
Write-Host ""
Write-Host "📁 Certificate Files Created:" -ForegroundColor Yellow
Get-ChildItem $CertFolder -Filter "*.pfx", "*.cer" | ForEach-Object {
    Write-Host "   • $($_.Name)" -ForegroundColor White
}
Write-Host ""
