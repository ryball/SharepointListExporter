<#
.SYNOPSIS
    SharePoint List Migration Master Script
.DESCRIPTION
    Orchestrates the complete migration of a SharePoint list from source to destination tenant
    including list structure, columns, items, and optional attachments.
.PARAMETER ConfigPath
    Path to the configuration JSON file (default: ./config.json)
.PARAMETER DryRun
    If specified, runs in dry-run mode showing what would be done without making changes
.PARAMETER SkipExport
    If specified, skips the export phase (assumes exports already exist)
.PARAMETER SkipCreate
    If specified, skips the list creation phase (assumes destination list exists)
.PARAMETER SkipImport
    If specified, skips the import phase
.PARAMETER SkipAttachments
    If specified, skips attachment migration
.EXAMPLE
    .\Migrate-List.ps1 -ConfigPath ./config.json -DryRun
    .\Migrate-List.ps1 -ConfigPath ./config.json
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$ConfigPath = "./config.json",
    
    [Parameter(Mandatory = $false)]
    [switch]$DryRun,
    
    [Parameter(Mandatory = $false)]
    [switch]$SkipExport,
    
    [Parameter(Mandatory = $false)]
    [switch]$SkipCreate,
    
    [Parameter(Mandatory = $false)]
    [switch]$SkipImport,
    
    [Parameter(Mandatory = $false)]
    [switch]$SkipAttachments
)

# Set error action preference
$ErrorActionPreference = "Stop"

# Get script directory
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$modulesDir = Join-Path $scriptDir "modules"
$outputDir = Join-Path $scriptDir "output"
$logsDir = Join-Path $scriptDir "logs"

# Import logging module
. (Join-Path $modulesDir "Initialize-Logger.ps1")
Initialize-Logger -LogPath $logsDir

