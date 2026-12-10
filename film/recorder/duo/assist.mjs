// Usage: copy assistant-connector/src/util.js from the Residency source next to this file as util.mjs, run that source's
// test/serve.mjs (in-memory, 127.0.0.1:8787, its own test key), open the app on the Simulator with ARW_ASSISTANTS set to
// the link serve.mjs prints, then: node assist.mjs muse; node assist.mjs claude. Nothing leaves this Mac.
// For the film: Muse and Claude sign in to the local test connector the way each one does and make one made-up change
// each to the sample list. The app (open on the Simulator) picks the changes up and lists them under Recent changes.
import { linkCode, linkWindow, sha256, b64url } from './util.mjs'
const BASE = 'http://127.0.0.1:8787'
const KEY = '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef'
async function signIn(clientId, redirect, scope) {
  const verifier = b64url(crypto.getRandomValues(new Uint8Array(32))), challenge = await sha256(verifier)
  const q = new URLSearchParams({ response_type: 'code', client_id: clientId, redirect_uri: redirect, state: 's' + Date.now(), code_challenge: challenge, code_challenge_method: 'S256', scope, resource: BASE + '/mcp' })
  const html = await (await fetch(`${BASE}/authorize?${q}`)).text()
  const form = new URLSearchParams()
  for (const m of html.matchAll(/<input type="hidden" name="([a-z_]+)" value="([^"]*)">/g)) form.set(m[1], m[2].replace(/&amp;/g, '&').replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&lt;/g, '<').replace(/&gt;/g, '>'))
  form.set('link_code', await linkCode(KEY, linkWindow())); form.set('decision', 'allow'); form.set('allow_read', '1'); form.set('allow_write', '1')
  const r = await fetch(`${BASE}/authorize`, { method: 'POST', body: form, redirect: 'manual' })
  const code = new URL(r.headers.get('location') || 'about:blank').searchParams.get('code')
  const t = await (await fetch(`${BASE}/token`, { method: 'POST', body: new URLSearchParams({ grant_type: 'authorization_code', code, code_verifier: verifier, client_id: clientId, redirect_uri: redirect, resource: BASE + '/mcp' }) })).json()
  return t.access_token
}
let id = 0
const tool = async (tok, name, args) => (await (await fetch(`${BASE}/mcp`, { method: 'POST', headers: { authorization: `Bearer ${tok}`, 'content-type': 'application/json', accept: 'application/json, text/event-stream' }, body: JSON.stringify({ jsonrpc: '2.0', id: ++id, method: 'tools/call', params: { name, arguments: args } }) })).json()).result
const out = r => console.log((r?.isError ? 'ERROR ' : '') + (r?.content?.[0]?.text || JSON.stringify(r)).split('\n').slice(0, 8).join('\n  '))
const who = process.argv[2]
if (who === 'muse') {
  const t = await signIn('muse-film-client', 'https://agent.meta.ai/api/hatch/oauth/callback', 'catalog:read residency:read residency:write')
  out(await tool(t, 'get_deadlines', { days: 300 }))
  out(await tool(t, 'add_note', { program: 'Tufts', text: 'Ask about the OR schedule on interview day', tag: 'Interview' }))
} else if (who === 'claude') {
  const t = await signIn('https://claude.ai/oauth/mcp-oauth-client-metadata', 'https://claude.ai/api/mcp/auth_callback', 'catalog:read residency:read residency:write')
  out(await tool(t, 'update_program', { program: 'Michigan', changes: { todos: { t: 'Book housing for the July externship', due: '2027-06-15' } }, summary: 'Housing to-do for the Michigan externship' }))
}
