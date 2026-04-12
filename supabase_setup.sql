-- ═══════════════════════════════════════════════════════════
--  LEAFY — Complete Supabase Database Setup
--  Run this entire file in your Supabase SQL Editor
--  It is safe to run multiple times (uses IF NOT EXISTS)
-- ═══════════════════════════════════════════════════════════

-- ── 1. ENABLE ANONYMOUS AUTH ──
-- In Supabase Dashboard: Authentication → Providers → Anonymous → Enable
-- (This SQL file cannot enable it — you must do it in the dashboard)

-- ── 2. PLANTS TABLE ──
-- Stores every plant with all its details
create table if not exists plants (
  id            text primary key,
  user_id       text not null,
  name          text not null,
  nick          text,
  emoji         text default '🪴',
  species       text,
  freq          integer not null default 7,
  sun           text,
  pot           text,
  location      text,
  notes         text,
  mood          text,
  acquired      text,
  last_watered  text,
  added_date    text,
  created_at    timestamptz default now(),
  updated_at    timestamptz default now()
);

-- ── 3. WATERING HISTORY TABLE ──
-- Every watering event stored permanently
create table if not exists watering_history (
  id          bigserial primary key,
  plant_id    text not null references plants(id) on delete cascade,
  user_id     text not null,
  watered_on  text not null,
  created_at  timestamptz default now(),
  unique(plant_id, watered_on)  -- no duplicate entries for same day
);

-- ── 4. NOTIFICATION SCHEDULES TABLE ──
-- Stores per-plant reminder settings + daily time preference
create table if not exists notif_schedules (
  id          text primary key,  -- format: userId_plantId or userId___daily
  user_id     text not null,
  plant_id    text,              -- null = daily global schedule
  days        integer,           -- every N days
  time        text,              -- HH:MM format e.g. "09:00"
  enabled     boolean default true,
  daily_time  text default '08:00',
  updated_at  timestamptz default now()
);

-- ── 5. ROW LEVEL SECURITY ──
-- Each user can ONLY see and edit their own data
alter table plants enable row level security;
alter table watering_history enable row level security;
alter table notif_schedules enable row level security;

-- Drop existing policies if re-running
drop policy if exists "plants_own" on plants;
drop policy if exists "history_own" on watering_history;
drop policy if exists "schedules_own" on notif_schedules;

-- Create policies
create policy "plants_own" on plants
  for all using (auth.uid()::text = user_id);

create policy "history_own" on watering_history
  for all using (auth.uid()::text = user_id);

create policy "schedules_own" on notif_schedules
  for all using (auth.uid()::text = user_id);

-- ── 6. INDEXES for fast queries ──
create index if not exists idx_plants_user on plants(user_id);
create index if not exists idx_history_plant on watering_history(plant_id);
create index if not exists idx_history_user on watering_history(user_id);
create index if not exists idx_schedules_user on notif_schedules(user_id);

-- ── 7. AUTO-UPDATE updated_at on plants ──
create or replace function update_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

drop trigger if exists plants_updated_at on plants;
create trigger plants_updated_at
  before update on plants
  for each row execute function update_updated_at();

-- ── 8. VERIFY SETUP ──
-- After running, you should see all 3 tables:
select table_name from information_schema.tables
where table_schema = 'public'
  and table_name in ('plants', 'watering_history', 'notif_schedules')
order by table_name;
