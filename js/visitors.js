/**
 * RoboCADer Pro: visitor counter (Cloudflare Web Analytics)
 *
 * Free, no cookies. Numbers are in Geeta's Cloudflare account under
 * Web Analytics. The site tag below is public by design.
 *
 * Counts robocader.com only, so the test site never adds to the numbers.
 * It is on the public pages only: not admin, the signed-in
 * professional dashboard, documents, or the email-link pages.
 */
(function () {
  var SITE_TAG = "71f911b104b14d1092aa36d0db20cfcd";

  if (!/^(www\.)?robocader\.com$/.test(location.hostname)) return;

  // Email links carry one-time sign-in codes in the address. Never load the
  // counter while one is in this page's address or the page it came from.
  var SECRET = /(access_token|refresh_token|token_hash|token|code)=/;
  if (SECRET.test(location.hash + location.search + document.referrer)) return;

  var s = document.createElement("script");
  s.type = "module";
  s.src = "https://static.cloudflareinsights.com/beacon.min.js";
  s.setAttribute("data-cf-beacon", JSON.stringify({ token: SITE_TAG }));
  document.head.appendChild(s);
})();
