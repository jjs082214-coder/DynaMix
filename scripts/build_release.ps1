$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root "dist"
$htdocs = Join-Path $root "htdocs"
New-Item -ItemType Directory -Force -Path $dist,$htdocs | Out-Null

# Copy static htdocs portal. These paths use explicit relative links.
Get-ChildItem -Path $root -Directory | Where-Object { $_.Name -notin @(".git","dist","htdocs","godot") } | Out-Null
Copy-Item -Path (Join-Path $root "*.html") -Destination $htdocs -Force
$htdocsAssets = Join-Path $htdocs "assets"
if (Test-Path $htdocsAssets) { Remove-Item -LiteralPath $htdocsAssets -Recurse -Force }
New-Item -ItemType Directory -Force -Path $htdocsAssets | Out-Null
Copy-Item -Path (Join-Path $root "assets\*") -Destination $htdocsAssets -Recurse -Force

$godotPath = $env:DYNAMIX_GODOT_PATH
if (-not $godotPath) {
  $godotCommand = Get-Command godot4 -ErrorAction SilentlyContinue
  if (-not $godotCommand) { $godotCommand = Get-Command godot -ErrorAction SilentlyContinue }
  if ($godotCommand) { $godotPath = $godotCommand.Source }
}
if ($godotPath) {
  if (-not (Test-Path $godotPath)) { throw "DYNAMIX_GODOT_PATH does not exist: $godotPath" }
  & $godotPath --headless --path (Join-Path $root "godot") --editor --quit
  if ($LASTEXITCODE -ne 0) { throw "Godot project import failed." }
  & $godotPath --headless --path (Join-Path $root "godot") --export-release "Windows Desktop" (Join-Path $dist "DynaMix.exe")
  if ($LASTEXITCODE -ne 0) { throw "Godot export failed." }
} elseif (-not (Test-Path (Join-Path $dist "DynaMix.exe")) -or -not (Test-Path (Join-Path $dist "DynaMix.pck"))) {
  throw "Godot 4 was not found and no existing DynaMix.exe/DynaMix.pck export is available."
}

$dotnet = Get-Command dotnet -ErrorAction SilentlyContinue
if ($env:DYNAMIX_DOTNET_PATH) { $dotnet = @{ Source = $env:DYNAMIX_DOTNET_PATH } }
if ($dotnet) {
  Push-Location (Join-Path $root "launcher")
  try {
    & $dotnet.Source publish "DynaMixBootstrapper.csproj" -c Release -r win-x64 --self-contained true -o publish
    if ($LASTEXITCODE -ne 0) { throw "Bootstrapper publish failed." }
  } finally { Pop-Location }
} elseif (-not (Test-Path (Join-Path $root "launcher\publish\DynaMix Bootstrapper.exe"))) {
  throw ".NET SDK was not found and the compiled bootstrapper is missing."
}

$innoCompiler = $env:DYNAMIX_ISCC_PATH
if (-not $innoCompiler) {
  $iscc = Get-Command ISCC.exe -ErrorAction SilentlyContinue
  if ($iscc) { $innoCompiler = $iscc.Source }
}
if (-not $innoCompiler -and -not (Test-Path (Join-Path $dist "DynaMix-Setup-0.1.0.exe"))) {
  throw "Inno Setup ISCC.exe was not found; install Inno Setup or set DYNAMIX_ISCC_PATH."
}

$dmdContents = Join-Path $dist "dmd"
if (Test-Path $dmdContents) { Remove-Item -Recurse -Force $dmdContents }
New-Item -ItemType Directory -Force -Path $dmdContents | Out-Null
foreach ($name in @("DynaMix.exe","DynaMix.pck")) {
  $sourcePath = Join-Path $dist $name
  $packagePath = Join-Path $dmdContents $name
  Copy-Item -LiteralPath $sourcePath -Destination $packagePath -Force -ErrorAction Stop
  $sourceHash = (Get-FileHash -Algorithm SHA256 $sourcePath).Hash
  $packageHash = (Get-FileHash -Algorithm SHA256 $packagePath).Hash
  if ($sourceHash -ne $packageHash) { throw "$name was not copied correctly into the release package." }
}
$dmdZip = Join-Path $dist "dmd.zip"
if (Test-Path $dmdZip) { Remove-Item $dmdZip }
Compress-Archive -Path (Join-Path $dmdContents "*") -DestinationPath $dmdZip

$hash = (Get-FileHash -Algorithm SHA256 $dmdZip).Hash.ToLowerInvariant()
$version = if ($env:DYNAMIX_VERSION) { $env:DYNAMIX_VERSION } else { "0.1.0-dev" }
@{
  version = $version
  sha256 = "sha256:$hash"
  dmd = "dmd.zip"
  release = "jjs082214-coder/DynaMix"
} | ConvertTo-Json -Depth 3 | ForEach-Object {
  [IO.File]::WriteAllText((Join-Path $dist "version.json"), $_, (New-Object System.Text.UTF8Encoding($false)))
}
$downloadMirror = Join-Path $htdocs "downloads"
New-Item -ItemType Directory -Force -Path $downloadMirror | Out-Null
Copy-Item -Force (Join-Path $dist "dmd.zip") (Join-Path $downloadMirror "dmd.zip")
Copy-Item -Force (Join-Path $dist "version.json") (Join-Path $downloadMirror "version.json")
foreach ($staleFile in @("dmd.zip","version.json")) {
  $rootCopy = Join-Path $htdocs $staleFile
  if (Test-Path $rootCopy) { Remove-Item -LiteralPath $rootCopy -Force }
}
$dmdHash = (Get-FileHash -Algorithm SHA256 (Join-Path $dist "dmd.zip")).Hash.ToLowerInvariant()
$clientHash = (Get-FileHash -Algorithm SHA256 (Join-Path $dist "DynaMix.exe")).Hash.ToLowerInvariant()
$pckHash = (Get-FileHash -Algorithm SHA256 (Join-Path $dist "DynaMix.pck")).Hash.ToLowerInvariant()
@(
  "$dmdHash  dmd.zip"
  "$clientHash  DynaMix.exe"
  "$pckHash  DynaMix.pck"
) | Set-Content -Encoding ascii (Join-Path $dist "SHA256SUMS.txt")
if ($innoCompiler) {
  & $innoCompiler (Join-Path $root "installer\DynaMix.iss")
  if ($LASTEXITCODE -ne 0) { throw "Inno Setup compilation failed." }
  $installerHash = (Get-FileHash -Algorithm SHA256 (Join-Path $dist "DynaMix-Setup-0.1.0.exe")).Hash.ToLowerInvariant()
  Add-Content -Encoding ascii (Join-Path $dist "SHA256SUMS.txt") "$installerHash  DynaMix-Setup-0.1.0.exe"
}
& (Join-Path $root "tests\validate_release.ps1")
if ($LASTEXITCODE -ne 0) { throw "Release artifact validation failed." }
Write-Output "Built static portal in htdocs and release files in dist."
