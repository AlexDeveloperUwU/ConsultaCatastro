# Changelog

All notable changes to this project are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.2.1] - 2026-12-08

### Added

- README: step-by-step tutorial, in English and Spanish, on how to download, extract and run the app, with screenshots.

## [1.2.0] - 2026-11-29

### Added

- "My properties (ID)" tab: log in to the Sede Electrónica with your ID, ID-card support number and one owned reference, and add all your properties to the list. The session stays in memory and the support number is never stored or logged.
- When a holder is logged in, the download also saves, inside the same results folder, the official Sede Excel and the certificate of all properties (`Holder` folder), and for each property its parcel drawing PDF and its descriptive and graphic certificate.
- The summary spreadsheet and the property pages show the right of ownership and the land, construction and cadastral values of the holder's properties; the pages link the two new PDFs.
- `Catastro.pdf` in the results folder: every document merged in list order, always using the most complete one for each case. Logged in as holder: the certificate of all properties first, then each property's certificate (its PDF record when the certificate is missing or the property is not the holder's). Not logged in: each property's PDF record. The merger is built into the app (`src/PdfMerger.cs`, compiled on first use), so nothing needs installing.
- A debug log (`ConsultaCatastro.log`) with one line per step and request, without credentials; a copy of each query goes into its results folder as `Registro.txt` / `Log.txt`.
- The status line shows the current step during the holder search and download.
- Developer shortcut: Ctrl+T on the "My properties" tab fills the tab from a `holder;ID;support;reference` line of `test-properties.local.txt` and runs the search and download.

### Changed

- Every property folder now lives inside a `Properties` folder (`Propiedades` in Spanish), next to `Holder` (`Titular`), so the results folder stays tidy in every mode.
- Every file name now says what it is and which property or holder it belongs to, for example `<reference> - Descriptive and graphic query.pdf` and `Property list - <ID>.xlsx`, so files stay identifiable outside their folder.
- The summary spreadsheet has four more columns (right, land value, construction value, cadastral value), empty for properties that are not the holder's.
- Ctrl+T loads the local parcel list only outside the "My properties" tab.
- The README explains how to download the app: the release zip or *Code > Download ZIP*, extracted completely.
- Releases now ship a ready-made `ConsultaCatastro-v<version>.zip` with the app, the README and the changelog.
- Every script now starts with a UTF-8 BOM, so accents are read correctly by Windows PowerShell 5.1, and `.bat` files are stored with Windows line endings in the zip.

### Removed

- The "not a cadastral certification" notice at the bottom of the property pages.

### Fixed

- PDF records were sometimes missing ("Sin PDF") because the Sede answered "no cartography available" intermittently. The app now confirms that page and retries.
- The parcel drawing image is retried the same way.

## [1.1.2] - 2026-11-14

### Added

- A short demo of the app (GIF and MP4) in the README.

## [1.1.1] - 2026-11-14

### Changed

- The README discloses that the project was fully generated with AI, with the same "Generated" label as the author's profile.

## [1.1.0] - 2026-11-14

### Added

- Property pages show coordinates with a Google Maps link, the crops of rural parcels, the constructions of urban properties, locality, place name, postal code and year built.
- The summary spreadsheet gains locality, place name and postal code columns.
- Plain-language messages for the Catastro error codes.
- Input limits: polygon up to 3 digits, parcel up to 5.
- HTML pages preload their scripts, fonts and neighbouring pages.

### Changed

- The index page no longer shows the three counter tiles.

## [1.0.0] - 2026-11-14

### Added

- Windows form to bulk-download Spanish cadastral records, opened with a double-click on `ConsultaCatastro.bat`.
- Search by province, municipality, polygon and parcel, with province and municipality lists loaded from the Catastro.
- Search by 20-character cadastral reference.
- One folder per property, named after its cadastral reference, with the PDF record and shortcuts to the map and the data page.
- Excel summary (`.xlsx`) written without Excel installed.
- HTML report: `Catastro.html` at the root indexes every property (search, filters, links to the data page and the map), and each property folder has its own `Consulta.html` with the data, parcel drawing and links. Built with Alpine.js and Tailwind CSS from CDN.
- Parcel drawing (`Croquis.png`) saved in each property folder.
- Spanish and English interface, following the Windows language by default.
- Immediate lookup when a property is added, with invalid ones highlighted in red.
- Edit, remove and Delete-key support, double-click or Ctrl+C to copy a cell, and Enter to add a complete form.
- Duplicate detection, folder checks, retries with pauses, and per-property error handling.
