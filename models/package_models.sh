#!/bin/sh
#
# Usage: ./models/package_models.sh <folder> [output.zip|output-directory]
# Packages the folder and its contents, excluding .package-version.
# The output may be an absolute path or a path relative to the current directory;
# its parent directory must exist. If omitted, the archive is written next to the folder.

set -eu
: "${1:?Usage: sh $0 <folder> [output.zip]}"
folder=${1%/}
output=${2:-$folder.zip}
case $output in /*) ;; *) output=$PWD/$output ;; esac

cd "$folder"
folder_name=$(basename "$folder")
case $folder_name in
    .|..) folder_name=$(basename "$(pwd -P)"); cd -P .. ;;
    *) cd .. ;;
esac
if [ -d "$output" ]; then
    output=${output%/}/$folder_name.zip
fi

rm -f "$output"
if command -v zip >/dev/null 2>&1; then
    zip -r "$output" "$folder_name" -x "$folder_name/.package-version"
else
    export PACKAGE_DIR=$(cygpath -aw "$folder_name")
    export PACKAGE_ZIP=$(cygpath -aw "$output")
    powershell.exe -NoProfile -Command '
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::CreateFromDirectory($env:PACKAGE_DIR, $env:PACKAGE_ZIP, [IO.Compression.CompressionLevel]::Optimal, $true)
        $archive = [IO.Compression.ZipFile]::Open($env:PACKAGE_ZIP, [IO.Compression.ZipArchiveMode]::Update)
        try {
            $entry = $archive.GetEntry((Split-Path -Leaf $env:PACKAGE_DIR) + "/.package-version")
            if ($entry) { $entry.Delete() }
        } finally {
            $archive.Dispose()
        }
    '
fi
