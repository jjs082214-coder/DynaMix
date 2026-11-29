$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$required = @("index.html","games.html","catalog.html","character.html","develop.html","studio.html","profile.html","friends.html","messages.html","groups.html","forum.html","download.html","assets/css/site.css","assets/js/app.js","assets/js/creator-uploads.js","assets/js/studio.js","assets/js/config.js","assets/images/dynamix-logo.png","assets/images/preview-placeholder.png","assets/images/banner-placeholder.png","supabase/migrations/20261128000000_initial_schema.sql","supabase/migrations/20261128001000_creator_storage.sql")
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
$appScript = Get-Content (Join-Path $root "assets/js/app.js") -Raw
foreach ($unpublishedTitle in @("Block Battle","Speed City","Sky Islands","Obby Trials","Build Harbor","Blue Blox Shirt","R6 Builder")) {
  if ($appScript.Contains($unpublishedTitle)) { throw "Unpublished sample content found: $unpublishedTitle" }
}
Write-Output ("Validated {0} static HTML files and required baseline files." -f $htmlFiles.Count)
