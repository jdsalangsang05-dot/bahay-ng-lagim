-- =============================================================================
-- Bahay ng Lagim: Bago Mag-Umaga
-- Dedicated Supabase Project: teadxdmsgidkgeowtyho
-- Migration 001: Initial Telemetry, Leaderboard, Bug Reports & Download Schema
-- =============================================================================

-- 1. Game Runs (Telemetry for Admin Monitoring Dashboard & AI Balancing)
create table if not exists public.game_runs (
    id uuid primary key default gen_random_uuid(),
    platform text not null check (platform in ('windows', 'android', 'ios', 'web', 'web_ios', 'linux', 'macos')),
    difficulty text not null check (difficulty in ('easy', 'normal', 'hard', 'nightmare')),
    active_creatures text[] not null default '{}',
    outcome text not null check (outcome in ('escaped', 'died', 'abandoned')),
    escape_route text null check (escape_route is null or escape_route in ('tarangkahan', 'vehicle', 'orasyon')),
    killed_by_creature text null check (killed_by_creature is null or killed_by_creature in ('aswang', 'manananggal', 'tiyanak', 'kapre')),
    nights_survived smallint not null check (nights_survived between 1 and 5),
    duration_seconds integer not null check (duration_seconds > 0 and duration_seconds < 86400),
    app_version text not null default '0.1.0-alpha',
    created_at timestamptz not null default now()
);

create index if not exists idx_game_runs_created_at on public.game_runs (created_at desc);
create index if not exists idx_game_runs_difficulty_outcome on public.game_runs (difficulty, outcome);
create index if not exists idx_game_runs_killer on public.game_runs (killed_by_creature) where killed_by_creature is not null;

-- 2. Global Leaderboard (Fastest Escapes)
create table if not exists public.leaderboard_entries (
    id uuid primary key default gen_random_uuid(),
    player_name text not null check (char_length(trim(player_name)) between 1 and 24),
    difficulty text not null check (difficulty in ('easy', 'normal', 'hard', 'nightmare')),
    escape_route text not null check (escape_route in ('tarangkahan', 'vehicle', 'orasyon')),
    duration_seconds integer not null check (duration_seconds >= 30 and duration_seconds < 86400),
    platform text not null check (platform in ('windows', 'android', 'ios', 'web', 'web_ios', 'linux', 'macos')),
    created_at timestamptz not null default now()
);

create index if not exists idx_leaderboard_rank on public.leaderboard_entries (difficulty, duration_seconds asc);

-- 3. In-Game Bug Reports & Player Feedback
create table if not exists public.bug_reports (
    id uuid primary key default gen_random_uuid(),
    platform text not null,
    difficulty text not null default 'normal',
    message text not null check (char_length(trim(message)) between 3 and 1000),
    app_version text not null default '0.1.0-alpha',
    status text not null default 'open' check (status in ('open', 'in_progress', 'resolved', 'dismissed')),
    created_at timestamptz not null default now()
);

create index if not exists idx_bug_reports_status on public.bug_reports (status, created_at desc);

-- 4. Landing Page Download Click Events
create table if not exists public.download_events (
    id uuid primary key default gen_random_uuid(),
    platform text not null check (platform in ('windows', 'android', 'ios_web', 'ios_ipa')),
    release_tag text not null,
    created_at timestamptz not null default now()
);

create index if not exists idx_download_events_platform on public.download_events (platform, created_at desc);

-- =============================================================================
-- Row-Level Security (RLS)
-- Note: Disable public signups in Supabase Auth -> Providers -> Email
-- so only your admin user(s) can authenticate into the monitoring dashboard.
-- =============================================================================

alter table public.game_runs enable row level security;
alter table public.leaderboard_entries enable row level security;
alter table public.bug_reports enable row level security;
alter table public.download_events enable row level security;

-- game_runs: public game client can INSERT; only authenticated admin can SELECT
drop policy if exists "game_runs_insert_anon" on public.game_runs;
create policy "game_runs_insert_anon"
    on public.game_runs for insert
    to anon, authenticated
    with check (true);

drop policy if exists "game_runs_select_admin" on public.game_runs;
create policy "game_runs_select_admin"
    on public.game_runs for select
    to authenticated
    using (true);

-- leaderboard_entries: public INSERT + public SELECT
drop policy if exists "leaderboard_insert_public" on public.leaderboard_entries;
create policy "leaderboard_insert_public"
    on public.leaderboard_entries for insert
    to anon, authenticated
    with check (true);

drop policy if exists "leaderboard_select_public" on public.leaderboard_entries;
create policy "leaderboard_select_public"
    on public.leaderboard_entries for select
    to anon, authenticated
    using (true);

-- bug_reports: public INSERT; authenticated admin SELECT & UPDATE
drop policy if exists "bug_reports_insert_public" on public.bug_reports;
create policy "bug_reports_insert_public"
    on public.bug_reports for insert
    to anon, authenticated
    with check (true);

drop policy if exists "bug_reports_select_admin" on public.bug_reports;
create policy "bug_reports_select_admin"
    on public.bug_reports for select
    to authenticated
    using (true);

drop policy if exists "bug_reports_update_admin" on public.bug_reports;
create policy "bug_reports_update_admin"
    on public.bug_reports for update
    to authenticated
    using (true)
    with check (true);

-- download_events: public INSERT; authenticated admin SELECT
drop policy if exists "download_events_insert_public" on public.download_events;
create policy "download_events_insert_public"
    on public.download_events for insert
    to anon, authenticated
    with check (true);

drop policy if exists "download_events_select_admin" on public.download_events;
create policy "download_events_select_admin"
    on public.download_events for select
    to authenticated
    using (true);

-- =============================================================================
-- Admin Dashboard Helper Views (security_invoker respects RLS)
-- =============================================================================

create or replace view public.v_difficulty_stats
with (security_invoker = true) as
select
    difficulty,
    count(*) as total_runs,
    count(*) filter (where outcome = 'escaped') as escapes,
    count(*) filter (where outcome = 'died') as deaths,
    round(
        100.0 * count(*) filter (where outcome = 'escaped') / nullif(count(*), 0),
        1
    ) as escape_rate_pct,
    round(avg(duration_seconds)) as avg_duration_seconds
from public.game_runs
group by difficulty;

create or replace view public.v_creature_lethality
with (security_invoker = true) as
select
    killed_by_creature as creature,
    difficulty,
    count(*) as total_kills
from public.game_runs
where outcome = 'died' and killed_by_creature is not null
group by killed_by_creature, difficulty
order by total_kills desc;
