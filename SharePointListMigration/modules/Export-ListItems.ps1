<# 
.SYNOPSIS
    Exports SharePoint list items
.DESCRIPTION
    Retrieves all list items with column values and exports to CSV
#>

function Export-ListItems {
    <#
    .SYNOPSIS
        Exports all list items to CSV
    .PARAMETER ListName
        Name of the SharePoint list
    .PARAMETER OutputPath
        Path to save the exported CSV
    .PARAMETER PageSize
        Number of items to retrieve per page (default: 5000)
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
        [int]$PageSize = 5000,
        
        [Parameter(Mandatory = $false)]
        [switch]$DryRun
    )
    
    try {
        Log-Message "Exporting items from list: $ListName (PageSize: $PageSize)" "INFO"
        
        # Get list
        $list = Get-PnPList -Identity $ListName -ErrorAction Stop
        
        if (-not $list) {
            throw "List '$ListName' not found"
        }
        
        # Get all items with pagination
        $items = Get-PnPListItem -List $list -PageSize $PageSize -ErrorAction Stop
        
        if (-not $items) {
            Log-Message "No items found in list: $ListName" "WARNING"
            return @()
        }
        
        Log-Message "Retrieved $($items.Count) items from list" "INFO"
        
        # Convert to exportable format
        $exportedItems = @()
        $processedCount = 0
        
        foreach ($item in $items) {
            $processedCount++
            
            if ($processedCount % 100 -eq 0) {
                Log-Message "Processing items: $processedCount / $($items.Count)" "INFO"
            }
            
            $itemObj = @{
                ItemId = $item.Id
            }
            
            # Add all field values
            foreach ($field in $item.FieldValues.GetEnumerator()) {
                $key = $field.Key
                $value = $field.Value
                
                # Handle complex types
                if ($value -is [array]) {
                    $itemObj[$key] = ($value | ConvertTo-Json -Compress)
                }
                elseif ($value -is [object] -and $value.GetType().Name -eq "FieldLookupValue") {
                    $itemObj[$key] = "$($value.LookupId):$($value.LookupValue)"
                }
                elseif ($value -is [object] -and $value.GetType().Name -eq "FieldUserValue") {
                    $itemObj[$key] = "$($value.LookupId):$($value.LookupValue)"
                }
                else {
                    $itemObj[$key] = [string]$value
                }
            }
            
            $exportedItems += $itemObj
        }
        
        if ($DryRun) {
            Log-Message "[DRY RUN] Would export $($exportedItems.Count) items:" "INFO"
            if ($exportedItems.Count -gt 0) {
                $exportedItems | Select-Object -First 5 | Format-Table -AutoSize | Out-String | ForEach-Object { Log-Message $_ "INFO" }
                if ($exportedItems.Count -gt 5) {
                    Log-Message "... and $($exportedItems.Count - 5) more items" "INFO"
                }
            }
            return $exportedItems
        }
        
        # Export to CSV
        $exportedItems | Export-Csv -Path $OutputPath -NoTypeInformation -Force -ErrorAction Stop
        Log-Success "Exported $($exportedItems.Count) items to: $OutputPath"
        
        return $exportedItems
    }
    catch {
        Log-Error "Failed to export list items" $_
        throw $_
    }
}

Export-ModuleMember -Function Export-ListItems
