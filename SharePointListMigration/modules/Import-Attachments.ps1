<# 
.SYNOPSIS
    Imports attachments into destination list items
.DESCRIPTION
    Uploads attachments from exported local files to destination list items
#>

function Import-Attachments {
    <#
    .SYNOPSIS
        Imports attachments into destination list items
    .PARAMETER ListName
        Name of the destination list
    .PARAMETER AttachmentMetadataPath
        Path to the attachment metadata CSV file
    .PARAMETER AttachmentsBasePath
        Base path where attachments are stored locally
    .PARAMETER DryRun
        If true, only shows what would be imported
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ListName,
        
        [Parameter(Mandatory = $true)]
        [string]$AttachmentMetadataPath,
        
        [Parameter(Mandatory = $true)]
        [string]$AttachmentsBasePath,
        
        [Parameter(Mandatory = $false)]
        [switch]$DryRun
    )
    
    try {
        # Validate files exist
        if (-not (Test-Path $AttachmentMetadataPath)) {
            throw "Attachment metadata file not found: $AttachmentMetadataPath"
        }
        
        if (-not (Test-Path $AttachmentsBasePath)) {
            throw "Attachments base path not found: $AttachmentsBasePath"
        }
        
        Log-Message "Importing attachments from: $AttachmentsBasePath" "INFO"
        
        # Get list
        $list = Get-PnPList -Identity $ListName -ErrorAction Stop
        
        if (-not $list) {
            throw "List '$ListName' not found"
        }
        
        # Import metadata
        $attachmentMetadata = Import-Csv -Path $AttachmentMetadataPath -ErrorAction Stop
        
        if (-not $attachmentMetadata) {
            Log-Message "No attachments to import" "WARNING"
            return @{ Imported = 0; Failed = 0 }
        }
        
        Log-Message "Processing $($attachmentMetadata.Count) attachments" "INFO"
        
        $importedCount = 0
        $failedCount = 0
        $processedCount = 0
        
        foreach ($metadata in $attachmentMetadata) {
            $processedCount++
            
            if ($processedCount % 50 -eq 0) {
                Log-Message "Processing attachments: $processedCount / $($attachmentMetadata.Count)" "INFO"
            }
            
            try {
                $itemId = $metadata.ItemId
                $localPath = $metadata.LocalPath
                $fileName = $metadata.FileName
                
                # Validate local file exists
                if (-not (Test-Path $localPath)) {
                    Log-Message "Local attachment file not found: $localPath" "WARNING"
                    $failedCount++
                    continue
                }
                
                if ($DryRun) {
                    Log-Message "[DRY RUN] Would import attachment: $fileName to Item $itemId" "INFO"
                    $importedCount++
                    continue
                }
                
                # Get the list item
                $item = Get-PnPListItem -List $list -Id $itemId -ErrorAction SilentlyContinue
                
                if (-not $item) {
                    Log-Message "Destination item not found: $itemId" "WARNING"
                    $failedCount++
                    continue
                }
                
                # Upload attachment
                Add-PnPListItemAttachment -ListItem $item `
                    -Path $localPath `
                    -ErrorAction Stop | Out-Null
                
                Log-Message "Imported attachment: $fileName (Item: $itemId)" "INFO"
                $importedCount++
            }
            catch {
                Log-Message "Failed to import attachment from $($metadata.LocalPath): $($_.Exception.Message)" "WARNING"
                $failedCount++
            }
        }
        
        Log-Success "Attachment import completed. Imported: $importedCount, Failed: $failedCount"
        
        return @{ Imported = $importedCount; Failed = $failedCount }
    }
    catch {
        Log-Error "Failed to import attachments" $_
        throw $_
    }
}

Export-ModuleMember -Function Import-Attachments
