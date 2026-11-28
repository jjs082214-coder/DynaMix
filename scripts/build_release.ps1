$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root "dist"
$htdocs = Join-Path $root "htdocs"
New-Item -ItemType Directory -Force -Path $dist,$htdocs | Out-Null

# Copy static htdocs portal. These paths use explicit relative links.
Get-ChildItem -Path $root -Directory | Where-Object { $_.Name -notin @(".git","dist","htdocs","godot") } | Out-Null
Copy-Item -Path (Join-Path $root "*.html") -Destination $htdocs -Force
Copy-Item -Recurse -Force (Join-Path $root "assets") (Join-Path $htdocs "assets")

$godot = Get-Command godot4 -ErrorAction SilentlyContinue
if (-not $godot) { $godot = Get-Command godot -ErrorAction SilentlyContinue }
if ($godot) {
  & $godot.Source --headless --path (Join-Path $root "godot") --export-release "Windows Desktop" (Join-Path $dist "DynaMix.exe")
  if ($LASTEXITCODE -ne 0) { throw "Godot export failed." }
} else {
  Write-Warning "Godot 4 was not found. dmd.zip will not contain a compiled client."
}

$dmdContents = Join-Path $dist "dmd"
New-Item -ItemType Directory -Force -Path $dmdContents | Out-Null
Copy-Item -Path (Join-Path $dist "DynaMix.exe") -Destination $dmdContents -ErrorAction SilentlyContinue
Copy-Item -Recurse -Force (Join-Path $root "godot") (Join-Path $dmdContents "core")
$dmdZip = Join-Path $dist "dmd.zip"
if (Test-Path $dmdZip) { Remove-Item $dmdZip }
Compress-Archive -Path (Join-Path $dmdContents "*") -DestinationPath $dmdZip

$hash = (Get-FileHash -Algorithm SHA256 $dmdZip).Hash.ToLowerInvariant()
$version = if ($env:DYNAMIX_VERSION) { $env:DYNAMIX_VERSION } else { "0.1.0-dev" }
@{
  version = $version
  sha256 = "sha256:$hash"
  dmd = "dmd.zip"
  release = "nuiautri/DynaMix"
} | ConvertTo-Json -Depth 3 | Set-Content -Encoding utf8 (Join-Path $dist "version.json")
Copy-Item -Force (Join-Path $dist "dmd.zip") (Join-Path $htdocs "dmd.zip")
Copy-Item -Force (Join-Path $dist "version.json") (Join-Path $htdocs "version.json")
Write-Output "Built static portal in htdocs and release files in dist."