try {
    Log-Message "======== SharePoint List Migration - Master Script ========" "INFO"
    Log-Message "DryRun: $DryRun | SkipExport: $SkipExport | SkipCreate: $SkipCreate | SkipImport: $SkipImport" "INFO"
    
    # ====== VALIDATE CONFIGURATION ======
    Log-Message "Step 1: Validating configuration..." "INFO"
    
    # Resolve config path
    if (-not (Test-Path $ConfigPath)) {
        throw "Configuration file not found: $ConfigPath"
    }
    
    $config = Get-Content -Path $ConfigPath -Raw | ConvertFrom-Json -ErrorAction Stop
    
    if (-not $config.SourceTenantId -or -not $config.SourceClientId) {
        throw "Source tenant configuration incomplete in config.json"
    }
    
    if (-not $config.DestinationTenantId -or -not $config.DestinationClientId) {
        throw "Destination tenant configuration incomplete in config.json"
    }
    
    Log-Success "Configuration validated"
    
    # ====== CONVERT CERT PASSWORDS TO SECURE STRINGS ======
    $sourceCertPassword = ConvertTo-SecureString $config.SourceCertPassword -AsPlainText -Force -ErrorAction Stop
    $destCertPassword = ConvertTo-SecureString $config.DestinationCertPassword -AsPlainText -Force -ErrorAction Stop
    
    # ====== ENSURE OUTPUT DIRECTORIES ======
    if (-not (Test-Path $outputDir)) {
        New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
    }
    
    $attachmentsDir = Join-Path $outputDir "attachments"
    if (-not (Test-Path $attachmentsDir)) {
        New-Item -ItemType Directory -Path $attachmentsDir -Force | Out-Null
    }
    
    # ====== PHASE 1: EXPORT FROM SOURCE ======
    if (-not $SkipExport) {
        Log-Message "Step 2: Exporting from source tenant..." "INFO"
        
        # Import connection module
        . (Join-Path $modulesDir "Connect-SourceTenant.ps1")
        
        # Connect to source
        Connect-SourceTenant -TenantId $config.SourceTenantId `
            -ClientId $config.SourceClientId `
            -CertificatePath $config.SourceCertPath `
            -CertificatePassword $sourceCertPassword `
            -SiteUrl $config.SourceSiteUrl `
            -DryRun:$DryRun
        
        # Import export modules
        . (Join-Path $modulesDir "Export-ListStructure.ps1")
        . (Join-Path $modulesDir "Export-ListColumns.ps1")
        . (Join-Path $modulesDir "Export-ListItems.ps1")
        . (Join-Path $modulesDir "Export-Attachments.ps1")
        
        # Export list structure
        $structurePath = Join-Path $outputDir "ListDefinition.csv"
        Export-ListStructure -ListName $config.SourceListName `
            -OutputPath $structurePath `
            -DryRun:$DryRun | Out-Null
        
        # Export columns
        $columnsPath = Join-Path $outputDir "ListColumns.csv"
        $columnsData = Export-ListColumns -ListName $config.SourceListName `
            -OutputPath $columnsPath `
            -DryRun:$DryRun
        
        # Export items
        $itemsPath = Join-Path $outputDir "ListItems.csv"
        $itemsData = Export-ListItems -ListName $config.SourceListName `
            -OutputPath $itemsPath `
            -PageSize $config.PageSize `
            -DryRun:$DryRun
        
        # Export attachments (optional)
        if ($config.ExportAttachments -and -not $SkipAttachments) {
            Export-Attachments -ListName $config.SourceListName `
                -OutputPath $attachmentsDir `
                -DryRun:$DryRun | Out-Null
        }
        
        # Disconnect from source
        . (Join-Path $modulesDir "Connect-SourceTenant.ps1")
        Disconnect-SourceTenant
        
        Log-Success "Export phase completed"
    }
    else {
        Log-Message "Export phase skipped - using existing exports" "INFO"
        
        # Load existing exports for phase 3
        $columnsPath = Join-Path $outputDir "ListColumns.csv"
        $itemsPath = Join-Path $outputDir "ListItems.csv"
        
        if (-not (Test-Path $columnsPath)) {
            throw "Columns export not found at: $columnsPath"
        }
        if (-not (Test-Path $itemsPath)) {
            throw "Items export not found at: $itemsPath"
        }
        
        $columnsData = Import-Csv -Path $columnsPath -ErrorAction Stop
        $itemsData = Import-Csv -Path $itemsPath -ErrorAction Stop
    }
    
    # ====== PHASE 2: CREATE LIST IN DESTINATION ======
    if (-not $SkipCreate) {
        Log-Message "Step 3: Creating list in destination tenant..." "INFO"
        
        # Import connection module
        . (Join-Path $modulesDir "Connect-DestinationTenant.ps1")
        
        # Connect to destination
        Connect-DestinationTenant -TenantId $config.DestinationTenantId `
            -ClientId $config.DestinationClientId `
            -CertificatePath $config.DestinationCertPath `
            -CertificatePassword $destCertPassword `
            -SiteUrl $config.DestinationSiteUrl `
            -DryRun:$DryRun
        
        # Import creation modules
        . (Join-Path $modulesDir "Create-List.ps1")
        . (Join-Path $modulesDir "Create-Columns.ps1")
        
        # Create list
        $structurePath = Join-Path $outputDir "ListDefinition.csv"
        if (Test-Path $structurePath) {
            $structure = Import-Csv -Path $structurePath | Select-Object -First 1
            Create-List -ListName $config.DestinationListName `
                -ListTemplate "GenericList" `
                -Description $structure.ListDescription `
                -DryRun:$DryRun | Out-Null
        }
        else {
            Create-List -ListName $config.DestinationListName `
                -ListTemplate "GenericList" `
                -Description "Migrated from $($config.SourceSiteUrl)" `
                -DryRun:$DryRun | Out-Null
        }
        
        # Create columns
        New-ListColumns -ListName $config.DestinationListName `
            -ColumnsData $columnsData `
            -DryRun:$DryRun | Out-Null
        
        Log-Success "List creation phase completed"
    }
    else {
        Log-Message "List creation phase skipped - using existing destination list" "INFO"
    }
    
    # ====== PHASE 3: IMPORT DATA TO DESTINATION ======
    if (-not $SkipImport) {
        Log-Message "Step 4: Importing items to destination list..." "INFO"
        
        # Ensure we're connected to destination
        . (Join-Path $modulesDir "Connect-DestinationTenant.ps1")
        Connect-DestinationTenant -TenantId $config.DestinationTenantId `
            -ClientId $config.DestinationClientId `
            -CertificatePath $config.DestinationCertPath `
            -CertificatePassword $destCertPassword `
            -SiteUrl $config.DestinationSiteUrl `
            -DryRun:$DryRun | Out-Null
        
        # Import item module
        . (Join-Path $modulesDir "Import-ListItems.ps1")
        
        # Import items
        $itemsPath = Join-Path $outputDir "ListItems.csv"
        Import-ListItems -ListName $config.DestinationListName `
            -ItemsPath $itemsPath `
            -BatchSize $config.BatchSize `
            -DryRun:$DryRun | Out-Null
        
        # Import attachments (optional)
        if ($config.ImportAttachments -and -not $SkipAttachments) {
            . (Join-Path $modulesDir "Import-Attachments.ps1")
            
            $attachmentMetadataPath = Join-Path $attachmentsDir "AttachmentMetadata.csv"
            if (Test-Path $attachmentMetadataPath) {
                Import-Attachments -ListName $config.DestinationListName `
                    -AttachmentMetadataPath $attachmentMetadataPath `
                    -AttachmentsBasePath $attachmentsDir `
                    -DryRun:$DryRun | Out-Null
            }
            else {
                Log-Message "No attachment metadata found - skipping attachment import" "WARNING"
            }
        }
        
        Log-Success "Item import phase completed"
    }
    else {
        Log-Message "Item import phase skipped" "INFO"
    }
    
    # ====== FINALIZE ======
    Log-Success "===== Migration completed successfully! ====="
    Log-Message "Output files location: $outputDir" "INFO"
    Log-Message "Log file: $($script:LogFile)" "INFO"
    
    # Disconnect
    Disconnect-DestinationTenant
}
catch {
    Log-Error "Migration failed!" $_
    exit 1
}
finally {
    Log-Message "======== Migration Script Completed ========" "INFO"
}
