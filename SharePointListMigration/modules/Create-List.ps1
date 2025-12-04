<# 
.SYNOPSIS
    Creates a new SharePoint list in destination tenant
.DESCRIPTION
    Recreates list structure based on source list definition
#>

function Create-List {
    <#
    .SYNOPSIS
        Creates a new list in destination site
    .PARAMETER ListName
        Name for the new list
    .PARAMETER ListTemplate
        SharePoint list template type (e.g., GenericList, DocumentLibrary)
    .PARAMETER Description
        List description
    .PARAMETER DryRun
        If true, only shows what would be created
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ListName,
        
        [Parameter(Mandatory = $true)]
        [string]$ListTemplate,
        
        [Parameter(Mandatory = $false)]
        [string]$Description = "",
        
        [Parameter(Mandatory = $false)]
        [switch]$DryRun
    )
    
    try {
        # Validate parameters
        if ([string]::IsNullOrWhiteSpace($ListName)) {
            throw "ListName cannot be empty"
        }
        
        Log-Message "Creating list: $ListName (Template: $ListTemplate)" "INFO"
        
        # Check if list already exists
        $existingList = Get-PnPList -Identity $ListName -ErrorAction SilentlyContinue
        if ($existingList) {
            Log-Message "List already exists: $ListName" "WARNING"
            return $existingList
        }
        
        if ($DryRun) {
            Log-Message "[DRY RUN] Would create list: $ListName with template: $ListTemplate" "INFO"
            return @{ Title = $ListName; BaseTemplate = $ListTemplate; Description = $Description }
        }
        
        # Get template type
        $template = [Microsoft.SharePoint.Client.ListTemplateType]::$ListTemplate
        
        # Create list
        $newList = New-PnPList -Title $ListName `
            -Template $template `
            -Description $Description `
            -ErrorAction Stop
        
        Log-Success "List created successfully: $ListName (ID: $($newList.Id))"
        
        return $newList
    }
    catch {
        Log-Error "Failed to create list: $ListName" $_
        throw $_
    }
}

Export-ModuleMember -Function Create-List
