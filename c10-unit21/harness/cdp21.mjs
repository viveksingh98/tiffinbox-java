// c10-unit21's harness, never TiffinBox's: the front channel in a SEALED headless Chrome, read off its DevTools protocol's network events (what
// the browser's network tab lists) - node's own WebSocket, nothing installed (c10-unit17/harness/cdp17.mjs's form; Chrome is started and stopped
// by receipts.sh with a profile of its own, a dead proxy and a resolver that maps every name but 127.0.0.1 / localhost to NOTFOUND).
//   node harness/cdp21.mjs DEVTOOLS_PORT TIFFINBOX_ORIGIN KEYCLOAK_ORIGIN PWFILE
// Prints methods, hosts, paths, query parameter NAMES (a value only for the names that carry no secret - response_type, client_id, scope,
// redirect_uri, code_challenge_method, iss - every other one as <its length>), form field NAMES, statuses, cookie NAMES. A code, state, nonce,
// challenge, session id, cookie value or the password never leaves this process; the password is read from a 600 file.
import { readFileSync } from 'node:fs';
const [port, tb, kc, pwfile] = process.argv.slice(2);
const pw = readFileSync(pwfile, 'utf8').trim();
const sleep = ms => new Promise(r => setTimeout(r, ms));
let ver; for (let i = 0; i < 240 && !ver; i++) { try { ver = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json(); } catch { await sleep(250); } }
if (!ver) { console.error('no Chrome answered on 127.0.0.1:' + port); process.exit(2); }
const ws = new WebSocket(ver.webSocketDebuggerUrl); await new Promise((ok, no) => { ws.onopen = ok; ws.onerror = no; });
const SAFE = new Set(['response_type', 'client_id', 'scope', 'redirect_uri', 'code_challenge_method', 'iss', 'error']);
const host = o => o === tb ? 'TiffinBox' : o === kc ? 'Keycloak' : o + ' (another host)';
const shape = u => { const x = new URL(u); const q = [...x.searchParams.entries()].map(([k, v]) => SAFE.has(k) ? `${k}=${v}` : `${k}=<${v.length}>`);
  return `${host(x.origin)} ${x.pathname}${q.length ? ' ? ' + q.join(' ') : ''}`; };
let id = 0; const pending = new Map(); const loads = {}; const reqs = {}; let other = 0;
ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id && pending.has(d.id)) { pending.get(d.id)(d); pending.delete(d.id); return; }
  const s = d.sessionId; if (!s) return;
  if (d.method === 'Page.loadEventFired') loads[s] = (loads[s] || 0) + 1;
  else if (d.method === 'Network.requestWillBeSent') {
    const r = d.params.request; const x = new URL(r.url);
    if (x.origin !== tb && x.origin !== kc) { other++; return; }
    if (d.params.type !== 'Document') return;   // the page loads and their redirects (scripts, styles and images counted apart)
    let line = `${r.method} ${shape(r.url)}${d.params.redirectResponse ? ' (after ' + d.params.redirectResponse.status + ')' : ''}`;
    if (r.method === 'POST' && r.postData !== undefined) line += ' [form fields: ' + [...new URLSearchParams(r.postData).keys()].join(', ') + ']';
    (reqs[s] = reqs[s] || []).push(line); } };
const send = (method, params = {}, sessionId) => new Promise(r => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params, sessionId })); });
const targetId = (await send('Target.createTarget', { url: 'about:blank' })).result.targetId;
const { result: { sessionId: s } } = await send('Target.attachToTarget', { targetId, flatten: true });
for (const c of ['Network.enable', 'Page.enable', 'Runtime.enable']) await send(c, {}, s);
const ev = async e => (await send('Runtime.evaluate', { expression: e, returnByValue: true }, s)).result.result.value;
const settle = async n => { for (let i = 0; i < 160; i++) { if ((loads[s] || 0) > n && await ev('document.readyState') === 'complete') return true; await sleep(250); } return false; };
const go = async url => { const n = loads[s] || 0; reqs[s] = []; await send('Page.navigate', { url }, s); await settle(n); await sleep(300); };
const click = async js => { const n = loads[s] || 0; reqs[s] = []; await ev(js); await settle(n); await sleep(700); };
const where = async () => shape(await ev('location.href'));
const store = async () => { const cs = (await send('Network.getAllCookies', {}, s)).result.cookies; return cs.map(c => c.name + (c.path.startsWith('/realms') ? ' (Keycloak path ' + c.path + ')' : '')).sort().join(', ') || 'none'; };

console.log('Chrome: ' + ver.Browser.replace('HeadlessChrome', 'Chrome (headless)').replace(/\/[0-9.]+$/, '/<version>'));
await go(tb + '/login');
console.log(`[1] GET TiffinBox /login: ${reqs[s].join(' → ')} · the page's provider link: ${await ev(`[...document.querySelectorAll('a[href^="/oauth2/authorization/"]')].map(a => a.getAttribute('href') + ' "' + a.textContent.trim() + '"').join(', ') || 'none'`)}`);
await click(`document.querySelector('a[href="/oauth2/authorization/keycloak"]').click(); 1`);
console.log(`[2] the link clicked - the network tab, in order:`); for (const l of reqs[s]) console.log('    ' + l);
console.log(`    lands on ${await where()} · title "${await ev('document.title')}" · password field: ${await ev('!!document.querySelector("#password")')}`);
await click(`document.querySelector('#username').value = 'asha'; document.querySelector('#password').value = ${JSON.stringify(pw)}; document.querySelector('#kc-form-login').requestSubmit ? document.querySelector('#kc-form-login').requestSubmit() : document.querySelector('#kc-form-login').submit(); 1`);
console.log(`[3] Keycloak's Sign In submitted - the network tab, in order:`); for (const l of reqs[s]) console.log('    ' + l);
console.log(`    lands on ${await where()} · HTTP status of the page: ${await ev('performance.getEntriesByType("navigation")[0]?.responseStatus ?? "n/a"')}`);
console.log(`[4] Chrome's cookie store after the sign-in (names): ${await store()}`);
await go(tb + '/customers/new');
console.log(`[5] GET TiffinBox /customers/new in the same browser: ${reqs[s].join(' → ')} · lands on ${await where()} · status ${await ev('performance.getEntriesByType("navigation")[0]?.responseStatus ?? "n/a"')}`);
console.log(`[6] requests to any host other than TiffinBox and Keycloak: ${other}`);
ws.close(); process.exit(0);
