/**
 * Server-side Supabase client helper (Server Components, Server Actions, Route Handlers).
 * Install `@supabase/ssr` and `@supabase/supabase-js`, then replace this stub
 * with `createServerClient(url, anonKey, { cookies })`.
 */

export async function createServerSupabaseClient() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;

  if (!url || !anonKey) {
    throw new Error(
      "Missing NEXT_PUBLIC_SUPABASE_URL or NEXT_PUBLIC_SUPABASE_ANON_KEY.",
    );
  }

  throw new Error(
    "Supabase server client is not wired yet. Install @supabase/ssr and @supabase/supabase-js.",
  );
}
