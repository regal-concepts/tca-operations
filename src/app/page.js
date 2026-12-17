import Link from "next/link";

export default function HomePage() {
  return (
    <main className="flex min-h-screen flex-col items-center justify-center p-6">
      <div className="w-full max-w-md space-y-6 rounded-xl border bg-background p-8 shadow-sm">
        <div className="space-y-1">
          <h1 className="text-2xl font-semibold tracking-tight">
            TCA Operations Dashboard
          </h1>
          <p className="text-sm text-muted-foreground">
            Starter workspace scaffold. Choose an area to continue.
          </p>
        </div>

        <nav className="flex flex-col gap-2" aria-label="Workspace routes">
          <Link
            href="/login"
            className="rounded-lg border px-4 py-2.5 text-sm font-medium transition-colors hover:bg-muted"
          >
            Login (/login)
          </Link>
          <Link
            href="/reports"
            className="rounded-lg border px-4 py-2.5 text-sm font-medium transition-colors hover:bg-muted"
          >
            Staff Daily Reports (/reports)
          </Link>
          <Link
            href="/admin"
            className="rounded-lg border px-4 py-2.5 text-sm font-medium transition-colors hover:bg-muted"
          >
            Admin Dashboard (/admin)
          </Link>
        </nav>
      </div>
    </main>
  );
}
