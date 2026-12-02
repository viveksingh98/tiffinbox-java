// c10-unit13's harness, never TiffinBox's: passkeys in a sealed headless Chrome over its DevTools protocol, against DevTools' VIRTUAL
// AUTHENTICATOR - a TEST DEVICE (ctap2, internal transport, resident keys, user verification simulated), never a phone or a security key.
// node's own WebSocket, nothing installed (c10-unit12's cdp12.mjs form; Chrome is started and stopped by the caller, a profile of its own).
//   node harness/cdp13.mjs walk     DEVTOOLS_PORT ORIGIN PWFILE TOTPJ TOTPSECRET RUNVALDIR SIGDIR
//   node harness/cdp13.mjs register DEVTOOLS_PORT PWFILE RUNVALDIR ORIGIN [ORIGIN...]
// walk: Asha signs in with her password (typed by the page from a 600 file), registers a passkey on Spring Security's default page,
// logs out, signs in with the passkey (no password typed), reads /probe/whoami, /revenue and /actuator/prometheus (RED #168: what the
// Actuator answers to a passkey session, its exact Location); then what it takes to get in (the password on the page it lands on, then
// unit 12's code from the anchor's scripts/TotpCode.java - in memory, typed by the page, never printed); then waits for the caller to
// RESTART TiffinBox (SIGDIR/phase1 -> SIGDIR/restarted) and tries the same passkey against the new JVM (the store is in memory).
// register: for each ORIGIN, a password sign-in and a registration attempt; prints what the page says and what the authenticator holds;
// exit 0 only when a credential was registered whose rpId is localhost.
// Printed: names, statuses, paths, field names, counts, lengths and booleans only. A credential id, a user handle, a challenge, a public
// key, a session id, a CSRF value, a password or a code never leaves this process: the credential id and user handle are written to
// 600 files under RUNVALDIR (the secrets gate's run values, deleted at exit) and printed as <credential> + length.
import { readFileSync, writeFileSync, existsSync, mkdirSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
const mode = process.argv[2]; const port = process.argv[3];
const sleep = ms => new Promise(r => setTimeout(r, ms));
let ver; for (let i = 0; i < 240 && !ver; i++) { try { ver = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json(); } catch { await sleep(250); } }
if (!ver) { console.error('no Chrome answered on 127.0.0.1:' + port); process.exit(2); }
const ws = new WebSocket(ver.webSocketDebuggerUrl); await new Promise((ok, no) => { ws.onopen = ok; ws.onerror = no; });
let id = 0; const pending = new Map(); const loads = {}; const reqs = {}; const stat = {}; const all = []; const locs = {};
ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id && pending.has(d.id)) { pending.get(d.id)(d); pending.delete(d.id); return; }
  const s = d.sessionId; if (!s) return;
  if (d.method === 'Page.loadEventFired') loads[s] = (loads[s] || 0) + 1;
  else if (d.method === 'Network.responseReceived' && d.params.type === 'Document') stat[s] = d.params.response.status;
  else if (d.method === 'Network.requestWillBeSent') {
    const r = d.params.request; all.push(new URL(r.url).host);
    if (r.url.endsWith('/favicon.ico')) return;
    const rr = d.params.redirectResponse; if (rr) { const h = Object.fromEntries(Object.entries(rr.headers || {}).map(([k, v]) => [k.toLowerCase(), v])); (locs[s] = locs[s] || []).push(h.location || ''); }
    let line = `${r.method} ${P(r.url)}${rr ? ' (after ' + rr.status + ')' : ''}`;
    if (r.method === 'POST' && r.postData !== undefined && /x-www-form-urlencoded/i.test(Object.entries(r.headers || {}).map(([k, v]) => k + ':' + v).join(' '))) line += ' [form fields: ' + [...new URLSearchParams(r.postData).keys()].join(', ') + ']';
    else if (r.method === 'POST' && r.hasPostData) line += ' [a body]';
    (reqs[s] = reqs[s] || []).push(line); } };
