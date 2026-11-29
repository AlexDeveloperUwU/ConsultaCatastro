<#
.SYNOPSIS
    Pure helpers for the Sede Electrónica: form bodies, page parsing and the official holder Excel. No I/O.
#>

function Get-FormFields([string]$Html) {
    <#
    .SYNOPSIS
        Collects the hidden inputs of an ASP.NET WebForms page (view state, anti-forgery tokens) as a form body.
    #>
    $fields = [ordered]@{}
    foreach ($tag in [regex]::Matches($Html, '<input\b[^>]*>')) {
        if ($tag.Value -notmatch 'type="hidden"' -or $tag.Value -notmatch 'name="([^"]+)"') { continue }
        $name = $Matches[1]
        $fields[$name] = if ($tag.Value -match 'value="([^"]*)"') { [Net.WebUtility]::HtmlDecode($Matches[1]) } else { '' }
    }
    $fields
}

function Get-ContentName([string]$Name) {
    <#
    .SYNOPSIS
        Returns the full name of a control of the Sede pages' content area (ctl00$Contenido$Name), as used in forms.
    #>
    'ctl00$Contenido$' + $Name
}

function Set-ContentFields($Form, [hashtable]$Values) {
    <#
    .SYNOPSIS
        Sets controls of the content area in a form body, by their short names.
    #>
    foreach ($name in $Values.Keys) { $Form[(Get-ContentName $name)] = $Values[$name] }
}

function Get-HolderName([string]$Html) {
    <#
    .SYNOPSIS
        Reads the holder's name from the list page header ("TITULAR: NAME (NIF)"), or an empty string.
    #>
    if ($Html -match 'TITULAR:\s*([^<]+?)\s*\(') { [Net.WebUtility]::HtmlDecode($Matches[1]) } else { '' }
}

function Get-HolderLinks([string]$Html) {
    <#
    .SYNOPSIS
        Lists each property of the holder's list page with its kind (U urban, R rustic) and its delegation and municipality codes.
    .OUTPUTS
        Objects with Kind, Reference, Del and Mun, one per reference, sorted by reference.
    #>
    $links = [regex]::Matches($Html, 'OVCConCiud\.aspx\?UrbRus=([UR])&amp;RefC=([A-Z0-9]{20})&amp;del=(\d+)&amp;mun=(\d+)')
    @($links | ForEach-Object { [pscustomobject]@{ Kind = $_.Groups[1].Value; Reference = $_.Groups[2].Value; Del = $_.Groups[3].Value; Mun = $_.Groups[4].Value } } |
            Sort-Object Reference -Unique)
}

function ConvertTo-InvariantNumber([string]$Text) {
    <#
    .SYNOPSIS
        Turns a Spanish-formatted number ("4.560,82") into an invariant one ("4560.82"), or an empty string when it is not a number.
    #>
    $clean = $Text.Trim().Replace('.', '').Replace(',', '.')
    if ($clean -match '^\d+(\.\d+)?$') { $clean } else { '' }
}

function Get-CellText($Cell, [string[]]$SharedStrings, $Ns) {
    <#
    .SYNOPSIS
        Returns the text of a worksheet cell, resolving shared strings.
    #>
    if ($Cell.t -eq 's') { return $SharedStrings[[int]$Cell.SelectSingleNode('x:v', $Ns).InnerText] }
    if ($Cell.t -eq 'inlineStr') { return $Cell.SelectSingleNode('x:is', $Ns).InnerText }
    $value = $Cell.SelectSingleNode('x:v', $Ns)
    if ($value) { $value.InnerText } else { '' }
}

function Read-ZipText($Zip, [string]$Name) {
    <#
    .SYNOPSIS
        Reads one UTF-8 entry of a zip archive as text, or null when it does not exist.
    #>
    $entry = $Zip.GetEntry($Name)
    if (-not $entry) { return $null }
    $reader = New-Object IO.StreamReader($entry.Open(), [Text.Encoding]::UTF8)
    try { $reader.ReadToEnd() } finally { $reader.Dispose() }
}

function Read-SedeExcel([byte[]]$Bytes) {
    <#
    .SYNOPSIS
        Reads the holder Excel of the Sede (rustic and urban sheets) into a table keyed by cadastral reference.
    .OUTPUTS
        Hashtable of reference -> object with Right (text such as "100,00 % de Propiedad"), Built, Plot, Land, Building and
        Cadastral (invariant numbers or empty strings). Sheets without references, such as BICE, add nothing.
    .NOTES
        Columns are matched by their letters, so rustic rows, which leave some cells blank, read like urban ones:
        A reference, C right, D built area, E plot area, G land value, H construction value, I cadastral value.
    #>
    $table = @{}
    $zip = New-Object IO.Compression.ZipArchive((New-Object IO.MemoryStream(, $Bytes)), [IO.Compression.ZipArchiveMode]::Read)
    try {
        $strings = New-Object Xml.XmlDocument
        $sharedXml = Read-ZipText $zip 'xl/sharedStrings.xml'
        $shared = @()
        if ($sharedXml) {
            $strings.LoadXml($sharedXml.TrimStart([char]0xFEFF))
            $ns = New-Object Xml.XmlNamespaceManager($strings.NameTable); $ns.AddNamespace('x', 'http://schemas.openxmlformats.org/spreadsheetml/2006/main')
            $shared = @($strings.SelectNodes('//x:si', $ns) | ForEach-Object { $_.InnerText })
        }
        foreach ($entry in @($zip.Entries | Where-Object { $_.FullName -like 'xl/worksheets/*.xml' })) {
            $sheet = New-Object Xml.XmlDocument
            $sheet.LoadXml((Read-ZipText $zip $entry.FullName).TrimStart([char]0xFEFF))
            $ns = New-Object Xml.XmlNamespaceManager($sheet.NameTable); $ns.AddNamespace('x', 'http://schemas.openxmlformats.org/spreadsheetml/2006/main')
            foreach ($row in $sheet.SelectNodes('//x:row', $ns)) {
                $cells = @{}
                foreach ($cell in $row.SelectNodes('x:c', $ns)) { $cells[($cell.r -replace '\d', '')] = (Get-CellText $cell $shared $ns).Trim() }
                $reference = $cells['A']
                if ($reference -notmatch '^[A-Z0-9]{20}$') { continue }
                $table[$reference] = [pscustomobject]@{
                    Right = $cells['C']; Built = (ConvertTo-InvariantNumber $cells['D']); Plot = (ConvertTo-InvariantNumber $cells['E'])
                    Land = (ConvertTo-InvariantNumber $cells['G']); Building = (ConvertTo-InvariantNumber $cells['H']); Cadastral = (ConvertTo-InvariantNumber $cells['I'])
                }
            }
        }
    } finally { $zip.Dispose() }
    $table
}
