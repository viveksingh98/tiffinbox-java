// ev36 2026-12-08 = the S6 probe's cdp36.mjs (unit 36's browser rows) + env JVMLOG (CsrfFilter's 'Invalid CSRF token' lines counted per step,
// BLOCK (10)) + env AFTERGET=1 (after the steps, an authenticated GET /dashboard in the same tab: what it answers, BLOCK (9)) - harness, never TiffinBox's. Course 10 unit 09's cdp09.mjs form: node's own
// WebSocket over Chrome's DevTools protocol, nothing installed; Chrome is started and stopped by u36b.sh (sealed: S10.30 + S10.43 flags).
//   node cdp36.mjs DEVTOOLS_PORT TIFFIN_ORIGIN PWFILE AGED_WAIT_S STEP...      STEP = LABEL=URL (an attacker page that auto-submits)
// Asha signs in on TiffinBox's form (password from a 600 file); then each STEP's page is opened in the same tab. For every request to
// TIFFIN_ORIGIN the page causes: method, path, status, and - from Chrome's own Network.requestWillBeSentExtraInfo - whether JSESSIONID was
// ATTACHED or BLOCKED and Chrome's blocked / exemption reasons. A STEP label starting with "aged" first waits until AGED_WAIT_S seconds have
// passed since the sign-in's Set-Cookie (the wait IS the subject: Chrome's handling of a cookie with no SameSite by its age). Prints names,
// attributes, statuses and reasons only - never a cookie value, a CSRF value or the password.
import { readFileSync, existsSync } from 'node:fs';
const jvmlog = process.env.JVMLOG || '';
const ncsrf = () => jvmlog && existsSync(jvmlog) ? (readFileSync(jvmlog, 'utf8').match(/Invalid CSRF token/g) || []).length : -1;
const [port, origin, pwfile, agedWait, ...steps] = process.argv.slice(2);
const pw = readFileSync(pwfile, 'utf8').trim();
const sleep = ms => new Promise(r => setTimeout(r, ms));
let ver; for (let i = 0; i < 240 && !ver; i++) { try { ver = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json(); } catch { await sleep(250); } }
if (!ver) { console.error('no Chrome answered on 127.0.0.1:' + port); process.exit(2); }
const ws = new WebSocket(ver.webSocketDebuggerUrl); await new Promise((ok, no) => { ws.onopen = ok; ws.onerror = no; });
let id = 0; const pending = new Map(); let loads = 0; const byId = {}; let log = [];
const host = u => { try { const x = new URL(u); return x.origin === origin ? 'TB' + x.pathname : x.origin + x.pathname; } catch { return u; } };
ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id && pending.has(d.id)) { pending.get(d.id)(d); pending.delete(d.id); return; }
  const p = d.params || {};
  if (d.method === 'Page.loadEventFired') loads++;
  else if (d.method === 'Network.requestWillBeSent') {
    if (p.redirectResponse && byId[p.requestId]) byId[p.requestId].status = p.redirectResponse.status;
    if (p.request.url.endsWith('/favicon.ico')) return;
    const e = { url: p.request.url, method: p.request.method, status: '?', cookie: '(no extra info)' };
    byId[p.requestId] = e; log.push(e); }
  else if (d.method === 'Network.requestWillBeSentExtraInfo') {
    const e = byId[p.requestId]; if (!e) return;
    const js = (p.associatedCookies || []).filter(c => c.cookie && c.cookie.name === 'JSESSIONID');
    e.cookie = js.length === 0 ? 'JSESSIONID not in the store for this URL'
      : js.map(c => (c.blockedReasons && c.blockedReasons.length ? 'JSESSIONID BLOCKED ' + c.blockedReasons.join('+') : 'JSESSIONID ATTACHED') + (c.exemptionReason && c.exemptionReason !== 'None' ? ' (exemption ' + c.exemptionReason + ')' : '')).join('; '); }
  else if (d.method === 'Network.responseReceived') { const e = byId[p.requestId]; if (e) e.status = p.response.status; } };
