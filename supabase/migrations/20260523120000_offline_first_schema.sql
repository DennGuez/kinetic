create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  avatar_url text,
  weight_unit text not null default 'kg',
  membership_label text not null default 'Pro Member',
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.exercises (
  id uuid primary key default gen_random_uuid(),
  created_by uuid references public.profiles (id) on delete cascade,
  name text not null,
  category text not null default 'General',
  description text,
  is_system boolean not null default false,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.routines (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id) on delete cascade,
  title text not null default 'My Routine',
  is_active boolean not null default true,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.routine_days (
  id uuid primary key default gen_random_uuid(),
  routine_id uuid not null references public.routines (id) on delete cascade,
  title text not null,
  sequence_order integer not null default 0,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.routine_day_exercises (
  id uuid primary key default gen_random_uuid(),
  routine_day_id uuid not null references public.routine_days (id) on delete cascade,
  exercise_id uuid references public.exercises (id) on delete set null,
  exercise_name text not null,
  target_sets integer not null default 0 check (target_sets >= 0),
  target_reps text not null default '',
  target_weight_kg numeric(8,2),
  rest_seconds integer check (rest_seconds is null or rest_seconds >= 0),
  sequence_order integer not null default 0,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.workout_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  routine_day_id uuid references public.routine_days (id) on delete set null,
  name text not null,
  started_at timestamptz not null default timezone('utc', now()),
  completed_at timestamptz,
  notes text,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.workout_session_exercises (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.workout_sessions (id) on delete cascade,
  exercise_id uuid references public.exercises (id) on delete set null,
  exercise_name text not null,
  notes text,
  sequence_order integer not null default 0,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.workout_sets (
  id uuid primary key default gen_random_uuid(),
  session_exercise_id uuid not null references public.workout_session_exercises (id) on delete cascade,
  weight numeric(8,2) not null default 0 check (weight >= 0),
  reps integer not null default 0 check (reps >= 0),
  is_completed boolean not null default false,
  sequence_order integer not null default 0,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists exercises_created_by_idx on public.exercises (created_by);
create index if not exists routine_days_routine_id_idx on public.routine_days (routine_id);
create index if not exists routine_day_exercises_day_id_idx on public.routine_day_exercises (routine_day_id);
create index if not exists workout_sessions_user_id_idx on public.workout_sessions (user_id, started_at desc);
create index if not exists workout_session_exercises_session_id_idx on public.workout_session_exercises (session_id);
create index if not exists workout_sets_session_exercise_id_idx on public.workout_sets (session_exercise_id);

alter table public.profiles enable row level security;
alter table public.exercises enable row level security;
alter table public.routines enable row level security;
alter table public.routine_days enable row level security;
alter table public.routine_day_exercises enable row level security;
alter table public.workout_sessions enable row level security;
alter table public.workout_session_exercises enable row level security;
alter table public.workout_sets enable row level security;

create policy "profiles_select_own" on public.profiles
for select to authenticated
using ((select auth.uid()) = id);

create policy "profiles_update_own" on public.profiles
for update to authenticated
using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

create policy "exercises_select_global_or_own" on public.exercises
for select to authenticated
using (is_system or created_by = (select auth.uid()));

create policy "exercises_insert_own" on public.exercises
for insert to authenticated
with check (
  (created_by = (select auth.uid()) and is_system = false)
  or (created_by is null and is_system = true)
);

create policy "exercises_update_own" on public.exercises
for update to authenticated
using (created_by = (select auth.uid()))
with check (created_by = (select auth.uid()));

create policy "routines_all_own" on public.routines
for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

create policy "routine_days_via_owner" on public.routine_days
for all to authenticated
using (
  exists (
    select 1
    from public.routines r
    where r.id = routine_id and r.user_id = (select auth.uid())
  )
)
with check (
  exists (
    select 1
    from public.routines r
    where r.id = routine_id and r.user_id = (select auth.uid())
  )
);

create policy "routine_day_exercises_via_owner" on public.routine_day_exercises
for all to authenticated
using (
  exists (
    select 1
    from public.routine_days rd
    join public.routines r on r.id = rd.routine_id
    where rd.id = routine_day_id and r.user_id = (select auth.uid())
  )
)
with check (
  exists (
    select 1
    from public.routine_days rd
    join public.routines r on r.id = rd.routine_id
    where rd.id = routine_day_id and r.user_id = (select auth.uid())
  )
);

create policy "workout_sessions_all_own" on public.workout_sessions
for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

create policy "workout_session_exercises_via_owner" on public.workout_session_exercises
for all to authenticated
using (
  exists (
    select 1
    from public.workout_sessions ws
    where ws.id = session_id and ws.user_id = (select auth.uid())
  )
)
with check (
  exists (
    select 1
    from public.workout_sessions ws
    where ws.id = session_id and ws.user_id = (select auth.uid())
  )
);

create policy "workout_sets_via_owner" on public.workout_sets
for all to authenticated
using (
  exists (
    select 1
    from public.workout_session_exercises wse
    join public.workout_sessions ws on ws.id = wse.session_id
    where wse.id = session_exercise_id and ws.user_id = (select auth.uid())
  )
)
with check (
  exists (
    select 1
    from public.workout_session_exercises wse
    join public.workout_sessions ws on ws.id = wse.session_id
    where wse.id = session_exercise_id and ws.user_id = (select auth.uid())
  )
);
