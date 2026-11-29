<#
.SYNOPSIS
    Everything that talks to the Sede Electrónica as the logged-in holder ("clave concertada"): login, listing and documents.
.DESCRIPTION
    Reproduces the browser flow: ID and ID-card support number, then one owned cadastral reference, then "properties by
    holder". Only the holder's own data is reachable. The session stays in memory and the credentials are never stored.
#>

function Invoke-SedeRequest($Session, [string]$Path, $Form = $null, [string]$Referer = '') {
    <#
    .SYNOPSIS
        GETs a Sede page, or POSTs a form to it, inside the cookie session.
    .OUTPUTS
        The web response; its BaseResponse.ResponseUri is the final URL after redirects.
    #>
    $url = if ($Path -match '^https?:') { $Path } else { "$($script:Config.SedeBase)$Path" }
    $verb = if ($Form) { 'POST' } else { 'GET' }
    $request = @{ Uri = $url; WebSession = $Session; UserAgent = $script:Config.UserAgent; UseBasicParsing = $true; TimeoutSec = 60 }
    if ($Form) { $request += @{ Method = 'Post'; Body = $Form; ContentType = 'application/x-www-form-urlencoded'; Headers = @{ Referer = $Referer } } }
    Start-Sleep -Milliseconds $script:Config.RequestPauseMs
    $timer = [Diagnostics.Stopwatch]::StartNew()
    try {
        $response = Invoke-WebRequest @request
        Write-Log ('  {0} {1} -> {2}, {3} bytes, {4} ms' -f $verb, (Hide-Secrets $url), $response.StatusCode, $response.RawContentLength, $timer.ElapsedMilliseconds)
        $response
    } catch {
        Write-Log ('  {0} {1} -> ERROR after {2} ms: {3}' -f $verb, (Hide-Secrets $url), $timer.ElapsedMilliseconds, $_.Exception.Message)
        throw
    }
}

function Get-FinalUrl($Response) {
    <#
    .SYNOPSIS
        Returns the URL a response was finally served from, after redirects.
    #>
    $Response.BaseResponse.ResponseUri.AbsoluteUri
}

function Get-PdfBytes($Response, [string]$What) {
    <#
    .SYNOPSIS
        Returns the response body when it is a PDF, otherwise $null and a log line.
    #>
    $bytes = $Response.RawContentStream.ToArray()
    if (Test-Signature $bytes ([Text.Encoding]::ASCII.GetBytes('%PDF'))) { return , $bytes }
    Write-Log "  $What is not a PDF ($($bytes.Length) bytes)"
}

function Get-CertificatePdf($Session, [string]$FormUrl, $Form) {
    <#
    .SYNOPSIS
        Posts a "certificate" button of a Sede page and downloads the PDF it produces, or returns $null. Never throws.
    .NOTES
        The button redirects to SECCodigoCertificado.aspx, whose hidden codCertificacion and hdTipo are posted to SECPDF.aspx.
        Each call registers a new certificate (its own registry number) in the Sede.
    #>
    try {
        $page = Invoke-SedeRequest $Session $FormUrl $Form $FormUrl
        $fields = Get-FormFields $page.Content
        $code = $fields[(Get-ContentName 'codCertificacion')]
        if (-not $code) { Write-Log "  certificate page has no code (landed on $(Hide-Secrets (Get-FinalUrl $page)))"; return }
        $pdfForm = @{ codCertificado = $code; csv = $code; strTipo = $fields[(Get-ContentName 'hdTipo')] }
        Get-PdfBytes (Invoke-SedeRequest $Session '/cycBienInmueble/SECPDF.aspx?PG=true' $pdfForm (Get-FinalUrl $page)) 'certificate'
    } catch { Write-Log "  certificate failed: $($_.Exception.Message)" }
}

function New-HolderResult($Holder = $null, [string]$ErrorKind = '', [string]$Detail = '') {
    <#
    .SYNOPSIS
        Creates the outcome of a login: the holder session, or an error kind (Credentials, Reference, Network).
    #>
    [pscustomobject]@{ Holder = $Holder; ErrorKind = $ErrorKind; Detail = $Detail; Succeeded = (-not $ErrorKind) }
}

function Open-LoginPage($Session) {
    <#
    .SYNOPSIS
        Opens the Sede access page and chooses the holder service, which leads to the ID and support number page.
    .OUTPUTS
        The web response of the ID and support number page.
    #>
    $access = '/Accesos/SECAccInmuebles.aspx'
    $form = Get-FormFields (Invoke-SedeRequest $Session $access).Content
    Set-ContentFields $form @{ hdAutenticarServicio = 'S'; hdServicio = '1'; hdautenticado = 'N' }
    Invoke-SedeRequest $Session $access $form $access
}

function Submit-Credentials($Session, $LoginPage, [string]$Nif, [string]$Support) {
    <#
    .SYNOPSIS
        Sends the ID and support number. The Sede answers with a page holding a one-time code when it accepts them.
    .OUTPUTS
        The form fields of the answer, or $null when the Sede rejected the credentials.
    #>
    $login = Get-FinalUrl $LoginPage
    $form = Get-FormFields $LoginPage.Content
    $form['__EVENTTARGET'] = Get-ContentName 'bAceptar'
    Set-ContentFields $form @{ nif = $Nif; soporte = $Support }
    $answer = Get-FormFields (Invoke-SedeRequest $Session $login $form $login).Content
    if ($answer[(Get-ContentName 'hdCSV')]) { $answer }
}

