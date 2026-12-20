# TCA Operations Portal: Data Model and Event Catalogues

Draft for team review. Last updated 20 December 2026.

Scope comes from the TCA Operations Portal Overview. Anything outside it is out of scope for now. This file replaces the earlier schema-and-events PDF.

## 1. Conventions

- Database names are `snake_case`. Server functions and JavaScript use `camelCase`, and the server functions translate between the two.
- Every table has `id` (uuid, primary key), `created_at` and `updated_at` (timestamptz, stored in UTC). They are not repeated in the table listings below.
- Plain dates (term dates, report dates) are calendar dates in Africa/Lagos time. "Today" is always worked out in Lagos time, never UTC.
- Foreign keys restrict deletion by default. Nothing important is hard-deleted: users are deactivated, reports are soft-deleted, students are marked removed. The one routine hard delete is a `school_assignments` row.
- Row Level Security is enabled on every table in the migration that creates it. Policies are written in BE1-03 (accounts, schools, terms, assignments, schemes) and BE2-07 (reports).
- The academic year runs from 1 September to 31 August. It is stored as its starting calendar year, so `2026` means 2026/2027. The label is derived, never stored.
- "Current term" and "term ended" are always derived from the term dates and never stored.

## 2. Shared definitions

- **Done**: reports that are submitted or unlocked and not deleted. The counts (Biodun) and the report data (Eedris) both use this.
- **School population**: the number of students on the school's list who have not been removed. It is not a column on `schools`. The admin sees it on the school profile as the instructor updates the student list.
- **Expected** (proposed, see Open items): the number of dates from `resumption_date` to `term_end_date` that fall on one of the school's class days, excluding the mid-term break.

## 3. Tables

### 3.1 Accounts, schools and terms (Biodun, phase 1)

#### users

| Column | Type | Rules |
|---|---|---|
| `id` | uuid | Same value as the Supabase Auth user id. Foreign key to the auth user, restrict. |
| `full_name` | text | Required. |
| `email` | text | Required, unique. Mirrors the auth email and changes only through `updateInstructor`. |
| `phone` | text | Optional. Format validated in the server function. |
| `system_role` | text | Required: `admin` or `instructor`. |
| `instructor_title` | text | Optional. Stored separately from `system_role`. Instructors only. |
| `is_active` | boolean | Required, default true. Deactivated users cannot log in. An admin cannot deactivate themselves. Their reports are kept. |

Notes:
- There are no password columns. Passwords live in Supabase Auth. The admin sets and resets them (`resetPassword`) and instructors cannot change them.
- Users are never deleted.
- Access: an admin sees every user. An instructor sees their own row and the names of instructors assigned to the same school and term.

#### schools

| Column | Type | Rules |
|---|---|---|
| `name` | text | Required, unique. |
| `address` | text | Required. |
| `class_days` | smallint[] | Required. ISO weekday numbers, 1 (Monday) to 7 (Sunday). Not empty, no duplicates. No database default: the school form pre-fills Monday to Thursday (1 to 4), but the days vary per school. |

Notes:
- There is no `population` column (see section 2).
- Schools are not deleted.

#### academic_terms

| Column | Type | Rules |
|---|---|---|
| `academic_year` | integer | Required. Starting calendar year of the academic year. |
| `term_number` | smallint | Required, 1 to 3. |
| `resumption_date` | date | Required. |
| `midterm_break_start` | date | Required. |
| `midterm_break_end` | date | Required. |
| `term_end_date` | date | Required. |

Constraints:
- Unique (`academic_year`, `term_number`).
- Within a row: `resumption_date` < `midterm_break_start` <= `midterm_break_end` < `term_end_date`.
- Every date falls between 1 September of `academic_year` and 31 August of `academic_year` + 1.

Server rules (these span rows, so the database cannot check them):
- `createYear` inserts all three terms in one statement, so a year never exists with fewer than three terms.
- `createYear` and `updateTermDates` reject a term that resumes on or before the end of the previous term.
- Terms are global: they apply to every school.

#### school_assignments

| Column | Type | Rules |
|---|---|---|
| `school_id` | uuid | Required. Foreign key to `schools`, restrict. |
| `instructor_id` | uuid | Required. Foreign key to `users`, restrict. |
| `term_id` | uuid | Required. Foreign key to `academic_terms`, restrict. |

