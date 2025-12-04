<# 
.SYNOPSIS
    Logging utility module for SharePoint List Migration
.DESCRIPTION
    Provides consistent logging across all migration scripts with timestamps and severity levels
#>

function Initialize-Logger {
    <#
    .SYNOPSIS
        Initializes the logging system and creates log file
    .PARAMETER LogPath
        Path to the logs directory
    #>
    param(
        [Parameter(Mandatory = $true)]
        [string]$LogPath
    )
    
    if (-not (Test-Path $LogPath)) {
        New-Item -ItemType Directory -Path $LogPath -Force | Out-Null
    }
    
    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $script:LogFile = Join-Path $LogPath "Migration_$timestamp.log"
    
    # Create log file
    New-Item -ItemType File -Path $script:LogFile -Force | Out-Null
    
    Write-Host "🔍 Logging to: $script:LogFile" -ForegroundColor Cyan
    Log-Message "====== SharePoint List Migration Started at $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ======" "INFO"
}

function Log-Message {
    <#
    .SYNOPSIS
        Logs a message with timestamp and severity level
    .PARAMETER Message
        Message to log
    .PARAMETER Severity
        Severity level: INFO, WARNING, ERROR, SUCCESS
    #>
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message,
        
        [Parameter(Mandatory = $false)]
        [ValidateSet("INFO", "WARNING", "ERROR", "SUCCESS")]
        [string]$Severity = "INFO"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [$Severity] $Message"
    
    # Write to file
    if ($script:LogFile) {
        Add-Content -Path $script:LogFile -Value $logEntry
    }
    
    # Write to console with color
    switch ($Severity) {
        "INFO" { Write-Host $logEntry -ForegroundColor Gray }
        "WARNING" { Write-Host $logEntry -ForegroundColor Yellow }
        "ERROR" { Write-Host $logEntry -ForegroundColor Red }
        "SUCCESS" { Write-Host $logEntry -ForegroundColor Green }
    }
}

function Log-Error {
    <#
    .SYNOPSIS
        Logs an error with exception details
    .PARAMETER Message
        Error message
    .PARAMETER Exception
        Exception object
    #>
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message,
        
        [Parameter(Mandatory = $false)]
        [System.Exception]$Exception
    )
    
    Log-Message $Message "ERROR"
    if ($Exception) {
        Log-Message "Exception: $($Exception.Message)" "ERROR"
        Log-Message "StackTrace: $($Exception.StackTrace)" "ERROR"
    }
}

function Log-Success {
    <#
    .SYNOPSIS
        Logs a success message
    .PARAMETER Message
        Success message
    #>
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message
    )
    
    Log-Message $Message "SUCCESS"
}

Export-ModuleMember -Function Initialize-Logger, Log-Message, Log-Error, Log-Success