function Submit-OwnedReference($Session, $LoginPage, $Fields, [string]$Reference) {
    <#
    .SYNOPSIS
        Sends one cadastral reference the holder owns, the Sede's second proof of identity.
    .OUTPUTS
        System.Boolean. True when the Sede accepted it and moved on to the holder search.
    #>
    $login = Get-FinalUrl $LoginPage
    $Fields['__EVENTTARGET'] = Get-ContentName 'bAceptar'
    Set-ContentFields $Fields @{ rc = $Reference }
    (Invoke-SedeRequest $Session $login $Fields $login).Content -match 'OVCBusquedaTitular'
}

function Open-HolderList($Session) {
    <#
    .SYNOPSIS
        Searches all the holder's properties, with no filters, and returns the list page.
    #>
    $page = Invoke-SedeRequest $Session '/CYCBienInmueble/OVCBusquedaTitular.aspx'
    $search = Get-FinalUrl $page
    $form = Get-FormFields $page.Content
    Set-ContentFields $form @{ txtFinalidad = 'Consulta'; ddlCCAA = ''; ddlProv = '-1'; ddlMun = '-1@-1'; TipoBien = '0'; btnAceptar = 'DATOS' }
    Invoke-SedeRequest $Session $search $form $search
}

function Connect-Holder([string]$Nif, [string]$Support, [string]$OwnedReference) {
    <#
    .SYNOPSIS
        Logs in as the holder and reads their property list and the official Excel. Never throws.
    .PARAMETER OwnedReference
        One cadastral reference the holder owns; the Sede asks for it as a second proof of identity.
    .OUTPUTS
        The object made by New-HolderResult. Its Holder has Session, Nif, Name, ListUrl, Links (see Get-HolderLinks),
        Excel (bytes) and Data (see Read-SedeExcel). No document PDFs are downloaded here.
    #>
    try {
        Write-Log '=== Holder login started (credentials are never logged) ==='
        $session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
        Write-Step 'stepOpen'
        $loginPage = Open-LoginPage $session

        Write-Step 'stepCredentials'
        $fields = Submit-Credentials $session $loginPage $Nif $Support
        if (-not $fields) { Write-Log 'Rejected: the Sede did not accept the ID / support number'; return New-HolderResult -ErrorKind 'Credentials' }

        Write-Step 'stepReference'
        if (-not (Submit-OwnedReference $session $loginPage $fields $OwnedReference)) {
            Write-Log 'Rejected: the Sede did not accept the owned reference'
            return New-HolderResult -ErrorKind 'Reference'
        }

        Write-Step 'stepListing'
        $listPage = Open-HolderList $session
        $listUrl = Get-FinalUrl $listPage
        $form = Get-FormFields $listPage.Content
        $form['__EVENTTARGET'] = Get-ContentName 'btnExcel'
        $excel = (Invoke-SedeRequest $session $listUrl $form $listUrl).RawContentStream.ToArray()
        $holder = [pscustomobject]@{
            Session = $session; Nif = $Nif; Name = (Get-HolderName $listPage.Content); ListUrl = $listUrl
            Links = @(Get-HolderLinks $listPage.Content); Excel = $excel; Data = (Read-SedeExcel $excel)
        }
        Write-Log "Holder '$($holder.Name)': $($holder.Links.Count) properties, Excel $($excel.Length) bytes, $($holder.Data.Count) rows read"
        New-HolderResult -Holder $holder
    } catch {
        Write-Log "=== Holder login FAILED: $($_.Exception.Message) ==="
        New-HolderResult -ErrorKind 'Network' -Detail $_.Exception.Message
    }
}

function Get-HolderCertificatePdf($Holder) {
    <#
    .SYNOPSIS
        Downloads the certificate of all the holder's properties, or returns $null. Never throws.
    #>
    try {
        $form = Get-FormFields (Invoke-SedeRequest $Holder.Session $Holder.ListUrl).Content
        Set-ContentFields $form @{ btnCertTodos1 = 'Certificación de todos los inmuebles' }
        Get-CertificatePdf $Holder.Session $Holder.ListUrl $form
    } catch { Write-Log "  holder certificate failed: $($_.Exception.Message)" }
}

function Get-ParcelDrawingPdf($Holder, $Link) {
    <#
    .SYNOPSIS
        Downloads the parcel drawing PDF of one of the holder's properties, or returns $null. Never throws.
    #>
    try {
        $path = '/Cartografia/ImprimirPDFCroquisParcela.aspx?del={0}&mun={1}&refcat={2}' -f $Link.Del, $Link.Mun, $Link.Reference
        Get-PdfBytes (Invoke-SedeRequest $Holder.Session $path) 'parcel drawing'
    } catch { Write-Log "  parcel drawing failed: $($_.Exception.Message)" }
}

function Get-PropertyCertificatePdf($Holder, $Link) {
    <#
    .SYNOPSIS
        Downloads the descriptive and graphic certificate of one of the holder's properties, or returns $null. Never throws.
    #>
    try {
        $path = '/CYCBienInmueble/OVCConCiud.aspx?UrbRus={0}&RefC={1}&del={2}&mun={3}&final=Consulta' -f $Link.Kind, $Link.Reference, $Link.Del, $Link.Mun
        $page = Invoke-SedeRequest $Holder.Session $path
        $form = Get-FormFields $page.Content
        $form['__EVENTTARGET'] = Get-ContentName 'CertDYG'
        $form['tbreloj'] = Get-Date -Format 'dd/MM/yyyy  HH:mm:ss'
        Get-CertificatePdf $Holder.Session (Get-FinalUrl $page) $form
    } catch { Write-Log "  property certificate failed: $($_.Exception.Message)" }
}