Constraints and notes:
- Unique (`school_id`, `instructor_id`, `term_id`).
- Indexes on (`instructor_id`, `term_id`) and (`school_id`, `term_id`).
- The assigned user must have the `instructor` role. The server function checks this because it spans two tables.
- Reports refer to the school, term and user directly, never to an assignment. Removing an assignment therefore never touches submitted reports.

### 3.2 Schemes of work (Eedris, phase 1)

#### schemes

| Column | Type | Rules |
|---|---|---|
| `course` | text | Required. |
| `term_label` | text | Required. |
| `uploaded_by` | uuid | Required. Foreign key to `users`. |

A scheme is read-only after upload. Uploading again creates a new scheme, so existing reports keep valid objective ids.

#### scheme_objectives

| Column | Type | Rules |
|---|---|---|
| `scheme_id` | uuid | Required. Foreign key to `schemes`. |
| `week_number` | smallint | Required, at least 1. |
| `position` | smallint | Required. Order of the row within its week in the uploaded CSV. |
| `objective_text` | text | Required. |

Unique (`scheme_id`, `week_number`, `position`).

#### school_schemes

| Column | Type | Rules |
|---|---|---|
| `school_id` | uuid | Required. Foreign key to `schools`. |
| `scheme_id` | uuid | Required. Foreign key to `schemes`. |
| `term_id` | uuid | Required. Foreign key to `academic_terms`. |

Unique (`school_id`, `scheme_id`, `term_id`). See Open items about more than one scheme per school and term.

### 3.3 Daily reports and edit requests (Eedris, phase 1)

#### daily_reports

| Column | Type | Rules |
|---|---|---|
| `school_id` | uuid | Required. Foreign key to `schools`. |
| `term_id` | uuid | Required. Foreign key to `academic_terms`. |
| `report_date` | date | Required. Must be one of the school's class days inside the term (server rule). |
| `week_number` | smallint | Required. Suggested from the date, editable. |
| `created_by` | uuid | Required. Foreign key to `users`. |
| `done_by` | text | Required before submit. |
| `challenges` | text | Optional. |
| `comments` | text | Optional. |
| `status` | text | Required: `draft`, `submitted` or `unlocked`. |
| `submitted_at` | timestamptz | Set on submit. |
| `deleted_at` | timestamptz | Null unless soft-deleted. |
| `deleted_by` | uuid | Foreign key to `users`. |
| `delete_reason` | text | Required when deleting. |

Constraints and notes:
- Unique (`school_id`, `report_date`) where `deleted_at` is null. A deleted date is available again for a new report.
- States: draft to submitted, submitted to unlocked, unlocked back to submitted. Deletion sets `deleted_at`. One module in the code makes every status change.
- Planned and achieved objectives are stored in `report_objectives`, not as JSON.

#### report_objectives

| Column | Type | Rules |
|---|---|---|
| `report_id` | uuid | Required. Foreign key to `daily_reports`. |
| `objective_id` | uuid | Required. Foreign key to `scheme_objectives`. |
| `kind` | text | Required: `planned` or `achieved`. |

Unique (`report_id`, `objective_id`, `kind`). Every achieved objective must also be planned (server rule).

#### edit_requests

| Column | Type | Rules |
|---|---|---|
| `daily_report_id` | uuid | Nullable foreign key to `daily_reports`. |
| `term_report_id` | uuid | Nullable foreign key to `term_reports` (phase 2). |
| `inventory_list_id` | uuid | Nullable foreign key to `inventory_lists` (phase 2). |
| `requested_by` | uuid | Required. Foreign key to `users`. |
| `reason` | text | Required. |
| `status` | text | Required: `pending`, `approved` or `declined`. Default `pending`. |
| `decided_by` | uuid | Foreign key to `users`. |
| `decided_at` | timestamptz | Set when decided. |
| `decision_note` | text | Optional reason, shown to the instructor on a decline. |

Constraints and notes:
- Exactly one of the three target columns is set. The check is updated by each migration that adds a target.
- At most one pending request per target (a partial unique index on each target column where `status` is `pending`).
- Requests are accepted in an ended term. An approval unlocks that one report or list only.

### 3.4 Notifications (Biodun, phase 1)

#### notifications

