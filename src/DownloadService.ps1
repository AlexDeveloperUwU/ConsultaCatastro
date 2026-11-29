<#
.SYNOPSIS
    Application service: downloads every request into one results folder and writes the summary, the report and the run log.
#>

function New-SummaryRow($Prop, [string]$PdfPath, [string]$Status, [hashtable]$Texts) {
    <#
    .SYNOPSIS
        Builds the Excel row of a property, in the order of the summary headers. The holder columns are empty for other properties.
    #>
    $type = if ($Prop.Type) { $Texts[$Prop.Type] } else { '' }
    $sede = $Prop.Sede
    , @($Prop.Prov, $Prop.Mun, $Prop.Pol, $Prop.Par, $Prop.RC, $type, $Prop.Use, $Prop.Built, $Prop.Plot, $Prop.Addr,
        $Prop.Locality, $Prop.Place, $Prop.Postal, $sede.Right, $sede.Land, $sede.Building, $sede.Cadastral, $PdfPath, $Status)
}

function New-ErrorRow($Source, [string]$Message) {
    <#
    .SYNOPSIS
        Builds the Excel row of a request or property that failed, keeping whatever identifying data is known.
    #>
    , @($Source.Prov, $Source.Mun, $Source.Pol, $Source.Par, $Source.RC, '', '', '', '', '', '', '', '', '', '', '', '', '', $Message)
}

function Save-HolderFiles($Holder, [string]$ResultsDir, [hashtable]$Texts) {
    <#
    .SYNOPSIS
        Saves the holder's official Excel and the certificate of all their properties in the holder folder of the results.
    .OUTPUTS
        System.String. The path of the saved certificate, or nothing when it could not be downloaded.
    #>
    $folder = Join-Path $ResultsDir $Texts.holderDir
    $null = New-Item -ItemType Directory -Path $folder -Force
    [IO.File]::WriteAllBytes((Join-Path $folder (Get-FileName $Texts.holderExcelFile $Holder.Nif)), $Holder.Excel)
    Write-Step 'stepHolderFiles'
    Write-Log "Holder files: Excel saved ($($Holder.Excel.Length) bytes)"
    $certificate = Get-HolderCertificatePdf $Holder
    $certificatePath = $null
    if ($certificate) {
        $certificatePath = Join-Path $folder (Get-FileName $Texts.holderCertFile $Holder.Nif)
        [IO.File]::WriteAllBytes($certificatePath, $certificate)
    }
    Write-Log "Holder files: certificate $(if ($certificate) { 'saved' } else { 'MISSING' })"
    $certificatePath
}

function Save-HolderPropertyFiles($Holder, [string]$Reference, [string]$Folder, [hashtable]$Texts) {
    <#
    .SYNOPSIS
        Saves the parcel drawing PDF and the certificate of one holder property in its folder.
    .OUTPUTS
        Hashtable with Croquis and Certificate (whether each arrived) and CertificatePath, or $null when the property is not the holder's.
    #>
    $link = $Holder.Links | Where-Object { $_.Reference -eq $Reference } | Select-Object -First 1
    if (-not $link) { return $null }
    $outcome = @{ Croquis = $false; Certificate = $false; CertificatePath = $null }
    $drawing = Get-ParcelDrawingPdf $Holder $link
    if ($drawing) { [IO.File]::WriteAllBytes((Join-Path $Folder (Get-FileName $Texts.croquisPdfFile $Reference)), $drawing); $outcome.Croquis = $true }
    $certificate = Get-PropertyCertificatePdf $Holder $link
    if ($certificate) {
        $outcome.CertificatePath = Join-Path $Folder (Get-FileName $Texts.certFile $Reference)
        [IO.File]::WriteAllBytes($outcome.CertificatePath, $certificate)
        $outcome.Certificate = $true
    }
    Write-Log "Holder documents $Reference`: parcel drawing $(if ($outcome.Croquis) { 'ok' } else { 'MISSING' }), certificate $(if ($outcome.Certificate) { 'ok' } else { 'MISSING' })"
    $outcome
}

function Save-PropertyFiles($Prop, [string]$ResultsDir, [hashtable]$Texts, $Holder = $null) {
    <#
    .SYNOPSIS
        Creates the property's folder with its map shortcut, data shortcut, PDF record, parcel drawing and, for the holder's properties, the Sede documents.
    .OUTPUTS
        Object with Row (the Excel row), Record (the report page data) and Saved (whether everything expected was obtained).
    #>
    $point = Get-Coordinates $Prop
    $Prop.Lat = $point.Lat; $Prop.Lon = $point.Lon
    $relativeFolder = Join-Path $Texts.propertiesDir $Prop.RC
    $folder = Join-Path $ResultsDir $relativeFolder
    $null = New-Item -ItemType Directory -Path $folder -Force
    Write-InternetShortcut (Join-Path $folder (Get-FileName $Texts.mapFile $Prop.RC)) (Get-MapUrl $Prop)
    Write-InternetShortcut (Join-Path $folder (Get-FileName $Texts.dataFile $Prop.RC)) (Get-DataUrl $Prop)
    $relativePdf = Join-Path $relativeFolder (Get-FileName $Texts.recordFile $Prop.RC)
    $savedPdf = Save-Bytes (Get-RecordPdf $Prop) (Join-Path $ResultsDir $relativePdf)
    $hasCroquis = Save-Bytes (Get-CroquisPng $Prop) (Join-Path $folder (Get-FileName $Texts.croquisFile $Prop.RC))
    $sede = $null
    if ($Holder) {
        $sede = Save-HolderPropertyFiles $Holder $Prop.RC $folder $Texts
        $Prop | Add-Member -NotePropertyName Sede -NotePropertyValue $Holder.Data[$Prop.RC] -Force
    }
    $sedeComplete = -not $sede -or ($sede.Croquis -and $sede.Certificate)
    $status = if (-not $savedPdf) { $Texts.errPdf } elseif (-not $sedeComplete) { $Texts.errSedeDocs } else { $Texts.ok }
    $row = New-SummaryRow $Prop $(if ($savedPdf) { $relativePdf } else { '' }) $status $Texts
    $bestPdf = if ($sede -and $sede.Certificate) { $sede.CertificatePath } elseif ($savedPdf) { Join-Path $ResultsDir $relativePdf }
    [pscustomobject]@{ Row = $row; Saved = ($savedPdf -and $sedeComplete); Record = (New-PropertyRecord $Prop $savedPdf $hasCroquis $Texts $sede); BestPdf = $bestPdf }
}

