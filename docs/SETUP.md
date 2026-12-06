# Setup Guide — Bahay ng Lagim: Bago Mag-Umaga

## 1. Local Tools (Installed in `C:\Tools`)
- **Godot 4.7.2 (Standard):** `C:\Tools\Godot\godot.cmd`
- **Blender 4.5.9 LTS:** `C:\Tools\Blender\blender-4.5.9-windows-x64\blender.exe`
- **Java 17 LTS + Android SDK:** Pre-installed (`ANDROID_HOME=C:\Users\Administrator\AppData\Local\Android\Sdk`)
- **FFmpeg & Node.js:** Pre-installed

To open the game project in Godot Editor:
```powershell
godot --editor --path C:\Users\Administrator\bahay-ng-lagim\game
```

## 2. Dedicated Supabase Setup (`teadxdmsgidkgeowtyho`)
> Keep this completely separate from any other project.

1. Open your Supabase SQL Editor:
   `https://supabase.com/dashboard/project/teadxdmsgidkgeowtyho/sql/new`
2. Paste and run `supabase/migrations/001_initial_schema.sql`.
3. In **Authentication → Providers → Email**, disable public signups and manually create your single Admin user under **Authentication → Users**.
4. In **Project Settings → API**, copy your **Project URL** and **anon (publishable) key**.
5. Copy `game/supabase_config.cfg.example` to `game/supabase_config.cfg` (gitignored) and paste your URL and `anon` key.
   - **Never** commit `game/supabase_config.cfg` or any `service_role` key to GitHub.
