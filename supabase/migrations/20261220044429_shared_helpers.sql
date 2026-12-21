-- Shared helpers used by every table in the portal.

-- Keeps updated_at current whenever a row is updated.
-- search_path is pinned to empty so the function cannot be affected by objects
-- in other schemas (Supabase's security advisor flags functions that don't do this).
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;