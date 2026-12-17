import { AppShell } from "@/components/shared/app-shell";

const staffNavItems = [{ href: "/reports", label: "Daily Reports" }];

export default function StaffLayout({ children }) {
  return (
    <AppShell areaLabel="Staff" navItems={staffNavItems}>
      {children}
    </AppShell>
  );
}
