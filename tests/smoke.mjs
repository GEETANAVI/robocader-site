/**
 * Homepage smoke test: run from the repo root's tests/ folder with
 *   npm install && npx playwright install chromium && npm run smoke
 *
 * It serves the site locally and fakes Supabase's answers, so it never touches
 * the real database or creates accounts. It checks that:
 *   1. the homepage loads its Supabase config (no "supabaseUrl is required"),
 *   2. every homepage photo loads (none blocked by the page's CSP),
 *   3. an email confirmation link that lands on the homepage sends the person
 *      to the right page for their role, and an expired link to confirm.html,
 *   4. the visitor counter runs on robocader.com only, is allowed by each
 *      page's CSP, and never loads while a sign-in code is in the address.
 */
import { chromium } from "playwright";
import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".webp": "image/webp", ".css": "text/css" };
const server = http.createServer((req, res) => {
  const file = path.join(ROOT, decodeURIComponent(new URL(req.url, "http://x").pathname));
  if (!file.startsWith(ROOT) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) { res.writeHead(404).end(); return; }
  res.writeHead(200, { "content-type": TYPES[path.extname(file)] ?? "application/octet-stream" });
  fs.createReadStream(file).pipe(res);
}).listen(0);
const BASE = `http://localhost:${server.address().port}`;

const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
const exp = Math.floor(Date.now() / 1000) + 3600;
const jwt = `${b64({ alg: "HS256", typ: "JWT" })}.${b64({ sub: "test-user", exp, role: "authenticated" })}.sig`;
const LINK = `#access_token=${jwt}&expires_at=${exp}&expires_in=3600&refresh_token=r&token_type=bearer&type=signup`;
const CORS = { "access-control-allow-origin": "*", "access-control-allow-headers": "*" };

const browser = await chromium.launch();
let failures = 0;
const check = (ok, label) => { console.log(`${ok ? "PASS" : "FAIL"}  ${label}`); if (!ok) failures++; };

async function visit(hash, { intended = null, role = null } = {}) {
  const page = await browser.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => m.type() === "error" && errors.push(m.text()));
  await page.route(/supabase\.co/, (route) => {
    const u = route.request().url();
    const json = (body) => route.fulfill({ contentType: "application/json", headers: CORS, body: JSON.stringify(body) });
    if (u.includes("/auth/v1/user")) return json({ id: "test-user", aud: "authenticated", email: "smoke-test@example.com",
      user_metadata: intended ? { intended_role: intended } : {}, app_metadata: {}, created_at: "2026-01-01" });
    if (u.includes("/rpc/my_profile")) return json(role ? { id: "test-user", role_type: role } : {});
    return json({});
  });
  await page.goto(BASE + "/index.html" + hash);
  await page.waitForTimeout(2500);
  return { page, errors };
}

{
  const { page, errors } = await visit("");
  check(!errors.some((e) => /supabaseUrl is required/.test(e)), "homepage loads the Supabase config");
  check(!errors.some((e) => /Content Security Policy/.test(e) && /img-src/.test(e)), "no image blocked by the CSP");
  const broken = await page.$$eval("img", (imgs) => imgs.filter((i) => !i.naturalWidth).map((i) => i.src));
  check(broken.length === 0, `all homepage photos load ${broken.length ? JSON.stringify(broken) : ""}`);
  await page.close();
}
for (const [label, opts, want] of [
  ["new professional", { intended: "technician" }, "/technician-onboard.html"],
  ["new plant", { intended: "client" }, "/client-dashboard.html"],
  ["existing professional", { role: "technician" }, "/technician-dashboard.html"],
  ["existing plant", { role: "client" }, "/client-dashboard.html"],
]) {
  const { page } = await visit(LINK, opts);
  check(new URL(page.url()).pathname === want, `confirmation link, ${label} -> ${want}`);
  await page.close();
}
{
  const { page } = await visit("#error=access_denied&error_code=otp_expired");
  check(page.url().includes("/confirm.html?expired=1"), "expired link -> confirm.html (fresh email)");
  await page.close();
}

{
  // Safety check: a test copy pointed at the LIVE database must refuse to start.
  const page = await browser.newPage();
  let reachedSupabase = false;
  await page.route(/supabase\.co/, (route) => { reachedSupabase = true; return route.abort(); });
  await page.route(/\/js\/config\.js$/, async (route) => {
    const body = fs.readFileSync(path.join(ROOT, "js/config.js"), "utf8")
      .replace("ROBOCADER_IS_LIVE ? ROBOCADER_DATABASES.live : ROBOCADER_DATABASES.test", "ROBOCADER_DATABASES.live");
    return route.fulfill({ contentType: "text/javascript", body });
  });
  await page.goto(BASE + "/technician-onboard.html");
  await page.waitForTimeout(2500);
  const text = await page.textContent("body");
  check(/Stopped: this test copy is set to use the LIVE database/.test(text) && !reachedSupabase,
        "test copy refuses to connect to the live database");
  await page.close();
}

{
  // Visitor counter. "https://robocader.com" is answered from the local files
  // here and Cloudflare is faked, so nothing reaches the real site or counter.
  const LIVE = "https://robocader.com";
  async function counted(url, referer) {
    const page = await browser.newPage();
    let loaded = 0, reported = 0;
    const blocked = [];
    page.on("console", (m) => /Content Security Policy/.test(m.text()) && /cloudflareinsights/.test(m.text()) && blocked.push(m.text()));
    await page.route(/supabase\.co/, (route) => route.fulfill({ contentType: "application/json", headers: CORS, body: "{}" }));
    await page.route(LIVE + "/**", (route) => {
      const file = path.join(ROOT, new URL(route.request().url()).pathname);
      return fs.existsSync(file) ? route.fulfill({ path: file, contentType: TYPES[path.extname(file)] }) : route.fulfill({ status: 404 });
    });
    await page.route("https://static.cloudflareinsights.com/**", (route) => { loaded++; return route.fulfill({
      contentType: "text/javascript", headers: CORS,
      body: 'if (JSON.parse(document.querySelector("script[data-cf-beacon]").dataset.cfBeacon).token) fetch("https://cloudflareinsights.com/cdn-cgi/rum", { method: "POST", body: "{}" });' }); });
    await page.route("https://cloudflareinsights.com/**", (route) => { reported++; return route.fulfill({ status: 204, headers: CORS }); });
    await page.goto(url, { referer });
    await page.waitForTimeout(1500);
    await page.close();
    return { loaded, reported, blocked: blocked.length };
  }
  for (const p of ["index", "technician-onboard", "client-dashboard", "terms-client", "terms-technician", "quotation-terms"]) {
    const r = await counted(`${LIVE}/${p}.html`);
    check(r.loaded === 1 && r.reported === 1 && !r.blocked, `visitor counter works on live ${p}.html`);
  }
  check((await counted(BASE + "/index.html")).loaded === 0, "visitor counter is off on test copies");
  check((await counted(LIVE + "/admin.html")).loaded === 0, "visitor counter is off on admin.html");
  check((await counted(LIVE + "/terms-client.html" + LINK)).loaded === 0, "visitor counter is off while a sign-in code is in the address");
  check((await counted(LIVE + "/terms-client.html", LIVE + "/confirm.html?token_hash=abc&type=email")).loaded === 0,
        "visitor counter is off right after an email link");
}

await browser.close();
server.close();
process.exit(failures ? 1 : 0);
