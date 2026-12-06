# Bahay ng Lagim: Bago Mag-Umaga

A first-person stealth survival horror game inspired by *Granny* and **Philippine folklore**. Trapped inside a cursed Spanish-colonial ancestral house (*Bahay na Bato*), you have five nights to solve folklore puzzles, outsmart mythical creatures (*Aswang/Tiktik, Tiyanak, Manananggal, Kapre, Duwende*), and escape before dawn.

## Platforms
- **Windows** (`.exe` via GitHub Releases)
- **Android** (`.apk` via GitHub Releases)
- **iOS** (Playable Web/PWA via Safari + optional sideload `.ipa`)

## Repository Structure
- `game/` — Godot 4 project (Compatibility GLES3/WebGL2 renderer, GDScript)
- `tools/` — Blender Python scripts for 3D generation/optimization & FFmpeg audio pipeline
- `supabase/` — Dedicated PostgreSQL migrations & Row-Level Security policies (`teadxdmsgidkgeowtyho`)
- `docs/` — Game Design Document (GDD), setup guides, and release checklist
- `.github/workflows/release-builds.yml` — Automated Windows, Android, Web/PWA & iOS GitHub Releases

## Landing Page & Admin Dashboard
Hosted in its dedicated repository (deployed on Vercel):
- `https://github.com/jdsalangsang05-dot/bahay-ng-lagim-website`

## Development Tools (100% Free)
- **Godot 4.7.2 (Standard / GDScript)**
- **Blender 4.5 LTS**
- **Android SDK + Java 17 LTS**
- **FFmpeg**
- **Supabase (Free Tier)**
