<#
.SYNOPSIS
    PDF output: merges the downloaded PDFs into one file with the dependency-free merger in PdfMerger.cs.
#>

function Initialize-PdfMerger {
    <#
    .SYNOPSIS
        Compiles the PDF merger the first time it is needed (about a second); later calls do nothing.
    #>
    if (-not ('ConsultaCatastro.PdfMerger' -as [type])) { Add-Type -Path (Join-Path $PSScriptRoot 'PdfMerger.cs') }
}

function Merge-PdfFiles([string[]]$Paths, [string]$OutputPath) {
    <#
    .SYNOPSIS
        Writes one PDF holding the pages of every file in Paths, in order.
    .OUTPUTS
        System.Int32. The number of pages written.
    .NOTES
        Throws when a file is encrypted or uses a PDF feature the merger does not support.
    #>
    Initialize-PdfMerger
    $documents = New-Object 'Collections.Generic.List[byte[]]'
    foreach ($path in $Paths) { $documents.Add([IO.File]::ReadAllBytes($path)) }
    $result = [ConsultaCatastro.PdfMerger]::Merge($documents)
    [IO.File]::WriteAllBytes($OutputPath, $result.Bytes)
    $result.Pages
}