| Column | Type | Rules |
|---|---|---|
| `recipient_id` | uuid | Required. Foreign key to `users`. |
| `kind` | text | Required: `edit_requested`, `edit_approved`, `edit_declined`, `report_reopened`, `report_deleted` or `bell_message`. |
| `title` | text | Required. |
| `body` | text | Required. |
| `daily_report_id` | uuid | Nullable foreign key to `daily_reports`. |
| `term_report_id` | uuid | Nullable foreign key to `term_reports` (phase 2). |
| `inventory_list_id` | uuid | Nullable foreign key to `inventory_lists` (phase 2). |
| `read_at` | timestamptz | Null means unread. |

Constraints and notes:
- At most one of the three target columns is set. A bell message sets none.
- One row per recipient. A message to a school with three instructors creates three rows.
- Indexes on (`recipient_id`, `read_at`) for the unread count and (`recipient_id`, `created_at` descending) for the list.
- The admin's top-bar bell counts the unread rows of kind `edit_requested`.
- There is no delivery-channel column. Email is out of scope.
- The table is created without target columns. The migration that creates each target table adds the matching column and foreign key (see section 5).

### 3.5 Phase 2 tables

#### term_reports (Eedris, to confirm)

Mid-term and end-of-term reports are written in markdown.

| Column | Type | Rules |
|---|---|---|
| `school_id` | uuid | Required. Foreign key to `schools`. |
| `term_id` | uuid | Required. Foreign key to `academic_terms`. |
| `report_type` | text | Required: `midterm` or `endterm`. |
| `content_markdown` | text | Required before submit. The frontend must render it without raw HTML. |
| `done_by` | text | Required before submit. |
| `created_by` | uuid | Required. Foreign key to `users`. |
| `status` | text | Required: `draft`, `submitted` or `unlocked`. |
| `submitted_at` | timestamptz | Set on submit. |
| `deleted_at`, `deleted_by`, `delete_reason` | | Same soft-delete fields as `daily_reports`. |

Unique (`school_id`, `term_id`, `report_type`) where `deleted_at` is null. The lifecycle is assumed to match daily reports (see Open items).

#### inventory_lists (Biodun)

| Column | Type | Rules |
|---|---|---|
| `school_id` | uuid | Required. Foreign key to `schools`. |
| `term_id` | uuid | Required. Foreign key to `academic_terms`. |
| `extended_to_year` | boolean | Required, default false. When true, the list also covers the rest of that academic year. |
| `status` | text | Required: `draft`, `submitted` or `unlocked`. |
| `current_revision` | integer | Required, at least 1, default 1. |
| `submitted_at` | timestamptz | Set on submit. |
| `created_by` | uuid | Required. Foreign key to `users`. |

Unique (`school_id`, `term_id`). The server refuses a second list for a term that an extended list already covers.

#### inventory_items (Biodun)

| Column | Type | Rules |
|---|---|---|
| `list_id` | uuid | Required. Foreign key to `inventory_lists`. |
| `item_name` | text | Required. |

Unique (`list_id`, lower(`item_name`)).

#### inventory_entries (Biodun)

| Column | Type | Rules |
|---|---|---|
| `item_id` | uuid | Required. Foreign key to `inventory_items`. |
| `revision_number` | integer | Required, at least 1. |
| `quantity` | integer | Required, at least 0. |
| `condition` | text | Required: `good`, `fair`, `poor`, `non_functional` or `damaged`. |

Unique (`item_id`, `revision_number`).

How revisions work:
- The first submission is revision 1. After submit, the list is locked.
- When an admin approves an edit request, the server raises `current_revision` and copies each item's latest entry forward as the new editable revision. Resubmitting locks the list again.
- Earlier revisions never change. The admin compares revisions side by side as columns (items down, revisions across).
- Removing an item sets its quantity to 0 in the new revision. An item added later has no entry in earlier revisions.

#### students (Biodun)

| Column | Type | Rules |
|---|---|---|
| `school_id` | uuid | Required. Foreign key to `schools`. |
| `full_name` | text | Required. |
| `gender` | text | Required: `male` or `female`. |
| `created_by` | uuid | Required. Foreign key to `users`. |
| `removed_at` | timestamptz | Null while the student is on the list. |

Notes:
- School population is the number of rows for the school where `removed_at` is null. The admin sees it on the school profile, plus the total across all schools.
- Instructors can add, edit and remove students only for schools they are assigned to. Export to CSV or Excel is admin-only.
- This is data about children, so Row Level Security matters most here.
- Only the current list is kept. There is no per-term history (see Open items).

