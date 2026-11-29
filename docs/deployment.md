# DynaMix Deployment

## 1. Supabase

Run both SQL migrations in `supabase/migrations/` in filename order and deploy both Edge Functions. Set `LAUNCH_TOKEN_SECRET` in Supabase; do not add it to the static site.

The Develop page stores place maps in the private `dmx-places` bucket and clothing/UGC files in the private `creator-assets` bucket. Storage paths begin with the authenticated user's UUID; RLS prevents users from reading or writing another user's files. Uploads remain private and are not listed or playable until a publishing/review flow exists. Do not copy creator uploads into the public website's `htdocs` directory.

Configure `assets/js/config.js` with the Supabase project URL and public anon key (never the service-role key):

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

Install Godot 4.5.1 and its matching export templates, .NET 8 SDK, and Inno Setup 6/7. Set `DYNAMIX_GODOT_PATH`, `DYNAMIX_DOTNET_PATH`, and `DYNAMIX_ISCC_PATH` if the tools aren't on PATH. Run `scripts/build_release.ps1`; it writes the Windows client, `.pck`, `dmd.zip`, SHA-256 files, bootstrapper, and installer into `dist/`. Upload the contents of `htdocs/` to the website's document root (so `index.html` is at the root). The generated `htdocs/downloads/` folder contains the updater mirror's `dmd.zip` and `version.json`; preserve that folder path when uploading.

## 3. Releases

Tag `vMAJOR.MINOR.PATCH` to trigger `.github/workflows/release.yml`. The workflow installs build tools and packages the compiled Windows client, bootstrapper, and installer. Builds remain unsigned unless code signing is configured separately.

The release must contain:

- `dmd.zip`
- `version.json`
- Optional signed Inno Setup installer

`version.json` must contain `sha256` with `sha256:` or a 64-character hex digest matching `dmd.zip`.
