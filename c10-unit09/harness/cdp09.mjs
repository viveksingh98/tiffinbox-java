// c10-unit09's harness, never TiffinBox's: the whole browser flow in a sealed headless Chrome over its DevTools protocol - node's own
// WebSocket, nothing installed (Course 6 U23's cdp.mjs form; Chrome is started and stopped by receipts.sh, with a profile of its own).
//   node harness/cdp09.mjs DEVTOOLS_PORT ORIGIN PWFILE
// Prints names, attributes, lengths, field counts and booleans only: a cookie value, a session id, a CSRF value or the password is
// never printed - two values are compared here, in memory, and only "true" / "false" leaves. The password is read from a 600 file.
// Three visitors: A (Chrome's default context) signs in with remember-me ticked and later logs out; B (a new browser context - no
// cookies, no session) is given ONLY A's remember-me cookie; C (another new context) is given that cookie with one hex character of
// its decoded SIGNATURE changed, re-encoded (name, expiry, algorithm untouched).
import { readFileSync } from 'node:fs';
const [port, origin, pwfile] = process.argv.slice(2);
const pw = readFileSync(pwfile, 'utf8').trim();
const sleep = ms => new Promise(r => setTimeout(r, ms));
let ver; for (let i = 0; i < 240 && !ver; i++) { try { ver = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json(); } catch { await sleep(250); } }
if (!ver) { console.error('no Chrome answered on 127.0.0.1:' + port); process.exit(2); }
const ws = new WebSocket(ver.webSocketDebuggerUrl); await new Promise((ok, no) => { ws.onopen = ok; ws.onerror = no; });
let id = 0; const pending = new Map(); const loads = {}; const reqs = {};
const P = u => { const x = new URL(u); return x.origin === origin ? x.pathname + x.search : x.origin + ' (another host)'; };
ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id && pending.has(d.id)) { pending.get(d.id)(d); pending.delete(d.id); return; }
  const s = d.sessionId; if (!s) return;
  if (d.method === 'Page.loadEventFired') loads[s] = (loads[s] || 0) + 1;
  else if (d.method === 'Network.requestWillBeSent' && !d.params.request.url.endsWith('/favicon.ico')) {
    const r = d.params.request; let line = `${r.method} ${P(r.url)}${d.params.redirectResponse ? ' (after ' + d.params.redirectResponse.status + ')' : ''}`;
    if (r.method === 'POST' && r.postData !== undefined) line += ' [form fields: ' + [...new URLSearchParams(r.postData).keys()].join(', ') + ']';
    (reqs[s] = reqs[s] || []).push(line); } };
const send = (method, params = {}, sessionId) => new Promise(r => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params, sessionId })); });
async function visitor(contextId) {
  const targetId = (await send('Target.createTarget', contextId ? { url: 'about:blank', browserContextId: contextId } : { url: 'about:blank' })).result.targetId;
  const { result: { sessionId: s } } = await send('Target.attachToTarget', { targetId, flatten: true });
  for (const d of ['Network.enable', 'Page.enable', 'Runtime.enable']) await send(d, {}, s);
  const ev = async e => (await send('Runtime.evaluate', { expression: e, returnByValue: true }, s)).result.result.value;
  const settle = async n => { for (let i = 0; i < 160; i++) { if ((loads[s] || 0) > n && await ev('document.readyState') === 'complete') return true; await sleep(250); } return false; };
  const go = async url => { const n = loads[s] || 0; reqs[s] = []; await send('Page.navigate', { url }, s); await settle(n); await sleep(300); };
  const click = async js => { const n = loads[s] || 0; reqs[s] = []; await ev(js); await settle(n); await sleep(500); };
  const cookies = async () => (await send('Network.getCookies', { urls: [origin] }, s)).result.cookies;
  const setCookie = async (name, value) => (await send('Network.setCookie', { name, value, url: origin + '/', httpOnly: true }, s)).result.success;
  return { s, ev, go, click, cookies, setCookie, chain: () => (reqs[s] || []).join(' → '), where: () => ev('location.pathname + location.search') };
}
const attrs = c => `HttpOnly ${c.httpOnly} · Secure ${c.secure} · SameSite ${c.sameSite || '(none set)'} · session-only ${c.session} · path ${c.path} · value ${c.value.length} chars`;
const names = cs => cs.map(c => c.name).sort().join(', ') || 'none';
const shape = v => { let raw; try { raw = Buffer.from(v, 'base64').toString('utf8'); } catch { return 'not base64'; }
  const f = raw.split(':');
  return `base64 (standard alphabet${/[^A-Za-z0-9+/=]/.test(v) ? ' - NO' : ''}), ${v.length} chars, no padding ${!v.endsWith('=')} · decoded: ${f.length} fields = name '${f[0]}' · expiry ${/^\d{13}$/.test(f[1]) ? 'present (13 digits, epoch ms)' : 'NOT 13 digits'} · algorithm '${f[2]}' · signature ${/^[0-9a-f]{64}$/.test(f[3] || '') ? '64 hex characters' : 'NOT 64 hex'}`; };
const who = async v => { await v.go(origin + '/probe/whoami'); return (await v.ev('document.body.innerText')).trim(); };

