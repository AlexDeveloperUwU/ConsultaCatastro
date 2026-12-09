#!/usr/bin/env bash
# Builds dist/ConsultaCatastro-v<version>.zip and dist/release-notes.md from CHANGELOG.md.
# The version is the first "## [x.y.z]" entry of the changelog, so releasing = bumping it there.
# Prints version=<x.y.z> on stdout (GITHUB_OUTPUT friendly).
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(sed -nE 's/^## \[([0-9]+\.[0-9]+\.[0-9]+[^]]*)\].*/\1/p' CHANGELOG.md | head -n1)
[ -n "$version" ] || { echo "No version found in CHANGELOG.md" >&2; exit 1; }

rm -rf dist && mkdir -p dist/stage/ConsultaCatastro

# Release notes: the body of the top changelog section.
awk '/^## \[/{n++; next} n==1' CHANGELOG.md | sed -e '/./,$!d' > dist/release-notes.md
[ -s dist/release-notes.md ] || { echo "Changelog section for $version is empty" >&2; exit 1; }

# Payload: everything the user needs, nothing else (no assets, no CI files).
stage=dist/stage/ConsultaCatastro
cp ConsultaCatastro.bat ConsultaCatastro.ps1 README.md CHANGELOG.md "$stage/"
cp -r src "$stage/src"
sed -i 's/\r$//; s/$/\r/' "$stage/ConsultaCatastro.bat"   # .bat must be CRLF

# Scripts must start with a UTF-8 BOM for Windows PowerShell 5.1.
while IFS= read -r -d '' f; do
  [ "$(head -c3 "$f" | od -An -tx1 | tr -d " \n")" = "efbbbf" ] || { echo "Missing UTF-8 BOM: ${f#"$stage"/}" >&2; exit 1; }
done < <(find "$stage" -name '*.ps1' -print0)

(cd dist/stage && zip -qr "../ConsultaCatastro-v${version}.zip" ConsultaCatastro)
echo "version=$version"
