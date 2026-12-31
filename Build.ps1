[CmdletBinding()]
param([string]$Archive, [switch]$PrepareOnly)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$expected = '4ed4b77d375f021fc04648c257fedfb41dc13c6bd5c4965d8ded31284c9c653c'
$url = 'https://github.com/keepassxreboot/keepassxc/releases/download/2.8.0/keepassxc-2.8.0-src.tar.xz'
if ($Archive) { $Archive = (Resolve-Path -LiteralPath $Archive).Path }
Push-Location $PSScriptRoot
try {
    if (!$Archive) {
        $Archive = Join-Path $PSScriptRoot 'out/keepassxc-2.8.0-src.tar.xz'
        if (!(Test-Path -LiteralPath $Archive)) {
            New-Item -ItemType Directory -Path out -Force | Out-Null
            Invoke-WebRequest -Uri $url -OutFile $Archive
        }
    }
    if ((Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash -ne $expected) {
        throw 'Source checksum mismatch'
    }
    $source = 'out/source'
    New-Item -ItemType Directory -Path $source -ErrorAction Stop | Out-Null
    tar.exe -xf $Archive -C $source --strip-components 1
    if ($LASTEXITCODE) { throw 'Source extraction failed' }
    git -c core.autocrlf=false apply --unidiff-zero --directory=out/source WonderNotes.patch
    if ($LASTEXITCODE) { throw 'Source patch failed' }
    Copy-Item -LiteralPath CMakePresets.json,NOTICE -Destination $source
    if (!$PrepareOnly) {
        Push-Location $source
        try {
            cmake --preset windows-x64
            if ($LASTEXITCODE) { throw 'Configuration failed' }
            cmake --build --preset windows-x64
            if ($LASTEXITCODE) { throw 'Compilation failed' }
            ctest --preset windows-x64
            if ($LASTEXITCODE) { throw 'Tests failed' }
            cmake --install out/windows-x64 --config Release --prefix ../WonderNotes
            if ($LASTEXITCODE) { throw 'Installation failed' }
            Copy-Item -LiteralPath NOTICE -Destination ../WonderNotes
        } finally { Pop-Location }
    }
} finally { Pop-Location }
