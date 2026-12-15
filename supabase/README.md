# Database (Supabase)

| | Project | Used by |
|---|---|---|
| Live | `aaowenloqayhpxontkna` | robocader.com |
| Test | `robocader-test` (`yuhxjpcqzbltivkuwoap`) | testing only, fake data |

## Migrations

`migrations/20261215000000_baseline_from_live.sql` is the structure of the live
database on 15 Dec 2026 (tables, constraints, indexes, functions, views,
triggers, row-level-security policies and grants). It holds **no data**.
It replaces the ~51 older migrations, which were never committed.

From now on every database change is a new numbered file in `migrations/`,
run on **test first**, then on live.

To build a fresh database (e.g. the test project), run the baseline in the
Supabase SQL editor of that project.

## Re-exporting

`tools/export_schema.sql` regenerates the baseline from any project. It is
read-only (catalog queries only). See the comment at its end for copying the
result out of the Supabase SQL editor.
