<#
.SYNOPSIS
    Developer shortcut (Ctrl+T) that fills the window from a local, git-ignored test file.
#>

function Import-LocalTestData {
    <#
    .SYNOPSIS
        Fills the list from test-properties.local.txt next to the script.
    .DESCRIPTION
        One parcel per line as Province;Municipality;Polygon;Parcel. An optional line holder;NIF;SupportNumber;OwnedReference
        On the "My properties" tab it fills the tab from the holder line, runs the search and then the whole download, with no
        questions asked; the results folder holds everything, including the run log. The parcel lines are skipped there so
        nothing is reported as already added. On any other tab it loads the parcel lines only.
        The file is git-ignored and does nothing when absent.
    #>
    $path = Join-Path $script:Config.RootDir 'test-properties.local.txt'
    if (-not (Test-Path $path)) { return }
    $onHolderTab = $script:ui.tabs.SelectedTab -eq $script:ui.tabDNI
    $runHolder = $false
    foreach ($line in Get-Content $path -Encoding UTF8) {
        $field = @($line.Split(';') | ForEach-Object { $_.Trim() })
        if ($field.Count -eq 4 -and $field[0] -eq 'holder') {
            if ($onHolderTab) { $script:ui.tNif.Text = $field[1]; $script:ui.tSup.Text = $field[2]; $script:ui.tOwn.Text = $field[3]; $runHolder = $true }
        } elseif (-not $onHolderTab) {
            Add-TestParcel $field
        }
    }
    if ($runHolder -and (Search-Holder)) { Start-UiDownload -Quiet }
}

function Add-TestParcel([string[]]$Field) {
    <#
    .SYNOPSIS
        Adds one parcel line of the test file to the list; invalid or duplicate lines are skipped.
    #>
    if ($Field.Count -lt 4 -or -not (Test-ParcelFields $Field[0] $Field[1] $Field[2] $Field[3])) { return }
    $request = New-ParcelRequest $Field[0] $Field[1] $Field[2] $Field[3]
    if (Test-DuplicateKey $request.Key) { return }
    Complete-RowAddition (Add-ListRow @($Field[0].ToUpper(), $Field[1].ToUpper(), $Field[2], $Field[3], '') $request)
    [Windows.Forms.Application]::DoEvents()
}
