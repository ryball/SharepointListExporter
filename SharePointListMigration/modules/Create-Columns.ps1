<# 
.SYNOPSIS
    Creates columns/fields in destination list
.DESCRIPTION
    Recreates fields based on exported column definitions
#>

function New-ListColumns {
    <#
    .SYNOPSIS
        Creates columns in destination list based on CSV export
    .PARAMETER ListName
        Name of the destination list
    .PARAMETER ColumnsData
        Array of column objects with field definitions
    .PARAMETER DryRun
        If true, only shows what would be created
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ListName,
        
        [Parameter(Mandatory = $true)]
        [array]$ColumnsData,
        
        [Parameter(Mandatory = $false)]
        [switch]$DryRun
    )
    
    try {
        Log-Message "Creating columns in list: $ListName" "INFO"
        
        # Get list
        $list = Get-PnPList -Identity $ListName -ErrorAction Stop
        
        if (-not $list) {
            throw "List '$ListName' not found"
        }
        
        # Fields to skip (system fields)
        $skipFields = @("ID", "ContentType", "Edit", "DocIcon", "Attachments", "ItemChildCount", 
                       "FolderChildCount", "Modified", "Created", "Author", "Editor", "_UIVersionString",
                       "AppAuthor", "AppEditor", "LinkTitle", "LinkTitleNoMenu", "DocIconImageUrl")
        
        $createdCount = 0
        $skippedCount = 0
        
        foreach ($column in $ColumnsData) {
            # Skip system and already-existing fields
            if ($skipFields -contains $column.Title -or $skipFields -contains $column.InternalName) {
                $skippedCount++
                continue
            }
            
            # Check if field already exists
            $existingField = Get-PnPField -List $list -Identity $column.InternalName -ErrorAction SilentlyContinue
            if ($existingField) {
                Log-Message "Field already exists: $($column.Title)" "WARNING"
                $skippedCount++
                continue
            }
            
            if ($DryRun) {
                Log-Message "[DRY RUN] Would create field: $($column.Title) (Type: $($column.FieldType))" "INFO"
                $createdCount++
                continue
            }
            
            try {
                $fieldParams = @{
                    List = $list
                    DisplayName = $column.Title
                    InternalName = $column.InternalName
                    Type = $column.FieldType
                    Required = [bool]::Parse($column.Required)
                    AddToDefaultView = $true
                }
                
                # Handle choice fields
                if ($column.FieldType -eq "Choice" -or $column.FieldType -eq "MultiChoice") {
                    if ($column.Choices -and $column.Choices -ne "") {
                        $choices = $column.Choices -split "\|"
                        $fieldParams['Choices'] = $choices
                    }
                    
                    if ($column.FieldType -eq "MultiChoice") {
                        $fieldParams['MultiChoice'] = $true
                    }
                }
                
                # Create field
                Add-PnPField @fieldParams -ErrorAction Stop | Out-Null
                
                Log-Message "Created field: $($column.Title)" "INFO"
                $createdCount++
            }
            catch {
                Log-Message "Warning: Failed to create field $($column.Title): $($_.Exception.Message)" "WARNING"
                $skippedCount++
            }
        }
        
        Log-Success "Column creation completed. Created: $createdCount, Skipped: $skippedCount"
        
        return @{ Created = $createdCount; Skipped = $skippedCount }
    }
    catch {
        Log-Error "Failed to create columns" $_
        throw $_
    }
}

Export-ModuleMember -Function New-ListColumns
