# DynaMix Deployment

## 1. Supabase

Run the migration and deploy both Edge Functions. Set `LAUNCH_TOKEN_SECRET` in Supabase; do not add it to the static site.

Configure `assets/js/config.js`:

```javascript
window.DYNAMIX_CONFIG = {
  supabaseUrl: "https://PROJECT.supabase.co",
  supabaseAnonKey: "PUBLIC_ANON_KEY",
  releasesUrl: "https://api.github.com/repos/nuiautri/DynaMix/releases/latest",
  mirrorBaseUrl: "https://dynamix.gt.tc/downloads/",
  launchScheme: "dynamix://"
};
```

## 2. Static host

Run `scripts/build_release.ps1`, then upload everything inside `htdocs/` to the web root. `dynamix.gt.tc` must serve `.html` files and HTTPS assets normally.

## 3. Releases

Tag `vMAJOR.MINOR.PATCH` to trigger `.github/workflows/release.yml`. A maintainer must add a real Godot export preset and compiled bootstrapper/installer before publishing. The workflow currently packages the static portal and manifest; it does not claim a compiled game or installer exists.

The release must contain:

- `dmd.zip`
- `version.json`
- Optional signed Inno Setup installer

`version.json` must contain `sha256` with `sha256:` or a 64-character hex digest matching `dmd.zip`.