const send = (method, params = {}, sessionId) => new Promise(r => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params, sessionId })); });
const targetId = (await send('Target.createTarget', { url: 'about:blank' })).result.targetId;
const { result: { sessionId: s } } = await send('Target.attachToTarget', { targetId, flatten: true });
for (const dm of ['Network.enable', 'Page.enable', 'Runtime.enable']) await send(dm, {}, s);
const ev = async e => (await send('Runtime.evaluate', { expression: e, returnByValue: true }, s)).result.result.value;
const settle = async n => { for (let i = 0; i < 120; i++) { if (loads > n && await ev('document.readyState') === 'complete') return true; await sleep(250); } return false; };
const where = async () => host(await ev('location.href'));
console.log('Chrome: ' + ver.Browser.replace('HeadlessChrome', 'Chrome (headless)') + ' · TiffinBox at ' + origin.replace(/:\d+$/, ':<port>'));
let n = loads; log = []; await send('Page.navigate', { url: origin + '/login' }, s); await settle(n); await sleep(300);
n = loads;
const hasForm = await ev(`!!document.querySelector('form[action="/login"] #username')`);
console.log(`[sign-in] GET /login: ${log.filter(e => e.url.startsWith(origin)).map(e => e.method + ' ' + host(e.url) + ' ' + e.status).join(' -> ')} · Spring Security's sign-in form on the page: ${hasForm}`);
log = [];
// with no form on the page (measured: the CSRF-off copy's /login answers 500), the same POST /login is sent from a form the probe writes into the
// TiffinBox page itself (same origin): username, password, and _csrf only if the page carries one
await ev(hasForm ? `document.querySelector('#username').value='Asha'; document.querySelector('#password').value=${JSON.stringify(pw)}; document.querySelector('form[action="/login"] button[type=submit]').click(); 1`
  : `(() => { const f = document.createElement('form'); f.method = 'post'; f.action = '/login';
      for (const [k, v] of [['username', 'Asha'], ['password', ${JSON.stringify(pw)}]]) { const i = document.createElement('input'); i.type = 'hidden'; i.name = k; i.value = v; f.appendChild(i); }
      document.body.appendChild(f); f.submit(); return 1; })()`);
await settle(n); await sleep(500); const signedAt = Date.now();
const ck = (await send('Network.getCookies', { urls: [origin] }, s)).result.cookies.find(c => c.name === 'JSESSIONID');
console.log(`[sign-in] Asha signs in (${hasForm ? "Spring Security's form" : 'a form the probe writes, same origin'}): ${log.filter(e => e.url.startsWith(origin)).map(e => e.method + ' ' + host(e.url) + ' ' + e.status).join(' -> ')} · lands on ${await where()}`);
console.log(`[sign-in] JSESSIONID in Chrome's store: ${ck ? `HttpOnly ${ck.httpOnly} · Secure ${ck.secure} · SameSite ${ck.sameSite || '(none set)'} · session-only ${ck.session} · value ${ck.value.length} chars` : 'ABSENT'}`);
for (const st of steps) {
  const [label, url] = [st.slice(0, st.indexOf('=')), st.slice(st.indexOf('=') + 1)];
  if (label.startsWith('aged')) { const left = Number(agedWait) * 1000 - (Date.now() - signedAt); if (left > 0) { console.log(`[${label}] waiting until ${agedWait} s after the sign-in (the subject: the cookie's age)`); await sleep(left); } }
  n = loads; log = []; const c0 = ncsrf();
  await send('Page.navigate', { url }, s);
  for (let i = 0; i < 60; i++) { await sleep(250); if (loads > n + 1 && await ev('document.readyState') === 'complete') break; }
  await sleep(800);
  const age = Math.round((Date.now() - signedAt) / 1000);
  console.log(`[${label}] the attacker page ${host(url).replace(/:\d+\//, ':<port>/')} (the cookie ${age >= Number(agedWait) ? 'older' : 'younger'} than ${agedWait} s at the post)`);
  for (const e of log.filter(e => e.url.startsWith(origin))) console.log(`[${label}]   ${e.method} ${host(e.url)} -> ${e.status} · ${e.cookie}`);
  console.log(`[${label}]   lands on ${(await where()).replace(/:\d+\//, ':<port>/')}`);
  if (jvmlog) console.log(`[${label}]   CsrfFilter 'Invalid CSRF token' lines written during this step: ${ncsrf() - c0}`);
  const now = (await send('Network.getCookies', { urls: [origin] }, s)).result.cookies.find(c => c.name === 'JSESSIONID');
  console.log(`[${label}]   JSESSIONID in the store is still the sign-in's: ${ck && now ? now.value === ck.value : 'n/a'}`);
}
if (process.env.AFTERGET === '1') {
  n = loads; log = [];
  await send('Page.navigate', { url: origin + '/dashboard' }, s); await settle(n); await sleep(500);
  console.log(`[after] an authenticated GET /dashboard in the same tab: ${log.filter(e => e.url.startsWith(origin)).map(e => e.method + ' ' + host(e.url) + ' ' + e.status + ' · ' + e.cookie).join(' -> ')} · lands on ${await where()}`);
}
await send('Browser.close'); ws.close();
