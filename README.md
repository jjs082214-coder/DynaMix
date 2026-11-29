# DynaMix

DynaMix is a free, retro-inspired block-building sandbox portal. This repository contains a working static portal and Supabase foundation, plus clearly marked Godot and Windows launcher scaffolding.

## Current baseline

- Static HTML/CSS/Vanilla JS portal with explicit `.html` links for htdocs hosting
- Supabase CDN authentication and demo-mode fallback
- RLS schema for profiles, currency, places, friends, messages, groups, forum, and play sessions
- Append-only DynaTix ledger and server-side 25 DynaTix daily stipend RPC
- Server heartbeat Edge Function and unique 1 DynaTix verified-daily-visit reward
- Short-lived `dynamix://` launch token Edge Function
- Godot 4 project shell
- PowerShell bootstrapper/update foundation
- Self-contained .NET bootstrapper and Inno Setup installer build
- Godot Windows export preset, release packaging, and GitHub Actions workflow
- Deployment and `.dmx` format documentation

**Not claimed as complete:** a compiled Godot game, Luau GDExtension, WebRTC multiplayer implementation, host migration, or signed/compiled Windows installer is not present.

## Quick start

1. Serve the repository root with any static server:
   ```powershell
   python -m http.server 8080
   ```
2. Open `http://localhost:8080/index.html`.
3. Configure `assets/js/config.js` with your Supabase project URL and public anon key.

Never place the Supabase service-role key or launch signing secret in `assets/js/config.js`.

## Supabase setup

1. Create a Supabase project.
2. Run `supabase/migrations/20261128000000_initial_schema.sql` in the SQL editor or Supabase CLI.
3. Deploy Edge Functions:
   ```sh
   supabase functions deploy launch-session
   supabase functions deploy play-heartbeat
   ```
4. Set Edge Function secrets:
   ```sh
   supabase secrets set LAUNCH_TOKEN_SECRET="$(openssl rand -hex 32)"
   ```
5. Enable email auth as needed. The browser uses only `SUPABASE_ANON_KEY`.

Currency is not writable by clients. The profile update grant excludes `dynatix_balance`, the ledger is write-restricted, and only server-side Functions call the reward RPC. Playtime must only be reported by a server heartbeat, not trusted directly from the browser or client.

## Static deployment

Prerequisites for a full local installer build: Godot 4.5.1 with matching export templates, .NET 8 SDK, and Inno Setup 6 or 7. The tools can be selected explicitly with `DYNAMIX_GODOT_PATH`, `DYNAMIX_DOTNET_PATH`, and `DYNAMIX_ISCC_PATH`.

Run:
```powershell
./scripts/build_release.ps1
```

This exports the Windows client and `.pck`, compiles the bootstrapper, packages `dmd.zip`, writes SHA-256 manifests, compiles the Inno installer when the compiler is available, and creates `htdocs/` and `dist/`. Upload the contents of `htdocs/` to `dynamix.gt.tc` with the same relative paths. Deploy `.html` and `assets/` without rewriting links.

## Native prerequisites

- Godot 4.3+ for a future export
- Windows 10/11 64-bit
- C/C++ toolchain and matching Godot GDExtension headers for Luau
- Inno Setup for installer compilation

The compiled bootstrapper fetches GitHub Releases `dmd.zip` and `version.json`, falls back to `dynamix.gt.tc/downloads`, then uses the package bundled by the installer if neither remote is available. It verifies SHA-256 before extraction to LocalAppData and launches `DynaMix.exe`. The installer is generated as `dist/DynaMix-Setup-0.1.0.exe`. The launcher and installer are unsigned; obtain and configure a publisher signing certificate before production distribution.

## Native URI

Protocol form:

```text
dynamix://place/<place-id>/play
dynamix://place/<place-id>/edit
```

The launch-session Edge Function issues a five-minute launch token. The native client must send the token and session ID securely, verify expiry locally, and ask Supabase for the matching server session before gameplay.
