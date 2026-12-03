// c10-unit17's harness, never TiffinBox's: the two-JVM walk in a sealed headless Chrome over its DevTools protocol - node's own WebSocket,
// nothing installed (c10-unit09/harness/cdp09.mjs's form; Chrome is started and stopped by receipts.sh, with a profile of its own).
//   node harness/cdp17.mjs DEVTOOLS_PORT ORIGIN1 ORIGIN2 PWFILE
// Prints names, attributes, lengths, statuses and booleans only: a cookie value, a session id, a CSRF value or the password is never
// printed - values are compared here, in memory, and only "true" / "false" leaves. The password is read from a 600 file.
// A (Chrome's default context) signs in on JVM 1's page, then opens JVM 2 in the same browser; B (a new browser context - no cookies) opens
// JVM 2 as the control; A logs out on JVM 2 and opens JVM 1 again.
import { readFileSync } from 'node:fs';
const [port, o1, o2, pwfile] = process.argv.slice(2);
const pw = readFileSync(pwfile, 'utf8').trim();
const sleep = ms => new Promise(r => setTimeout(r, ms));
let ver; for (let i = 0; i < 240 && !ver; i++) { try { ver = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json(); } catch { await sleep(250); } }
if (!ver) { console.error('no Chrome answered on 127.0.0.1:' + port); process.exit(2); }
const ws = new WebSocket(ver.webSocketDebuggerUrl); await new Promise((ok, no) => { ws.onopen = ok; ws.onerror = no; });
let id = 0; const pending = new Map(); const loads = {}; const reqs = {};
const P = u => { const x = new URL(u); return (x.origin === o1 ? 'JVM 1 ' : x.origin === o2 ? 'JVM 2 ' : x.origin + ' (another host) ') + x.pathname + x.search; };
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
  const cookies = async () => (await send('Network.getAllCookies', {}, s)).result.cookies;
  return { s, ev, go, click, cookies, chain: () => (reqs[s] || []).join(' → '), where: () => ev('location.port === "' + new URL(o1).port + '" ? "JVM 1 " + location.pathname + location.search : location.port === "' + new URL(o2).port + '" ? "JVM 2 " + location.pathname + location.search : location.href') };
}
const attrs = c => `domain ${c.domain} · HttpOnly ${c.httpOnly} · Secure ${c.secure} · SameSite ${c.sameSite || '(none set)'} · session-only ${c.session} · path ${c.path} · value ${c.value.length} chars`;
const names = cs => cs.map(c => c.name).sort().join(', ') || 'none';
const body = async v => (await v.ev('document.body.innerText')).trim();
const md = t => (t.match(/session-md5=([0-9a-f]+)/) || [])[1];

console.log('Chrome: ' + ver.Browser.replace('HeadlessChrome', 'Chrome (headless)'));
const A = await visitor();
await A.go(o1 + '/dashboard');
console.log(`[A] anonymous GET JVM 1 /dashboard: ${A.chain()} · lands on ${await A.where()}`);
await A.click(`document.querySelector('#username').value = 'Asha'; document.querySelector('#password').value = ${JSON.stringify(pw)};
  document.querySelector('form[action="/login"] button[type=submit]').click(); 1`);
console.log(`[A] Sign in clicked on JVM 1's page: ${A.chain()} · lands on ${await A.where()}`);
const ac = await A.cookies(); const sc = ac.find(c => c.name === 'SESSION');
console.log(`[A] Chrome's store after sign-in: ${names(ac)}${sc ? ' · SESSION: ' + attrs(sc) : ''}`);
await A.go(o1 + '/read17/whoami'); const w1 = await body(A);
console.log(`[A] JVM 1 /read17/whoami: ${A.chain()} · ${w1}`);
await A.go(o2 + '/read17/whoami'); const w2 = await body(A);
console.log(`[A] JVM 2 /read17/whoami (the same browser, nothing copied by hand): ${A.chain()} · ${w2}`);
console.log(`[A] the same session at both JVMs: ${!!md(w1) && md(w1) === md(w2)} · Chrome sent the one SESSION cookie to both ports: ${(await A.cookies()).filter(c => c.name === 'SESSION').length === 1}`);
const B = await visitor((await send('Target.createBrowserContext')).result.browserContextId);
await B.go(o2 + '/read17/whoami');
console.log(`[B] control - a new browser context (store: none before), JVM 2 /read17/whoami: ${B.chain()} · lands on ${await B.where()}`);
await A.go(o2 + '/logout');
await A.click(`document.querySelector('form button[type=submit]').click(); 1`);
console.log(`[A] Log Out clicked on JVM 2's page: ${A.chain()} · lands on ${await A.where()}`);
await A.go(o1 + '/read17/whoami');
console.log(`[A] JVM 1 /read17/whoami after that: ${A.chain()} · lands on ${await A.where()}`);
await send('Browser.close'); ws.close();