function Write-CombinedPdf($Parts, [string]$ResultsDir, [hashtable]$Texts) {
    <#
    .SYNOPSIS
        Merges the given PDFs, in order, into the combined file of the results folder. Never throws.
    .PARAMETER Parts
        Full paths in reading order: the holder certificate first, then, for each property, the best document obtained.
    #>
    if (-not $Parts.Count) { Write-Log 'Combined PDF skipped: no PDFs to merge'; return }
    Write-Step 'merging'
    try {
        $timer = [Diagnostics.Stopwatch]::StartNew()
        $pages = Merge-PdfFiles @($Parts) (Join-Path $ResultsDir $Texts.combinedFile)
        Write-Log "Combined PDF: $($Parts.Count) documents, $pages pages, $($timer.ElapsedMilliseconds) ms"
    } catch {
        Write-Log "Combined PDF FAILED: $($_.Exception.Message)"
    }
}

function Invoke-Download($Requests, [string]$BaseDir, [hashtable]$Texts, [scriptblock]$OnProgress, $Holder = $null) {
    <#
    .SYNOPSIS
        Downloads every request into a new timestamped folder and writes the Excel summary, the report pages and the run log.
    .DESCRIPTION
        Each property gets a sub-folder named after its reference, inside the properties folder, with the PDF record, the parcel drawing, two internet
        shortcuts (map and data) and its own summary page. Catastro.html at the root indexes them all. With a logged-in
        Holder, the folder also gets the official Sede Excel and the holder certificate, and each of the holder's properties
        gets its parcel drawing PDF and certificate. Catastro.pdf then merges, in list order, the holder certificate (when
        logged in) and, for each property, the most complete document obtained: its certificate, else its PDF record.
        A property already saved in the run is skipped, and a failure on one
        property becomes an error row without stopping the rest.
    .PARAMETER Texts
        Text table (see $script:Texts) used for the summary headers, statuses and file names.
    .PARAMETER OnProgress
        Called with (completed, total, stage): before each request (stage item) and once more before the
        summary and pages are written (stage finish).
    .PARAMETER Holder
        Session made by Connect-Holder, or $null to download public data only.
    .OUTPUTS
        Hashtable with Ok, Bad (counts) and Dir (the folder created).
    #>
    $resultsDir = Join-Path $BaseDir ('Catastro_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
    $null = New-Item -ItemType Directory -Path $resultsDir -Force
    Write-Log "=== Download started: $(@($Requests).Count) requests, holder session: $([bool]$Holder), folder $resultsDir ==="
    $parts = New-Object Collections.ArrayList
    if ($Holder) {
        $holderCertificate = Save-HolderFiles $Holder $resultsDir $Texts
        if ($holderCertificate) { $null = $parts.Add($holderCertificate) }
    }
    $rows = New-Object Collections.ArrayList
    $records = New-Object Collections.ArrayList
    $saved = @{}
    $ok = 0; $bad = 0; $index = 0
    $total = @($Requests).Count
    foreach ($request in $Requests) {
        $index++
        if ($OnProgress) { & $OnProgress ($index - 1) $total 'item' }
        $lookup = Find-Properties $request
        if (-not $lookup.Succeeded) {
            $bad++
            $message = Format-LookupError $lookup $Texts
            Write-Log "Request $index of $total failed: $message"
            $null = $rows.Add((New-ErrorRow $request $message))
            $null = $records.Add((New-ErrorRecord $request $message))
            continue
        }
        foreach ($prop in $lookup.Props | Where-Object { -not $saved.ContainsKey($_.RC) }) {
            $saved[$prop.RC] = $true
            try {
                $outcome = Save-PropertyFiles $prop $resultsDir $Texts $Holder
                $null = $rows.Add($outcome.Row)
                $null = $records.Add($outcome.Record)
                if ($outcome.BestPdf) { $null = $parts.Add($outcome.BestPdf) }
                if ($outcome.Saved) { $ok++ } else { $bad++ }
            } catch {
                $bad++
                Write-Log "Property $($prop.RC) failed: $($_.Exception.Message)"
                $null = $rows.Add((New-ErrorRow $prop $_.Exception.Message))
                $null = $records.Add((New-ErrorRecord $prop $_.Exception.Message))
            }
        }
        Start-Sleep -Milliseconds $script:Config.RequestPauseMs
    }
    if ($OnProgress) { & $OnProgress $total $total 'finish' }
    Write-Xlsx (Join-Path $resultsDir $Texts.summary) $Texts.sheet $Texts.headers $rows @(7, 8, 14, 15, 16)
    Write-ReportPages $records $resultsDir $Texts
    Write-CombinedPdf $parts $resultsDir $Texts
    Write-Log "=== Download finished: $ok ok, $bad with problems ==="
    Save-RunLog (Join-Path $resultsDir $Texts.logFile)
    @{ Ok = $ok; Bad = $bad; Dir = $resultsDir }
}
