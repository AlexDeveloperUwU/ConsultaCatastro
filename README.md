# ConsultaCatastro

<a href="https://github.com/AlexDeveloperUwU#ai-usage"><img src="https://raw.githubusercontent.com/AlexDeveloperUwU/alexdeveloperuwu/main/assets/ai/generated.svg" alt="AI usage: Generated" width="360"/></a>

This project was fully generated with AI: I gave the orders and prompts, and I reviewed the result. / Este proyecto está generado íntegramente con IA: yo di las órdenes e indicaciones y revisé el resultado.

![Demo of ConsultaCatastro](assets/demo.gif)

[Full video (MP4)](assets/demo.mp4)

[English](#english) | [Español](#espanol)

<a id="english"></a>
## English

Tiny Windows tool to bulk-download Spanish cadastral records. For each property it saves the PDF record ("Consulta Descriptiva y Gráfica") and creates an Excel summary.

**Requirements:** Windows with PowerShell 5.1 (included in Windows 10/11). Nothing to install. Excel is not needed to create the summary.

### Download
The app is several files that work together, so do not copy them one by one. Get the whole project in one of these ways:
- **Recommended:** download `ConsultaCatastro-v<version>.zip` from the [latest release](https://github.com/AlexDeveloperUwU/ConsultaCatastro/releases/latest).
- Or click **Code > Download ZIP** on the repository page.

Then extract the zip completely (right-click > *Extract all*) into a normal folder; do not run it from inside the zip. Keep everything together, as extracted.

### Step-by-step tutorial
1. Open the [latest release](https://github.com/AlexDeveloperUwU/ConsultaCatastro/releases/latest), expand **Assets** at the bottom and click `ConsultaCatastro-v<version>.zip` (not "Source code"). Your browser downloads it.

   ![Release assets with the zip to download](assets/tutorial/1-download.png)
2. Open your Downloads folder, right-click the zip, choose **Extract all...** and then **Extract**. Open the extracted `ConsultaCatastro` folder, which holds `ConsultaCatastro.bat`, `ConsultaCatastro.ps1` and `src`. You can move it anywhere (e.g. `Documents`), but keep everything in it together.
3. Double-click `ConsultaCatastro.bat`. A console may flash for a moment; then the window opens. If Windows SmartScreen says "Windows protected your PC", click **More info > Run anyway**.

   ![The app window right after opening it](assets/tutorial/3-app.png)

### Use
1. Double-click `ConsultaCatastro.bat`.
2. Pick the language (top right). It follows your Windows language by default.
3. Add properties:
   - **By parcel** tab: province, municipality, polygon, parcel, then **Add**.
   - **By cadastral reference** tab: the 20-character code, then **Add**.
   - **My properties (ID)** tab: your own properties, see below.
4. Remove a mistake with **Remove selected**. Choose the destination folder if you want (default: Documents).
5. Click **Download records**. When it finishes you can open the results folder.

#### My properties (ID)
For the properties you own, the Sede Electrónica gives more than the public data. Enter your ID (DNI/NIE), the support number of your ID card, and one cadastral reference you own, then click **Find my properties**. All your properties are added to the list; nothing is downloaded yet. **Download records** then fetches everything into the same results folder. This only works for your own properties, with your own credentials. The support number is never saved or logged, and the Sede session lives only in memory until you close the app or search again.

### Output
One folder per query, `Catastro_<date>_<time>`, holds everything about it:
```
Catastro_<date>_<time>/
  Catastro.html          index of all properties, with search, filters and links
  Catastro.pdf           all the documents in one PDF, in list order (see below)
  Summary.xlsx           main data and status of each row (Resumen.xlsx in Spanish)
  Log.txt                what happened during the run, without secrets (Registro.txt in Spanish)
  Holder/                only when you searched "My properties (ID)"
    Property list - <ID>.xlsx                 the official Excel from the Sede
    Certificate of all properties - <ID>.pdf  certificate of all your properties
  Properties/
    <cadastral reference>/      one per property
      <reference> - Descriptive and graphic query.pdf   PDF record
      <reference> - Parcel drawing.png                  parcel drawing
      <reference> - Summary.html                        page with all its data
      <reference> - Cadastral map.url, <reference> - Cadastral data.url
      <reference> - Parcel drawing.pdf                  holder properties only
      <reference> - Descriptive and graphic certificate.pdf   holder properties only
```
`Catastro.pdf` always uses the most complete document obtained for each case. Logged in as holder, it starts with the certificate of all your properties, followed by each property's descriptive and graphic certificate (or its PDF record, if the certificate could not be downloaded, or if the property is not yours). Without a login it holds the PDF record of each property. If merging fails, the rest of the results are unaffected and the reason is in the log.

Every file name starts with what it is about (the reference or the ID), so a file is still identifiable when you move it out of its folder. The names follow the app language: in Spanish they are `Propiedades`, `Titular`, `<referencia> - Consulta descriptiva y gráfica.pdf`, `<referencia> - Croquis de la parcela.png`, and so on.
For your own properties the summary and the property pages also show your right of ownership and the land, construction and cadastral values. Each certificate requested is registered in the Sede with its own registry number, as when you click the button in your browser.

The HTML pages load Tailwind CSS and Alpine.js from a CDN, so they need an internet connection to look right.

### Files
Keep `ConsultaCatastro.bat`, `ConsultaCatastro.ps1` and the `src` folder together; the script loads its code and page templates from `src`.

Code layout, one file per layer, loaded in this order:
- `Config`, `Log`, `Localization`: settings and state, the debug log and progress steps, and the English and Spanish texts.
- `Domain`, `SedeListing`: pure rules and parsing (validation, file names, Sede forms and pages, the holder Excel). No network or files.
- `CatastroGateway`, `SedeGateway`: everything that talks to the Catastro. The first one serves public data, the second the holder login and documents.
- `Xlsx`, `Pdf` (with `PdfMerger.cs`), `Files`, `Html`: output, such as the spreadsheet, the merged PDF, files and the report pages.
- `DownloadService`: builds one results folder from the list. It knows nothing about the window.
- `UiLayout`, `UiRows`, `UiHolder`, `UiTestMode`, `UiBehavior`, `UiEvents`: the window. Lower layers report progress through `Write-Step`; the window registers where it is shown.

### Notes
- Only the Catastro services (`ovc.catastro.meh.es`, `www1.sedecatastro.gob.es` and, for "My properties", `www.sedecatastro.gob.es`) are contacted. Nothing else is sent anywhere and no data is stored outside the results folder.
- Requests are sequential, with retries and a short pause. If the service blocks you, the row shows an error; wait and try again.
- The Sede sometimes answers "no cartography available" instead of a PDF record, even for parcels that have it. The app confirms that page and retries; a record obtained that way may lack the map.
- A debug log is kept in `ConsultaCatastro.log` next to the script (never with credentials) and a copy for each query goes into its results folder.
- Developer shortcut: with `test-properties.local.txt` next to the script (git-ignored), Ctrl+T loads its parcels; on the "My properties" tab it runs the whole holder search and download from a `holder;ID;support;reference` line.
- If a municipality is not found it is reported as an error and never changed automatically. Check the name (accents are tried both ways).
- If Windows SmartScreen warns about the `.bat`, choose *More info > Run anyway*.
- Data comes from the public Catastro services and has no legal value; use the official certificate for that.

<a id="espanol"></a>
## Español

Pequeña herramienta para Windows que descarga fichas catastrales en bloque. Por cada propiedad guarda el PDF de la ficha ("Consulta Descriptiva y Gráfica") y crea un resumen en Excel.

**Requisitos:** Windows con PowerShell 5.1 (incluido en Windows 10/11). No hay que instalar nada. No hace falta Excel para crear el resumen.

### Descarga
La aplicación son varios archivos que funcionan juntos, así que no los copies uno a uno. Consigue el proyecto completo de una de estas formas:
- **Recomendado:** descarga `ConsultaCatastro-v<versión>.zip` desde la [última versión publicada](https://github.com/AlexDeveloperUwU/ConsultaCatastro/releases/latest).
- O pulsa **Code > Download ZIP** en la página del repositorio.

Después extrae el zip por completo (clic derecho > *Extraer todo*) en una carpeta normal; no lo ejecutes desde dentro del zip. Mantén todo junto, tal como se extrae.

### Tutorial paso a paso
1. Abre la [última versión publicada](https://github.com/AlexDeveloperUwU/ConsultaCatastro/releases/latest), despliega **Assets** al final de la página y pulsa `ConsultaCatastro-v<versión>.zip` (no "Source code"). El navegador lo descarga.

   ![Archivos de la versión con el zip a descargar](assets/tutorial/1-download.png)
2. Abre la carpeta Descargas, haz clic derecho en el zip, elige **Extraer todo...** y luego **Extraer**. Abre la carpeta `ConsultaCatastro` extraída, que contiene `ConsultaCatastro.bat`, `ConsultaCatastro.ps1` y `src`. Puedes moverla donde quieras (p. ej. `Documentos`), pero mantén todo junto.
3. Haz doble clic en `ConsultaCatastro.bat`. Puede aparecer una consola un instante; después se abre la ventana. Si Windows SmartScreen dice "Windows protegió su PC", pulsa **Más información > Ejecutar de todas formas**.

   ![La aplicación nada más abrirla](assets/tutorial/3-app.png)

### Uso
1. Haz doble clic en `ConsultaCatastro.bat`.
2. Elige el idioma (arriba a la derecha). Por defecto sigue el idioma de Windows.
3. Añade propiedades:
   - Pestaña **Por parcela**: provincia, municipio, polígono, parcela y **Añadir**.
   - Pestaña **Por referencia catastral**: el código de 20 caracteres y **Añadir**.
   - Pestaña **Mis propiedades (DNI)**: tus propias propiedades, ver abajo.
4. Si te equivocas, usa **Quitar seleccionada**. Puedes cambiar la carpeta de destino (por defecto: Documentos).
5. Pulsa **Descargar fichas**. Al terminar podrás abrir la carpeta con los resultados.

#### Mis propiedades (DNI)
Para las propiedades de las que eres titular, la Sede Electrónica ofrece más que los datos públicos. Escribe tu DNI/NIE, el número de soporte de tu DNI y una referencia catastral de la que seas titular, y pulsa **Buscar mis propiedades**. Todas tus propiedades se añaden a la lista; todavía no se descarga nada. **Descargar fichas** baja entonces todo a la misma carpeta de resultados. Solo funciona con tus propias propiedades y tus propias credenciales. El número de soporte no se guarda ni se registra, y la sesión con la Sede solo vive en memoria hasta que cierres la aplicación o repitas la búsqueda.

### Resultado
Una carpeta por consulta, `Catastro_<fecha>_<hora>`, con todo lo relativo a ella:
```
Catastro_<fecha>_<hora>/
  Catastro.html          índice de todas las propiedades, con búsqueda, filtros y enlaces
  Catastro.pdf           todos los documentos en un solo PDF, en el orden de la lista (ver abajo)
  Resumen.xlsx           datos principales y estado de cada fila (Summary.xlsx en inglés)
  Registro.txt           qué ocurrió durante la descarga, sin secretos (Log.txt en inglés)
  Titular/               solo si buscaste en "Mis propiedades (DNI)"
    Listado de inmuebles - <DNI>.xlsx                   el Excel oficial de la Sede
    Certificado de todos los inmuebles - <DNI>.pdf      certificado de todas tus propiedades
  Propiedades/
    <referencia catastral>/     una por propiedad
      <referencia> - Consulta descriptiva y gráfica.pdf ficha en PDF
      <referencia> - Croquis de la parcela.png          dibujo de la parcela
      <referencia> - Resumen.html                       página con todos sus datos
      <referencia> - Mapa catastral.url, <referencia> - Datos catastrales.url
      <referencia> - Croquis de la parcela.pdf          solo propiedades del titular
      <referencia> - Certificado descriptivo y gráfico.pdf   solo propiedades del titular
```
`Catastro.pdf` usa siempre el documento más completo obtenido en cada caso. Con tu sesión de titular, empieza por el certificado de todas tus propiedades y sigue con el certificado descriptivo y gráfico de cada una (o con su ficha en PDF, si el certificado no se pudo descargar o si la propiedad no es tuya). Sin sesión contiene la ficha en PDF de cada propiedad. Si la unión falla, el resto de resultados no se ve afectado y el motivo queda en el registro.

Todos los nombres de archivo empiezan por aquello de lo que tratan (la referencia o el DNI), así que un archivo sigue siendo identificable fuera de su carpeta. Los nombres siguen el idioma de la aplicación: en inglés son `Properties`, `Holder`, `<reference> - Descriptive and graphic query.pdf`, `<reference> - Parcel drawing.png`, etc.
En tus propiedades, el resumen y las páginas de cada una muestran también tu derecho de propiedad y los valores del suelo, de la construcción y catastral. Cada certificado solicitado queda registrado en la Sede con su propio número de registro, igual que al pulsar el botón en tu navegador.

Las páginas HTML cargan Tailwind CSS y Alpine.js desde un CDN, así que necesitan internet para verse bien.

### Archivos
Mantén juntos `ConsultaCatastro.bat`, `ConsultaCatastro.ps1` y la carpeta `src`; el script carga de ahí su código y las plantillas de las páginas.

Organización del código, un archivo por capa, cargados en este orden:
- `Config`, `Log`, `Localization`: ajustes y estado, el registro de depuración y los pasos de progreso, y los textos en inglés y español.
- `Domain`, `SedeListing`: reglas puras y análisis (validación, nombres de archivo, formularios y páginas de la Sede, el Excel del titular). Sin red ni archivos.
- `CatastroGateway`, `SedeGateway`: todo lo que habla con el Catastro. El primero sirve datos públicos; el segundo, el acceso y los documentos del titular.
- `Xlsx`, `Pdf` (con `PdfMerger.cs`), `Files`, `Html`: la salida, como la hoja de cálculo, el PDF unido, los archivos y las páginas del informe.
- `DownloadService`: construye una carpeta de resultados a partir de la lista. No sabe nada de la ventana.
- `UiLayout`, `UiRows`, `UiHolder`, `UiTestMode`, `UiBehavior`, `UiEvents`: la ventana. Las capas inferiores informan del progreso con `Write-Step`; la ventana registra dónde se muestra.

### Notas
- Solo se contacta con los servicios del Catastro (`ovc.catastro.meh.es`, `www1.sedecatastro.gob.es` y, en "Mis propiedades", `www.sedecatastro.gob.es`). No se envía nada a otro sitio ni se guardan datos fuera de la carpeta de resultados.
- Las consultas son secuenciales, con reintentos y una pausa corta. Si el servicio te bloquea, la fila mostrará un error; espera y vuelve a intentarlo.
- La Sede a veces responde "no existe cartografía disponible" en lugar del PDF de la ficha, incluso en parcelas que la tienen. La aplicación confirma esa página y reintenta; una ficha obtenida así puede no llevar el mapa.
- Se guarda un registro de depuración en `ConsultaCatastro.log`, junto al script (nunca con credenciales), y una copia de cada consulta va a su carpeta de resultados.
- Atajo para desarrollo: con `test-properties.local.txt` junto al script (ignorado por git), Ctrl+T carga sus parcelas; en la pestaña "Mis propiedades" ejecuta toda la búsqueda y descarga a partir de una línea `holder;DNI;soporte;referencia`.
- Si un municipio no se encuentra, se indica como error y nunca se cambia automáticamente. Revisa el nombre (se prueba con y sin acentos).
- Si Windows SmartScreen avisa sobre el `.bat`, elige *Más información > Ejecutar de todas formas*.
- Los datos proceden de los servicios públicos del Catastro y no tienen valor legal; para eso usa el certificado oficial.
