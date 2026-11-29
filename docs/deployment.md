# DynaMix Deployment

## 1. Supabase

Run the migration and deploy both Edge Functions. Set `LAUNCH_TOKEN_SECRET` in Supabase; do not add it to the static site.

Configure `assets/js/config.js`:

```javascript
window.DYNAMIX_CONFIG = {
  supabaseUrl: "https://PROJECT.supabase.co",
  supabaseAnonKey: "PUBLIC_ANON_KEY",
  releasesUrl: "https://api.github.com/repos/jjs082214-coder/DynaMix/releases/latest",
  mirrorBaseUrl: "https://dynamix.gt.tc/downloads/",
  launchScheme: "dynamix://"
};
```

## 2. Static host

Install Godot 4.5.1 and its matching export templates, .NET 8 SDK, and Inno Setup 6/7. Set `DYNAMIX_GODOT_PATH`, `DYNAMIX_DOTNET_PATH`, and `DYNAMIX_ISCC_PATH` if the tools aren't on PATH. Run `scripts/build_release.ps1`; it writes the Windows client, `.pck`, `dmd.zip`, SHA-256 files, bootstrapper, and installer into `dist/`. Upload everything inside `htdocs/` to the web root. `dynamix.gt.tc` must serve `.html` files and HTTPS assets normally.

## 3. Releases

Tag `vMAJOR.MINOR.PATCH` to trigger `.github/workflows/release.yml`. The workflow installs build tools and packages the compiled Windows client, bootstrapper, and installer. Builds remain unsigned unless code signing is configured separately.

The release must contain:

- `dmd.zip`
- `version.json`
- Optional signed Inno Setup installer

`version.json` must contain `sha256` with `sha256:` or a 64-character hex digest matching `dmd.zip`.
