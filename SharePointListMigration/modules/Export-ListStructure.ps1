<# 
.SYNOPSIS
    Exports SharePoint list structure and metadata
.DESCRIPTION
    Captures list template, description, and configuration for migration
#>

function Export-ListStructure {
    <#
    .SYNOPSIS
        Exports list structure information to CSV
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
        Log-Message "Exporting list structure for: $ListName" "INFO"
        
        # Get list
        $list = Get-PnPList -Identity $ListName -ErrorAction Stop
        
        if (-not $list) {
            throw "List '$ListName' not found"
        }
        
        # Prepare list definition object
        $listDefinition = @{
            ListId           = $list.Id
            ListName         = $list.Title
            ListDescription  = $list.Description
            ListTemplate     = $list.BaseTemplate
            ListUrl          = $list.RootFolder.ServerRelativeUrl
            ItemCount        = $list.ItemCount
            EnableVersioning = $list.EnableVersioning
            EnableMinorVersions = $list.EnableMinorVersions
            ExportDate       = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
            Hidden           = $list.Hidden
            ContentTypesEnabled = $list.ContentTypesEnabled
        }
        
        if ($DryRun) {
            Log-Message "[DRY RUN] Would export list structure:" "INFO"
            $listDefinition | Format-Table -AutoSize | Out-String | ForEach-Object { Log-Message $_ "INFO" }
            return $listDefinition
        }
        
        # Export to CSV
        $listDefinition | Export-Csv -Path $OutputPath -NoTypeInformation -Force -ErrorAction Stop
        Log-Success "List structure exported to: $OutputPath"
        
        return $listDefinition
    }
    catch {
        Log-Error "Failed to export list structure" $_
        throw $_
    }
}

Export-ModuleMember -Function Export-ListStructure
