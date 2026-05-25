alter table public.routine_days
add column if not exists weekday_key text not null default 'monday';

update public.routine_days
set weekday_key = case (sequence_order % 7)
  when 0 then 'monday'
  when 1 then 'tuesday'
  when 2 then 'wednesday'
  when 3 then 'thursday'
  when 4 then 'friday'
  when 5 then 'saturday'
  else 'sunday'
end
where weekday_key is null or weekday_key = '';

create index if not exists routine_days_routine_id_weekday_key_idx
on public.routine_days (routine_id, weekday_key);

alter table public.workout_session_exercises
add column if not exists source_routine_day_exercise_id uuid references public.routine_day_exercises (id) on delete set null;

alter table public.workout_session_exercises
add column if not exists target_sets integer not null default 0 check (target_sets >= 0);

alter table public.workout_session_exercises
add column if not exists target_reps text not null default '';

alter table public.workout_session_exercises
add column if not exists target_weight_kg numeric(8,2);

alter table public.workout_session_exercises
add column if not exists rest_seconds integer check (rest_seconds is null or rest_seconds >= 0);
