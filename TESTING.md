# Testing RoboCADer before it goes live

| | Live | Test |
|---|---|---|
| Address | robocader.com | https://robocader-test.pages.dev (any laptop or phone) |
| Database | `aaowenloqayhpxontkna` | `robocader-test` (`yuhxjpcqzbltivkuwoap`), fake data only |
| Code | `main` branch | `test` branch (same codebase) |
| Looks | normal | identical, plus a yellow TEST SITE bar |

## The test site

https://robocader-test.pages.dev is hosted free on Cloudflare Pages (Geeta's
Cloudflare account). Every push to the `test` branch updates it within a
minute or two. Other branches are not published there (preview deployments
are turned off), so nothing but `test` ever appears on it. The Cloudflare
GitHub app can see only this repository.

The test database's sign-in settings point at this address (Site URL and
redirect URL), so sign-up and password emails open the test site.

## Safety rules

- `js/config.js` picks the database by address: only robocader.com uses live.
- `js/api.js` refuses to start if a test copy is ever pointed at the live
  database, and shows "Stopped" instead (covered by `tests/smoke.mjs`).
- The test database has its own keys and its own sign-in settings. No
  production credentials are used for testing.
- No real payments, WhatsApp or webhooks in test: the test database has no
  edge functions, webhooks or payment keys. Payment gateways go in later in
  sandbox mode only (Razorpay test keys).
- Sign-up emails from the test database are real emails, so use test
  addresses only (for example `geetasnavi213+test1@gmail.com`).
- Database changes are new files in `supabase/migrations/`, run on test first.

## From change to live

1. New work goes to the `test` branch (via a pull request).
2. Geeta tests it at https://robocader-test.pages.dev.
3. Geeta approves in writing.
4. Only then is it merged into `main`, which updates robocader.com. Database
   migrations are run on live at the same time.

## Visitor numbers

`js/visitors.js` counts visits to robocader.com's public pages with Cloudflare
Web Analytics (free, no cookies). The numbers are in Geeta's Cloudflare
account under Web Analytics. The test site is not counted.
