<#
.SYNOPSIS
    The "My properties (ID)" tab: holder login and the list rows it adds.
#>

function Get-HolderErrorMessage($Login, [hashtable]$Texts) {
    <#
    .SYNOPSIS
        Turns a failed login into a message in the language of the given text table.
    #>
    $message = @{ Credentials = $Texts.errCreds; Reference = $Texts.errOwned }[$Login.ErrorKind]
    if ($message) { $message } else { "$($Texts.errNet): $($Login.Detail)" }
}

function Add-HolderRows($Holder) {
    <#
    .SYNOPSIS
        Adds each of the holder's properties to the list, skipping those already there, and checks them in the public service.
    #>
    foreach ($link in $Holder.Links) {
        $request = New-ReferenceRequest $link.Reference
        if (Test-DuplicateKey $request.Key) { continue }
        Write-Step 'stepLookup' @($link.Reference)
        Complete-RowAddition (Add-ListRow @('', '', '', '', $link.Reference) $request)
    }
}

function Search-Holder {
    <#
    .SYNOPSIS
        Logs in to the Sede with the holder tab's data and adds the holder's properties to the list. Writes no files.
    .NOTES
        The logged-in session stays in memory until the next search; the download uses it to fetch the Sede documents.
        The support number is cleared from the window as soon as it is sent and is never stored.
    .OUTPUTS
        System.Boolean. True when the properties were added.
    #>
    $ui = $script:ui; $text = Get-Text
    $nif = $ui.tNif.Text.Trim(); $support = $ui.tSup.Text.Trim(); $owned = $ui.tOwn.Text.Trim()
    if (-not ($nif -and $support -and (Test-ReferenceFormat $owned))) { Show-Warning $text.errDNI; return $false }
    Set-Busy $true
    try {
        try { $login = Connect-Holder $nif $support $owned } finally { $ui.tSup.Clear() }
        if (-not $login.Succeeded) {
            Show-Warning (Get-HolderErrorMessage $login $text)
            $ui.status.Text = $text.ready
            return $false
        }
        $script:State.Holder = $login.Holder
        Add-HolderRows $login.Holder
    } finally { Set-Busy $false }
    $ui.status.Text = $text.holderDone -f $login.Holder.Links.Count, $login.Holder.Name
    $true
}
