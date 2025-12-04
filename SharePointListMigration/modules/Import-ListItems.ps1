<# 
.SYNOPSIS
    Imports list items into destination list
.DESCRIPTION
    Imports items from CSV with batch processing for performance
#>

function Import-ListItems {
    <#
    .SYNOPSIS
        Imports items from CSV into destination list
    .PARAMETER ListName
        Name of the destination list
    .PARAMETER ItemsPath
        Path to the items CSV file
    .PARAMETER BatchSize
        Number of items to process in each batch (default: 500)
    .PARAMETER DryRun
        If true, only shows what would be imported
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ListName,
        
        [Parameter(Mandatory = $true)]
        [string]$ItemsPath,
        
        [Parameter(Mandatory = $false)]
        [int]$BatchSize = 500,
        
        [Parameter(Mandatory = $false)]
        [switch]$DryRun
    )
    
    try {
        # Validate file exists
        if (-not (Test-Path $ItemsPath)) {
            throw "Items file not found: $ItemsPath"
        }
        
        Log-Message "Importing items from: $ItemsPath" "INFO"
        
        # Get list
        $list = Get-PnPList -Identity $ListName -ErrorAction Stop
        
        if (-not $list) {
            throw "List '$ListName' not found"
        }
        
        # Import CSV
        $items = Import-Csv -Path $ItemsPath -ErrorAction Stop
        
        if (-not $items) {
            Log-Message "No items to import" "WARNING"
            return @{ Imported = 0; Failed = 0 }
        }
        
        Log-Message "Processing $($items.Count) items in batches of $BatchSize" "INFO"
        
        $importedCount = 0
        $failedCount = 0
        $batchCount = 0
        
        # Process items in batches
        for ($i = 0; $i -lt $items.Count; $i += $BatchSize) {
            $batchCount++
            $batch = $items[$i..([Math]::Min($i + $BatchSize - 1, $items.Count - 1))]
            
            Log-Message "Processing batch $batchCount of $([Math]::Ceiling($items.Count / $BatchSize))" "INFO"
            
            foreach ($item in $batch) {
                if ($DryRun) {
                    $itemValues = @{}
                    $item.PSObject.Properties | ForEach-Object {
                        if ($_.Name -ne "ItemId" -and -not [string]::IsNullOrWhiteSpace($_.Value)) {
                            $itemValues[$_.Name] = $_.Value
                        }
                    }
                    Log-Message "[DRY RUN] Would import item with values: $($itemValues | ConvertTo-Json -Compress)" "INFO"
                    $importedCount++
                    continue
                }
                
                try {
                    # Prepare item values (skip ItemId as it's read-only)
                    $itemValues = @{}
                    $item.PSObject.Properties | ForEach-Object {
                        if ($_.Name -ne "ItemId" -and -not [string]::IsNullOrWhiteSpace($_.Value)) {
                            $key = $_.Name
                            $value = $_.Value
                            
                            # Try to parse JSON for complex fields
                            if ($value.StartsWith("[") -or $value.StartsWith("{")) {
                                try {
                                    $value = $value | ConvertFrom-Json
                                }
                                catch {
                                    # Keep as string if JSON parsing fails
                                }
                            }
                            
                            $itemValues[$key] = $value
                        }
                    }
                    
                    # Add item to list
                    if ($itemValues.Count -gt 0) {
                        Add-PnPListItem -List $list -Values $itemValues -ErrorAction Stop | Out-Null
                        $importedCount++
                    }
                    else {
                        Log-Message "Item has no values to import (ItemId: $($item.ItemId))" "WARNING"
                        $failedCount++
                    }
                }
                catch {
                    Log-Message "Failed to import item (ItemId: $($item.ItemId)): $($_.Exception.Message)" "WARNING"
                    $failedCount++
                }
            }
        }
        
        Log-Success "Item import completed. Imported: $importedCount, Failed: $failedCount"
        
        return @{ Imported = $importedCount; Failed = $failedCount }
    }
    catch {
        Log-Error "Failed to import list items" $_
        throw $_
    }
}

Export-ModuleMember -Function Import-ListItems
