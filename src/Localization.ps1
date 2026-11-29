<#
.SYNOPSIS
    Spanish and English texts and helpers to pick the active language.
#>

$script:Texts = @{
    es = @{
        code = 'es'; title = 'Consulta Catastro - descarga de fichas'; lang = 'Idioma'
        tabPP = 'Por parcela'; tabRC = 'Por referencia catastral'; tabDNI = 'Mis propiedades (DNI)'
        nif = 'DNI / NIE del titular'; support = 'Nº de soporte / IDESP'; ownRC = 'Una referencia catastral de la que seas titular'; find = 'Buscar mis propiedades'
        errDNI = 'Rellena DNI/NIE, número de soporte y una referencia catastral de 20 caracteres.'
        errCreds = 'La Sede no acepta ese DNI/NIE y número de soporte.'
        errOwned = 'La Sede no reconoce esa referencia como tuya. Usa una de la que seas titular.'
        holderDone = '{0} propiedades de {1} en la lista. Pulsa "Descargar fichas" para bajarlo todo.'
        propertiesDir = 'Propiedades'; holderDir = 'Titular'; logFile = 'Registro.txt'; combinedFile = 'Catastro.pdf'; merging = 'Uniendo los PDF en Catastro.pdf...'
        stepOpen = 'Paso 1/4: abriendo el acceso de la Sede'; stepCredentials = 'Paso 2/4: enviando DNI y número de soporte'
        stepReference = 'Paso 3/4: enviando la referencia catastral'; stepListing = 'Paso 4/4: leyendo mis propiedades y el Excel oficial'
        stepLookup = 'Consultando {0} en el servicio público...'; stepHolderFiles = 'Guardando los archivos del titular...'
        holderExcelFile = 'Listado de inmuebles - {0}.xlsx'; holderCertFile = 'Certificado de todos los inmuebles - {0}.pdf'
        recordFile = '{0} - Consulta descriptiva y gráfica.pdf'; croquisFile = '{0} - Croquis de la parcela.png'; croquisPdfFile = '{0} - Croquis de la parcela.pdf'
        certFile = '{0} - Certificado descriptivo y gráfico.pdf'; pageFile = '{0} - Resumen.html'
        errSedeDocs = 'Ficha obtenida, pero faltan documentos de la Sede'
        prov = 'Provincia'; mun = 'Municipio'; pol = 'Polígono'; par = 'Parcela'; rc = 'Referencia catastral (20 caracteres)'
        add = 'Añadir'; remove = 'Quitar seleccionada'; edit = 'Editar seleccionada'; folder = 'Guardar en:'; change = 'Cambiar...'
        download = 'Descargar fichas'; ready = 'Listo.'; list = 'Propiedades a descargar'
        errPP = 'Rellena provincia, municipio, polígono (hasta 3 cifras) y parcela (hasta 5 cifras), solo números.'
        errCodes = @{
            '1' = 'El Catastro tiene un problema ahora mismo. Inténtalo de nuevo más tarde.'
            '3' = 'La referencia catastral debe tener 14, 18 o 20 caracteres.'
            '4' = 'La referencia catastral no está bien formada. Revísala.'
            '5' = 'El Catastro no tiene ninguna propiedad con esos datos.'
            '9' = 'Esa referencia catastral no existe en el Catastro.'
            '12' = 'El Catastro no reconoce esa provincia.'
            '22' = 'El Catastro no reconoce ese municipio. Revisa cómo está escrito o elígelo de la lista.'
            '61' = 'Falta el polígono.'; '62' = 'Falta la parcela.'
            '63' = 'El polígono puede tener como máximo 3 cifras.'
            '64' = 'La parcela puede tener como máximo 5 cifras.'
            '72' = 'El Catastro no tiene mapa de esa zona.'
        }
        errRC = 'La referencia catastral debe tener 20 letras o números.'
        errEmpty = 'Añade al menos una propiedad.'
        working = 'Descargando {0} de {1}...'; finishing = 'Generando resumen e informes...'
        done = 'Terminado: {0} correctas, {1} con problemas.'; openq = '¿Abrir la carpeta con los resultados?'
        ok = 'Correcto'; errNotFound = 'No encontrada en el Catastro'; errPdf = 'Datos obtenidos, pero la ficha PDF no se pudo descargar'
        dup = 'Esa propiedad ya está en la lista.'; copied = 'Copiado: {0}'; busyMsg = 'Hay una descarga en curso. Espera a que termine.'
        errFolder = 'No se puede usar esa carpeta. Elige otra con el botón "Cambiar...".'
        offline = 'Sin conexión con el Catastro: la descarga necesita internet.'
        errNet = 'Error de conexión'; summary = 'Resumen.xlsx'; sheet = 'Catastro'; mapFile = '{0} - Mapa catastral.url'; dataFile = '{0} - Datos catastrales.url'
        RU = 'Rústico'; UR = 'Urbano'
        web = @{
            eyebrow = 'Consulta Catastro'; title = 'Resumen de propiedades'; generated = 'Generado el {0}'
            search = 'Buscar por referencia, municipio o dirección'
            fAll = 'Todas'; fRural = 'Rústicas'; fUrban = 'Urbanas'; fProblems = 'Con problemas'
            colRef = 'Referencia catastral'; colMun = 'Municipio'; colPolPar = 'Pol. / Parc.'; colType = 'Tipo'
            colUse = 'Uso'; colPlot = 'Sup. parcela'; colLinks = 'Abrir'
            linkData = 'Datos'; linkPdf = 'PDF'; noPdf = 'Sin PDF'; empty = 'Ninguna propiedad coincide.'
            clear = 'Quitar filtros'; showing = 'Mostrando {0} de {1} propiedades'
            back = 'Todas las propiedades'; copy = 'Copiar'; copied = 'Copiado'; noPdfWarn = 'Sin ficha PDF'
            sectionData = 'Datos catastrales'; province = 'Provincia'; municipality = 'Municipio'; polygon = 'Polígono'; parcel = 'Parcela'
            type = 'Tipo'; use = 'Uso'; built = 'Superficie construida'; plot = 'Superficie de la parcela'; address = 'Dirección'
            croquis = 'Croquis de la parcela'; docsTitle = 'Documentos y enlaces'
            pdfTitle = 'Ficha PDF'; pdfSub = 'Consulta descriptiva y gráfica'
            mapTitle = 'Mapa catastral'; mapSub = 'Se abre en la Sede del Catastro'
            dataTitle = 'Datos catastrales'; dataSub = 'Verificar en la Sede del Catastro'
            locality = 'Localidad'; place = 'Paraje'; postal = 'Código postal'
            age = 'Antigüedad'; coords = 'Coordenadas (lat., long.)'
            googleTitle = 'Google Maps'; pointSub = 'Centro de la parcela'
            cropsTitle = 'Cultivos de la parcela'; cropName = 'Cultivo'; cropClass = 'Clase'; cropIntensity = 'Intensidad productiva'; cropArea = 'Superficie'
            buildsTitle = 'Construcciones'; buildUse = 'Uso'; buildType = 'Tipología'; buildWhere = 'Situación'; buildArea = 'Superficie'
            prev = 'Anterior'; next = 'Siguiente'
            right = 'Derecho (titular)'; land = 'Valor del suelo'; building = 'Valor de la construcción'; cadastral = 'Valor catastral'
            certTitle = 'Certificado descriptivo y gráfico'; certSub = 'Documento de la Sede, como titular'
            drawingTitle = 'Croquis de la parcela (PDF)'; drawingSub = 'Documento de la Sede, como titular'
        }
        headers = @('Provincia', 'Municipio', 'Polígono', 'Parcela', 'Referencia catastral', 'Tipo', 'Uso', 'Sup. construida (m²)', 'Sup. parcela (m²)', 'Dirección', 'Localidad', 'Paraje', 'Código postal', 'Derecho (titular)', 'Valor suelo (€)', 'Valor construcción (€)', 'Valor catastral (€)', 'Ficha PDF', 'Estado')
    }
    en = @{
        code = 'en'; title = 'Cadastre lookup - bulk record download'; lang = 'Language'
        tabPP = 'By parcel'; tabRC = 'By cadastral reference'; tabDNI = 'My properties (ID)'
        nif = 'Holder ID (DNI / NIE)'; support = 'ID-card support number'; ownRC = 'One cadastral reference you own'; find = 'Find my properties'
        errDNI = 'Fill in the ID, the support number and a 20-character cadastral reference.'
        errCreds = 'The Sede does not accept that ID and support number.'
        errOwned = 'The Sede does not recognise that reference as yours. Use one you own.'
        holderDone = '{0} properties of {1} in the list. Click "Download records" to get everything.'
        propertiesDir = 'Properties'; holderDir = 'Holder'; logFile = 'Log.txt'; combinedFile = 'Catastro.pdf'; merging = 'Merging the PDFs into Catastro.pdf...'
        stepOpen = 'Step 1/4: opening the Sede access page'; stepCredentials = 'Step 2/4: sending ID and support number'
        stepReference = 'Step 3/4: sending the owned reference'; stepListing = 'Step 4/4: reading my properties and the official Excel'
        stepLookup = 'Looking up {0} in the public service...'; stepHolderFiles = 'Saving the holder files...'
        holderExcelFile = 'Property list - {0}.xlsx'; holderCertFile = 'Certificate of all properties - {0}.pdf'
        recordFile = '{0} - Descriptive and graphic query.pdf'; croquisFile = '{0} - Parcel drawing.png'; croquisPdfFile = '{0} - Parcel drawing.pdf'
        certFile = '{0} - Descriptive and graphic certificate.pdf'; pageFile = '{0} - Summary.html'
        errSedeDocs = 'Record obtained, but some Sede documents are missing'
        prov = 'Province'; mun = 'Municipality'; pol = 'Polygon'; par = 'Parcel'; rc = 'Cadastral reference (20 characters)'
        add = 'Add'; remove = 'Remove selected'; edit = 'Edit selected'; folder = 'Save to:'; change = 'Change...'
        download = 'Download records'; ready = 'Ready.'; list = 'Properties to download'
        errPP = 'Fill in province, municipality, polygon (up to 3 digits) and parcel (up to 5 digits), numbers only.'
        errCodes = @{
            '1' = 'The Cadastre has a problem right now. Try again later.'
            '3' = 'The cadastral reference must have 14, 18 or 20 characters.'
            '4' = 'The cadastral reference is not well formed. Check it.'
            '5' = 'The Cadastre has no property with those details.'
            '9' = 'That cadastral reference does not exist in the Cadastre.'
            '12' = 'The Cadastre does not recognise that province.'
            '22' = 'The Cadastre does not recognise that municipality. Check the spelling or pick it from the list.'
            '61' = 'The polygon is missing.'; '62' = 'The parcel is missing.'
            '63' = 'The polygon can have at most 3 digits.'
            '64' = 'The parcel can have at most 5 digits.'
            '72' = 'The Cadastre has no map for that area.'
        }
        errRC = 'The cadastral reference must be 20 letters or digits.'
        errEmpty = 'Add at least one property.'
        working = 'Downloading {0} of {1}...'; finishing = 'Writing summary and reports...'
        done = 'Finished: {0} succeeded, {1} with problems.'; openq = 'Open the results folder?'
        ok = 'OK'; errNotFound = 'Not found in the Cadastre'; errPdf = 'Data retrieved, but the PDF record could not be downloaded'
        dup = 'That property is already in the list.'; copied = 'Copied: {0}'; busyMsg = 'A download is in progress. Please wait until it finishes.'
        errFolder = 'That folder cannot be used. Choose another one with the "Change..." button.'
        offline = 'No connection to the Cadastre: downloading needs internet.'
        errNet = 'Connection error'; summary = 'Summary.xlsx'; sheet = 'Cadastre'; mapFile = '{0} - Cadastral map.url'; dataFile = '{0} - Cadastral data.url'
        RU = 'Rural'; UR = 'Urban'
        web = @{
            eyebrow = 'Cadastre lookup'; title = 'Property summary'; generated = 'Generated on {0}'
            search = 'Search by reference, municipality or address'
            fAll = 'All'; fRural = 'Rural'; fUrban = 'Urban'; fProblems = 'With problems'
            colRef = 'Cadastral reference'; colMun = 'Municipality'; colPolPar = 'Pol. / Parc.'; colType = 'Type'
            colUse = 'Use'; colPlot = 'Plot area'; colLinks = 'Open'
            linkData = 'Data'; linkPdf = 'PDF'; noPdf = 'No PDF'; empty = 'No property matches.'
            clear = 'Clear filters'; showing = 'Showing {0} of {1} properties'
            back = 'All properties'; copy = 'Copy'; copied = 'Copied'; noPdfWarn = 'No PDF record'
            sectionData = 'Cadastral data'; province = 'Province'; municipality = 'Municipality'; polygon = 'Polygon'; parcel = 'Parcel'
            type = 'Type'; use = 'Use'; built = 'Built area'; plot = 'Plot area'; address = 'Address'
            croquis = 'Parcel drawing'; docsTitle = 'Documents and links'
            pdfTitle = 'PDF record'; pdfSub = 'Descriptive and graphic query'
            mapTitle = 'Cadastral map'; mapSub = 'Opens on the Catastro website'
            dataTitle = 'Cadastral data'; dataSub = 'Verify on the Catastro website'
            locality = 'Locality'; place = 'Place name'; postal = 'Postal code'
            age = 'Year built'; coords = 'Coordinates (lat., long.)'
            googleTitle = 'Google Maps'; pointSub = 'Centre of the parcel'
            cropsTitle = 'Parcel crops'; cropName = 'Crop'; cropClass = 'Class'; cropIntensity = 'Productive intensity'; cropArea = 'Area'
            buildsTitle = 'Constructions'; buildUse = 'Use'; buildType = 'Type'; buildWhere = 'Location'; buildArea = 'Area'
            prev = 'Previous'; next = 'Next'
            right = 'Right (holder)'; land = 'Land value'; building = 'Construction value'; cadastral = 'Cadastral value'
            certTitle = 'Descriptive and graphic certificate'; certSub = 'Sede document, as holder'
            drawingTitle = 'Parcel drawing (PDF)'; drawingSub = 'Sede document, as holder'
        }
        headers = @('Province', 'Municipality', 'Polygon', 'Parcel', 'Cadastral reference', 'Type', 'Use', 'Built area (m²)', 'Plot area (m²)', 'Address', 'Locality', 'Place name', 'Postal code', 'Right (holder)', 'Land value (€)', 'Construction value (€)', 'Cadastral value (€)', 'PDF record', 'Status')
    }
}

function Get-Text {
    <#
    .SYNOPSIS
        Returns the text table of the language currently selected in the UI.
    #>
    $script:Texts[$script:State.Lang]
}

function Get-DefaultLanguage {
    <#
    .SYNOPSIS
        Picks the UI language from the Windows display language: es for Spanish, en for anything else.
    #>
    if ([Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -eq 'es') { 'es' } else { 'en' }
}
