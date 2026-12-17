# TCA Operations

Internal operations web application built with **Next.js (App Router)**, **Tailwind CSS**, **shadcn/ui**, and **Supabase**.

## Project Structure

```text
tca-operations/
├─ .github/
│  ├─ workflows/ci.yml
│  ├─ ISSUE_TEMPLATE/user-story.md
│  └─ CODEOWNERS
├─ docs/                  # Stories, sprints, wireframes
├─ supabase/
│  └─ migrations/         # Database migrations
├─ src/
│  ├─ app/
│  │  ├─ login/           # Authentication page
│  │  ├─ (staff)/         # Staff route group & pages
│  │  └─ (admin)/         # Admin route group & pages
│  ├─ components/
│  │  ├─ ui/              # shadcn/ui primitives (do not edit manually)
│  │  ├─ staff/           # Staff UI components
│  │  ├─ admin/           # Admin UI components
│  │  └─ shared/          # Shared layout, notification bell
│  ├─ server/
│  │  ├─ reports/         # Daily report business logic
│  │  ├─ edit-requests/   # Edit request workflow logic
│  │  └─ notifications/   # Notification logic
│  └─ lib/                # Supabase client helpers, validation, utilities
├─ tests/                 # Automated tests
├─ .env.example
└─ README.md
```

## Getting Started

1. **Install dependencies**

   ```bash
   npm install
   ```

2. **Configure environment variables**

   Copy `.env.example` to `.env.local` and add your Supabase credentials:

   ```bash
   cp .env.example .env.local
   ```

3. **Run the development server**

   ```bash
   npm run dev
   ```

   Open [http://localhost:3000](http://localhost:3000) in your browser.

## Scripts

- `npm run dev` — Start the Next.js development server
- `npm run build` — Build for production
- `npm run start` — Start the production server
- `npm run lint` — Run ESLint

## Conventions

- **UI primitives:** Files in `src/components/ui/` are managed by `shadcn/ui`; avoid manual edits and compose them in `staff/`, `admin/`, or `shared/`.
- **Server logic:** Keep domain logic for daily reports, edit requests, and notifications under `src/server/` rather than directly inside page components.
- **Database changes:** Track all schema and RLS changes as SQL migrations in `supabase/migrations/`.