console.log('Chrome: ' + ver.Browser.replace('HeadlessChrome', 'Chrome (headless)'));
// ---- A: the page, the browser's own POST, the cookies in Chrome's store
const A = await visitor();
await A.go(origin + '/dashboard');
console.log(`[A] anonymous GET /dashboard: ${A.chain()} · lands on ${await A.where()} · title '${await A.ev('document.title')}'`);
console.log(`[A] the sign-in form's fields: ${await A.ev(`[...document.querySelectorAll('form[action="/login"] input')].map(i => i.name + ':' + i.type).join(', ')`)}`);
console.log(`[A] the hidden _csrf field: ${await A.ev(`(() => { const i = document.querySelector('form[action="/login"] input[name=_csrf]'); return i ? 'present, ' + i.value.length + ' chars' : 'absent'; })()`)} (value never printed)`);
console.log(`[A] another host named by the page (src / href off ${'127.0.0.1'}): ${await A.ev(`[...document.querySelectorAll('[src],[href]')].map(e => e.src || e.href).filter(u => /^https?:/.test(u) && new URL(u).hostname !== '127.0.0.1').length`)}`);
const before = (await A.cookies()).find(c => c.name === 'JSESSIONID');
console.log(`[A] Chrome's store before sign-in: ${names(await A.cookies())}${before ? ' · JSESSIONID ' + attrs(before) : ''}`);
await A.click(`document.querySelector('#username').value = 'Asha'; document.querySelector('#password').value = ${JSON.stringify(pw)};
  document.querySelector('input[name="remember-me"]').checked = true; document.querySelector('form[action="/login"] button[type=submit]').click(); 1`);
console.log(`[A] remember-me ticked, Sign in clicked: ${A.chain()} · lands on ${await A.where()}`);
const after = await A.cookies(); const sid = after.find(c => c.name === 'JSESSIONID'), rm = after.find(c => c.name === 'remember-me');
console.log(`[A] Chrome's store after sign-in: ${names(after)}`);
if (sid) console.log(`[A]   JSESSIONID: ${attrs(sid)}`);
if (rm) console.log(`[A]   remember-me: ${attrs(rm)} · expires: ${rm.expires > 0 ? 'present (a persistent cookie)' : 'absent'}`);
console.log(`[A] the session id changed at sign-in: ${before && sid ? before.value !== sid.value : 'n/a'}`);
if (!rm) { console.log('[A] no remember-me cookie - the rest of the flow cannot run'); await send('Browser.close'); process.exit(1); }
console.log(`[A] the remember-me cookie, by shape: ${shape(rm.value)}`);
console.log(`[A] GET /probe/whoami: ${await who(A)}`);
// ---- B: a new browser context, only the remember-me cookie
const B = await visitor((await send('Target.createBrowserContext')).result.browserContextId);
console.log(`[B] a new browser context: Chrome's store ${names(await B.cookies())} · remember-me set from A's value: ${await B.setCookie('remember-me', rm.value)} · store now ${names(await B.cookies())}`);
await B.go(origin + '/dashboard');
console.log(`[B] GET /dashboard: ${B.chain()} · lands on ${await B.where()} · title '${await B.ev('document.title')}'`);
const bc = await B.cookies(); const bs = bc.find(c => c.name === 'JSESSIONID');
console.log(`[B] Chrome's store after it: ${names(bc)} · a session id of its own, not A's: ${bs ? bs.value !== sid.value : 'no session'}`);
console.log(`[B] GET /probe/whoami: ${await who(B)}`);
// ---- C: another new context, the signature changed
const raw = Buffer.from(rm.value, 'base64').toString('utf8').split(':');
const sig = raw[3].slice(0, 63) + (raw[3][63] === '0' ? '1' : '0');
const forged = Buffer.from([raw[0], raw[1], raw[2], sig].join(':'), 'utf8').toString('base64').replace(/=+$/, '');
const fd = Buffer.from(forged, 'base64').toString('utf8').split(':');
console.log(`[C] the forged value: name, expiry, algorithm as A's ${fd[0] === raw[0] && fd[1] === raw[1] && fd[2] === raw[2]} · signature differs in ${[...fd[3]].filter((ch, i) => ch !== raw[3][i]).length} of 64 characters · length ${forged.length}`);
const C = await visitor((await send('Target.createBrowserContext')).result.browserContextId);
console.log(`[C] a new browser context, the forged remember-me set: ${await C.setCookie('remember-me', forged)} · store ${names(await C.cookies())}`);
await C.go(origin + '/dashboard');
console.log(`[C] GET /dashboard: ${C.chain()} · lands on ${await C.where()} · title '${await C.ev('document.title')}'`);
console.log(`[C] Chrome's store after it: ${names(await C.cookies())} (remember-me cleared: ${!(await C.cookies()).some(c => c.name === 'remember-me')})`);
// ---- A: logout - the page, the button, what Chrome keeps
await A.go(origin + '/logout');
console.log(`[A] GET /logout: ${A.chain()} · lands on ${await A.where()} · title '${await A.ev('document.title')}' · its form posts to ${await A.ev(`(() => { const f = document.querySelector('form'); return f ? f.method.toUpperCase() + ' ' + new URL(f.action).pathname + ' with fields ' + [...f.querySelectorAll('input')].map(i => i.name + ':' + i.type).join(', ') : 'no form'; })()`)}`);
console.log(`[A] after GET /logout, still signed in: ${(await who(A)).includes('"name":"Asha"')}`);
await A.go(origin + '/logout');
await A.click(`document.querySelector('form button[type=submit]').click(); 1`);
console.log(`[A] Log Out clicked: ${A.chain()} · lands on ${await A.where()}`);
const ac = await A.cookies(); const as = ac.find(c => c.name === 'JSESSIONID');
console.log(`[A] Chrome's store after logout: ${names(ac)} · the session id is the signed-in one: ${as ? as.value === sid.value : 'no session'}`);
await A.go(origin + '/dashboard');
console.log(`[A] GET /dashboard after logout: ${A.chain()} · lands on ${await A.where()}`);
await send('Browser.close'); ws.close();
