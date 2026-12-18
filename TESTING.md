# Testing RoboCADer before it goes live

| | Live | Test |
|---|---|---|
| Address | robocader.com | http://localhost:3000 on Geeta's Mac |
| Database | `aaowenloqayhpxontkna` | `robocader-test` (`yuhxjpcqzbltivkuwoap`), fake data only |
| Code | `main` branch | `test` branch (same codebase) |
| Looks | normal | identical, plus a yellow TEST SITE bar |

## Start the test site

Double-click `start-test-site.command` in the local copy of this repo. It
fetches the latest `test` branch, starts the site at http://localhost:3000 and
opens it. Close the Terminal window to stop it. (The first time, macOS may ask
you to confirm opening a file downloaded from the internet: right-click → Open.)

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
2. Geeta tests it at http://localhost:3000.
3. Geeta approves in writing.
4. Only then is it merged into `main`, which updates robocader.com. Database
   migrations are run on live at the same time.
