<#
.SYNOPSIS
    Small file-system helpers: saving downloaded bytes, internet shortcuts and folders.
#>

function Save-Bytes($Bytes, [string]$Path) {
    <#
    .SYNOPSIS
        Writes downloaded bytes to a file.
    .OUTPUTS
        System.Boolean. False when there was nothing to write (the download failed).
    #>
    if (-not $Bytes) { return $false }
    [IO.File]::WriteAllBytes($Path, $Bytes)
    $true
}

function Write-InternetShortcut([string]$Path, [string]$Url) {
    <#
    .SYNOPSIS
        Writes a Windows .url internet shortcut.
    #>
    [IO.File]::WriteAllText($Path, "[InternetShortcut]`r`nURL=$Url`r`n", [Text.Encoding]::ASCII)
}

function Initialize-Folder([string]$Path) {
    <#
    .SYNOPSIS
        Makes sure a folder exists and can be created.
    .OUTPUTS
        System.Boolean. False when the path is empty or cannot be created.
    #>
    try {
        if (-not $Path) { return $false }
        $null = New-Item -ItemType Directory -Path $Path -Force -ErrorAction Stop
        $true
    } catch {
        $false
    }
}
