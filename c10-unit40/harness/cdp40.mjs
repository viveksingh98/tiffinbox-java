// cdp40.mjs — ev40 2026-12-09: a byte copy of the S6B probe's scripts/cdp39.mjs (its header follows; the hsts: and open: steps are the ones unit 40 uses).
// S6B probe 2026-12-09 (units 39 / 40 browser rows) - the probe's harness, never TiffinBox's. = the S6 probe's cdp36.mjs (node's own WebSocket
// over Chrome's DevTools protocol, nothing installed; Chrome started / stopped by the calling script, sealed: S10.30 + S10.43 flags), with
// Chrome's OWN words collected: Log.entryAdded, Runtime.exceptionThrown / consoleAPICalled, Audits.issueAdded; the frame tree; per-request
// headers from Network.*ExtraInfo.
//   node cdp39.mjs DEVTOOLS_PORT TIFFIN_ORIGIN PWFILE STEP...
//   STEP = signin                  Asha signs in on Spring Security's form (password from a 600 file; never printed)
//        | open:LABEL=URL          navigate; print every request (method, where, status), Chrome's messages, document.title,
//                                  window.probe39typed, and each child frame (its URL and, read in an isolated world, its title)
//        | passkey:LABEL           on the page now open: click the passkey button; print the requests it caused (or none) + messages
//        | fetch2:LABEL=PATH       from the page now open: fetch(PATH) twice in a row; per request: If-None-Match sent?, status, ETag,
//                                  Cache-Control, from cache?
//        | leave:LABEL=URL         from the page now open, location.href = URL (another site); print the Referer header Chrome sent
//        | hsts:LABEL=URL          navigate to URL (http://...); print every hop: status, and the Non-Authoritative-Reason header of an
//                                  internal redirect (Chrome's own word for an HSTS upgrade) - then where it landed
// Prints names, statuses, header names / values that carry no secret, and Chrome's messages with ports masked. Never a cookie value, a CSRF
// value or the password; a CSP hash in a message is cut to its first 12 characters. Ports are masked by the calling script (TiffinBox's
// <port>, the attacker's <attacker>). Child targets (a frame in another process, e.g. Chrome's error page) are auto-attached and heard.
import { readFileSync } from 'node:fs';
const [port, origin, pwfile, ...steps] = process.argv.slice(2);
const pw = readFileSync(pwfile, 'utf8').trim();
const sleep = ms => new Promise(r => setTimeout(r, ms));
let ver; for (let i = 0; i < 240 && !ver; i++) { try { ver = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json(); } catch { await sleep(250); } }
if (!ver) { console.error('no Chrome answered on 127.0.0.1:' + port); process.exit(2); }
const ws = new WebSocket(ver.webSocketDebuggerUrl); await new Promise((ok, no) => { ws.onopen = ok; ws.onerror = no; });
const mask = s => String(s).replace(/'sha256-([A-Za-z0-9+/=]{12})[A-Za-z0-9+/=]*'/g, "'sha256-$1…'");
let id = 0; const childTargets = []; const pending = new Map(); let loads = 0; const byId = {}; let log = []; let msgs = [];
ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id && pending.has(d.id)) { pending.get(d.id)(d); pending.delete(d.id); return; }
  const p = d.params || {};
  if (d.method === 'Target.attachedToTarget') { const cs = p.sessionId; childTargets.push(p.targetInfo.type + ' ' + p.targetInfo.url);
    for (const dm of ['Log.enable', 'Runtime.enable', 'Network.enable', 'Audits.enable']) send(dm, {}, cs); send('Runtime.runIfWaitingForDebugger', {}, cs); return; }
  if (d.method === 'Page.loadEventFired') loads++;
  else if (d.method === 'Network.requestWillBeSent') {
    if (p.redirectResponse && byId[p.requestId]) { const o = byId[p.requestId]; o.status = p.redirectResponse.status;
      o.nar = (p.redirectResponse.headers || {})['Non-Authoritative-Reason'] || ''; }
    if (p.request.url.endsWith('/favicon.ico')) return;
    const e = { url: p.request.url, method: p.request.method, status: '?', inm: null, type: p.type || '' };
    byId[p.requestId] = e; log.push(e); }
  else if (d.method === 'Network.requestWillBeSentExtraInfo') { const e = byId[p.requestId]; if (!e) return;
    const h = Object.fromEntries(Object.entries(p.headers || {}).map(([k, v]) => [k.toLowerCase(), v])); e.inm = h['if-none-match'] ?? null; e.ref = h['referer'] ?? null; }
  else if (d.method === 'Network.responseReceived') { const e = byId[p.requestId]; if (!e) return; e.status = p.response.status;
    const h = Object.fromEntries(Object.entries(p.response.headers || {}).map(([k, v]) => [k.toLowerCase(), v]));
    e.etag = h['etag'] ?? null; e.cc = h['cache-control'] ?? null; e.cache = p.response.fromDiskCache ? 'disk cache' : (p.response.fromMemoryCache ? 'memory cache' : 'network'); }
  else if (d.method === 'Network.loadingFailed') { const e = byId[p.requestId]; if (e) e.status = 'FAILED ' + p.errorText + (p.blockedReason ? ' blocked:' + p.blockedReason : '') + (p.corsErrorStatus ? ' cors:' + p.corsErrorStatus.corsError : ''); }
  else if (d.method === 'Log.entryAdded') msgs.push(`log ${p.entry.level} [${p.entry.source}] ${p.entry.text}`);
  else if (d.method === 'Runtime.exceptionThrown') msgs.push(`exception ${p.exceptionDetails.exception ? p.exceptionDetails.exception.description : p.exceptionDetails.text}`);
  else if (d.method === 'Runtime.consoleAPICalled') msgs.push(`console.${p.type} ${(p.args || []).map(a => a.value ?? a.description).join(' ')}`);
  else if (d.method === 'Audits.issueAdded') msgs.push(`issue ${p.issue.code}${p.issue.details && p.issue.details.contentSecurityPolicyIssueDetails ? ' ' + p.issue.details.contentSecurityPolicyIssueDetails.contentSecurityPolicyViolationType + ' directive=' + p.issue.details.contentSecurityPolicyIssueDetails.violatedDirective : ''}`); };
