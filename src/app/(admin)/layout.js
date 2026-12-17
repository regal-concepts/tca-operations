import { AppShell } from "@/components/shared/app-shell";

const adminNavItems = [{ href: "/admin", label: "Overview" }];

export default function AdminLayout({ children }) {
  return (
    <AppShell areaLabel="Admin" navItems={adminNavItems}>
      {children}
    </AppShell>
  );
}