let ORIGIN = '';
const P = u => { const x = new URL(u); return x.origin === ORIGIN ? x.pathname + x.search : (x.hostname === '127.0.0.1' || x.hostname === 'localhost' ? x.host.replace(/:\d+$/, ':<port>') + x.pathname + x.search : x.origin + ' (another host)'); };
const send = (method, params = {}, sessionId) => new Promise(r => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params, sessionId })); });
async function visitor() {
  const targetId = (await send('Target.createTarget', { url: 'about:blank' })).result.targetId;
  const { result: { sessionId: s } } = await send('Target.attachToTarget', { targetId, flatten: true });
  for (const d of ['Network.enable', 'Page.enable', 'Runtime.enable']) await send(d, {}, s);
  const ev = async e => { const r = await send('Runtime.evaluate', { expression: e, returnByValue: true, awaitPromise: true }, s); return r.result.exceptionDetails ? 'EXCEPTION' : r.result.result.value; };
  const settle = async n => { for (let i = 0; i < 160; i++) { if ((loads[s] || 0) > n && await ev('document.readyState') === 'complete') return true; await sleep(250); } return false; };
  const go = async url => { const n = loads[s] || 0; reqs[s] = []; locs[s] = []; await send('Page.navigate', { url }, s); await settle(n); await sleep(300); };
  const click = async (js, extra = 500) => { const n = loads[s] || 0; reqs[s] = []; locs[s] = []; await ev(js); await settle(n); await sleep(extra); };
  return { s, ev, go, click, chain: () => (reqs[s] || []).join(' → '), locations: () => (locs[s] || []).map(l => l.replace(/(127\.0\.0\.1|localhost):\d+/, '$1:<port>')),
           where: () => ev('location.pathname + location.search'), status: () => stat[s] };
}
const V = await visitor();
await send('WebAuthn.enable', { enableUI: false }, V.s);
const va = await send('WebAuthn.addVirtualAuthenticator', { options: { protocol: 'ctap2', transport: 'internal', hasResidentKey: true, hasUserVerification: true, isUserVerified: true, automaticPresenceSimulation: true } }, V.s);
const auth = va.result && va.result.authenticatorId;
console.log('Chrome: ' + ver.Browser.replace('HeadlessChrome', 'Chrome (headless)').replace(/\/[0-9.]+/, '/<version>'));
console.log('virtual authenticator (DevTools WebAuthn domain - a TEST DEVICE): ' + (auth ? 'added · ctap2 · internal transport · resident keys · user verification simulated' : 'NOT added'));
const creds = async () => ((await send('WebAuthn.getCredentials', { authenticatorId: auth }, V.s)).result || {}).credentials || [];
const keep = (dir, name, v) => { if (!dir || !v) return; mkdirSync(dir, { recursive: true, mode: 0o700 }); writeFileSync(dir + '/' + name, v, { mode: 0o600 }); };
const credLine = cs => cs.length + ' credential(s)' + cs.map(c => ` · id <credential> (${c.credentialId.length} base64 characters) · resident ${c.isResidentCredential} · rpId ${c.rpId} · user handle ${c.userHandle ? '<user-handle> (' + c.userHandle.length + ' base64 characters)' : 'none'} · signCount ${c.signCount}`).join('');
async function passwordSignIn(pw) {
  await V.go(ORIGIN + '/login');
  await V.click(`document.querySelector('#username').value = 'Asha'; document.querySelector('#password').value = ${JSON.stringify(pw)}; document.querySelector('form[action="/login"] button[type=submit]').click(); 1`);
}
async function registerHere(label) {
  await V.go(ORIGIN + '/webauthn/register');
  const page = await V.ev(`location.pathname + ' · fields ' + [...document.querySelectorAll('input')].map(i => i.name || i.id).join(', ') + ' · buttons ' + [...document.querySelectorAll('button')].map(b => b.id || b.textContent.trim()).join(', ') + ' · scripts ' + [...document.querySelectorAll('script[src]')].map(x => new URL(x.src).pathname).join(', ')`);
  await V.click(`document.querySelector('#label').value = ${JSON.stringify(label)}; document.querySelector('#register').click(); 1`, 1500);
  const said = await V.ev(`(() => { const e = [...document.querySelectorAll('.alert, [role=alert], .alert-danger, .alert-success, #error, #success')].filter(x => x.offsetParent !== null && getComputedStyle(x).display !== 'none').map(x => x.innerText.trim()).filter(Boolean); return [...new Set(e)].join(' | ') || document.querySelector('h2, h1')?.innerText || ''; })()`);
  const rows = await V.ev(`[...document.querySelectorAll('table tbody tr')].filter(r => r.cells.length >= 4).length`);
  const sig = await V.ev(`(() => { const t = document.querySelector('table'); if (!t) return 'no table'; const h = [...t.querySelectorAll('th')].map(x => x.innerText.trim()); const i = h.indexOf('Signature Count'); const r = t.querySelector('tbody tr'); return 'columns ' + h.join(', ') + (r && i >= 0 ? ' · the row: label ' + r.cells[0].innerText.trim() + ' · signature count ' + r.cells[i].innerText.trim() : ' · no row'); })()`);
  return { page, said: said.replace(/\s+/g, ' ').slice(0, 220), rows, sig };
}