const send = (method, params = {}, sessionId) => new Promise(r => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params, sessionId })); });
const targetId = (await send('Target.createTarget', { url: 'about:blank' })).result.targetId;
const { result: { sessionId: s } } = await send('Target.attachToTarget', { targetId, flatten: true });
for (const dm of ['Network.enable', 'Page.enable', 'Runtime.enable', 'Log.enable', 'Audits.enable']) await send(dm, {}, s);
await send('Target.setAutoAttach', { autoAttach: true, waitForDebuggerOnStart: false, flatten: true }, s);
const ev = async e => { const r = await send('Runtime.evaluate', { expression: e, returnByValue: true, awaitPromise: true }, s); return r.result && r.result.result ? r.result.result.value : undefined; };
const settle = async n => { for (let i = 0; i < 120; i++) { if (loads > n && await ev('document.readyState') === 'complete') return true; await sleep(250); } return false; };
const reqs = (pre) => log.forEach(e => console.log(`${pre}   ${e.method} ${mask(e.url)} -> ${e.status}${e.nar ? ' · Non-Authoritative-Reason: ' + e.nar : ''}`));
const say = (pre) => { const u = [...new Set(msgs)]; if (u.length === 0) console.log(`${pre}   Chrome's messages: none`); else u.forEach(m => console.log(`${pre}   Chrome: ${mask(m).slice(0, 300)}`)); };
console.log('Chrome: ' + ver.Browser.replace('HeadlessChrome', 'Chrome (headless)') + ' · TiffinBox at ' + mask(origin));
for (const st of steps) {
  const k = st.indexOf(':'); const kind = k < 0 ? st : st.slice(0, k); const rest = k < 0 ? '' : st.slice(k + 1);
  const eq = rest.indexOf('='); const label = eq < 0 ? (rest || kind) : rest.slice(0, eq); const arg = eq < 0 ? '' : rest.slice(eq + 1);
  const pre = `[${label}]`;
  if (kind === 'signin') {
    let n = loads; log = []; msgs = []; await send('Page.navigate', { url: origin + '/login' }, s); await settle(n); await sleep(300);
    const hasForm = await ev(`!!document.querySelector('form[action="/login"] #username')`);
    n = loads; log = [];
    if (hasForm) await ev(`document.querySelector('#username').value='Asha'; document.querySelector('#password').value=${JSON.stringify(pw)}; document.querySelector('form[action="/login"] button[type=submit]').click(); 1`);
    await settle(n); await sleep(500);
    console.log(`${pre} Asha signs in on Spring Security's form (form on the page: ${hasForm})`); reqs(pre);
    console.log(`${pre}   lands on ${mask(await ev('location.href'))}`);
  } else if (kind === 'open') {
    let n = loads; log = []; msgs = []; await send('Page.navigate', { url: arg }, s);
    for (let i = 0; i < 60; i++) { await sleep(250); if (loads > n && await ev('document.readyState') === 'complete') break; }
    await sleep(1500);
    console.log(`${pre} open ${mask(arg)}`); reqs(pre); say(pre);
    console.log(`${pre}   document.title = ${JSON.stringify(await ev('document.title'))} · window.probe39typed = ${JSON.stringify(await ev('String(window.probe39typed)'))}`);
    const tree = (await send('Page.getFrameTree', {}, s)).result.frameTree;
    const kids = tree.childFrames || [];
    console.log(`${pre}   child frames in this process: ${kids.length} · child targets attached so far (another process): ${childTargets.length ? [...new Set(childTargets)].map(mask).join(', ') : 'none'}`);
    for (const c of kids) {
      let title = '(not read)';
      try { const w = await send('Page.createIsolatedWorld', { frameId: c.frame.id, worldName: 'probe' }, s);
        const r = await send('Runtime.evaluate', { expression: 'document.title + " | " + location.href', contextId: w.result.executionContextId, returnByValue: true }, s);
        title = r.result && r.result.result ? r.result.result.value : JSON.stringify(r.error || r.result); } catch (e) { title = 'error ' + e; }
      console.log(`${pre}   child frame url ${mask(c.frame.url)}${c.frame.unreachableUrl ? ' (unreachable ' + mask(c.frame.unreachableUrl) + ')' : ''} · read inside it: ${mask(title)}`);
    }
  } else if (kind === 'passkey') {
    log = []; msgs = [];
    const found = await ev(`(() => { const b = [...document.querySelectorAll('button')].find(x => /passkey/i.test(x.textContent)); if (!b) return 'no passkey button'; b.click(); return 'clicked: ' + b.textContent.trim(); })()`);
    await sleep(2500);
    console.log(`${pre} passkey button: ${found}`); const w = log.filter(e => e.url.includes('/webauthn/'));
    console.log(`${pre}   requests to /webauthn/ after the click: ${w.length}`); reqs(pre); say(pre);
  } else if (kind === 'fetch2') {
    for (const t of [1, 2]) { log = [];
      const r = await ev(`fetch(${JSON.stringify(arg)}, {headers: {'Accept': 'application/json'}}).then(x => x.status)`); await sleep(400);
      const e = log.find(x => x.url.endsWith(arg));
      console.log(`${pre} fetch #${t} GET ${arg} -> page saw ${r} · request sent If-None-Match: ${e ? (e.inm === null ? 'no' : 'yes ' + e.inm) : '(not seen)'} · network status ${e ? e.status : '?'} · ETag ${e ? e.etag : '?'} · Cache-Control ${e ? e.cc : '?'} · served from ${e ? e.cache : '?'}`); }
  } else if (kind === 'leave') {
    let n = loads; log = []; msgs = []; await ev(`location.href = ${JSON.stringify(arg)}; 1`);
    for (let i = 0; i < 60; i++) { await sleep(250); if (loads > n && await ev('document.readyState') === 'complete') break; }
    await sleep(500); const e = log.find(x => x.url.startsWith(arg));
    console.log(`${pre} from the TiffinBox page, location.href = ${mask(arg)} -> Referer sent: ${e ? (e.ref === null ? 'none' : mask(e.ref)) : '(request not seen)'} · status ${e ? e.status : '?'}`);
  } else if (kind === 'hsts') {
    let n = loads; log = []; msgs = []; await send('Page.navigate', { url: arg }, s);
    for (let i = 0; i < 60; i++) { await sleep(250); if (loads > n && await ev('document.readyState') === 'complete') break; }
    await sleep(800);
    console.log(`${pre} navigate ${mask(arg)}`); reqs(pre);
    console.log(`${pre}   lands on ${mask(await ev('location.href'))} · title ${JSON.stringify(mask(await ev('document.title')))}`);
  }
}
await send('Browser.close'); ws.close();
