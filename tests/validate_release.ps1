$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root "dist"
$required = @("DynaMix.exe","DynaMix.pck","dmd.zip","version.json","SHA256SUMS.txt","DynaMix-Setup-0.1.0.exe")
foreach ($name in $required) {
  if (-not (Test-Path (Join-Path $dist $name))) { throw "Missing release artifact: $name" }
}

$manifest = Get-Content (Join-Path $dist "version.json") -Raw | ConvertFrom-Json
$expected = ([string]$manifest.sha256).Replace("sha256:","").Trim().ToLowerInvariant()
$actual = (Get-FileHash -Algorithm SHA256 (Join-Path $dist "dmd.zip")).Hash.ToLowerInvariant()
if ($expected -notmatch '^[0-9a-f]{64}$' -or $actual -ne $expected) {
  throw "Release manifest hash does not match dmd.zip."
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::OpenRead((Join-Path $dist "dmd.zip"))
try {
  foreach ($name in @("DynaMix.exe","DynaMix.pck")) {
    $entry = $archive.GetEntry($name)
    if (-not $entry -or $entry.Length -eq 0) { throw "dmd.zip is missing $name." }
    $entryStream = $entry.Open()
    try {
      $hash = [Security.Cryptography.SHA256]::Create()
      try { $packagedHash = [BitConverter]::ToString($hash.ComputeHash($entryStream)).Replace("-","").ToLowerInvariant() }
      finally { $hash.Dispose() }
    } finally { $entryStream.Dispose() }
    $sourceHash = (Get-FileHash -Algorithm SHA256 (Join-Path $dist $name)).Hash.ToLowerInvariant()
    if ($packagedHash -ne $sourceHash) { throw "$name differs between dist and dmd.zip." }
  }
} finally { $archive.Dispose() }

$installer = [IO.File]::ReadAllBytes((Join-Path $dist "DynaMix-Setup-0.1.0.exe"))
if ($installer.Length -lt 2 -or $installer[0] -ne 0x4D -or $installer[1] -ne 0x5A) {
  throw "Installer does not have a valid Windows executable header."
}
$installerHash = (Get-FileHash -Algorithm SHA256 (Join-Path $dist "DynaMix-Setup-0.1.0.exe")).Hash.ToLowerInvariant()
if ((Get-Content (Join-Path $dist "SHA256SUMS.txt") -Raw) -notmatch "$installerHash\s+DynaMix-Setup-0\.1\.0\.exe") {
  throw "SHA256SUMS.txt does not include the compiled installer."
}
Write-Output "Validated DynaMix.exe, DynaMix.pck, dmd.zip SHA-256, and compiled installer."