## 4. Event catalogue (in-app notifications)

Placeholders in square brackets are filled in by the server. Eedris's functions call Biodun's `createNotification` for each event. The bell message goes through Biodun's `sendBellMessage`.

| Event | `kind` | Triggered by | Recipient | Message |
|---|---|---|---|---|
| Edit requested | `edit_requested` | `requestEdit` | All admins | Daily report: "[School] requested an edit for [date]." Term report: "[School] requested an edit to the [mid-term or end-of-term] report." Inventory: "[School] requested an edit to the inventory list." |
| Edit approved | `edit_approved` | `approveEdit` | Requesting instructor | Daily report: "Your edit request for [date] was approved. You can edit the report now." Term report: "Your edit request for the [mid-term or end-of-term] report was approved. You can edit the report now." Inventory: "Your edit request for the inventory list was approved. You can edit the list now." |
| Edit declined | `edit_declined` | `declineEdit` | Requesting instructor | Daily report: "Your edit request for [date] was declined." Term report and inventory use the same wording with the item named as above. The reason is added if one was given. |
| Report reopened | `report_reopened` | `reopenReport` | Report owner (`created_by`) | Daily report: "[date] was reopened by operations." Term report: "The [mid-term or end-of-term] report was reopened by operations." Inventory lists have no direct reopen. |
| Report deleted | `report_deleted` | `deleteReport` | Instructors assigned to that school for that term | Daily report: "The report for [date] was deleted. You can recreate it." Term report: "The [mid-term or end-of-term] report was deleted. You can recreate it." |
| Bell message | `bell_message` | `sendBellMessage` | Instructors assigned to that school for the current term | The admin's text. The default is "Your uploads are not complete". |

## 5. Ownership and migration order

| Order | Migration | Owner | Contains |
|---|---|---|---|
| 1 | Core | Biodun | `users`, `schools`, `academic_terms`, `school_assignments` |
| 2 | Notifications | Biodun | `notifications` without target columns |
| 3 | Schemes | Eedris | `schemes`, `scheme_objectives`, `school_schemes` |
| 4 | Reports | Eedris | `daily_reports`, `report_objectives`, `edit_requests`. Also adds `daily_report_id` and its foreign key to `notifications`. |
| 5 | Term reports | Eedris | `term_reports`. Adds `term_report_id` to `edit_requests` and `notifications`. |
| 6 | Inventory | Biodun | `inventory_lists`, `inventory_items`, `inventory_entries`. Adds `inventory_list_id` to `edit_requests` and `notifications`. |
| 7 | Students | Biodun | `students` |

Notes:
- The seed script (BE1-08) creates auth users through the Supabase admin API and then the matching `users` rows. Its scheme data can only be seeded after migration 3 is merged.
- Migration 1 should be merged first and kept small, because every other table points at it.

## 6. Open items to confirm

1. **Schemes per school.** Can a school have more than one scheme in the same term? The `course` column suggests yes. If not, make (`school_id`, `term_id`) unique on `school_schemes`.
2. **Term report lifecycle.** Assumed to match daily reports: draft, submit, lock, edit requests, delete and recreate. Assumed to be owned by Eedris.
3. **Counts.** Do term reports count towards Expected and Done, or only daily reports? Assumed daily reports only.
4. **Expected formula.** The proposal in section 2 does not model public holidays, so Expected may run slightly high around them.
5. **Student history.** Only the current student list is kept. Say if the admin needs counts per term.
6. **`createNotification` signature.** It currently takes only `relatedReportId`. Extend it when term reports and inventory arrive.
7. **Scheme completion rate (phase 2).** Not yet defined. Proposed: achieved objectives divided by total objectives in the school's scheme for the term.

## 7. Removed from the original data model

- `users.password_hash` (Supabase Auth holds passwords).
- `users.must_change_password` (passwords are set by the admin and instructors cannot change them).
- `schools.schedule_json`, replaced by `class_days`. The start time was dropped because the overview lists only class days.
- `schools.lat`, `schools.lng` and `schools.radius_meters` (check-in is out of scope).
- `daily_reports.planned_obj_ids` and `achieved_obj_ids` (replaced by `report_objectives`).
- The email delivery table and the delivery-channel note on `notifications`.
- `audit_log` (out of scope for now).
