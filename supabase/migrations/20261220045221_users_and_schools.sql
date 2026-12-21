-- Core tables, part 1: users and schools.
-- Row Level Security is switched on with no policies yet, so nothing is readable
-- through the API until BE1-03 adds policies. The service role bypasses RLS.
--
-- Supabase no longer grants table access on new tables in public automatically
-- (on new projects), so each table states the grants it needs. The grants are
-- harmless if your project still has the old defaults.

-- ---------------------------------------------------------------------------
-- users: one profile row per Supabase Auth user. Passwords live in Supabase Auth.
-- Users are never deleted, only deactivated, so there is no delete grant.
-- ---------------------------------------------------------------------------
create table public.users (
  id uuid not null,
  full_name text not null,
  email text not null,
  phone text,
  system_role text not null,
  instructor_title text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint users_pkey primary key (id),
  constraint users_id_auth_fkey foreign key (id) references auth.users (id) on delete restrict,
  constraint users_email_key unique (email),
  constraint users_email_lowercase_check check (email = lower(email)),
  constraint users_full_name_not_blank_check check (btrim(full_name) <> ''),
  constraint users_phone_not_blank_check check (phone is null or btrim(phone) <> ''),
  constraint users_system_role_check check (system_role in ('admin', 'instructor')),
  constraint users_instructor_title_check check (instructor_title is null or system_role = 'instructor')
);

create trigger users_set_updated_at
  before update on public.users
  for each row execute function public.set_updated_at();

alter table public.users enable row level security;

grant select, insert, update on table public.users to service_role;
grant select on table public.users to authenticated;

-- ---------------------------------------------------------------------------
-- schools: class_days holds ISO weekday numbers, 1 (Monday) to 7 (Sunday).
-- Duplicates in class_days cannot be checked here (check constraints cannot use
-- subqueries), so createSchool and updateSchool sort and de-duplicate the array.
-- Schools are never deleted, so there is no delete grant.
-- ---------------------------------------------------------------------------
create table public.schools (
  id uuid not null default gen_random_uuid(),
  name text not null,
  address text not null,
  class_days smallint[] not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint schools_pkey primary key (id),
  constraint schools_name_not_blank_check check (btrim(name) <> ''),
  constraint schools_address_not_blank_check check (btrim(address) <> ''),
  constraint schools_class_days_not_empty_check check (cardinality(class_days) > 0),
  constraint schools_class_days_valid_check check (class_days <@ array[1, 2, 3, 4, 5, 6, 7]::smallint[])
);

-- School names are unique ignoring case.
create unique index schools_name_lower_key on public.schools (lower(name));

create trigger schools_set_updated_at
  before update on public.schools
  for each row execute function public.set_updated_at();

alter table public.schools enable row level security;

grant select, insert, update on table public.schools to service_role;
grant select on table public.schools to authenticated;