if (mode === 'walk') {
  const [, , , , origin, pwfile, totpj, totpsecret, rundir, sigdir] = process.argv; ORIGIN = origin;
  const pw = readFileSync(pwfile, 'utf8').trim(); const n0 = all.length;
  await V.go(ORIGIN + '/login');
  console.log(`[login page] ${await V.where()} · ${await V.ev(`document.title + ' · forms ' + [...document.querySelectorAll('form')].map(f => (f.getAttribute('action') || '(script)')).join(', ') + ' · buttons ' + [...document.querySelectorAll('button')].map(b => b.id || b.textContent.trim()).join(', ') + ' · scripts ' + [...document.querySelectorAll('script[src]')].map(x => new URL(x.src).pathname).join(', ')`)}`);
  await passwordSignIn(pw);
  console.log(`[register] the password typed, Sign in clicked: ${V.chain()} · lands on ${await V.where()}`);
  await V.go(ORIGIN + '/probe/whoami'); console.log(`[register] /probe/whoami: ${(await V.ev('document.body.innerText')).trim()}`);
  console.log(`[register] the authenticator before: ${credLine(await creds())}`);
  const r = await registerHere('tiffinbox-test-device');
  console.log(`[register] the page: ${r.page}`);
  console.log(`[register] label typed, Register clicked: lands on ${await V.where()} · the page says: ${r.said} · passkey rows in the page's table ${r.rows} · ${r.sig}`);
  const c1 = await creds(); c1.forEach((c, i) => { keep(rundir, 'credential-id-' + i, c.credentialId); keep(rundir, 'user-handle-' + i, c.userHandle); });
  console.log(`[register] the authenticator holds ${credLine(c1)}`);
  await V.go(ORIGIN + '/logout'); await V.click(`document.querySelector('form button[type=submit], form input[type=submit]').click(); 1`);
  console.log(`[register] signed out: lands on ${await V.where()}`);
  await V.go(ORIGIN + '/probe/whoami'); console.log(`[register] /probe/whoami after sign-out lands on ${await V.where()}`);
  await V.go(ORIGIN + '/login');
  console.log(`[signin] the sign-in page's passkey button: ${await V.ev(`(document.querySelector('#passkey-signin') || {}).id || 'absent'`)} · password field empty: ${await V.ev(`document.querySelector('#password').value === ''`)}`);
  await V.click(`document.querySelector('#passkey-signin').click(); 1`, 1500);
  console.log(`[signin] 'Sign in with a passkey' clicked, NO password typed: ${V.chain()} · lands on ${await V.where()}`);
  await V.go(ORIGIN + '/probe/whoami'); console.log(`[signin] /probe/whoami: ${(await V.ev('document.body.innerText')).trim()}`);
  console.log(`[signin] the authenticator holds ${credLine(await creds())}`);
  await V.go(ORIGIN + '/webauthn/register'); const sc = await V.ev(`(() => { const t = document.querySelector('table'); if (!t) return 'no table'; const h = [...t.querySelectorAll('th')].map(x => x.innerText.trim()); const i = h.indexOf('Signature Count'); const r = t.querySelector('tbody tr'); return r && i >= 0 ? r.cells[i].innerText.trim() : 'no row'; })()`);
  console.log(`[signin] the server's own record (the register page's Signature Count): ${sc}`);
  await V.go(ORIGIN + '/revenue'); console.log(`[signin] GET /revenue: ${V.chain()} · lands on ${await V.where()} · status ${V.status()}`);
  await V.go(ORIGIN + '/actuator/prometheus');
  console.log(`[actuator] the passkey session, GET /actuator/prometheus: ${V.chain()} · lands on ${await V.where()} · status ${V.status()}`);
  console.log(`[actuator] the exact Location: ${V.locations().join(' ; ') || 'none'}`);
  console.log(`[actuator] the page holds Prometheus text ('# TYPE' present): ${await V.ev(`document.body.innerText.includes('# TYPE')`)} · the page's title '${await V.ev('document.title')}'`);
  const onLogin = (await V.where()).startsWith('/login?');
  if (onLogin) {
    await V.click(`document.querySelector('#username').value = 'Asha'; document.querySelector('#password').value = ${JSON.stringify(pw)}; document.querySelector('form[action="/login"] button[type=submit]').click(); 1`);
    console.log(`[actuator] on that page the password typed, Sign in clicked: ${V.chain()} · lands on ${await V.where()} · status ${V.status()}`);
    if ((await V.where()).startsWith('/login/totp')) {
      let code = ''; try { code = execFileSync(process.env.JAVA_HOME + '/bin/java', [totpj, totpsecret], { encoding: 'utf8' }).trim(); } catch { code = ''; }
      console.log(`[actuator] unit 12's authenticator (scripts/TotpCode.java): <6 digits> (${code.length} characters, all digits: ${/^[0-9]{6}$/.test(code)}) - in memory, typed by the page, never printed`);
      await V.click(`document.querySelector('input[name=code]').value = ${JSON.stringify(code)}; document.querySelector('form button[type=submit]').click(); 1`);
      code = '';
      console.log(`[actuator] the code typed, Verify clicked: ${V.chain()} · lands on ${await V.where()} · status ${V.status()} · '# TYPE' present: ${await V.ev(`document.body.innerText.includes('# TYPE')`)}`);
      await V.go(ORIGIN + '/probe/whoami'); console.log(`[actuator] /probe/whoami: ${(await V.ev('document.body.innerText')).trim()}`);
    }
  }
  const n1 = all.length; const hosts = [...new Set(all.slice(n0, n1))].map(h => h.replace(/:\d+$/, ':<port>'));
  console.log(`[seal] requests the page made in this walk (CDP, favicon included): ${n1 - n0} · hosts: ${hosts.join(', ')}`);
  mkdirSync(sigdir, { recursive: true }); writeFileSync(sigdir + '/phase1', 'x');
  let ok = false; for (let i = 0; i < 1200 && !ok; i++) { ok = existsSync(sigdir + '/restarted'); if (!ok) await sleep(250); }
  if (!ok) { console.log('[store] the restart never came'); await send('Browser.close'); process.exit(1); }
  await V.go(ORIGIN + '/login');
  console.log(`[store] after a RESTART (a new JVM, the same origin): the authenticator still holds ${credLine(await creds())}`);
  await V.click(`document.querySelector('#passkey-signin').click(); 1`, 1500);
  console.log(`[store] 'Sign in with a passkey' clicked: ${V.chain()} · lands on ${await V.where()}`);
  await V.go(ORIGIN + '/probe/whoami'); console.log(`[store] /probe/whoami lands on ${await V.where()}`);
  await send('Browser.close'); ws.close(); process.exit(0);
}
if (mode === 'register') {
  const [, , , , pwfile, rundir, ...origins] = process.argv; const pw = readFileSync(pwfile, 'utf8').trim(); let good = false;
  for (const o of origins) {
    ORIGIN = o; const host = new URL(o).hostname;
    await passwordSignIn(pw); console.log(`[${host}] the password sign-in at http://${host}:<port>: lands on ${await V.where()}`);
    const r = await registerHere('tiffinbox-test-device');
    const cs = await creds(); cs.forEach((c, i) => keep(rundir, 'credential-id-' + host + '-' + i, c.credentialId));
    console.log(`[${host}] Register clicked: lands on ${await V.where()} · the page says: ${r.said} · passkey rows in the page's table ${r.rows}`);
    console.log(`[${host}] the authenticator holds ${credLine(cs)}`);
    if (cs.some(c => c.rpId === 'localhost')) good = true;
    await send('WebAuthn.clearCredentials', { authenticatorId: auth }, V.s);
  }
  await send('Browser.close'); ws.close(); process.exit(good ? 0 : 1);
}
console.error('mode: walk or register'); process.exit(2);
