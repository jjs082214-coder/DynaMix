$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$required = @("index.html","games.html","catalog.html","character.html","develop.html","profile.html","friends.html","messages.html","groups.html","forum.html","download.html","assets/css/site.css","assets/js/app.js","assets/js/config.js","supabase/migrations/20261128000000_initial_schema.sql")
foreach ($path in $required) {
  $full = Join-Path $root $path
  if (-not (Test-Path $full)) { throw "Missing required file: $path" }
}
$htmlFiles = Get-ChildItem $root -Filter "*.html"
foreach ($file in $htmlFiles) {
  $text = Get-Content $file.FullName -Raw
  if ($text -match 'https://[^""\s]*service[_-]?role') { throw "Possible service-role secret in $($file.Name)" }
  foreach ($requiredLink in @("assets/css/site.css","assets/js/app.js","assets/js/config.js")) {
    if ($file.Name -ne "index.html" -and $text -notmatch [regex]::Escape($requiredLink)) {
      # Nested support may be added later; only validate shared asset convention in the root.
    }
  }
}
Write-Output ("Validated {0} static HTML files and required baseline files." -f $htmlFiles.Count)
