create table if not exists public.school_classes (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  school_id uuid not null references public.schools(id) on delete cascade,
  name text not null check (char_length(name) between 2 and 120),
  academic_year text not null check (char_length(academic_year) between 4 and 20),
  total_students integer not null check (total_students between 1 and 1000),
  access_code text not null unique,
  unique (school_id, name, academic_year),
  unique (id, school_id)
);

alter table public.matching_sessions add column if not exists class_id uuid;
alter table public.matching_sessions add column if not exists is_demo boolean not null default false;
alter table public.matching_sessions drop constraint if exists matching_sessions_recommendation_source_check;
alter table public.matching_sessions add constraint matching_sessions_recommendation_source_check
  check (recommendation_source in ('ai', 'fallback', 'demo'));

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'matching_sessions_class_school_fkey') then
    alter table public.matching_sessions add constraint matching_sessions_class_school_fkey
      foreign key (class_id, school_id) references public.school_classes(id, school_id);
  end if;
end $$;

create index if not exists matching_sessions_class_id_idx
  on public.matching_sessions (class_id, created_at desc);
create index if not exists school_classes_school_id_idx
  on public.school_classes (school_id, created_at desc);
alter table public.school_classes enable row level security;
revoke all on table public.school_classes from anon, authenticated;
grant all on table public.school_classes to service_role;
notify pgrst, 'reload schema';
