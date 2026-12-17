import Link from "next/link";

export const metadata = {
  title: "Login | TCA Operations",
};

export default function LoginPage() {
  return (
    <main className="flex min-h-screen flex-col items-center justify-center p-6">
      <div className="w-full max-w-sm space-y-4 rounded-xl border bg-background p-8 shadow-sm">
        <div className="space-y-1">
          <h1 className="text-xl font-semibold tracking-tight">Sign in</h1>
          <p className="text-sm text-muted-foreground">
            Connect Supabase Auth to enable staff and admin login.
          </p>
        </div>
        <Link
          href="/"
          className="inline-block text-sm text-muted-foreground underline-offset-4 hover:underline"
        >
          Back to home
        </Link>
      </div>
    </main>
  );
}
