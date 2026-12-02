// c10-unit12's harness, never TiffinBox's: the code page in a sealed headless Chrome over its DevTools protocol - node's own WebSocket,
// nothing installed (c10-unit09's cdp09.mjs form; Chrome is started and stopped by receipts.sh, with a profile of its own).
//   node harness/cdp12.mjs DEVTOOLS_PORT ORIGIN PWFILE CODEFILE
// Prints names, statuses, paths, field names and booleans only: the password and the code are read from 600 files and typed into the
// page by the browser itself (never printed, never on a command line); a session id is compared in memory and only "true" / "false"
// leaves. A (Chrome's default context): the owner's Actuator anonymously -> the sign-in page; the browser's own POST /login with
// remember-me ticked -> the saved request -> the code page; the browser's own POST /login/totp -> the Actuator. B (a new browser context,
// ONLY A's remember-me cookie): the Actuator -> the sign-in page (the password factor is missing first).
import { readFileSync } from 'node:fs';
const [port, origin, pwfile, codefile] = process.argv.slice(2);
const pw = readFileSync(pwfile, 'utf8').trim(); const code = readFileSync(codefile, 'utf8').trim();
const sleep = ms => new Promise(r => setTimeout(r, ms));
let ver; for (let i = 0; i < 240 && !ver; i++) { try { ver = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json(); } catch { await sleep(250); } }
if (!ver) { console.error('no Chrome answered on 127.0.0.1:' + port); process.exit(2); }
const ws = new WebSocket(ver.webSocketDebuggerUrl); await new Promise((ok, no) => { ws.onopen = ok; ws.onerror = no; });
let id = 0; const pending = new Map(); const loads = {}; const reqs = {}; const stat = {};
const P = u => { const x = new URL(u); return x.origin === origin ? x.pathname + x.search : x.origin + ' (another host)'; };
ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id && pending.has(d.id)) { pending.get(d.id)(d); pending.delete(d.id); return; }
  const s = d.sessionId; if (!s) return;
  if (d.method === 'Page.loadEventFired') loads[s] = (loads[s] || 0) + 1;
  else if (d.method === 'Network.responseReceived' && d.params.type === 'Document') stat[s] = d.params.response.status;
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
  return { s, ev, go, click, cookies, setCookie, chain: () => (reqs[s] || []).join(' → '), where: () => ev('location.pathname + location.search'), status: () => stat[s] };
}
const names = cs => cs.map(c => c.name).sort().join(', ') || 'none';
console.log('Chrome: ' + ver.Browser.replace('HeadlessChrome', 'Chrome (headless)'));
const A = await visitor();
await A.go(origin + '/actuator/prometheus');
console.log(`[A] anonymous GET /actuator/prometheus: ${A.chain()} · lands on ${await A.where()}`);
await A.click(`document.querySelector('#username').value = 'Asha'; document.querySelector('#password').value = ${JSON.stringify(pw)};
  document.querySelector('input[name="remember-me"]').checked = true; document.querySelector('form[action="/login"] button[type=submit]').click(); 1`);
console.log(`[A] the password typed, remember-me ticked, Sign in clicked: ${A.chain()} · lands on ${await A.where()} · status ${A.status()} · title '${await A.ev('document.title')}'`);
console.log(`[A] the code page's form: ${await A.ev(`(() => { const f = document.querySelector('form'); return f ? f.method.toUpperCase() + ' ' + new URL(f.action).pathname + ' fields ' + [...f.querySelectorAll('input')].map(i => i.name + ':' + i.type).join(', ') : 'no form'; })()`)} · the code field's autocomplete '${await A.ev(`document.querySelector('input[name=code]').autocomplete`)}' · the hidden _csrf: ${await A.ev(`(() => { const i = document.querySelector('input[name=_csrf]'); return i ? 'present, ' + i.value.length + ' chars' : 'absent'; })()`)} (value never printed)`);
console.log(`[A] another host named by the code page (src / href off 127.0.0.1): ${await A.ev(`[...document.querySelectorAll('[src],[href]')].map(e => e.src || e.href).filter(u => /^https?:/.test(u) && new URL(u).hostname !== '127.0.0.1').length`)}`);
const sid0 = (await A.cookies()).find(c => c.name === 'JSESSIONID');
console.log(`[A] Chrome's store on the code page: ${names(await A.cookies())}`);
await A.click(`document.querySelector('input[name=code]').value = ${JSON.stringify(code)}; document.querySelector('form button[type=submit]').click(); 1`);
console.log(`[A] the authenticator's code typed (<6 digits>), Verify clicked: ${A.chain()} · lands on ${await A.where()} · status ${A.status()}`);
console.log(`[A] the page holds Prometheus text ('# TYPE' present): ${await A.ev(`document.body.innerText.includes('# TYPE')`)}`);
const sid1 = (await A.cookies()).find(c => c.name === 'JSESSIONID');
console.log(`[A] the session id changed at the code step: ${sid0 && sid1 ? sid0.value !== sid1.value : 'n/a'}`);
await A.go(origin + '/revenue');
console.log(`[A] GET /revenue: ${A.chain()} · lands on ${await A.where()} · status ${A.status()}`);
const rm = (await A.cookies()).find(c => c.name === 'remember-me');
if (!rm) { console.log('[A] no remember-me cookie - B cannot run'); await send('Browser.close'); process.exit(1); }
const B = await visitor((await send('Target.createBrowserContext')).result.browserContextId);
console.log(`[B] a new browser context: Chrome's store ${names(await B.cookies())} · remember-me set from A's value: ${await B.setCookie('remember-me', rm.value)}`);
await B.go(origin + '/revenue');
console.log(`[B] GET /revenue (the cookie alone): ${B.chain()} · lands on ${await B.where()} · status ${B.status()}`);
await B.go(origin + '/actuator/prometheus');
console.log(`[B] GET /actuator/prometheus (the cookie alone - no password factor): ${B.chain()} · lands on ${await B.where()} · title '${await B.ev('document.title')}'`);
await send('Browser.close'); ws.close();
