create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  avatar_url text,
  weight_unit text not null default 'kg',
  membership_label text not null default 'Pro Member',
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

alter table public.profiles
add column if not exists display_name text;

alter table public.profiles
add column if not exists avatar_url text;

alter table public.profiles
add column if not exists weight_unit text not null default 'kg';

alter table public.profiles
add column if not exists membership_label text not null default 'Pro Member';

alter table public.profiles
add column if not exists created_at timestamptz not null default timezone('utc', now());

alter table public.profiles
add column if not exists updated_at timestamptz not null default timezone('utc', now());

create table if not exists public.routine_snapshots (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  payload jsonb not null default '{}'::jsonb,
  version integer not null default 1,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.custom_exercises (
  id uuid primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  name text not null,
  category text not null,
  description text,
  deleted_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.workout_session_archives (
  session_id uuid primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  workout_name text not null,
  completed_at timestamptz not null,
  summary jsonb not null default '{}'::jsonb,
  payload jsonb not null,
  device_id text not null,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists custom_exercises_user_id_idx
on public.custom_exercises (user_id);

create index if not exists custom_exercises_user_deleted_at_idx
on public.custom_exercises (user_id, deleted_at);

create index if not exists workout_session_archives_user_completed_at_idx
on public.workout_session_archives (user_id, completed_at desc);

alter table public.profiles enable row level security;
alter table public.routine_snapshots enable row level security;
alter table public.custom_exercises enable row level security;
alter table public.workout_session_archives enable row level security;

create policy "profiles_insert_own" on public.profiles
for insert to authenticated
with check (id = (select auth.uid()));

create policy "routine_snapshots_all_own" on public.routine_snapshots
for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

create policy "custom_exercises_all_own" on public.custom_exercises
for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

create policy "workout_session_archives_all_own" on public.workout_session_archives
for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));
