# Release & Deployment Guide — Bahay ng Lagim: Bago Mag-Umaga

This guide walks through releasing free builds via **GitHub Releases** and deploying the **Landing Page + Playable iOS Web PWA + Dedicated Supabase Admin Dashboard**.

---

## 1. One-Time Dedicated Supabase Setup (`teadxdmsgidkgeowtyho`)
1. Open [Supabase SQL Editor](https://supabase.com/dashboard/project/teadxdmsgidkgeowtyho/sql/new) and run `supabase/migrations/001_initial_schema.sql`.
2. In **Authentication → Providers → Email**, disable public signups so only your admin account can log into the monitoring dashboard.
3. In **Authentication → Users**, click **Add User** to create your personal admin email & password.
4. In **Project Settings → API**, copy your **Project URL** (`https://teadxdmsgidkgeowtyho.supabase.co`) and **anon (publishable) key**.
5. Configure locally (both files are gitignored so keys never leak):
   - Game telemetry/leaderboard: copy `game/supabase_config.cfg.example` → `game/supabase_config.cfg` and paste `anon_key`.
   - Web dashboard: copy `web/.env.example` → `web/.env.local` and paste `VITE_SUPABASE_ANON_KEY`.

---

## 2. Local Cross-Platform Exports (Windows Laptop)
Once Godot 4.7.2 export templates are installed, export directly from PowerShell:

```powershell
# Windows Portable (.exe)
godot --headless --path C:\Users\Administrator\bahay-ng-lagim\game --export-release "Windows Desktop" "../builds/windows/BahayNgLagim.exe"

# Android (.apk) — uses your existing Java 17 + Android SDK
godot --headless --path C:\Users\Administrator\bahay-ng-lagim\game --export-debug "Android" "../builds/android/BahayNgLagim.apk"

# Web / iOS Safari PWA (embedded into Landing Page at /play/)
godot --headless --path C:\Users\Administrator\bahay-ng-lagim\game --export-release "Web" "../web/public/play/index.html"
```

---

## 3. Automated GitHub Releases (Windows + Android + Web/PWA + Optional iOS `.ipa`)
1. Commit and push your repository to `https://github.com/jdsalangsang05-dot/bahay-ng-lagim`:
   ```powershell
   cd C:\Users\Administrator\bahay-ng-lagim
   git add .
   git commit -m "feat: complete Bahay ng Lagim v0.1.0 cross-platform game & web dashboard"
   git push origin main
   ```
2. Trigger a full automated release by pushing a version tag:
   ```powershell
   git tag v0.1.0
   git push origin v0.1.0
   ```
   GitHub Actions (`release-builds.yml`) will automatically build **Windows `.zip`**, **Android `.apk`**, **Web/iOS PWA `.zip`**, AND an **unsigned iOS `.ipa`** (using free `macos-latest` runners) and publish them to your GitHub Releases page!

---

## 4. Landing Page & Admin Dashboard (Separate Vercel Repository)
The public download landing page, QR code card, playable Web/iOS PWA, and Supabase Admin Dashboard live in:
- `https://github.com/jdsalangsang05-dot/bahay-ng-lagim-website`

In Vercel Project Settings for `bahay-ng-lagim-website`, add Environment Variables:
- `VITE_SUPABASE_URL` = `https://teadxdmsgidkgeowtyho.supabase.co`
- `VITE_SUPABASE_ANON_KEY` = your dedicated project's public `anon` key
- `VITE_GITHUB_REPO` = `jdsalangsang05-dot/bahay-ng-lagim`
