/**
 * RoboCADer Pro — browser configuration
 *
 * ONLY the anon key belongs here. It is public by design and every request it
 * makes is still filtered by Row Level Security. The SERVICE ROLE key bypasses
 * RLS entirely — if it ever appears in this file, every technician's phone
 * number in the database is readable by anyone who opens DevTools.
 */

/**
 * WHICH DATABASE. robocader.com talks to the LIVE project. Every other address
 * (localhost, a preview copy) talks to the TEST project, which holds fake data
 * only. Both keys below are publishable keys: public by design.
 */
const ROBOCADER_IS_LIVE = /^(www\.)?robocader\.com$/.test(location.hostname);

const ROBOCADER_DATABASES = {
  live: { url: "https://aaowenloqayhpxontkna.supabase.co", key: "sb_publishable_4yGGVqzAIFJ_EwEUrF3C8w_MewnFQAX" },
  test: { url: "https://yuhxjpcqzbltivkuwoap.supabase.co", key: "sb_publishable_NKBUh_CpoKxfuMljc3DsxQ_O3-Pp4xL" },
};
const ROBOCADER_DB = ROBOCADER_IS_LIVE ? ROBOCADER_DATABASES.live : ROBOCADER_DATABASES.test;

window.ROBOCADER_CONFIG = {
  ENVIRONMENT: ROBOCADER_IS_LIVE ? "live" : "test",
  SUPABASE_URL: ROBOCADER_DB.url,

  // Publishable key (Supabase's replacement for the legacy anon key). Public by
  // design — every request it makes is still filtered by Row Level Security.
  SUPABASE_ANON_KEY: ROBOCADER_DB.key,

  // Browser Sentry DSN. Use a SEPARATE Sentry project from the backend.
  // Leave blank to run without error reporting.
  SENTRY_DSN: "",
  SENTRY_ENVIRONMENT: ROBOCADER_IS_LIVE ? "production" : "test",
  RELEASE: "robocader-pro@0.1.0",

  /**
   * MOBILE VERIFICATION BEFORE A PASSWORD IS SET.
   *
   * Off until an OTP channel is actually live. Turning it on before then makes
   * registration impossible — the code is sent, nothing arrives, and every
   * technician stops at the first screen.
   *
   *   "sms"      Supabase Phone auth. Needs a provider (Twilio / MSG91 /
   *              Textlocal) AND, in India, DLT registration of InChi and every
   *              template on the operator portals. 1-3 working days. Note that
   *              DND on a recipient number blocks these.
   *
   *   "whatsapp" Meta Cloud API. No DLT. Needs template approval, 1-3 days.
   *              Better fit here: technicians already live in WhatsApp, and the
   *              webhook and client for it are already written.
   *
   *   false      Current behaviour. Mobile is collected as a form field and
   *              trusted, the way Naukri does it.
   */
  REQUIRE_PHONE_VERIFICATION: false,
};

// Anywhere other than robocader.com, say so on screen, so nobody mistakes the
// test copy (fake data) for the real site.
if (!ROBOCADER_IS_LIVE) {
  document.addEventListener("DOMContentLoaded", function () {
    var bar = document.createElement("div");
    bar.textContent = "TEST SITE: test database, fake data only";
    bar.setAttribute("role", "note");
    bar.style.cssText = "position:fixed;left:0;right:0;bottom:0;z-index:9999;background:#f59e0b;color:#111;" +
      "font:600 12px/1.4 system-ui,sans-serif;text-align:center;padding:4px;pointer-events:none";
    document.body.appendChild(bar);
  });
}
