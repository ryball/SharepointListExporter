<# 
.SYNOPSIS
    Exports SharePoint list columns/fields metadata
.DESCRIPTION
    Captures field definitions (InternalName, Title, Type, Choices, Required, etc.)
#>

function Export-ListColumns {
    <#
    .SYNOPSIS
        Exports list columns/fields to CSV
    .PARAMETER ListName
        Name of the SharePoint list
    .PARAMETER OutputPath
        Path to save the exported CSV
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
        Log-Message "Exporting columns for list: $ListName" "INFO"
        
        # Get list
        $list = Get-PnPList -Identity $ListName -ErrorAction Stop
        
        if (-not $list) {
            throw "List '$ListName' not found"
        }
        
        # Get fields
        $fields = Get-PnPField -List $list -ErrorAction Stop | 
                  Where-Object { $_.Hidden -eq $false -and $_.ReadOnlyField -eq $false }
        
        $columnsData = @()
        
        foreach ($field in $fields) {
            $fieldObj = @{
                InternalName      = $field.InternalName
                Title             = $field.Title
                FieldType         = $field.TypeAsString
                Required          = $field.Required
                Hidden            = $field.Hidden
                ReadOnly          = $field.ReadOnlyField
                Description       = $field.Description
                DefaultValue      = $field.DefaultValue
                FieldId           = $field.Id
            }
            
            # Handle choice fields
            if ($field.TypeAsString -eq "Choice" -or $field.TypeAsString -eq "MultiChoice") {
                try {
                    $fieldXml = [xml]$field.SchemaXml
                    $choices = $fieldXml.Field.CHOICES.CHOICE | ForEach-Object { $_ }
                    $fieldObj['Choices'] = ($choices -join "|")
                }
                catch {
                    $fieldObj['Choices'] = ""
                }
            }
            
            # Handle lookup fields
            if ($field.TypeAsString -eq "Lookup" -or $field.TypeAsString -eq "LookupMulti") {
                try {
                    $fieldXml = [xml]$field.SchemaXml
                    $fieldObj['LookupListId'] = $fieldXml.Field.Attributes['List'].Value
                    $fieldObj['LookupField'] = $fieldXml.Field.Attributes['ShowField'].Value
                }
                catch {
                    $fieldObj['LookupListId'] = ""
                    $fieldObj['LookupField'] = ""
                }
            }
            
            $columnsData += $fieldObj
        }
        
        if ($DryRun) {
            Log-Message "[DRY RUN] Would export $($columnsData.Count) columns:" "INFO"
            $columnsData | Format-Table -AutoSize | Out-String | ForEach-Object { Log-Message $_ "INFO" }
            return $columnsData
        }
        
        # Export to CSV
        $columnsData | Export-Csv -Path $OutputPath -NoTypeInformation -Force -ErrorAction Stop
        Log-Success "Exported $($columnsData.Count) columns to: $OutputPath"
        
        return $columnsData
    }
    catch {
        Log-Error "Failed to export list columns" $_
        throw $_
    }
}

Export-ModuleMember -Function Export-ListColumns
