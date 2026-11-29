<#
.SYNOPSIS
    Debug log (one timestamped line per event, kept for the current query and in a global file) and progress steps.
#>

function Write-Log([string]$Message) {
    <#
    .SYNOPSIS
        Records a timestamped line in memory (for the results folder) and in ConsultaCatastro.log.
    .NOTES
        Never pass credentials, tokens or form bodies. Logging failures are ignored so they cannot break a run.
    #>
    $line = '{0:HH:mm:ss.fff}  {1}' -f (Get-Date), $Message
    $script:State.LogLines.Add($line)
    try { Add-Content -Path $script:Config.LogFile -Value $line -Encoding UTF8 } catch { }
}

function Write-Step([string]$Key, [object[]]$Arguments = @()) {
    <#
    .SYNOPSIS
        Announces a progress step: logged in English and shown to the user in their language through the status sink.
    .PARAMETER Key
        Name of a step text in the text table; its placeholders are filled with Arguments.
    .NOTES
        The window registers the sink in State.OnStatus; without one (tests, scripts) the step is only logged.
    #>
    Write-Log ($script:Texts.en[$Key] -f $Arguments)
    if ($script:State.OnStatus) { & $script:State.OnStatus ((Get-Text)[$Key] -f $Arguments) }
}

function Save-RunLog([string]$Path) {
    <#
    .SYNOPSIS
        Writes the log lines of the current query into the results folder and starts a new query log.
    #>
    Set-Content -Path $Path -Value $script:State.LogLines -Encoding UTF8
    $script:State.LogLines.Clear()
}

function Hide-Secrets([string]$Url) {
    <#
    .SYNOPSIS
        Masks the holder ID and one-time codes in a URL so it can be logged.
    #>
    $Url -replace '((?:nif|codigo)=)[^&]+', '$1***'
}
