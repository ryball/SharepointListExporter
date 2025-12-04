<# 
.SYNOPSIS
    Exports attachments from SharePoint list items
.DESCRIPTION
    Downloads all attachments from list items to a local directory structure
#>

function Export-Attachments {
    <#
    .SYNOPSIS
        Exports attachments from list items
    .PARAMETER ListName
        Name of the SharePoint list
    .PARAMETER OutputPath
        Base path to save attachments (will create ItemID subdirectories)
    .PARAMETER DryRun
        If true, only shows what would be exported
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ListName,
        
        [Parameter(Mandatory = $true)]
        [string]$OutputPath,
        
        [Parameter(Mandatory = $false)]
        [switch]$DryRun
    )
    
    try {
        Log-Message "Exporting attachments from list: $ListName" "INFO"
        
        # Create output directory
        if (-not (Test-Path $OutputPath)) {
            New-Item -ItemType Directory -Path $OutputPath -Force | Out-Null
        }
        
        # Get list
        $list = Get-PnPList -Identity $ListName -ErrorAction Stop
        
        if (-not $list) {
            throw "List '$ListName' not found"
        }
        
        # Get items with attachment info
        $items = Get-PnPListItem -List $list -PageSize 5000 -ErrorAction Stop
        
        $attachmentMetadata = @()
        $totalAttachments = 0
        $processedItems = 0
        
        foreach ($item in $items) {
            $processedItems++
            
            if ($processedItems % 50 -eq 0) {
                Log-Message "Processing items for attachments: $processedItems / $($items.Count)" "INFO"
            }
            
            # Get attachments for this item
            $attachments = Get-PnPProperty -ClientObject $item -Property "AttachmentFiles" -ErrorAction SilentlyContinue
            
            if ($attachments -and $attachments.Count -gt 0) {
                foreach ($attachment in $attachments) {
                    $totalAttachments++
                    
                    # Create item-specific directory
                    $itemDir = Join-Path $OutputPath "Item_$($item.Id)"
                    if (-not (Test-Path $itemDir)) {
                        New-Item -ItemType Directory -Path $itemDir -Force | Out-Null
                    }
                    
                    $attachmentData = @{
                        ItemId           = $item.Id
                        FileName         = $attachment.FileName
                        FileSize         = $attachment.Length
                        ServerRelativeUrl = $attachment.ServerRelativeUrl
                        TimeLastModified = $attachment.TimeLastModified
                        LocalPath        = Join-Path $itemDir $attachment.FileName
                    }
                    
                    if ($DryRun) {
                        Log-Message "[DRY RUN] Would download: $($attachment.FileName) from Item $($item.Id)" "INFO"
                    }
                    else {
                        # Download attachment
                        try {
                            Get-PnPFile -Url $attachment.ServerRelativeUrl `
                                -Path $itemDir `
                                -Filename $attachment.FileName `
                                -Force `
                                -ErrorAction Stop | Out-Null
                        }
                        catch {
                            Log-Message "Warning: Failed to download attachment $($attachment.FileName) from Item $($item.Id): $($_.Exception.Message)" "WARNING"
                        }
                    }
                    
                    $attachmentMetadata += $attachmentData
                }
            }
        }
        
        if ($DryRun) {
            Log-Message "[DRY RUN] Would export $totalAttachments attachments" "INFO"
            return $attachmentMetadata
        }
        
        # Export attachment metadata
        if ($attachmentMetadata.Count -gt 0) {
            $metadataPath = Join-Path $OutputPath "AttachmentMetadata.csv"
            $attachmentMetadata | Export-Csv -Path $metadataPath -NoTypeInformation -Force -ErrorAction Stop
            Log-Success "Exported $totalAttachments attachments and metadata to: $OutputPath"
        }
        else {
            Log-Message "No attachments found in list" "INFO"
        }
        
        return $attachmentMetadata
    }
    catch {
        Log-Error "Failed to export attachments" $_
        throw $_
    }
}

Export-ModuleMember -Function Export-Attachments
