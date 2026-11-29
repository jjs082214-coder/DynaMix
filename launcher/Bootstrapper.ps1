param(
  [string]$LaunchUri = "",
  [switch]$CheckOnly
)

$ErrorActionPreference = "Stop"
$releasesUrl = "https://api.github.com/repos/jjs082214-coder/DynaMix/releases/latest"
$mirrorUrl = "https://dynamix.gt.tc/downloads"
$cache = Join-Path $env:LOCALAPPDATA "DynaMix"
$temp = Join-Path $env:TEMP ("DynaMix-" + [guid]::NewGuid())
New-Item -ItemType Directory -Force -Path $cache,$temp | Out-Null

function Get-LatestVersion {
  try {
    $release = Invoke-RestMethod -Uri $releasesUrl -Headers @{ "User-Agent" = "DynaMix-Bootstrapper" }
    $dmd = $release.assets | Where-Object { $_.name -eq "dmd.zip" } | Select-Object -First 1
    $version = $release.assets | Where-Object { $_.name -eq "version.json" } | Select-Object -First 1
    return @{ dmd=$dmd.browser_download_url; version=$version.browser_download_url }
  } catch {
    return @{ dmd="$mirrorUrl/dmd.zip"; version="$mirrorUrl/version.json" }
  }
}

$sources = Get-LatestVersion
$versionPath = Join-Path $temp "version.json"
$dmdPath = Join-Path $temp "dmd.zip"
Invoke-WebRequest -Uri $sources.version -OutFile $versionPath
$manifest = Get-Content $versionPath -Raw | ConvertFrom-Json
Invoke-WebRequest -Uri $sources.dmd -OutFile $dmdPath

$actualHash = (Get-FileHash -Algorithm SHA256 $dmdPath).Hash.ToLowerInvariant()
$expectedHash = ([string]$manifest.sha256).Replace("sha256:","").Trim().ToLowerInvariant()
if ($expectedHash -and $actualHash -ne $expectedHash) {
  throw "SHA-256 mismatch. Refusing to extract untrusted dmd.zip."
}
if ($CheckOnly) { Write-Output $manifest.version; exit 0 }

$extract = Join-Path $cache ("v-" + $manifest.version)
if (Test-Path $extract) { Remove-Item -Recurse -Force $extract }
New-Item -ItemType Directory -Force -Path $extract | Out-Null
Expand-Archive -Path $dmdPath -DestinationPath $extract -Force

$exe = Get-ChildItem $extract -Filter "DynaMix.exe" -Recurse | Select-Object -First 1
if (-not $exe) { throw "DynaMix.exe was not found in dmd.zip." }
if ($LaunchUri) { Start-Process -FilePath $exe.FullName -ArgumentList @("--","--dynamix-url",$LaunchUri) }
else { Start-Process -FilePath $exe.FullName }

Remove-Item -Recurse -Force $temp
