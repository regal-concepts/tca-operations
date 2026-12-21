-- Core tables, part 2: academic_terms and school_assignments.
-- Same pattern as users and schools: create the table, add the updated_at
-- trigger, switch on Row Level Security, then state the grants.

-- ---------------------------------------------------------------------------
-- academic_terms: one row per term. Terms are global (they apply to every school).
-- academic_year is the STARTING calendar year, so 2026 means 1 Sep 2026 to 31 Aug 2027.
-- ---------------------------------------------------------------------------
create table public.academic_terms (
  id uuid not null default gen_random_uuid(),
  academic_year integer not null,
  term_number smallint not null,
  resumption_date date not null,
  midterm_break_start date not null,
  midterm_break_end date not null,
  term_end_date date not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint academic_terms_pkey primary key (id),

  -- A "composite" unique rule: the PAIR must be unique. Year 2026 can appear
  -- many times, and term 1 can appear many times, but not (2026, 1) twice.
  constraint academic_terms_year_term_key unique (academic_year, term_number),

  constraint academic_terms_term_number_check check (term_number between 1 and 3),

  -- A check can compare columns of the same row. This keeps the four dates in order.
  constraint academic_terms_dates_order_check check (
    resumption_date < midterm_break_start
    and midterm_break_start <= midterm_break_end
    and midterm_break_end < term_end_date
  ),

  -- make_date(year, month, day) builds a date. Because the dates above are already
  -- in order, it is enough to check the first and the last one: together they
  -- keep the whole term inside 1 Sep to 31 Aug of the academic year.
  constraint academic_terms_within_year_check check (
    resumption_date >= make_date(academic_year, 9, 1)
    and term_end_date <= make_date(academic_year + 1, 8, 31)
  )
);

create trigger academic_terms_set_updated_at
  before update on public.academic_terms
  for each row execute function public.set_updated_at();

alter table public.academic_terms enable row level security;

-- Terms are created and edited by the server, never deleted.
grant select, insert, update on table public.academic_terms to service_role;
grant select on table public.academic_terms to authenticated;

-- ---------------------------------------------------------------------------
-- school_assignments: which instructor teaches at which school in which term.
-- Reports will point at the school, term and user directly, never at this table,
-- so removing an assignment can never touch a submitted report.
-- ---------------------------------------------------------------------------
create table public.school_assignments (
  id uuid not null default gen_random_uuid(),
  school_id uuid not null,
  instructor_id uuid not null,
  term_id uuid not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint school_assignments_pkey primary key (id),

  -- Foreign keys: each value must be the id of a real row in the other table.
  -- "on delete restrict" means the other row cannot be deleted while an
  -- assignment still points at it.
  constraint school_assignments_school_id_fkey
    foreign key (school_id) references public.schools (id) on delete restrict,
  constraint school_assignments_instructor_id_fkey
    foreign key (instructor_id) references public.users (id) on delete restrict,
  constraint school_assignments_term_id_fkey
    foreign key (term_id) references public.academic_terms (id) on delete restrict,

  -- The same instructor cannot be assigned to the same school twice in one term.
  constraint school_assignments_school_instructor_term_key
    unique (school_id, instructor_id, term_id)
);

-- Indexes make lookups fast, like the index at the back of a book.
-- "My schools this term" searches by instructor and term.
create index school_assignments_instructor_term_idx
  on public.school_assignments (instructor_id, term_id);
-- "Who teaches at this school this term" searches by school and term.
create index school_assignments_school_term_idx
  on public.school_assignments (school_id, term_id);

create trigger school_assignments_set_updated_at
  before update on public.school_assignments
  for each row execute function public.set_updated_at();

alter table public.school_assignments enable row level security;

-- Assignments are added and removed, never edited, so there is no update grant.
-- This is the one table where deleting rows is routine.
grant select, insert, delete on table public.school_assignments to service_role;
grant select on table public.school_assignments to authenticated;